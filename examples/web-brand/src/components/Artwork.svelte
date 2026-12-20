<script lang="ts">
  import {
    createLascaPainter, createPortraitController, type PortraitPainter, type PortraitState,
  } from "@pickforge/brand/portrait";
  import bust from "../../../../packages/flutter_brand/example/assets/bust-caliope.jpg?url";
  import speaking from "../../../../packages/flutter_brand/example/assets/bust-caliope-falando.jpg?url";
  import Lasca from "./Lasca.svelte";

  let { kind = "portrait", pose = "idle", size, reduced }: {
    kind?: "portrait" | "statue" | "lasca";
    pose?: PortraitState;
    size: number;
    reduced: boolean;
  } = $props();
  let canvas = $state<HTMLCanvasElement>();
  let failed = $state(false);
  const height = $derived(kind === "lasca" ? size : Math.round(size * 1.2));
  const source = $derived(pose === "writing" ? speaking : bust);

  // The Flutter gallery's grayscale JPEG is a luminance map. Let the shared
  // controller handle dithering, light, visibility and the 8 fps clock.
  function calliope(image: HTMLImageElement, width: number, height: number): PortraitPainter {
    const buffer = document.createElement("canvas");
    buffer.width = width;
    buffer.height = height;
    const context = buffer.getContext("2d")!;
    context.drawImage(image, 0, 0, width, height);
    const pixels = context.getImageData(0, 0, width, height).data;
    const luminance = new Float32Array(width * height);
    const ember = new Uint8Array(width * height);
    function onRightEdge(i: number, x: number, edge: number) {
      return x > width / 2 && (x + edge >= width || !pixels[(i + edge) * 4]);
    }

    return ({ azimuth, glow, light, state }) => {
      const angle = azimuth * Math.PI / 180;
      const dx = Math.cos(angle), dy = Math.sin(angle);
      const edge = Math.ceil(width * (0.01 + glow * 0.055));
      const lit = ["thinking", "writing", "needs-you"].includes(state);
      for (let i = 0; i < luminance.length; i++) {
        const gray = pixels[i * 4]! / 255;
        const x = i % width, y = Math.floor(i / width);
        luminance[i] = gray * light * (0.8 + dx * (x / width - 0.5) + dy * (y / height - 0.5));
        ember[i] = lit && gray > 0 && onRightEdge(i, x, edge) ? 1 : 0;
      }
      return { luminance, ember };
    };
  }

  $effect(() => {
    const target = canvas;
    if (!target) return;
    const state = pose;
    const width = size, rows = height;
    const reducedMotion = reduced || undefined;
    let controller: ReturnType<typeof createPortraitController> | undefined;
    function start(painter: PortraitPainter) {
      controller = createPortraitController({ canvas: target!, painter, state, reducedMotion });
      controller.start();
    }
    const image = new Image();
    if (kind === "lasca") start(createLascaPainter());
    else {
      image.onload = () => start(calliope(image, width, rows));
      image.onerror = () => (failed = true);
      image.src = source;
    }
    return () => {
      image.onload = image.onerror = null;
      controller?.destroy();
    };
  });
</script>

{#if failed}
  <p>Could not load Calliope</p>
{:else if kind === "statue"}
  <span class="statue centered" class:still={reduced} data-pose={pose} style:width="{size}px">
    <img src={source} alt="Calliope" onerror={() => (failed = true)} />
  </span>
{:else if kind === "lasca" && size < 64}
  <Lasca {size} solid />
{:else}
  <canvas class="centered" bind:this={canvas} width={size} {height}
    aria-label={kind === "lasca" ? "Lasca" : "Calliope"}></canvas>
{/if}

<style>
  canvas { image-rendering: pixelated; display: block; }
  .statue { position: relative; display: grid; aspect-ratio: 1; justify-items: center; }
  img { width: 83.333%; mix-blend-mode: screen; transform-origin: 50% 85%; filter: sepia(.14); }
  [data-pose="thinking"] img { transform: rotate(-3deg); animation: think 4s ease-in-out infinite; }
  [data-pose="writing"] img { animation: speak .55s ease-in-out infinite alternate; }
  [data-pose="needs-you"] img { transform: scale(1.04); }
  [data-pose="needs-you"]::after {
    content: ""; position: absolute; inset: 60% 0 20%; border-radius: 50%;
    border-bottom: 2px solid var(--pf-ember); transform: rotate(-12deg);
    animation: attention 1.6s ease-in-out infinite alternate;
  }
  [data-pose="sleeping"] img { filter: brightness(.62); transform: rotate(4deg) translateY(5px); }
  [data-pose="error"] img { filter: brightness(.6); animation: error .75s ease-out; }
  .still img, .still::after { animation: none; }
  @keyframes think { 50% { transform: rotate(1deg); filter: brightness(1.25); } }
  @keyframes speak { to { transform: translateY(2px) rotate(-.8deg); } }
  @keyframes attention { to { transform: rotate(-6deg); opacity: .65; } }
  @keyframes error { 15%, 45% { transform: translateX(-4px); } 30%, 60% { transform: translateX(3px); } }
</style>
