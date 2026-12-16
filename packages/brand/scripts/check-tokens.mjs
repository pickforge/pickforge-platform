#!/usr/bin/env node
// Checks that src/tokens.css matches the pinned design token snapshot.
//
//   node scripts/check-tokens.mjs                 check the snapshot and tokens.css
//   node scripts/check-tokens.mjs --sync <file>   replace the snapshot, then check
//
// The snapshot lives in tokens/design-tokens.v3.json so builds work offline,
// without a sibling branding-visual checkout. To update it, export the file
// from the tagged branding-visual commit and pass it to --sync.
import { copyFileSync, readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const packageRoot = join(dirname(fileURLToPath(import.meta.url)), "..");
const snapshotPath = join(packageRoot, "tokens/design-tokens.v3.json");
const tokensPath = join(packageRoot, "src/tokens.css");
export const PINNED_VERSION = "3.2.0";

/** Reads the custom properties of the first `:root {}` block. */
export function rootProperties(css) {
  const block = css.match(/:root\s*\{([\s\S]*?)\n\}/)?.[1] ?? "";
  const properties = new Map();
  const withoutComments = block.replace(/\/\*[\s\S]*?\*\//g, "");
  for (const match of withoutComments.matchAll(/(--[\w-]+)\s*:\s*([^;]+);/g)) properties.set(match[1], match[2].trim());
  return properties;
}

function resolveValue(value, properties, depth = 0) {
  if (depth > 16) throw new Error(`token alias loop near ${value}`);
  return value.replace(/var\((--[\w-]+)\)/g, (_, name) => {
    const next = properties.get(name);
    if (next === undefined) throw new Error(`${name} is used but not defined`);
    return resolveValue(next, properties, depth + 1);
  });
}

/** Lower-cases, collapses spaces, and drops trailing zeros so 0.10 equals 0.1. */
export function normalize(value) {
  return value.toLowerCase().replace(/\s+/g, " ").replace(/(\d\.\d*?)0+\b/g, "$1").replace(/(\d)\.(?=\D|$)/g, "$1").trim();
}

/** Lists every canonical custom property and its expected literal value. */
export function expectedProperties(tokens) {
  const expected = new Map();
  for (const color of Object.values(tokens.colors)) {
    const value = color.cssValue ?? color.value;
    expected.set(color.cssVar, value);
    for (const alias of color.aliases ?? []) expected.set(alias, `var(${color.cssVar})`);
  }
  for (const radius of Object.values(tokens.radii)) expected.set(radius.cssVar, `${radius.px}px`);
  for (const duration of Object.values(tokens.motion.durationsMs)) expected.set(duration.cssVar, `${duration.ms}ms`);
  expected.set(tokens.motion.curve.cssVar, tokens.motion.curve.value);
  expected.set(tokens.typography.families.display.cssVar, tokens.typography.families.display.value);
  return expected;
}

/** Returns a list of drift messages; an empty list means tokens.css matches. */
export function findDrift(tokens, css) {
  const problems = [];
  if (tokens.version !== PINNED_VERSION) problems.push(`snapshot is ${tokens.version}, expected ${PINNED_VERSION}`);
  const actual = rootProperties(css);
  const expected = expectedProperties(tokens);
  const canonical = new Map([...actual, ...expected]);
  for (const [name, value] of expected) {
    if (!actual.has(name)) {
      problems.push(`${name} is missing from tokens.css`);
      continue;
    }
    const want = normalize(resolveValue(value, canonical));
    const have = normalize(resolveValue(actual.get(name), actual));
    if (want !== have) problems.push(`${name} is ${have}, expected ${want}`);
  }
  return problems;
}

function main(argv) {
  const syncIndex = argv.indexOf("--sync");
  if (syncIndex >= 0) {
    const source = argv[syncIndex + 1];
    if (!source) throw new Error("--sync needs the path of a design-tokens.v3.json file");
    copyFileSync(resolve(source), snapshotPath);
  }
  const tokens = JSON.parse(readFileSync(snapshotPath, "utf8"));
  const problems = findDrift(tokens, readFileSync(tokensPath, "utf8"));
  if (problems.length) {
    console.error(`Design token drift against v${tokens.version}:\n- ${problems.join("\n- ")}`);
    process.exitCode = 1;
    return;
  }
  console.log(`tokens.css matches design tokens v${tokens.version}`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main(process.argv.slice(2));
