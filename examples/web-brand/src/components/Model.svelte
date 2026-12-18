<script lang="ts" module>
  export const actions = {
    available: "Download", selected: "Selected", disabled: "Unavailable",
    loading: "Pause", failed: "Retry", interrupted: "Resume",
  };
  export type Phase = keyof typeof actions;
</script>

<script lang="ts">
  let { title, phase, progress = 0, error = "Download failed", label, action }: {
    title: string;
    phase: Phase;
    progress?: number;
    error?: string;
    label?: string;
    action?: () => void;
  } = $props();

  const primary = $derived(phase !== "loading" && phase !== "selected");
  let button: HTMLButtonElement;
  export function focus() { button.focus(); }
</script>

<div class="pf-row" class:is-active={phase === "selected"}>
  <div class="pf-row-main">
    <span class="pf-row-title">{title}</span>
    {#if phase === "failed"}<span class="pf-error-inline" role="status">{error}</span>{/if}
    <div class="pf-progress" class:invisible={phase !== "loading" && phase !== "interrupted"}
      role="progressbar" aria-label={title} aria-valuenow={Math.round(progress * 100)}
      style:--pf-progress={progress}>
      <span class="pf-progress-bar"></span>
    </div>
  </div>
  <button class="pf-btn" class:pf-btn--primary={primary} class:pf-btn--secondary={!primary}
    bind:this={button} onclick={action} disabled={phase === "selected" || phase === "disabled"}>
    {label ?? actions[phase]}
  </button>
</div>

<style>
  .invisible { visibility: hidden; }
</style>
