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
const MARKUP = [".html", ".svelte", ".astro", ".vue"];
const SCRIPT = [".ts", ".tsx", ".js", ".mjs", ".jsx"];
const WEB = [".css", ".scss", ...MARKUP, ...SCRIPT];
const DART = [".dart"];

/** One regular expression per rule and language. Group 1 is the value. */
export const RULES = [
  { id: "raw-color", ext: DART, use: "a ForgeColors, ForgeStatus or theme color", find: /(?<![\w$])(Color\s*\(\s*0[xX][\da-fA-F_]+\s*,?\s*\)|Color\.from\w+\s*\([^)]*\)|(?:Cupertino)?Colors\.(?!transparent\b)\w+)/g },
  // A value of a declaration. `a:hover #add {` ends in a brace, so it is a selector.
  { id: "raw-color", ext: WEB, use: "a --color-* token", find: new RegExp(String.raw`(?<=:[^;{}"'\x60<>]{0,300})(?<![\w/])(${HEX})(?![^;{}"'\x60<>]{0,200}\{)`, "gi") },
  // A quoted value, but not a link or a lookup by id.
  { id: "raw-color", ext: WEB, use: "a --color-* token", find: new RegExp(String.raw`(?<=["'\x60])(?<!(?:href|id|for)=["'])(?<!(?:querySelector|querySelectorAll|closest|matches|\$)\(\s*["'\x60])(${HEX})(?=["'\x60])`, "gi") },
  { id: "raw-color", ext: WEB, use: "a --color-* token", find: /(?<![\w-])((?:rgb|hsl)a?\(\s*[\d.][^)]*\))/gi },
  { id: "raw-color", ext: [".rs"], use: "pickforge_ui_tokens::Colors", find: new RegExp(String.raw`(\bRgb::new\s*\(\s*(?:0x)?[\da-f][^)]*\)|\bfrom_rgb\w*\s*\(\s*(?:0x)?[\da-f][^)]*\)|(?<=[\s"':])${HEX})`, "gi") },
  { id: "raw-color", ext: [".kt"], use: "the generated token file", find: new RegExp(String.raw`(\bColor\s*\(\s*0x[\da-f_]+[lu]*\s*\)|\b0x[\da-f]{8}(?=\.toInt\(\))|(?<=")${HEX}(?="))`, "gi") },
  { id: "raw-color", ext: [".qml"], use: "the generated token file", find: new RegExp(String.raw`(?<=["'])(${HEX})(?=["'])`, "gi") },
  { id: "raw-font-size", ext: DART, use: "a ForgeAppScale role", find: /(?<!\w)fontSize\s*:\s*(\d[\d.]*)/g },
  // `/20px` is a line height.
  { id: "raw-font-size", ext: WEB, use: "a shared text class or role", find: /(?<![\w-])(font-size\s*:\s*[\d.]+[a-z%]+|font\s*:[^;{}\n,]*?(?<![\w./])[\d.]+(?:px|rem|em|pt)\b)/gi },
  { id: "raw-font-size", ext: [...SCRIPT, ...MARKUP], use: "a shared text class or role", find: /(?<!\w)(fontSize\s*:\s*["']?[\d.]+)/g },
  { id: "stock-icon", ext: DART, use: "a Lasca or shared icon", find: /(?<![\w$])((?:Cupertino)?Icons\.\w+)/g },
  { id: "stock-spinner", ext: DART, use: "ForgeProgressRing or ForgeProgress", find: /(?<![\w$])((?:Circular|Linear|Refresh)ProgressIndicator|CupertinoActivityIndicator)(?:\.\w+)?\s*\(/g },
  { id: "stock-sheet", ext: DART, use: "ForgePanel.sheet", find: /(?<![\w$])(show(?:Modal|Cupertino)\w*(?:Sheet|Popup))\s*[<(]/g },
];

const blank = (text) => text.replace(/[^\n]/g, " ");

const DOUBLE = String.raw`"(?:\\.|[^"\\\n])*"`;
const SINGLE = String.raw`'(?:\\.|[^'\\\n])*'`;
const CHAR = String.raw`'(?:\\.|[^'\\\n])'`;
const COMMENT = String.raw`/\*[\s\S]*?\*/`;
const LINE = String.raw`(?<!https?:)//[^\n]*`;

// Strings come first, so a comment mark inside one is not a comment.
const TOKENS = {
  ".css": [DOUBLE, SINGLE, COMMENT],
  ".scss": [DOUBLE, SINGLE, COMMENT, LINE],
  ".dart": [String.raw`r'''[\s\S]*?'''|r"""[\s\S]*?"""|r'[^'\n]*'|r"[^"\n]*"`, String.raw`'''(?:\\[\s\S]|(?!''')[^\\])*'''|"""(?:\\[\s\S]|(?!""")[^\\])*"""`, DOUBLE, SINGLE, COMMENT, LINE],
  ".rs": [String.raw`r#+"[\s\S]*?"#+`, String.raw`"(?:\\[\s\S]|[^"\\])*"`, CHAR, COMMENT, LINE],
  ".kt": [String.raw`"""[\s\S]*?"""`, DOUBLE, CHAR, COMMENT, LINE],
};

/** The end of a comment or of a string that starts at `from`. */
function closing(text, from, mark) {
  if (mark === "*/" || mark === "\n") {
    const end = text.indexOf(mark, from + 2);
    // A mark that never closes, such as a path with stars, is not a comment.
    if (end < 0) return mark === "\n" ? text.length : from;
    return mark === "\n" ? end : end + 2;
  }
  let end = from + 1;
  while (end < text.length && text[end] !== mark && text[end] !== "\n") end += text[end] === "\\" ? 2 : 1;
  return end + 1;
}

/** What starts at `at` outside a template: a comment, a string, or nothing. */
function opening(text, at, last) {
  const pair = text.slice(at, at + 2);
  if (pair === "//") return { comment: true, mark: "\n" };
  if (pair === "/*") return { comment: true, mark: "*/" };
  if (text[at] === '"' || text[at] === "'") return { mark: text[at] };
  // After one of these a slash starts a regular expression.
  if (text[at] === "/" && /[(,=:[!&|?{};\n]|^$/.test(last)) return { mark: "/" };
  return null;
}

const styleComment = (text, at) => (text.startsWith("/*", at) ? { comment: true, mark: "*/" } : null);

/** The next comment, string or character: its text and what a later slash has to know. */
function piece(text, at, stack, last) {
  const inside = stack.at(-1) === "`";
  const found = inside ? styleComment(text, at) : opening(text, at, last);
  const end = found ? closing(text, at, found.mark) : at;
  if (end === at) {
    const part = text.slice(at, at + nest(text, at, stack, inside));
    return { part, out: part, last: /\S|\n/.test(part[0]) ? part[0] : last };
  }
  const part = text.slice(at, end);
  return found.comment ? { part, out: blank(part), last } : { part, out: part, last: "x" };
}

/** Blanks the comments of a script. Templates may hold CSS, so its comments go too. */
function script(text) {
  const stack = [];
  let out = "";
  let last = "";
  for (let at = 0; at < text.length; ) {
    const next = piece(text, at, stack, last);
    out += next.out;
    last = next.last;
    at += next.part.length;
  }
  return out;
}

/** Follows templates and the braces inside them. Returns how far to move. */
function nest(text, at, stack, inside) {
  const char = text[at];
  if (inside) {
    if (char === "\\") return 2;
    if (char === "`") stack.pop();
    if (!text.startsWith("${", at)) return 1;
    stack.push("{");
    return 2;
  }
  if (char === "`") stack.push("`");
  else if (char === "{" && stack.length) stack.push("{");
  else if (char === "}") stack.pop();
  return 1;
}

/** Keeps the tags, the styles and the scripts of a page. Its prose holds no design values. */
function markup(text) {
  let at = 0;
  let out = "";
  for (const match of text.matchAll(/<!--[\s\S]*?-->|<(script|style)\b[\s\S]*?<\/\1\s*>|^---\n[\s\S]*?\n---|<\/?[a-z][^>]*>/gi)) {
    out += blank(text.slice(at, match.index));
    const part = match[0];
    if (part.startsWith("<!--")) out += blank(part);
    else if (match[1]?.toLowerCase() === "style") out += code(part, ".css");
    else out += match[1] || part.startsWith("---") ? script(part) : part;
    at = match.index + part.length;
  }
  return out + blank(text.slice(at));
}

/** Blanks comments, prose and Dart strings. Line numbers stay the same. */
export function code(text, ext) {
  if (MARKUP.includes(ext)) return markup(text);
  if (SCRIPT.includes(ext) || ext === ".qml") return script(text);
  return text.replace(new RegExp(TOKENS[ext].join("|"), "g"), (part) => (/^\/[/*]/.test(part) || ext === ".dart" ? blank(part) : part));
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

const normalize = (value) => value.toLowerCase().replace(/\s+/g, " ").replace(/\s*([(),:=])\s*/g, "$1").replace(/,\)/g, ")").trim();
const lineAt = (text, index) => text.slice(0, index).split("\n").length;

const READ = new Set([...DART, ...WEB, ".rs", ".kt", ".qml"]);
const MANIFESTS = new Set(["pubspec.yaml", "Cargo.toml", "package.json"]);

/** Files the checker can say something about. Paths with a line break cannot be named to git. */
const readable = (path) => (READ.has(extname(path)) || MANIFESTS.has(basename(path)) || path === "design-system.json") && !path.includes("\n");

/** Every use of the platform repository has to be at the revision of this checker. */
function pins(path, source, platform) {
  const json = path.endsWith(".json");
  const lines = source.split("\n").map((line) => (json ? line : line.replace(/(^|\s)#.*$/, "$1")));
  const indent = (line) => line.search(/\S/);
  const found = [];
  lines.forEach((line, at) => {
    if (!/pickforge\/pickforge-platform(\.git)?\b/.test(line)) return;
    let entry = line;
    if (!json && !/\b(ref|rev)\b/.test(line)) {
      // The keys of one entry sit beside each other, in any order.
      const same = (index) => lines[index] !== undefined && indent(lines[index]) === indent(line) && !lines[index].trim().startsWith("[");
      let from = at;
      let to = at;
      while (same(from - 1)) from--;
      while (same(to + 1)) to++;
      entry = lines.slice(from, to + 1).join("\n");
    }
    const pin = entry.match(json ? /pickforge-platform(?:\.git)?#([\w.-]+)/ : /\b(?:ref|rev)\s*[:=]\s*["']?([\w.-]+)/)?.[1];
    if (pin && pin !== platform) found.push({ rule: "old-pin", path, value: pin, line: at + 1, use: `${platform.slice(0, 7)}, the revision in design-system.json` });
  });
  return found;
}

export function scan(path, source, { platform, names, block }) {
  if (MANIFESTS.has(basename(path))) return pins(path, source, platform);
  const ext = extname(path);
  const found = [];
  // A generated block is the shared source, as long as it is the one of this revision.
  const unix = source.replace(/\r\n/g, "\n");
  const own = unix.replace(blocks(), (part, index) => {
    if (part !== block) found.push({ rule: "stale-tokens", path, value: "token block", line: lineAt(unix, index), use: "design-check --write" });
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
    for (const match of text.matchAll(/(?<![\w(-])(--[\w-]+)["']?\s*[:=]\s*([^;}\n]+)/g)) {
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

/** The files of a tree that the configuration asks for. */
export function claimed(files, config, paths = config.paths) {
  const wanted = paths.map(glob);
  const ignored = (config.ignore ?? []).map((entry) => glob(entry.path));
  const keep = (path) => path !== "design-system.json" && !ignored.some((pattern) => pattern.test(path)) && (MANIFESTS.has(basename(path)) || wanted.some((pattern) => pattern.test(path)));
  return new Map([...files].filter(([path]) => keep(path)));
}

/** Findings of one tree. `files` maps a path to a function that reads it. */
export function findings(files, config) {
  const context = { platform: config.platform, names: tokenNames(), block: tokenBlock() };
  return [...files].flatMap(([path, read]) => scan(path, read(), context));
}

const family = (path) => (WEB.includes(extname(path)) ? "web" : extname(path));

/** Pairs a file that is gone with a new one that kept most of its lines, so a move is not new drift. */
export function moves(base, head) {
  const lines = (read) => new Set(read().split("\n").map((line) => line.trim()).filter((line) => line.length > 3));
  const only = (one, other) => [...one].filter(([path]) => !other.has(path)).map(([path, read]) => ({ path, lines: lines(read) }));
  const added = only(head, base);
  const pairs = only(base, head).flatMap((old) =>
    added
      .filter((item) => family(item.path) === family(old.path))
      .map((item) => ({ from: old.path, to: item.path, share: [...item.lines].filter((line) => old.lines.has(line)).length / Math.max(item.lines.size, old.lines.size, 1) })),
  );
  const moved = new Map();
  const taken = new Set();
  for (const pair of pairs.filter((item) => item.share > 0.5).sort((a, b) => b.share - a.share)) {
    if (moved.has(pair.from) || taken.has(pair.to)) continue;
    moved.set(pair.from, pair.to);
    taken.add(pair.to);
  }
  return moved;
}

// Moving the platform pin makes these old at once and one command repairs them, so they are never forgiven.
const FIXABLE = new Set(["old-pin", "stale-tokens"]);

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
      used.add(key(item));
      excused.push(item);
      continue;
    }
    const count = FIXABLE.has(item.rule) ? 0 : left.get(key(item)) ?? 0;
    if (count > 0) left.set(key(item), count - 1);
    (count > 0 ? old : fresh).push(item);
  }
  const unused = exceptions.flatMap((entry) => entry.values.map((value) => ({ rule: entry.rule, path: entry.path, value: normalize(value) }))).filter((entry) => !used.has(key(entry)));
  return { fresh, old, excused, unused };
}

/**
 * What a change stops checking or excuses. Paths are compared by the files they reach, so a wider
 * path is fine, and a file that moved is followed. Every new ignore and exception counts, also in
 * the first configuration of an app.
 */
export function loosened(before, now, base, head, moved = new Map()) {
  const kept = claimed(head, now);
  const checked = claimed(base, before);
  const gone = new Map([...checked].filter(([path]) => !head.has(path)));
  const added = new Map([...head].filter(([path]) => !base.has(path)));
  const reached = [...claimed(head, before).keys(), ...moves(gone, added).values()];
  const lost = [...new Set(reached)].filter((path) => !kept.has(path));
  const ignored = new Set((before.ignore ?? []).map((entry) => entry.path));
  const values = (config, rename = (path) => path) =>
    (config.exceptions ?? []).flatMap((entry) => entry.values.map((value) => ({ rule: entry.rule, path: rename(entry.path), value: normalize(value) })));
  const excused = new Set(values(before, (path) => moved.get(path) ?? path).map(key));
  return [
    ...lost.slice(0, 5).map((path) => `${path}  is no longer checked`),
    ...(lost.length > 5 ? [`${lost.length - 5} more files  are no longer checked`] : []),
    ...(now.ignore ?? []).filter((entry) => !ignored.has(entry.path)).map((entry) => `${entry.path}  is a new ignore`),
    ...values(now).filter((item) => !excused.has(key(item))).map((item) => `${item.path}  ${item.rule}  ${item.value}  is a new exception`),
  ];
}

const git = (root, ...args) => execFileSync("git", args, { cwd: root, encoding: "utf8", maxBuffer: 1 << 28, stdio: ["ignore", "pipe", "pipe"] });

/** Tracked and new files. Without git, every file outside build folders. */
function directory(root) {
  let paths;
  try {
    if (realpathSync(git(root, "rev-parse", "--show-toplevel").trim()) !== realpathSync(root)) throw new Error("not the top folder");
    paths = git(root, "ls-files", "-coz", "--exclude-standard").split("\0");
  } catch {
    const skip = new Set([".git", "node_modules", "build", "dist", "target", "coverage", ".dart_tool", ".svelte-kit", ".next", ".nuxt", ".output", ".astro"]);
    paths = readdirSync(root, { recursive: true, withFileTypes: true })
      .filter((entry) => entry.isFile())
      .map((entry) => relative(root, join(entry.parentPath, entry.name)).split(sep).join("/"))
      .filter((path) => !path.split("/").some((part) => skip.has(part)));
  }
  return new Map(paths.filter((path) => readable(path) && existsSync(join(root, path))).map((path) => [path, () => readFileSync(join(root, path), "utf8")]));
}

/** The files of the merge base, or of the parent on the compared branch itself. */
function commit(root, name) {
  // GitHub sends zeros as the previous commit when a push creates the branch.
  const ref = /^0{40}$/.test(name) ? "HEAD" : name;
  let base = git(root, "merge-base", ref, "HEAD").trim();
  if (git(root, "rev-parse", `${ref}^{commit}`).trim() === git(root, "rev-parse", "HEAD").trim()) {
    base = git(root, "rev-list", "--max-count=2", "--first-parent", "HEAD").trim().split("\n").at(-1);
    if (base === git(root, "rev-parse", "HEAD").trim() && git(root, "rev-parse", "--is-shallow-repository").trim() === "true") {
      throw new Error("the clone has no parent commit. Fetch a depth of 2 or pass --base-dir");
    }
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
  const options = { root: process.cwd(), base: "origin/main", baseDir: null, list: false, write: false, accepted: false };
  const names = { "--root": "root", "--base": "base", "--base-dir": "baseDir" };
  for (let i = 0; i < args.length; i++) {
    if (args[i] === "--list") options.list = true;
    else if (args[i] === "--write") options.write = true;
    else if (args[i] === "--accepted") options.accepted = true;
    else if (names[args[i]] && args[i + 1]) options[names[args[i]]] = args[++i];
    else throw new Error("usage: design-check [--root DIR] [--base REF | --base-dir DIR] [--accepted] [--list | --write]");
  }
  return options;
}

const show = (item) => `${item.path}:${item.line}  ${item.rule}  ${item.value}  use ${item.use}`;

/** Puts the tokens of this revision in every generated block. */
function refresh(root, files) {
  const block = tokenBlock();
  for (const [path, read] of files) {
    const before = read();
    const after = before.replace(blocks(), () => block);
    if (after !== before) {
      writeFileSync(join(root, path), after);
      console.log(`wrote ${path}`);
    }
  }
}

export function run(args) {
  const options = parse(args);
  const root = resolve(options.root);
  const config = readConfig(readFileSync(join(root, "design-system.json"), "utf8"));
  const head = directory(root);
  if (options.write) {
    refresh(root, claimed(head, config));
    return 0;
  }
  if (options.list) {
    for (const item of findings(claimed(head, config), config)) console.log(show(item));
    return 0;
  }
  const base = options.baseDir ? directory(resolve(options.baseDir)) : commit(root, options.base);
  // A change cannot leave the check by dropping a path from the configuration.
  const before = base.has("design-system.json") ? JSON.parse(base.get("design-system.json")()) : { paths: [] };
  const paths = [...new Set([...config.paths, ...before.paths])];
  const [old, now] = [claimed(base, config, paths), claimed(head, config, paths)];
  const moved = moves(old, now);
  const result = compare(findings(old, config), findings(now, config), config.exceptions, moved);
  const looser = options.accepted ? [] : loosened(before, config, base, head, moved);
  for (const item of result.fresh) console.log(`NEW  ${show(item)}`);
  for (const entry of result.unused) console.log(`UNUSED  ${entry.path}  ${entry.rule}  ${entry.value}  remove this exception from design-system.json`);
  for (const line of looser) console.log(`LOOSENED  ${line}. Only the owner can accept this, by merging it`);
  console.log(`design-check: ${result.fresh.length} new, ${result.old.length} old, ${result.excused.length} with a reason`);
  return result.fresh.length || result.unused.length || looser.length ? 1 : 0;
}

if (process.argv[1] && realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    process.exitCode = run(process.argv.slice(2));
  } catch (error) {
    console.error(`design-check: ${error.message}`);
    process.exitCode = 2;
  }
}
