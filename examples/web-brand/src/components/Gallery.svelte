<script lang="ts">
  import { items, route, scenarios } from "../catalogue";
  import Segments from "./Segments.svelte";
  import Toggle from "./Toggle.svelte";
  import Choices from "./Choices.svelte";
  import Sample from "./Sample.svelte";
  import Download from "./Download.svelte";
  import Approved from "./Approved.svelte";
  import Examples from "./Examples.svelte";

  const groups = [...new Set(items.map(([, group]) => group))];
  const initial = route(location.search);
  let section = $state(initial.section);
  let item = $state.raw(initial.item);
  let scenario = $state.raw(initial.scenario);
  let replay = $state(0);
  let reduced = $state(false);
  let sidebar = $state<HTMLElement>();
  let preview = $state<HTMLElement>();

  function navigate(url: string, push = true) {
    if (push && url !== location.search) history.pushState(null, "", url);
    const next = route(url);
    section = next.section;
    if (section === 0) item = next.item;
    if (section === 1) scenario = next.scenario;
  }

  function changeSection(index: number) {
    navigate([`?component=${item[0]}`, `?scenario=${scenario[0]}`, "?view=approved", "?scenario=approved"][index]!);
  }

  $effect(() => {
    sidebar?.querySelector(`a[href="?component=${item[0]}"]`)?.scrollIntoView({ block: "nearest" });
    if (preview) preview.scrollTop = 0;
  });
</script>

<svelte:window onpopstate={() => navigate(location.search, false)} />
<svelte:head><title>{[item[2], scenario[1], "Approved", "Examples"][section]} · Pickforge Web</title></svelte:head>

{#snippet picker()}
  <nav aria-label="Components" bind:this={sidebar}>
    {#each groups as group}
      <h2 class="pf-eyebrow">{group}</h2>
      {#each items.filter((entry) => entry[1] === group) as [slug, , title]}
        <a href="?component={slug}" aria-current={slug === item[0] ? "page" : undefined}
          onclick={(event) => {
            if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
            event.preventDefault();
            navigate(`?component=${slug}`);
          }}>{title}</a>
      {/each}
    {/each}
  </nav>
  <label class="picker">
    All components
    <select value={item[0]} onchange={(e) => navigate(`?component=${e.currentTarget.value}`)}>
      {#each groups as group}
        <optgroup label={group}>
          {#each items.filter((entry) => entry[1] === group) as [slug, , title]}
            <option value={slug}>{title}</option>
          {/each}
        </optgroup>
      {/each}
    </select>
  </label>
{/snippet}

<main class:reduced>
  <header>
    <Segments label="Gallery" labels={["Components", "In testing", "Approved", "Examples"]}
      counts={[items.length]} selected={section} choose={changeSection} />
    <div class="tools">
      <Toggle label="Reduce motion" bind:checked={reduced} />
      <button class="pf-btn pf-btn--secondary" onclick={() => replay++}>Reset</button>
    </div>
  </header>

  {#if section === 0}
    <div class="catalogue">
      {@render picker()}
      <section bind:this={preview} class="preview" aria-labelledby="sample-heading">
        <div class="reference pf-mono">
          <span>{item[3]}</span>
          <span class="ruler">
            100 px
            <svg width="100" height="10" aria-hidden="true" fill="none" stroke="currentColor">
              <path d="M.5 0v9.5h99V0 M50.5 3v6" />
              <path d="M10.5 6v3 M20.5 6v3 M30.5 6v3 M40.5 6v3 M60.5 6v3 M70.5 6v3 M80.5 6v3 M90.5 6v3" />
            </svg>
          </span>
        </div>
        <h1 id="sample-heading" aria-live="polite">{item[2]}</h1>
        {#key item[0] + replay}
          <Sample slug={item[0]} {reduced} />
        {/key}
      </section>
    </div>
  {:else if section === 1}
    <section class="page">
      <p class="pf-eyebrow">Lalia</p>
      <h1>Simulated download</h1>
      <Choices labels={scenarios.map(([, name]) => name)} selected={scenarios.indexOf(scenario)}
        choose={(i) => navigate(`?scenario=${scenarios[i]![0]}`)} />
      {#key scenario[0] + replay}
        <Download scenario={scenario[0]} {reduced} />
      {/key}
    </section>
  {:else if section === 2}
    <section class="page">
      {#key replay}
        <Approved {reduced} />
      {/key}
    </section>
  {:else}
    {#key replay}
      <Examples {reduced} />
    {/key}
  {/if}
</main>
