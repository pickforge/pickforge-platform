# Supabase

Canonical platform database migrations live in `migrations/`.

`functions/` holds Edge Functions deployed to the shared platform Supabase project. App-specific Edge Functions live in their own app repos and import shared helpers via `npm:` specifiers.

Apply migrations to the target Supabase project before integrating apps. Deploy shared functions to the shared platform project. Because Stripe does not send Supabase JWTs, `stripe-webhook` sets `verify_jwt = false` in `config.toml`; the equivalent CLI flag is:

```sh
supabase functions deploy stripe-webhook --no-verify-jwt
```

Pin `npm:` imports only to versions already on npm. CI runs this check:

```sh
node scripts/check-edge-function-imports.mjs
```

## Local database tests

Run the local database test suite and security advisors:

```sh
supabase db start
PICKFORGE_ALLOW_LOCAL_DB_TESTS=1 bun run test:supabase
supabase db advisors --local --type security --fail-on warn
```

## Launch welcome credit

The first 50 non-anonymous accounts created after the welcome-credit migration receive $1 in credits. The lifetime counter does not decrease if an account is deleted.

Disable the campaign early from an operator SQL session:

```sql
update welcome_credits_private.campaigns
set enabled = false
where campaign_key = 'launch_welcome_first_50';
```

Check campaign status:

```sql
select enabled, issued_count
from welcome_credits_private.campaigns
where campaign_key = 'launch_welcome_first_50';
```
