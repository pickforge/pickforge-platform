import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

const packageRoot = join(import.meta.dirname, "..");

describe("@pickforge/brand CSS exports", () => {
  it("exports every CSS entry", () => {
    const packageJson = JSON.parse(readFileSync(join(packageRoot, "package.json"), "utf8")) as {
      exports: Record<string, string | { types: string; import: string }>;
    };

    for (const target of Object.values(packageJson.exports)) {
      // Built entries (dist/) are checked by the package build.
      if (typeof target !== "string") continue;
      expect(readFileSync(join(packageRoot, target), "utf8").trim()).not.toHaveLength(0);
    }
    expect(packageJson.exports["./portrait"]).toEqual({ types: "./dist/portrait.d.ts", import: "./dist/portrait.js" });
  });

  it("keeps tokens.css in step with the pinned v3.2.0 snapshot", () => {
    const output = execFileSync(process.execPath, [join(packageRoot, "scripts/check-tokens.mjs")], { encoding: "utf8" });
    expect(output).toContain("v3.2.0");
    const tokens = readFileSync(join(packageRoot, "src/tokens.css"), "utf8");
    for (const declaration of [
      "--pf-surface-1: #0f0f11", "--pf-surface-2: #17171a", "--pf-text-hi: #f2f2f3", "--pf-text-low: #8b8b93",
      "--pf-text-body: color-mix(in srgb, var(--pf-text-hi) 65%, var(--pf-text-low))",
      "--pf-marble: #e9e6df", "--pf-on-marble: #0a0a0b", "--pf-on-ember: #0a0a0b", "--pf-hairline: rgba(255, 255, 255, 0.1)",
      "--pf-dur-press: 140ms", "--pf-dur-state: 220ms", "--pf-dur-panel: 340ms", "--pf-dur-media: 460ms",
      "--pf-dur-reveal: 720ms", "--pf-dur-hero: 820ms", "--color-ground: var(--pf-surface)", "--duration-panel: var(--pf-dur-panel)",
    ]) expect(tokens).toContain(declaration);
  });

  it("ships token-only components with the press, selector, panel, and reduced-motion contract", () => {
    const components = readFileSync(join(packageRoot, "src/components.css"), "utf8");
    for (const selector of [".pf-btn--primary", ".pf-btn--secondary", ".pf-btn--ember", ".pf-selector-indicator", ".pf-row", ".pf-field-error", ".pf-command-copy", ".pf-progress-bar", ".pf-error-inline", ".pf-panel[data-open]"])
      expect(components).toContain(selector);
    expect(components).toContain("transform: scale(0.94)");
    expect(components).toContain("transition: transform var(--pf-dur-panel) var(--pf-ease-forge)");
    expect(components).toContain("min-height: var(--pf-row-min-h)");
    expect(components).toContain("outline: var(--pf-focus-width) solid currentColor");
    expect(components).toMatch(/@media \(prefers-reduced-motion: reduce\) \{[\s\S]*\.pf-panel \{\n\s*transition: none;/);
    expect(components).not.toMatch(/#[0-9a-fA-F]{3,8}\b/);
    expect(components).not.toMatch(/^\s*@import\b/m);
  });

  it("exports the shared app chrome and keeps it token-only", () => {
    const packageJson = JSON.parse(readFileSync(join(packageRoot, "package.json"), "utf8")) as {
      exports: Record<string, string>;
    };
    expect(packageJson.exports).toHaveProperty("./chrome.css", "./src/chrome.css");

    const chrome = readFileSync(join(packageRoot, "src/chrome.css"), "utf8");
    for (const selector of [".pf-titlebar", ".pf-mark", ".pf-winctl", ".pf-resize", ".pf-statusbar"]) {
      expect(chrome).toContain(selector);
    }
    expect(chrome).not.toMatch(/#[0-9a-fA-F]{3,8}\b/);
    expect(chrome).not.toMatch(/^\s*@import\b/m);
    expect(chrome).toContain(".pf-titlebar-right .pf-pill--dot {\n  pointer-events: auto;");
  });

  it("keeps canonical prefixed tokens and unprefixed compatibility tokens", () => {
    const tokens = readFileSync(join(packageRoot, "src/tokens.css"), "utf8");
    const compat = readFileSync(join(packageRoot, "src/compat-unprefixed.css"), "utf8");

    expect(tokens).toContain("--pf-ember: #ff7a1a");
    expect(tokens).toContain("--pf-surface: #0a0a0b");
    expect(compat).toContain("--ember: var(--pf-ember)");
    expect(compat).toContain("--surface: var(--pf-surface)");
    expect(compat).toContain("--radius-card: var(--pf-radius-lg)");
    expect(compat).toContain("--muted: var(--pf-text-low)");
  });
});
