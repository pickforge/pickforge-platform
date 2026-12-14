# @pickforge/pickcheck

This package supports existing PickCheck installations. For new installations, use
[Pickforge Talanton](https://github.com/pickforge/talanton).

## Install Talanton

Linux and macOS:

```sh
curl -fsSL https://pickforge.dev/talanton/install.sh | sh
```

Windows PowerShell:

```powershell
irm https://pickforge.dev/talanton/install.ps1 | iex
```

Run `talanton setup --help` to check availability. Version 0.7.0 predates native setup.
On supported versions, run `talanton setup` to choose Claude Code, Codex, Cursor, Grok,
Pi, OMP, or OpenCode 2. Preview all seven with `talanton setup --all --dry-run`.
Apply with `talanton setup --all` and restart the agents with `talanton` on their `PATH`.

## Configure

Run `talanton init` to generate `.talanton.json`. Talanton also reads existing `.pickcheck.json` files. Default limits:

- Cognitive complexity: `15`
- Nesting depth: `4`
- Nonblank, non-comment lines: `100`
- Parameters: `6`
- Boolean operators per expression: `3`

Cyclomatic complexity is measured but unenforced unless a config sets a limit. Refer to the installed skill for the refactoring workflow.

`talanton check --changed` reports at most 20 failing or unverified paths. Run its file-scoped `--verbose` command to inspect an individual file. Outside a Git repository with `HEAD`, the command exits with an error instead of scanning the current directory.

## Legacy package

Existing installations provide the `pickcheck` wrapper and `pickcheck-install`.
The wrapper requires Node 22 or newer. Set `PICKCHECK_VERSION` to choose the release tag (default `v0.5.0`).
Unless `PICKCHECK_BIN` is set, the package tries to download a pre-rename binary
and verifies its SHA-256 checksum against `sha256.sum`. A failed download does
not stop package installation. Native setup needs no binary override.

The wrapper resolves the executable in this order: `PICKCHECK_BIN`, the verified binary under `vendor/`, and `pickcheck` on `PATH`. It forwards `stdin`, `stdout`, `stderr`, `argv`, and exit status unchanged.

## Hook documentation

Hook formats and event names were verified against the official Claude Code, Codex, Grok, Cursor, and OpenCode documentation on 2026-09-03. Pi and OMP use their native extension API. All integrations return compact summaries by default; detailed per-function output is produced only when running a file-scoped `--verbose` check.
