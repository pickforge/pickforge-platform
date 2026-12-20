---
read_when: Changing responsive Flutter layouts
paths:
  - "packages/flutter_brand/**"
  - "starters/flutter/**"
---

# Flutter

- Keep the stateful subtree mounted when changing layout at a breakpoint. Enter a draft, cross the width and text-scale thresholds, and verify that the draft survives. Swapping a parent Row for a Column can discard state even when the child keeps its local key.
  _QA · 2026-12-18_ _Enforced:_ review
