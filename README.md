# Pickforge Platform

Shared platform packages and Supabase resources for Pickforge desktop apps and developer tools.

## Packages

- [`@pickforge/auth`](packages/auth/README.md): UI-free Supabase Auth wrapper and entitlement reader.
- [`@pickforge/billing`](packages/billing/README.md): UI-free Stripe billing and credit-ledger helpers.
- [`@pickforge/brand`](packages/brand/README.md): Framework-neutral CSS tokens, fonts, reset, and primitives.
- [`@pickforge/edge-shared`](packages/edge-shared/README.md): Deno-compatible helpers for Pickforge Supabase Edge Functions.
- [`@pickforge/flags`](packages/flags/README.md): UI-free feature-flag registry for release gating.
- [`@pickforge/pickcheck`](packages/pickcheck/README.md): Cross-harness function complexity checks and completion gates.
- [`@pickforge/sync`](packages/sync/README.md): UI-free settings sync helpers with last-writer-wins conflict handling.
- [`@pickforge/tauri-release`](packages/tauri-release/README.md): CLI and library helpers for signed Tauri releases and updater feeds.
- [`@pickforge/tauri-updater`](packages/tauri-updater/README.md): Update controller and `<pickforge-update-dialog>` Web Component for Tauri apps.

Shared database migrations and platform Edge Functions live in [`supabase/`](supabase/README.md).

Desktop apps update from signed Tauri artifacts and signed `latest.json` feeds. Stable releases are tag-driven; nightly builds publish to a separate opt-in feed.

## Design system

The design tokens, component rules and offline catalogue live in [`design/`](design/README.md).

## Compare approved controls

Open Approved in the [Flutter](packages/flutter_brand/example/README.md), [Web](examples/web-brand/README.md) or [Rust/GTK](examples/rust-brand/README.md) gallery. Each gallery runs locally with sample data.

In General, edit the name and switch on notifications. Try Compact, then return to Original. Save the changes, edit again and cancel. The form should restore the saved values. Watch the active button for the result.

In Downloads, start Lalia Small. Switch tabs and return while the transfer runs. Press Escape to cancel. Run it again to see the ring turn into a check. Try the same steps with Reduce motion on.

## Releasing

Release steps and common pitfalls for every Tauri app and PickCheck live in [`RELEASING.md`](RELEASING.md).

## CI conventions

These rules apply to every workspace repo, including new repos from day one:

- Pin `bun-version` in all workflows; never use `latest`. Current pin: `1.3.12`.
  To bump the pin, run `grep -rn bun-version ~/Projects/Pickforge/*/.github/workflows/*.yml`, update every match in the same wave (one PR per repo), and update this line.
- Include `Swatinem/rust-cache@v2` in every Rust workflow, **including release** (uncached release builds took 12-35 min; cached builds take 5-8 min). Repos whose Cargo manifest lives under `src-tauri/` instead of a root workspace need `with: workspaces: src-tauri`.
- Run tagged releases through the shared `@pickforge/tauri-release` pipeline described in [`RELEASING.md`](RELEASING.md).

## Commands

```bash
bun install
bun run build
bun run test
bun run typecheck
```

All packages publish publicly under the `@pickforge` npm scope.
