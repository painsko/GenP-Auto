# GenP-Auto

GenP-Auto is a Windows community build of GenP with a redesigned default
interface and one automated Adobe workflow: **download, install, migrate
plugins and presets, then patch the new app**. Classic manual patching still
works the same way in the classic full window.

> **For educational and research purposes only.**
> This is an unofficial community project and is not affiliated with Adobe.
> Use it at your own risk and only with software you are allowed to modify.

## Download

Get the latest release from the
[Releases page](https://github.com/painsko/GenP-Auto/releases).

The current published stable release is
[v4.2.2.8.1](https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.8.1). It
ships as a Windows installer and a portable ZIP, both built from the same
version:

- `GenP-Auto-Setup-v4.2.2.8.1.exe` - the installer (UI, engine, configuration,
  docs and AGB/Credits pages)
- `GenP-Auto-v4.2.2.8.1.zip` - portable runtime (UI, engine, `config.ini` and
  README; no install, Start Menu entries or uninstaller)

The installer installs per-user to `%LOCALAPPDATA%\Programs\GenP-Auto`
(changeable in the wizard; the installer needs no administrator rights),
shows AGB and Credits pages, installs the README/AGB/Credits into `docs\`,
creates Start Menu shortcuts and optionally a desktop shortcut, and registers
an uninstaller. The app itself requests administrator rights when it starts.
The portable ZIP is extracted to any writable folder and started with
`GenP-Auto.exe`. The previous v4.2.2.8 release remains available. Release
notes: [docs/RELEASE_NOTES_v4.2.2.8.1.md](docs/RELEASE_NOTES_v4.2.2.8.1.md).

v4.2.2.8.1 follows two GitHub issues: the Home screen now keeps the result of
the last patch run, **Open full log** loads the real combined log into the
classic Log tab, skipped files are logged with their exact reason, and the
portable ZIP is published next to the installer again. The five-part version
also works in the engine and UI update checks.

The new UI (Home, Install, Options, Pop-up fixes, Help, Log) is the default
window; the classic tabbed window stays available as **Open full window**.
The release includes the automatic install chain, full-scope automatic
patching, the automatic continuation after a manual installer run, the
in-app update check (classic window and new UI banner), Adobe Downloads cleanup
with an opt-in delete-after-install mode, a pre-download free-space check, verified
exact-build profiles for the remaining After Effects 27.0.1 support files,
real Creative Cloud 6.11.1.1.9 profiles, safer AdobeUpdateService handling
and a hardened installer-set mirror list. See
[docs/RELEASE_NOTES_v4.2.2.8.1.md](docs/RELEASE_NOTES_v4.2.2.8.1.md).

The Skull icon is embedded in the EXEs and the installer; no separate icon
file is needed. Microsoft Edge WebView2 Runtime is needed for the new window
(normally already installed with Windows/Edge). The EXEs and installer are
unsigned.

Installing a newer GenP-Auto over an existing copy keeps your settings: the
installer backs up `config.ini` and merges the saved `[Options]` values and the
`[Custom_Default]` / `[Custom_WinTrust]` paths into the new configuration.
The UI theme is stored in the app's WebView settings, and separate files such
as `patch_states.ini` or custom hosts lists are not removed.

## Screenshots

The default Tauri 2 window (captured from the built-in demo preview):

| Home | Install |
|:---:|:---:|
| ![Home](work/screenshots/ui-home-4.2.2.7-light.png) | ![Install](work/screenshots/ui-install.png) |
| **Options** | **Pop-up fixes** |
| ![Options](work/screenshots/ui-options.png) | ![Pop-up fixes](work/screenshots/ui-popups.png) |
| **Log** | **Install done** |
| ![Log](work/screenshots/ui-log.png) | ![Install done](work/screenshots/ui-install-done.png) |

Dark theme with a selected app and the update banner (the banner screenshot
shows a simulated newer version):

| Dark theme | Update banner |
|:---:|:---:|
| ![Home in dark theme with After Effects selected](work/screenshots/ui-home-4.2.2.7-dark-selection.png) | ![Update available banner](work/screenshots/update-detected-preview.png) |

The classic tabbed window remains available through **Open full window**;
its screenshots (`main.png`, `downloads.png`, `options.png`, ...) are in
`work/screenshots/`.

## Quick start

1. **Home:** start `GenP-Auto.exe` as administrator (or **GenP-Auto** from the
   Start Menu after installing v4.2.2.8.1). Home scans your Adobe
   apps automatically. Each card shows the Adobe app icon. Select an app with
   its circular checkmark, or click the card (selected cards are highlighted);
   **Select all** / **Clear selection** toggles every patchable app. Then use
   **Patch selected** or **Patch all**; **Check again** rescans. A `.bak`
   backup is created before a file is changed.
2. **Install:** open **Install**, choose the app (After Effects, Photoshop,
   Premiere Pro, Media Encoder, Illustrator, InDesign, Audition, ...), the
   version and the language, and press **Install & patch**. The wizard shows
   Download -> Installer data -> Install -> Migrate -> Patch -> Done and runs
   the complete chain, including automatic patching of every unpatched Adobe
   file it can find. On failure, **Try again** and **Open full window** are
   offered.
3. **Options:** switch the supported `config.ini` options directly; changes
   save immediately. **Delete installer sources after a successful install**
   is off by default. **Appearance** switches System/Light/Dark.
4. **Pop-up fixes:** Hosts, WinTrust, Proxy, Firewall and AGS cards with live
   state and the fix actions. Inside each panel you also get per-app choices,
   hosts schedules and list URL, the WinTrust trust path and registry keys,
   proxy targeting and log, and Windows Firewall access.
5. **Help / Log:** quick answers, Wiki/guides, Source/issues and Credits;
   **Check for updates** asks GitHub, and a newer release is shown
   in an **Update available** banner above the screen. The Log shows the latest
   scan, patch and install activity.
6. **Open full window:** the classic tabbed window (Main, Downloads, Options,
   WinTrust, Hosts, Proxy, Firewall, AGS, Log) with **Download only**,
   **Refresh list**, **Open folder**, **Run installer manually**,
   **Migrate plugins && presets**, **Open migration log**, **Clean up
   downloads** and **Check updates**. When a manually started installer
   closes, GenP-Auto migrates plugins/presets and patches automatically.

Downloads are staged in `Adobe Downloads` next to `GenP-Auto-engine.exe`. A
cancelled download reuses completed packages on the next run.

## Features

- Automated download and silent install of Adobe apps via the embedded Adobe
  Previous Version Downloader (OVD), with overall progress and Cancel.
- Automatic patching of all installed Adobe files after an install: the new
  app, shared Adobe components in Common Files/ACC and other installed Adobe
  apps, in the full Adobe scope (configured root, `Program Files\Adobe`,
  `Common Files\Adobe` and a custom install root).
- Visible manual fallback when Adobe's silent installer fails: the failure
  screen explains how to run `Set-up.exe` yourself via the classic window.
- Plugin and preset migration for After Effects, Photoshop, Premiere Pro,
  Media Encoder, Audition, Illustrator and InDesign; Lightroom Classic uses
  shared user folders and needs no per-version migration. After Effects 27
  migration also covers third-party `Support Files\Presets` folders and
  third-party `Scripts\Startup` / `Scripts\Shutdown` scripts.
- Support for Creative Cloud Desktop 6.11.0, the real 6.11.1.1.9 package
  (ContainerBL/HDPIM 6.11.1.6 profiles) and the legacy 4.9.0.515 fallback,
  plus the 2027 app profiles from the v4.2.2 update set.
- Verified After Effects 27.0.1.10 exact-build profiles for `dvaappsupport.dll`,
  `RuntimeInstaller.dll` (packed and unpacked states), `SweetPeaSupport.dll`,
  and the UXP `5.js` / `desktop.js` scripts.
- In-app update check, Adobe Downloads cleanup, pre-download free-space check
  and hardened installer-set mirrors with a download timeout.
- **New default Tauri 2 UI** (Home, Install, Options, Pop-up fixes, Help, Log)
  with theme switcher, install wizard, pop-up fix detail panels, live engine
  status and animated loading states. The AutoIt engine exposes the headless
  `-ui-*` CLI, engine logs, `-tab` routing and `-nosplash` for it.
- Classic tabbed window in `GenP-Auto-engine.exe` for advanced options and
  the full downloader controls; it can be opened from the new UI.
- External links open in your normal desktop browser, not from the elevated
  process.

## Requirements

- Windows 10/11 (x64), starting `GenP-Auto.exe` as administrator.
- Microsoft Edge WebView2 Runtime for the new default window (normally already
  installed with Windows/Edge).
- Internet access for Adobe downloads and the live version list.
- Internet access for the GitHub update check in the new UI and classic window
  (disable it with `CheckForUpdates=0` under `[Options]` in `config.ini`).
- Enough free disk space for the `Adobe Downloads` cache (the app requests
  administrator rights; the installer does not need them).

## Notes and limits

- The EXEs and installer are unsigned, so Windows SmartScreen
  may warn.
- The new UI (`GenP-Auto.exe`) and the engine (`GenP-Auto-engine.exe`) are
  separate files; keep them and `config.ini` together. The new UI starts the
   engine elevated for scan, patch and install actions. The v4.2.2.8.1
   installer places README, AGB and Credits in the installation's `docs`
   folder and links them from the Start Menu. The portable ZIP keeps README
   beside the EXEs.
- The legacy startup "System Notice" self-hash popup/title override is removed
  (since v4.2.2.4); the normal GenP-Auto window title is always used.
- The embedded OVD is the GenP v4.2.1 downloader. It reports
  `DOWNLOAD COMPLETE` and stages `setup.exe` plus `products\...`. GenP-Auto
  completes that output with the missing `Application.json` files, missing
  packages, and Adobe's `Set-up.exe` + `packages` + `resources` before
  installing.
- The complete automated chain was verified on 2026-12-15 in a clean Windows
  Sandbox and on a normal Windows desktop with After Effects 27.0.1: real
  4.66 GiB OVD download, missing `Application.json`/package/installer-set
  completion, silent install, migration and automatic patch. `AfterFXLib.dll`
  matches the expected patched hash and its `.bak` matches the original; After
  Effects 27.0.1 started successfully after the patch on the normal desktop.
  The v4.2.2.4-v4.2.2.8.1 builds include verified exact-build profiles for the
  five support files that earlier builds left unchanged (see
  docs/VERIFICATION.md sections 14-17).
- The real CC 6.11.1.1.9 package was identified and its ContainerBL/HDPIM
  6.11.1.6 profiles were added and verified against the official binaries. A
  live CC 6.11.1.1.9 install could not be completed in the sandbox because
  Adobe's installer requires a sign-in; the older 4.9.0.515 package is now
  labelled as the legacy fallback.
- Migration rules for Premiere Pro, Media Encoder, Audition, Illustrator and
  InDesign were tested with synthetic fixtures; check your installed layout if
  something looks missing. After Effects and Photoshop were checked against
  installed layouts.
- Some Adobe changes may require updated patch profiles; unknown app builds
  remain unpatched and show the normal Search/Patch status.
- `config.ini` must stay next to `GenP-Auto-engine.exe`. Keep your `.bak`
  backups when upgrading from older GenP versions.

## Terms and credits

The v4.2.2.8.1 installer shows the terms and conditions (AGB) and a
Credits page before installation, and installs them as `docs\AGB.txt` and
`docs\CREDITS.txt`. The source texts are in the repository:

- [AGB (Deutsch)](installer/AGB.de.txt) / [Terms and Conditions (English)](installer/AGB.en.txt)
- [Credits (Deutsch)](installer/CREDITS.de.txt) / [Credits (English)](installer/CREDITS.en.txt)

## Repository layout

| Path | Purpose |
|---|---|
| `work/GenP-v4.2.2-UI/` | Buildable AutoIt engine: `GenP-v4.2.2.au3` (entry, globals, main loop), `includes/` modules and embedded resources. |
| `ui/` | Tauri 2 desktop UI: `ui/web/` (HTML/CSS/JS modules) and `ui/src-tauri/` (Rust bridge); built as `GenP-Auto.exe` and bundled by the installer. |
| `installer/` | Inno Setup installer script, AGB texts and Credits texts. |
| `work/screenshots/` | UI screenshots (embedded in this README). |
| `analysis/` | Research, verification scripts and test helpers. |
| `docs/` | Build, compatibility, downloader, UI and verification notes. |
| `GenP-Auto/` | Local release folder (runtime files only). |

The release binaries and the release archive are not tracked in Git; they are
published through GitHub Releases. Build and test procedure:
[docs/BUILD.md](docs/BUILD.md). Documentation index:
[docs/README.md](docs/README.md). Current work state and next steps:
[HANDOFF.md](HANDOFF.md).

## Credits

- **Pyno (painsko)** - UI redesign, automated Adobe download/install flow,
  migration engine and rules, automatic patch-after-install, release and
  maintenance.
- **Uncia** - original GenP.
- The GenP/CGP communities, **MP79/MP7909** (embedded Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
