# Flutter interaction gallery

From this directory, run `fvm flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357`.
Open [In testing](http://127.0.0.1:7357/?scenario=normal) and press Start. The example uses the local brand package. Timers simulate the download. No model or account is needed.

| Entry | Try |
| --- | --- |
| [Daily use](http://127.0.0.1:7357/?scenario=normal) | Press Cancel or Esc during progress. Start keeps focus. |
| [First setup](http://127.0.0.1:7357/?scenario=setup) | Confirm the download or dismiss the panel. |
| [Wi-Fi loss](http://127.0.0.1:7357/?scenario=block) | Continue at 50% or cancel. |
| [Failure](http://127.0.0.1:7357/?scenario=fail) | Retry after the simulated disconnect at 80%. |
| [Approved](http://127.0.0.1:7357/?scenario=approved) | Try the existing two-pane example with setup, pause, recovery and portraits. |

Reset restarts the selected example. Reduce motion keeps the same steps. Use the links above to share a starting point.
