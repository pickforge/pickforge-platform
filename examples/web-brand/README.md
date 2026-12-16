# Web brand example

A small Astro page with Svelte islands that consumes `@pickforge/brand`. It shows `tokens.css`, `components.css`, the sliding install selector with a copyable command, the Lalia Small model row, and an animated Lasca from `@pickforge/brand/portrait`.

Build the brand package first, because the portrait entry ships from `dist/`.

```sh
bun run --cwd ../../packages/brand build
bun install
bun run build
```

Run `bun run dev` to try it. The download is simulated. Turn on "Drop the connection" to see the recoverable failure and its Retry action in the same row.
