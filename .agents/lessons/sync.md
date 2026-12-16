---
read_when: Changing settings sync, validation or timestamp ordering
paths:
  - "packages/sync/**"
  - "supabase/**/*sync*"
  - "supabase/**/*sync*/**"
---

# Sync

- Compare writes atomically on the server at microsecond precision. A tie keeps the first writer. Return the winning row on stale updates and deletes.
  [PR #17 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/17#discussion_r3553175174) [PR #17 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/17#discussion_r3553391900) [PR #17 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/17#discussion_r3553691471) _Enforced:_ review

- Keep a timestamped tombstone after opt-out. A stale device must not restore deleted settings.
  [PR #17 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/17#discussion_r3553175189) _Enforced:_ review

- Validate plain objects, keys and values at both boundaries. Check embedded file paths and labels. Shortcut exceptions must still reject secret prefixes.
  [PR #17 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/17#discussion_r3553175191) [PR #17 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/17#discussion_r3553391911) [PR #17 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/17#discussion_r3553534154) [PR #17 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/17#discussion_r3553691467) _Enforced:_ review
