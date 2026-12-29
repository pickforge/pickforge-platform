-- A claim could outlive its owner: when the claim response was slow, the lease
-- expired before the first caller reached the provider, a second caller
-- reclaimed the key, and the first caller's late `router_attempt_fail` or
-- `router_attempt_complete` then changed the second caller's claim, because
-- both matched on status alone.
--
-- Each RPC gets an overload with a claim token chosen by the caller. Completing
-- or releasing a claim now requires the token it was made with. The original
-- signatures keep working for the deployed function: they pass a null token, so
-- they only act on claims made without one.
--
-- The claim also stores when it expires. Before, the lease of the caller that
-- wanted the key decided whether the current claim was still valid.
--
-- Apply this before deploying the function that sends tokens: without these
-- overloads it answers 503. Nothing is dropped, and the token has no default,
-- so a call without it still resolves to the original signature.
alter table public.router_attempts
  add column claim_token uuid,
  add column claim_expires_at timestamptz;

create function public.router_attempt_claim(
  target_user uuid,
  idem_key text,
  lease_seconds integer,
  new_claim_token uuid
)
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
declare
  current_row public.router_attempts%rowtype;
  new_expires_at timestamptz;
begin
  if idem_key is null or btrim(idem_key) = '' then
    raise exception 'idem_key must be a non-empty string'
      using errcode = '22023';
  end if;

  if lease_seconds is null or lease_seconds <= 0 then
    raise exception 'lease_seconds must be a positive integer'
      using errcode = '22023';
  end if;

  new_expires_at := now() + make_interval(secs => lease_seconds);

  insert into public.router_attempts (user_id, idempotency_key, status, claimed_at, claim_token, claim_expires_at)
  values (target_user, idem_key, 'claimed', now(), new_claim_token, new_expires_at)
  on conflict (user_id, idempotency_key) do nothing
  returning * into current_row;

  if found then
    return jsonb_build_object('outcome', 'claimed');
  end if;

  -- Lost the insert race (or a prior attempt already exists): lock the row
  -- and decide what a caller may do with it.
  select *
  into current_row
  from public.router_attempts
  where user_id = target_user
    and idempotency_key = idem_key
  for update;

  if current_row.status = 'completed' then
    return jsonb_build_object(
      'outcome', 'completed',
      'proposal_json', current_row.proposal_json,
      'usage_input', current_row.usage_input,
      'usage_output', current_row.usage_output
    );
  end if;

  -- Claims made before this migration have no stored expiry, so the lease of
  -- this caller decides, as it did then.
  if current_row.status = 'failed'
    or coalesce(
      current_row.claim_expires_at,
      current_row.claimed_at + make_interval(secs => lease_seconds)
    ) <= now()
  then
    update public.router_attempts
    set status = 'claimed',
        claimed_at = now(),
        claim_token = new_claim_token,
        claim_expires_at = new_expires_at,
        proposal_json = null,
        usage_input = null,
        usage_output = null,
        completed_at = null
    where user_id = target_user
      and idempotency_key = idem_key;

    return jsonb_build_object('outcome', 'claimed');
  end if;

  return jsonb_build_object('outcome', 'in_progress');
end;
$$;

create function public.router_attempt_complete(
  target_user uuid,
  idem_key text,
  new_proposal_json text,
  new_usage_input integer,
  new_usage_output integer,
  expected_claim_token uuid
)
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
declare
  current_row public.router_attempts%rowtype;
begin
  if new_proposal_json is null or btrim(new_proposal_json) = '' then
    raise exception 'new_proposal_json must be a non-empty string'
      using errcode = '22023';
  end if;

  if new_usage_input is null or new_usage_input < 0 or new_usage_output is null or new_usage_output < 0 then
    raise exception 'new_usage_input and new_usage_output must be non-negative integers'
      using errcode = '22023';
  end if;

  update public.router_attempts
  set status = 'completed',
      proposal_json = new_proposal_json,
      usage_input = new_usage_input,
      usage_output = new_usage_output,
      completed_at = now()
  where user_id = target_user
    and idempotency_key = idem_key
    and claim_token is not distinct from expected_claim_token
    and status = 'claimed'
  returning * into current_row;

  if not found then
    select *
    into current_row
    from public.router_attempts
    where user_id = target_user
      and idempotency_key = idem_key;
  end if;

  if current_row.status = 'completed' then
    return jsonb_build_object(
      'outcome', 'completed',
      'proposal_json', current_row.proposal_json,
      'usage_input', current_row.usage_input,
      'usage_output', current_row.usage_output
    );
  end if;

  raise exception 'router attempt for user % and key % is not claimed by this caller', target_user, idem_key
    using errcode = '55000';
end;
$$;

-- Returns whether the caller's claim was released.
create function public.router_attempt_fail(
  target_user uuid,
  idem_key text,
  expected_claim_token uuid
)
returns boolean
language plpgsql
security invoker
set search_path = public
as $$
begin
  update public.router_attempts
  set status = 'failed'
  where user_id = target_user
    and idempotency_key = idem_key
    and claim_token is not distinct from expected_claim_token
    and status = 'claimed';

  return found;
end;
$$;

-- The original signatures, for callers that do not send a token.
create or replace function public.router_attempt_claim(
  target_user uuid,
  idem_key text,
  lease_seconds integer default 30
)
returns jsonb
language sql
security invoker
set search_path = public
as $$
  select public.router_attempt_claim(target_user, idem_key, lease_seconds, null::uuid);
$$;

create or replace function public.router_attempt_complete(
  target_user uuid,
  idem_key text,
  new_proposal_json text,
  new_usage_input integer,
  new_usage_output integer
)
returns jsonb
language sql
security invoker
set search_path = public
as $$
  select public.router_attempt_complete(
    target_user, idem_key, new_proposal_json, new_usage_input, new_usage_output, null::uuid
  );
$$;

create or replace function public.router_attempt_fail(
  target_user uuid,
  idem_key text
)
returns void
language sql
security invoker
set search_path = public
as $$
  select public.router_attempt_fail(target_user, idem_key, null::uuid);
$$;

revoke execute on function public.router_attempt_claim(uuid, text, integer, uuid) from public, anon, authenticated;
grant execute on function public.router_attempt_claim(uuid, text, integer, uuid) to service_role;

revoke execute on function public.router_attempt_complete(uuid, text, text, integer, integer, uuid) from public, anon, authenticated;
grant execute on function public.router_attempt_complete(uuid, text, text, integer, integer, uuid) to service_role;

revoke execute on function public.router_attempt_fail(uuid, text, uuid) from public, anon, authenticated;
grant execute on function public.router_attempt_fail(uuid, text, uuid) to service_role;

-- The function answers 503 until PostgREST knows the overloads.
notify pgrst, 'reload schema';
