<script lang="ts">
  import { tick } from "svelte";
  import Artwork from "./Artwork.svelte";
  import Choices from "./Choices.svelte";

  let { reduced }: { reduced: boolean } = $props();
  let stage = $state(0);
  let answer = $state("");
  let decision = $state<HTMLDivElement>();

  async function respond(value: string) {
    answer = value;
    await tick();
    decision?.querySelector("button")?.focus();
  }
</script>

<div class="stack">
  <Choices labels={["Card", "Full stage"]} selected={stage} choose={(i) => { stage = i; answer = ""; }} />
  <div class="stack" bind:this={decision}>
    {#if answer}
      <div class="stage"><p class="centered" role="status">{answer}</p></div>
      <button class="pf-btn pf-btn--primary" onclick={() => respond("")}>Replay</button>
    {:else}
      <article class:full={stage === 1}>
        <Artwork pose="needs-you" {reduced} size={stage ? 125 : 90} />
        <div class="content">
          <div class="counter">
            {#if stage}<strong>30 seconds left</strong>{:else}<h2>Draft</h2>{/if}
            <span>1 of 2</span>
          </div>
          {#if stage}<h2>Draft</h2>{/if}
          <p>Keep the changes to this draft?</p>
          {#if stage}<p>Title and summary</p>{/if}
          <div class="choices">
            <button class="pf-btn pf-btn--primary" onclick={() => respond("Kept")}>Keep</button>
            <button class="pf-btn pf-btn--secondary" onclick={() => respond("Deferred")}>Later</button>
          </div>
        </div>
      </article>
    {/if}
  </div>
</div>

<style>
  div.stack { container-type: inline-size; }
  article {
    display: grid;
    grid-template-columns: auto minmax(0, 1fr);
    align-items: start;
    gap: 12px;
    padding: 18px;
    border-radius: var(--pf-radius-card);
    background: var(--pf-surface-1);
    animation: pf-rise var(--pf-dur-state) var(--pf-ease-forge);
  }
  .content { display: grid; gap: 8px; }
  .counter { display: flex; justify-content: space-between; align-items: center; gap: 8px; flex-wrap: wrap; }
  .counter h2 { font: 500 22px var(--pf-font-sans); }
  .counter span { font-size: 13px; }
  article:not(.full) .counter span::before {
    content: ""; display: inline-block; width: 6px; height: 6px;
    border-radius: 50%; background: var(--pf-ember); margin: 0 4px 2px 0;
  }
  article:not(.full) .pf-btn--secondary { background: transparent; color: var(--pf-text-body); }
  .full {
    min-height: 440px;
    grid-template-columns: minmax(0, 644px);
    place-content: center;
    background: linear-gradient(var(--pf-ember), var(--pf-ember)) top left / 50% 2px no-repeat var(--pf-surface-3);
    border-radius: 0;
  }
  .full strong { color: var(--pf-ember); }
  .full .choices { display: grid; }
  .full button { min-height: 44px; }
  @container (width < 340px) {
    article { grid-template-columns: minmax(0, 1fr); }
    .choices { display: grid; }
  }
</style>
