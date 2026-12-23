# {{PRODUCT_NAME}}

Astro and Svelte starter for a Pickforge web product. One action shows loading, a recoverable failure, Retry and success. The first attempt fails halfway on purpose.

| Field | Value |
| --- | --- |
| Name | {{PRODUCT_NAME}} |
| Slug | `{{PRODUCT_SLUG}}` |
| Symbol | {{SYMBOL}} |
| Portrait | {{PORTRAIT}} |
| Platforms | {{PLATFORMS}} |

```sh
bun install
bun run dev
bun run build
```

Styles come from `@pickforge/brand/global.css` and `@pickforge/brand/components.css`. The studio mark uses `createLascaPainter` from `@pickforge/brand/portrait`. Draw the {{PORTRAIT}} portrait with an app painter passed to the same `createPortraitController`. Reduced motion follows `prefers-reduced-motion`. Pin `@pickforge/brand` to an exact npm version (0.16.0 awaits npm publication; until published, pack `packages/brand` with `bun pm pack` in a temporary test copy rather than committing a local folder dependency). The canonical design guide is [CATALOGUE.md](https://github.com/pickforge/pickforge-platform/blob/main/design/CATALOGUE.md).

Release builds and signing run in CI on a `v*` tag, and releases stay drafts until a person publishes them. Draft release notes in `docs/releases/UNRELEASED.md`. When the product ships an installer, the copy on pickforge.dev must match `scripts/install.sh`. Studio tooling discovers installed products, so do not register {{PRODUCT_SLUG}} by hand anywhere. Keep local data in `~/.pickforge/{{PRODUCT_SLUG}}/` or the OS standard directories.
