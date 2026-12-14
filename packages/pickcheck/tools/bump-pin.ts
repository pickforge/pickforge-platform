// Points @pickforge/pickcheck at a published PickCheck release.
//
//   bun packages/pickcheck/tools/bump-pin.ts          the latest release
//   bun packages/pickcheck/tools/bump-pin.ts 0.6.0    that release
//
// It changes the default tag in src/postinstall.ts and README.md, and the
// package version in package.json and bun.lock. It changes nothing when the
// pin is current. Keep compatible fixes on the same package line. A new
// gate series can reject code that passed before, so keep that opt-in.
import { readFile, writeFile } from "node:fs/promises";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const releases = "https://api.github.com/repos/pickforge/pickcheck/releases";
const required = [
  "pickcheck-aarch64-apple-darwin.tar.xz",
  "pickcheck-aarch64-unknown-linux-gnu.tar.xz",
  "pickcheck-x86_64-apple-darwin.tar.xz",
  "pickcheck-x86_64-unknown-linux-gnu.tar.xz",
  "pickcheck-x86_64-pc-windows-msvc.zip",
  "sha256.sum",
];

export type PinFiles = { postinstall: string; readme: string; manifest: string; lock: string };
export type PinResult = { files: PinFiles; from: string; to: string; packageVersion: string };

type Release = { tag_name: string; draft: boolean; prerelease: boolean; assets: { name: string }[] };

function parts(version: string): number[] {
  if (!/^\d+\.\d+\.\d+$/.test(version)) throw new Error(`not a stable version: ${version}`);
  return version.split(".").map(Number);
}

function compare(left: string, right: string): number {
  const [a, b] = [parts(left), parts(right)];
  const index = a.findIndex((value, position) => value !== b[position]);
  return index === -1 ? 0 : a[index]! - b[index]!;
}

// Replaces the one match of `pattern`, and fails when the file changed shape.
function replaceOnce(text: string, pattern: RegExp, replacement: string, where: string): string {
  if ([...text.matchAll(new RegExp(pattern, "g"))].length !== 1) throw new Error(`cannot find the pin in ${where}`);
  return text.replace(pattern, replacement);
}

/** The files with the pin on `version`, or `undefined` when the pin is already there. */
export function applyPin(files: PinFiles, version: string): PinResult | undefined {
  const pinned = /process\.env\.PICKCHECK_VERSION \?\? "v(\d+\.\d+\.\d+)"/;
  const from = pinned.exec(files.postinstall)?.[1];
  if (!from) throw new Error("cannot find the pin in src/postinstall.ts");
  const order = compare(version, from);
  if (order === 0) return undefined;
  if (order < 0) throw new Error(`the pin is v${from}; refusing to move it back to v${version}`);
  const current = (JSON.parse(files.manifest) as { version: string }).version;
  const [major, minor, patch] = parts(current);
  const sameSeries = from.slice(0, from.lastIndexOf(".")) === version.slice(0, version.lastIndexOf("."));
  const packageVersion = sameSeries ? `${major}.${minor}.${patch! + 1}` : `${major}.${minor! + 1}.0`;
  const entry = new RegExp(`("name": "@pickforge/pickcheck",\\s+"version": )"${current.replaceAll(".", "\\.")}"`);
  return {
    from,
    to: version,
    packageVersion,
    files: {
      postinstall: replaceOnce(files.postinstall, pinned, `process.env.PICKCHECK_VERSION ?? "v${version}"`, "src/postinstall.ts"),
      readme: replaceOnce(files.readme, /\(default `v\d+\.\d+\.\d+`\)/, `(default \`v${version}\`)`, "README.md"),
      manifest: replaceOnce(files.manifest, /"version": "\d+\.\d+\.\d+"/, `"version": "${packageVersion}"`, "package.json"),
      lock: replaceOnce(files.lock, entry, `$1"${packageVersion}"`, "bun.lock"),
    },
  };
}

/** Fails unless the release is published and has every file that the installer reads. */
export function checkRelease(release: Release): string {
  const version = release.tag_name.replace(/^v/, "");
  parts(version);
  if (release.draft || release.prerelease) throw new Error(`${release.tag_name} is a draft or a prerelease`);
  const names = new Set(release.assets.map((asset) => asset.name));
  const missing = required.filter((name) => !names.has(name));
  if (missing.length > 0) throw new Error(`${release.tag_name} has no ${missing.join(", ")}`);
  return version;
}

async function fetchRelease(version: string | undefined): Promise<Release> {
  const url = version ? `${releases}/tags/v${version}` : `${releases}/latest`;
  const token = process.env.GH_TOKEN ?? process.env.GITHUB_TOKEN;
  const response = await fetch(url, {
    headers: { accept: "application/vnd.github+json", ...(token ? { authorization: `Bearer ${token}` } : {}) },
  });
  if (!response.ok) throw new Error(`cannot read the release (${response.status}): ${url}`);
  return await response.json() as Release;
}

async function main(): Promise<void> {
  const root = dirname(dirname(fileURLToPath(import.meta.url)));
  const paths: PinFiles = {
    postinstall: join(root, "src", "postinstall.ts"),
    readme: join(root, "README.md"),
    manifest: join(root, "package.json"),
    lock: join(root, "..", "..", "bun.lock"),
  };
  const version = checkRelease(await fetchRelease(process.argv[2]));
  const keys = Object.keys(paths) as (keyof PinFiles)[];
  const texts = await Promise.all(keys.map((key) => readFile(paths[key], "utf8")));
  const result = applyPin(Object.fromEntries(keys.map((key, index) => [key, texts[index]])) as PinFiles, version);
  if (!result) {
    console.log(`the pin is already v${version}`);
    return;
  }
  await Promise.all(keys.map((key) => writeFile(paths[key], result.files[key])));
  console.log(`pinned PickCheck v${result.from} -> v${result.to}; @pickforge/pickcheck is now ${result.packageVersion}`);
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  await main().catch((error: unknown) => {
    console.error(`bump-pin: ${error instanceof Error ? error.message : String(error)}`);
    process.exit(1);
  });
}
