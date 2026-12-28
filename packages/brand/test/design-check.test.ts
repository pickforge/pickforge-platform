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

  it("gives the old drift of a moved file to its closest copy", () => {
    renameSync(join(root, "lib/a.dart"), join(root, "lib/b.dart"));
    write("test/copy.dart", old);
    write("lib/c.dart", `${old.split("\n").slice(1).join("\n")}final x = 1;\n`.replace("CircularProgressIndicator()", "0"));
    expect(check().out).toContain("0 new, 2 old");
  });

  it("refuses a clone without a parent instead of passing", () => {
    const clone = mkdtempSync(join(tmpdir(), "design-clone-"));
    write("lib/a.dart", `${old}final e = Icons.close;\n`);
    git("commit", "-qam", "drift");
    git("branch", "-qf", "main");
    execFileSync("git", ["clone", "-q", "--depth", "1", "--branch", "main", `file://${root}`, clone]);
    const main = root;
    root = clone;
    expect(check()).toMatchObject({ code: 2, out: expect.stringContaining("depth of 2") });
    root = main;
    rmSync(clone, { recursive: true });
  });

  it("keeps checking a path that left the configuration", () => {
    config({ paths: ["web/**"] });
    write("lib/a.dart", `${old}final e = showModalBottomSheet<void>(x);\n`);
    expect(check().out).toContain("stock-sheet");
  });

  it("finds values in the ways each language writes them", () => {
    const cases: Record<string, [string, number]> = {
      "lib/x.dart": ["final a = Color(\n  0xFFFF0000,\n);\nfinal b = ui.Color(0XFF_FF_00_00);\nfinal c = cupertino.CupertinoIcons.add;\nfinal d = [p.endsWith(r'\\'), TextStyle(fontSize: 19), 'z'];\nfinal e = CupertinoActivityIndicator.partiallyRevealed(progress: 1);\n", 5],
      "web/x.css": ['.a::before { content: "/*"; }\n.b { color: #ff0000; font-size: 20px; }\n.c::before { content: "*/"; }\n', 2],
      "web/x.ts": ["const s = `a { color: #ABCDEF; /* #111111 */ --color-ember: red }`;\nconst t = { fontSize: '19px', fill: \"#fff\" };\n", 4],
      "web/x.svelte": ['<div style:--color-ember="red" style="color: #ff0000">Hi</div>\n<style>.a { font: 600 14px var(--font-sans) }</style>\n', 3],
      "web/x.kt": ["val a = Color(0xFFFF0000L)\n", 1],
    };
    for (const [path, [text]] of Object.entries(cases)) write(path, text);
    const { out } = check();
    for (const [path, [, count]] of Object.entries(cases)) {
      expect([path, out.split("\n").filter((line) => line.startsWith(`NEW  ${path}`)).length]).toEqual([path, count]);
    }
  });

  it("stays quiet on comments, prose, selectors, links and line heights", () => {
    write("lib/x.dart", "// Icons.close\nfinal a = 'fontSize: 12, Icons.add';\nfinal b = colors.length;\nfinal c = switch (x) { 1:// Icons.close\n 2 };\n");
    write("web/x.css", "#add { color: var(--color-ink) }\n  #feed div,\na:hover #fade { color: var(--color-ember) }\n.t { font: 500 var(--size)/20px var(--font-sans) }\n");
    write("web/x.html", "<p>Order: #1234, don't stop</p><!-- #ff0000 --><a href=\"#fade\">It's #2026</a>\n");
    write("web/x.ts", "// #ff0000\nconst u = 'https://x.dev/#add';\nconst s = `x ${a.replace(\"`\", \"\")}`;\n// #ff0000\nconst r = /[\"'`]/; // #ff0000\nconst q = root.querySelector(\"#add\");\nconst cfg = {\n  font: \"var(--font-mono)\",\n  width: \"240px\",\n};\n");
    write("web/x.rs", "fn f<'a>(x: &str) { // Rgb::new(1, 2, 3) isn't used\n}\n");
    write("web/x.kt", "const val FLAG = 0x00000001\n");
    expect(check().out).toContain("0 new, 2 old");
  });

  it("wants a reason for an exception and reports one that no longer applies", () => {
    write("lib/a.dart", `${old}final e = Color(0xFF36C5F0);\n`);
    const entry = { rule: "raw-color", path: "lib/a.dart", values: ["Color(0xFF36C5F0)"] };
    config({ exceptions: [entry] });
    expect(check()).toMatchObject({ code: 2, out: expect.stringContaining("reason") });
    config({ exceptions: [{ ...entry, reason: "Slack logo" }] });
    expect(check("--accepted")).toMatchObject({ code: 0, out: expect.stringContaining("1 with a reason") });
    write("lib/a.dart", old);
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("UNUSED") });
  });

  it("fails when the configuration checks less or excuses more than the base", () => {
    config({ ignore: [{ path: "**", reason: "Later" }] });
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("LOOSENED  lib/a.dart  is no longer checked") });
    // The merge was the owner's answer, so the main branch does not ask again.
    expect(check("--accepted").code).toBe(0);
    config({ paths: ["web/**"] });
    expect(check().out).toContain("LOOSENED  lib/a.dart");
    config({ ignore: [{ path: "lib/next/**", reason: "Later" }] });
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("LOOSENED  lib/next/**  is a new ignore") });
    config({ paths: ["**"] });
    expect(check().code).toBe(0);
  });

  it("follows a file that moves out of the checked paths", () => {
    mkdirSync(join(root, "src"));
    renameSync(join(root, "lib/a.dart"), join(root, "src/a.dart"));
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("LOOSENED  src/a.dart  is no longer checked") });
    config({ paths: ["src/**"] });
    expect(check().code).toBe(0);
  });

  it("asks for the exceptions of a first configuration too", () => {
    rmSync(join(root, "design-system.json"));
    git("commit", "-qam", "no configuration");
    git("branch", "-qf", "main");
    git("commit", "-qm", "next", "--allow-empty");
    config();
    expect(check()).toMatchObject({ code: 0, out: expect.stringContaining("0 new, 2 old") });
    write("lib/a.dart", `${old}final e = Color(0xFF36C5F0);\n`);
    config({ exceptions: [{ rule: "raw-color", path: "lib/a.dart", values: ["Color(0xFF36C5F0)"], reason: "Slack logo" }] });
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("is a new exception") });
  });

  it("asks once for an exception and lets it follow a moved file", () => {
    const logo = `${old}final e = Color(0xFF36C5F0);\n`;
    const entry = { rule: "raw-color", path: "lib/a.dart", values: ["Color(0xFF36C5F0)"], reason: "Slack logo" };
    write("lib/a.dart", logo);
    config({ exceptions: [entry] });
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("LOOSENED  lib/a.dart  raw-color") });
    git("add", "-A");
    git("commit", "-qm", "accepted");
    git("branch", "-qf", "main");
    git("commit", "-qm", "next", "--allow-empty");
    expect(check().code).toBe(0);
    renameSync(join(root, "lib/a.dart"), join(root, "lib/b.dart"));
    config({ exceptions: [{ ...entry, path: "lib/b.dart" }] });
    expect(check()).toMatchObject({ code: 0, out: expect.stringContaining("1 with a reason") });
  });

  it("never forgives an old pin, also when only the platform moves", () => {
    write("Cargo.toml", `# Tokens from pickforge/pickforge-platform\n[dependencies]\nother = { git = "https://github.com/x/y.git", rev = "${"c".repeat(40)}" }\ntokens = { rev = "${platform}", git = "https://github.com/pickforge/pickforge-platform.git" }\n`);
    git("add", "-A");
    git("commit", "-qm", "pin");
    git("branch", "-qf", "main");
    git("commit", "-qm", "next", "--allow-empty");
    expect(check().code).toBe(0);
    config({ platform: "b".repeat(40) });
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("NEW  Cargo.toml:4  old-pin") });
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
    // An old block on main is not forgiven either, or anything could hide in it.
    git("add", "-A");
    git("commit", "-qm", "stale");
    git("branch", "-qf", "main");
    git("commit", "-qm", "next", "--allow-empty");
    expect(check()).toMatchObject({ code: 1, out: expect.stringContaining("stale-tokens") });
    config({ ignore: [{ path: "web/**", reason: "Fixture" }] });
    expect(check("--write").out).toBe("");
  });

  it("compares with the parent on the main branch and with a folder when there is no history", () => {
    write("lib/a.dart", `${old}final e = Icons.close;\n`);
    git("commit", "-qam", "drift");
    git("branch", "-qf", "main");
    expect(check().out).toContain("1 new");
    expect(check("--base", "0".repeat(40)).out).toContain("1 new");
    const base = mkdtempSync(join(tmpdir(), "design-base-"));
    execFileSync("sh", ["-c", `git archive main~1 | tar -x -C "${base}"`], { cwd: root });
    rmSync(join(root, ".git"), { recursive: true });
    expect(check("--base-dir", base).out).toContain("1 new, 2 old");
    rmSync(base, { recursive: true });
  });
});
