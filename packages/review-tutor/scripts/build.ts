import { createHash } from "node:crypto";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

const target = process.argv[2] ?? `${process.platform}-${process.arch}`;
if (!/^(?:(?:linux|darwin)-(?:x64|arm64)|win32-x64)$/.test(target)) {
  throw new Error(`Unsupported target: ${target}`);
}
const out = process.argv[3] ?? "dist/standalone";
const asset = `review-tutor-${target}${target.startsWith("win32") ? ".exe" : ""}`;
const bunTarget = target.replace("win32", "windows").replace(/^(linux|windows)-x64$/, "$1-x64-baseline");
await mkdir(out, { recursive: true });
const binary = join(out, asset);
const publicKey = process.env.REVIEW_TUTOR_PUBLIC_KEY ?? "";
const executable = process.env.REVIEW_TUTOR_BUN_EXECUTABLE;
if (process.env.GITHUB_REF_TYPE === "tag" && !publicKey) throw new Error("Missing Review Tutor public key");
const build = spawnSync(process.execPath, [
  "build", "--compile", `--target=bun-${bunTarget}`,
  ...(executable ? [`--compile-executable-path=${executable}`] : []),
  "--no-compile-autoload-dotenv", "--no-compile-autoload-bunfig",
  "--define", `REVIEW_TUTOR_PUBLIC_KEY=${JSON.stringify(publicKey)}`,
  "scripts/standalone.ts", "--outfile", binary,
], { stdio: "inherit" });
if (build.status !== 0) throw build.error ?? new Error(`Build failed for ${target}`);
const hash = createHash("sha256").update(await readFile(binary)).digest("hex");
await writeFile(`${binary}.sha256`, `${hash}  ${asset}\n`);
