<script lang="ts">
  import type { Snippet } from "svelte";

  let { models }: { models?: Snippet<[() => void]> } = $props();
  let width = $state(0);
  let collapsed = $state(false);
  let detail = $state<boolean>();
  let selected = $state(0);
  let drafts = $state(["", ""]);
  const names = $derived(models ? ["Calliope", "Hermes"] : ["Ideas", "Plans"]);
  const wide = $derived(width >= 640);
  const showList = $derived(wide ? !collapsed : !(detail ?? !!models));
  const showDetail = $derived(wide || !showList);

  function revealModels() {
    detail = true;
  }

  function switchPane() {
    if (wide) collapsed = !collapsed;
    else detail = showList;
  }
</script>

{#snippet draft()}
  <label class="pf-field">
    <span class="pf-field-label">{models ? `Draft for ${names[selected]}` : `${names[selected]} draft`}</span>
    <input class="pf-field-input" bind:value={drafts[selected]} autocomplete="off" />
  </label>
{/snippet}

<div class="panes" bind:clientWidth={width}>
  <button class="pf-btn pf-btn--secondary" onclick={switchPane}>
    {wide && showList ? "Hide list" : showList ? "Show detail" : "Show list"}
  </button>
  <div class="split" class:both={showList && showDetail}>
    <div hidden={!showList} onfocusin={() => (detail = false)}>
      {#if models}<h2>Conversations</h2>{/if}
      {#each names as name, i}
        <button class="list-item" aria-pressed={selected === i} onclick={() => (selected = i)}>{name}</button>
      {/each}
      {#if models}{@render draft()}{/if}
    </div>
    <div class="detail" hidden={!showDetail} onfocusin={() => (detail = true)}>
      {#if models}{@render models(revealModels)}{:else}{@render draft()}{/if}
    </div>
  </div>
</div>

<style>
  .split { display: grid; min-height: 320px; grid-template-columns: minmax(0, 1fr); margin-top: 8px; }
  .split.both { grid-template-columns: 42% minmax(0, 1fr); }
  .detail { padding: 12px; }
  .both .detail { border-left: 1px solid var(--pf-hairline); }
  .pf-field { margin: 8px 0; }
  h2 { margin-bottom: 12px; }
</style>
