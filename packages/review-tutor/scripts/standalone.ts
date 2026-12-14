import rubric from "../skills/review-tutor/SKILL.md" with { type: "file" };
import skill from "./agent.md" with { type: "text" };
import pi from "./pi-launcher.ts" with { type: "text" };
import { nodeCliDeps, runCli } from "../src/cli.ts";
import { manage } from "./install.ts";
import { checkUpdate } from "./releases.ts";

const args = process.argv.slice(2);
const action = args[0] ?? "";
if (["--install", "--setup", "--check-update", "--update", "--uninstall"].includes(action)) {
  try {
    if (args.length !== (action === "--setup" ? 2 : 1)) throw new Error("Invalid arguments. See review-tutor --help");
    await manage(args, { codex: skill, claude: skill, pi: String(pi) });
  } catch (error) {
    console.error("review-tutor:", error instanceof Error ? error.message : String(error));
    process.exitCode = 1;
  }
} else {
  const deps = { ...nodeCliDeps(), skillPath: rubric, checkUpdate };
  process.exitCode = await runCli(args, deps);
  if (process.exitCode === 0 && (args.includes("--help") || args.includes("-h"))) {
    console.log(`
  --setup <pi|claude|codex|all>  install agent commands
  --check-update                compare installed and published versions
  --update                      install the latest verified version
  --uninstall                   remove the program and unchanged commands, keeping reviews`);
  }
}
