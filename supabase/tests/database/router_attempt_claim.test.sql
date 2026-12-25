begin;

select plan(42);

-- Only service_role can claim/complete/fail router attempts.
select ok(
  not has_function_privilege('anon', 'public.router_attempt_claim(uuid, text, integer)', 'execute'),
  'anon cannot claim router attempts'
);
select ok(
  not has_function_privilege('authenticated', 'public.router_attempt_claim(uuid, text, integer)', 'execute'),
  'authenticated cannot claim router attempts'
);
select ok(
  has_function_privilege('service_role', 'public.router_attempt_claim(uuid, text, integer)', 'execute'),
  'service_role can claim router attempts'
);
select ok(
  not has_function_privilege('anon', 'public.router_attempt_complete(uuid, text, text, integer, integer)', 'execute'),
  'anon cannot complete router attempts'
);
select ok(
  has_function_privilege('service_role', 'public.router_attempt_complete(uuid, text, text, integer, integer)', 'execute'),
  'service_role can complete router attempts'
);
select ok(
  not has_function_privilege('anon', 'public.router_attempt_fail(uuid, text)', 'execute'),
  'anon cannot fail router attempts'
);
select ok(
  has_function_privilege('service_role', 'public.router_attempt_fail(uuid, text)', 'execute'),
  'service_role can fail router attempts'
);
select ok(
  not has_table_privilege('anon', 'public.router_attempts', 'select'),
  'anon has no direct router_attempts privileges'
);
select ok(
  not has_table_privilege('authenticated', 'public.router_attempts', 'select'),
  'authenticated has no direct router_attempts privileges'
);

insert into auth.users (
  id, aud, role, email, raw_app_meta_data, raw_user_meta_data, is_anonymous, created_at, updated_at
)
values (
  '00000000-0000-0000-0000-000000000401', 'authenticated', 'authenticated',
  'router-attempt-claim@example.invalid', '{}'::jsonb, '{}'::jsonb, false, now(), now()
);

-- The first claim for a key durably owns provider invocation.
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:attempt-1'),
  jsonb_build_object('outcome', 'claimed'),
  'the first claim for an absent key is durably claimed'
);

-- A second claim for the same still-claimed key must not also claim it.
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:attempt-1'),
  jsonb_build_object('outcome', 'in_progress'),
  'a live claim is reported in_progress, never re-claimed'
);

-- Recording the provider outcome makes it durably completed.
select is(
  public.router_attempt_complete(
    '00000000-0000-0000-0000-000000000401', 'router:attempt-1',
    '{"action":"openProject"}', 42, 13
  ),
  jsonb_build_object(
    'outcome', 'completed',
    'proposal_json', '{"action":"openProject"}',
    'usage_input', 42,
    'usage_output', 13
  ),
  'completing a claimed attempt durably records the provider outcome'
);

-- Replaying completion on an already-completed attempt is idempotent.
select is(
  public.router_attempt_complete(
    '00000000-0000-0000-0000-000000000401', 'router:attempt-1',
    '{"action":"different"}', 1, 1
  ),
  jsonb_build_object(
    'outcome', 'completed',
    'proposal_json', '{"action":"openProject"}',
    'usage_input', 42,
    'usage_output', 13
  ),
  'completing an already-completed attempt is a no-op that returns the stored outcome'
);

-- A later claim on a completed key returns the stored result instead of
-- reclaiming, so a retry can skip straight to a debit retry.
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:attempt-1'),
  jsonb_build_object(
    'outcome', 'completed',
    'proposal_json', '{"action":"openProject"}',
    'usage_input', 42,
    'usage_output', 13
  ),
  'claiming an already-completed key returns the stored outcome, not a new claim'
);

-- A definitive provider failure releases the claim immediately.
select public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:attempt-2');
select public.router_attempt_fail('00000000-0000-0000-0000-000000000401', 'router:attempt-2');
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:attempt-2'),
  jsonb_build_object('outcome', 'claimed'),
  'a failed attempt can be re-claimed immediately, without waiting out a lease'
);

-- A stale claim (past its lease) is recoverable.
update public.router_attempts
set claimed_at = now() - interval '1 hour', claim_expires_at = now() - interval '1 hour'
where user_id = '00000000-0000-0000-0000-000000000401'
  and idempotency_key = 'router:attempt-2';
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:attempt-2', 30),
  jsonb_build_object('outcome', 'claimed'),
  'a claim past its lease is recoverable by a later caller'
);

-- A claim still within its lease is not recoverable.
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:attempt-2', 30),
  jsonb_build_object('outcome', 'in_progress'),
  'a claim within its lease stays in_progress'
);

-- Completing an attempt that was never claimed fails loudly.
select throws_ok(
  $$select public.router_attempt_complete('00000000-0000-0000-0000-000000000401', 'router:never-claimed', 'x', 1, 1)$$,
  '55000',
  'router attempt for user 00000000-0000-0000-0000-000000000401 and key router:never-claimed is not claimed by this caller',
  'completing an attempt with no matching claim raises'
);

-- Per-user isolation: two users can independently claim the same literal key.
insert into auth.users (
  id, aud, role, email, raw_app_meta_data, raw_user_meta_data, is_anonymous, created_at, updated_at
)
values (
  '00000000-0000-0000-0000-000000000402', 'authenticated', 'authenticated',
  'router-attempt-claim-b@example.invalid', '{}'::jsonb, '{}'::jsonb, false, now(), now()
);
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000402', 'router:attempt-1'),
  jsonb_build_object('outcome', 'claimed'),
  'a different user can independently claim the same literal idempotency key'
);

-- Input validation.
select throws_ok(
  $$select public.router_attempt_claim('00000000-0000-0000-0000-000000000401', '')$$,
  '22023',
  'idem_key must be a non-empty string',
  'claim rejects an empty idempotency key'
);
select throws_ok(
  $$select public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:attempt-3', 0)$$,
  '22023',
  'lease_seconds must be a positive integer',
  'claim rejects a non-positive lease'
);
select throws_ok(
  $$select public.router_attempt_complete('00000000-0000-0000-0000-000000000401', 'router:attempt-1', '', 1, 1)$$,
  '22023',
  'new_proposal_json must be a non-empty string',
  'complete rejects an empty proposal_json'
);
select throws_ok(
  $$select public.router_attempt_complete('00000000-0000-0000-0000-000000000401', 'router:attempt-1', 'x', -1, 1)$$,
  '22023',
  'new_usage_input and new_usage_output must be non-negative integers',
  'complete rejects negative usage'
);

-- A claim is fenced by the token it was made with. An expired owner that wakes
-- up late cannot release or complete the claim that replaced it.
select ok(
  not has_function_privilege('anon', 'public.router_attempt_claim(uuid, text, integer, uuid)', 'execute')
    and not has_function_privilege('authenticated', 'public.router_attempt_claim(uuid, text, integer, uuid)', 'execute'),
  'clients cannot make a fenced router attempt claim'
);
select ok(
  has_function_privilege('service_role', 'public.router_attempt_claim(uuid, text, integer, uuid)', 'execute'),
  'service_role can make a fenced router attempt claim'
);
select ok(
  not has_function_privilege('anon', 'public.router_attempt_complete(uuid, text, text, integer, integer, uuid)', 'execute')
    and not has_function_privilege('authenticated', 'public.router_attempt_complete(uuid, text, text, integer, integer, uuid)', 'execute'),
  'clients cannot complete a fenced router attempt'
);
select ok(
  has_function_privilege('service_role', 'public.router_attempt_complete(uuid, text, text, integer, integer, uuid)', 'execute'),
  'service_role can complete a fenced router attempt'
);
select ok(
  not has_function_privilege('anon', 'public.router_attempt_fail(uuid, text, uuid)', 'execute')
    and not has_function_privilege('authenticated', 'public.router_attempt_fail(uuid, text, uuid)', 'execute'),
  'clients cannot fail a fenced router attempt'
);
select ok(
  has_function_privilege('service_role', 'public.router_attempt_fail(uuid, text, uuid)', 'execute'),
  'service_role can fail a fenced router attempt'
);

-- An old function (no token) loses its claim to a new one (token).
select public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:old-new');
update public.router_attempts
set claim_expires_at = now()
where idempotency_key = 'router:old-new';
select public.router_attempt_claim(
  '00000000-0000-0000-0000-000000000401', 'router:old-new', 30, '11111111-1111-4111-8111-111111111111'
);
select public.router_attempt_fail('00000000-0000-0000-0000-000000000401', 'router:old-new');
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:old-new'),
  jsonb_build_object('outcome', 'in_progress'),
  'a late failure without a token does not release a claim with a token'
);
select throws_ok(
  $$select public.router_attempt_complete('00000000-0000-0000-0000-000000000401', 'router:old-new', 'late', 1, 1)$$,
  '55000',
  'router attempt for user 00000000-0000-0000-0000-000000000401 and key router:old-new is not claimed by this caller',
  'a late completion without a token does not complete a claim with a token'
);
select is(
  public.router_attempt_complete(
    '00000000-0000-0000-0000-000000000401', 'router:old-new', 'answer', 4, 2, '11111111-1111-4111-8111-111111111111'
  ) ->> 'proposal_json',
  'answer',
  'the owner of the token completes its claim'
);
select is(
  public.router_attempt_complete('00000000-0000-0000-0000-000000000401', 'router:old-new', 'late', 1, 1) ->> 'proposal_json',
  'answer',
  'a completion after that returns the stored answer'
);

-- A new function (token) loses its claim to an old one (no token).
select public.router_attempt_claim(
  '00000000-0000-0000-0000-000000000401', 'router:new-old', 30, '22222222-2222-4222-8222-222222222222'
);
update public.router_attempts
set claim_expires_at = now()
where idempotency_key = 'router:new-old';
select public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:new-old');
select is(
  public.router_attempt_fail(
    '00000000-0000-0000-0000-000000000401', 'router:new-old', '22222222-2222-4222-8222-222222222222'
  ),
  false,
  'an expired owner is told it released nothing'
);
select throws_ok(
  $$select public.router_attempt_complete(
    '00000000-0000-0000-0000-000000000401', 'router:new-old', 'late', 1, 1, '22222222-2222-4222-8222-222222222222'
  )$$,
  '55000',
  'router attempt for user 00000000-0000-0000-0000-000000000401 and key router:new-old is not claimed by this caller',
  'a late completion with a token does not complete a claim without one'
);
select is(
  public.router_attempt_complete('00000000-0000-0000-0000-000000000401', 'router:new-old', 'answer', 4, 2) ->> 'proposal_json',
  'answer',
  'the owner without a token completes its claim'
);

-- The owner's lease decides when a claim expires, not the lease of the caller
-- that wants the key.
select public.router_attempt_claim(
  '00000000-0000-0000-0000-000000000401', 'router:lease', 10, '33333333-3333-4333-8333-333333333333'
);
update public.router_attempts
set claimed_at = claimed_at - interval '9 seconds', claim_expires_at = claim_expires_at - interval '9 seconds'
where idempotency_key = 'router:lease';
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:lease', 1),
  jsonb_build_object('outcome', 'in_progress'),
  'a caller with a shorter lease cannot take a claim that is still valid'
);
update public.router_attempts
set claimed_at = claimed_at - interval '1 second', claim_expires_at = claim_expires_at - interval '1 second'
where idempotency_key = 'router:lease';
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:lease', 120),
  jsonb_build_object('outcome', 'claimed'),
  'a caller with a longer lease can take an expired claim'
);

-- Claims made before the expiry was stored keep the caller's lease.
update public.router_attempts
set claimed_at = now() - interval '20 seconds', claim_expires_at = null
where idempotency_key = 'router:lease';
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:lease', 21),
  jsonb_build_object('outcome', 'in_progress'),
  'without a stored expiry a claim is valid within the lease of the caller'
);
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:lease', 20),
  jsonb_build_object('outcome', 'claimed'),
  'without a stored expiry a claim expires after the lease of the caller'
);

-- A release with the token allows an immediate reclaim.
select public.router_attempt_claim(
  '00000000-0000-0000-0000-000000000401', 'router:released', 30, '44444444-4444-4444-8444-444444444444'
);
select is(
  public.router_attempt_fail(
    '00000000-0000-0000-0000-000000000401', 'router:released', '44444444-4444-4444-8444-444444444444'
  ),
  true,
  'the owner releases its own claim'
);
select is(
  public.router_attempt_claim('00000000-0000-0000-0000-000000000401', 'router:released'),
  jsonb_build_object('outcome', 'claimed'),
  'a released claim can be taken at once'
);

select finish();
rollback;
