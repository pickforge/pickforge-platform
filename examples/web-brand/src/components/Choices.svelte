<script lang="ts">
  let { labels, selected, choose }: {
    labels: readonly string[];
    selected: number;
    choose: (index: number) => void;
  } = $props();
</script>

<div class="choices">
  {#each labels as label, i}
    <button class="pf-btn" class:pf-btn--primary={selected === i}
      class:pf-btn--secondary={selected !== i} aria-pressed={selected === i}
      onclick={() => choose(i)}>{label}</button>
  {/each}
</div>
