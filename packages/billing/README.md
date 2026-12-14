# @pickforge/billing

UI-free Stripe billing and credit-ledger helpers for Pickforge apps.

## Usage

Create a Checkout Session for credit purchases:

```ts
import { createCreditCheckoutSession } from "@pickforge/billing";

const session = await createCreditCheckoutSession({
  stripe,
  userId,
  priceId,
  successUrl,
  cancelUrl,
});
```

Verify and process incoming Stripe webhook events:

```ts
import { processStripeEvent, verifyStripeEvent } from "@pickforge/billing";

const event = await verifyStripeEvent({
  payload,
  signature,
  secret: stripeWebhookSecret,
  stripe,
});

const result = await processStripeEvent({
  supabase: serviceRoleSupabase,
  stripe,
  event,
});
```

## Prerequisites

- Apply the billing and checkout lifecycle Supabase migrations before running this package.
- Pass a service-role Supabase client to `processStripeEvent`.
- Always call `verifyStripeEvent` before `processStripeEvent`; event processing trusts the verified input.

## Ledger and lifecycle invariants

- **Ledger balance:** The credit ledger is the source of truth for balances. Every balance is the sum of its ledger rows.
- **Manual vs. lifecycle refunds:** General refunds remain manual v1 operator adjustments. Separately, the lifecycle invariant issues an idempotent full refund if a Checkout Session completes after account deletion is fenced or after its user is already missing, and never grants credits in either case.
- **Pending refunds and shortfall recovery:** Pending or action-required Refunds keep deletion fenced and retryable until signed Refund events confirm aggregate success. Signed events match the durably stored Refund ID. Processing inspects the PaymentIntent's aggregate Refund history, waits while another Refund is nonterminal, and covers any succeeded shortfall by refunding the exact remaining amount with a persisted, attempt-specific idempotency key.
- **Crash recovery and reversals:** Attached Refunds survive crashes, unknown Refunds are ignored, and the lifecycle becomes terminal only when cumulative succeeded Refunds cover the full Checkout amount. If an owned Refund later moves from `succeeded` to `failed` or `canceled`, compensation atomically reopens and claims the next recovery attempt, even after auth or customer deletion.
- **Failed async payments:** `checkout.session.async_payment_failed` marks the registered Session terminal as non-credit `payment_failed`.
- **Late customer cleanup:** After a missing-user refund succeeds, late-customer cleanup stays durable until the webhook deletes the Stripe Customer (or confirms it is already missing) and clears `customer_cleanup_pending`. Replayed or concurrent cleanup calls are idempotent.

## Package boundary

This package is UI-free and secret-free: callers inject the Stripe client, and service-role Supabase clients remain server-side. App UI, offline behavior, and purchase presentation stay in each app repo.
