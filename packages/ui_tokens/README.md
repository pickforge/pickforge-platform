# `pickforge-ui-tokens`

Shared Marble and Ember (`v3.4.0`) native visual primitives for Rust desktop apps (Brontes softbuffer viewer and Lalia GTK4 layer-shell overlay).

- Zero GTK, winit, softbuffer, or CLI dependencies (`std` only).
- Token source: [`design-tokens.v3.json`](../brand/tokens/design-tokens.v3.json) v3.4.0.
- Includes semantic RGB tokens, radii, spacing, `ease-forge` reversible transitions, 8 fps Bayer 4x4 constants, 11-bar voice visual state machine (visual behavior only), Brontes takeover state machine, and single-line live caption tail trimmer.

The opt-in `controls` module supplies `Density` for spacing, type and minimum targets.
Use `Indicator::slide` from the current bounds when a selector or tab changes direction.
Pass the local click position to `reveal_radius` for a switch fill.
Use `ProgressRing::new` for the arc, percentage and check strokes.
With reduced motion, pass the final fraction to slides and fills and set the ring's reduced flag.
The [GTK gallery](../../examples/rust-brand) owns input, timing and rendering.

For GTK 4, append `controls::gtk_css()` after defining the host palette.
Use the matching `Colors` constants for `@pf_ground`, `@pf_ink`, `@pf_muted`, `@pf_marble`, `@pf_on_marble`, `@pf_ember` and `@pf_error`.
Map `@pf_black` to `BRAND_BLACK`, `@pf_raised` to `SURFACE_1` and `@pf_surface` to `SURFACE_2`.

Set `.pf-controls` on a container with a 15px-equivalent inherited font.
Add `.dense` to that container for Compact and `.reduced` on an ancestor for reduced motion.
Use `button.primary` for the main action and `.feedback` on a disabled button showing its result.
Overlay a non-targetable `.floating` label after the entry. Toggle `.empty` on the label and `.invalid` on the entry.
The host draws the selection under grouped buttons in `.options` and adds `.density` to the selector only.
