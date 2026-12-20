<script lang="ts">
  import { onDestroy } from "svelte";
  import { switchOrigin } from "@pickforge/brand/controls";
  import Segments from "./Segments.svelte";
  import Lasca from "./Lasca.svelte";

  let { reduced }: { reduced: boolean } = $props();
  let density = $state(0);
  let tab = $state(0);
  let saved = { name: "Calíope", notifications: false };
  let name = $state(saved.name);
  let notifications = $state(saved.notifications);
  let operation = $state<"save" | "cancel">();
  let busy = $state(false);
  let feedback: ReturnType<typeof setTimeout>;
  let percent = $state<number>();
  let download: ReturnType<typeof setInterval>;
  const running = $derived(percent !== undefined && percent < 100);

  onDestroy(() => {
    clearTimeout(feedback);
    clearInterval(download);
  });

  function clearFeedback() {
    if (busy) return;
    clearTimeout(feedback);
    operation = undefined;
  }

  function actionLabel(action: "save" | "cancel") {
    if (action === "save") {
      if (operation !== action) return "Save";
      return busy ? "Saving…" : "Saved";
    }
    if (operation !== action) return "Cancel";
    return busy ? "Cancelling…" : "Cancelled";
  }

  function act(action: "save" | "cancel") {
    if (busy) return;
    clearTimeout(feedback);
    operation = action;
    busy = true;
    feedback = setTimeout(() => {
      if (action === "save") saved = { name, notifications };
      else ({ name, notifications } = saved);
      busy = false;
      feedback = setTimeout(() => operation = undefined, 1200);
    }, 800);
  }

  function toggleDownload() {
    clearInterval(download);
    if (running) {
      percent = undefined;
      return;
    }
    percent = 0;
    const start = performance.now();
    download = setInterval(() => {
      percent = Math.min(100, Math.floor((performance.now() - start) / 40));
      if (percent === 100) clearInterval(download);
    }, 40);
  }
</script>

<svelte:window onkeydown={(e) => {
  if (e.key === "Escape" && running) toggleDownload();
}} />

<div class="pf-controls" data-density={density ? "compact" : "original"} data-reduced={reduced ? "" : undefined}>
  <h1>Controls</h1>
  <Segments label="Density" labels={["Original", "Compact"]} selected={density} choose={(i) => density = i} />
  <Segments label="Controls" labels={["General", "Downloads"]} panels={["general", "downloads"]}
    selected={tab} choose={(i) => tab = i} />

  <div id="general" role="tabpanel" aria-labelledby="general-tab" hidden={tab !== 0}>
    <form onsubmit={(e) => { e.preventDefault(); act("save"); }}>
      <label class="pf-floating">
        <input class="pf-field-input" placeholder=" " required pattern=".*\S.*" bind:value={name} readonly={busy} oninput={clearFeedback} />
        <span>Name</span>
      </label>
      <button class="pf-switch" type="button" role="switch" aria-checked={notifications} disabled={busy}
        onclick={(event) => { clearFeedback(); switchOrigin(event); notifications = !notifications; }}>
        Notifications <span aria-hidden="true"></span>
      </button>
      <div class="actions">
        <button class="pf-btn pf-btn--primary" type="submit" aria-disabled={busy}
          aria-busy={busy && operation === "save"} aria-live="polite">
          {actionLabel("save")}
        </button>
        <button class="pf-btn pf-btn--secondary" type="button" aria-disabled={busy}
          aria-busy={busy && operation === "cancel"} aria-live="polite" onclick={() => act("cancel")}>
          {actionLabel("cancel")}
        </button>
      </div>
    </form>
  </div>

  <div id="downloads" role="tabpanel" aria-labelledby="downloads-tab" hidden={tab !== 1}>
    <div class="model">
      <div class="pf-ring" aria-hidden="true" style:--pf-progress={(percent ?? 0) / 100}>
        <span>
          {#if percent === 100}
            <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor"
              stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
              <path d="M4 12l5 5L20 6" pathLength="1" />
            </svg>
          {:else}
            <Lasca size={26} solid />
          {/if}
        </span>
      </div>
      <div>
        <strong>Lalia Small</strong>
        <div class="amount" role="progressbar" aria-label="Lalia Small" aria-valuenow={percent ?? 0}>
          {percent === undefined ? "466 MB" : `${percent}% · ${Math.floor(466 * percent / 100)} / 466 MB`}
        </div>
      </div>
      <button class="pf-btn" class:pf-btn--primary={!running} onclick={toggleDownload} aria-live="polite">
        {running ? "Cancel" : percent === 100 ? "Replay" : "Download"}
      </button>
    </div>
  </div>
</div>

<style>
  .pf-controls, form {
    display: grid;
    grid-template-columns: minmax(0, 1fr);
    gap: var(--pf-control-gap);
  }
  .pf-controls { max-width: 520px; margin: auto; container-type: inline-size; }
  /* Keep the density picker anchored when it changes its own surroundings. */
  h1 { font-size: 1.75rem; margin-bottom: calc(var(--pf-space-lg) - var(--pf-control-gap)); }
  .pf-controls :global(.pf-selector[role="radiogroup"]) { font-size: 1rem; }
  .actions, .model {
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: var(--pf-control-gap);
    align-items: center;
  }
  .model { grid-template-columns: auto minmax(0, 1fr) auto; overflow-wrap: anywhere; }
  .model button { min-width: 7.5em; }
  .amount {
    color: var(--pf-text-low);
    font-size: .8125rem;
    font-variant-numeric: tabular-nums;
  }
  @container (width < 23em) {
    .model { grid-template-columns: auto minmax(0, 1fr); }
    .model button { grid-column: 1 / -1; min-width: 48px; }
  }
  @container (width < 17em) {
    .actions { grid-template-columns: minmax(0, 1fr); }
  }
</style>
