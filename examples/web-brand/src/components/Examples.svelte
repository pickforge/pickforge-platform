<script lang="ts">
  import { PORTRAIT_STATES } from "@pickforge/brand/portrait";
  import Panes from "./Panes.svelte";
  import Download from "./Download.svelte";
  import Artwork from "./Artwork.svelte";
  import Lasca from "./Lasca.svelte";
  import InstallBar from "./InstallBar.svelte";
  import ModelRow from "./ModelRow.svelte";

  let { reduced }: { reduced: boolean } = $props();
</script>

<section class="page">
  <Panes>
    {#snippet models(revealModels)}
      <h2>Models</h2>
      <Download {reduced} {revealModels} />
      <div class="choices">
        <Lasca {reduced} size={72} />
        {#each PORTRAIT_STATES as pose}
          <div class="pose">
            <Artwork {pose} {reduced} size={64} />
            <span>{pose.replace("-", " ")}</span>
          </div>
        {/each}
      </div>
    {/snippet}
  </Panes>
  <details>
    <summary>Web examples</summary>
    <div class="stack">
      <h2>Install Lalia</h2>
      <InstallBar />
      <h2>Models</h2>
      <ModelRow />
      <div class="choices"><Lasca {reduced} /> Pickforge Studio</div>
    </div>
  </details>
</section>

<style>
  details { margin-top: 32px; border-top: 1px solid var(--pf-hairline); }
  summary { cursor: pointer; padding-block: 16px; }
  .pose { display: grid; gap: 8px; text-align: center; font-size: 12px; }
  .stack { max-width: 720px; }
  .choices { margin-top: 16px; gap: 16px; }
</style>
