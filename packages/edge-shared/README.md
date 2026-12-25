# @pickforge/edge-shared

Deno-compatible helpers for Pickforge Supabase Edge Functions. Clients are injected structurally so app functions can pass Supabase service clients without coupling this package to a specific SDK import.

## Hosted router helpers

`assertRouteRequest` validates the hosted-router wire shape: `commandText` plus optional `context.projectName`, `context.chatNames`, and `context.widgetLabels`. User-authored `commandText` passes through unchanged. Attached context is checked against local paths, host identifiers, tailnet IPs, and long serial-like tokens, returning `boundary_violation` if any appear.

`createOperatorRouterHandler` combines bearer-token authentication, request boundary validation, a durable pre-provider claim, idempotent credit debiting, and an injected chat completion:

- Work is claimed durably (`claimRouteAttempt`) before invoking the model provider, so at most one caller invokes the provider and debits credits for a given idempotency key.
- `completeRouteAttempt` and `failRouteAttempt` record the outcome; an expired lease can be recovered by a later caller.
- Replaying an already-debited idempotency key returns the stored proposal (`findDebitedRouteResult`, including rows created before the durable claim table existed) without calling the model again.
- Hosted routing allows up to 10 uncached attempts per user per 10-second window.

HTTP responses:

- `200`: routing proposal.
- `402`: insufficient credits.
- `409`: `attempt_in_progress` (another active claim owns this key; retry later).
- `429`: `rate_limited`.
- `4xx`: authentication or request boundary errors.
- `503`: `hosted_routing_unavailable` from the hosted `operator-router` when the database does not have the claim token migration yet, or PostgREST has not loaded it (nothing is claimed or debited, and the provider is not called; retry after the seconds in `Retry-After`).
- `504`: `provider_timeout` from the hosted `operator-router` (nothing is debited; retry with the same key).
- `5xx`: server or provider failures.

After a provider failure or timeout the hosted `operator-router` releases the claim, so a client can retry at once. If it could not release the claim, the response has a `Retry-After` header with the seconds to wait; an earlier retry may get `409`.

## Usage

```ts
import { createClient } from "npm:@supabase/supabase-js@2";
import {
  EdgeSharedError,
  debitCredits,
  getUserFromRequest,
  jsonResponse,
  newIdempotencyKey,
  requireEntitlement,
} from "npm:@pickforge/edge-shared@0.7.0";

Deno.serve(async (req) => {
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { autoRefreshToken: false, persistSession: false } },
  );

  try {
    const { userId } = await getUserFromRequest({ supabase, req });
    await requireEntitlement({ supabase, userId, key: "render" });

    const requestId = new URL(req.url).searchParams.get("request_id") ?? "";
    const debit = await debitCredits({
      supabase,
      userId,
      amountCents: 25,
      reason: "Render job",
      idempotencyKey: newIdempotencyKey("render", requestId),
    });

    if (debit.duplicate) {
      return jsonResponse(200, { duplicate: true });
    }

    const output = await runWork();
    return jsonResponse(200, { balance: debit.balance, output });
  } catch (error) {
    if (error instanceof EdgeSharedError) {
      return jsonResponse(error.code === "unauthorized" ? 401 : 403, { error: error.code });
    }

    return jsonResponse(500, { error: "internal_error" });
  }
});
```

## Prerequisites

- Apply the platform Supabase migrations, including `20260712193633_checkout_deletion_lifecycle.sql`. Apply `20261225000000_router_attempt_claim_token.sql` before deploying `operator-router`: until then the new function answers `503`. The function deployed before it keeps working on the migrated database.
- Use `SUPABASE_SERVICE_ROLE_KEY` only inside server-side Edge Functions.
- Deploy app Edge Functions with `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` configured.

## Hosted function environment

- **`operator-router`:** Requires `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, and `OPENAI_API_KEY`. Optional variables: `OPENAI_ROUTER_MODEL` (default `gpt-5.4-mini`), `OPENAI_BASE_URL` (default `https://api.openai.com/v1`), `ROUTER_CREDIT_COST_CENTS` (default `2`), and `ROUTER_ATTEMPT_LEASE_SECONDS` (default `30`, limited to 10 to 120; the provider call stops 5 seconds before the lease ends, so it always ends before the 150-second Edge Runtime idle limit). It sets `verify_jwt = false` because `getUserFromRequest` verifies the bearer token inside the handler; the service-role client is used only for the debit RPC.
- **`create-credit-checkout`:** Requires `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `STRIPE_SECRET_KEY`, `STRIPE_PRICE_PACK_10`, `STRIPE_PRICE_PACK_25`, `STRIPE_PRICE_PACK_50`, `CHECKOUT_SUCCESS_URL`, and `CHECKOUT_CANCEL_URL`. Accepts `{ "pack": "p10" | "p25" | "p50" }`.
- **`delete-account`:** Also requires `STRIPE_SECRET_KEY`. It fences checkout first, expires all collected registered and customer-scoped open Sessions, and runs a bounded registry discovery fixpoint. Once discovery stabilizes, a database finalizer acquires the same per-user advisory lock used by registration and reconciliation, rejects any unsafe row, and prevents later registrations from creating pending work. Stripe customers are deleted only after locked finalization; if stabilization or finalization fails, both Stripe customers and auth records stay intact and the endpoint returns a retryable `deletion_incomplete` error.
  - Requesting deletion is terminal: once fenced, checkout stays disabled and the endpoint is retry-only until all cleanup or refunds finish and auth deletion succeeds.
  - Registry state `open` means "registered and not yet reconciled or durably marked expired"; it does not assert that Stripe still reports the Session as open.

The lifecycle-aware helpers require publishing version `0.9.0` before deploying functions that import them. `isCheckoutDeletionFenced`, `registerCheckoutSession`, and `markCheckoutSessionExpired` wrap the `checkout_lifecycle_is_deletion_fenced`, `checkout_lifecycle_register_session`, and `checkout_lifecycle_mark_expired` RPCs used by `createRegisteredCheckoutSession`'s callbacks so Checkout Session adapters never re-implement that RPC contract.

## Cross-repo imports

Supabase `_shared/` relative imports work only within a single functions directory. Because app-specific Edge Functions live in separate repos, shared utilities ship as `@pickforge/edge-shared` and are imported with `npm:` specifiers.
