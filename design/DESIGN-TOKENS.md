<!-- Generated from packages/brand/tokens/design-tokens.v3.json (v3.6.0). Run `node scripts/sync-design-tokens.mjs --write` after editing the JSON source. -->

# Design Tokens (v3.6.0)

Single source of truth for Pickforge v3 ("Marble and Ember") visual values, reconciled with [pickforge.dev](https://pickforge.dev/) on 2026-12-16.

Machine-readable source: [`design-tokens.v3.json`](../packages/brand/tokens/design-tokens.v3.json), published as `@pickforge/brand/tokens.json`. The catalogue uses the generated [`tokens.css`](./tokens.css). Verify drift offline with `node scripts/sync-design-tokens.mjs --check`.

## 1. Color tokens (Pontilhado dark theme)

Write the palette by hand from the versioned token export. Never derive it with `ColorScheme.fromSeed` or Tailwind default grays and oranges.

| Token | Value | Role |
| --- | --- | --- |
| `--color-brand-black` | `#0A0A0B` | Brand black for seals, marks, and editorial site canvas |
| `--color-ground` (`--color-surface`) | `#222225` | App background (warm charcoal) |
| `--color-surface-1` | `#352C29` | Elevated rails, pinned tiles, subtle cards, sheets (warm bronze) |
| `--color-surface-2` | `#353538` | Bot bubbles, secondary buttons, command pills, selector track (slate) |
| `--color-group` | `#47403E` | Grouped rows, nested cards, progress tracks (warm stone) |
| `--color-field` | `#47423F` | Composers, text inputs, search bars (warm taupe) |
| `--color-selection` | `#51423B` | Selected conversation, active row highlight (warm bronze selection) |
| `--color-ink` (`--color-text`) | `#F2F2F3` | Primary text (off-white, never #FFFFFF) |
| `--color-body` | `#DFDCDD` (`color-mix(in srgb, var(--color-ink) 65%, var(--color-muted))`) | Reading paragraphs and secondary prose on dark ground |
| `--color-muted` | `#BDB6B1` | Secondary text, Geist labels and values, placeholders, timestamps (warm sand) |
| `--color-hairline` | `rgba(255, 255, 255, 0.10)` | Structural line only (such as a foldable hinge) |
| `--color-marble` | `#E9E6DF` | Bust pixels, Lasca and icon marble, user bubbles, primary buttons |
| `--color-on-marble` | `#0A0A0B` | Text and icons on marble |
| `--color-ember` | `#FF7A1A` | Forge light, Lasca ember, active attention, caret, fuse line |
| `--color-on-ember` | `#0A0A0B` | Text and icons on ember seals |
| `--color-error` | `#F3787B` | Failed or blocked. The only error color, never ember |
| `--color-done` | `#5DB8A6` | Done or allowed |
| `--color-link` | `#6AA8FF` | Links and sources |
| `--color-model` | `#A78CFA` | AI models |
| `--color-scrim` | `rgba(10, 10, 11, 0.64)` (`color-mix(in srgb, var(--color-brand-black) 64%, transparent)`) | Modal and takeover overlay backdrop |

### Semantic contrast pairs

| Pair | Values | Ratio | Use |
| --- | --- | --- | --- |
| `ink` on `ground` | `#F2F2F3` / `#222225` | 14.2:1 | Primary headings, labels and active nav |
| `body` on `ground` | `#DFDCDD` / `#222225` | 11.6:1 | Paragraphs and reading copy |
| `muted` on `ground` | `#BDB6B1` / `#222225` | 7.9:1 | Meta labels, timestamps, disabled hints |
| `marble` on `ground` | `#E9E6DF` / `#222225` | 12.7:1 | Marble glyphs, primary buttons, bust pixels |
| `onMarble` on `marble` | `#0A0A0B` / `#E9E6DF` | 15.9:1 | Primary button labels, selected filter text, user bubbles |
| `ink` on `surface1` | `#F2F2F3` / `#352C29` | 12.2:1 | Elevated rails, pinned tiles and sheets |
| `ink` on `surface2` | `#F2F2F3` / `#353538` | 10.9:1 | Secondary controls, command pills, bot bubbles |
| `muted` on `surface2` | `#BDB6B1` / `#353538` | 6.1:1 | Prompt prefixes and helper text inside surface2 |
| `ink` on `group` | `#F2F2F3` / `#47403E` | 9.1:1 | Grouped rows and nested cards |
| `ink` on `field` | `#F2F2F3` / `#47423F` | 8.9:1 | Composers and input fields |
| `muted` on `field` | `#BDB6B1` / `#47423F` | 5.0:1 | Placeholders inside composers and text inputs |
| `ink` on `selection` | `#F2F2F3` / `#51423B` | 8.6:1 | Selected rows and active conversations |
| `ember` on `ground` | `#FF7A1A` / `#222225` | 6.1:1 | Single active attention cue, needs-you label |
| `ember` on `surface1` | `#FF7A1A` / `#352C29` | 5.2:1 | Active attention cue on elevated sheet or tile |
| `ember` on `surface2` | `#FF7A1A` / `#353538` | 4.7:1 | Active attention cue inside secondary surface |
| `onEmber` on `ember` | `#0A0A0B` / `#FF7A1A` | 7.6:1 | Ember buttons and the short copy confirmation |
| `error` on `ground` | `#F3787B` / `#222225` | 5.9:1 | Failed or blocked, as text |
| `error` on `surface1` | `#F3787B` / `#352C29` | 5.0:1 | Failed or blocked, as text |
| `done` on `ground` | `#5DB8A6` / `#222225` | 6.7:1 | Done or allowed, as text |
| `done` on `surface1` | `#5DB8A6` / `#352C29` | 5.7:1 | Done or allowed, as text |
| `link` on `ground` | `#6AA8FF` / `#222225` | 6.5:1 | Links, as text |
| `link` on `surface1` | `#6AA8FF` / `#352C29` | 5.6:1 | Links, as text |
| `model` on `ground` | `#A78CFA` / `#222225` | 5.9:1 | Models, as text |
| `model` on `surface1` | `#A78CFA` / `#352C29` | 5.0:1 | Models, as text |
| `error` on `surface2` | `#F3787B` / `#353538` | 4.5:1 | Failed or blocked, as text |
| `done` on `surface2` | `#5DB8A6` / `#353538` | 5.2:1 | Done or allowed, as text |
| `link` on `surface2` | `#6AA8FF` / `#353538` | 5.0:1 | Links, as text |
| `model` on `surface2` | `#A78CFA` / `#353538` | 4.5:1 | Models, as text |

### Status colors

| Status | Color | Means | Shown with |
| --- | --- | --- | --- |
| `done` | `--color-done` `#5DB8A6` | Done or allowed | Check and a short word |
| `waiting` | `--color-ember` `#FF7A1A` | Waiting on the person | Clock or question icon and a short word. One lit focus on a screen |
| `failed` | `--color-error` `#F3787B` | Failed or blocked | Cross and the plain cause, with Retry in the same place when it can work |
| `link` | `--color-link` `#6AA8FF` | Link or source | Link icon or underline |
| `model` | `--color-model` `#A78CFA` | AI model | Model icon and its name |

The rules for using them are in [COMPONENTS.md](./COMPONENTS.md#101-shared-interaction-rules).

### Optional per-bot light accents (in-app settings)

The default is one ember (`#FF7A1A`) across the app. When a user assigns a bot its own light color in settings, pick from these eight values only. The accent replaces `ember` in that bot's forge light, ring, caret, text selection and send button. It never tints the marble, a word or a status icon.

| Name | Hex |
| --- | --- |
| Brasa (default) | `#FF7A1A` |
| Âmbar | `#F2C230` |
| Verdete | `#5DB8A6` |
| Céu | `#6AA8FF` |
| Lilás | `#A78BFA` |
| Rosa | `#F472A0` |
| Folha | `#7CCB6B` |
| Mármore | `#E9E6DF` |

## 2. Typography tokens

| Token | Value | Role |
| --- | --- | --- |
| `--font-display` | `"GFS Didot", "Bodoni Moda", Georgia, "Times New Roman", serif` | Titles at >= 28px on web (>= 20sp in apps), product names, wordmark |
| `--font-sans` | `"Geist Variable", "Geist", "Inter", ui-sans-serif, system-ui, -apple-system, sans-serif` | Body copy, names, buttons, navigation, fields |
| `--font-mono` | `"IBM Plex Mono", ui-monospace, "SF Mono", Menlo, monospace` | Code, commands, install snippets and terminal output only. Labels, values, states, times and metrics use Geist with tabular figures. |
| `--tracking-display` | `-0.012em` | Display headlines (GFS Didot) |
| `--tracking-section` (`--tracking-widest`) | `0.08em` | Uppercase Geist section labels (11px web, 11sp app) |

### App text roles

Pick a role by name and never type a size. A line height above 10 is in sp, otherwise it multiplies the size. `reading` is for long text people read, such as chat messages. Everything inside that text sizes itself from it. The system text scale applies on top of every role.

| Role | Face | Size / line height |
| --- | --- | --- |
| `screenTitle` | GFS Didot 400 | 28 / 1.08 |
| `approvalTitle` | GFS Didot 400 | 26 / 1.1 |
| `headerTitle` | GFS Didot 400 | 21 / 1.12 |
| `reading` | Geist 400 | 17 / 24; desktop 15 / 21.3 |
| `body` | Geist 400 | 15 / 1.45 |
| `rowTitle` | Geist 500 | 15 / 1.3 |
| `preview` | Geist 400 | 13 / 1.4 |
| `command` | IBM Plex Mono 400 | 13 / 1.45 |
| `label` | Geist 500 | 13 / 1.35 |
| `value` | Geist 400 | 14 / 1.3 |
| `stateLabel` | Geist 400 | 12 / 1.3 |
| `sectionLabel` | Geist 500 | 11 / 1.3 |

## 3. Shape and radii tokens

| Token | Value | Role |
| --- | --- | --- |
| `--radius-pill` | `999px` | Primary and secondary buttons, selector track, nav chips, toggles |
| `--radius-composer` | `28px` | Floating pill composer |
| `--radius-tile` | `24px` | Pinned bot tiles, active product rows |
| `--radius-card` | `22px` | Cards, sheets, dialogs, install command bars |
| `--radius-bubble` | `20px` | Message bubbles, active list rows (6px tail corner on sender side) |
| `--radius-bubble-tail` | `6px` | Sender-side tail corner on message bubbles |
| `--radius-command` | `14px` | Chapter inline install command box and fields |
| `--radius-media` | `14px` | Image tiles inside bubbles |
| `--radius-app-icon` | `12px` | App icon preview tile (44x44) |
| `--radius-focus` | `6px` | Keyboard focus ring corner radius |

### Portrait geometry

The static portraits use `ground`, `marble`, and `ember`. Engravings shade between ground and marble. The clear circle uses ground and shares the ember center. All measurements are in square canvas units.

| Drawing | Grid | Ember center (x, y) | Ember radius | Clear radius |
| --- | --- | --- | --- | --- |
| Micro | 16 | 12.5, 12.5 | 1.5 | 2.6 |
| Silhouette | 64 | 50, 51.5 | 4.75 | 7.5 |
| Engraving | 512 | 400, 412 | 38 | 60 |

## 4. Spacing, density, focus, and icon sizes

| Token / role | Value |
| --- | --- |
| Web container (`.wrap`) | `max-width: 1640px`, `--edge: clamp(22px, 5.4vw, 100px)` |
| Web reading column | `max-width: 1100px` |
| Web masthead height | `clamp(84px, 7.4vw, 114px)` (`64px` on `<= 750px`) |
| Page inset (mobile / app) | `18px` (`18dp`) |
| Bubble gutter / gap | `14px` / `8px` |
| List row minimum height | `68px` |
| App header height | `58-60px` |
| Touch target minimum | `48px` (icon circles: `44-48px`) |
| Approval CTA height | `64px` (pill) |
| Keyboard focus ring | `2px solid currentColor`, offset `3px`, radius `6px` |
| Icon sizes | Micro `16, 24px`; Silhouette `32, 48, 64, 128, 256, 512, 1024px`; Engraving `128, 256, 512px`; Lasca solid `< 64px`, dithered `>= 64px` |

### Density presets

| Preset | Row min height | Control min height | Section padding | Use |
| --- | --- | --- | --- | --- |
| `comfortable` | `68px` | `48px` | `20px` | Mobile apps, touch surfaces, primary dialogs, downloads |
| `compact` | `44px` | `36px` | `14px` | Dense desktop panels, Review Tutor diff rows, terminal TUI rows |
| `overlay` | `40px` | `36px` | `12px` | Brontes PiP thumbnail and Lalia single-line desktop dictation bar |

## 5. Shadows

- **Floating surface lift (`--shadow-float`):** `0 12px 32px rgba(0, 0, 0, 0.45)`, soft lift for floating composers, pills and sheets.
- **Bust floor shadow (`--shadow-bust-floor`):** `radial-gradient(closest-side, rgba(0, 0, 0, 0.9), transparent)`, grounds large hero busts without adding chrome.
- **Overlay scrim (`--color-scrim`):** `color-mix(in srgb, var(--color-brand-black) 64%, transparent)`.

Do not put ember box-shadow glows on buttons or cards. The ember speaks through the forge light and the Lasca.

## 6. Motion tokens

| Token | Value | Role |
| --- | --- | --- |
| `--ease-forge` | `cubic-bezier(0.28, 0.76, 0.24, 1)` | All UI entrances, state transitions, and movement |
| `--ease-exit` | `cubic-bezier(0.4, 0, 1, 1)` | Surfaces on the way out |
| `--duration-press` | `190ms` | Button and control press feedback, one value in every app |
| `--duration-exit` | `140ms` | Menus, sheets and notices on the way out, with ease-exit |
| `--duration-state` | `360ms` | Color, pill selection and state transitions in apps |
| `--duration-panel` | `560ms` | Message bubbles, panels, row focus, selector indicator in apps |
| `--duration-compact` | `220ms` | Panels in the compact desktop density |
| `--duration-media` | `460ms` | Image unfold inside bubbles and click pulse ripple |
| `--duration-reveal` | `720ms` | Site scroll reveal entrances only |
| `--duration-hero` | `820ms` | Site portrait entrance only |
| `--stagger-step` | `90ms` | Sibling entrance stagger on site |
| `--duration-copy-feedback` | `1400ms` | Single-ember copy confirmation window |
| `--bust-fps` | `8` (`125ms` step) | Stepped 1-bit bitmap redraw for busts and large Lasca |
| `--bust-body-tau` | `110ms` | Smooth body breathing, lean, and nod time constant |

Reduced motion sets interface transition durations to `0ms`, freezes busts and large Lasca at `az = 225°` and `glow = 0.8`, stops offscreen loops, and keeps all state labels and actions intact. Full rules live in [`MOTION-AND-INTERACTION.md`](./MOTION-AND-INTERACTION.md).

## 7. Intentional surface exceptions

| Surface | Intentional difference | Reason |
| --- | --- | --- |
| Marketing site (pickforge.dev) and brand plates | Uses editorial black canvas (#0A0A0B, #0F0F11, #17171A, #8B8B93), faster editorial curve cubic-bezier(0.16, 1, 0.3, 1) (140/220/340ms), 1640px max container width, and 720-820ms entrance reveals. | Preserves the dramatic editorial presentation of pickforge.dev, OG cards, and README plates while all apps share the warm bronze surface palette and calm 190/360/560ms rhythm. |
| Compact overlays (Brontes PiP, Lalia dictation capsule) | Uses overlay density (36-40px height) and smaller portrait crops without full-screen headers. | Preserves the user's active desktop workspace and click-through footprint. |
| Terminal CLI and TUI (Talanton, Brontes, Lalia, Lanes) | Maps semantic roles to ANSI 256/truecolor with plain-text fallback; renders Lasca and ASCII only on interactive install or first interactive launch. | Scripts, JSON, SARIF, hooks, MCP, NO_COLOR and TERM=dumb must stay clean and parseable. |
| Standalone offline reports (Testimony report.html, Review Tutor export) | Embeds font subsets and styles inline under strict offline CSP. | Reports must render identically without network access or sibling checkouts. |

### Brasa editorial (Panteão only)

Opt in with `brasa-editorial`. Other products keep Pontilhado. All other colors inherit v3.4.

| Role | Value |
|---|---|
| ground | #1C1B1D |
| surfaceNeutral | #232327 |
| surface2 | #2C2C30 |
| group | #34343A |
| field | #2C2C30 |
| surface1 | #2F2724 |
| selection | #302B29 |

Use surfaceNeutral for ordinary panels. Reserve surface1 for decisions, urgent rows and agent sheets.
Keep selected deadlines marble. Ember on selection must reach 4.5:1.

Use softFloat on the composer without a dark border. Its shadow is `0 10px 28px -6px rgba(0, 0, 0, 0.25)`.
Compact primary, secondary and stage buttons paint at 40, 38 and 44 dp. Keep 48 dp targets.
The stage bust measures 150 dp. Use the Forge curve for state (280 ms) and panel (300 ms) changes.

## 8. CSS reference block

```css
@theme {
  --color-brand-black: #0a0a0b;
  --color-ground: #222225;
  --color-surface: #222225;
  --color-surface-1: #352c29;
  --color-surface-2: #353538;
  --color-group: #47403e;
  --color-field: #47423f;
  --color-selection: #51423b;
  --color-ink: #f2f2f3;
  --color-text: #f2f2f3;
  --color-body: color-mix(in srgb, var(--color-ink) 65%, var(--color-muted));
  --color-muted: #bdb6b1;
  --color-hairline: rgba(255, 255, 255, 0.10);
  --color-marble: #e9e6df;
  --color-on-marble: #0a0a0b;
  --color-ember: #ff7a1a;
  --color-on-ember: #0a0a0b;
  --color-error: #f3787b;
  --color-done: #5db8a6;
  --color-link: #6aa8ff;
  --color-model: #a78cfa;

  --font-display: "GFS Didot", "Bodoni Moda", Georgia, "Times New Roman", serif;
  --font-sans: "Geist Variable", "Geist", "Inter", ui-sans-serif, system-ui, -apple-system, sans-serif;
  --font-mono: "IBM Plex Mono", ui-monospace, "SF Mono", Menlo, monospace;
  --tracking-display: -0.012em;
  --tracking-section: 0.08em;
  --tracking-widest: 0.08em;

  --radius-pill: 999px;
  --radius-composer: 28px;
  --radius-tile: 24px;
  --radius-card: 22px;
  --radius-bubble: 20px;
  --radius-command: 14px;
  --radius-media: 14px;
  --radius-focus: 6px;

  --shadow-float: 0 12px 32px rgba(0, 0, 0, 0.45);

  --ease-forge: cubic-bezier(0.28, 0.76, 0.24, 1);
  --ease-exit: cubic-bezier(0.4, 0, 1, 1);
  --duration-press: 190ms;
  --duration-exit: 140ms;
  --duration-state: 360ms;
  --duration-panel: 560ms;
  --duration-compact: 220ms;
  --duration-media: 460ms;
  --duration-reveal: 720ms;
  --duration-hero: 820ms;
  --stagger-step: 90ms;
}
```
