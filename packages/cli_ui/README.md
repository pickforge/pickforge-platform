# `pickforge-cli-ui`

Shared Marble and Ember (`v3.6.0`) terminal styling, adaptive Lasca + product signature renderer, per-product first-launch state tracker, factual stage formatter, and standalone POSIX `sh` / PowerShell snippet generator.

- Zero GUI dependencies (`std` only).
- Token source: [`design-tokens.v3.json`](../brand/tokens/design-tokens.v3.json) v3.6.0.
- Honors `NO_COLOR`, `TERM=dumb`, `REDUCED_MOTION`, `CI`, non-TTY streams, and terminal width (`COLUMNS`).
- Leaves JSON, SARIF, hooks, MCP, and redirected streams completely undecorated.

Check and regenerate installer snippets:

```bash
cargo test --manifest-path packages/cli_ui/Cargo.toml
cargo run --manifest-path packages/cli_ui/Cargo.toml --example generate_snippets -- --check
```
