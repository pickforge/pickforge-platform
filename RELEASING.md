# Releasing a Pickforge app

CI builds and signs releases when a `v*` tag is pushed (`release.yml`). Never build release artifacts locally. Every desktop app releases through `@pickforge/tauri-release` using `<app>.release.json` at the repo root. The GitHub release stays a draft until a human publishes it.

## 1. Prepare the release PR

- Draft release notes from `docs/releases/UNRELEASED.md`.
- Bump the app manifests and the matching Cargo lockfile together. Check the repo's Cargo layout: PickForge and PickScribe also have a root `Cargo.toml`; PickGauge keeps its lockfile under `src-tauri/`.
- Check `gh issue list --label flagged`. To enable a flag in this release, change its `default` in the PR, list the flipped flags in the release notes, and check off "enabled in vX.Y.Z" on their issues.
- Open the PR titled `chore: release vX.Y.Z`.

## 2. Tag the release

```bash
git checkout main && git fetch && git pull --ff-only
git log -1        # must be the merged release PR
git tag vX.Y.Z && git push origin vX.Y.Z
```

## 3. Watch the workflow

```bash
gh run list --workflow=release.yml --limit 1
gh run watch <run-id>
```

If linuxdeploy downloads fail with HTTP 429, rerun failed jobs with `gh run rerun <run-id> --failed`. A cancelled run may already have created the draft and uploaded partial assets. The rerun reuses that draft, so inspect step 4 carefully.

## 4. Verify the draft

```bash
gh release view vX.Y.Z --json assets --jq '.assets[].name'
```

Confirm all three checks:

- Every asset listed in `collect.patterns` and `updater.requiredPlatforms` of `<app>.release.json` is present.
- No assets from an older version appear in the draft. Ask before removing or replacing release assets.
- Every URL in `latest.json` points to `vX.Y.Z`. A bad `latest.json` breaks updates for all existing users.

If a broken `latest.json` needs repair, get approval first, then rebuild it in a fresh scratch directory:

```bash
gh release download vX.Y.Z --dir release-assets --pattern '*'
bun run pickforge-tauri-release generate-latest-json \
  --config <app>.release.json --assets-dir release-assets --version X.Y.Z \
  --download-base-url "https://github.com/pickforge/<app>/releases/download/vX.Y.Z" \
  --out latest.json
bun run pickforge-tauri-release verify-latest-json --input latest.json
gh release upload vX.Y.Z latest.json --clobber
```

Always pass `--config`: the CLI defaults to `pickforge.release.json`.

## 5. Hand off

Share the draft release URL and a summary of what you verified. After the release is published, reset `docs/releases/UNRELEASED.md`.

## PickCheck

PickCheck is a CLI rather than a Tauri app. Its `release.yml` builds five archives with `cargo-dist`, signs `update.json` for `pickcheck update`, and creates the draft release. Steps 1 through 5 still apply, using `Cargo.toml` and the `pickcheck-core` pin in `crates/cli/Cargo.toml` as the manifests. Verify that the draft contains all five archives, `sha256.sum`, `update.json`, and `update.json.minisig`.

After the GitHub release is published, update the npm package pin in this repo:

```bash
bun packages/pickcheck/tools/bump-pin.ts
```

This script reads the latest published release, verifies its files, and updates the default download tag and `@pickforge/pickcheck` package version. Open a PR titled `feat(pickcheck): download the vX.Y.Z binary by default`. After it merges, a human runs the `Publish Packages` workflow. Until publication, the legacy package still points to the previous binary. The standalone installer uses the published release manifest.

## Gotchas

- **Bundle paths differ by repo:** PickForge and PickScribe are Cargo workspaces (`target/release/bundle`); PickGauge is not (`src-tauri/target/release/bundle`). Treat `collect.artifactRoot` in `<app>.release.json` as authoritative.
- **Package versions are independent:** `.github/workflows/publish.yml` publishes each unpublished package version and skips versions already on npm. Bump every changed package and any affected internal dependency ranges.
- **Signing keys:** CI signs releases using `TAURI_SIGNING_PRIVATE_KEY`. Local updater keys live in `~/.pickforge-keys`. Never move or print them.
- **CI is authoritative:** Local checks are preflight only. If a failure repeats twice in a row, do not assume it is transient; read the full log.
