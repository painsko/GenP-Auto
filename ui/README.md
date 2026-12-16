# GenP-Auto UI (Tauri 2) redesign

This is the new GenP-Auto frontend. The AutoIt engine stays responsible for
all binary patching, downloads, installers, migration and state; the UI only
renders state and drives the engine through the `-ui-*` CLI modes.
The frontend was developed on a separate Tauri redesign branch and is merged
into `main` for v4.2.2.5. Since v4.2.2.6 it is the **default UI** and ships as `GenP-Auto.exe`
next to the AutoIt engine `GenP-Auto-engine.exe`; since v4.2.2.7 both are
installed by the Windows installer.

The product name is **GenP-Auto**.

Source layout:

- `web/` - plain HTML/CSS/JS (ES modules under `web/js/`: `state.js`, `api.js`,
  `demo.js`, `ui.js`, `events.js`, `update.js`, `boot.js` and `screens/*`).
  `web/package.json` only marks the folder as ES modules for Node syntax checks.
- `src-tauri/` - Rust host (`src/main.rs`, `state.rs`, `engine.rs`, `ini.rs`,
  `util.rs`, `src/commands/*`) and Tauri configuration.

For the syntax check run `node --check` on every `web/**/*.js` file.

Design document: [docs/UI_REDESIGN_PLAN.md](../docs/UI_REDESIGN_PLAN.md).

## Run in development

```powershell
cd ui\src-tauri
cargo run
```

The Rust host finds the engine in this order:

1. `GENP_ENGINE` environment variable (absolute path to the engine EXE),
2. `GenP-Auto-engine.exe` next to the UI executable,
3. `engine\GenP-Auto-engine.exe` or `engine\GenP-Auto.exe` next to the UI,
4. `GenP-Auto\GenP-Auto-engine.exe` in the repository root, then the resource
   folder.

In the release layout `GenP-Auto.exe` (this UI) and `GenP-Auto-engine.exe`
(engine + classic window) sit next to `config.ini`. For development runs set:

```powershell
$env:GENP_ENGINE = 'F:\Projekte\Apps\AfterEffectsTry\GenP-Auto\GenP-Auto-engine.exe'
cargo run
```

The engine CLI modes (`-ui-scan`, `-ui-patch`, `-ui-install`,
`-ui-popup`, engine logs, `-tab <name>` for classic-window routing and
`-nosplash`) are included in `main` since v4.2.2.5. Test builds can set
`GENP_ENGINE` to the no-admin `work\GenP-clitest\GenP-clitest.exe` and
`GENP_UI_CACHE_DIR` to a workspace folder so scan/install results stay in the
workspace.

## Build

```powershell
# release UI -> GenP-Auto\GenP-Auto.exe (requires Cargo/MSVC)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_ui.ps1
# full release: engine + UI + Windows installer + portable ZIP
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_release.ps1
```

The release UI embeds a `requireAdministrator` manifest
(`src-tauri/manifest.xml`) so the engine it starts for scan/patch/install
inherits elevation. For automated UI tests build with `GENP_UI_NO_ADMIN=1` to
get the non-elevated test manifest (`manifest-nonadmin.xml`); the release build
uses the administrator manifest. Tauri's semver version `4.2.2+10` maps the
Windows four-part base version 4.2.2.10 to the Windows numeric file version
4.2.2.10 (the FileVersion string is `4.2.2+10`). Tauri and Windows accept only
four parts; the visible app version comes from `config.ini`
(`ConfigVer=4.2.2.10`).

## What is in this slice

- **Home:** one status InfoBar with an animated progress ring, summary
  counters, selectable app cards with the Adobe app icon and a circular,
  animated checkmark (the card itself is also clickable; selected cards are
  highlighted) and per-app progress bars, plus **Select all** / **Clear
  selection**.
  **Patch selected** patches only the selected apps, while **Patch all**
  remains available; the InfoBar also offers Check again / Install an app.
  Scan results are cached so Home paints immediately on the next start and
  refreshes in the background.
- **Install:** live Adobe app list, version/language selection, and a step
  tracker for Download → Installer data → Install → Migrate → Patch → Done,
  driven by the headless install status JSON. The flow is a small wizard:
  Choose app → Install → Done, with an overall progress bar, numbered
  sub-steps, a clear success/failure state, Try again and Open full window
  actions on failure.
- **Topaz:** separate Topaz page with official Topaz Video 1.8.0 download/install,
  custom patch/restore, and the Neuroserver AI model list with Download /
  Register actions. Model downloads use the engine's `-ui-topaz-download-model`
  CLI and progress status.
- **Options:** Windows-style toggle rows for the supported `config.ini`
  options (scan, patch, update/pop-up cleanup settings). Changes save
  immediately to the engine's `config.ini`. The Appearance group switches the
  UI between System, Light and Dark; that preference is stored in the app's
  local settings, not in `config.ini`. On an installer update, the installer
  merges the saved `[Options]` values and the custom Adobe/WinTrust paths into
  the new `config.ini`, so options and paths stay.
- **Pop-up fixes:** Hosts, WinTrust, Proxy, Firewall and AGS cards, each with an
  in-app detail panel. The panels show live state and run the fix actions
  directly through the engine's `-ui-popup` CLI, including hosts editing/
  scheduling/list URL, WinTrust per-app selection/trust path/registry keys,
  proxy setup/start/stop/remove plus targeting and log, firewall per-app rules
  and the Windows Firewall shortcut, and AGS remove/dummy/restore. The elevated
  engine performs the system-changing actions.
- **Help:** a Support screen with a quick start, short answers for install
  failures, engine detection, statuses and requirements, a **Check for
  updates** button, plus buttons for the GenP Wiki & guides (also in the Help
  header), Source / issues and Releases. When the checked GitHub release
  is newer than the running version, an **Update available** banner appears
  above the screen with **View release** and **Dismiss** actions. A Credits
  card names Pyno (painsko), Uncia, MP79/MP7909,
  TheMythologist and the upstream contributors, and the GenP/CGP communities.
  The links open in the default browser through the `open_external` Tauri
  command.
- **Log:** reads the headless engine log files (`<out>.log`) and shows the
  last scan/patch/install activity.
- **Look:** Windows 11 Fluent light and dark looks with Mica-inspired tinted
  surfaces, status colours, loading states and animated loading-to-loaded
  transitions. The selected theme is applied before the first paint and also
  updates the window title bar.
- **Quiet engine calls:** scan, patch, install and pop-up helper launches run
  the engine hidden in CLI mode and no longer show the classic splash window.
  The classic window opened from the redesign is started with `-nosplash` too.
- **Open full window:** the classic GenP-Auto window
  (`GenP-Auto-engine.exe`) remains available from the sidebar and from each
  advanced card.

## Limits of this slice

- The UI requests administrator rights at startup (embedded manifest); its
  engine child processes inherit elevation. If the engine file is missing, the
  UI shows "Engine not found" and does not start patching.
- The AutoIt scan takes roughly 30–40 seconds on a full machine. The UI shows
  progress and cached results; the future Rust engine port will remove the
  delay.
- The classic window still holds some advanced downloader controls (Download
  only, Run installer manually, Console,
  migration log, Clean up downloads); individual-app selection and other
  advanced options open the classic tab.
- The UI is distributed as two portable EXEs beside `config.ini`, not as an
  MSI/NSIS installer; WebView2 Runtime must be present (normally preinstalled).

## Structure

| Path | Purpose |
|---|---|
| `ui/index.html` | Home / Install / Options / Pop-up fixes / Help / Log |
| `ui/styles.css` | Windows 11 Fluent surfaces and motion |
| `ui/app.js` | state, polling, demo backend for browser previews |
| `src-tauri/src/main.rs` | Tauri commands, engine bridge, options/log helpers |
| `src-tauri/tauri.conf.json` | Tauri 2 configuration |
| `src-tauri/capabilities/default.json` | minimum permissions |
