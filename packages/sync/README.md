# @pickforge/sync

UI-free settings sync helpers for Pickforge apps.

## Usage

```ts
import { pullAll, pushGroup } from "@pickforge/sync";

const records = await pullAll({ supabase, userId });

const result = await pushGroup({
  supabase,
  userId,
  group: "appSettings",
  payload: nextSettings,
  updatedAt: new Date().toISOString(),
});

if (result.status === "stale") {
  await mergeSyncConflict(result.record);
}
```

## Sync semantics

- **Last-writer-wins per group:** Pull on sign-in, then push changed groups with the local edit timestamp. Newer `updatedAt` values replace older rows; stale pushes return the server row so the app can merge or rebase. If the server row is a tombstone, the stale result returns `record: null`.
- **Canonical timestamps:** `updatedAt` is normalized to canonical UTC `YYYY-MM-DDTHH:mm:ss.ffffffZ` for storage and lexicographic LWW comparison. Supply microsecond timestamps when edits can occur within the same millisecond.
- **Tombstones:** `deleteGroup` writes a tombstone with the caller's timestamp instead of hard-deleting the row. Pulls skip tombstoned groups, older pushes return stale, and a newer push clears the tombstone.

## Boundary and security

- **Allowed groups:** Only `appSettings`, `operatorConfig`, `keybindings`, and `remoteBindings` are accepted.
- **Payload sanitization:** `sanitizeSyncPayload` runs on every push and rejects API keys, tokens, secrets, passwords, credentials, absolute local paths, serial-like values, and long mixed-class token strings. `remoteBindings.remoteRoot` may contain absolute POSIX remote-host paths only.
- **v1 storage model:** v1 stores plaintext rows. The client sanitizer is the primary boundary, backed by database checks for unambiguous token formats. End-to-end encryption is deferred past v1; because a server operator can read plaintext rows in v1, secrets are excluded structurally.
- **App responsibilities:** Apps own opt-in UI, per-group toggles, per-machine overrides, and conflict merge strategies for stale writes.
