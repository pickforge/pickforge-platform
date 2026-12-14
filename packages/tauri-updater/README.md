# @pickforge/tauri-updater

Framework-neutral update controller and branded `<pickforge-update-dialog>` Web Component for Tauri desktop apps.

## Usage

```ts
import { check } from "@tauri-apps/plugin-updater";
import { relaunch } from "@tauri-apps/plugin-process";
import {
  createTauriUpdaterAdapter,
  createUpdateController,
  definePickforgeUpdaterElement,
} from "@pickforge/tauri-updater";

const controller = createUpdateController({
  adapter: createTauriUpdaterAdapter({ check, relaunch }),
  eligibility: {
    // Resolve only after the packaged app's focused, visible main window is ready.
    whenEligible: async () => true,
  },
});

definePickforgeUpdaterElement();
const dialog = document.querySelector("pickforge-update-dialog");
dialog.metadata = { productName: "PickForge", currentVersion: "1.0.0" };
dialog.controller = controller;
void controller.start();
```

## Check and dismiss behavior

- **`start()`:** Checks once per process through the shared gate and stays silent on unavailable feeds or when no update is available.
- **`check({ manual: true })`:** Intended for a Settings "Check for updates" action. It clears a `dismissed` state, bypasses the process gate cache to run a fresh `adapter.check()`, and surfaces failures as a retryable `error` state instead of staying silent.
- **`dismiss()`:** Blocks only automatic `start()` and `check()` prompts. If an in-flight automatic check finds an update after the user has dismissed the dialog, the controller stays in `dismissed` (keeping the update for bookkeeping) instead of reopening the dialog.
- **Testing:** The default process gate shares the first check across controllers. Inject `createProcessCheckGate()` in tests for deterministic isolation.

## Standalone fixture

Build the package and serve `fixture/` from the repository root to inspect each dialog state in a browser.
