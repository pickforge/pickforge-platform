# @pickforge/review-tutor

Review Tutor is a local-first browser companion for guided reviews of PRs, diffs, and code snippets. Questions run in an isolated tutor child process rather than the main Pi conversation. GitHub stays the source of truth: Review Tutor never approves, comments on, or edits a PR. Answers, notes, and quiz results stay local. Harness connector work is tracked in [#63](https://github.com/pickforge/pickforge-platform/issues/63).

## Install

The standalone installer needs a published Review Tutor release and a matching installer on pickforge.dev. It stops if no release exists. It requires Git and a signed-in Pi, Claude Code or Codex for tutor answers. No global Node, Bun or npm installation is needed.

The standalone installers below require a published release. Linux and macOS need curl and either jq or Perl with JSON::PP.

```sh
installer=$(curl -fsSL https://pickforge.dev/review-tutor/install.sh) && sh -c "$installer"
```

On Windows, use PowerShell.

```powershell
irm https://pickforge.dev/review-tutor/install.ps1 | iex
```

The installer verifies SHA-256 and the package version. It puts the executable in `~/.local/bin` on all platforms. Use the full path printed by the installer or add that folder to PATH. Agent commands use the full path. The installer leaves shell profiles and agent settings alone.

Run `review-tutor --setup all` or replace `all` with `pi`, `claude` or `codex`. Restart the agent. Use `/review-tutor` in Pi or Claude Code, or ask Codex to open Review Tutor. The standalone commands use the same executable. The original Pi package still supports in-process model discovery. Use one integration per agent to avoid duplicate commands. The existing marketplace plugin and package skills keep their previous launcher.

Run `review-tutor worktree` from any shell in a Git repository. Use `review-tutor --version` for the installed version or `review-tutor --check-update` to compare it with GitHub. Opening the standalone page checks public releases once per server without sending review content. A newer version appears in the header. A failed check does not block reviews.

Run `review-tutor --update` to verify the Ed25519 signature, SHA-256 and version before replacement. Run `review-tutor --uninstall` to remove the executable and unchanged agent commands. Review files and edited commands stay on disk.

## Usage

Start Pi in TUI mode inside a Git worktree and run:

```text
/review-tutor
```

You can also pass an initial source:

```text
/review-tutor worktree
/review-tutor staged
/review-tutor <commit-revision>
/review-tutor <from>...<to>
/review-tutor https://github.com/<owner>/<repo>/pull/<number>
```

The standalone commands default to the worktree. The in-process Pi extension opens the source picker when called without an argument. The browser supports worktree, staged, commit, range, GitHub PR URL, and pasted code sources. It opens automatically. If that fails, Pi shows a notification with the local URL to open.

## Command line

For development with Node 22 or newer, build the package CLI from the repository root.

```bash
bun run --cwd packages/review-tutor build
node packages/review-tutor/dist/bin.js [source] [--no-open] [--detach] [--home <dir>]
```

An installed package exposes the same command as `review-tutor`. `source` accepts the same values as `/review-tutor` and defaults to `worktree`. The local URL is the only line printed to stdout; harness discovery logs go to stderr. Unknown flags print usage to stderr and exit with code `2`.

Without a Pi host, the Pi harness discovers itself through `pi --version` and `pi --list-models`, offering whichever models that Pi install exposes. Claude Code and Codex are discovered the same way they are under Pi.

A foreground run stays attached until Ctrl-C or `SIGTERM`. Pass `--detach` to start the server in its own process, print the URL, and return. A detached server exits automatically after 30 minutes with no connected page, or on `SIGTERM`.

## Model selection

The model dialog lists the session's scoped models when `--models` or a settings scope is configured, and all available models otherwise. Thinking levels appear only for reasoning models and are enforced by the server's model membership check. A scope entry with an explicit level, such as `gpt-5.6-sol:high`, pins the tutor to that level.

## Harness connectors

Each harness connector handles model discovery, isolated invocation, and stream parsing, while the shared runner handles process lifetime, limits, and cancellation.

- Pi, Claude Code, and Codex are registered. A connector appears in the Harness picker only if its executable is found and supported at startup; the helper line beneath the picker reports how many harnesses are available or why any are unavailable.
- Discovery runs once when the server starts; restart Pi to re-discover harnesses.
- Selecting a harness updates the Model and Thinking controls for that harness and restores the model you last used with it.
- Child processes receive only the shared environment allowlist plus keys declared by their connector. Runner errors redact common API keys, bearer credentials, and tokens before crossing the process boundary.
- The Claude Code connector forwards `CLAUDE_CONFIG_DIR` when set, and never forwards `ANTHROPIC_API_KEY`. Users relying on that key must sign in through Claude Code instead.
- The Codex connector discovers models via `codex app-server`, runs reviews via `codex exec --json`, and uses Codex's existing local authentication.

## Local data

By default, Review Tutor stores project data under:

```text
~/.pickforge/review-tutor/
~/.pickforge/review-tutor/projects/<sha256-of-canonical-repo-path>/project.json
~/.pickforge/review-tutor/projects/<sha256-of-canonical-repo-path>/log.jsonl
~/.pickforge/review-tutor/projects/<sha256-of-canonical-repo-path>/inputs/
```

Set `REVIEW_TUTOR_HOME` to a non-empty absolute path to change the root directory. HTML exports are self-contained and work offline.

## Security boundary

- The HTTP server binds only to `127.0.0.1` and requires a per-session bearer token passed in the page URL.
- Tutor questions run in an isolated Pi child with no session, extensions, skills, prompt templates, or context files.
- The child tool allowlist is strictly `read`, `grep`, `find`, and `ls` (read-only), with an allowlisted environment.
- Provider credentials are never sent to the browser, and Review Tutor performs no PR writes.

## GitHub PR snapshots

For a GitHub PR source, Review Tutor runs `gh pr view` to read the head SHA, fetches the patch with `gh pr diff --patch`, and runs `gh pr view` again. If `headRefOid` changes between the two checks, it rejects the source and asks you to retry. Accepted snapshots stay pinned to that single immutable head SHA with the provenance link:

```text
<pr-url>/commits/<head-sha>
```

## Supported platforms

The standalone targets are Linux (glibc) and macOS on x64 and arm64, plus Windows x64. Run `bun run build:standalone` and `bun scripts/smoke.ts` in this package to test a local build.

The standalone workflow uses tags named `v-review-tutor-X.Y.Z` matching this package's version. It creates a draft. CI needs the Ed25519 public PEM in the `REVIEW_TUTOR_PUBLIC_KEY` variable and the matching private PEM in the `REVIEW_TUTOR_SIGNING_KEY` secret. Only the signing step receives the private key. Builds without a public key cannot install updates.
