---
read_when: Changing artifact collection, signing or updater feeds
paths:
  - "packages/tauri-release/**"
  - "packages/tauri-updater/**"
  - "RELEASING.md"
  - ".github/workflows/**"
---

# Releases

- Start feed generation in a clean directory with the app release config. Reject orphan signatures and duplicate basenames before writing URLs.
  [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525597472) [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525617555) [PR #20 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/20#discussion_r3555370060) [PR #20 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/20#discussion_r3555370065) _Enforced:_ review

- Derive the target from the actual OS, CPU and installer type. Keep package targets distinct from the default AppImage. Reject unknown architectures.
  [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525662814) [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525682852) [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525682854) _Enforced:_ review

- Validate the generated feed as well as its inputs. Preserve prerelease and build metadata when comparing versions. Check calendar dates when a publication date is present.
  [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525662817) [PR #1 · 2026-07-05](https://github.com/pickforge/pickforge-platform/pull/1#discussion_r3525682857) [PR #11 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/11#discussion_r3548713214) _Enforced:_ review

- Clear stale signature output before signing. Verify the new output exists at the path the signer actually used.
  [PR #11 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/11#discussion_r3548713218) [PR #11 · 2026-07-09](https://github.com/pickforge/pickforge-platform/pull/11#discussion_r3548761044) _Enforced:_ review
