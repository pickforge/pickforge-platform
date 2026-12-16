<script lang="ts">
  // Primary action with loading, recoverable failure, retry and success.
  // The first attempt fails halfway so the recovery path is visible.
  // Motion and reduced motion come from components.css.
  type Phase = "idle" | "loading" | "failed" | "done";

  let phase = $state<Phase>("idle");
  let progress = $state(0);
  let attempt = 0;
  let timer: ReturnType<typeof setInterval> | undefined;

  function start() {
    clearInterval(timer);
    attempt += 1;
    phase = "loading";
    progress = 0;
    timer = setInterval(() => {
      progress = Math.min(1, progress + 0.05);
      if (attempt === 1 && progress >= 0.5) {
        clearInterval(timer);
        phase = "failed";
      } else if (progress >= 1) {
        clearInterval(timer);
        phase = "done";
      }
    }, 120);
  }

  $effect(() => () => clearInterval(timer));

  const percent = $derived(Math.round(progress * 100));
</script>

<div class="pf-row" class:is-active={phase !== "idle"}>
  <div class="pf-row-main">
    <span class="pf-row-title">Sync</span>
    {#if phase === "loading"}
      <div class="pf-progress" style:--pf-progress={progress} aria-hidden="true"><span class="pf-progress-bar"></span></div>
      <span class="pf-progress-status" role="status">Syncing · {percent}%</span>
    {:else if phase === "failed"}
      <div class="pf-error-inline" role="status">
        <span class="pf-error-inline-text">No connection. Sync stopped at {percent}%.</span>
      </div>
    {:else}
      <span class="pf-row-meta" role="status">{phase === "done" ? "Up to date" : "Not synced"}</span>
    {/if}
  </div>
  <button
    class="pf-btn pf-btn--primary"
    type="button"
    aria-busy={phase === "loading"}
    disabled={phase === "loading" || phase === "done"}
    onclick={start}
  >
    {phase === "failed" ? "Retry" : phase === "done" ? "Synced" : "Sync"}
  </button>
</div>
