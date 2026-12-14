import { createPrivateKey, sign, verify } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";

const tag = process.env.GITHUB_REF_NAME;
if (!/^v-review-tutor-\d+\.\d+\.\d+$/.test(tag)) throw new Error("Invalid Review Tutor tag");
const key = createPrivateKey(process.env.REVIEW_TUTOR_SIGNING_KEY);
if (key.asymmetricKeyType !== "ed25519") throw new Error("Expected an Ed25519 signing key");
for (const target of ["linux-x64", "linux-arm64", "darwin-x64", "darwin-arm64", "win32-x64.exe"]) {
  const file = `review-tutor-${target}`;
  const payload = Buffer.from(`${tag}\n${readFileSync(file + ".sha256", "utf8").trim()}\n`);
  const signature = sign(null, payload, key);
  if (!verify(null, payload, process.env.REVIEW_TUTOR_PUBLIC_KEY, signature)) {
    throw new Error("Review Tutor signing key does not match the public key");
  }
  writeFileSync(file + ".sig", signature, { flag: "wx" });
}
