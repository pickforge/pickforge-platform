// @vitest-environment happy-dom
import { describe, expect, it, vi } from "vitest";

import {
  BAYER_4X4,
  PORTRAIT_STATES,
  PORTRAIT_STEP_MS,
  bayerDither,
  createLascaPainter,
  createPortraitController,
  paintField,
  stateLight,
  type PortraitFrame,
  type PortraitPainter,
} from "../src/portrait";

function fakeContext() {
  return {
    createImageData: (width: number, height: number) => ({ data: new Uint8ClampedArray(width * height * 4), width, height }),
    putImageData: vi.fn(),
  };
}

function setup(options: { reducedMotion?: boolean | MediaQueryList; context?: boolean } = {}) {
  const canvas = document.createElement("canvas");
  canvas.width = 8;
  canvas.height = 8;
  const context = fakeContext();
  canvas.getContext = (() => (options.context === false ? null : context)) as never;
  const still = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  const frames = new Map<number, (time: number) => void>();
  let nextHandle = 1;
  let setVisible: (visible: boolean) => void = () => {};
  const observer = { observe: vi.fn(), disconnect: vi.fn() };
  const painted: PortraitFrame[] = [];
  const painter: PortraitPainter = (frame) => {
    painted.push(frame);
    return { luminance: new Float32Array(frame.width * frame.height).fill(1) };
  };
  const controller = createPortraitController({
    canvas,
    painter,
    still,
    reducedMotion: options.reducedMotion ?? false,
    requestFrame: (callback) => {
      frames.set(nextHandle, callback);
      return nextHandle++;
    },
    cancelFrame: (handle) => frames.delete(handle),
    createObserver: (callback) => {
      setVisible = callback;
      return observer;
    },
  });
  const step = (time: number) => {
    const pending = [...frames.values()];
    frames.clear();
    pending.forEach((callback) => callback(time));
  };
  return { canvas, context, still, controller, painted, frames, step, observer, setVisible: (visible: boolean) => setVisible(visible) };
}

describe("portrait dithering", () => {
  it("thresholds luminance with the Bayer 4x4 matrix", () => {
    expect([...BAYER_4X4].sort((left, right) => left - right)).toEqual([...Array(16).keys()]);
    const half = bayerDither(new Float32Array(16).fill(0.5), 4, 4);
    expect(half.reduce((sum, bit) => sum + bit, 0)).toBe(8);
    expect(bayerDither(new Float32Array(16), 4, 4).every((bit) => bit === 0)).toBe(true);
    expect(bayerDither(new Float32Array(16).fill(1), 4, 4).every((bit) => bit === 1)).toBe(true);
  });

  it("paints marble and ember dots on a transparent ground and rejects non-hex colors", () => {
    const pixels = paintField({ luminance: [1, 0], ember: [0, 0.9] }, 2, 1, { marble: "#e9e6df", ember: "#f71" });
    expect([...pixels]).toEqual([0xe9, 0xe6, 0xdf, 255, 0xff, 0x77, 0x11, 255]);
    expect(() => paintField({ luminance: [1] }, 1, 1, { marble: "white", ember: "#ff7a1a" })).toThrow(/hex/);
  });

  it("maps every state to its light channels", () => {
    expect(stateLight("idle", 0)).toEqual({ azimuth: 225, glow: 0, light: 1 });
    expect(stateLight("needs-you", 0).azimuth).toBe(250);
    expect(stateLight("error", 0)).toEqual({ azimuth: 225, glow: 0, light: 0.6 });
    expect(stateLight("writing", 0).glow).toBe(0.55);
    expect(stateLight("thinking", 600).glow).toBeCloseTo(0.52);
    expect(stateLight("sleeping", 0).light).toBe(0.62);
  });

  it("draws a lit Lasca disc with its ember chip", () => {
    const painter = createLascaPainter();
    const frame = { state: "idle" as const, frame: 0, reducedMotion: true, width: 64, height: 64, azimuth: 225, glow: 0.8, light: 1 };
    const field = painter(frame);
    expect(field.ember?.[51 * 64 + 50]).toBeCloseTo(0.8);
    expect(field.luminance[30 * 64 + 30]).toBeGreaterThan(0);
    expect(field.luminance[0]).toBe(0);
    const topLeft = field.luminance[14 * 64 + 14]!, bottomRight = field.luminance[40 * 64 + 40]!;
    expect(topLeft).toBeGreaterThan(bottomRight);
  });
});

describe("portrait controller", () => {
  it("keeps the still until the first frame, then steps at 8 fps", () => {
    const { controller, still, canvas, painted, step } = setup();
    expect(still.style.display).toBe("");
    expect(canvas.style.display).toBe("none");
    controller.start();
    expect(controller.running).toBe(true);
    step(0);
    expect(painted).toHaveLength(1);
    expect(still.style.display).toBe("none");
    expect(still.hasAttribute("hidden")).toBe(true);
    expect(canvas.style.display).toBe("");
    step(PORTRAIT_STEP_MS / 2);
    expect(painted).toHaveLength(1);
    step(PORTRAIT_STEP_MS);
    expect(painted).toHaveLength(2);
    expect(painted.map((frame) => frame.frame)).toEqual([1, 2]);
  });

  it("suspends offscreen and resumes when scrolled back in", () => {
    const { controller, setVisible, step, painted, observer, canvas, still } = setup();
    expect(observer.observe).toHaveBeenCalledWith(still);
    controller.start();
    step(0);
    expect(observer.observe).toHaveBeenCalledWith(canvas);
    setVisible(false);
    expect(controller.running).toBe(false);
    expect(controller.visible).toBe(false);
    step(1000);
    expect(painted).toHaveLength(1);
    setVisible(true);
    expect(controller.running).toBe(true);
    step(2000);
    expect(painted).toHaveLength(2);
    controller.destroy();
    expect(controller.running).toBe(false);
    expect(observer.disconnect).toHaveBeenCalled();
  });

  it("draws one static frame under reduced motion, including on scroll-in", () => {
    const { controller, setVisible, step, painted, frames } = setup({ reducedMotion: true });
    controller.start();
    expect(frames.size).toBe(0);
    expect(painted).toHaveLength(1);
    expect(painted[0]).toMatchObject({ azimuth: 225, glow: 0.8, frame: 0, reducedMotion: true });
    step(5000);
    expect(painted).toHaveLength(1);
    setVisible(false);
    setVisible(true);
    expect(painted).toHaveLength(2);
    controller.setState("needs-you");
    expect(painted).toHaveLength(3);
    expect(painted[2]).toMatchObject({ state: "needs-you", azimuth: 225, glow: 0.8 });
  });

  it("follows a live reduced-motion preference change", () => {
    const listeners: Array<() => void> = [];
    const query = {
      matches: false,
      addEventListener: (_: string, listener: () => void) => listeners.push(listener),
      removeEventListener: vi.fn(),
    } as unknown as MediaQueryList & { matches: boolean };
    const { controller, frames, painted, step } = setup({ reducedMotion: query });
    controller.start();
    expect(frames.size).toBe(1);
    (query as { matches: boolean }).matches = true;
    listeners.forEach((listener) => listener());
    expect(frames.size).toBe(0);
    expect(painted.at(-1)).toMatchObject({ reducedMotion: true });
    step(1000);
    expect(painted).toHaveLength(1);
    controller.destroy();
    expect(query.removeEventListener).toHaveBeenCalled();
  });

  it("swaps poses immediately, validates states, and stops cleanly", () => {
    const { controller, painted, step } = setup();
    controller.setState("thinking");
    expect(painted).toHaveLength(0);
    controller.start();
    step(0);
    controller.setState("writing");
    expect(controller.state).toBe("writing");
    expect(painted.at(-1)?.state).toBe("writing");
    controller.setState("writing");
    expect(painted).toHaveLength(2);
    expect(() => controller.setState("dancing" as never)).toThrow(/Unknown portrait state/);
    expect(PORTRAIT_STATES).toHaveLength(6);
    controller.stop();
    expect(controller.running).toBe(false);
    step(1000);
    expect(painted).toHaveLength(2);
  });

  it("keeps the still fallback when the canvas has no 2D context", () => {
    const { controller, still, canvas, painted } = setup({ context: false });
    controller.start();
    expect(controller.running).toBe(false);
    expect(still.style.display).toBe("");
    expect(canvas.hasAttribute("hidden")).toBe(true);
    expect(painted).toHaveLength(0);
  });
});
