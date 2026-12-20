---
read_when: Changing responsive Flutter layouts
paths:
  - "packages/flutter_brand/**"
  - "starters/flutter/**"
---

# Flutter

- Keep the stateful subtree mounted when changing layout at a breakpoint. Enter a draft, cross the width and text-scale thresholds, and verify that the draft survives. Swapping a parent Row for a Column can discard state even when the child keeps its local key.
  _QA · 2026-12-18_ _Enforced:_ review

- Reverse an interrupted switch fill from the painted radius and origin. Changing the background and origin together can flash the entire row. Tap opposite ends before the first animation finishes and compare the frames immediately before and after the second tap.
  _QA · 2026-12-20_ _Enforced:_ review

- Check the painted button and its semantic target separately. Keep the focus outline and loading indicator relative to the painted surface. Check the 48 px minimum with `androidTapTargetGuideline` on both scales.
  _QA · 2026-12-20_ _Enforced:_ test

- Match the native constructor defaults when forwarding optional text input settings. An empty hint list allows autofill, while null disables it. Let the platform infer autocorrection unless the caller overrides it.
  _Enforced:_ test
