#!/usr/bin/env node
// Finds values that an app typed instead of taking them from the shared design system.
// New drift fails. Old drift is compared with the merge base and can only fall.
// No dependencies and no network, so the same file runs on a laptop and in private CI.
import { execFileSync } from "node:child_process";
import { existsSync, readdirSync, readFileSync, realpathSync, writeFileSync } from "node:fs";
import { basename, dirname, extname, join, relative, resolve, sep } from "node:path";
import { fileURLToPath } from "node:url";

const brand = join(dirname(fileURLToPath(import.meta.url)), "..");
const HEX = String.raw`#(?:[0-9a-f]{8}|[0-9a-f]{6}|[0-9a-f]{3,4})(?![\w-])`;
const WEB = [".css", ".scss", ".svelte", ".astro", ".html", ".vue", ".ts", ".tsx", ".js", ".mjs", ".jsx"];
const DART = [".dart"];

/** One regular expression per rule and language. Group 1, when present, is the value. */
export const RULES = [
  { id: "raw-color", ext: DART, use: "a ForgeColors, ForgeStatus or theme color", find: /(?<![\w.])((?:Color\s*\(\s*0x[0-9a-fA-F]+\s*\))|(?:Color\.from\w+\s*\([^)]*\))|(?:(?:Cupertino)?Colors\.(?!transparent\b)\w+))/g },
  // `#add {` is a selector, not a color.
  { id: "raw-color", ext: WEB, use: "a --color-* token", find: new RegExp(String.raw`(?<=[:,(\s"'\x60=\[])(${HEX}(?!\s*[{>~+.:])|(?:rgb|hsl)a?\(\s*[\d.][^)]*\))`, "gi") },
  { id: "raw-color", ext: [".rs"], use: "pickforge_ui_tokens::Colors", find: new RegExp(String.raw`((?:Rgb::new|from_rgb\w*)\s*\(\s*(?:0x)?[\da-f][^)]*\)|(?<=[\s"':])${HEX})`, "gi") },
  { id: "raw-color", ext: [".kt", ".qml"], use: "the generated token file", find: new RegExp(String.raw`(\b0x[0-9a-f]{8}\b|(?<=["'])${HEX})`, "gi") },
  { id: "raw-font-size", ext: DART, use: "a ForgeAppScale role", find: /(?<!\w)fontSize\s*:\s*(\d[\d.]*)/g },
  { id: "raw-font-size", ext: WEB, use: "a shared text class or role", find: /(?<![\w-])(font-size\s*:\s*[\d.]+[a-z%]+|font\s*:[^;{}]*?(?<![\w.])[\d.]+(?:px|rem|em|pt)\b)/gi },
  { id: "stock-icon", ext: DART, use: "a Lasca or shared icon", find: /(?<![\w.])((?:Cupertino)?Icons\.\w+)/g },
  { id: "stock-spinner", ext: DART, use: "ForgeProgressRing or ForgeProgress", find: /(?<![\w.])((?:Circular|Linear|Refresh)ProgressIndicator|CupertinoActivityIndicator)(?:\.adaptive)?\s*\(/g },
  { id: "stock-sheet", ext: DART, use: "ForgePanel.sheet", find: /(?<![\w.])(show(?:Modal|Cupertino)\w*(?:Sheet|Popup))\s*[<(]/g },
];

const blank = (text) => text.replace(/[^\n]/g, " ");

/** Blanks comments, and Dart strings too. Line numbers stay the same. */
export function code(text, ext) {
  if (ext === ".css") return text.replace(/\/\*[\s\S]*?\*\//g, blank);
  const strings = ext === ".dart" ? String.raw`r?'''[\s\S]*?'''|r?"""[\s\S]*?"""|` : "";
  const template = ext === ".rs" ? "" : String.raw`|\x60(?:\\[\s\S]|[^\\\x60])*\x60`;
  // Strings come first in the source, so a `//` inside one is not a comment.
  const token = new RegExp(String.raw`${strings}"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'${template}|<!--[\s\S]*?-->|/\*[\s\S]*?\*/|(?<!:)//[^\n]*`, "g");
  return text.replace(token, (part) => {
    if (/^(\/[/*]|<!--)/.test(part)) return blank(part);
    return ext === ".dart" ? blank(part) : part.replace(/\/\*[\s\S]*?\*\//g, blank);
  });
}

const START = "/* pickforge tokens: start. Written by design-check --write. */";
const END = "/* pickforge tokens: end */";

/** The app tokens as CSS, for a page that cannot load the package, such as an offline report. */
export function tokenBlock() {
  const css = readFileSync(join(brand, "../../design/tokens.css"), "utf8");
  const root = css.match(/^:root \{[\s\S]*?\n\}/m)[0].replace(/\n\s*\/\*.*\*\//g, "").replace(/\n{2,}/g, "\n");
  const still = css.match(/@media \(prefers-reduced-motion: reduce\)[\s\S]*$/)[0].replace(/,\s*\[data-surface="editorial"\]/, "").trim();
  return `${START}\n${root}\n${still}\n${END}`;
}

const blocks = () => new RegExp(`${START.replace(/[.*/]/g, "\\$&")}[\\s\\S]*?${END.replace(/[.*/]/g, "\\$&")}`, "g");

/** The names that only the shared token files may define. */
export function tokenNames() {
  const css = ["src/tokens.css", "../../design/tokens.css"].map((file) => readFileSync(join(brand, file), "utf8")).join("\n");
  return new Set([...css.matchAll(/(--[\w-]+)\s*:/g)].map((match) => match[1]));
}

const normalize = (value) => value.toLowerCase().replace(/\s+/g, " ").replace(/\s*([(),:])\s*/g, "$1").trim();
const lineAt = (text, index) => text.slice(0, index).split("\n").length;

const READ = new Set([...DART, ...WEB, ".rs", ".kt", ".qml"]);
const MANIFESTS = new Set(["pubspec.yaml", "Cargo.toml", "package.json"]);

/** Files the checker can say something about. Paths with a line break cannot be named to git. */
const readable = (path) => (READ.has(extname(path)) || MANIFESTS.has(basename(path)) || path === "design-system.json") && !path.includes("\n");

/** Every use of the platform repository has to be at the revision of this checker. */
function pins(path, text, platform) {
  const found = [];
  for (const match of text.matchAll(/pickforge-platform(?:\.git)?(?:#|[\s\S]{0,200}?\b(?:ref|rev)\s*[:=]\s*["']?)([0-9a-f]{7,40})\b/g)) {
    if (match[1] !== platform) {
      found.push({ rule: "old-pin", path, value: match[1], line: lineAt(text, match.index), use: `${platform.slice(0, 7)}, the revision in design-system.json` });
    }
  }
  return found;
}

export function scan(path, source, { platform, names, block }) {
  if (MANIFESTS.has(basename(path))) return pins(path, source, platform);
  const ext = extname(path);
  const found = [];
  // A generated block is the shared source, as long as it is the one of this revision.
  const own = source.replace(/\r\n/g, "\n").replace(blocks(), (part, index) => {
    if (part !== block) found.push({ rule: "stale-tokens", path, value: "token block", line: lineAt(source, index), use: "design-check --write" });
    return blank(part);
  });
  const text = code(own, ext);
  for (const rule of RULES) {
    if (!rule.ext.includes(ext)) continue;
    for (const match of text.matchAll(rule.find)) {
      found.push({ rule: rule.id, path, value: normalize(match[1]), line: lineAt(text, match.index), use: rule.use });
    }
  }
  if (WEB.includes(ext)) {
    for (const match of text.matchAll(/(?<![\w(-])(--[\w-]+)\s*:\s*([^;}\n]+)/g)) {
      if (names.has(match[1])) found.push({ rule: "token-shadow", path, value: normalize(match[0]), line: lineAt(text, match.index), use: "the shared token file" });
    }
  }
  return found;
}

/** `*` stays inside a folder and `**` crosses folders. */
export function glob(pattern) {
  const source = pattern.replace(/[.+^${}()|[\]\\?]/g, "\\$&").replace(/\*\*\/|\*\*|\*/g, (star) => ({ "**/": "(?:.*/)?", "**": ".*" })[star] ?? "[^/]*");
  return new RegExp(`^${source}$`);
}

export function readConfig(text) {
  const config = JSON.parse(text);
  const fail = (message) => {
    throw new Error(`design-system.json: ${message}`);
  };
  if (!/^[0-9a-f]{40}$/.test(config.platform ?? "")) fail("platform must be a full commit of pickforge-platform");
  if (!config.paths?.length) fail("paths must name the interface files");
  for (const entry of [...(config.ignore ?? []), ...(config.exceptions ?? [])]) {
    if (!entry.path || !entry.reason?.trim()) fail(`every ignore and exception needs a path and a reason: ${JSON.stringify(entry)}`);
  }
  for (const entry of config.exceptions ?? []) {
    if (!entry.rule || !entry.values?.length) fail(`an exception needs a rule and its values: ${JSON.stringify(entry)}`);
  }
  return config;
}

/** Findings of one tree. `files` maps a path to a function that reads it. */
export function findings(files, config, paths = config.paths) {
  const wanted = paths.map(glob);
  const ignored = (config.ignore ?? []).map((entry) => glob(entry.path));
  const context = { platform: config.platform, names: tokenNames(), block: tokenBlock() };
  const result = [];
  for (const [path, read] of files) {
    if (path === "design-system.json" || ignored.some((pattern) => pattern.test(path))) continue;
    if (!MANIFESTS.has(basename(path)) && !wanted.some((pattern) => pattern.test(path))) continue;
    result.push(...scan(path, read(), context));
  }
  return result;
}

/** Pairs a file that is gone with a new one that kept most of its lines, so a move is not new drift. */
export function moves(base, head) {
  const lines = (read) => new Set(read().split("\n").map((line) => line.trim()).filter((line) => line.length > 3));
  const gone = [...base].filter(([path]) => !head.has(path)).map(([path, read]) => ({ path, lines: lines(read) }));
  const moved = new Map();
  for (const [path, read] of head) {
    if (base.has(path) || !gone.length) continue;
    const mine = lines(read);
    let best = { share: 0.5 };
    for (const old of gone) {
      if (extname(old.path) !== extname(path)) continue;
      const share = [...mine].filter((line) => old.lines.has(line)).length / Math.max(mine.size, old.lines.size, 1);
      if (share > best.share) best = { share, path: old.path };
    }
    if (best.path) moved.set(best.path, path);
  }
  return moved;
}

const key = (item) => `${item.rule}\0${item.path}\0${item.value}`;

/** Splits the findings of the head into new drift, old drift and drift with a written reason. */
export function compare(baseFindings, headFindings, exceptions = [], moved = new Map()) {
  const left = new Map();
  for (const item of baseFindings) {
    const id = key({ ...item, path: moved.get(item.path) ?? item.path });
    left.set(id, (left.get(id) ?? 0) + 1);
  }
  const fresh = [];
  const old = [];
  const excused = [];
  const used = new Set();
  for (const item of headFindings) {
    const reason = exceptions.find((entry) => entry.rule === item.rule && entry.path === item.path && entry.values.map(normalize).includes(item.value));
    if (reason) {
      used.add(reason);
      excused.push(item);
      continue;
    }
    const count = left.get(key(item)) ?? 0;
    if (count > 0) left.set(key(item), count - 1);
    (count > 0 ? old : fresh).push(item);
  }
  return { fresh, old, excused, unused: exceptions.filter((entry) => !used.has(entry)) };
}

const git = (root, ...args) => execFileSync("git", args, { cwd: root, encoding: "utf8", maxBuffer: 1 << 28, stdio: ["ignore", "pipe", "pipe"] });

/** Tracked and new files. Without git, every file outside build folders. */
function directory(root) {
  let paths;
  try {
    if (realpathSync(git(root, "rev-parse", "--show-toplevel").trim()) !== realpathSync(root)) throw new Error("not the top folder");
    paths = git(root, "ls-files", "-coz", "--exclude-standard").split("\0");
  } catch {
    const skip = new Set([".git", "node_modules", "build", "dist", "target", ".dart_tool"]);
    paths = readdirSync(root, { recursive: true, withFileTypes: true })
      .filter((entry) => entry.isFile())
      .map((entry) => relative(root, join(entry.parentPath, entry.name)).split(sep).join("/"))
      .filter((path) => !path.split("/").some((part) => skip.has(part)));
  }
  return new Map(paths.filter((path) => readable(path) && existsSync(join(root, path))).map((path) => [path, () => readFileSync(join(root, path), "utf8")]));
}

/** The files of a commit. Pass the merge base, or the parent on the main branch. */
function commit(root, ref) {
  let base = git(root, "merge-base", ref, "HEAD").trim();
  // On the main branch the base is the commit itself. A clean tree is then compared with its parent.
  if (base === git(root, "rev-parse", "HEAD").trim() && !git(root, "status", "--porcelain").trim()) {
    base = git(root, "rev-list", "--max-count=2", "--first-parent", "HEAD").trim().split("\n").at(-1);
  }
  const paths = git(root, "ls-tree", "-rz", "--name-only", base).split("\0").filter(readable);
  // One process for every file. Each answer is a header line, the bytes and a line break.
  const input = paths.map((path) => `${base}:${path}\n`).join("");
  const output = execFileSync("git", ["cat-file", "--batch"], { cwd: root, input, maxBuffer: 1 << 30 });
  const files = new Map();
  let at = 0;
  for (const path of paths) {
    const end = output.indexOf(10, at);
    const size = Number(output.toString("utf8", at, end).split(" ").at(-1));
    const text = output.toString("utf8", end + 1, end + 1 + size);
    files.set(path, () => text);
    at = end + size + 2;
  }
  return files;
}

function parse(args) {
  const options = { root: process.cwd(), base: "origin/main", baseDir: null, list: false, write: false };
  const names = { "--root": "root", "--base": "base", "--base-dir": "baseDir" };
  for (let i = 0; i < args.length; i++) {
    if (args[i] === "--list") options.list = true;
    else if (args[i] === "--write") options.write = true;
    else if (names[args[i]] && args[i + 1]) options[names[args[i]]] = args[++i];
    else throw new Error("usage: design-check [--root DIR] [--base REF | --base-dir DIR] [--list | --write]");
  }
  return options;
}

const show = (item) => `${item.path}:${item.line}  ${item.rule}  ${item.value}  use ${item.use}`;

export function run(args) {
  const options = parse(args);
  const root = resolve(options.root);
  const config = readConfig(readFileSync(join(root, "design-system.json"), "utf8"));
  const head = directory(root);
  if (options.write) {
    for (const [path, read] of head) {
      const before = read();
      const after = before.replace(blocks(), tokenBlock());
      if (after !== before) {
        writeFileSync(join(root, path), after);
        console.log(`wrote ${path}`);
      }
    }
    return 0;
  }
  if (options.list) {
    for (const item of findings(head, config)) console.log(show(item));
    return 0;
  }
  const base = options.baseDir ? directory(resolve(options.baseDir)) : commit(root, options.base);
  // A change cannot leave the check by dropping a path from the configuration.
  const before = base.has("design-system.json") ? JSON.parse(base.get("design-system.json")()).paths : [];
  const paths = [...new Set([...config.paths, ...before])];
  const result = compare(findings(base, config, paths), findings(head, config, paths), config.exceptions, moves(base, head));
  for (const item of result.fresh) console.log(`NEW  ${show(item)}`);
  for (const entry of result.unused) console.log(`UNUSED  ${entry.path}  ${entry.rule}  remove this exception from design-system.json`);
  console.log(`design-check: ${result.fresh.length} new, ${result.old.length} old, ${result.excused.length} with a reason`);
  return result.fresh.length || result.unused.length ? 1 : 0;
}

if (process.argv[1] && realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    process.exitCode = run(process.argv.slice(2));
  } catch (error) {
    console.error(`design-check: ${error.message}`);
    process.exitCode = 2;
  }
}
