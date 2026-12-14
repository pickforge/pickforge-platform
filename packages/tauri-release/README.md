# @pickforge/tauri-release

CLI and library helpers for signed Tauri releases and updater feeds.

## Commands

```bash
pickforge-tauri-release validate-config --config pickforge.release.json
pickforge-tauri-release compute-nightly-version --base-version 1.2.3 --sha "$GITHUB_SHA"
pickforge-tauri-release collect-assets --config pickforge.release.json --prefix linux-appimage
pickforge-tauri-release generate-latest-json --version 1.2.3 --download-base-url "$DOWNLOAD_BASE" --out latest.json
pickforge-tauri-release verify-latest-json --input latest.json
pickforge-tauri-release fix-appimage --appimage PickGauge_1.2.3_amd64.AppImage --latest-json latest.json
```

## Behavior

- **Stable vs. nightly feeds:** Stable releases are driven by SemVer tags. Nightly releases should publish to a separate opt-in feed such as `nightly.json`.
- **Stale asset filtering:** When `--version` is passed to `generate-latest-json`, signed assets whose filenames contain a different SemVer token are ignored so leftover artifacts cannot win platform selection. Unversioned assets (such as macOS app tarballs) stay eligible. Skipped files are reported on stderr as `excludedStaleAssets`, leaving stdout clean for the `latest.json` output.
- **AppImage Wayland fix:** `fix-appimage` strips bundled `usr/lib/libwayland-*.so*` files from an AppImage, repacks it with its original SquashFS compression, verifies the result, and re-signs it when `TAURI_SIGNING_PRIVATE_KEY` is set. Use `--sign-command` to override the default `bun run tauri signer sign <appimage>`, and pass `--latest-json` to update matching platform signatures after signing.
