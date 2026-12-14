import { spawn, spawnSync } from "node:child_process";
import { randomUUID } from "node:crypto";
import { link, lstat, mkdir, readdir, readFile, rename, unlink, writeFile } from "node:fs/promises";
import { homedir } from "node:os";
import { basename, dirname, isAbsolute, join } from "node:path";
import { version } from "../package.json" with { type: "json" };
import { download, latestVersion, newer, sha256 } from "./releases.ts";

const windows = process.platform === "win32";
const bin = join(homedir(), ".local", "bin");
const executable = join(bin, windows ? "review-tutor.exe" : "review-tutor");
const receipt = join(bin, ".review-tutor.json");

interface Receipt {
  version: string;
  hash: string;
  agents: Record<string, string>;
}

async function inspect(path: string) {
  return lstat(path).catch((error: NodeJS.ErrnoException) => {
    if (error.code !== "ENOENT") throw error;
    return undefined;
  });
}

async function exists(path: string): Promise<boolean> {
  const file = await inspect(path);
  if (file && !file.isFile()) throw new Error(`Expected a regular file at ${path}`);
  return Boolean(file);
}

async function installed(): Promise<Receipt | undefined> {
  const hasBinary = await exists(executable);
  if (await exists(receipt)) {
    const state = JSON.parse(await readFile(receipt, "utf8")) as Receipt;
    if (!hasBinary) return { ...state, hash: "" };
    if (sha256(await readFile(executable)) === state.hash) return state;
  } else if (!hasBinary) return;
  throw new Error(`Refusing to change an unmanaged or modified installation at ${executable}`);
}

async function save(state: Receipt) {
  const temp = `${receipt}.${randomUUID()}`;
  await writeFile(temp, JSON.stringify(state), { flag: "wx", mode: 0o600 });
  await rename(temp, receipt);
}

function backupPath(hash: string) {
  return join(bin, `.review-tutor-${hash}-${randomUUID()}.old`);
}

// A detached Windows server may keep its old executable locked past the retry window.
async function cleanOldExecutables() {
  if (!windows) return;
  for (const file of await readdir(bin)) {
    const match = /^\.review-tutor-([0-9a-f]{64})-[0-9a-f-]{36}\.old$/.exec(file);
    if (!match) continue;
    const path = join(bin, file);
    try {
      if ((await inspect(path))?.isFile() && sha256(await readFile(path)) === match[1]) await unlink(path);
    } catch {
      // A running server can still hold the file. Retry on the next install or removal.
    }
  }
}

// Windows permits renaming a running executable but can defer deletion until exit.
async function discard(path: string) {
  try {
    await unlink(path);
  } catch (error) {
    if (!windows) throw error;
    // Only a generated file name reaches cmd. The home path stays in cwd.
    const file = basename(path);
    const cmd = join(process.env.SystemRoot!, "System32", "cmd.exe");
    const cleanup = spawn(cmd, ["/d", "/c",
      `for /L %i in (1,1,15) do @if exist ${file} (del /q ${file} 2>nul & if exist ${file} "%SystemRoot%\\System32\\ping.exe" -n 2 127.0.0.1 >nul)`],
    { cwd: bin, detached: true, windowsHide: true, windowsVerbatimArguments: true, stdio: "ignore" });
    cleanup.on("error", () => console.error(`Could not remove ${path} after exit`));
    cleanup.unref();
  }
}

function verifyVersion(stage: string, target: string) {
  const probe = spawnSync(stage, ["--version"], { encoding: "utf8", timeout: 10000 });
  if (probe.status !== 0 || probe.stdout.trim() !== target) throw new Error("Review Tutor version check failed");
}

async function replace(stage: string, target: string, hash: string, state?: Receipt) {
  const current = await installed();
  const previousHash = current?.hash;
  if (previousHash !== state?.hash) throw new Error("Installation changed. Retry the command.");
  const backup = backupPath(previousHash ?? hash);
  if (previousHash) {
    if (windows) await rename(executable, backup);
    else await link(executable, backup);
  }
  try {
    await rename(stage, executable);
    await save({ version: target, hash, agents: current?.agents ?? {} });
  } catch (error) {
    if (previousHash) await rename(backup, executable);
    else if (!await exists(stage)) await unlink(executable);
    throw error;
  }
  if (previousHash) await discard(backup);
}

async function install(bytes: Buffer, target: string, state?: Receipt) {
  if (state && newer(state.version, target)) throw new Error("Refusing to downgrade Review Tutor");
  await mkdir(bin, { recursive: true });
  await cleanOldExecutables();
  const stage = join(bin, `.review-tutor-${randomUUID()}${windows ? ".exe" : ""}`);
  await writeFile(stage, bytes, { flag: "wx", mode: 0o755 });
  try {
    verifyVersion(stage, target);
    await replace(stage, target, sha256(bytes), state);
  } finally {
    if (await exists(stage)) await unlink(stage);
  }
  console.log(`Installed Review Tutor ${target} at ${executable}`);
  const command = windows ? '& "$HOME/.local/bin/review-tutor.exe"' : '"$HOME/.local/bin/review-tutor"';
  console.log(`Configure agents with ${command} --setup all (or pi, claude, codex).`);
  console.log(`For the short command, add ${bin} to PATH.`);
}

function agentPaths() {
  const home = homedir();
  return {
    codex: join(process.env.CODEX_HOME || join(home, ".codex"), "skills", "review-tutor", "SKILL.md"),
    claude: join(process.env.CLAUDE_CONFIG_DIR || join(home, ".claude"), "skills", "review-tutor", "SKILL.md"),
    pi: join(process.env.PI_CODING_AGENT_DIR || join(home, ".pi", "agent"), "extensions", "review-tutor.ts"),
  };
}

type Agents = Record<keyof ReturnType<typeof agentPaths>, string>;

async function removeCommands(state: Receipt) {
  const skill = join("skills", "review-tutor", "SKILL.md");
  const extension = join("extensions", "review-tutor.ts");
  for (const [path, hash] of Object.entries(state.agents)) {
    if (!isAbsolute(path) || !(path.endsWith(skill) || path.endsWith(extension))) continue;
    const file = await inspect(path);
    if (!file) continue;
    if (file.isFile() && sha256(await readFile(path)) === hash) await unlink(path);
    else console.error(`Kept existing file: ${path}`);
  }
}

async function configure(state: Receipt, agents: Agents, selection: string) {
  const paths = agentPaths();
  if (selection !== "all" && !Object.hasOwn(paths, selection)) {
    throw new Error("Use --setup pi, claude, codex or all");
  }
  const names = selection === "all" ? Object.keys(paths) : [selection];
  for (const name of names as (keyof Agents)[]) {
    const path = paths[name];
    if (!isAbsolute(path)) throw new Error(`Expected an absolute agent path: ${path}`);
    const current = await inspect(path);
    if (current && (!current.isFile() || state.agents[path] !== sha256(await readFile(path)))) {
      console.error(`Kept existing file: ${path}`);
      continue;
    }
    await mkdir(dirname(path), { recursive: true });
    await writeFile(path, agents[name], { flag: state.agents[path] ? "w" : "wx" });
    state.agents[path] = sha256(agents[name]);
    await save(state);
    console.log(`Configured ${name} at ${path}`);
  }
}

export async function manage(argv: string[], agents: Agents) {
  const [action, selection] = argv;
  if (action === "--check-update" || action === "--update") {
    const latest = await latestVersion();
    console.log(`Installed ${version}. Latest ${latest}.`);
    if (action === "--check-update" || !newer(latest, version)) return;
    const state = await installed();
    if (!state || state.version !== version) throw new Error("Run the installed Review Tutor to update it");
    return install(await download(latest), latest, state);
  }
  const state = await installed();
  if (action === "--install") return install(await readFile(process.execPath), version, state);
  if (!state?.hash) throw new Error("Install Review Tutor from pickforge.dev first");
  if (action === "--setup") return configure(state, agents, selection ?? "");
  if (action !== "--uninstall") throw new Error("Unknown management option");
  await removeCommands(state);
  await cleanOldExecutables();
  const old = backupPath(state.hash);
  await rename(executable, old);
  await unlink(receipt);
  await discard(old);
  console.log("Removed Review Tutor. Kept review data.");
}
