#!/usr/bin/env node
// Checks starter instructions, dependency pins and scaffold output.
// Needs no network and no sibling checkout.
import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, relative } from "node:path";
import { PLATFORM, STARTERS_DIR, TARGETS, scaffold } from "./scaffold-starter.mjs";

const GUIDE = "https://github.com/pickforge/pickforge-platform/blob/main/";
const GUIDE_FILES = [
  "design/CATALOGUE.md",
  "design/DESIGN-TOKENS.md",
  "design/COMPONENTS.md",
  "design/MOTION-AND-INTERACTION.md",
  "packages/brand/tokens/design-tokens.v3.json",
];
const PLACEHOLDERS = ["{{PRODUCT_NAME}}", "{{PRODUCT_SLUG}}", "{{SYMBOL}}", "{{PORTRAIT}}"];
const GIT = "https://github.com/pickforge/pickforge-platform.git";
// Expected pins per target: the manifest and the exact strings it must contain.
const PINS = {
  web: ["package.json", [`"@pickforge/brand": "0.16.0"`]],
  flutter: ["pubspec.yaml", [`url: ${GIT}`, "path: packages/flutter_brand", `ref: ${PLATFORM}`]],
  "rust-cli": ["Cargo.toml.tmpl", [`pickforge-cli-ui = { git = "${GIT}", rev = "${PLATFORM}" }`]],
  "rust-native": ["Cargo.toml.tmpl", [`pickforge-ui-tokens = { git = "${GIT}", rev = "${PLATFORM}" }`]],
};
// Local links that would break once the starter is a standalone repository.
const LOCAL_LINK = /(^|[\s"'`(=])\.\.\/|file:|link:|workspace:|branding-visual|pickforge-platform\/packages/m;

const errors = [];
const fail = (message) => errors.push(message);

function files(dir) {
  return readdirSync(dir).flatMap((entry) => {
    const path = join(dir, entry);
    return statSync(path).isDirectory() ? files(path) : [path];
  });
}

function readStarterFile(target, name) {
  try {
    return readFileSync(join(STARTERS_DIR, target, name), "utf8");
  } catch {
    fail(`${target}: missing ${name}`);
    return "";
  }
}

function checkInstructions(target) {
  const agents = readStarterFile(target, "AGENTS.md");
  if (!agents.includes("Design system reuse rule:")) fail(`${target}/AGENTS.md: missing the design system reuse rule`);
  for (const file of GUIDE_FILES.filter((f) => !agents.includes(GUIDE + f))) fail(`${target}/AGENTS.md: missing link to ${file}`);
  if (!agents.includes(`\`${TARGETS[target].pkg}\``)) fail(`${target}/AGENTS.md: missing shared package ${TARGETS[target].pkg}`);
  if (/parent|sibling|workspace AGENTS/i.test(agents)) fail(`${target}/AGENTS.md: must not refer to parent or sibling instructions`);
  if (readStarterFile(target, "CLAUDE.md").trim() !== "@AGENTS.md") fail(`${target}/CLAUDE.md: must contain only @AGENTS.md`);
  const readme = readStarterFile(target, "README.md");
  for (const p of PLACEHOLDERS.filter((p) => !readme.includes(p))) fail(`${target}/README.md: missing ${p}`);
  if (!readme.includes(`${GUIDE}design/CATALOGUE.md`)) fail(`${target}/README.md: missing catalogue link`);
}

function checkPins(target) {
  const [manifest, pins] = PINS[target];
  const text = readStarterFile(target, manifest);
  for (const pin of pins.filter((p) => !text.includes(p))) fail(`${target}/${manifest}: expected pin ${pin}`);
}

// Source files may import their own siblings; instructions and manifests may not leave the repository.
const STRICT_FILE = /(^|\/)(AGENTS|CLAUDE|README)\.md$|package\.json$|Cargo\.toml(\.tmpl)?$|pubspec\.yaml$/;
const ESCAPING_IMPORT = /\.\.\/\.\.\/|file:|branding-visual|pickforge-platform\/packages/;

function checkLocalPaths(target) {
  const dir = join(STARTERS_DIR, target);
  for (const path of files(dir)) {
    const name = relative(dir, path);
    const match = readFileSync(path, "utf8").match(STRICT_FILE.test(name) ? LOCAL_LINK : ESCAPING_IMPORT);
    if (match) fail(`${target}/${name}: local path "${match[0].trim()}" breaks outside this repository`);
  }
}

function expectScaffoldError(opts, message, verify) {
  try {
    scaffold(opts);
    fail(message);
  } catch {
    verify?.();
  }
}

const CHECKER = join(STARTERS_DIR, "../packages/brand/scripts/design-check.mjs");

/** A new product starts with the check in place and nothing to forgive. */
function checkDesign(target, out) {
  for (const file of ["scripts/design-check.sh", ".github/workflows/design.yml"]) {
    if (!existsSync(join(out, file))) fail(`scaffold ${target}: missing ${file}`);
  }
  const drift = execFileSync("node", [CHECKER, "--root", out, "--list"], { encoding: "utf8" });
  if (drift) fail(`scaffold ${target}: design drift\n${drift.trim()}`);
}

function checkScaffold() {
  const tmp = mkdtempSync(join(tmpdir(), "pf-check-starters-"));
  const base = { name: "Pickforge Probe", slug: "pickforge-probe", symbol: "Ψ", portrait: "Probe" };
  try {
    const runs = Object.keys(TARGETS).map((t) => ({ target: t, out: join(tmp, t) }));
    runs.push({ target: Object.keys(TARGETS).join(","), out: join(tmp, "all") });
    for (const { target, out } of runs) {
      scaffold({ ...base, target, out });
      for (const path of files(out)) {
        const left = readFileSync(path, "utf8").match(/\{\{[A-Z_]+\}\}/);
        if (left) fail(`scaffold ${target}: ${relative(out, path)} keeps ${left[0]}`);
      }
      checkDesign(target, out);
    }
    const root = readFileSync(join(tmp, "all", "AGENTS.md"), "utf8");
    if (!root.includes("Design system reuse rule:") || !GUIDE_FILES.every((f) => root.includes(GUIDE + f))) {
      fail("scaffold multi-target: root AGENTS.md lacks the reuse rule or guide links");
    }
    for (const t of Object.keys(TARGETS)) if (!root.includes(`\`${t}/\` uses \`${TARGETS[t].pkg}\``)) fail(`scaffold multi-target: root AGENTS.md misses ${t}`);
    if (readFileSync(join(tmp, "all", "CLAUDE.md"), "utf8").trim() !== "@AGENTS.md") fail("scaffold multi-target: root CLAUDE.md");
    expectScaffoldError({ ...base, target: "web", out: join(tmp, "web") }, "scaffold: wrote into a non-empty folder");
    const protoOut = join(tmp, "proto-target");
    expectScaffoldError(
      { ...base, target: "web,toString", out: protoOut },
      "scaffold: accepted inherited Object.prototype key as target",
      () => {
        if (existsSync(protoOut)) fail("scaffold: created output directory before rejecting invalid target");
      },
    );
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
}

const found = readdirSync(STARTERS_DIR).filter((e) => statSync(join(STARTERS_DIR, e)).isDirectory()).sort();
const expected = Object.keys(TARGETS).sort();
if (found.join() !== expected.join()) fail(`starters/ holds ${found.join(", ")}; expected ${expected.join(", ")}`);
for (const target of expected) {
  checkInstructions(target);
  checkPins(target);
  checkLocalPaths(target);
}
checkScaffold();

if (errors.length > 0) {
  console.error(errors.map((e) => `FAIL ${e}`).join("\n"));
  process.exit(1);
}
console.log(`OK  ${expected.length} starters and scaffold output`);
