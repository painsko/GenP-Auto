# GenP-Auto UI redesign plan

Status: design baseline for the Tauri 2 frontend, implemented in `ui/`,
merged into `main` for v4.2.2.5 and the **default UI since v4.2.2.6** (shipped
as `GenP-Auto.exe` next to `GenP-Auto-engine.exe`, installed by the Windows
installer since v4.2.2.7). Visual direction is
Windows 11 Fluent with Mica-inspired surfaces, Fluent icons, options screens
and state-change animations (operator request, 2026-12-15).

## Goal

Make GenP-Auto usable without reading documentation:

- one obvious next action on every screen,
- plain labels instead of technical terms,
- a visible, unambiguous "finished" state,
- nothing hidden behind a wall of tabs, checkboxes or log text.

The user should always be able to answer three questions in under a second:

1. What is the state right now?
2. What do I do next?
3. Is it really finished?

The AutoIt engine stays the source of truth (see "Engine bridge"). The UI is
only the friendly face in front of it.

The app is still named **GenP-Auto**. "Redesign" or "new UI" refers to this
frontend; the old working name is not part of the product surface.

## Product principles

1. **One primary action per screen.** Large filled button; everything else is
   secondary or hidden under "More".
2. **Status first.** The result is a headline with a colour, not a log line.
   Green = done, orange = action needed, red = failed, grey = idle/checking.
3. **Never imply "installed" means "patched".** Installation and patching are
   separate steps and both are shown.
4. **Progressive disclosure.** Technical controls (proxy, hosts, firewall,
   WinTrust, AGS, logs) get their own pages in the secondary navigation and
   are not required for the normal workflow.
5. **Short copy.** Every sentence must fit on one line if possible. Use
   concrete verbs: "Patch selected", "Patch all", "Install & patch",
   "Check again".
6. **No dead ends.** Every error has one next action and a way back.
7. **Background-friendly.** A running download/install/patch keeps a clear
   progress view and never closes itself without a visible final state.

## Information architecture

Six destinations in a slim left rail:

| Destination | Purpose |
|---|---|
| **Home** | Current state of installed apps; the one next action. |
| **Install** | Download, install, migrate and patch an Adobe app. |
| **Options** | Scan, patch and app toggles written directly to `config.ini`. |
| **Pop-up fixes** | Hosts, WinTrust, Proxy, Firewall and AGS tools. |
| **Log** | Headless engine log for the last scan, patch or install. |
| **Help** | Quick start, common answers and links to the full guides. |

The old tabs (Main, Downloads, Options, WinTrust, Hosts, Proxy, Firewall, AGS,
Log) are not copied 1:1. Main/Downloads fold into Home + Install; the options
and pop-up-fix tabs become their own pages; the log gets a readable page.

## Screen 1: Home

Default screen. Shows the scan state and the installed Adobe apps.

```
┌──────────────┬─────────────────────────────────────────────────────┐
│ G  GenP      │  Home                                            ⋯  │
│              │                                                     │
│ ● Home       │  ┌─────────────────────────────────────────────┐    │
│ ○ Install    │  │  ⚠  6 files need patching                   │    │
│ ○ More       │  │  After Effects 2027 is not patched yet      │    │
│              │  │                                             │    │
│              │  │            [  Patch all  ]                  │    │
│              │  └─────────────────────────────────────────────┘    │
│              │                                                     │
│              │  Your Adobe apps                    [ Check again ] │
│              │  ┌─────────────────┐ ┌─────────────────┐           │
│              │  │ AE  After Effects│ │ Ps  Photoshop   │           │
│              │  │ 27.0.1          │ │ 28.0.0          │           │
│              │  │ Needs patch  ●  │ │ Up to date  ●   │           │
│              │  └─────────────────┘ └─────────────────┘           │
└──────────────┴─────────────────────────────────────────────────────┘
```

### State variants (one headline, one next action)

| Engine state | Headline | Detail | Primary button |
|---|---|---|---|
| No scan yet | Checking your Adobe apps… | small spinner | none |
| Scan running | Checking your Adobe apps… | small spinner | none |
| No apps found | No Adobe apps yet | Install one to get started. | Install an app |
| Needed = 0, patched > 0 | All set — everything is patched | Last checked 2 min ago | Check again |
| Needed > 0 | `<n>` file(s) need patching | `<app>` is not patched yet | **Patch selected** when apps are checked, otherwise **Patch all** |
| Patch running | Patching… | file count / spinner | none |
| Patch done, needed = 0 | Done — everything is patched | `<n>` file(s) patched | Check again |
| Patch done, needed > 0 | Not finished | `<n>` file(s) still need patching | Try again |
| Engine missing | Engine not found | Put GenP-Auto.exe next to this app. | Open folder |

The headline changes colour; no popup is required for a normal completion.
Completion must remain visible after the progress screen disappears.

### App cards

Group engine results by the app group the engine already reports. One card per
app:

- short app name and detected version,
- each selectable card keeps the Adobe app icon and has a circular checkmark
  control (the card is also clickable), with a **Select all** / **Clear
  selection** button above the grid; selected cards are highlighted,
- status chip without a leading status dot: **Up to date** (green),
  **Needs patch** (orange), **Not checked** (grey),
- file counts only in a tooltip/secondary line, not as the main message.

Selecting one or more cards enables **Patch selected**; **Patch all** remains
available as the bulk option. Selection is by app group, so patching a selected
app never touches another app's files.

Apps that are installed but have no patchable files still appear with
"No patch needed" so the user knows they were checked.

## Screen 2: Install

Two-step flow: choose, then follow progress.

```
┌──────────────┬─────────────────────────────────────────────────────┐
│ G  GenP      │  Install or update an Adobe app                     │
│              │  We download, install, keep your plugins and patch. │
│ ● Home       │                                                     │
│ ○ Install    │  App        [ After Effects            ▾ ]          │
│ ○ More       │  Version    [ 27.0.1                   ▾ ]          │
│              │  ┌─────────────────────────────────────────────┐    │
│              │  │  [  Install & patch  ]                      │    │
│              │  └─────────────────────────────────────────────┘    │
│              │  Close open Adobe apps before installing.           │
└──────────────┴─────────────────────────────────────────────────────┘
```

- Version defaults to the newest; language defaults to the system language.
- Language and "Download only" are under a small "More options" disclosure.
- No giant table of 27 apps: the app selector is a single searchable/heavy
  dropdown or a small labelled select. The Tauri version may use a grid of
  app tiles later without changing the flow.

### Install progress

```
  Download  →  Installer data  →  Install  →  Migrate  →  Patch  →  Done
     ✓             ✓                ✓           ●

  Keeping your plugins and presets…
  12 of 48 files scanned
```

- The step row is derived from the engine phase; only one step is active.
- The window may be minimised; the final state is still shown when it returns.
- On completion: big green **Done**, one line "After Effects 27.0.1 is
  installed and patched.", buttons "Open folder", "Install another".
- On failure: one plain sentence, "Try again" and "Open classic window".
- If Adobe's installer asks for a sign-in or must be run manually, the UI
  explains it once and offers the already-prepared installer. No wall of log
  text.

## Screen 3: Options

Scanning, patching and app switches as Fluent toggle rows. Changes save
immediately to the engine's `config.ini`; scan-related toggles trigger a new
check. An "Open full options" action reaches the classic options page.

## Screen 4: Pop-up fixes

Cards for **Hosts**, **WinTrust**, **Proxy**, **Firewall** and **AGS**. Each
card states the fix in one line and opens an in-app detail panel. The panel
shows live state from `-ui-popup status` and runs the main fix actions
directly (hosts update/remove/restore, WinTrust on/off, proxy setup/start/stop/
remove, firewall create/enable/disable/remove, AGS remove/dummy/restore).
The panel also includes hosts editing/scheduling/list URL, WinTrust per-app
selection/trust path/registry keys, proxy targeting/log, and per-app firewall
rules plus the Windows Firewall shortcut. The classic tab remains available for
the rest of the full tool.

## Screen 5: Log

Reads `<scan>.log` and `<install-status>.log` written by the headless engine,
shows them in a monospace viewer and offers Refresh / Open full log. Open full
log writes the combined text to the cache and starts the classic window with
`-tab log -uilog <path>`, so the classic Log tab contains the same full result
(skipped-file reasons included) for Copy or Diagnostics instead of its empty
in-memory placeholder.

## Screen 6: Help

A quick-start walkthrough, short answers for common problems (install
failures, engine detection, status labels, requirements), and buttons for the
GenP Wiki & guides (also in the Help header) and Source / issues.
A Credits card keeps the original GenP credit (Uncia), Pyno (painsko), the
embedded downloader (MP79/MP7909), TheMythologist/upstream contributors and
the communities visible in the app. The links open in the default browser
through the Tauri host, never inside the app window.

The bottom of the navigation pane keeps a single **Open full window** action
for the classic tool.

## Copy rules

- "Patch" is a verb; "Patched" is the finished state.
- Use "Install & patch" only for the combined action.
- Avoid: cure, target, scan path, patterns, config, ACC, UXP, log jargon on
  primary screens.
- Completion text always includes the app name and the word **Done** or
  **Not finished**.
- Never show "Finished" while files remain unpatched.

## Visual language

- Native Windows 11 light chrome and Fluent surfaces: `#F3F3F3` navigation
  pane, `#F9F9F9` content canvas, `#FFFFFF` cards, `#E5E5E5` hairline borders.
- Windows accent blue `#005FB8` for primary actions and active navigation;
  the GenP skull icon stays the brand mark.
- Fluent InfoBar-style status colours: neutral `#F3F9FD`, success
  `#DFF6DD` / `#0F7B0F`, caution `#FFF4CE` / `#6C4A00`, danger `#FDE7E9` /
  `#C42B1C`; always paired with text and an icon, never colour alone.
- Segoe UI Variable with Fluent hierarchy: page title 28 px / 600,
  section title 15 px / 600, body 13–14 px, caption 12 px.
- 4 px radius on controls, 8 px radius on cards and list rows; slim 40 px
  navigation items, 32–40 px buttons, 8 px spacing grid and 236 px nav pane.
- Mica-inspired tinted background, translucent navigation and softly blurred
  cards; the gradient is a CSS approximation, not a dependency on wallpaper
  APIs.
- Native title bar, native select controls, visible Windows focus ring;
  page/card entry transitions, animated status ring, throttled count-up
  metrics, active-step pulse, shimmer skeletons and reduced-motion support.
- Light and dark Fluent themes share one layout and flow. Options → Appearance
  switches System / Light / Dark; the choice is persisted app-side and applied
  before the first paint so the shell does not flash.

## Technical architecture

```
Tauri 2 window (HTML/CSS/TS, no bundler required)
        │  invoke / events
        ▼
Rust host (thin)
  ├─ engine process runner (stdout/files, timeouts, no console window)
  ├─ JSON cache + progress-file polling
  ├─ installed-app detection (fast filesystem scan)
  └─ window/admin/OS integration
        │  CLI + JSON
        ▼
AutoIt engine (GenP-Auto.exe)
  -ui-scan <json>         scan all Adobe roots, statuses, counts
  -ui-patch <json>        patch all currently unpatched files
  -ui-install <sap> <ver> <lang> <json>   download/install/migrate/patch
  -ui-popup <action> <json>               pop-up fix action or read-only status
  -manifestfetch <tsv>       live app/version list (already exists)
```

### Engine contract

`-ui-scan <out.json>` and `-ui-patch <out.json>` write one JSON result:

```json
{
  "kind": "scan",
  "done": true,
  "ok": false,
  "phase": "DONE",
  "message": "22 file(s) need patching.",
  "roots": ["C:\\Program Files\\Adobe", "..."],
  "files": [
    { "path": "C:\\...\\AfterFXLib.dll",
      "app": "After Effects 2027",
      "status": "Patched" }
  ],
  "counts": { "total": 27, "patched": 5, "needed": 22, "other": 0 }
}
```

`-ui-install` writes the same progress file continuously:

```json
{ "done": false, "ok": false, "phase": "INSTALL",
  "message": "Installing Adobe After Effects 27.0.1...",
  "detail": "Installing with Adobe's installer..." }
```

and ends with `done: true`, `ok: true/false`. Exit code 0 = success, 2 =
action needed/failure; the JSON is authoritative.

`-ui-popup status <out.json>` writes `{hosts, wintrust, proxy, firewall,
ags}` state. Action modes write `{done, ok, action, message, detail}`; they
require an elevated engine, create the classic window hidden, and return exit
code 0/2. The Tauri bridge starts admin actions with `ShellExecuteW` (`runas`)
and polls the result file; the engine selects all found apps/files in its
headless selection paths.

### Rust host responsibilities

- Resolve the engine: env `GENP_ENGINE`, bundled `engine/GenP-Auto.exe`,
  then next-to-exe fallback. Never hardcode a repository path in releases.
- Run engine commands hidden, capture exit code, read/validate JSON.
- Cache the last scan result (app data dir) so Home is instant on next start;
  trigger a fresh scan in the background and mark the result as "checking".
- Keep the install progress file under the app cache dir and poll it.
- Do not patch on its own; patching is always an explicit user action.
- Start the engine elevated when needed (the released engine requests
  administrator rights; the host must never silently retry a failed write).

### AutoIt engine responsibilities

- Keep all binary patching, hashes, backups, `patch_states.ini`, download,
  installer and migration logic in one place.
- Print machine-readable status; no message boxes in the headless CLI modes.
- Return a stable JSON shape; extra fields may be added, existing fields stay.

## Delivery phases

1. **This branch, first slice**
   - Tauri 2 shell with Home / Install / Options / Pop-up fixes / Help / Log.
   - Rust bridge for scan/patch/install and manifest list.
   - Headless `-ui-*` engine CLI (implemented on `main`).
   - Scan/patch UI and install progress UI.
   - Verify scan against a real install; test fixture engine commands.
2. **Polish and safety**
   - Admin manifest / single UAC at app start.
   - Cancel install/patch, app icons, keyboard shortcuts, accessibility pass.
   - Bundle the engine exe + config as a sidecar; version display.
3. **Future engine port (not part of this slice)**
   - Port read-only scan/hash/status to Rust first.
   - Port the patch core app by app with golden SHA-256 tests against the
     current AutoIt results.
   - Retire the AutoIt engine only after parity.

### Follow-up design pass (2026-12-15)

- **Install wizard:** the Install screen has a three-step rail (Choose app →
  Install → Done), numbered sub-steps (Download, Installer data, Install,
  Migrate, Patch), an overall progress bar, and distinct success and failure
  panels. Failure offers Try again (rerun the same install) and Open full
  window (classic Downloads tab); success offers Back to Home and Install
  another.
- **Pop-up fix actions:** each Pop-up fixes card opens an in-app detail panel
  with live status, fix buttons, inline result messages and advanced links to
  the classic tool. The engine uses `-ui-popup` for the work; writes prompt
  for administrator approval and no CLI helper mode shows the classic splash;
  the classic window opened from the redesign uses `-nosplash`.
- **Help destination:** a Support / Help screen with a quick start, common
  answers, a Credits card, and external guide/issue links opened through the
  `open_external` Tauri command.
- **Quieter chrome:** the persistent Engine ready/missing footer indicator and
  the engine path/cache line on Options were removed. Home still shows the
  Engine not found state and its fix instructions when the engine is missing.

## Acceptance criteria for the first Tauri slice

- Opening the app shows Home with a single clear status and one primary action.
- A real scan lists the same result counts as the engine CLI.
- "Patch selected" patches only the checked apps; "Patch all" patches every
  supported file. Home then shows **Done** or **Not finished** with a next
  action.
- After installation, the final state stays visible; no silent close.
- The UI never labels an installed-but-unpatched app as done.
- The old AutoIt UI still works as the fallback until the bridge is complete.
