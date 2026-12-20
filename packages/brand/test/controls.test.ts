// @vitest-environment happy-dom
import { describe, expect, it } from "vitest";
import { selectionIndex, switchOrigin } from "../src/controls";

describe("selectionIndex", () => {
  it("wraps radio navigation and leaves activation to the browser", () => {
    for (const key of ["ArrowLeft", "ArrowUp"]) expect(selectionIndex(key, 0, 3)).toBe(2);
    for (const key of ["ArrowRight", "ArrowDown"]) expect(selectionIndex(key, 2, 3)).toBe(0);
    expect(selectionIndex("Home", 1, 3)).toBe(0);
    expect(selectionIndex("End", 1, 3)).toBe(2);
    expect(selectionIndex("Enter", 1, 3)).toBeUndefined();
    expect(selectionIndex("ArrowRight", 0, 0)).toBeUndefined();
  });

  it("keeps vertical scrolling on horizontal tabs", () => {
    expect(selectionIndex("ArrowUp", 1, 3, true)).toBeUndefined();
    expect(selectionIndex("ArrowDown", 1, 3, true)).toBeUndefined();
    expect(selectionIndex("ArrowRight", 1, 3, true)).toBe(2);
  });
});

it("uses row coordinates, then resets the switch wave for keyboard activation", () => {
  const row = document.createElement("button");
  row.getBoundingClientRect = () => new DOMRect(40, 20, 320, 48);
  row.onclick = switchOrigin;
  row.dispatchEvent(new MouseEvent("click", { detail: 1, clientX: 96, clientY: 52 }));
  expect(row.style.getPropertyValue("--pf-wave-x")).toBe("56px");
  expect(row.style.getPropertyValue("--pf-wave-y")).toBe("32px");
  row.click();
  expect(row.style.getPropertyValue("--pf-wave-x")).toBe("50%");
  expect(row.style.getPropertyValue("--pf-wave-y")).toBe("50%");
});
