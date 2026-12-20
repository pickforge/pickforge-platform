// Same public links, order and reference names as the Flutter gallery.
export const items = [
  ["button", "Controls", "Buttons", "ForgeButton"],
  ["field", "Controls", "Text field", "ForgeField"],
  ["toggle", "Controls", "Toggle", "ForgeMarbleToggle"],
  ["selector", "Navigation", "Segmented selector", "ForgeMarbleSelector"],
  ["tabs", "Navigation", "Underline tabs", "ForgeUnderlineTabs"],
  ["panes", "Navigation", "Two panes", "ForgeTwoPane"],
  ["row", "Lists", "Row", "ForgeRow"],
  ["expandable", "Lists", "Expandable row", "ForgeExpandableRow"],
  ["model", "Lists", "Model row", "ForgeModelRow"],
  ["progress", "Feedback", "Progress", "ForgeProgress"],
  ["steps", "Feedback", "Step track", "ForgeStepTrack"],
  ["retry", "Feedback", "Retry", "ForgeRetry"],
  ["panel", "Decisions", "Panel", "ForgePanel"],
  ["decision", "Decisions", "Decision stage", "ForgeDecisionStage"],
  ["portrait", "Artwork", "Portrait", "ForgePortrait"],
  ["statue", "Artwork", "Living statue", "ForgeLivingStatue"],
  ["lasca", "Artwork", "Lasca", "ForgeLasca"],
] as const;

export type Component = (typeof items)[number][0];
export const scenarios = [
  ["normal", "Daily use"],
  ["setup", "First setup"],
  ["block", "Wi-Fi loss"],
  ["fail", "Failure"],
] as const;
export type Scenario = (typeof scenarios)[number][0];

export function route(search: string) {
  const query = new URLSearchParams(search);
  const scenario = query.get("scenario");
  return {
    section: scenario === "approved" ? 3 : scenario ? 1 : query.get("view") === "approved" ? 2 : 0,
    item: items.find(([key]) => key === query.get("component")) ?? items[0],
    scenario: scenarios.find(([key]) => key === scenario) ?? scenarios[0],
  };
}
