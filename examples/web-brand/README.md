# Web interaction gallery

Build the local brand package before installing this example. Bun copies the compiled portrait controller from its `dist` directory.
Run these commands from the repository root.

```sh
bun install --frozen-lockfile
bun run --cwd packages/brand build
cd examples/web-brand
bun install --frozen-lockfile
bun run build
bun run preview --host 127.0.0.1 --port 7358
```

Open [Components](http://127.0.0.1:7358/). Use the sidebar or All components on narrow screens.
Reset restores the current sample. Reduce motion preserves the sample state. The gallery also honors the system motion setting.
Use the arrow keys to change a segment. Browser Back and Forward restore the selected sample.

Set browser zoom to 100% to compare galleries. The ruler spans 100 logical pixels with marks every 10 pixels.
The browser and display settings determine its physical size.

| Group | Live examples |
| --- | --- |
| Controls | [Buttons](http://127.0.0.1:7358/?component=button), [Text field](http://127.0.0.1:7358/?component=field), [Toggle](http://127.0.0.1:7358/?component=toggle) |
| Navigation | [Segmented selector](http://127.0.0.1:7358/?component=selector), [Underline tabs](http://127.0.0.1:7358/?component=tabs), [Two panes](http://127.0.0.1:7358/?component=panes) |
| Lists | [Row](http://127.0.0.1:7358/?component=row), [Expandable row](http://127.0.0.1:7358/?component=expandable), [Model row](http://127.0.0.1:7358/?component=model) |
| Feedback | [Progress](http://127.0.0.1:7358/?component=progress), [Step track](http://127.0.0.1:7358/?component=steps), [Retry](http://127.0.0.1:7358/?component=retry) |
| Decisions | [Panel](http://127.0.0.1:7358/?component=panel), [Decision stage](http://127.0.0.1:7358/?component=decision) |
| Artwork | [Portrait](http://127.0.0.1:7358/?component=portrait), [Living statue](http://127.0.0.1:7358/?component=statue), [Lasca](http://127.0.0.1:7358/?component=lasca) |

The example uses `@pickforge/brand` for fonts, tokens, control styles and portrait animation.
Local Svelte samples compose the controls and layouts that have no shared Web equivalent yet.
The Forge names identify the [Flutter references](../../packages/flutter_brand/example/README.md).
Both galleries use the same [Calliope images](../../packages/flutter_brand/example/assets) and Didot font.
Living statue uses a CSS pose and light treatment on Web.

## Simulated download

Open [In testing](http://127.0.0.1:7358/?scenario=normal) and press Start.
Timers simulate the download. The examples keep drafts and progress in memory.

| Entry | Try |
| --- | --- |
| [Daily use](http://127.0.0.1:7358/?scenario=normal) | Press Cancel or Esc during progress. Start keeps focus. |
| [First setup](http://127.0.0.1:7358/?scenario=setup) | Confirm the download or dismiss the panel. |
| [Wi-Fi loss](http://127.0.0.1:7358/?scenario=block) | Continue at 50% or cancel. |
| [Failure](http://127.0.0.1:7358/?scenario=fail) | Retry after the simulated disconnect at 80%. |

[Examples](http://127.0.0.1:7358/?scenario=approved) retains the original link for the complete Lalia journey.
Try setup, pause, Wi-Fi loss and recovery alongside two conversation drafts.
Expand Web examples for the install command and the manual Drop the connection switch.
Copy places a command on the clipboard. The gallery never runs it.

[Approved](http://127.0.0.1:7358/?view=approved) shows Controls. Switch density, save a name, undo edits with Cancel, or replay a 466 MB simulated download.
