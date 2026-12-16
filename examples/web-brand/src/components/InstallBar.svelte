<script lang="ts">
  const platforms = [
    { id: "macos", label: "macOS", command: "curl -fsSL https://pickforge.dev/lalia/install.sh | sh" },
    { id: "linux", label: "Linux", command: "curl -fsSL https://pickforge.dev/lalia/install.sh | sh" },
    { id: "windows", label: "Windows", command: "irm https://pickforge.dev/lalia/install.ps1 | iex" },
  ];
  const COPY_FEEDBACK_MS = 1400;

  let selected = $state(0);
  let copyState = $state<"idle" | "copied" | "failed">("idle");
  let status = $state("");
  let resetTimer: ReturnType<typeof setTimeout> | undefined;
  const options: HTMLButtonElement[] = [];

  function choose(index: number, focus = false) {
    selected = (index + platforms.length) % platforms.length;
    copyState = "idle";
    if (focus) options[selected]?.focus();
  }

  function onKey(event: KeyboardEvent) {
    const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
    if (step === undefined) return;
    event.preventDefault();
    choose(selected + step, true);
  }

  async function copy() {
    clearTimeout(resetTimer);
    try {
      await navigator.clipboard.writeText(platforms[selected]!.command);
      copyState = "copied";
      status = "Install command copied.";
    } catch {
      copyState = "failed";
      status = "Copy failed. Select the command and copy it yourself.";
    }
    resetTimer = setTimeout(() => (copyState = "idle"), COPY_FEEDBACK_MS);
  }
</script>

<div
  class="pf-selector"
  role="radiogroup"
  aria-label="Platform"
  tabindex="-1"
  style:--pf-selector-count={platforms.length}
  style:--pf-selector-index={selected}
  onkeydown={onKey}
>
  <span class="pf-selector-indicator" aria-hidden="true"></span>
  {#each platforms as platform, index (platform.id)}
    <button
      bind:this={options[index]}
      class="pf-selector-option"
      type="button"
      role="radio"
      aria-checked={index === selected}
      tabindex={index === selected ? 0 : -1}
      onclick={() => choose(index)}>{platform.label}</button
    >
  {/each}
</div>

<div class="pf-command">
  <code class="pf-command-text">{platforms[selected]!.command}</code>
  <button class="pf-btn pf-btn--primary pf-command-copy" type="button" data-state={copyState} onclick={copy}>
    {copyState === "copied" ? "Copied" : "Copy"}
  </button>
</div>
<p class="sr-only" role="status" aria-live="polite">{status}</p>

<style>
  .pf-selector {
    justify-self: start;
  }
  .sr-only {
    position: absolute;
    width: 1px;
    height: 1px;
    overflow: hidden;
    clip-path: inset(50%);
    white-space: nowrap;
  }
</style>
