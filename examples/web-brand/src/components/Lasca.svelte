<script lang="ts">
  import { createLascaPainter, createPortraitController } from "@pickforge/brand/portrait";

  let canvas = $state<HTMLCanvasElement>();
  let still = $state<HTMLElement>();

  $effect(() => {
    if (!canvas) return;
    const lasca = createPortraitController({ canvas, still, painter: createLascaPainter() });
    lasca.start();
    return () => lasca.destroy();
  });
</script>

<span class="lasca">
  <canvas bind:this={canvas} width="64" height="64" aria-hidden="true"></canvas>
  <svg bind:this={still} viewBox="0 0 48 48" width="36" height="36" aria-hidden="true">
    <mask id="lasca-chip"><rect width="48" height="48" fill="white" /><circle cx="36" cy="36" r="10.5" fill="black" /></mask>
    <circle cx="22.5" cy="22.5" r="18" fill="var(--color-marble)" mask="url(#lasca-chip)" />
    <circle cx="36.5" cy="36.5" r="6.5" fill="var(--color-ember)" />
  </svg>
</span>

<style>
  .lasca canvas,
  .lasca svg {
    display: block;
    width: 36px;
    height: 36px;
    image-rendering: pixelated;
  }
</style>
