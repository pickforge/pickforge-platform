# Flutter interaction gallery

From this directory, run `fvm flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357`.
Open the [component gallery](http://127.0.0.1:7357/). Use the sidebar or **All components** on small screens. Reset restores the current example. Reduce motion keeps its state.

Set browser zoom to 100% to compare galleries. The ruler spans 100 logical pixels with marks every 10 pixels.
The browser and display settings determine its physical size.

| Group | Live examples |
| --- | --- |
| Controls | [Buttons](http://127.0.0.1:7357/?component=button), [Text field](http://127.0.0.1:7357/?component=field), [Toggle](http://127.0.0.1:7357/?component=toggle) |
| Navigation | [Segmented selector](http://127.0.0.1:7357/?component=selector), [Underline tabs](http://127.0.0.1:7357/?component=tabs), [Two panes](http://127.0.0.1:7357/?component=panes) |
| Lists | [Row](http://127.0.0.1:7357/?component=row), [Expandable row](http://127.0.0.1:7357/?component=expandable), [Model row](http://127.0.0.1:7357/?component=model) |
| Feedback | [Progress](http://127.0.0.1:7357/?component=progress), [Step track](http://127.0.0.1:7357/?component=steps), [Retry](http://127.0.0.1:7357/?component=retry), [Ring](http://127.0.0.1:7357/?component=ring), [Notice](http://127.0.0.1:7357/?component=notice) |
| Decisions | [Panel](http://127.0.0.1:7357/?component=panel), [Sheet](http://127.0.0.1:7357/?component=sheet), [Decision stage](http://127.0.0.1:7357/?component=decision) |
| Artwork | [Portrait](http://127.0.0.1:7357/?component=portrait), [Living statue](http://127.0.0.1:7357/?component=statue), [Lasca](http://127.0.0.1:7357/?component=lasca) |

The portrait and statue use the [Calliope images](https://github.com/pickforge/branding-visual/tree/6a1b1f78161ec9b8e6fb75db146ade498c5565ce/assets/v3/busts/sm) bundled with this example. They work offline.

## Fennecs

Open the [Flutter character gallery](http://127.0.0.1:7357/?view=fennecs) to try all 13 characters and nine states. Reset restores Calíope at rest.
For native builds, run `fvm flutter run --dart-define=FENNECS=true`. Explicit component and scenario links still open their samples.

## Simulated download

Open [In testing](http://127.0.0.1:7357/?scenario=normal) and press Start. The example uses the local brand package. Timers simulate the download. No model or account is needed.

| Entry | Try |
| --- | --- |
| [Daily use](http://127.0.0.1:7357/?scenario=normal) | Press Cancel or Esc during progress. Start keeps focus. |
| [First setup](http://127.0.0.1:7357/?scenario=setup) | Confirm the download or dismiss the panel. |
| [Wi-Fi loss](http://127.0.0.1:7357/?scenario=block) | Continue at 50% or cancel. |
| [Failure](http://127.0.0.1:7357/?scenario=fail) | Retry after the simulated disconnect at 80%. |
| [Examples](http://127.0.0.1:7357/?scenario=approved) | Try the existing two-pane example with setup, pause, recovery and portraits. |

## Approved controls

Open [Controls](http://127.0.0.1:7357/?view=approved). Save keeps the name and notifications in memory. Cancel restores the last saved values. Downloads simulates a 466 MB transfer. Press Escape to cancel or Replay to start again.

Pass a `ForgeControlScale` to `ForgeButton.scale` and `ForgeField.scale` to opt in. Use the same scale for `ForgeSwitchRow` and `ForgeElasticSelector`. Set `underline: true` for tabs. `ForgeProgressRing` accepts a fraction from 0 to 1 and an optional center widget. At 1 it shows a check. Without a fraction it turns until the work ends.

For multi-field forms, `ForgeField` forwards `autofocus`, `textCapitalization`, `textInputAction` and `onSubmitted` to Flutter. Use `TextInputAction.next` to move to the next field and `TextInputAction.done` on the field that submits the form.

Use `ForgeSwitchRow.subtitle` for context and `leading` for a decorative icon. Both areas toggle the same switch. Keep separate actions outside the row.
