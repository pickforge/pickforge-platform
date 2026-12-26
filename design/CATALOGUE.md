# Pickforge Design System Catalogue (`v3.6.0`)

Compact, offline interactive reference in [`catalogue/index.html`](./catalogue/index.html). Open it directly in a browser. It loads only `tokens.css` and `catalogue/assets/` from this folder, with zero network requests.

**On the shared standard**, with the checker in their gate, since 2026-12-25: Panteão and Brontes (its native viewer and Omarchy plugin still use the retired font). **Not yet:** Lalia, Talanton and pickforge.dev, which use older pins or copies and do not run the checker.

## Shared pilot example: Lalia Small model download

Every stack implementation (Web, Flutter, Terminal, Native Rust/GTK) demonstrates the same flow:

1. **Daily use (`normal`)**: Clicking Download runs progress inside the `Small` row. Neighboring rows (`Base`) and scroll position stay fixed. Cancel (`Cancel` button or `Escape`) stops progress and restores the row in place.
2. **First setup (`setup`)**: When no model is installed yet, a dedicated panel opens over the list with Calliope in `needs-you`, an explicit Download action, and Back/Cancel. Returning restores focus to the initiating row control.
3. **Blocking decision (`block`)**: Reaching 50% when Wi-Fi drops switches to a dedicated decision panel asking whether to use mobile data. Choosing Continue resumes in place; Cancel or `Escape` restores the row and focus.
4. **Recoverable failure (`fail`)**: A network error stays in the initiating row with a plain status message (`No connection`) and a direct `Retry` action in the same spot.

## Approved controls

Use the Approved section of the [Flutter](../packages/flutter_brand/example), [Web](../examples/web-brand) and [Rust/GTK](../examples/rust-brand) galleries to compare the same interactions. Each package offers these controls as an opt-in. The host app owns the data and operations.

Start in Original. Compact reduces spacing and type size. Keep targets at least 48 by 48 logical pixels and preserve system text scaling. Switching density or tabs must preserve edits and download progress.

In General, float the label above the value and raise the active field. Make the entire switch row clickable. Spread its new color from the point of contact. Give Save soft corners and keep Cancel quiet. Show progress and the outcome inside the chosen button. Disable competing actions until the operation ends. Cancel restores the saved values.

In Downloads, show a ring, percentage and transferred MB together. Cancel or Escape stops the transfer. At completion, replace the ring with a check in the same space.

Let the selector and tab underline stretch toward the new choice. A second input redirects the indicator from its current position. Keep labels still and keyboard focus visible. With reduced motion, show the destination and feedback immediately without running decorative animations.

## Waits, sheets and notices

Open Ring, Sheet and Notice in the [Flutter gallery](../packages/flutter_brand/example). They replace stock spinners, stock sheets and private banners. Rules are in [COMPONENTS.md](./COMPONENTS.md#103-waits-sheets-and-notices-flutter).

## Flutter assistant characters

Use `ForgeFennec` from `pickforge_brand` for an assistant inside a product. Keep the product mark on launchers and brand surfaces. Keep existing bust choices available where the product supports them.

Run `fvm flutter run --dart-define=FENNECS=true` in `packages/flutter_brand/example`. Select one of 13 characters and try each of the nine states. Toggle Reduce motion during speech.

Use the compact drawing at 24 px and in lists. Set `animate: false` for static picker tiles. Use the illustrated drawing for a larger portrait. Each character has a default coat color. All share charcoal markings by default. Bulldog starts with a white coat. Store choices by character name. The app owns preferences and localized status text.

## Catalogue sections

- **Lalia Small model download**: list row stability, inline progress, dedicated first-setup/blocking panel, focus restoration, interruption, and recoverable failure.
- **Buttons and confirmation**: primary (`marble`), secondary (`surface2`), disabled, circle icon button, and destructive confirmation sheet.
- **Fields and validation**: label, text input on `surface2`, inline validation error with non-color wording and `aria-invalid` / `aria-describedby`.
- **Selection and navigation**: sliding-marble segmented selector (`340ms` editorial, `360ms` app, `--ease-forge`), keyboard-accessible tabs/buttons, and compact menu.
- **Copyable command**: `$ ` IBM Plex Mono install command pill with single-ember copy feedback (`1400ms`), live region announcement, and keyboard focus.
- **Fila components (`v3.4.1`)**: `step-track`, `sliding-marble` with counts, `underline-tabs` (ForgeUnderlineTabs) with count units and a stacked large-text layout, `marble-toggle`, `row` and `expandable-row`, and `decision-stage`, with live states, reduced motion and the one-ember rule. Spec in [`COMPONENTS.md`](./COMPONENTS.md#11-fila-components-v341).
- **Status and lights**: the five status colors on an icon and a word, beside characters that wear the same hues as light.
- **Status, empty state, portraits, and Lasca (`v3.4.2`)**: all 6 bust states (`idle`, `thinking`, `writing`, `needs-you`, `error`, `sleeping`) in both **living marble relief** (`relief`, `0 fps` idle, normal-mapped forge bounce, gaze catchlight, and orbital ember arc) and `8 fps` stepped 1-bit dither, plus the `8 fps` dithered Lasca, pausing offscreen and freezing under reduced motion.

## Screen atlas

Panteão keeps a picture of every screen, state and movement, drawn from its real widgets, and its tests fail when one is missing. The helper and its guide live in the app for now. When a second Flutter app needs it, move the helper here and let both apps use that one. Do not copy it.

## Panteão only

The Flutter pack `ForgeTheme.brasaEditorial()` opts into [Brasa editorial](./DESIGN-TOKENS.md#brasa-editorial-panteão-only).
Use `ForgeBrasaEditorial.softFloat` on the composer.
[Compact buttons and the full decision stage](./COMPONENTS.md#113-panteão-only) are explicit choices.
Every full page uses the same [page frame](./COMPONENTS.md#114-page-frame-panteão-only).
The interactive examples still show Pontilhado.

## Verification controls

The top bar lets reviewers test the live states across:

- Scenario switch (`Daily use`, `First setup`, `Blocking decision`, `Recoverable failure`)
- Reduced motion toggle (instant transitions, frozen `az=225°` / `glow=0.8` marble still frame, full actions intact)
- Large text toggle (`125%` root scale)
- Narrow (`360px`) vs default width frame preview
