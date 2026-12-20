<script lang="ts">
  import { flushSync } from "svelte";
  import type { Scenario } from "../catalogue";
  import Model, { type Phase } from "./Model.svelte";
  import Panel from "./Panel.svelte";

  let { scenario, reduced, revealModels }: { scenario?: Scenario; reduced: boolean; revealModels?: () => void } = $props();
  let phase = $state<Phase>("available");
  let step = $state(0);
  let model: Model;
  let setup: Panel;
  let wifi: Panel;
  const full = $derived(!scenario);
  const label = $derived(full ? undefined : {
    available: "Start", loading: "Cancel", selected: "Done",
    interrupted: "Resume", failed: "Retry", disabled: "Locked",
  }[phase]);

  function start() {
    phase = "loading";
    model.focus();
  }

  function cancel() {
    phase = "available";
    step = 0;
    model.focus();
  }

  function act() {
    if (phase === "available" && (full || scenario === "setup")) {
      setup.open();
    } else if (phase === "loading") {
      if (full) phase = "interrupted";
      else cancel();
    } else start();
  }

  function answerWifi(accept: boolean) {
    if (accept) start();
    else if (!full) cancel();
    else {
      step = 9;
      model.focus();
    }
  }

  $effect(() => {
    if (phase !== "loading") return;
    const timer = setInterval(() => {
      step++;
      if (step === 10 && (full || scenario === "block")) {
        phase = "interrupted";
        if (revealModels) flushSync(revealModels);
        wifi.open();
      } else if (step === 16 && (full || scenario === "fail")) {
        phase = "failed";
      } else if (step >= 20) phase = "selected";
    }, 250);
    return () => clearInterval(timer);
  });
</script>

<svelte:window onkeydown={(e) => {
  if (e.key === "Escape" && phase === "loading") act();
}} />

<div class="models">
  <p role="status" class="pf-mono">
    {#if phase === "available"}{full || scenario === "setup" ? "No models installed" : "Ready"}
    {:else if phase === "loading"}Downloading {step * 5}%
    {:else if phase === "selected"}Installed
    {:else}Paused at {step * 5}%{/if}
  </p>
  <Model bind:this={model} title="Lalia Small" {phase} progress={step / 20} action={act} {label} error="Connection lost" />
  <Model title="Lalia Large" phase="disabled" label={full ? undefined : "Locked"} />
</div>

<Panel bind:this={setup} {reduced} portrait title="Download Lalia Small?" confirm="Download"
  answer={(accept) => accept ? start() : cancel()} />
<Panel bind:this={wifi} {reduced} portrait title="Wi-Fi disconnected. Continue on mobile data?"
  confirm="Continue" answer={answerWifi} />

<style>
  .models { margin-top: 24px; }
  .pf-mono { margin-bottom: 4px; }
</style>
