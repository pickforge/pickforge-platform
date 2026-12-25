#!/usr/bin/env node
// Checks that every npm: import in supabase/functions pins a version published on npm.
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("../supabase/functions/", import.meta.url));
const uses = new Map();
for (const file of readdirSync(root, { recursive: true })) {
  if (!/\.(tsx?|m?js|jsonc?)$/.test(file)) continue;
  for (const [, specifier] of readFileSync(join(root, file), "utf8").matchAll(/["']npm:([^"']+)["']/g)) {
    uses.set(specifier, [...(uses.get(specifier) ?? []), file]);
  }
}

async function problem(specifier) {
  const match = /^((?:@[^/@]+\/)?[^/@]+)@(\d+\.\d+\.\d+(?:-[\da-z-]+(?:\.[\da-z-]+)*)?)(?:\/.*)?$/i.exec(specifier);
  if (match === null) return "must pin an exact version";
  const url = `https://registry.npmjs.org/${match[1].replace("/", "%2f")}/${match[2]}`;
  let result = "";
  for (let attempt = 0; attempt < 3; attempt += 1) {
    if (attempt > 0) await sleep(attempt * 500);
    try {
      const response = await fetch(url, { signal: AbortSignal.timeout(10_000) });
      if (response.ok) return null;
      if (response.status === 404) return "is not published on npm";
      result = `could not be checked: npm returned ${response.status}`;
    } catch (error) {
      result = `could not be checked: ${error.message}`;
    }
  }
  return result;
}

const errors = await Promise.all(
  [...uses].map(async ([specifier, files]) => {
    const reason = await problem(specifier);
    return reason === null ? [] : [`npm:${specifier} ${reason} (${files.join(", ")})`];
  }),
);
if (uses.size === 0) errors.push(["no npm: imports found in supabase/functions"]);
if (errors.flat().length > 0) {
  console.error(errors.flat().join("\n"));
  process.exit(1);
}
console.log(`${uses.size} npm imports are published.`);
