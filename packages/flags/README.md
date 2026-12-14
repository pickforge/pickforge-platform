# @pickforge/flags

UI-free feature-flag registry for release gating in Pickforge apps.

## Usage

```ts
import { createFlags } from "@pickforge/flags";

const flags = createFlags({
  billing: {
    description: "Gate billing entry points",
  },
  sync: {
    description: "Gate settings sync",
    default: true,
  },
});

flags.isEnabled("billing");
```

## Behavior

- Flags are default-off release gates enabled by shipping an updated `default`.
- Remote configuration and percentage rollouts are not supported.
- Settings and debug UI for flags remain in each app repo.
