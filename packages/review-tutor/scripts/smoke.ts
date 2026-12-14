import assert from "node:assert/strict";
import { execFileSync, spawn, spawnSync } from "node:child_process";
import { existsSync } from "node:fs";
import { mkdir, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { version } from "../package.json" with { type: "json" };
import { asset, sha256 } from "./releases.ts";

const binary = resolve(process.argv[2] ?? "dist/standalone", asset);
const home = await mkdtemp(join(tmpdir(), "review tutor "));
const installed = join(home, ".local", "bin", process.platform === "win32" ? "review-tutor.exe" : "review-tutor");
const env = {
  HOME: home, USERPROFILE: home, PATH: join(home, ".local", "bin"),
  SystemRoot: process.env.SystemRoot, TEMP: home, TMP: home,
};
function run(command: string, ...args: string[]) {
  return execFileSync(command, args, { encoding: "utf8", env, cwd: home, timeout: 30000 }).trim();
}

async function checkServer() {
  const git = Bun.which("git");
  assert.ok(git, "Git is required for the server smoke test");
  run(git, "init", "-q");
  const server = spawn(installed, ["worktree", "--no-open"], {
    cwd: home, env: { ...env, PATH: dirname(git) }, timeout: 30000,
  });
  try {
    let url = "";
    for await (const chunk of server.stdout) {
      url += String(chunk);
      if (url.includes("\n")) break;
    }
    assert.ok(url.startsWith("http://127.0.0.1:"), "Server failed to start");
    const response = await fetch(url.trim());
    assert.ok(response.ok && (await response.text()).includes("Review Tutor"));
  } finally {
    server.kill();
  }
}

async function removeTestHome() {
  // The Windows uninstaller can hold bin as its working directory for 15 seconds.
  const retries = process.platform === "win32" ? 100 : 15;
  for (let attempt = 0; ; attempt++) {
    try {
      await rm(home, { recursive: true, force: true });
      return;
    } catch (error) {
      const code = (error as NodeJS.ErrnoException).code ?? "";
      if (attempt >= retries || !["EBUSY", "EPERM", "ENOTEMPTY", "EMFILE", "ENFILE"].includes(code)) throw error;
      await new Promise(resolve => setTimeout(resolve, 200));
    }
  }
}

try {
  assert.equal((await readFile(binary + ".sha256", "utf8")).trim(), `${sha256(await readFile(binary))}  ${asset}`);
  assert.equal(run(binary, "--version"), version);
  const invalid = spawnSync(binary, ["--unknown", "--help"], { env, cwd: home, encoding: "utf8" });
  assert.equal(invalid.status, 2);
  assert.equal(invalid.stdout, "");
  run(binary, "--install");
  assert.equal(run(installed, "--version"), version);
  await checkServer();
  run(installed, "--setup", "all");
  const pi = join(home, ".pi", "agent", "extensions", "review-tutor.ts");
  const claude = join(home, ".claude", "skills", "review-tutor", "SKILL.md");
  const codex = join(home, ".codex", "skills", "review-tutor", "SKILL.md");
  for (const path of [pi, claude, codex]) {
    const command = await readFile(path, "utf8");
    assert.match(command, /review-tutor/);
    assert.doesNotMatch(command, /\bnp[mx]\b/);
  }
  const data = join(home, ".pickforge", "review-tutor", "projects");
  await mkdir(data, { recursive: true });
  await writeFile(join(data, "history"), "keep");
  await writeFile(pi, "personal");
  const custom = join(home, "custom");
  execFileSync(installed, ["--setup", "codex"], { env: { ...env, CODEX_HOME: custom }, cwd: home });
  await rm(installed);
  run(binary, "--install");
  run(installed, "--setup", "all");
  run(installed, "--uninstall");
  for (const path of [installed, claude, codex, join(custom, "skills", "review-tutor", "SKILL.md")]) assert.equal(existsSync(path), false);
  assert.equal(await readFile(pi, "utf8"), "personal");
  assert.equal(await readFile(join(data, "history"), "utf8"), "keep");
} finally {
  await removeTestHome();
}
