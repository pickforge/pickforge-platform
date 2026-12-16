// @vitest-environment happy-dom
import { afterEach, describe, expect, it, vi } from "vitest";

import {
  createEligibility,
  createProcessCheckGate,
  createUpdateController,
  definePickforgeUpdaterElement,
  type UpdateAdapter,
  type UpdateController,
} from "../src/index";

const elements: Element[] = [];
afterEach(() => {
  for (const element of elements.splice(0)) element.remove();
});

function setup(options: { notes?: string } = {}): {
  adapter: UpdateAdapter;
  controller: UpdateController;
  root: ShadowRoot;
} {
  definePickforgeUpdaterElement();
  const adapter: UpdateAdapter = {
    check: vi.fn(async () => ({ version: "2.0.0", notes: options.notes })),
    downloadAndInstall: vi.fn(async () => undefined),
    relaunch: vi.fn(async () => undefined),
  };
  const controller = createUpdateController({
    adapter,
    eligibility: createEligibility({
      packaged: true,
      mainWindow: true,
      visible: true,
      focused: true,
    }),
    gate: createProcessCheckGate(),
  });
  const element = document.createElement("pickforge-update-dialog") as HTMLElement & {
    controller: UpdateController;
    metadata: { productName: string; currentVersion: string; productMark: string };
  };
  element.metadata = {
    productName: "PickForge",
    currentVersion: "1.0.0",
    productMark: "PF",
  };
  element.controller = controller;
  document.body.append(element);
  elements.push(element);
  return { adapter, controller, root: element.shadowRoot! };
}

async function flush(): Promise<void> {
  await Promise.resolve();
  await Promise.resolve();
  await Promise.resolve();
}

describe("pickforge-update-dialog", () => {
  it("renders a labelled native dialog with plain-text notes and primary focus", async () => {
    const { controller, root } = setup({
      notes: "<img src=x onerror=alert(1)>\nA useful fix",
    });
    await controller.start();
    await flush();

    const dialog = root.querySelector("dialog")!;
    expect(dialog.hasAttribute("open")).toBe(true);
    expect(dialog.getAttribute("aria-labelledby")).toBe("pf-updater-title");
    expect(dialog.getAttribute("aria-describedby")).toBe("pf-updater-description");
    expect(root.querySelector(".notes")?.textContent).toContain("<img");
    expect(root.querySelector(".notes img")).toBeNull();
    expect(root.activeElement?.textContent).toContain("Update & restart");
  });

  it("styles the dialog with v3.3 marble pills, ease-forge motion, and a reduced-motion path", () => {
    const { root } = setup();
    const styles = root.querySelector("style")?.textContent ?? "";
    for (const token of ["#352c29", "#353538", "#47403e", "#e9e6df", "#0a0a0b", "#bdb6b1", "#ff7a1a", "border-radius: 22px", "border-radius: 999px", "cubic-bezier(0.28, 0.76, 0.24, 1)", "560ms", "scale(0.94)"])
      expect(styles).toContain(token);
    expect(styles).toMatch(/prefers-reduced-motion: reduce\) \{ \.card \{ animation: none; \} button \{ transition: none; \}/);
    expect(styles).not.toMatch(/#6e6e75|#15100c/);
  });

  it("dismisses with Later or Escape before download", async () => {
    const later = setup();
    await later.controller.start();
    await flush();
    (later.root.querySelector('[data-action="later"]') as HTMLButtonElement).click();
    expect(later.controller.getState().status).toBe("dismissed");

    const escape = setup();
    await escape.controller.start();
    await flush();
    escape.root
      .querySelector("dialog")!
      .dispatchEvent(new Event("cancel", { cancelable: true }));
    expect(escape.controller.getState().status).toBe("dismissed");
  });

  it("does not dismiss from Escape after download begins or from backdrop clicks", async () => {
    let release!: () => void;
    const { adapter, controller, root } = setup();
    vi.mocked(adapter.downloadAndInstall).mockImplementation(
      () => new Promise<void>((resolve) => { release = resolve; }),
    );
    await controller.start();
    await flush();
    (root.querySelector('[data-action="install"]') as HTMLButtonElement).click();
    await flush();
    const dialog = root.querySelector("dialog")!;
    dialog.dispatchEvent(new Event("cancel", { cancelable: true }));
    dialog.dispatchEvent(new MouseEvent("click", { bubbles: true }));
    expect(controller.getState().status).toBe("downloading");
    release();
  });

  it("keeps release notes out of the description and uses a fixed sentence instead", async () => {
    const { controller, root } = setup({ notes: "Fixes a startup crash" });
    await controller.start();
    await flush();

    const description = root.querySelector("#pf-updater-description");
    expect(description?.textContent).toBe("A new version is ready to install.");
    expect(description?.textContent).not.toContain("Fixes a startup crash");
    expect(root.querySelector(".notes")?.textContent).toBe("Fixes a startup crash");
  });

  it("keeps the dialog and live-region nodes stable across progress ticks", async () => {
    const { adapter, controller, root } = setup();
    let release!: () => void;
    vi.mocked(adapter.downloadAndInstall).mockImplementation(
      (onEvent) =>
        new Promise<void>((resolve) => {
          onEvent({ type: "started", contentLength: 100 });
          release = () => {
            onEvent({ type: "progress", chunkLength: 50 });
            resolve();
          };
        }),
    );
    await controller.start();
    await flush();
    (root.querySelector('[data-action="install"]') as HTMLButtonElement).click();
    await flush();

    const dialog = root.querySelector("dialog");
    const status = root.querySelector('[aria-live="polite"]');
    expect(dialog).not.toBeNull();

    release();
    await flush();

    expect(root.querySelector("dialog")).toBe(dialog);
    expect(root.querySelector('[aria-live="polite"]')).toBe(status);
  });

  it("renders progress and retryable errors", async () => {
    const { adapter, controller, root } = setup();
    vi.mocked(adapter.downloadAndInstall).mockImplementation(async (onEvent) => {
      onEvent({ type: "started", contentLength: 100 });
      onEvent({ type: "progress", chunkLength: 40 });
      throw new Error("Could not install");
    });
    await controller.start();
    await flush();
    (root.querySelector('[data-action="install"]') as HTMLButtonElement).click();
    await flush();

    expect(root.querySelector('[role="alert"]')?.textContent).toContain("Could not install");
    expect(root.querySelector('[data-action="retry"]')).not.toBeNull();
    expect(root.querySelector('[data-action="later"]')).not.toBeNull();
    expect(root.querySelector('[aria-live="polite"]')).not.toBeNull();
  });
});
