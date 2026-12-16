Shared `@pickforge/*` packages and platform Supabase migrations and Edge Functions belong here. No app UI.

Plain vitest excludes `*.contract.test.ts` deliberately. Database contracts run through `bun run test:supabase` against local Postgres, with `PICKFORGE_ALLOW_LOCAL_DB_TESTS=1`. Do not point them at production. Coverage thresholds in `vitest.config.ts` cannot be lowered without asking.

Package versions are independent. The publish workflow skips versions already on npm; bump changed packages and affected internal dependency ranges. App release guidance is in `RELEASING.md`.

Design system reuse rule: before you change a shared style, component, icon, portrait or animation, check the versioned studio guide and catalogue in pickforge/branding-visual: [`CATALOGUE.md`](https://github.com/pickforge/branding-visual/blob/main/CATALOGUE.md), [`DESIGN-TOKENS.md`](https://github.com/pickforge/branding-visual/blob/main/DESIGN-TOKENS.md), [`COMPONENTS.md`](https://github.com/pickforge/branding-visual/blob/main/COMPONENTS.md), [`MOTION-AND-INTERACTION.md`](https://github.com/pickforge/branding-visual/blob/main/MOTION-AND-INTERACTION.md) and [`tokens/design-tokens.v3.json`](https://github.com/pickforge/branding-visual/blob/main/tokens/design-tokens.v3.json). `@pickforge/brand` is the shared web package. Reuse its tokens, `components.css`, `chrome.css` and `portrait` controller instead of copying values or writing local duplicates. When a shareable variant is missing, add it to `@pickforge/brand` and document it in the branding-visual catalogue. Keep product logic in each app, document intentional visual exceptions in the PR, and check for reuse during review. `packages/brand/tokens/design-tokens.v3.json` is the pinned snapshot; never read tokens from a sibling checkout. Keep the design minimal.

In `packages/tauri-updater`, stateful DOM nodes such as the dialog and live regions must survive re-renders. Replacing `innerHTML` on a state tick replays `showModal` and breaks assistive-tech announcements.

Shipped skills must not combine a pre-approved `allowed-tools: Bash(...)` rule with a model-supplied command argument. Permission matching does not split on `$(...)`; that combination permits shell injection. Keep the skill human-invocable or remove the pre-approval.

Before you change code or review a change, read `.agents/lessons/core.md` and follow its routing. Capture verified lessons after review and again after merge.
