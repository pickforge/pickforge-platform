<script lang="ts">
  import Artwork from "./Artwork.svelte";

  let { title, confirm, answer, portrait = false, reduced }: {
    title: string;
    confirm: string;
    answer: (accept: boolean) => void;
    portrait?: boolean;
    reduced: boolean;
  } = $props();
  const id = $props.id();
  let panel: HTMLDialogElement;
  export function open() {
    panel.returnValue = "";
    panel.showModal();
  }
</script>

<dialog class="pf-panel" closedby="any" bind:this={panel} aria-labelledby={id}
  onclose={() => answer(panel.returnValue === "yes")}>
  <form method="dialog" class="stack">
    {#if portrait}<Artwork pose="needs-you" size={90} {reduced} />{/if}
    <h2 id={id}>{title}</h2>
    <div class="choices">
      <button class="pf-btn pf-btn--secondary" value="no">Cancel</button>
      <button class="pf-btn pf-btn--primary approval" value="yes">{confirm}</button>
    </div>
  </form>
</dialog>

<style>
  dialog {
    border: 0;
    padding: 24px;
    text-align: center;
    max-width: min(460px, 100% - 36px);
    transition-property: transform, opacity, visibility, overlay, display;
    transition-duration: var(--pf-dur-panel);
    transition-behavior: allow-discrete;
  }
  dialog::backdrop { background: var(--color-scrim); }
  @starting-style {
    dialog[open] { opacity: 0; transform: translateY(16px); }
  }
  .choices { justify-content: center; }
</style>
