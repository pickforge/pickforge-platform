# Components (v3.6.0)

Round shapes, pill controls, and spacing instead of dividers. Living busts carry status natively.

All token values live in [`DESIGN-TOKENS.md`](./DESIGN-TOKENS.md). Keep screens free of unnecessary containers, borders, and generic system titlebars. Status colors follow the [shared rules](#101-shared-interaction-rules).

## 1. Navigation (web)

- Sticky translucent bar (`height: 58px`, `color-mix(in srgb, var(--color-ground) 82%, transparent)`, `backdrop-filter: blur(10px)`).
- Left: solid Lasca mark (`22x22`) + `Pickforge` in GFS Didot (`20px` in nav lockup or `28px` on standalone headers).
- Right: plain `Geist` links in `muted` transitioning to `ink` (`220ms`, `--ease-forge`), plus a pill `surface2` button for GitHub (`padding: 7px 14px`, `radius: 999px`).
- Narrow viewports (`< 520px`): hide secondary links and keep the brand lockup plus the primary pill link.

## 2. Buttons

All buttons are pills (`border-radius: 999px`) using `Geist 600`. No borders, no gradients, and no ember glows.

| Variant | Background | Text | Use |
| --- | --- | --- | --- |
| **Primary** | `marble` (`#E9E6DF`) | `onMarble` (`#0A0A0B`) | Single primary action per section or dialog |
| **Secondary** | `surface2` (`#17171A`) | `ink` (`#F2F2F3`) | Parallel or cancel action |
| **Circle icon / send** | `surface2` or `marble` | `ink` or `onMarble` | `44-48px` circle; touch target `>= 48px` |

- **Press feedback:** scale to `0.94` (`--duration-press`, `--ease-forge`). Circle send button presses to `0.82` and springs back.
- **Approval and takeover CTAs (apps):** `64px` high pills (`marble` primary, `surface2` secondary).
- **Hero ember link:** hovering the hero primary button lights Hephaestus's forge light rather than coloring the button orange.

## 3. Product rows and tiles

Spacing separates items by default. Do not put hairline borders around cards.

- **Web product showcase ("Panteão"):** 3-column grid on desktop (`>= 640px`), single-column list on mobile. Each tile holds a 1-bit bust (`150px` desktop / `96px` mobile), GFS Didot name (`28px`), plain Geist one-line job, and Geist platform line (`11px`, tabular).
- **Active or focused state:** background lifts quietly to `surface1` (`#0F0F11`, `radius: 24px`, `340ms`), the bust shifts to `needs-you` (forge light on), and the platform note turns `ember` (`#FF7A1A`). Only one product holds the ember at a time.

## 4. Install bar (web)

- **Selector pills:** horizontal pill tabs (`Geist 500`, `13px`, `radius: 999px`). The active pill uses `marble` / `onMarble`; inactive pills stay transparent with `muted` text.
- **Command pill:** `surface2` container (`radius: 22px`, `padding: 8px 8px 8px 20px`), single-line `IBM Plex Mono 13px` command prefixed with muted `$ `, and a `marble` Copy pill on the right.

## 5. Footer (web)

- Left: dithered animated Lasca (`72x72`, rendered at `36x36` logical pixels, `8 fps`) + `Pickforge Studio` (GFS Didot) + Geist tagline (`local-first · open source`).
- Right: plain `muted` links (`GitHub`, `Releases`). Keep it free of multi-column sitemap bloat.
- For README and static repository footers, use the centered **Colophon** plate (`1280 x 280`).

## 6. In-app UI and PiP viewer: Presence and Plinth cues

Approved studio standard for desktop and mobile shells and live viewers (Brontes, Talanton, Lalia, Panteão):

- **Bust as living status system:** Remove generic system titlebars, bordered topbars, and filled status badges. The app's bust carries live state natively (`idle`, `thinking`, `writing`, `needs-you`, `error`, `sleeping`) as a free dissolving 1-bit Bayer 4x4 figure (no disc or ring, `8 fps` stepping).
- **Full-bleed rounded surfaces:** `22px` frame radius with floating `surface2` (`#17171A`) control pills lifted by `--shadow-float`. Skip hairline dividers where spacing does the work. The only structural hairline is a foldable hinge (`rgba(255,255,255,0.10)`).
- **PiP thumbnail and watch view (Brontes):**
  - Full-bleed live view with a floating bottom-left **Presence nameplate pill**: dissolving `32px` eye-crop bust + title + **Plinth-style lab/session ID and state** in muted Geist with tabular figures (for example, `desk-1a2b3c · watching`) so multiple labs stay distinguishable at a glance.
  - Floating bottom-right `surface2` pills (`Take control`, `Expand`).
- **Needs-you takeover ("the turn"):**
  - Live view scales down to `0.96` and dims behind a `ground` scrim.
  - The bust grows to `160 x 192` on the left in `waiting` pose looking directly at the user with full forge light, paired with a `surface2` bot bubble (`20px` radius, `6px` tail toward the bust) and a `64px` marble (`#E9E6DF` / `#0A0A0B`) `Take control` pill.
- **Human control ("the cyclops steps back"):**
  - Bust shrinks to a calm `24px` grayscale `idle` nameplate showing `YOU · desk-1a2b3c · 04:32` (live tabular-nums lease countdown), paired with a `Hand back` marble pill and a **2 px ember fuse** burning down along the bottom edge of the window.
- **Chat and workspace components (Panteão):**
  - Message bubbles: `radius: 20px` with a `6px` tail corner on the sender side (`marble` / `onMarble` for human; `surface2` / `ink` for agent). Bubble gutter `14px`, gap `8px`. Text uses the `reading` role.
  - Media tiles inside bubbles: `radius: 14px`.
  - Floating composer: `radius: 28px`, `surface2`, `--shadow-float`, circle send button (`44-48px`).
  - Free bot avatar: `56 x 56` bust cropped around the eyes with edge dissolve and no container.
  - Pinned bot tile: `radius: 24px`, `90 x 108` bust; selected tile lifts to `surface1`.
  - List row: `68px` height, `radius: 20px`, `56px` free bust avatar.
  - Approval panel: `240 x 288` bust in `needs-you`, GFS Didot `26sp` title, `surface2` command box, single `ember` fuse line, `64dp` pill buttons.
- **Font and palette hygiene:** Embed brand fonts offline in native views, replace any leftover `#6E6E75` muted values with `#8B8B93`, and keep chrome strictly on the v3 palette.

## 7. Custom cursor: Obsidian Kite and Pill

Used for agent-driven cursors and lab displays:

- **Shape:** Plump, softly rounded kite or teardrop pointer (no sharp spiky tails or jagged pixel stairs) with a soft drop shadow (`0 4px 10px rgba(0, 0, 0, 0.36)`).
- **Agent mode:** Obsidian `#0A0A0B` fill with `2.1px` `#E9E6DF` marble stroke, paired with a floating rounded pill tucked at the lower right (`#17171A`, `1px rgba(255, 255, 255, 0.14)`, `6px` `#FF7A1A` ember dot + agent name such as `Brontes` in Geist Medium). The pill fades softly when idle.
- **Agent click (`Pulse`):** Smooth `ease-forge` circular ember ripple (`#FF7A1A` stroke + soft tint fading over ~`460ms`).
- **Human takeover mode:** The pill hides and the pointer flips cleanly to solid `#E9E6DF` marble fill with `#0A0A0B` outline.
- **Lab X11 root cursor:** Install a matching rounded Pickforge Xcursor theme on the lab Xvfb root so captures and recordings never show the default X11 black `X_cursor`.

## 8. HTML evidence reports: Testimony (`report.html`)

- **Layout:** Single-column editorial flow (no empty filter sidebar, no private `--pass`, `--fail` or `--partial` colors).
- **Offline typography:** Embed `GFS Didot`, `Geist`, and `IBM Plex Mono` subsets via `font-src data:` under a strict offline CSP with zero external network requests.
- **Bust-led header:** `150 x 180` 1-bit bust matching the verdict (`idle` for pass, `error` for fail, `needs-you` for blocked) beside a large **GFS Didot** verdict sentence (for example, `Checkout flow passed.`).
- **Verdict:** an icon and a word in the status color, beside the sentence: `done` for pass, `failed` for fail or blocked, `waiting` when a person must decide. No filled seal.
- **Honest metadata:** Display recorded fields cleanly and collapse all `unknown` fields into one quiet Geist line (`Not recorded: ...`).
- **Testimony timeline:** Agent steps render as `surface2` bubbles (`20px` radius, `6px` tail) containing `14px` rounded capture tiles; human acceptance or verdict notes render as marble (`#E9E6DF` / `#0A0A0B`) user bubbles.

## 9. Dialogs and sheets

- **Surface:** `surface1` (`#0F0F11`) or full-frame `ground` (`#0A0A0B`) overlay inside compact views, `radius: 22px`, `--shadow-float`.
- **Scrim:** `color-mix(in srgb, var(--color-ground) 64%, transparent)`.
- **Actions:** one `marble` primary pill and one `surface2` secondary pill.
- **Motion:** opacity `0 -> 1` and `translateY(16px) -> 0` over `220-340ms` (`--ease-forge`), instant under reduced motion.
- **Focus and inert background:** mark background content `inert` (or trap focus) while open, move focus to the primary safe action, support `Escape` to cancel, and restore focus to the initiating control on close.

## 10. Component anatomy and state contract (v3.2)

Canonical interaction rules approved on 2026-12-16 and demonstrated in [`CATALOGUE.md`](./CATALOGUE.md) (`catalogue/index.html`). Keep product-specific business logic, persistence, and network code inside each app.

### 10.1 Shared interaction rules

- **Progress stays in place:** show routine progress inside the initiating list row without shifting neighboring items or scroll position.
- **Panels are for setup or blocking choices:** switch to a dedicated panel only on first setup or when a decision blocks work (such as Wi-Fi dropping mid-download). Returning restores the initiating row, keyboard focus, and scroll position.
- **Errors recover in place:** display recoverable failure copy and a direct `Retry` action in the same row or panel. Never rely on color alone.
- **Single ember focus:** at most one orange locus marks what waits on the person, or a copy confirmation, on a screen at once. An error is never ember.
- **Color with meaning:** green is done or allowed, ember waits on the person, red failed or is blocked, blue is a link, lilac is a model. Use `ForgeStatus` in Flutter and `--color-done`, `--color-ember`, `--color-error`, `--color-link` and `--color-model` on the web.
  - Color a small icon and a short label. Always keep the word or the icon, so the meaning survives without color.
  - Never fill a pill or a badge with it, never draw a card edge with it, and keep running text in `ink` or `body`.
  - As text it reaches 4.5:1 on `ground`, `surface1`, `surface2` and every Brasa surface. On `group`, `field` and `selection` of the default pack, color only the icon and keep the word in `ink`.
  - A thin data mark, such as a step track, may use it when the words or counts sit right beside it.
  - A button is an action, not a status. The confirming button of a waiting decision may carry an ember outline.
- **Status is not a light:** a character may wear green, blue or lilac light. That light stays on the character, its ring, the caret, the text selection and the send button. It never colors a word or a status icon. A status never tints a character, and it always uses the fixed color, also when the person picked another light for the app.

### 10.2 Component matrix and required states

| Component | Anatomy | Required states | Keyboard and accessibility |
| --- | --- | --- | --- |
| **Buttons** | Pill (`999px`), `Geist 600`, `48px` min height (`64px` approval CTA), `marble` primary or `surface2` secondary | default, hover (`-1.5px`), pressed (`scale 0.94`, `--duration-press`), focus-visible (`2px` ring), disabled (`opacity 0.42`), loading | `Enter`/`Space` activation; disabled stops activation |
| **Fields & validation** | Label above `surface2` field (`radius: 14px`, `48px` min height), inline Geist error below | default, focus, invalid (`1px` `error` border + plain text error), disabled | `<label for>`, `aria-invalid`, `aria-describedby`, `role="status"` |
| **Selection** | Sliding-marble `.selector` track (`surface2`, `radius: 999px`), toggle, or radio group | unselected, selected (`marble`/`onMarble`, `340ms` editorial or `360ms` app indicator glide), focus, disabled | `aria-pressed` or `role="radiogroup"`, arrow/Tab navigation |
| **Navigation** | Sticky masthead (`--mast`), plain Geist links, active indicator, compact mobile collapse | default, hover, active (`aria-current="page"`), focus | Landmark `<nav>`, skip/return links, min `44px` hit height |
| **Lists** | Borderless rows (`68px` min height), active row lifts to `surface2` (`20px` radius) | idle, selected/active, loading inline, success, error + retry | Stable DOM order during progress; preserve focus and scroll |
| **Menus** | Floating `surface2` sheet (`20px` radius, `--shadow-float`), `44px` menu items | closed, open, hover/focus item | `aria-haspopup="menu"`, `aria-expanded`, `Escape` restores trigger focus |
| **Panels & confirmation** | Full-frame or centered modal surface with portrait, Didot title, plain body, primary + secondary pills | closed, open (`340ms`), confirming destructive action (`ember` button only for a destructive action) | `role="dialog"`, `aria-modal="true"`, `inert` background, `Escape` cancels |
| **Status & progress** | Geist `stateLabel` status line (`tnum`), `3px` marble progress bar, optional thinking bust | idle, loading/progress, paused, success, cancelled, failed | `role="status"` / `aria-live="polite"`, factual status text |
| **Errors & retry** | In-place status text in `error` + plain cause + direct `Retry` pill in same location | failed, retrying, recovered | Focus stays on retry action or row; never implies success before app confirms |
| **Empty states** | Centered plain title + one-line next step on `ground`, no decorative filler | empty, populated transition | Plain heading/text; clear path to create or add first item |
| **Copyable commands** | `surface2` pill (`22px` or `14px` radius), muted `$ ` prompt, `IBM Plex Mono` text, `marble` Copy pill | idle, copied (`ember` pill for `1400ms`), failed fallback notice | Keyboard-focusable Copy button + live status announcement |
| **Portraits & Lasca** | Bayer 4x4 1-bit canvas (`8 fps`) for editorial surfaces; **living marble relief** (`relief`, `ForgeLivingStatue`) with normal-mapped forge bounce, 2.5D gaze catchlight, depth-sorted orbital ember arc, and `0 fps` idle caching for app lists (`46–56 dp`); solid Lasca `< 64px` | 6 bust states (`idle`, `thinking`, `writing`, `needs-you`, `error`, `sleeping`) plus one-shot completion beat, reduced-motion still | Decorative `aria-hidden="true"` when paired with text label; idle rows never tick; offscreen loops stop |

### 10.3 Waits, sheets and notices (Flutter)

Use these instead of a stock spinner, a stock sheet or a private banner. The caller passes every string.

| Component | Use | Motion | Reduced motion | Accessibility |
| --- | --- | --- | --- | --- |
| **ForgeProgressRing** | Every wait. With a `value` it fills and ends in a check. Without one, a quarter arc turns until the work ends. Sizes: `46` for a transfer, `28` for a page or a section, `20` inside a row or a button | One steady turn every `900ms`. The check draws with the theme's `panel` time | The arc stands still and the check appears at once | Pass `label` when no visible text says what is loading |
| **ForgePanel.sheet** | A choice or a short form from the bottom edge. Same surface, corners and scrim as `ForgePanel.show`, at most `560dp` wide. Set `ownScroll` for a list | Rises with the theme's `panel` time and `--ease-forge`, leaves in `--duration-exit` with `--ease-exit` | Opens and closes at once | Drag, `Escape`, back and a tap outside close it. Focus returns to the control that opened it. Content stays above the keyboard |
| **ForgeNotice** | `empty` centers a title, one next step and an action. `error` shows a red cross, the plain cause and Retry in the place of the content. `offline` stays muted, because it is not a failure | None. While `busy`, the ring takes the place of the cross | The ring stands still | The message is a live region. The button moves under long text |

`ForgeRetry` stays for a failure inside a control that already has its own row.

### 10.4 Terminal and installer contract

- **Interactive install and first interactive launch:** render the studio Lasca beside the product name in plain text on narrow terminals, and beside the product name in ASCII art on wide terminals when it fits without wrapping or clipping. Fall back to a single legible line when columns are too narrow.
- **Everyday commands:** stay compact with zero decorative banner.
- **Non-interactive and structured output:** never decorate `JSON`, `SARIF`, hooks, `MCP`, CI, `NO_COLOR`, `TERM=dumb`, or redirected streams. Keep meaning without color.

## 11. Fila components (v3.4.1)

Shared Flutter, web and native components added for the Fila wave 1 screens. Flutter class names are shown. The catalogue uses the same names in kebab case. Callers pass every string, semantics label and bust. The shared package holds no product copy and no busts.

Rules for every component below: dark only, no dividers, no card fill unless stated, one ember per screen, `48dp` minimum touch target, `4.5:1` text contrast, thin-stroke icons (`1.7`). Motion uses `--ease-forge`. Reduced motion (`MediaQuery.disableAnimations` or `prefers-reduced-motion`) swaps the final state at once, with no slide, fade or rise.

| Component | Anatomy | States | Motion | Reduced motion | Accessibility |
| --- | --- | --- | --- | --- | --- |
| **ForgeStepTrack** (`step-track`) | Row of N pill segments, full width, `3dp` tall, `2dp` gap | done (`marble` `#E9E6DF`), current (`ink` `#F2F2F3`), pending (`group` `#47403E`), blocked (`error` `#F3787B`), current as ember (only when a human decision waits) | Segment color change, `360ms` (`--duration-state`) | Color swaps at once | Caller passes the semantics label (for example `etapa 3 de 5`). Blocked also needs text outside the track, not color alone |
| **ForgeUnderlineTabs** (`underline-tabs`) | Geist `label` above a centred, muted tabular detail. The caller supplies the count and unit. A rounded 2 dp `marble` line marks the selection. No fill, border or ember | Selected (`ink`), unselected (`muted`), keyboard focus (marble ring), disabled (dimmed) | The line slides with `ForgeMotion.state` and `easeForge` (360 ms) | The line jumps to the selection | Each button has a 48 dp minimum target and announces its label, detail and selection together. When space runs out, stack the buttons with the label at the start and detail at the end. Keep the line below the selected row |
| **ForgeMarbleSelector** (`sliding-marble`, counts variant) | Segments with a label and an optional tabular count. A `marble` pill sits under the selected segment. No border, no chip outline | unselected, selected (`onMarble` `#0A0A0B` text), count `0` (visible, muted), focus, disabled | Marble pill slides under the selected segment, `360ms` | Pill jumps to the selected segment | Each segment is a `48dp` target with selected semantics. The count uses the `label` role with `tnum` |
| **ForgeMarbleToggle** (`marble-toggle`) | Pill track `44x26dp` inside a `48dp` target, round thumb | off (track `group` `#47403E`, thumb `muted` `#BDB6B1`), on (track `marble` `#E9E6DF`, thumb `ground` `#222225`), focus, disabled | Thumb slides, `190ms` (`--duration-press`) | Thumb swaps at once | Switch semantics with the row title as label. Never ember |
| **ForgeRow** (`row`) and **ForgeExpandableRow** (`expandable-row`) | Borderless row, `52dp` minimum height (`48-54dp`). Optional leading thin-stroke icon or small bust slot. Title Geist `15/500` `ink`. Optional subtitle Geist `13` `muted`. Optional trailing `value` (muted Geist, `tnum`) and chevron. A `ForgeMarbleToggle` can be the trailing control. No card, no fill, no divider. Space separates rows. The highlight and focus ring extend `8dp` past the content on each side while icons stay aligned with the section heading. Inside a padded card, `ForgeRowInset` takes them to the card edge and its corners. `ForgeBleed` does the same for other tappable rows | rest, pressed (`selection` `#51423B`), expanded, focus, disabled | Press lift `190ms`. Expandable body opens below the header, size and fade together, `560ms` (`--duration-panel`). The header never moves. The chevron turns `90` degrees | Body and chevron swap at once. Pressed color still shows | Row is one `48dp+` target. Expandable header uses `aria-expanded` and controls the body. Value text is read with the title |
| **ForgeDecisionStage** (`decision-stage`) | The single pending-decision stage, shown only when a decision waits. `surface1` `#352C29`, radius `22`, padding `18`. Left: caller bust slot `90x108`. Right: title in GFS Didot `22`, question in Geist `15`, counter label (`1 de 3`, `label` role, `tnum`) top right, primary `marble` `ForgeButton`, quiet text action | enter, idle, compact layout | Enters with fade and `8dp` rise, `360ms` (`--duration-state`) | Appears at once | Heading and question read first, then the actions. Counter is text, not color. Both actions are `48dp` targets |

### 11.1 One-ember rule for the decision stage

The decision stage holds the screen's one ember. It shows a `6dp` ember dot beside the counter. Nothing else on the same screen may use `#FF7A1A`. A `ForgeStepTrack` current segment may be the ember only when the stage is absent. The primary action stays `marble`. Toggles never use ember.

### 11.2 Compact layout for the decision stage

At text scale `1.6` or more, or at widths under `340dp`, put the bust above the text. Stack the two actions in one column.

### 11.3 Panteão only

Use `ForgeButtonSize.compact` for a 40 dp primary or 38 dp secondary button.
Use `ForgeButtonSize.stage` for 44 dp actions. Both sizes use Geist 14/600.
Keep the 48 dp target, focus ring and press feedback. Let long labels wrap and grow.

Use `ForgeDecisionStage.stage` for one pending decision on a full surface.
Center the 150 dp bust above the deadline and a localized counter such as `1 de 3`.
The 2 dp ember line at the top shows the fraction of time left. It replaces the ember dot.
Always show the deadline in text. Keep the heading, question and optional details together.
Place the marble action and secondary action directly below them. Allow scrolling on short screens.
The caller supplies the bust, text, remaining fraction and callbacks.

### 11.4 Page frame (Panteão only)

Every full page has the same top, ground and reading width. Panteão keeps the widgets in `app/lib/theme/page_frame.dart` (`PageFrame`, `PageBar`, `PageTitle`, `SectionLabel`), because they use its fold layout and icons. Another app that needs this frame moves it to `pickforge_brand` first.

| Part | Rule |
| --- | --- |
| Back | One round `48dp` control on `surface2`, floating alone at `10dp` from the edge. An arrow goes back. A × only closes a column that stands beside another page |
| Title | GFS Didot `26` beside the back control, `22` at compact density, `20` from text scale `1.6`. It shrinks before a word breaks. The first page has no back control and its title starts at the `18dp` inset |
| Actions | At most three `48dp` icons in one floating `surface2` pill at the end. The rest goes into the ⋯ menu |
| Height | `64dp`, or `56dp` at compact density. Large text may grow it. Tabs go under it as `ForgeUnderlineTabs` |
| Ground | `ground` when the page fills the screen. `surfaceNeutral` for a panel beside or over another page |
| Width | At most `748dp`, centered, bar included. Pages with panes of their own take the window |
| Section label | Geist `label` (`13/500`) in `muted`, sentence case, never capitals. A count stands at the end of the same line |
| Rows | Things such as bots, notices and days lie on the ground. Settings sit in a rounded group |
| Nothing to show | `ForgeNotice.empty` in the middle of the free space. In a page with other groups, one muted row in a group |
| Failed | `ForgeNotice.error` with a direct retry at the top of the content, never together with an empty message |

Conversations keep the bot in the middle of their top bar. Their floating controls stand at the same height as the ones here. Sheets, dialogs and full-screen viewers keep their own heads.
