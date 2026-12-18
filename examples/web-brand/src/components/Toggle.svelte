<script lang="ts">
  let { label, checked = $bindable(false), disabled = false }:
    {label: string; checked?: boolean; disabled?: boolean} = $props();
</script>

<label class="switch">
  {label}
  <input type="checkbox" role="switch" bind:checked {disabled} />
</label>

<style>
  .switch {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
    min-height: 48px;
    cursor: pointer;
  }
  input {
    appearance: none;
    cursor: inherit;
    margin: 0;
    width: 52px;
    padding: 4px;
    border-radius: var(--pf-radius-pill);
    background: var(--pf-surface-2);
    transition: background-color var(--pf-dur-state) var(--pf-ease-forge);
  }
  input::before {
    content: "";
    display: block;
    background: var(--pf-marble);
    width: 24px;
    height: 24px;
    border-radius: 50%;
    transition: transform var(--pf-dur-panel) var(--pf-ease-forge), background-color var(--pf-dur-state);
  }
  input:checked { background: var(--pf-marble); }
  input:checked::before { transform: translateX(20px); background: var(--pf-on-marble); }
  .switch:has(:disabled) { opacity: .42; cursor: not-allowed; }
</style>
