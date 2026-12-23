Shared `@pickforge/*` packages and platform Supabase migrations and Edge Functions belong here. No app UI.

Plain vitest excludes `*.contract.test.ts` deliberately. Database contracts run through `bun run test:supabase` against local Postgres, with `PICKFORGE_ALLOW_LOCAL_DB_TESTS=1`. Do not point them at production. Coverage thresholds in `vitest.config.ts` cannot be lowered without asking.

Package versions are independent. The publish workflow skips versions already on npm; bump changed packages and affected internal dependency ranges. App release guidance is in `RELEASING.md`.

Design system reuse rule: this repository owns the studio tokens and catalogue. Before you change a shared style, component, icon, portrait or animation, check [`design/CATALOGUE.md`](design/CATALOGUE.md), [`DESIGN-TOKENS.md`](design/DESIGN-TOKENS.md), [`COMPONENTS.md`](design/COMPONENTS.md) and [`MOTION-AND-INTERACTION.md`](design/MOTION-AND-INTERACTION.md). `packages/brand/tokens/design-tokens.v3.json` is the only token source. After you edit it, follow [`design/README.md`](design/README.md) and update every package in the same PR. `@pickforge/brand` is the shared web package. Reuse its tokens, `components.css`, `chrome.css` and `portrait` controller instead of copying values or writing local duplicates. When a shareable variant is missing, add it to the package and document it in the catalogue. Keep product logic in each app, document intentional visual exceptions in the PR, and check for reuse during review. Keep the design minimal. `design/` is public: leave out private projects and unreleased plans.

In `packages/tauri-updater`, stateful DOM nodes such as the dialog and live regions must survive re-renders. Replacing `innerHTML` on a state tick replays `showModal` and breaks assistive-tech announcements.

Shipped skills must not combine a pre-approved `allowed-tools: Bash(...)` rule with a model-supplied command argument. Permission matching does not split on `$(...)`; that combination permits shell injection. Keep the skill human-invocable or remove the pre-approval.

Before you change code or review a change, read `.agents/lessons/core.md` and follow its routing. Capture verified lessons after review and again after merge.
