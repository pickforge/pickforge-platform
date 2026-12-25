import { spawnSync } from "node:child_process";
import { cpSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { afterEach, describe, expect, it } from "vitest";

const SCRIPT = fileURLToPath(new URL("../../../scripts/check-edge-function-imports.mjs", import.meta.url));
const roots: string[] = [];

/** Runs the check on its own tree, with `fetch` replaced so no test uses the network. */
function check(files: Record<string, string>, fetchStub: string) {
  const root = mkdtempSync(join(tmpdir(), "edge-function-imports-"));
  roots.push(root);
  mkdirSync(join(root, "scripts"));
  mkdirSync(join(root, "supabase/functions"), { recursive: true });
  cpSync(SCRIPT, join(root, "scripts/check.mjs"));
  writeFileSync(join(root, "fetch.mjs"), fetchStub);
  for (const [name, content] of Object.entries(files)) {
    writeFileSync(join(root, "supabase/functions", name), content);
  }
  return spawnSync(process.execPath, ["--import", join(root, "fetch.mjs"), join(root, "scripts/check.mjs")], {
    cwd: root,
    encoding: "utf8",
  });
}

const ALWAYS_PUBLISHED = "globalThis.fetch = async () => new Response('{}');";

afterEach(() => {
  for (const root of roots.splice(0)) rmSync(root, { recursive: true });
});

describe("check-edge-function-imports", () => {
  it.each(["1.2.3 || 2.0.0", "1.2.3.4", "1.2.3beta", "1.2.3-", "^1.2.3", "1.2"])("rejects %s", (version) => {
    const result = check({ "index.ts": `import "npm:demo@${version}";` }, ALWAYS_PUBLISHED);

    expect(result.status).toBe(1);
    expect(result.stderr).toContain("must pin an exact version");
  });

  it("accepts exact versions, prereleases and subpaths", () => {
    const result = check(
      { "index.ts": 'import "npm:demo@1.2.3"; import "npm:@scope/demo@1.2.3-beta.1/sub/path";' },
      ALWAYS_PUBLISHED,
    );

    expect(result.stdout).toContain("2 npm imports are published.");
  });

  it.each(["ts", "tsx", "js", "mjs", "json", "jsonc"])("reads .%s files", (extension) => {
    const result = check({ [`file.${extension}`]: '"npm:demo@latest"' }, ALWAYS_PUBLISHED);

    expect(result.stderr).toContain(`file.${extension}`);
  });

  it("waits between retries", () => {
    const result = check(
      { "index.ts": 'import "npm:demo@1.2.3";' },
      `let calls = 0; let last;
      globalThis.fetch = async () => {
        const now = performance.now();
        if (last !== undefined) console.log("gap", Math.round(now - last));
        last = now;
        calls += 1;
        return new Response("{}", { status: calls < 3 ? 503 : 200 });
      };`,
    );

    const gaps = [...result.stdout.matchAll(/gap (\d+)/g)].map((match) => Number(match[1]));
    expect(result.status).toBe(0);
    expect(gaps).toHaveLength(2);
    expect(Math.min(...gaps)).toBeGreaterThan(400);
  });
});
