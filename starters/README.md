# Starters

Minimal templates for a new Pickforge product. Each one shows a primary action, loading, a recoverable failure, Retry, success and reduced motion with the shared design package for its stack. No starter copies token values or animation code.

| Target | Shared package | Pin in the starter |
| --- | --- | --- |
| `web` | `@pickforge/brand` | npm `0.15.0`, exact |
| `flutter` | `pickforge_brand` | Git `ref` `8723b77d0601d27aef4b5bae9158ebbbad2ccb44` (v0.1.0) |
| `rust-cli` | `pickforge-cli-ui` | Git `rev` `c4a883edee3f4abc329d733bdd2587d1401be683` (v0.1.0) |
| `rust-native` | `pickforge-ui-tokens` | Git `rev` `97497438f04d582b9c78fdc0726eaa0fef3f06cf` (v0.1.0) |

All four packages carry the same `tokens/design-tokens.v3.json` snapshot, branding-visual v3.2.0. `scripts/check-starters.mjs` fails when the four copies differ by a single byte.

Create a product with one or more targets. The command never writes into a folder that has content.

```sh
node scripts/scaffold-starter.mjs --target rust-cli \
  --name "Pickforge Example" --slug example --symbol "E" --portrait Example --out ~/Projects/example
node scripts/scaffold-starter.mjs --targets web,rust-cli \
  --name "Pickforge Example" --slug example --symbol "E" --portrait Example --platforms linux,macos --out ~/Projects/example
```

One target lands at the root of `--out`. Several targets land in `--out/<target>/`, with a root `AGENTS.md` that states the reuse rule once and names each package. Placeholders are `{{PRODUCT_NAME}}`, `{{PRODUCT_SLUG}}`, `{{SYMBOL}}`, `{{PORTRAIT}}` and `{{PLATFORMS}}`. `{{PRODUCT_SNAKE}}` comes from the slug for Dart package names. Each generated folder is standalone. Its `AGENTS.md` links only to the public branding-visual guide and never to a sibling checkout.

The pins above are the supported versions for new products. A starter moves to a new package release in the PR that updates `PINS` in `scripts/check-starters.mjs`, so CI proves the new pin.

To upgrade a product, read the package changelog and its migration notes first. For `@pickforge/brand` they are in the package README, such as "Migrating to 0.15". For the Git packages they are in the tagged release and its PR. Change one pin per PR, run the product checks from its `AGENTS.md`, and note visual changes in the PR. To revert, restore the previous pin and lock file in a new PR. Never point a product at a local folder, even for a test. Test an unreleased package change through a Git commit instead.

PR review checks reuse. A reviewer confirms that new screens, controls, icons and animations come from the shared package or the catalogue. A missing shareable variant goes into the shared package first and is consumed from a release. A product may keep an intentional visual exception only when its PR names the exception, the reason and the catalogue entry it departs from.

Known gaps: `pickforge-cli-ui` v0.1.0 knows only shipped products, so the CLI starter shows the `Talanton` signature until the product adds its own `Product` variant. `@pickforge/brand` 0.15.0 is merged on `main` and awaits npm publication (until published, test a scaffolded web app with a tarball packed via `bun pm pack` from `packages/brand`). `@pickforge/brand` ships only the Lasca painter, so product bust portraits are painters in the app.

`.github/workflows/starters.yml` runs the check script, scaffolds each target into a temporary folder, and runs its format, lint, test or build gate. For `web`, CI installs the unchanged generated manifest directly from npm once `@pickforge/brand@0.15.0` is published, and validates via a packed tarball (`bun pm pack`) matching the exact pinned version until publication.
