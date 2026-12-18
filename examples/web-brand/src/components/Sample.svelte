<script lang="ts">
  import { PORTRAIT_STATES } from "@pickforge/brand/portrait";
  import type { Component } from "../catalogue";
  import Choices from "./Choices.svelte";
  import Toggle from "./Toggle.svelte";
  import Segments from "./Segments.svelte";
  import Panes from "./Panes.svelte";
  import Model, { actions, type Phase } from "./Model.svelte";
  import Panel from "./Panel.svelte";
  import Artwork from "./Artwork.svelte";
  import Decision from "./Decision.svelte";

  let { slug, reduced }: { slug: Component; reduced: boolean } = $props();
  // Gallery remounts just this sample on navigation and explicit Reset.
  let mode = $state(0);
  let selected = $state(0);
  let size = $state(0);
  let enabled = $state(false);
  let clicks = $state(0);
  let result = $state("");
  let title = $state("");
  let checked = $state(false);
  let invalid = $derived(checked && !title.trim());
  let value = $state(1);
  let panel = $state<Panel>();
  const states = Object.keys(actions) as Phase[];
  const variants = [
    ["Primary", "primary"], ["Secondary", "secondary"], ["Ember", "ember"],
    ["Add", "secondary circle"], ["Approve", "primary approval"],
  ] as const;

  const samples = {
    button, field, toggle, selector: segments, tabs: segments, panes,
    row, expandable, model, steps, progress, retry, panel: dialog, decision,
    portrait: artwork, statue: artwork, lasca: artwork,
  };
</script>

<div class="stack">
  {@render samples[slug]()}
  {#if result}<p role="status">{result}{clicks ? ` · ${clicks}` : ""}</p>{/if}
</div>

{#snippet panes()}<Panes />{/snippet}
{#snippet decision()}<Decision {reduced} />{/snippet}

{#snippet button()}
  <div class="stage">
    <div class="choices buttons" class:compact={size === 1} class:large={size === 2}>
      {#each variants as [label, style]}
        <button class="pf-btn pf-btn--{style}" aria-label={label}
          aria-busy={mode === 1} disabled={mode !== 0}
          onclick={() => { clicks++; result = label; }}>
          {label === "Add" ? "+" : label}
        </button>
      {/each}
    </div>
  </div>
  <Choices labels={["Enabled", "Loading", "Disabled"]} selected={mode} choose={(i) => (mode = i)} />
  <Choices labels={["Standard", "Compact", "Stage"]} selected={size} choose={(i) => (size = i)} />
{/snippet}

{#snippet field()}
  <div class="stage">
    <form id="title-form" class="pf-field" onsubmit={(event) => {
      event.preventDefault();
      checked = true;
    }}>
      <label class="pf-field-label" for="title">Title</label>
      <input id="title" class="pf-field-input" bind:value={title} aria-invalid={invalid}
        aria-describedby={invalid ? "error" : undefined} autocomplete="off" />
      {#if invalid}<p id="error" class="pf-field-error" role="alert">Enter a title</p>{/if}
    </form>
  </div>
  <div><button class="pf-btn pf-btn--primary" form="title-form">Validate</button></div>
  {#if checked && !invalid}<p role="status">Valid title</p>{/if}
{/snippet}

{#snippet toggle()}
  <div class="stage">
    <div class="centered"><Toggle label="Alerts" disabled={mode === 1} bind:checked={enabled} /></div>
  </div>
  <Choices labels={["Enabled", "Disabled"]}
    selected={mode} choose={(i) => (mode = i)} />
{/snippet}

{#snippet segments()}
  <div class="stage">
    <Segments label="Notes" labels={slug === "tabs" ? ["Inbox", "Pinned", "Archive"] : ["All", "Open", "Done"]}
      counts={mode === 2 ? [] : [8, 2, 0]} disabled={mode === 1} underline={slug === "tabs"}
      {selected} choose={(i) => (selected = i)} />
  </div>
  <Choices labels={slug === "selector" ? ["Enabled", "Disabled", "No counts"] : ["Enabled", "Disabled"]}
    selected={mode} choose={(i) => (mode = i)} />
{/snippet}

{#snippet row()}
  <div class="stage">
    <button class="pf-row" disabled={mode === 2} onclick={() => (enabled = !enabled)}>
      {#if mode !== 1}<Artwork kind="lasca" size={32} {reduced} />{/if}
      <span class="pf-row-main">
        <span class="pf-row-title">Inbox</span>
        {#if mode !== 1}<span class="pf-row-meta">Unread notes</span>{/if}
      </span>
      <span aria-live="polite">{enabled ? 0 : 8}</span>
    </button>
  </div>
  <Choices labels={["Full", "Simple", "Read only"]} selected={mode} choose={(i) => (mode = i)} />
{/snippet}

{#snippet expandable()}
  <div class="stage">
    <div>
      <button class="pf-row" aria-expanded={enabled} aria-controls="notes" onclick={() => (enabled = !enabled)}>
        <span class="pf-row-main">Notes</span>
        2
        <svg width="20" height="20" viewBox="0 0 20 20" aria-hidden="true">
          <path d="M5 8l5 5 5-5" fill="none" stroke="currentColor" stroke-width="1.5" />
        </svg>
      </button>
      <div id="notes" class:expanded={enabled} aria-hidden={!enabled}>
        <p>Review the title<br />Check the keyboard shortcut</p>
      </div>
    </div>
  </div>
{/snippet}

{#snippet model()}
  <div class="stage">
    <Model title="Small" phase={states[mode]!} progress={0.45}
      action={() => (mode = states.indexOf(states[mode] === "loading" ? "interrupted" : "loading"))} />
  </div>
  <Choices labels={states} selected={mode} choose={(i) => (mode = i)} />
{/snippet}

{#snippet steps()}
  <div class="stage">
    <div class="steps" role="progressbar" aria-label="Steps" aria-valuemax="4"
      aria-valuenow={value} aria-valuetext="{value} of 4 complete">
      {#each [0,1,2,3] as step}
        <span class:done={step < value} class:current={step === value}
          class:ember={mode === 1} class:blocked={mode === 2}></span>
      {/each}
    </div>
  </div>
  <Choices labels={["0%", "25%", "50%", "75%", "100%"]} selected={value} choose={(i) => (value = i)} />
  <Choices labels={["Marble", "Ember", "Blocked"]} selected={mode} choose={(i) => (mode = i)} />
{/snippet}

{#snippet progress()}
  <div class="stage">
    <div class="pf-progress" style:--pf-progress={value / 4} role="progressbar"
      aria-label="Progress" aria-valuenow={value * 25}>
      <span class="pf-progress-bar"></span>
    </div>
  </div>
  <Choices labels={["0%", "25%", "50%", "75%", "100%"]} selected={value} choose={(i) => (value = i)} />
{/snippet}

{#snippet retry()}
  <div class="stage">
    {#if mode === 0}
      <div class="pf-error-inline">
        <span class="pf-error-inline-text">Connection lost</span>
        <button class="pf-btn pf-btn--primary" onclick={() => (mode = 1)}>Retry</button>
      </div>
    {:else}<p role="status" class="centered">Connected</p>{/if}
  </div>
  <Choices labels={["Offline", "Online"]} selected={mode} choose={(i) => (mode = i)} />
{/snippet}

{#snippet dialog()}
  <div class="stage">
    <button class="pf-btn pf-btn--primary centered" onclick={() => panel?.open()}>Open panel</button>
    <Panel bind:this={panel} {reduced} title="Keep this draft?" confirm="Keep"
      answer={(kept) => (result = kept ? "Kept" : "Dismissed")} />
  </div>
{/snippet}

{#snippet artwork()}
  <div class="stage">
    <Artwork kind={slug === "statue" || slug === "lasca" ? slug : "portrait"} pose={PORTRAIT_STATES[selected]} reduced={reduced || mode === 1}
      size={slug === "portrait" ? 120 : slug === "statue" ? 144 : size === 0 ? 104 : 48} />
  </div>
  <Choices labels={["Idle", "Thinking", "Writing", "Needs you", "Error", "Sleeping"]}
    {selected} choose={(i) => (selected = i)} />
  <Choices labels={["Active", "Paused"]} selected={mode} choose={(i) => (mode = i)} />
  {#if slug === "lasca"}
    <Choices labels={["Large", "Small"]} selected={size} choose={(i) => (size = i)} />
  {/if}
{/snippet}

<style>
  .buttons { justify-content: center; gap: 16px 12px; }
  .circle { width: 48px; font-size: 24px; font-weight: 400; padding: 0; }
  .compact .pf-btn:not(.circle) { min-height: 40px; }
  .compact .pf-btn--secondary:not(.circle) { min-height: 38px; }
  .large .pf-btn:not(.circle) { min-height: 44px; }
  .buttons button:disabled { background: var(--pf-surface-2); color: var(--pf-text-low); }
  button[aria-busy=true] { position: relative; opacity: 1; cursor: progress; }
  button[aria-busy=true]::after {
    content: "";
    position: absolute;
    bottom: 4px;
    width: 30%;
    height: 2px;
    background: var(--pf-marble);
    animation: loading 1.2s var(--pf-ease-forge) infinite alternate;
  }
  @keyframes loading { from { transform: translateX(-60%); } to { transform: translateX(60%); } }
  #notes { display: grid; grid-template-rows: 0fr; transition: grid-template-rows var(--pf-dur-panel) var(--pf-ease-forge); }
  #notes.expanded { grid-template-rows: 1fr; }
  #notes p { overflow: hidden; padding-inline: 16px; }
  svg { transition: transform var(--pf-dur-panel) var(--pf-ease-forge); }
  [aria-expanded=true] svg { transform: rotate(180deg); }
  .steps { display: flex; gap: 2px; }
  .steps span { flex: 1; height: 3px; background: var(--pf-group); transition: background-color var(--pf-dur-state); }
  .steps .done { background: var(--pf-marble); }
  .steps .current { background: var(--pf-text-hi); }
  .steps .current.ember { background: var(--pf-ember); }
  .steps .current.blocked { background: var(--color-error); }
</style>
