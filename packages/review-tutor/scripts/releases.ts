import { createHash, verify } from "node:crypto";
import { version } from "../package.json" with { type: "json" };

declare const REVIEW_TUTOR_PUBLIC_KEY: string;

const repository = "pickforge/pickforge-platform";
export const asset = `review-tutor-${process.platform}-${process.arch}${process.platform === "win32" ? ".exe" : ""}`;
export const tagPrefix = "v-review-tutor-";

interface Release {
  tag_name: string;
  draft: boolean;
  prerelease: boolean;
  assets: { name: string }[];
}

export function newer(a: string, b: string): boolean {
  return a.localeCompare(b, "en", { numeric: true }) > 0;
}

async function request(url: string, timeout: number): Promise<Response> {
  const response = await fetch(url, { signal: AbortSignal.timeout(timeout) });
  if (!response.ok) throw new Error(`GitHub returned HTTP ${response.status}`);
  return response;
}

export async function latestVersion(): Promise<string> {
  for (let page = 1; ; page++) {
    const url = `https://api.github.com/repos/${repository}/releases?per_page=100&page=${page}`;
    const releases = await (await request(url, 5000)).json() as Release[];
    const version = newestOnPage(releases);
    if (version) return version;
    if (releases.length < 100) throw new Error(`No published Review Tutor release for ${asset}`);
  }
}

function newestOnPage(releases: Release[]): string | undefined {
  let latest: string | undefined;
  for (const release of releases) {
    if (release.draft || release.prerelease || !release.tag_name.startsWith(tagPrefix)) continue;
    const candidate = release.tag_name.slice(tagPrefix.length);
    if (!/^\d+\.\d+\.\d+$/.test(candidate)) continue;
    const names = new Set(release.assets.map(({ name }) => name));
    if (!names.has(asset) || !names.has(`${asset}.sha256`) || !names.has(`${asset}.sig`)) continue;
    if (!latest || newer(candidate, latest)) latest = candidate;
  }
  return latest;
}

export async function checkUpdate(): Promise<string | undefined> {
  const latest = await latestVersion();
  return newer(latest, version) ? latest : undefined;
}

export function sha256(data: Uint8Array | string): string {
  return createHash("sha256").update(data).digest("hex");
}

export async function download(latest: string): Promise<Buffer> {
  const url = `https://github.com/${repository}/releases/download/${tagPrefix}${latest}/${asset}`;
  const checksum = (await (await request(`${url}.sha256`, 15000)).text()).trim();
  const signature = await (await request(`${url}.sig`, 15000)).arrayBuffer();
  const payload = Buffer.from(`${tagPrefix}${latest}\n${checksum}\n`);
  if (!REVIEW_TUTOR_PUBLIC_KEY || !verify(null, payload, REVIEW_TUTOR_PUBLIC_KEY, Buffer.from(signature))) {
    throw new Error("Invalid Review Tutor update signature");
  }
  const bytes = Buffer.from(await (await request(url, 15 * 60_000)).arrayBuffer());
  if (checksum !== `${sha256(bytes)}  ${asset}`) throw new Error("Review Tutor SHA-256 mismatch");
  return bytes;
}
