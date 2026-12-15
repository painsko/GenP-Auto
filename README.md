# GenP-Auto

GenP-Auto is a Windows community build of GenP with a redesigned interface and
one automated Adobe workflow: **download, install, migrate plugins and presets,
then patch the new app**. Classic manual patching still works the same way.

> **For educational and research purposes only.**
> This is an unofficial community project and is not affiliated with Adobe.
> Use it at your own risk and only with software you are allowed to modify.

## Download

Get the latest release from the
[Releases page](https://github.com/leg1tfx/GenP-Auto/releases).

The current published stable release is
[v4.2.2.5](https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2.5). It
merges all development branches into `main`: the automatic install chain,
full-scope automatic patching, the automatic continuation after a manual
installer run, the headless engine interface for the redesigned UI, and the
new Tauri 2 frontend source in `clara/` (built separately; not part of the
release archive). It also includes the in-app update check against GitHub
releases, Adobe Downloads cleanup with an opt-in delete-after-install mode and
a pre-download free-space check, verified exact-build profiles for the
remaining After Effects 27.0.1 support files, real Creative Cloud 6.11.1.1.9
profiles, safer AdobeUpdateService handling and a hardened installer-set
mirror list. See
[docs/RELEASE_NOTES_v4.2.2.5.md](docs/RELEASE_NOTES_v4.2.2.5.md).

The release contains the tool plus a short usage README:

- `GenP-Auto.exe`
- `config.ini`
- `README.md` - quick start, notes and credits

The Skull icon is embedded in `GenP-Auto.exe`; no separate icon file is
needed.

Extract all files into the same writable folder and start `GenP-Auto.exe` as
administrator. No installer is required.

## Quick start

1. **Classic patching:** open the **Main** tab, press **Search**, select the
   Adobe files you want and press **Patch**.
2. **Automated workflow:** open the **Downloads** tab:
   - choose the app (After Effects, Photoshop, Premiere Pro, Media Encoder,
     Illustrator, InDesign, Audition, ...), the version and the language;
   - press **Download && install**. GenP-Auto downloads the app packages and
     completes missing installer data, installs the app silently, migrates
     plugins and user presets/scripts from older versions, then patches every
     unpatched Adobe file it can find automatically (the new app plus shared
     Adobe components and other installed Adobe apps); the completion dialog closes itself and the tool
     returns to the Downloads tab. If the silent
     installation fails, close all Adobe apps and use **Run installer
     manually** on the Downloads tab; the installer set is already complete.
3. **Download only** keeps the installer set in `Adobe Downloads` next to the
   EXE for a later manual install. **Refresh list** reloads the app versions
   from Adobe's manifest. **Open folder** opens the download folder.
   **Run installer manually** starts the newest downloaded `Set-up.exe` in its
   normal window. When that installer closes, GenP-Auto migrates plugins and
   presets and patches everything it can find automatically.
4. **Migrate plugins && presets** runs the migration on its own for already
   installed old/new versions. **Open migration log** shows what was copied,
   backed up or skipped.
5. **Clean up downloads** shows how much space `Adobe Downloads` uses and can
   remove downloaded installer sources while keeping the installer framework
   cache. **Delete installer sources after a successful install** in Options
   makes this automatic after a successful install (off by default). Before a
   download starts, GenP-Auto checks free disk space.
6. **Check updates** in the header checks GitHub for a newer GenP-Auto release;
   the startup check updates the link automatically when a newer version is
   available.

Downloads are staged in `Adobe Downloads` next to the EXE. A cancelled download
reuses completed packages on the next run.

## Features

- Automated download and silent install of Adobe apps via the embedded Adobe
  Previous Version Downloader (OVD), with overall progress and Cancel.
- Automatic patching of all installed Adobe files after an install: the new
  app, shared Adobe components in Common Files/ACC and other installed Adobe
  apps, in the full Adobe scope (configured root, `Program Files\Adobe`,
  `Common Files\Adobe` and a custom install root).
- Visible manual fallback when Adobe's silent installer fails: the failure
  dialog and the Downloads tab explain how to run `Set-up.exe` yourself.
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
- Redesigned UI with the Downloads tab in second position, clearer Options
  cards, progress display and a monospace log with Copy and Diagnostics.
- Tauri 2 redesign source in `clara/` (Home, Install, Options, Pop-up fixes,
  Help, Log) with theme switcher, install wizard and pop-up fix detail panels;
  the AutoIt engine exposes the headless `-clara-*` CLI, engine logs, `-tab`
  routing and `-nosplash` for it.
- External links open in your normal desktop browser, not from the elevated
  process.

## Requirements

- Windows 10/11 (x64), starting `GenP-Auto.exe` as administrator.
- Internet access for Adobe downloads and the live version list.
- Internet access for the startup update check (disable it with
  `CheckForUpdates=0` under `[Options]` in `config.ini`).
- A writable folder for the two runtime files and the `Adobe Downloads`
  cache.

## Notes and limits

- The release is unsigned, so Windows SmartScreen may warn about the EXE.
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
  The v4.2.2.4/v4.2.2.5 builds add verified exact-build profiles for the five
  support files that earlier builds left unchanged (see docs/VERIFICATION.md
  sections 14 and 15).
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
- `config.ini` must stay next to the EXE. Keep your `.bak` backups when
  upgrading from older GenP versions.

## Repository layout

| Path | Purpose |
|---|---|
| `work/GenP-v4.2.2-UI/` | Buildable AutoIt source and embedded resources. |
| `clara/` | Tauri 2 frontend source, built separately with Cargo (not in the release ZIP). |
| `work/screenshots/` | UI screenshots. |
| `analysis/` | Research, verification scripts and test helpers. |
| `docs/` | Build, compatibility, downloader, UI and verification notes. |
| `GenP-Auto/` | Local release folder (runtime files only). |

The release binaries and the release archive are not tracked in Git; they are
published through GitHub Releases. Build and test procedure:
[docs/BUILD.md](docs/BUILD.md). Documentation index:
[docs/README.md](docs/README.md). Current work state and next steps:
[HANDOFF.md](HANDOFF.md).

## Credits

- **Pyno (leg1tfx)** - UI redesign, automated Adobe download/install flow,
  migration engine and rules, automatic patch-after-install, release and
  maintenance.
- **Uncia** - original GenP.
- The GenP/CGP communities, **MP79/MP7909** (embedded Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
