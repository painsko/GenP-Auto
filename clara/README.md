# GenP-Auto UI (Tauri 2) redesign

This is the new GenP-Auto frontend. The AutoIt engine stays responsible for
all binary patching, downloads, installers, migration and state; the UI only
renders state and drives the engine through the `-clara-*` CLI modes.
The frontend was developed on `clara-redesign` and is merged into `main` for
v4.2.2.5. It is built separately with Cargo and is not part of the release ZIP.

The product name is **GenP-Auto**. The old working name of this frontend is
not shown in the app.

Design document: [docs/UI_REDESIGN_PLAN.md](../docs/UI_REDESIGN_PLAN.md).

## Run in development

```powershell
cd clara\src-tauri
cargo run
```

The Rust host finds the engine in this order:

1. `GENP_ENGINE` environment variable (absolute path to the engine EXE),
2. `GenP-Auto.exe` next to the UI executable or in `engine\`,
3. `clara\src-tauri\engine\GenP-Auto.exe`,
4. development fallbacks in this workspace (`GenP-Auto\GenP-Auto.exe` and the
   `work\GenP-clitest` test build).

For a stable run, copy `GenP-Auto.exe` and `config.ini` from the main checkout
into `clara\src-tauri\engine\` (the folder is git-ignored) or set:

```powershell
$env:GENP_ENGINE = 'F:\Projekte\Apps\AfterEffectsTry\GenP-Auto\GenP-Auto.exe'
cargo run
```

The engine CLI modes (`-clara-scan`, `-clara-patch`, `-clara-install`,
`-clara-popup`, engine logs, `-tab <name>` for classic-window routing and
`-nosplash`) are included in `main` since v4.2.2.5.

## What is in this slice

- **Home:** one status InfoBar with an animated progress ring, summary
  counters, app cards with per-app progress bars, and a single primary action
  (Patch now / Check again / Install an app). Scan results are cached so Home
  paints immediately on the next start and refreshes in the background.
- **Install:** live Adobe app list, version/language selection, and a step
  tracker for Download → Installer data → Install → Migrate → Patch → Done,
  driven by the headless install status JSON. The flow is a small wizard:
  Choose app → Install → Done, with an overall progress bar, numbered
  sub-steps, a clear success/failure state, Try again and Open full window
  actions on failure.
- **Options:** Windows-style toggle rows for the supported `config.ini`
  options (scan, patch, update/pop-up cleanup settings). Changes save
  immediately to the engine's `config.ini`. The Appearance group switches the
  UI between System, Light and Dark; that preference is stored in the app's
  local settings, not in `config.ini`.
- **Pop-up fixes:** Hosts, WinTrust, Proxy, Firewall and AGS cards, each with an
  in-app detail panel. The panels show live state and run the main fix actions
  directly (hosts update/remove/restore, WinTrust on/off, proxy setup/start/
  stop/remove, firewall create/enable/disable/remove, AGS remove/dummy/restore)
  through the engine's `-clara-popup` CLI. Advanced options (manual hosts
  editing and schedules, individual WinTrust apps and trust path, proxy
  targeting and log, per-app firewall selection) stay in the full tool.
  Windows shows an elevation prompt when an action changes the system.
- **Help:** a Support screen with a quick start, short answers for install
  failures, engine detection, statuses and requirements, plus buttons for the
  GenP Wiki & guides (also in the Help header), Source / issues and Stoat
  updates. A Credits card names Pyno (leg1tfx), Uncia, MP79/MP7909,
  TheMythologist and the upstream contributors, and the GenP/CGP communities.
  The links open in the default browser through the `open_external` Tauri
  command.
- **Log:** reads the headless engine log files (`<out>.log`) and shows the
  last scan/patch/install activity.
- **Look:** Windows 11 Fluent light and dark looks with Mica-inspired tinted
  surfaces, Fluent icons, status colours and entry/status animations. The
  selected theme is applied before the first paint and also updates the window
  title bar.
- **Quiet engine calls:** scan, patch, install and pop-up helper launches run
  the engine hidden in CLI mode and no longer show the classic splash window.
  The classic window opened from the redesign is started with `-nosplash` too.
- **Open full window:** the classic GenP-Auto window remains available from
  the sidebar and from each advanced card.

## Limits of this slice

- Patch and install write into `Program Files\Adobe` and therefore need an
  elevated engine. The current preview does not embed an administrator manifest
  in the UI shell; run it as administrator (or approve the engine's UAC prompt)
  for write operations. Bundling the engine as a sidecar and a single startup
  elevation are the next redesign steps.
- The AutoIt scan takes roughly 30–40 seconds on a full machine. The UI shows
  progress and cached results; the future Rust engine port will remove the
  delay.
- Pop-up fix actions require the engine to run with administrator rights; the
  Tauri bridge starts them with a UAC prompt. Individual-app selection and
  other advanced options still open the classic tab.

## Structure

| Path | Purpose |
|---|---|
| `ui/index.html` | Home / Install / Options / Pop-up fixes / Help / Log |
| `ui/styles.css` | Windows 11 Fluent surfaces and motion |
| `ui/app.js` | state, polling, demo backend for browser previews |
| `src-tauri/src/main.rs` | Tauri commands, engine bridge, options/log helpers |
| `src-tauri/tauri.conf.json` | Tauri 2 configuration |
| `src-tauri/capabilities/default.json` | minimum permissions |
