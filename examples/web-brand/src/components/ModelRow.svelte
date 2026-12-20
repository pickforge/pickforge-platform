<script lang="ts">
  import { onDestroy } from "svelte";

  // Lalia Small model download from CATALOGUE.md: progress stays inside the
  // row, neighbours do not move, and failure recovers in place.
  type Phase = "idle" | "downloading" | "done" | "failed";

  let phase = $state<Phase>("idle");
  let progress = $state(0);
  let dropConnection = $state(false);
  let timer: ReturnType<typeof setInterval> | undefined;
  let action = $state<HTMLButtonElement>();

  function stopTimer() {
    clearInterval(timer);
    timer = undefined;
  }

  onDestroy(stopTimer);

  function download() {
    stopTimer();
    phase = "downloading";
    progress = 0;
    timer = setInterval(() => {
      progress = Math.min(1, progress + 0.05);
      if (dropConnection && progress >= 0.5) {
        stopTimer();
        phase = "failed";
      } else if (progress >= 1) {
        stopTimer();
        phase = "done";
      }
    }, 120);
  }

  function cancel() {
    stopTimer();
    phase = "idle";
    progress = 0;
    action?.focus();
  }

  function onKey(event: KeyboardEvent) {
    if (event.key === "Escape" && phase === "downloading") cancel();
  }

  const percent = $derived(Math.round(progress * 100));
</script>

<label class="toggle"><input type="checkbox" bind:checked={dropConnection} /> Drop the connection</label>

<ul class="rows">
  <li class="pf-row">
    <div class="pf-row-main">
      <span class="pf-row-title">Base</span>
      <span class="pf-row-meta">142 MB · installed</span>
    </div>
  </li>
  <!-- svelte-ignore a11y_no_noninteractive_element_interactions -->
  <li class="pf-row" class:is-active={phase !== "idle"} onkeydown={onKey}>
    <div class="pf-row-main">
      <span class="pf-row-title">Small</span>
      {#if phase === "downloading"}
        <div class="pf-progress" style:--pf-progress={progress} aria-hidden="true"><span class="pf-progress-bar"></span></div>
        <span class="pf-progress-status" role="status">Downloading · {percent}%</span>
      {:else if phase === "failed"}
        <div class="pf-error-inline" role="status">
          <span class="pf-error-inline-text">No connection. Download stopped at {percent}%.</span>
        </div>
      {:else}
        <span class="pf-row-meta" role="status">466 MB · {phase === "done" ? "installed" : "not installed"}</span>
      {/if}
    </div>
    <button
      bind:this={action}
      class={phase === "downloading" ? "pf-btn pf-btn--secondary" : "pf-btn pf-btn--primary"}
      type="button"
      disabled={phase === "done"}
      onclick={phase === "downloading" ? cancel : download}
    >
      {#if phase === "downloading"}
        Cancel
      {:else if phase === "failed"}
        Retry
      {:else if phase === "done"}
        Installed
      {:else}
        Download
      {/if}
    </button>
  </li>
  <li class="pf-row">
    <div class="pf-row-main">
      <span class="pf-row-title">Medium</span>
      <span class="pf-row-meta">1.5 GB · not installed</span>
    </div>
  </li>
</ul>

<style>
  .rows {
    display: grid;
    gap: var(--pf-space-xs);
    margin: 0;
    padding: 0;
    list-style: none;
  }
  .toggle {
    display: inline-flex;
    gap: var(--pf-space-sm);
    align-items: center;
    color: var(--color-muted);
    font: 12px var(--pf-font-mono);
  }
</style>
