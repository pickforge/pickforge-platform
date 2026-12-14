# @pickforge/review-tutor

Review Tutor is a local-first, browser-based companion for guided reviews of PRs, diffs, and code. Questions run in an isolated tutor child, never in the main Pi conversation. GitHub remains the source of truth. Review Tutor never approves, comments on, or edits a PR. Answers, notes, and quiz results stay local. Harness connectors are tracked in [#63](https://github.com/pickforge/pickforge-platform/issues/63).

## Install

The standalone installer needs a published Review Tutor release and a matching installer on pickforge.dev. It stops if no release exists. It requires Git and a signed-in Pi, Claude Code or Codex for tutor answers. No global Node, Bun or npm installation is needed.

Until the first standalone release, the existing Node 22+ launchers remain available. Use `npx -y @pickforge/review-tutor worktree` in a shell or `pi install npm:@pickforge/review-tutor` for Pi. For Claude Code, run `claude plugin marketplace add pickforge/pickforge-platform` followed by `claude plugin install review-tutor@pickforge`.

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

Start Pi in TUI mode inside a Git worktree, then run:

```text
/review-tutor
```

You can provide an initial source:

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

An installed package exposes it as `review-tutor`. `source` accepts the same values as the Pi command and defaults to `worktree`. The URL is the only line on stdout; discovery results go to stderr. Unknown flags print usage on stderr and exit 2.

Without a Pi host, the Pi harness discovers itself through `pi --version` and `pi --list-models`, so the model list is whatever that Pi install offers. Claude Code and Codex are discovered exactly as they are under Pi.

The foreground run stays attached until Ctrl-C or `SIGTERM`. `--detach` starts the server in its own process, prints the URL, and returns; that detached server exits by itself after 30 minutes with no page connected, or on `SIGTERM`.

## Model selection

The model dialog lists the session's scoped models when `--models` or the settings scope configures them. Otherwise, it lists all available models. Thinking levels are offered only for reasoning models. Thinking levels are enforced by the server's model membership check. A scope entry with an explicit level, such as `gpt-5.6-sol:high`, pins the tutor to that level.

## Harness connectors

A harness connector owns model discovery, isolated invocation, and stream parsing while the shared runner owns process lifetime, bounds, and cancellation. Pi, Claude Code, and Codex are registered; a connector appears in the Harness picker only when its executable is found and supported at startup, and the helper line explains any that are not. Child processes receive only the shared environment allowlist plus keys explicitly declared by their connector, and runner failures redact common API keys, bearer credentials, and tokens before leaving the process boundary.

The Claude Code connector forwards `CLAUDE_CONFIG_DIR` when present, but never forwards `ANTHROPIC_API_KEY`; users who rely on that environment key must sign in through Claude Code instead.

The Harness select in the configuration rail lists the harnesses discovery found, Pi first. The line under it reports the rest: how many are available, or why one is not. Discovery runs once at server start, so restart Pi to re-discover. Choosing a harness refills Model and Thinking with that harness's models and restores the model you last used there.

The Codex connector discovers models through `codex app-server`, invokes reviews with `codex exec --json`, and relies on Codex's existing local authentication.

## Local data

By default, data is stored under:

```text
~/.pickforge/review-tutor/
~/.pickforge/review-tutor/projects/<sha256-of-canonical-repo-path>/project.json
~/.pickforge/review-tutor/projects/<sha256-of-canonical-repo-path>/log.jsonl
~/.pickforge/review-tutor/projects/<sha256-of-canonical-repo-path>/inputs/
```

Set `REVIEW_TUTOR_HOME` to a non-empty absolute path to replace the root. HTML exports are self-contained and work offline.

## Security boundary

The HTTP server binds only to `127.0.0.1` and uses a per-session bearer token carried in the page URL. Tutor questions run in an isolated Pi child with no session, extensions, skills, prompt templates, or context files. The exact tool allowlist is `read`, `grep`, `find`, and `ls`. The child receives an allowlisted environment and runs read-only tools. Provider credentials are not sent to the browser. Review Tutor performs no PR writes.

## GitHub PR snapshots

For a GitHub PR, Review Tutor runs `gh pr view` to read the head SHA, then `gh pr diff --patch`, then `gh pr view` again. It rejects the source if `headRefOid` changed between the two views and asks you to retry. An accepted snapshot is pinned to that one immutable head SHA. Its provenance link is:

```text
<pr-url>/commits/<head-sha>
```

## Supported platforms

The standalone targets are Linux (glibc) and macOS on x64 and arm64, plus Windows x64. Run `bun run build:standalone` and `bun scripts/smoke.ts` in this package to test a local build.

The standalone workflow uses tags named `v-review-tutor-X.Y.Z` matching this package's version. It creates a draft. CI needs the Ed25519 public PEM in the `REVIEW_TUTOR_PUBLIC_KEY` variable and the matching private PEM in the `REVIEW_TUTOR_SIGNING_KEY` secret. Only the signing step receives the private key. Builds without a public key cannot install updates.
