<script lang="ts">
  // Studio mark. The controller draws one still frame under reduced motion
  // and stops offscreen. Product bust painters come from the app.
  import { createLascaPainter, createPortraitController } from "@pickforge/brand/portrait";

  let canvas = $state<HTMLCanvasElement>();

  $effect(() => {
    if (!canvas) return;
    const lasca = createPortraitController({ canvas, painter: createLascaPainter() });
    lasca.start();
    return () => lasca.destroy();
  });
</script>

<canvas bind:this={canvas} width="64" height="64" aria-hidden="true"></canvas>

<style>
  canvas {
    display: block;
    width: 36px;
    height: 36px;
    image-rendering: pixelated;
  }
</style>
