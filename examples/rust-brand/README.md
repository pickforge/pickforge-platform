# Rust interaction gallery

Use a desktop with GTK 4.12 or later, the GTK development headers, pkg-config and stable Rust.
On Ubuntu 24.04 the GTK package is `libgtk-4-dev`. On Arch it is `gtk4`.

Run from this directory.

```sh
cargo run --locked
cargo run --locked -- --component button
cargo run --locked -- --scenario block
```

Compare the same entry in [Flutter](../../packages/flutter_brand/example/README.md) and [Web](../web-brand/README.md).
Use the sidebar or the picker in a narrow window. Reset restarts the current sample.
Reduce motion keeps drafts and selections. Use Tab to move focus and Space or Enter to activate a button.

| Group | Values for `--component` |
| --- | --- |
| Controls | `button`, `field`, `toggle` |
| Navigation | `selector`, `tabs`, `panes` |
| Lists | `row`, `expandable`, `model` |
| Feedback | `progress`, `steps`, `retry` |
| Decisions | `panel`, `decision` |
| Artwork | `portrait`, `statue`, `lasca` |

In testing simulates Lalia downloads in memory. Escape cancels an active download.
Choose `normal` for daily use, `setup` for confirmation, `block` for Wi-Fi loss at 50% or `fail` to retry at 80%.
Examples combines the four cases with pause, resume and two conversation drafts.
The Flutter link value `--scenario approved` opens this example. Select Approved in the header to try Controls. Original and Compact keep the same minimum target of 48 logical pixels.
Save stores the name and notification setting in memory. Cancel restores the last save.
Downloads simulates a 466 MB transfer. Press Escape to cancel or Replay to repeat it.
Reset restores the initial form and density and keeps the motion preference.

The gallery uses [native tokens](../../packages/ui_tokens) and GTK controls.
The Forge names identify the corresponding Flutter widgets. These GTK samples are local to the example.
Cairo draws the [Calliope images](../../packages/flutter_brand/example/assets) with simplified lighting and a fixed gaze.
The ruler spans 100 logical pixels. Desktop scaling changes its physical size.
Running Cargo from this directory loads [the Flutter fonts](../../packages/flutter_brand/assets/fonts) through a local Fontconfig file.
To run the binary directly with the same fonts, use `FONTCONFIG_FILE="$PWD/gallery-fonts.conf" target/debug/pickforge-rust-gallery`.
Dialogs, focus and input follow desktop settings.

```sh
cargo fmt --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
```
