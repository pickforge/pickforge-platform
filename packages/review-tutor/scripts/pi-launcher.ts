import { homedir } from "node:os";
import { join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function reviewTutor(pi: ExtensionAPI) {
  pi.registerCommand("review-tutor", {
    description: "Open Review Tutor in the browser",
    async handler(argument, ctx) {
      const source = argument.trim() || "worktree";
      if (source.startsWith("-") || !/^[A-Za-z0-9._/:@#~^-]+$/.test(source)) {
        ctx.ui.notify("Expected a single revision, range, worktree, staged or GitHub PR URL.", "error");
        return;
      }
      const binary = join(homedir(), ".local", "bin", process.platform === "win32" ? "review-tutor.exe" : "review-tutor");
      const result = await pi.exec(binary, [source, "--detach"], { cwd: ctx.cwd });
      ctx.ui.notify(result.code ? result.stderr : result.stdout.trim(), result.code ? "error" : "info");
    },
  });
}
