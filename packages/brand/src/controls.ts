/** Roving focus for an equal-width radio group or horizontal tab list. */
export function selectionIndex(key: string, index: number, count: number, tabs = false) {
  if (count < 1) return undefined;
  switch (key) {
    case "Home": return 0;
    case "End": return count - 1;
    case "ArrowLeft": return (index + count - 1) % count;
    case "ArrowRight": return (index + 1) % count;
    case "ArrowUp": return tabs ? undefined : (index + count - 1) % count;
    case "ArrowDown": return tabs ? undefined : (index + 1) % count;
    default: return undefined;
  }
}

/** Set the origin before changing aria-checked. Keyboard clicks start in the center. */
export function switchOrigin(event: MouseEvent) {
  const row = event.currentTarget;
  if (!(row instanceof HTMLElement)) return;
  const bounds = row.getBoundingClientRect();
  row.style.setProperty("--pf-wave-x", event.detail ? `${event.clientX - bounds.left}px` : "50%");
  row.style.setProperty("--pf-wave-y", event.detail ? `${event.clientY - bounds.top}px` : "50%");
}
