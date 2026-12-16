import { defineConfig } from "astro/config";
import svelte from "@astrojs/svelte";

export default defineConfig({
  output: "static",
  devToolbar: { enabled: false },
  integrations: [svelte()],
});
