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
    flex: none;
    width: 44px;
    padding: 3px;
    margin-inline: 2px;
    border-radius: var(--pf-radius-pill);
    background: var(--pf-group);
    transition: background-color var(--pf-dur-press) var(--pf-ease-forge);
  }
  input::before {
    content: "";
    display: block;
    background: var(--pf-text-low);
    width: 20px;
    height: 20px;
    border-radius: 50%;
    transition: transform var(--pf-dur-press) var(--pf-ease-forge), background-color var(--pf-dur-press);
  }
  input:checked { background: var(--pf-marble); }
  input:checked::before { transform: translateX(18px); background: var(--pf-surface); }
  .switch:has(:disabled) { opacity: .42; cursor: not-allowed; }
</style>
