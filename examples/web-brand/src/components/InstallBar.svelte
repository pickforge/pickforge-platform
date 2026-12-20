<script lang="ts">
  import { onDestroy } from "svelte";
  import Segments from "./Segments.svelte";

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
  onDestroy(() => clearTimeout(resetTimer));

  function choose(index: number) {
    selected = index;
    copyState = "idle";
    status = "";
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

<Segments label="Platform" labels={platforms.map((platform) => platform.label)} {selected} {choose} />

<div class="pf-command">
  <code class="pf-command-text">{platforms[selected]!.command}</code>
  <button class="pf-btn pf-btn--primary pf-command-copy" type="button" data-state={copyState} onclick={copy}>
    {copyState === "copied" ? "Copied" : copyState === "failed" ? "Copy failed" : "Copy"}
  </button>
</div>
<p class="sr-only" role="status" aria-live="polite">{status}</p>

<style>
  .sr-only {
    position: absolute;
    width: 1px;
    height: 1px;
    overflow: hidden;
    clip-path: inset(50%);
    white-space: nowrap;
  }
</style>
