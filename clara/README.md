# GenP-Auto UI (Tauri 2) — redesign branch

This is the new GenP-Auto frontend. The AutoIt engine stays responsible for
all binary patching, downloads, installers, migration and state; the UI only
renders state and drives the engine through the `-clara-*` CLI modes.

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
4. development fallbacks in the sibling `AfterEffectsTry-main` worktree.

For a stable run, copy `GenP-Auto.exe` and `config.ini` from the main checkout
into `clara\src-tauri\engine\` (the folder is git-ignored) or set:

```powershell
$env:GENP_ENGINE = 'F:\Projekte\Apps\AfterEffectsTry-main\GenP-Auto\GenP-Auto.exe'
cargo run
```

The engine CLI needs the modes from main commit `c493b46` or newer:
`-clara-scan`, `-clara-patch`, `-clara-install`, engine logs, and
`-tab <name>` for classic-window routing.

## What is in this slice

- **Home:** one status InfoBar with an animated progress ring, summary
  counters, app cards with per-app progress bars, and a single primary action
  (Patch now / Check again / Install an app). Scan results are cached so Home
  paints immediately on the next start and refreshes in the background.
- **Install:** live Adobe app list, version/language selection, and a step
  tracker for Download → Installer data → Install → Migrate → Patch → Done,
  driven by the headless install status JSON.
- **Options:** Windows-style toggle rows for the supported `config.ini`
  options (scan, patch, update/pop-up cleanup settings). Changes save
  immediately to the engine's `config.ini`.
- **Popup fixes:** Hosts, WinTrust, Proxy, Firewall and AGS cards. Each opens
  the full GenP-Auto window on the matching tab while dedicated engine actions
  are ported.
- **Log:** reads the headless engine log files (`<out>.log`) and shows the
  last scan/patch/install activity.
- **Look:** Windows 11 Fluent light look with Mica-inspired tinted surfaces,
  Fluent icons, status colours and entry/status animations.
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
- Popup-fix tools currently open the classic tab; they are visible and usable,
  but not yet reimplemented as native Tauri actions.

## Structure

| Path | Purpose |
|---|---|
| `ui/index.html` | Home / Install / Options / Popup fixes / Log |
| `ui/styles.css` | Windows 11 Fluent surfaces and motion |
| `ui/app.js` | state, polling, demo backend for browser previews |
| `src-tauri/src/main.rs` | Tauri commands, engine bridge, options/log helpers |
| `src-tauri/tauri.conf.json` | Tauri 2 configuration |
| `src-tauri/capabilities/default.json` | minimum permissions |
