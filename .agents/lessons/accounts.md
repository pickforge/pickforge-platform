---
read_when: Changing identity, checkout, account lifecycle or metered requests
paths:
  - "packages/auth/**"
  - "packages/billing/**"
  - "packages/edge-shared/**"
  - "supabase/functions/**"
  - "supabase/migrations/**"
---

# Accounts

- Dispose redirect listeners and surface asynchronous errors. Expire the cache at the earliest entitlement expiry and preserve explicit nulls.
  [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525597474) [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525597476) [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525617557) [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525635536) _Enforced:_ review

- Scope each debit to its user. Claim the request before calling the provider so concurrent retries cannot repeat the call or charge.
  [PR #16 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/16#discussion_r3552012008) [PR #26 · 2026-07-10](https://github.com/pickforge/pickforge-platform/pull/26#discussion_r3555999837) _Enforced:_ review

- Handle preflight before parsing the body. Allow the headers the app sends. Distinguish malformed input from a failed database query.
  [PR #26 · 2026-07-10](https://github.com/pickforge/pickforge-platform/pull/26#discussion_r3556112971) [PR #26 · 2026-07-10](https://github.com/pickforge/pickforge-platform/pull/26#discussion_r3555999845) [PR #28 · 2026-07-10](https://github.com/pickforge/pickforge-platform/pull/28#discussion_r3556538062) _Enforced:_ review

- Fetch every ledger page on export. During deletion, reconcile all customers and open sessions before removing the active customer or account.
  [PR #28 · 2026-07-10](https://github.com/pickforge/pickforge-platform/pull/28#discussion_r3556538072) [PR #28 · 2026-07-10](https://github.com/pickforge/pickforge-platform/pull/28#discussion_r3556592366) [PR #28 · 2026-07-10](https://github.com/pickforge/pickforge-platform/pull/28#discussion_r3556686332) _Enforced:_ review

- Recheck the final lifecycle snapshot under lock. Late completions and pending refunds or customer cleanup must prevent premature account removal.
  [PR #34 · 2026-07-12](https://github.com/pickforge/pickforge-platform/pull/34#discussion_r3567201798) [PR #34 · 2026-07-12](https://github.com/pickforge/pickforge-platform/pull/34#discussion_r3567325258) [PR #34 · 2026-07-12](https://github.com/pickforge/pickforge-platform/pull/34#discussion_r3567325260) _Enforced:_ review

- Deduplicate earlier credited purchases before refunding a late checkout. Ignore unrelated refund events before validating checkout fields.
  [PR #34 · 2026-07-12](https://github.com/pickforge/pickforge-platform/pull/34#discussion_r3567390101) [PR #34 · 2026-07-13](https://github.com/pickforge/pickforge-platform/pull/34#discussion_r3572494739) _Enforced:_ review
