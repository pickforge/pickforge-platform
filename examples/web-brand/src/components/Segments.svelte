<script lang="ts">
  let { label, labels, counts = [], selected, choose, disabled = false, underline = false }: {
    label: string;
    labels: string[];
    counts?: number[];
    selected: number;
    choose: (index: number) => void;
    disabled?: boolean;
    underline?: boolean;
  } = $props();

  const options: HTMLButtonElement[] = [];
  function move(event: KeyboardEvent) {
    const next = {
      ArrowRight: selected + 1, ArrowDown: selected + 1,
      ArrowLeft: selected - 1, ArrowUp: selected - 1,
      Home: 0, End: labels.length - 1,
    }[event.key];
    if (next === undefined) return;
    event.preventDefault();
    const index = (next + labels.length) % labels.length;
    choose(index);
    options[index]?.focus();
  }
</script>

<div class="pf-selector" class:underline role="radiogroup" aria-label={label}
  style:--pf-selector-count={labels.length} style:--pf-selector-index={selected}>
  <span class="pf-selector-indicator"></span>
  {#each labels as text, i}
    <button bind:this={options[i]} class="pf-selector-option" role="radio" aria-checked={i === selected}
      tabindex={selected === i ? 0 : -1} {disabled} onkeydown={move} onclick={() => choose(i)}>
      {text}
      {#if counts[i] !== undefined}
        <span class="count">{counts[i]}{underline ? " notes" : ""}</span>
      {/if}
    </button>
  {/each}
</div>

<style>
  .pf-selector { width: 100%; grid-auto-columns: minmax(0, 1fr); }
  .pf-selector:not(.underline) { --pf-space-xs: 0px; }
  .pf-selector-option { min-height: 48px; padding-inline: 3px; }
  .pf-selector:not(.underline) .pf-selector-indicator { transition-duration: var(--pf-dur-state); }
  .pf-selector-option[aria-checked="true"] { color: var(--pf-on-marble); }
  .pf-selector-option[aria-checked="false"]:hover { color: var(--pf-marble); }
  .count { font-variant-numeric: tabular-nums; }
  .underline { background: transparent; border-radius: 0; }
  .underline .pf-selector-option { min-height: 60px; }
  .underline .count { display: block; margin-top: 2px; font: 12px var(--pf-font-mono); opacity: .8; }
  .underline .pf-selector-indicator { top: auto; height: 2px; }
  .underline .pf-selector-option[aria-checked="true"] { color: var(--pf-marble); }
  .pf-selector:has(:disabled) { opacity: .6; }
  .pf-selector-option:disabled { opacity: 1; }
  @media (width < 896px) {
    :global(header) .count { display: none; }
  }
  @media (max-width: 33rem) {
    :global(header) .pf-selector-option { font-size: clamp(10px, 2.85vw, 13px); }
  }
</style>
