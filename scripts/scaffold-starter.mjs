#!/usr/bin/env node
// Copies one or more starters into a new product folder and fills placeholders.
// One target lands at the root of --out. Several targets land in --out/<target>/
// with a combined root AGENTS.md and CLAUDE.md. The design check always lands at the root.
import { copyFileSync, existsSync, mkdirSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { parseArgs } from "node:util";

export const STARTERS_DIR = resolve(dirname(fileURLToPath(import.meta.url)), "../starters");
/** The platform commit every starter pins. check-starters.mjs compares the manifests with it. */
export const PLATFORM = "36bb78e9afbe92182a20b5077fa4f297e9b6c76b";
export const TARGETS = {
  web: { pkg: "@pickforge/brand", platforms: "web", ui: ["src/**", "public/**"] },
  flutter: { pkg: "pickforge_brand", platforms: "android,ios", ui: ["lib/**"] },
  "rust-cli": { pkg: "pickforge-cli-ui", platforms: "linux,macos,windows", ui: ["src/**"] },
  "rust-native": { pkg: "pickforge-ui-tokens", platforms: "linux", ui: ["src/**"] },
};
const SKIP = new Set(["node_modules", "target", ".dart_tool", "build", "dist", ".astro", ".fvm", "Cargo.lock", "pubspec.lock", "bun.lock"]);
// Values land inside Rust, Dart, TOML, YAML and JSON strings, so quoting and interpolation characters are refused.
const UNSAFE = /["'`\\$<>{}\p{Cc}]/u;

const USAGE = `Usage: node scripts/scaffold-starter.mjs --target <${Object.keys(TARGETS).join("|")}>[,...]
  --name "<Name>" --slug "<slug>" --symbol "<symbol>" --portrait "<portrait>" --out "<dir>"
  [--platforms "<p1,p2>"]   default depends on the target`;

export function validate(opts) {
  const targets = String(opts.targets ?? opts.target ?? "").split(",").map((t) => t.trim()).filter(Boolean);
  if (targets.length === 0) throw new Error("--target is required");
  for (const t of targets) if (!Object.hasOwn(TARGETS, t)) throw new Error(`unknown target "${t}"`);
  if (new Set(targets).size !== targets.length) throw new Error("each target may appear once");
  for (const key of ["name", "slug", "symbol", "portrait", "out"]) {
    if (!opts[key]?.trim()) throw new Error(`--${key} is required`);
  }
  if (!/^[a-z][a-z0-9]*(-[a-z0-9]+)*$/.test(opts.slug)) throw new Error("--slug must be lowercase kebab-case, such as my-tool");
  for (const key of ["name", "symbol", "portrait", "platforms"]) {
    if (opts[key] !== undefined && UNSAFE.test(opts[key])) throw new Error(`--${key} must not contain quotes, backslashes, $, <, >, braces or control characters`);
  }
  return { ...opts, targets };
}

function values(opts, target) {
  return {
    PRODUCT_NAME: opts.name.trim(),
    PRODUCT_SLUG: opts.slug,
    PRODUCT_SNAKE: opts.slug.replaceAll("-", "_"),
    SYMBOL: opts.symbol.trim(),
    PORTRAIT: opts.portrait.trim(),
    PLATFORMS: opts.platforms?.trim() || TARGETS[target].platforms,
  };
}

export function fill(text, vars) {
  return text.replace(/\{\{([A-Z_]+)\}\}/g, (match, key) => vars[key] ?? match);
}

function copyTree(from, to, vars) {
  mkdirSync(to, { recursive: true });
  for (const entry of readdirSync(from)) {
    if (SKIP.has(entry)) continue;
    const src = join(from, entry);
    const outName = entry.endsWith(".tmpl") ? entry.slice(0, -5) : entry;
    const dest = join(to, outName);
    if (statSync(src).isDirectory()) copyTree(src, dest, vars);
    else writeFileSync(dest, fill(readFileSync(src, "utf8"), vars));
  }
}

function combinedAgents(opts) {
  const first = readFileSync(join(STARTERS_DIR, opts.targets[0], "AGENTS.md"), "utf8");
  const rule = first.split("\n\n").find((p) => p.startsWith("Design system reuse rule:"));
  const generic = rule
    .replace(/The shared package for this target is .*?(?=Do not copy)/, "")
    .replace(/add it to `[^`]+` in/, "add it to the matching shared package in");
  const rows = opts.targets.map((t) => `- \`${t}/\` uses \`${TARGETS[t].pkg}\` for ${values(opts, t).PLATFORMS}. Its own \`AGENTS.md\` lists what to reuse and how to check it.`);
  return `${opts.name.trim()} (\`${opts.slug}\`, symbol ${opts.symbol.trim()}, portrait ${opts.portrait.trim()}) is a Pickforge product.\n\n${generic}\n\n${rows.join("\n")}\n`;
}

function addDesignCheck(out, targets, multi) {
  mkdirSync(join(out, ".github/workflows"), { recursive: true });
  mkdirSync(join(out, "scripts"), { recursive: true });
  copyFileSync(join(STARTERS_DIR, "design.yml"), join(out, ".github/workflows/design.yml"));
  copyFileSync(join(STARTERS_DIR, "../design/design-check.sh"), join(out, "scripts/design-check.sh"));
  const paths = targets.flatMap((t) => TARGETS[t].ui.map((path) => (multi ? `${t}/${path}` : path)));
  writeFileSync(join(out, "design-system.json"), `${JSON.stringify({ platform: PLATFORM, paths }, null, 2)}\n`);
}

export function scaffold(rawOpts) {
  const opts = validate(rawOpts);
  const out = resolve(opts.out);
  if (existsSync(out) && readdirSync(out).length > 0) throw new Error(`${out} is not empty; choose a new folder`);
  const multi = opts.targets.length > 1;
  for (const target of opts.targets) {
    copyTree(join(STARTERS_DIR, target), multi ? join(out, target) : out, values(opts, target));
  }
  addDesignCheck(out, opts.targets, multi);
  if (multi) {
    writeFileSync(join(out, "AGENTS.md"), combinedAgents(opts));
    writeFileSync(join(out, "CLAUDE.md"), "@AGENTS.md\n");
  }
  return { out, targets: opts.targets };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const { values: opts } = parseArgs({
      options: Object.fromEntries(["target", "targets", "name", "slug", "symbol", "portrait", "platforms", "out"].map((k) => [k, { type: "string" }]).concat([["help", { type: "boolean", short: "h" }]])),
    });
    if (opts.help) {
      console.log(USAGE);
    } else {
      const { out, targets } = scaffold(opts);
      console.log(`Created ${targets.join(", ")} in ${out}`);
    }
  } catch (error) {
    console.error(`scaffold-starter: ${error.message}\n\n${USAGE}`);
    process.exit(2);
  }
}
