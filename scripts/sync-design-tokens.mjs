#!/usr/bin/env node
// Generates and verifies design/DESIGN-TOKENS.md and design/tokens.css from the brand package tokens.
// Runs offline with no dependencies.
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const design = resolve(root, "design");
const sourcePath = resolve(root, "packages/brand/tokens/design-tokens.v3.json");
const cssOutPath = resolve(design, "tokens.css");
const docsOutPath = resolve(design, "DESIGN-TOKENS.md");
const cataloguePath = resolve(design, "catalogue/index.html");

const mode = process.argv[2] ?? "--check";
if (mode !== "--check" && mode !== "--write") {
  console.error("Usage: node scripts/sync-design-tokens.mjs [--check|--write]");
  process.exit(2);
}

function parseHex(hex) {
  const match = /^#([0-9a-f]{6})$/i.exec(hex);
  if (!match) throw new Error(`Invalid hex color: ${hex}`);
  const int = parseInt(match[1], 16);
  return [(int >> 16) & 255, (int >> 8) & 255, int & 255];
}

function luminance([r, g, b]) {
  const chan = [r, g, b].map((v) => {
    const s = v / 255;
    return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
  });
  return 0.2126 * chan[0] + 0.7152 * chan[1] + 0.0722 * chan[2];
}

function contrastRatio(fgHex, bgHex) {
  const l1 = luminance(parseHex(fgHex));
  const l2 = luminance(parseHex(bgHex));
  const hi = Math.max(l1, l2);
  const lo = Math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

/** Every relative link in the docs and every file the catalogue loads must exist in this repository. */
function validateLocalFiles(errors) {
  const pages = readdirSync(design).filter((name) => name.endsWith(".md")).map((name) => resolve(design, name));
  const refs = pages.map((page) => [page, /\]\(([^)#]+)/g]);
  refs.push([cataloguePath, /(?:src|href)="([^"#]+)"|"(assets\/[^"]+)"/g]);
  for (const [page, pattern] of refs) {
    for (const match of readFileSync(page, "utf8").matchAll(pattern)) {
      const target = match[1] ?? match[2];
      if (/^(https?|data):/.test(target)) continue;
      if (!existsSync(resolve(dirname(page), target))) errors.push(`${page}: missing ${target}`);
    }
  }
}

function validateSemanticContrast(spec, errors) {
  const surfaces = spec.themePacks["brasa-editorial"].colors;
  const pairs = Object.keys(surfaces).flatMap((bg) =>
    ["ink", "body", "muted", "done", "ember", "error", "link", "model"].map((fg) => ({ fg, bg }))
  );
  for (const { fg, bg } of pairs) {
    const text = spec.colors[fg]?.value;
    if (!text || !surfaces[bg] || contrastRatio(text, surfaces[bg]) < 4.5) {
      errors.push(`Brasa editorial requires >= 4.5:1 for ${fg} on ${bg}`);
    }
  }

  for (const pair of spec.semanticPairs) {
    const fg = spec.colors[pair.fg]?.value;
    const bg = spec.colors[pair.bg]?.value;
    if (!fg || !bg) {
      errors.push(`Unknown color key in semanticPair ${pair.id}`);
      continue;
    }
    const ratio = contrastRatio(fg, bg);
    if (ratio < pair.minContrast) {
      errors.push(
        `Contrast failure for ${pair.id} (${fg} on ${bg}): got ${ratio.toFixed(2)}, required >= ${pair.minContrast}`
      );
    }
  }
}

function validateCatalogue(errors) {
  const remoteRef = /(?:src|href)\s*=\s*["']https?:\/\/|url\(\s*["']?https?:\/\/|@import\s+["']https?:\/\//i;
  if (remoteRef.test(readFileSync(cataloguePath, "utf8"))) {
    errors.push("design/catalogue/index.html must not load remote fonts or assets at runtime");
  }
}

function exitOnErrors(errors) {
  for (const err of errors) console.error(`ERROR: ${err}`);
  if (errors.length > 0) process.exit(1);
}

function validateSource(spec) {
  const errors = [];
  if (spec.schemaVersion !== 1) errors.push(`Unsupported schemaVersion: ${spec.schemaVersion}`);
  if (!/^\d+\.\d+\.\d+$/.test(spec.version ?? "")) errors.push(`Invalid semver version: ${spec.version}`);

  validateSemanticContrast(spec, errors);

  exitOnErrors(errors);
}

function validateFiles() {
  const errors = [];
  validateLocalFiles(errors);
  validateCatalogue(errors);
  exitOnErrors(errors);
}

function buildEditorialCss(spec) {
  const c = spec.colors;
  const m = spec.motion;
  const d = m.durationsMs;
  const e = spec.editorial;
  return `/* Editorial surface preset for pickforge.dev and brand plates */
[data-surface="editorial"] {
  ${c.ground.cssVar}: ${e.colors.ground.toLowerCase()};
  --color-surface: var(${c.ground.cssVar});
  ${c.surface1.cssVar}: ${e.colors.surface1.toLowerCase()};
  ${c.surface2.cssVar}: ${e.colors.surface2.toLowerCase()};
  ${c.group.cssVar}: ${e.colors.group.toLowerCase()};
  ${c.field.cssVar}: ${e.colors.field.toLowerCase()};
  ${c.selection.cssVar}: ${e.colors.selection};
  ${c.muted.cssVar}: ${e.colors.muted.toLowerCase()};
  ${c.body.cssVar}: ${c.body.cssValue};
  ${m.curve.cssVar}: ${e.motion.curve.value};
  ${d.press.cssVar}: ${e.motion.durationsMs.press}ms;
  --dur-press: var(${d.press.cssVar});
  ${d.state.cssVar}: ${e.motion.durationsMs.state}ms;
  --dur-state: var(${d.state.cssVar});
  ${d.panel.cssVar}: ${e.motion.durationsMs.panel}ms;
  --dur-glide: var(${d.panel.cssVar});
}`;
}

function buildMotionCss(m) {
  const d = m.durationsMs;
  return `  /* Motion */
  ${m.curve.cssVar}: ${m.curve.value};
  ${m.exitCurve.cssVar}: ${m.exitCurve.value};
  ${d.press.cssVar}: ${d.press.ms}ms;
  --dur-press: var(${d.press.cssVar});
  ${d.exit.cssVar}: ${d.exit.ms}ms;
  ${d.state.cssVar}: ${d.state.ms}ms;
  --dur-state: var(${d.state.cssVar});
  ${d.panel.cssVar}: ${d.panel.ms}ms;
  --dur-glide: var(${d.panel.cssVar});
  ${d.compact.cssVar}: ${d.compact.ms}ms;
  ${d.media.cssVar}: ${d.media.ms}ms;
  ${d.reveal.cssVar}: ${d.reveal.ms}ms;
  --dur-reveal: var(${d.reveal.cssVar});
  ${d.hero.cssVar}: ${d.hero.ms}ms;
  --dur-hero: var(${d.hero.cssVar});
  ${d.stagger.cssVar}: ${d.stagger.ms}ms;
  ${d.copyFeedback.cssVar}: ${d.copyFeedback.ms}ms;
  ${m.marble.cssVarFps}: ${m.marble.fps};
  ${m.marble.cssVarBodyTau}: ${m.marble.bodyTauMs}ms;`;
}

function buildCss(spec) {
  const c = spec.colors;
  const f = spec.typography.families;
  const t = spec.typography.tracking;
  const r = spec.radii;
  const s = spec.spacing;
  const m = spec.motion;
  const d = m.durationsMs;

  return `/* Generated from packages/brand/tokens/design-tokens.v3.json (v${spec.version}). Do not edit by hand. */
:root {
  color-scheme: dark;

  /* Colors (Pontilhado dark theme — warm bronze app surfaces) */
  ${c.brandBlack.cssVar}: ${c.brandBlack.value.toLowerCase()};
  ${c.ground.cssVar}: ${c.ground.value.toLowerCase()};
  --color-surface: var(${c.ground.cssVar});
  ${c.surface1.cssVar}: ${c.surface1.value.toLowerCase()};
  ${c.surface2.cssVar}: ${c.surface2.value.toLowerCase()};
  ${c.group.cssVar}: ${c.group.value.toLowerCase()};
  ${c.field.cssVar}: ${c.field.value.toLowerCase()};
  ${c.selection.cssVar}: ${c.selection.value.toLowerCase()};
  ${c.ink.cssVar}: ${c.ink.value.toLowerCase()};
  --color-text: var(${c.ink.cssVar});
  ${c.body.cssVar}: ${c.body.cssValue};
  ${c.muted.cssVar}: ${c.muted.value.toLowerCase()};
  ${c.hairline.cssVar}: ${c.hairline.value};
  ${c.marble.cssVar}: ${c.marble.value.toLowerCase()};
  ${c.onMarble.cssVar}: ${c.onMarble.value.toLowerCase()};
  ${c.ember.cssVar}: ${c.ember.value.toLowerCase()};
  ${c.onEmber.cssVar}: ${c.onEmber.value.toLowerCase()};
  ${c.error.cssVar}: ${c.error.value.toLowerCase()};
  ${c.done.cssVar}: ${c.done.value.toLowerCase()};
  ${c.link.cssVar}: ${c.link.value.toLowerCase()};
  ${c.model.cssVar}: ${c.model.value.toLowerCase()};
  ${c.scrim.cssVar}: ${c.scrim.cssValue};

  /* Typography */
  ${f.display.cssVar}: ${f.display.value};
  ${f.sans.cssVar}: ${f.sans.value};
  ${f.mono.cssVar}: ${f.mono.value};
  ${t.display.cssVar}: ${t.display.value};
  ${t.section.cssVar}: ${t.section.value};
  --tracking-widest: var(${t.section.cssVar});

  /* Radii */
  ${r.pill.cssVar}: ${r.pill.px}px;
  ${r.composer.cssVar}: ${r.composer.px}px;
  ${r.tile.cssVar}: ${r.tile.px}px;
  ${r.card.cssVar}: ${r.card.px}px;
  ${r.bubble.cssVar}: ${r.bubble.px}px;
  ${r.bubbleTail.cssVar}: ${r.bubbleTail.px}px;
  ${r.command.cssVar}: ${r.command.px}px;
  ${r.media.cssVar}: ${r.media.px}px;
  ${r.appIcon.cssVar}: ${r.appIcon.px}px;
  ${r.focus.cssVar}: ${r.focus.px}px;

  /* Spacing and layout */
  --space-xs: ${s.scalePx.xs}px;
  --space-sm: ${s.scalePx.sm}px;
  --space-md: ${s.scalePx.md}px;
  --space-lg: ${s.scalePx.lg}px;
  --space-inset: ${s.scalePx.inset}px;
  --space-xl: ${s.scalePx.xl}px;
  --space-xxl: ${s.scalePx.xxl}px;
  --space-xxxl: ${s.scalePx.xxxl}px;
  --edge: ${s.layout.webEdge};
  --mast: ${s.layout.webMastHeight};
  --touch-min: ${s.layout.touchTargetMinPx}px;

  /* Focus */
  ${spec.focus.cssVarWidth}: ${spec.focus.outlineWidthPx}px;
  ${spec.focus.cssVarOffset}: ${spec.focus.outlineOffsetPx}px;

  /* Shadows */
  ${spec.shadows.float.cssVar}: ${spec.shadows.float.value};
  ${spec.shadows.bustFloor.cssVar}: ${spec.shadows.bustFloor.value};

${buildMotionCss(spec.motion)}
}

${buildEditorialCss(spec)}

@media (prefers-reduced-motion: reduce) {
  :root,
  [data-surface="editorial"] {
    ${d.press.cssVar}: 0ms;
    ${d.exit.cssVar}: 0ms;
    ${d.state.cssVar}: 0ms;
    ${d.panel.cssVar}: 0ms;
    ${d.compact.cssVar}: 0ms;
    ${d.media.cssVar}: 0ms;
    ${d.reveal.cssVar}: 0ms;
    ${d.hero.cssVar}: 0ms;
    ${d.stagger.cssVar}: 0ms;
  }
}
`;
}

function buildMarkdownTables(spec) {
  const colorRows = Object.values(spec.colors)
    .map((c) => {
      const aliasText = c.aliases?.length ? ` (${c.aliases.map((a) => `\`${a}\``).join(", ")})` : "";
      const val = c.cssValue ? `\`${c.value}\` (\`${c.cssValue}\`)` : `\`${c.value}\``;
      return `| \`${c.cssVar}\`${aliasText} | ${val} | ${c.role} |`;
    })
    .join("\n");

  const pairRows = spec.semanticPairs
    .map((p) => {
      const fg = spec.colors[p.fg].value;
      const bg = spec.colors[p.bg].value;
      const ratio = contrastRatio(fg, bg).toFixed(1);
      return `| \`${p.fg}\` on \`${p.bg}\` | \`${fg}\` / \`${bg}\` | ${ratio}:1 | ${p.use} |`;
    })
    .join("\n");

  const accentRows = spec.botAccents
    .map((a) => `| ${a.name}${a.default ? " (default)" : ""} | \`${a.hex}\` |`)
    .join("\n");

  const roleSize = (r) => `${r.sizeSp} / ${r.lineHeightSp ?? r.lineHeight}`;
  const roleRows = Object.entries(spec.typography.appScale)
    .map(([name, r]) => `| \`${name}\` | ${spec.typography.families[r.family].primary} ${r.weight} | ${roleSize(r)}${r.desktop ? `; desktop ${roleSize(r.desktop)}` : ""} |`)
    .join("\n");

  const statusRows = Object.entries(spec.statusRoles)
    .filter(([, role]) => role.meaning)
    .map(([name, role]) => `| \`${name}\` | \`${spec.colors[role.foreground].cssVar}\` \`${spec.colors[role.foreground].value}\` | ${role.meaning} | ${role.labelRule} |`)
    .join("\n");

  const radiiRows = Object.values(spec.radii)
    .map((r) => `| \`${r.cssVar}\` | \`${r.px}px\` | ${r.role} |`)
    .join("\n");

  const densityRows = Object.entries(spec.density)
    .map(
      ([k, v]) =>
        `| \`${k}\` | \`${v.rowMinHeightPx}px\` | \`${v.controlMinHeightPx}px\` | \`${v.sectionPaddingPx}px\` | ${v.use} |`
    )
    .join("\n");

  const motionRows = [
    `| \`${spec.motion.curve.cssVar}\` | \`${spec.motion.curve.value}\` | All UI entrances, state transitions, and movement |`,
    `| \`${spec.motion.exitCurve.cssVar}\` | \`${spec.motion.exitCurve.value}\` | Surfaces on the way out |`,
    ...Object.values(spec.motion.durationsMs).map(
      (d) => `| \`${d.cssVar}\` | \`${d.ms}ms\` | ${d.role} |`
    ),
    `| \`${spec.motion.marble.cssVarFps}\` | \`${spec.motion.marble.fps}\` (\`${spec.motion.marble.stepMs}ms\` step) | Stepped 1-bit bitmap redraw for busts and large Lasca |`,
    `| \`${spec.motion.marble.cssVarBodyTau}\` | \`${spec.motion.marble.bodyTauMs}ms\` | Smooth body breathing, lean, and nod time constant |`,
  ].join("\n");

  const exceptionRows = spec.surfaceExceptions
    .map((e) => `| ${e.surface} | ${e.difference} | ${e.reason} |`)
    .join("\n");

  return { colorRows, pairRows, accentRows, roleRows, statusRows, radiiRows, densityRows, motionRows, exceptionRows };
}

function buildThemeReferenceBlock(spec) {
  const f = spec.typography.families;
  const t = spec.typography.tracking;
  return `\`\`\`css
@theme {
  --color-brand-black: ${spec.colors.brandBlack.value.toLowerCase()};
  --color-ground: ${spec.colors.ground.value.toLowerCase()};
  --color-surface: ${spec.colors.ground.value.toLowerCase()};
  --color-surface-1: ${spec.colors.surface1.value.toLowerCase()};
  --color-surface-2: ${spec.colors.surface2.value.toLowerCase()};
  --color-group: ${spec.colors.group.value.toLowerCase()};
  --color-field: ${spec.colors.field.value.toLowerCase()};
  --color-selection: ${spec.colors.selection.value.toLowerCase()};
  --color-ink: ${spec.colors.ink.value.toLowerCase()};
  --color-text: ${spec.colors.ink.value.toLowerCase()};
  --color-body: ${spec.colors.body.cssValue};
  --color-muted: ${spec.colors.muted.value.toLowerCase()};
  --color-hairline: ${spec.colors.hairline.value};
  --color-marble: ${spec.colors.marble.value.toLowerCase()};
  --color-on-marble: ${spec.colors.onMarble.value.toLowerCase()};
  --color-ember: ${spec.colors.ember.value.toLowerCase()};
  --color-on-ember: ${spec.colors.onEmber.value.toLowerCase()};
  --color-error: ${spec.colors.error.value.toLowerCase()};
  --color-done: ${spec.colors.done.value.toLowerCase()};
  --color-link: ${spec.colors.link.value.toLowerCase()};
  --color-model: ${spec.colors.model.value.toLowerCase()};

  --font-display: ${f.display.value};
  --font-sans: ${f.sans.value};
  --font-mono: ${f.mono.value};
  --tracking-display: ${t.display.value};
  --tracking-section: ${t.section.value};
  --tracking-widest: ${t.section.value};

  --radius-pill: ${spec.radii.pill.px}px;
  --radius-composer: ${spec.radii.composer.px}px;
  --radius-tile: ${spec.radii.tile.px}px;
  --radius-card: ${spec.radii.card.px}px;
  --radius-bubble: ${spec.radii.bubble.px}px;
  --radius-command: ${spec.radii.command.px}px;
  --radius-media: ${spec.radii.media.px}px;
  --radius-focus: ${spec.radii.focus.px}px;

  --shadow-float: ${spec.shadows.float.value};

  --ease-forge: ${spec.motion.curve.value};
  --ease-exit: ${spec.motion.exitCurve.value};
  --duration-press: ${spec.motion.durationsMs.press.ms}ms;
  --duration-exit: ${spec.motion.durationsMs.exit.ms}ms;
  --duration-state: ${spec.motion.durationsMs.state.ms}ms;
  --duration-panel: ${spec.motion.durationsMs.panel.ms}ms;
  --duration-compact: ${spec.motion.durationsMs.compact.ms}ms;
  --duration-media: ${spec.motion.durationsMs.media.ms}ms;
  --duration-reveal: ${spec.motion.durationsMs.reveal.ms}ms;
  --duration-hero: ${spec.motion.durationsMs.hero.ms}ms;
  --stagger-step: ${spec.motion.durationsMs.stagger.ms}ms;
}
\`\`\``;
}

function packReference(spec) {
  const pack = spec.themePacks["brasa-editorial"];
  const shadow = pack.softFloat;
  const heights = pack.buttonHeight;
  return `### Brasa editorial (Panteão only)

Opt in with \`brasa-editorial\`. Other products keep Pontilhado. All other colors inherit v3.4.

| Role | Value |
|---|---|
${Object.entries(pack.colors).map(([role, value]) => `| ${role} | ${value} |`).join("\n")}

Use surfaceNeutral for ordinary panels. Reserve surface1 for decisions, urgent rows and agent sheets.
Keep selected deadlines marble. Ember on selection must reach 4.5:1.

Use softFloat on the composer without a dark border. Its shadow is \`${shadow.x === 0 ? "0" : `${shadow.x}px`} ${shadow.y}px ${shadow.blur}px ${shadow.spread}px ${shadow.color}\`.
Compact primary, secondary and stage buttons paint at ${heights.primary}, ${heights.secondary} and ${heights.stage} dp. Keep 48 dp targets.
The stage bust measures ${pack.stageBust} dp. Use the Forge curve for state (${pack.durationsMs.state} ms) and panel (${pack.durationsMs.panel} ms) changes.`;
}

function buildMarkdown(spec) {
  const { colorRows, pairRows, accentRows, roleRows, statusRows, radiiRows, densityRows, motionRows, exceptionRows } =
    buildMarkdownTables(spec);
  const pg = spec.iconSizes.portraitGeometry;
  const f = spec.typography.families;
  const t = spec.typography.tracking;
  const l = spec.spacing.layout;

  return `<!-- Generated from packages/brand/tokens/design-tokens.v3.json (v${spec.version}). Run \`node scripts/sync-design-tokens.mjs --write\` after editing the JSON source. -->

# Design Tokens (v${spec.version})

Single source of truth for Pickforge v3 ("Marble and Ember") visual values, reconciled with [pickforge.dev](${spec.reference.site}) on ${spec.reference.recordedAt}.

Machine-readable source: [\`design-tokens.v3.json\`](../packages/brand/tokens/design-tokens.v3.json), published as \`@pickforge/brand/tokens.json\`. The catalogue uses the generated [\`tokens.css\`](./tokens.css). Verify drift offline with \`node scripts/sync-design-tokens.mjs --check\`.

## 1. Color tokens (Pontilhado dark theme)

Write the palette by hand from the versioned token export. Never derive it with \`ColorScheme.fromSeed\` or Tailwind default grays and oranges.

| Token | Value | Role |
| --- | --- | --- |
${colorRows}

### Semantic contrast pairs

| Pair | Values | Ratio | Use |
| --- | --- | --- | --- |
${pairRows}

### Status colors

| Status | Color | Means | Shown with |
| --- | --- | --- | --- |
${statusRows}

The rules for using them are in [COMPONENTS.md](./COMPONENTS.md#101-shared-interaction-rules).

### Optional per-bot light accents (in-app settings)

The default is one ember (\`#FF7A1A\`) across the app. When a user assigns a bot its own light color in settings, pick from these eight values only. The accent replaces \`ember\` in that bot's forge light, ring, caret, text selection and send button. It never tints the marble, a word or a status icon.

| Name | Hex |
| --- | --- |
${accentRows}

## 2. Typography tokens

| Token | Value | Role |
| --- | --- | --- |
| \`${f.display.cssVar}\` | \`${f.display.value}\` | ${f.display.role} |
| \`${f.sans.cssVar}\` | \`${f.sans.value}\` | ${f.sans.role} |
| \`${f.mono.cssVar}\` | \`${f.mono.value}\` | ${f.mono.role} |
| \`${t.display.cssVar}\` | \`${t.display.value}\` | ${t.display.role} |
| \`${t.section.cssVar}\` (\`--tracking-widest\`) | \`${t.section.value}\` | ${t.section.role} |

### App text roles

Pick a role by name and never type a size. A line height above 10 is in sp, otherwise it multiplies the size. \`reading\` is for long text people read, such as chat messages. Everything inside that text sizes itself from it. The system text scale applies on top of every role.

| Role | Face | Size / line height |
| --- | --- | --- |
${roleRows}

## 3. Shape and radii tokens

| Token | Value | Role |
| --- | --- | --- |
${radiiRows}

### Portrait geometry

The static portraits use \`ground\`, \`marble\`, and \`ember\`. Engravings shade between ground and marble. The clear circle uses ground and shares the ember center. All measurements are in square canvas units.

| Drawing | Grid | Ember center (x, y) | Ember radius | Clear radius |
| --- | --- | --- | --- | --- |
| Micro | ${pg.micro.grid} | ${pg.micro.emberCenter.join(", ")} | ${pg.micro.emberRadius} | ${pg.micro.clearRadius} |
| Silhouette | ${pg.silhouette.grid} | ${pg.silhouette.emberCenter.join(", ")} | ${pg.silhouette.emberRadius} | ${pg.silhouette.clearRadius} |
| Engraving | ${pg.engraving.grid} | ${pg.engraving.emberCenter.join(", ")} | ${pg.engraving.emberRadius} | ${pg.engraving.clearRadius} |

## 4. Spacing, density, focus, and icon sizes

| Token / role | Value |
| --- | --- |
| Web container (\`.wrap\`) | \`max-width: ${l.webMaxWidthPx}px\`, \`--edge: ${l.webEdge}\` |
| Web reading column | \`max-width: ${l.webReadingMaxWidthPx}px\` |
| Web masthead height | \`${l.webMastHeight}\` (\`${l.webMastMobilePx}px\` on \`<= 750px\`) |
| Page inset (mobile / app) | \`${l.appPageInsetPx}px\` (\`${l.appPageInsetPx}dp\`) |
| Bubble gutter / gap | \`${l.bubbleGutterPx}px\` / \`${l.bubbleGapPx}px\` |
| List row minimum height | \`${l.listRowMinHeightPx}px\` |
| App header height | \`${l.appHeaderHeightPx}-60px\` |
| Touch target minimum | \`${l.touchTargetMinPx}px\` (icon circles: \`${l.iconButtonPx}-${l.touchTargetMinPx}px\`) |
| Approval CTA height | \`${l.approvalCtaHeightPx}px\` (pill) |
| Keyboard focus ring | \`${spec.focus.outlineWidthPx}px solid ${spec.focus.color}\`, offset \`${spec.focus.outlineOffsetPx}px\`, radius \`${spec.focus.outlineRadiusPx}px\` |
| Icon sizes | Micro \`${spec.iconSizes.microPx.join(", ")}px\`; Silhouette \`${spec.iconSizes.silhouettePx.join(", ")}px\`; Engraving \`${spec.iconSizes.engravingPx.join(", ")}px\`; Lasca solid \`< ${spec.iconSizes.lascaDitherMinPx}px\`, dithered \`>= ${spec.iconSizes.lascaDitherMinPx}px\` |

### Density presets

| Preset | Row min height | Control min height | Section padding | Use |
| --- | --- | --- | --- | --- |
${densityRows}

## 5. Shadows

- **Floating surface lift (\`${spec.shadows.float.cssVar}\`):** \`${spec.shadows.float.value}\`, ${spec.shadows.float.role.toLowerCase()}.
- **Bust floor shadow (\`${spec.shadows.bustFloor.cssVar}\`):** \`${spec.shadows.bustFloor.value}\`, ${spec.shadows.bustFloor.role.toLowerCase()}.
- **Overlay scrim (\`${spec.colors.scrim.cssVar}\`):** \`${spec.colors.scrim.cssValue}\`.

Do not put ember box-shadow glows on buttons or cards. The ember speaks through the forge light and the Lasca.

## 6. Motion tokens

| Token | Value | Role |
| --- | --- | --- |
${motionRows}

Reduced motion sets interface transition durations to \`0ms\`, freezes busts and large Lasca at \`az = ${spec.motion.reducedMotion.bustStaticAzimuthDeg}°\` and \`glow = ${spec.motion.reducedMotion.bustStaticGlow}\`, stops offscreen loops, and keeps all state labels and actions intact. Full rules live in [\`MOTION-AND-INTERACTION.md\`](./MOTION-AND-INTERACTION.md).

## 7. Intentional surface exceptions

| Surface | Intentional difference | Reason |
| --- | --- | --- |
${exceptionRows}

${packReference(spec)}

## 8. CSS reference block

${buildThemeReferenceBlock(spec)}
`;
}

const spec = JSON.parse(readFileSync(sourcePath, "utf8"));
validateSource(spec);

const targets = [
  [cssOutPath, buildCss(spec)],
  [docsOutPath, buildMarkdown(spec)],
];

let drifted = false;
for (const [filePath, expected] of targets) {
  if (mode === "--write") {
    writeFileSync(filePath, expected);
    console.log(`Wrote ${filePath}`);
  } else {
    if (!existsSync(filePath) || readFileSync(filePath, "utf8") !== expected) {
      console.error(`DRIFT: ${filePath} is out of date. Run: node scripts/sync-design-tokens.mjs --write`);
      drifted = true;
    }
  }
}

if (drifted) process.exit(1);
validateFiles();
if (mode === "--check") {
  console.log(`Verified design system tokens v${spec.version} (CSS, DESIGN-TOKENS.md, local files, contrast, catalogue).`);
}
