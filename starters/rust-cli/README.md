# {{PRODUCT_NAME}}

Rust command-line starter for a Pickforge tool. `{{PRODUCT_SLUG}} run` prints factual stages. `--fail` shows a recoverable failure with its recovery step. `--json` prints one undecorated JSON object. The first interactive run prints the Lasca signature once.

| Field | Value |
| --- | --- |
| Name | {{PRODUCT_NAME}} |
| Slug | `{{PRODUCT_SLUG}}` |
| Symbol | {{SYMBOL}} |
| Portrait | {{PORTRAIT}} |
| Platforms | {{PLATFORMS}} |

```sh
cargo run -- --help
cargo run -- run
cargo run -- run --fail
cargo run -- run --json
NO_COLOR=1 cargo run -- run
cargo test
```

Color, signature, first-launch state and stage lines come from `pickforge-cli-ui`. It honors `NO_COLOR`, `TERM=dumb`, `REDUCED_MOTION`, `CI` and non-terminal output. `pickforge-cli-ui` is pinned to a Git commit of pickforge/pickforge-platform in `Cargo.toml`. Commit `Cargo.lock`. The signature shows a product that `pickforge-cli-ui` knows. Add a {{PRODUCT_NAME}} variant to its `Product` enum, bump the `rev`, and switch `SIGNATURE` in `src/main.rs` before the first release. The canonical design guide is [CATALOGUE.md](https://github.com/pickforge/pickforge-platform/blob/main/design/CATALOGUE.md).

Release builds and signing run in CI on a `v*` tag, and releases stay drafts until a person publishes them. Draft release notes in `docs/releases/UNRELEASED.md`. When the product ships an installer, the copy on pickforge.dev must match `scripts/install.sh`. Studio tooling discovers installed products, so do not register {{PRODUCT_SLUG}} by hand anywhere. Keep local data in `~/.pickforge/{{PRODUCT_SLUG}}/` or the OS standard directories.
