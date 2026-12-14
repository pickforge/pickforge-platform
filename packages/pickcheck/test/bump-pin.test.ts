import { readFile } from "node:fs/promises";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { applyPin, checkRelease, type PinFiles } from "../tools/bump-pin.ts";

const root = dirname(dirname(fileURLToPath(import.meta.url)));

// The real files, so a change to their shape fails here and not at the next release.
async function realFiles(): Promise<PinFiles> {
  const read = (...path: string[]) => readFile(join(root, ...path), "utf8");
  return {
    postinstall: await read("src", "postinstall.ts"),
    readme: await read("README.md"),
    manifest: await read("package.json"),
    lock: await read("..", "..", "bun.lock"),
  };
}

describe("PickCheck pin", () => {
  it("moves the pin and the package version in all four files", async () => {
    const files = await realFiles();
    const current = (JSON.parse(files.manifest) as { version: string }).version;
    const [major, minor] = current.split(".").map(Number);
    const next = `${major}.${minor! + 1}.0`;
    const result = applyPin(files, "99.0.0")!;
    expect(result.packageVersion).toBe(next);
    expect(result.files.postinstall).toContain('process.env.PICKCHECK_VERSION ?? "v99.0.0"');
    expect(result.files.readme).toContain("(default `v99.0.0`)");
    expect((JSON.parse(result.files.manifest) as { version: string }).version).toBe(next);
    expect(result.files.lock).toMatch(new RegExp(`"name": "@pickforge/pickcheck",\\s+"version": "${next}"`));
    // Only the four pins change.
    for (const key of Object.keys(files) as (keyof PinFiles)[]) {
      expect(result.files[key].split("\n").filter((line, index) => line !== files[key].split("\n")[index])).toHaveLength(1);
    }
    expect(applyPin(result.files, "99.0.0")).toBeUndefined();
    const fix = applyPin(result.files, "99.0.1")!;
    expect(fix.packageVersion).toBe(`${major}.${minor! + 1}.1`);
    expect(applyPin(fix.files, "99.0.2")!.packageVersion).toBe(`${major}.${minor! + 1}.2`);
    expect(applyPin(fix.files, "99.1.0")!.packageVersion).toBe(`${major}.${minor! + 2}.0`);
    expect(() => applyPin(result.files, "98.9.9")).toThrow("refusing to move it back");
    expect(() => applyPin({ ...files, readme: "no pin here" }, "99.0.0")).toThrow("cannot find the pin in README.md");
  });

  it("accepts only a published release with every file of the installer", () => {
    const assets = ["aarch64-apple-darwin.tar.xz", "aarch64-unknown-linux-gnu.tar.xz", "x86_64-apple-darwin.tar.xz", "x86_64-unknown-linux-gnu.tar.xz", "x86_64-pc-windows-msvc.zip"]
      .map((name) => ({ name: `pickcheck-${name}` }))
      .concat({ name: "sha256.sum" });
    const release = { tag_name: "v0.6.0", draft: false, prerelease: false, assets };
    expect(checkRelease(release)).toBe("0.6.0");
    expect(() => checkRelease({ ...release, draft: true })).toThrow("draft or a prerelease");
    expect(() => checkRelease({ ...release, assets: assets.slice(1) })).toThrow("has no pickcheck-aarch64-apple-darwin.tar.xz");
    expect(() => checkRelease({ ...release, tag_name: "v0.6.0-rc.1" })).toThrow("not a stable version");
  });
});
