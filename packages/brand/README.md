# @pickforge/brand

Framework-neutral Pickforge CSS tokens, fonts, reset, components, and a portrait controller. It follows the studio design system v3.4.0 in [pickforge/branding-visual](https://github.com/pickforge/branding-visual/blob/main/CATALOGUE.md).

## Usage

Import the main stylesheet in your app entry point:

```css
@import "@pickforge/brand/global.css";
```

Sites and apps that only need the variables can import `tokens.css` alone. Add the shared web primitives after it:

```css
@import "@pickforge/brand/tokens.css";
@import "@pickforge/brand/components.css";
```

PickGauge and PickScribe can start with the unprefixed compatibility sheet:

```css
@import "@pickforge/brand/compat-unprefixed.css";
```

Canonical custom properties use the `--pf-*` prefix. `tokens.css` also defines the v3.4 names from `design-tokens.v3.json`: `--color-*`, `--radius-*`, `--duration-*`, `--stagger-step`, `--ease-forge`, `--ease-editorial`, `--font-display` and `--font-mono`. They alias the `--pf-*` values, so the light theme and reduced motion apply to both.

`components.css` holds `.pf-btn` (`--primary`, `--secondary`, `--ember`), `.pf-selector`, `.pf-row`, `.pf-field` with `.pf-field-error`, `.pf-command`, `.pf-progress`, `.pf-error-inline` and `.pf-panel`. It uses only tokens. Markup, copy and app logic stay in each app. See `examples/web-brand` in this repository for an Astro and Svelte page that uses them.

Load `@pickforge/brand/controls.css` after `components.css` and wrap controls in `.pf-controls`. Set `data-density="compact"` for 0.9375 rem text and 12 px gaps. Original uses 1 rem text and 16 px gaps. Both follow the root font size. Use `--pf-control-gap` for layout. Targets stay at least 48 px tall. The presence of `data-reduced` also disables motion.

Use `.pf-selector` with `role="tablist"` and `aria-selected` tabs for an underline. For both tabs and radio groups, set `data-direction="backward"` on the selector when the index decreases. Remove it when the index increases. Import `selectionIndex(key, index, count, tabs)` from `@pickforge/brand/controls` to move selection and focus. It returns `undefined` for unhandled keys. Pass `true` for horizontal tabs.

Wrap a required or optional `.pf-field-input` with a blank placeholder and a following caption span in a `label.pf-floating`. For a switch, use a `button.pf-switch` with `role="switch"`, `aria-checked`, text and an empty span. Call `switchOrigin(event)` from the same module before toggling. Set `--pf-progress` from 0 to 1 on `.pf-ring`. Its inner span holds the mark or an SVG check with `pathLength="1"`. See [Controls](../../examples/web-brand/src/components/Approved.svelte) for markup and button feedback.

`@pickforge/brand/portrait` exports `createPortraitController`. It draws a painter's luminance field as a Bayer 4x4 dither at 8 fps. It keeps a pre-dithered still until the first frame, stops offscreen, and draws one static frame under reduced motion, again on each scroll-in. `createLascaPainter` draws the Lasca mark. Bust painters come from each app.

```ts
import { createLascaPainter, createPortraitController } from "@pickforge/brand/portrait";

const lasca = createPortraitController({ canvas, still, painter: createLascaPainter() });
lasca.start();
lasca.setState("needs-you");
```

## Design tokens

`tokens/design-tokens.v3.json` is a pinned copy of the branding-visual source, version 3.4.0. The package build and test run `scripts/check-tokens.mjs`, which fails when `tokens.css` drifts from the snapshot. They need no network and no sibling checkout. To adopt a new token release, export the file from its tagged branding-visual commit, then run `bun run sync:tokens <path>` and fix any reported drift.

## Migrating to 0.17

Use Geist Sans with tabular figures for labels, states, times and metrics. Reserve `.pf-mono` and `--pf-font-mono` for code, commands and terminal output. `fonts.css` imports IBM Plex Mono 400 and 500 from Fontsource under the [SIL Open Font License 1.1](src/IBM-Plex-Mono-LICENSE.txt).

## Migrating to 0.16

The default `:root` now uses the v3.3 warm bronze app surfaces and calm app motion.

| Token | 0.15 | 0.16 |
| --- | --- | --- |
| `--pf-surface` | `#0a0a0b` | `#222225` |
| `--pf-surface-1` | `#0f0f11` | `#352c29` |
| `--pf-surface-2` | `#17171a` | `#353538` |
| `--pf-text-low` | `#8b8b93` | `#bdb6b1` |
| `--pf-error` | `#ff6b5c` | `#f2777a` |
| `--pf-dur-press` | `140ms` | `190ms` |
| `--pf-dur-state` | `220ms` | `360ms` |
| `--pf-dur-panel` | `340ms` | `560ms` |
| `--pf-ease-forge` | `cubic-bezier(0.16, 1, 0.3, 1)` | `cubic-bezier(0.28, 0.76, 0.24, 1)` |

New tokens are `--pf-brand-black`, `--pf-group`, `--pf-field`, `--pf-selection` and `--pf-ease-editorial`, with `--color-brand-black`, `--color-group`, `--color-field`, `--color-error` and `--ease-editorial`. `--color-selection` is now the selected-row fill `#51423b`. `--color-scrim` mixes brand black. `.pf-field-input` fills with `--pf-field` and the `.pf-progress` track uses `--pf-group`.

Put `data-surface="editorial"` on `<html>` or a section for the pickforge.dev and brand plate preset. It restores the black canvas (`#0a0a0b`, `#0f0f11`, `#17171a`), muted `#8b8b93`, the ember selection tint, `--pf-ease-editorial` and 140/220/340ms. Reduced motion sets durations to 0ms in both presets.

## Migrating to 0.15

These `--pf-*` values changed to match v3.2 and pickforge.dev.

| Token | 0.14 | 0.15 |
| --- | --- | --- |
| `--pf-surface-2` | `#141417` | `#17171a` |
| `--pf-text-low` | `#6e6e75` | `#8b8b93` |
| `--pf-hairline` | `rgba(255, 255, 255, 0.08)` | `rgba(255, 255, 255, 0.1)` |
| `--pf-dur-reveal` | `640ms` | `720ms` |

New tokens are `--pf-text-body`, `--pf-marble`, `--pf-on-marble`, `--pf-on-ember`, `--pf-font-display`, the `--pf-radius-*` roles from `card` to `focus`, `--pf-focus-width`, `--pf-focus-offset`, `--pf-row-min-h`, `--pf-control-min-h`, and `--pf-dur-press`, `-state`, `-panel`, `-media`, `-hero`, `-stagger` and `-copy-feedback`. Prefer them for new work.

Every older token stays. `--pf-dur-micro`, `-fast`, `-standard` and `-slow`, `--pf-text-med`, `--pf-surface-3`, `--pf-radius-sm` to `-xl`, the glow and shadow tokens, and the light theme keep their values. Replace them with the v3.2 roles as each screen migrates.

`compat-unprefixed.css` keeps its aliases unchanged. It loads after `tokens.css`, so its `--radius-card` (14px), `--radius-pill`, `--ease-forge`, `--font-sans` and `--font-mono` win over the canonical names. Apps on the compatibility sheet keep their current card radius until they move to `tokens.css`.

`--pf-font-display` names GFS Didot with Bodoni Moda and Georgia fallbacks. `fonts.css` does not bundle it. Load GFS Didot in the app, or embed it in offline pages as Review Tutor does.
