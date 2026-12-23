# {{PRODUCT_NAME}}

Rust starter for a native Pickforge app without a UI toolkit. It drives one action through loading, failure, Retry and success with shared colors and `ease-forge` transitions. Pick the window or overlay crate for {{PLATFORMS}} in the product.

| Field | Value |
| --- | --- |
| Name | {{PRODUCT_NAME}} |
| Slug | `{{PRODUCT_SLUG}}` |
| Symbol | {{SYMBOL}} |
| Portrait | {{PORTRAIT}} |
| Platforms | {{PLATFORMS}} |

```sh
cargo run
REDUCED_MOTION=1 cargo run
cargo test
```

Colors, durations and `Transition` come from `pickforge-ui-tokens`. Voice and takeover surfaces reuse its `VoiceVisualState` and `TakeoverViewState`. Under reduced motion every transition is instant. `pickforge-ui-tokens` is pinned to a Git commit of pickforge/pickforge-platform in `Cargo.toml`. Commit `Cargo.lock`. The canonical design guide is [CATALOGUE.md](https://github.com/pickforge/pickforge-platform/blob/main/design/CATALOGUE.md).

Release builds and signing run in CI on a `v*` tag, and releases stay drafts until a person publishes them. Draft release notes in `docs/releases/UNRELEASED.md`. When the product ships an installer, the copy on pickforge.dev must match `scripts/install.sh`. Studio tooling discovers installed products, so do not register {{PRODUCT_SLUG}} by hand anywhere. Keep local data in `~/.pickforge/{{PRODUCT_SLUG}}/` or the OS standard directories.
