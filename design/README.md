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

## License

The Lasca and the Calliope portraits in `catalogue/assets/` are Pickforge brand artwork under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Everything else here follows the repository [license](../LICENSE).
