# Pickforge design system

| File | What it holds |
| --- | --- |
| [`CATALOGUE.md`](CATALOGUE.md) | Guide to the offline catalogue in [`catalogue/index.html`](catalogue/index.html) |
| [`COMPONENTS.md`](COMPONENTS.md) | Anatomy, states and accessibility of each component |
| [`MOTION-AND-INTERACTION.md`](MOTION-AND-INTERACTION.md) | Durations, curves and reduced motion |
| [`DESIGN-TOKENS.md`](DESIGN-TOKENS.md) | Generated token reference |
| [`design-tokens.v3.json`](../packages/brand/tokens/design-tokens.v3.json) | Token source, read by every package |

## Change a token

1. Edit `packages/brand/tokens/design-tokens.v3.json` and its version.
2. Run `node scripts/sync-design-tokens.mjs --write` to update this folder.
3. Update the packages in the same PR: `packages/brand/src/tokens.css`, `fvm dart run tool/sync_tokens.dart --write` in `packages/flutter_brand`, and the Rust constants in `packages/cli_ui` and `packages/ui_tokens`. Their checks fail while a value or version is out of date.
4. Bump each package that changed.

## Check an app for drift

One checker reads Dart, CSS, Svelte, Astro, HTML, TypeScript, Rust, Kotlin and QML. It finds typed colors and font sizes, stock icons, spinners and sheets, shared token names defined again, and platform revisions other than the pinned one. It does not judge durations, spacing or reduced motion, because text rules get those wrong.

New drift fails. Old drift is compared with the merge base by rule, file and value, so it can only fall. A moved file keeps its old drift. Nothing has to be cleaned first, and there is no baseline file to edit.

1. Copy [`design-check.sh`](design-check.sh) to `scripts/` in the app and run it in the local gate and in a required CI job.
2. Add `design-system.json` to the root. `platform` pins the checker, its tokens and every package from this repository.

```json
{
  "platform": "<full commit of pickforge-platform>",
  "paths": ["app/lib/**"],
  "ignore": [{ "path": "app/lib/theme/**", "reason": "Maps the shared tokens to the app theme" }],
  "exceptions": [
    { "rule": "raw-color", "path": "app/lib/logo.dart", "values": ["Color(0xFF36C5F0)"], "reason": "Slack logo" }
  ]
}
```

A page that cannot load `@pickforge/brand`, such as an offline report, carries the tokens in a block. Add these two comments and run `scripts/design-check.sh --write`. The check fails when the block is edited or belongs to another revision.

```css
/* pickforge tokens: start. Written by design-check --write. */
/* pickforge tokens: end */
```

`--base REF` picks another branch to compare with. `--base-dir DIR` compares with a folder where CI has no history. `--list` prints everything found.
An exception needs a reason, and one that matches nothing fails until it is removed.

A pull request that checks fewer files, adds an ignore or adds an exception fails with `LOOSENED`, also when it adds the first `design-system.json`. Only the owner accepts that, by merging it with the check red. Runs on the main branch pass `--accepted`, so the merged choice does not fail again:

```yaml
- run: sh scripts/design-check.sh --base "$BASE" $ACCEPTED
  env:
    BASE: ${{ github.event.pull_request.base.sha || github.event.before || 'HEAD' }}
    ACCEPTED: ${{ github.event_name != 'pull_request' && '--accepted' || '' }}
```

The checkout needs the full history (`fetch-depth: 0`). `platform` has to be a commit on the main branch of this repository.

Bump `@pickforge/brand` when you change the checker. The automation that updates the apps follows package versions.

## License

The Lasca and the Calliope portraits in `catalogue/assets/` are Pickforge brand artwork under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Everything else here follows the repository [license](../LICENSE).
