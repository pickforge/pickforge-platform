/**
 * Portrait and Lasca canvas controller for Pickforge v3.2.
 *
 * The interface glides, the marble steps: a painter returns a luminance field,
 * and the controller dithers it with a Bayer 4x4 matrix at 8 fps. It keeps a
 * pre-dithered still in place until the canvas draws, suspends offscreen, and
 * draws one static frame (azimuth 225, glow 0.8) under reduced motion.
 */

export type PortraitState = "idle" | "thinking" | "writing" | "needs-you" | "error" | "sleeping";

export const PORTRAIT_STATES: readonly PortraitState[] = ["idle", "thinking", "writing", "needs-you", "error", "sleeping"];
export const PORTRAIT_FPS = 8;
export const PORTRAIT_STEP_MS = 1000 / PORTRAIT_FPS;
export const BAYER_4X4: readonly number[] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
export const REDUCED_MOTION_LIGHT = { azimuth: 225, glow: 0.8, light: 1 } as const;

export interface PortraitLight {
  /** White light direction in degrees; 225 lights from the top left. */
  azimuth: number;
  /** Forge light (ember) level from 0 to 1. */
  glow: number;
  /** White light level from 0 to 1. */
  light: number;
}

export interface PortraitFrame extends PortraitLight {
  state: PortraitState;
  /** Stepped frame counter; it stays 0 under reduced motion. */
  frame: number;
  reducedMotion: boolean;
  width: number;
  height: number;
}

export interface PortraitField {
  /** Marble luminance per pixel, 0 to 1, row-major. */
  luminance: ArrayLike<number>;
  /** Optional ember level per pixel, 0 to 1. Pixels above 0.5 paint ember. */
  ember?: ArrayLike<number>;
}

/** Adapter for a bust or mark: returns the field for one stepped frame. */
export type PortraitPainter = (frame: PortraitFrame) => PortraitField;

export interface PortraitColors {
  marble: string;
  ember: string;
}

export interface PortraitControllerOptions {
  canvas: HTMLCanvasElement;
  painter: PortraitPainter;
  state?: PortraitState;
  /** Pre-dithered still (img or svg) shown until the first canvas frame. */
  still?: HTMLElement | SVGElement | null;
  colors?: Partial<PortraitColors>;
  /** Defaults to the `(prefers-reduced-motion: reduce)` media query. */
  reducedMotion?: boolean | MediaQueryList;
  requestFrame?: (callback: (time: number) => void) => number;
  cancelFrame?: (handle: number) => void;
  createObserver?: (callback: (visible: boolean) => void) => { observe(target: Element): void; disconnect(): void } | null;
}

export interface PortraitController {
  readonly state: PortraitState;
  readonly running: boolean;
  readonly visible: boolean;
  start(): void;
  stop(): void;
  setState(state: PortraitState): void;
  /** Stops the loop and removes observers and listeners. */
  destroy(): void;
}

const DEFAULT_COLORS: PortraitColors = { marble: "#e9e6df", ember: "#ff7a1a" };

function wave(time: number, periodMs: number): number {
  return Math.sin((time / periodMs) * Math.PI * 2);
}

/** Light channels per state from MOTION-AND-INTERACTION.md, sampled at `time` ms. */
export function stateLight(state: PortraitState, time: number): PortraitLight {
  switch (state) {
    case "thinking":
      return { azimuth: 225 + 55 * wave(time, 4000), glow: 0.42 + 0.1 * wave(time, 2400), light: 1 };
    case "writing":
      return { azimuth: 225 + 10 * wave(time, 3000), glow: 0.55, light: 1 };
    case "needs-you":
      return { azimuth: 250, glow: 0.82 + 0.18 * wave(time, 1600), light: 1 };
    case "error":
      return { azimuth: 225, glow: 0, light: 0.6 };
    case "sleeping":
      return { azimuth: 225, glow: 0, light: 0.62 + 0.06 * wave(time, 6000) };
    default:
      return { azimuth: 225 + 22 * wave(time, 8000), glow: 0, light: 1 };
  }
}

/** Ordered dither: 1 where the luminance clears the Bayer 4x4 threshold. */
export function bayerDither(luminance: ArrayLike<number>, width: number, height: number): Uint8Array {
  const bits = new Uint8Array(width * height);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const index = y * width + x;
      const threshold = (BAYER_4X4[(y % 4) * 4 + (x % 4)]! + 0.5) / 16;
      bits[index] = (luminance[index] ?? 0) > threshold ? 1 : 0;
    }
  }
  return bits;
}

function parseHex(color: string): [number, number, number] {
  const hex = color.trim().replace(/^#/, "");
  const full = hex.length === 3 ? [...hex].map((digit) => digit + digit).join("") : hex;
  const value = Number.parseInt(full.slice(0, 6), 16);
  if (!/^[0-9a-f]{6}$/i.test(full.slice(0, 6)) || Number.isNaN(value)) throw new Error(`Portrait colors must be hex, got ${color}`);
  return [(value >> 16) & 255, (value >> 8) & 255, value & 255];
}

/** Paints a field into RGBA: marble dots, ember dots, transparent ground. */
export function paintField(field: PortraitField, width: number, height: number, colors: PortraitColors): Uint8ClampedArray {
  const marble = parseHex(colors.marble), ember = parseHex(colors.ember);
  const bits = bayerDither(field.luminance, width, height);
  const pixels = new Uint8ClampedArray(width * height * 4);
  for (let index = 0; index < width * height; index++) {
    const lit = (field.ember?.[index] ?? 0) > 0.5 ? ember : bits[index] ? marble : null;
    if (!lit) continue;
    pixels.set([lit[0], lit[1], lit[2], 255], index * 4);
  }
  return pixels;
}

export interface LascaGeometry {
  grid: number;
  emberCenter: [number, number];
  emberRadius: number;
  clearRadius: number;
}

/** Silhouette geometry from design-tokens.v3.json `iconSizes.portraitGeometry`. */
export const LASCA_SILHOUETTE: LascaGeometry = { grid: 64, emberCenter: [50, 51.5], emberRadius: 4.75, clearRadius: 7.5 };

/** Built-in painter for the Lasca mark: a lit marble disc with a chipped ember corner. */
export function createLascaPainter(geometry: LascaGeometry = LASCA_SILHOUETTE): PortraitPainter {
  return (frame) => {
    const { width, height } = frame;
    const luminance = new Float32Array(width * height), ember = new Float32Array(width * height);
    const scale = width / geometry.grid;
    const radius = geometry.grid * 0.375 * scale, center = geometry.grid * 0.47 * scale;
    const [emberX, emberY] = geometry.emberCenter.map((value) => value * scale) as [number, number];
    const angle = (frame.azimuth * Math.PI) / 180;
    const lightX = Math.cos(angle), lightY = Math.sin(angle);
    for (let y = 0; y < height; y++) {
      for (let x = 0; x < width; x++) {
        const index = y * width + x;
        const chip = Math.hypot(x + 0.5 - emberX, y + 0.5 - emberY);
        if (chip <= geometry.emberRadius * scale) {
          ember[index] = frame.glow;
          continue;
        }
        const dx = (x + 0.5 - center) / radius, dy = (y + 0.5 - center) / radius;
        const distance = dx * dx + dy * dy;
        if (distance > 1 || chip <= geometry.clearRadius * scale) continue;
        const shade = Math.max(0, (dx * lightX + dy * lightY) * 0.6 + Math.sqrt(1 - distance) * 0.4);
        luminance[index] = frame.light * (0.25 + 0.75 * shade);
      }
    }
    return { luminance, ember };
  };
}

function defaultObserver(callback: (visible: boolean) => void) {
  if (typeof IntersectionObserver !== "function") return null;
  return new IntersectionObserver((entries) => {
    const entry = entries[entries.length - 1];
    if (entry) callback(entry.isIntersecting);
  });
}

function reducedMotionQuery(option: PortraitControllerOptions["reducedMotion"]): { matches: () => boolean; query?: MediaQueryList } {
  if (typeof option === "boolean") return { matches: () => option };
  const query = option ?? (typeof matchMedia === "function" ? matchMedia("(prefers-reduced-motion: reduce)") : undefined);
  return { matches: () => query?.matches ?? false, query };
}

/** Works for SVG stills too, and wins over an author `display` rule. */
function setShown(element: Element & { style?: CSSStyleDeclaration }, shown: boolean): void {
  element.toggleAttribute("hidden", !shown);
  if (element.style) element.style.display = shown ? "" : "none";
}

function now(): number {
  return typeof performance === "object" ? performance.now() : Date.now();
}

function pickObservedTarget(
  canvas: HTMLCanvasElement,
  still: Element | null,
  useStill: boolean,
): Element {
  if (!still) return canvas;
  const parent = canvas.parentElement;
  if (
    parent &&
    (typeof document === "undefined" ||
      (parent !== document.body && parent !== document.documentElement))
  ) {
    return parent;
  }
  return useStill ? still : canvas;
}

/** Creates a controller that drives one portrait or Lasca canvas. */
export function createPortraitController(options: PortraitControllerOptions): PortraitController {
  const { canvas, painter, still = null } = options;
  const colors = { ...DEFAULT_COLORS, ...options.colors };
  const requestFrame = options.requestFrame ?? ((callback) => requestAnimationFrame(callback));
  const cancelFrame = options.cancelFrame ?? ((handle) => cancelAnimationFrame(handle));
  const motion = reducedMotionQuery(options.reducedMotion);
  let state: PortraitState = options.state ?? "idle";
  let started = false, visible = true, handle: number | undefined, frame = 0, lastStep = -Infinity, drawn = false;
  const context = typeof canvas.getContext === "function" ? canvas.getContext("2d") : null;

  let observedTarget: Element | null = null;
  function syncObservedTarget(useStill: boolean) {
    if (!observer) return;
    const next = pickObservedTarget(canvas, still, useStill);
    if (next === observedTarget) return;
    if (observedTarget) observer.disconnect();
    observedTarget = next;
    observer.observe(next);
  }

  function showStill(useStill: boolean) {
    if (!still) return;
    setShown(still, useStill);
    setShown(canvas, !useStill);
    syncObservedTarget(useStill);
  }

  function draw(time: number) {
    if (!context) return;
    const reducedMotion = motion.matches();
    const light = reducedMotion ? REDUCED_MOTION_LIGHT : stateLight(state, time);
    const { width, height } = canvas;
    const field = painter({ ...light, state, frame: reducedMotion ? 0 : frame, reducedMotion, width, height });
    const image = context.createImageData(width, height);
    image.data.set(paintField(field, width, height, colors));
    context.putImageData(image, 0, 0);
    if (!drawn) showStill(false);
    drawn = true;
  }

  function cancel() {
    if (handle !== undefined) cancelFrame(handle);
    handle = undefined;
  }

  function tick(time: number) {
    handle = undefined;
    if (!started || !visible || motion.matches()) return;
    if (time - lastStep >= PORTRAIT_STEP_MS) {
      lastStep = time;
      frame++;
      draw(time);
    }
    handle = requestFrame(tick);
  }

  function resume() {
    cancel();
    if (!started || !visible || !context) return;
    // Reduced motion draws one static frame each time the canvas is shown.
    if (motion.matches()) draw(now());
    else handle = requestFrame(tick);
  }

  const observer = (options.createObserver ?? defaultObserver)((isVisible) => {
    if (isVisible === visible) return;
    visible = isVisible;
    if (visible) resume();
    else cancel();
  });
  showStill(true);
  syncObservedTarget(Boolean(still));
  const onMotionChange = () => resume();
  motion.query?.addEventListener?.("change", onMotionChange);

  return {
    get state() { return state; },
    get running() { return handle !== undefined; },
    get visible() { return visible; },
    start() {
      if (!context) { showStill(true); return; }
      started = true;
      lastStep = -Infinity;
      resume();
    },
    stop() {
      started = false;
      cancel();
    },
    setState(next) {
      if (!PORTRAIT_STATES.includes(next)) throw new Error(`Unknown portrait state ${next}`);
      if (next === state) return;
      state = next;
      // Pose swaps are hard cuts: draw now instead of waiting for the next step.
      if (started && visible) draw(now());
    },
    destroy() {
      started = false;
      cancel();
      observer?.disconnect();
      motion.query?.removeEventListener?.("change", onMotionChange);
    },
  };
}
