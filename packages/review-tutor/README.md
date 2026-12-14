# @pickforge/review-tutor

Review Tutor is a local-first browser companion for guided reviews of PRs, diffs, and code snippets. Questions run in an isolated tutor child process rather than the main Pi conversation. GitHub stays the source of truth: Review Tutor never approves, comments on, or edits a PR. Answers, notes, and quiz results stay local. Harness connector work is tracked in [#63](https://github.com/pickforge/pickforge-platform/issues/63).

## Install

Requires Node 22 or newer, Git, and whichever of `pi`, `claude`, or `codex` you plan to use as a tutor harness (each signed in).

### Pi

Install from npm or a local checkout:

```bash
pi install npm:@pickforge/review-tutor
pi install /absolute/path/to/packages/review-tutor
```

Then run:

```text
/review-tutor <source>
```

### Claude Code

```bash
claude plugin marketplace add pickforge/pickforge-platform
claude plugin install review-tutor@pickforge
```

Then run:

```text
/review-tutor <source>
```

### Codex

From a checkout, copy the skill into your Codex home directory:

```bash
cp -r packages/review-tutor/codex-skill/review-tutor ~/.codex/skills/review-tutor
```

Then ask Codex to "open the review tutor for ...".

### Any shell

```bash
npx -y @pickforge/review-tutor worktree
```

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

With no argument, pick a source in the browser. Supported sources are worktree, staged changes, commit, commit range, GitHub PR URL, and pasted code. The browser opens automatically; if opening fails, Pi shows a notification with the local URL.

## Command line

Review Tutor also runs without a Pi host. Build the CLI once, then invoke it from any shell inside a Git worktree:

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

- **Linux:** Validated end to end.
- **macOS:** Code paths exist for `open` and process groups, not yet validated.
- **Windows:** Code paths exist for `cmd start` and non-detached kill, unproven.
