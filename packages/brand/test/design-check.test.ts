import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { afterEach, beforeEach, describe, expect, it } from "vitest";

const script = resolve("packages/brand/scripts/design-check.mjs");
const platform = "a".repeat(40);
let root = "";

const git = (...args: string[]) =>
  execFileSync("git", ["-c", "user.name=t", "-c", "user.email=t@t", "-c", "commit.gpgsign=false", ...args], { cwd: root, encoding: "utf8" });
const write = (path: string, text: string) => {
  mkdirSync(dirname(join(root, path)), { recursive: true });
  writeFileSync(join(root, path), text);
};
const config = (extra = {}) => write("design-system.json", JSON.stringify({ platform, paths: ["lib/**", "web/**"], ...extra }));
const check = (...args: string[]) => {
  try {
    return { code: 0, out: execFileSync("node", [script, "--root", root, "--base", "main", ...args], { encoding: "utf8", stdio: "pipe" }) };
  } catch (error) {
    const failed = error as { status: number; stdout: string; stderr: string };
    return { code: failed.status, out: failed.stdout + failed.stderr };
  }
};

const old = "final a = Text('x', style: TextStyle(fontSize: 13));\nfinal b = CircularProgressIndicator();\nfinal c = 1;\nfinal d = 2;\n";

beforeEach(() => {
  root = mkdtempSync(join(tmpdir(), "design-check-"));
  git("init", "-q", "-b", "main");
  config();
  write("lib/a.dart", old);
  git("add", "-A");
  git("commit", "-qm", "base");
  git("switch", "-qc", "work");
});
afterEach(() => rmSync(root, { recursive: true, force: true }));

describe("design-check", () => {
  it("accepts old drift and fails on one more of the same value", () => {
    expect(check()).toMatchObject({ code: 0 });
    write("lib/a.dart", `${old}final e = TextStyle(fontSize: 13);\n`);
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("lib/a.dart:5  raw-font-size  13") });
  });

  it("does not let one value replace another", () => {
    write("lib/a.dart", old.replace("fontSize: 13", "fontSize: 14"));
    expect(check().out).toContain("NEW  lib/a.dart:1  raw-font-size  14");
  });

  it("follows a moved file and still counts what it gained", () => {
    renameSync(join(root, "lib/a.dart"), join(root, "lib/b.dart"));
    expect(check().code).toBe(0);
    write("lib/b.dart", `${old}final e = Icons.close;\n`);
    expect(check().out).toContain("1 new, 2 old");
  });

  it("keeps checking a path that left the configuration", () => {
    config({ paths: ["web/**"] });
    write("lib/a.dart", `${old}final e = showModalBottomSheet<void>(x);\n`);
    expect(check().out).toContain("stock-sheet");
  });

  it("reads styles inside scripts, and skips comments, strings and selectors", () => {
    write("web/a.ts", "// #ff0000\nconst u = 'https://x.dev/#add';\nconst s = `a { color: #ABCDEF; /* #111111 */ --color-ember: red }`;\n");
    write("web/b.css", "#add { color: var(--color-ink) }\n.x { color: var(--color-ember) }\n");
    write("lib/c.dart", "// Icons.close\nfinal a = 'fontSize: 12, Icons.add';\nfinal b = colors.length;\n");
    const { out } = check();
    expect(out).toContain("raw-color  #abcdef");
    expect(out).toContain("token-shadow  --color-ember:red");
    expect(out).toContain("2 new, 2 old");
  });

  it("wants a reason for an exception and reports one that no longer applies", () => {
    write("lib/a.dart", `${old}final e = Color(0xFF36C5F0);\n`);
    const entry = { rule: "raw-color", path: "lib/a.dart", values: ["Color(0xFF36C5F0)"] };
    config({ exceptions: [entry] });
    expect(check()).toMatchObject({ code: 2, out: expect.stringContaining("reason") });
    config({ exceptions: [{ ...entry, reason: "Slack logo" }] });
    expect(check()).toMatchObject({ code: 0, out: expect.stringContaining("1 with a reason") });
    write("lib/a.dart", old);
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("UNUSED") });
  });

  it("fails on a pin that is not the revision of the checker", () => {
    write("pubspec.yaml", `  git:\n    url: https://github.com/pickforge/pickforge-platform.git\n    path: packages/flutter_brand\n    ref: ${"b".repeat(40)}\n`);
    expect(check().out).toContain("old-pin");
    write("pubspec.yaml", `  git:\n    url: https://github.com/pickforge/pickforge-platform.git\n    ref: ${platform}\n`);
    expect(check().code).toBe(0);
  });

  it("fills a token block, trusts it and fails when someone edits it", () => {
    write("web/page.ts", "export const css = `/* pickforge tokens: start. Written by design-check --write. */\n/* pickforge tokens: end */\n.x { color: var(--color-ink) }`;\n");
    expect(check().out).toContain("stale-tokens");
    expect(check("--write").out).toContain("wrote web/page.ts");
    expect(check().code).toBe(0);
    const filled = readFileSync(join(root, "web/page.ts"), "utf8");
    expect(filled).toContain("--color-done: #5db8a6;");
    write("web/page.ts", filled.replace("#5db8a6", "#5db8a7"));
    expect(check().out).toContain("stale-tokens");
  });

  it("compares with the parent on the main branch and with a folder when there is no history", () => {
    write("lib/a.dart", `${old}final e = Icons.close;\n`);
    git("commit", "-qam", "drift");
    git("branch", "-qf", "main");
    expect(check().out).toContain("1 new");
    const base = mkdtempSync(join(tmpdir(), "design-base-"));
    execFileSync("sh", ["-c", `git archive main~1 | tar -x -C "${base}"`], { cwd: root });
    rmSync(join(root, ".git"), { recursive: true });
    expect(check("--base-dir", base).out).toContain("1 new, 2 old");
    rmSync(base, { recursive: true });
  });
});
