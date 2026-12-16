# GenP-Auto

GenP-Auto is a Windows community build of GenP with a redesigned Tauri 2
interface. It handles one automated Adobe workflow: **download, install,
migrate existing plugins and presets, then patch the new app**. The classic
tabbed patching window remains included as **Open full window**. A separate
optional **Topaz** page handles Topaz Video 1.8.0 and its AI models.

> **For educational and research purposes only.**
> This is an unofficial community project and is not affiliated with Adobe or
> Topaz Labs.
> Use it at your own risk and only with software you are allowed to modify.

## Download

Get the newest package from the
[Releases page](https://github.com/painsko/GenP-Auto/releases).

The current release is
[v4.2.2.10](https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.10).
It ships as two packages built from the same version:

- `GenP-Auto-Setup-v4.2.2.10.exe` — the installer (UI, engine, configuration,
  Topaz assets, AGB/Credits pages)
- `GenP-Auto-v4.2.2.10.zip` — portable runtime (UI, engine, `config.ini`,
  Topaz assets and README; no install, Start Menu entries or uninstaller)

The installer installs per-user to `%LOCALAPPDATA%\Programs\GenP-Auto`
(changeable in the wizard; it needs no administrator rights), installs
README/AGB/Credits into `docs\`, creates Start Menu shortcuts and optionally a
desktop shortcut, and registers an uninstaller. `GenP-Auto.exe` asks for
administrator rights when it starts. The portable ZIP is extracted to any
writable folder and started with `GenP-Auto.exe`; keep its files together.

Release notes:
[docs/RELEASE_NOTES_v4.2.2.10.md](docs/RELEASE_NOTES_v4.2.2.10.md). The
previous v4.2.2.9 release remains available.

v4.2.2.10 adds the **Topaz** page: it downloads and installs the official
Topaz Video 1.8.0 package, applies the custom RLM/TAuth patch (with restore),
and downloads the Neuroserver AI models directly. Model packages are verified
by pinned ETag and size, resumable, extracted into the Topaz model store and
registered there. The release also includes the issue #5 fix: a `Modified`
file whose attempt finds no matching pattern, or an inapplicable UXP
correction, becomes **Not verified** instead of staying under **Needs patch**;
real read, backup, write and verification failures still stay pending. The
issue #4 status display and reduced-motion spinner fix from v4.2.2.9 are
included.

The four-part release version 4.2.2.10 is also used for the Windows
file-version metadata (Tauri config `4.2.2+10`).

Installing a newer GenP-Auto over an existing copy keeps your settings: the
installer backs up `config.ini` and merges the saved `[Options]` values and the
`[Custom_Default]` / `[Custom_WinTrust]` paths into the new configuration.
The UI theme is stored in the app's WebView settings, and separate files such
as `patch_states.ini` or custom hosts lists are not removed.

The Skull icon is embedded in the EXEs and the installer. Microsoft Edge
WebView2 Runtime is needed for the new window (normally already installed with
Windows/Edge). The EXEs and installer are unsigned.

## Patch statuses and logs

**Home separates confirmed work from files the engine cannot verify.** A file
is only counted under **Needs patching** when it is a verified original
(`Unpatched`) or a changed file (`Modified`) that the patch engine can try.
Optional helpers the engine intentionally leaves alone are not pending
patches.

The Home labels mean:

| Label | Meaning |
|---|---|
| **Up to date** | All verified files for that app are patched and nothing is pending. |
| **No action needed** | Verified files are patched; remaining files are `Skipped` or `Unverified` (no verified patch matches this build). |
| **Needs patch** | At least one file is `Unpatched` or `Modified`. |
| **Not verified** | At least one file is `Unknown` (still to check) or was left unchanged (`Skipped`, `Unverified`, `Unsupported`). Patch all checks `Unknown` files once. |
| **Unsupported build** | A core file's Adobe build has no verified profile yet. |
| **No patch needed** | Only `Not required` files were found for that app. |

The engine statuses behind those labels are `Patched`, `Unpatched`, `Modified`,
`Unknown`, `Not required`, `Skipped`, `Unverified`, `Unsupported` and
`Missing`. A support helper for an app build without a verified helper profile
is `Skipped`. A file that a patch attempt could not change because no verified
pattern or UXP correction matched becomes `Unverified`. The engine remembers
that against the current file hash, patching configuration and engine version,
so Patch all does not retry it until one of those changes.

A real failed read, backup, write or verification attempt is different: the
file stays under **Needs patch**, and the full log names the failure. A UXP
file whose verified input or correction does not match is treated as
`Unverified` instead.

Examples of files that can often remain unpatched without stopping the app:

- After Effects support helpers such as `dvaappsupport.dll`,
  `SweetPeaSupport.dll`, `RuntimeInstaller.dll`, and UXP scripts
  (`5.js`, `desktop.js`) while the main `AfterFXLib.dll` is patched.
- Helper files in other apps for which Adobe introduced a newer build that
  has no verified profile yet.

The main application file is different. If `AfterFXLib.dll`, `Photoshop.exe`,
`Adobe Premiere Pro.exe`, `Adobe Media Encoder.exe`, `Illustrator.exe`,
`Public.dll`/`InDesign.exe`, `Lightroom Classic.exe`, or a shared Creative
Cloud component has no verified profile for its build, the engine reports it
as `Unsupported` and the licensing patch did not apply. The file is left
intact, but the app may still ask for activation.

### What the log says

After a patch run, Home shows the **Last patch run** card and **Open full log**.
The engine writes one line per file:

```text
PATCHING: <path>
SKIPPED: <path> - <reason>
```

The reason — not the raw count — tells you whether anything needs action:

| Log content | Meaning and action |
|---|---|
| `No additional patch required for ...` | No action. The file is intentionally not patched. |
| `... support files belong to an unverified newer build; no changes made.` | No action is needed for the file. The main app file may already be patched; only those extra helpers stayed unchanged. |
| `No patterns were found or file already patched.` | The file was not changed. The headless UI records it as `Unverified` rather than repeatedly counting it as pending. If the main file is patched, this is harmless. |
| `Patch ABORTED ... File left unchanged.` / `... File left unpatched.` / `... Backup preserved.` | Safe abort; no bytes were changed. Close all Adobe apps and retry. If it repeats, wait for a profile update or restore the clean backup. |
| `... output verification failed; verified original restored.` | The patch did not stick, but the original was restored safely. Retry; if it repeats, the build needs a profile update. |
| `... this build requires a separate compatibility check; only ... has a verified profile.` | The file is intact, but this Adobe build is not supported yet. The app may keep asking for activation until a profile is added. |
| `... backup does not match the verified original.` / `... differs from the verified build.` / `... preserved backup belongs to a different build or has changed.` | The current file or its `.bak` is not the expected clean state. Restore the clean backup/reinstall the Adobe app before patching again. |
| `Rollback failed` / `output verification and rollback failed` / `restore from the preserved .bak is required` / `Rollback skipped because the backup changed` / `preserve ... restore before launch` | **Stop.** Do not launch the affected Adobe app. Restore the original from the `.bak` (or the classic Restore action) or reinstall that Adobe app, and keep the log. |

The important rule: messages that say **left unchanged**, **both preserved**,
**original restored**, or **no changes made** mean the tool avoided changing
a file it could not verify. Messages about a **failed rollback/restore** or a
**changed backup** mean the file is in an unknown state and must be repaired
before use.

The `[Unverified]` section of `patch_states.ini` stores those remembered
no-match results. Deleting a file's entry there (or changing the app,
patching configuration or GenP-Auto version) makes the next **Patch all**
retry it. Keep the rest of `patch_states.ini` and all `.bak` files.

The log is the source of truth for the per-file reason. The full explanation,
including the exact code paths, is in
[docs/PATCH_STATUS.md](docs/PATCH_STATUS.md). Never delete `.bak` files to make
a warning disappear.

## Quick start

1. **Home:** start `GenP-Auto.exe` as administrator (or **GenP-Auto** from the
   Start Menu). Home scans installed Adobe apps automatically. Use the
   circular checkmark or click a card to select apps, then **Patch selected**
   or **Patch all**. **Check again** rescans. After a run, read the **Last
   patch run** card and use **Open full log** if files remain. A `.bak` backup
   is created before a file is changed.
2. **Install:** open **Install**, choose the app (After Effects, Photoshop,
   Premiere Pro, Media Encoder, Illustrator, InDesign, Audition, ...), version
   and language, then press **Install & patch**. The wizard runs Download →
   Installer data → Install → Migrate → Patch → Done. On failure, **Try
   again** and **Open full window** are offered.
3. **Options:** switch supported `config.ini` options directly; changes save
   immediately. **Delete installer sources after a successful install** is
   off by default. **Appearance** switches System/Light/Dark.
4. **Pop-up fixes:** Hosts, WinTrust, Proxy, Firewall and AGS cards with live
   state and fix actions. Each panel also exposes per-app choices, hosts
   schedules and list URL, the WinTrust trust path and registry keys, proxy
   targeting/log, and Windows Firewall access.
5. **Help / Log:** quick answers, Wiki/guides, Source/issues, Credits,
   **Check for updates**, and the **Update available** banner. The **Log**
   shows the latest scan, patch and install activity; **Open full log** opens
   the classic Log tab with the same full entries.
6. **Open full window:** the classic tabbed window (Main, Downloads, Options,
   WinTrust, Hosts, Proxy, Firewall, AGS, Log) with **Download only**,
   **Refresh list**, **Open folder**, **Run installer manually**, **Migrate
   plugins && presets**, **Open migration log**, **Clean up downloads** and
   **Check updates**. When a manually started installer closes, GenP-Auto
   migrates plugins/presets and patches automatically.

Downloads are staged in `Adobe Downloads` next to `GenP-Auto-engine.exe`. A
cancelled download reuses completed packages on the next run.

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

## Features

- Automated download and silent install of Adobe apps via the embedded Adobe
  Previous Version Downloader (OVD), with progress and Cancel.
- Automatic full-scope patching after install: the new app, shared Adobe
  components in Common Files/ACC, other installed Adobe apps, and a custom
  install root.
- Manual fallback when Adobe's silent installer fails: the failure screen
  explains how to run `Set-up.exe` yourself via the classic window.
- Plugin and preset migration for After Effects, Photoshop, Premiere Pro,
  Media Encoder, Audition, Illustrator and InDesign. Lightroom Classic uses
  shared user folders and needs no per-version migration. After Effects 27
  migration also covers third-party `Support Files\Presets` folders and
  `Scripts\Startup` / `Scripts\Shutdown` scripts. Migration only copies what
  is already installed; it does not download third-party plugins.
- Support for Creative Cloud Desktop 6.11.0, the real 6.11.1.1.9 package
  (ContainerBL/HDPIM 6.11.1.6 profiles), the legacy 4.9.0.515 fallback, and
  the 2027 app profiles.
- Verified After Effects 27.0.1.10 exact-build profiles for
  `dvaappsupport.dll`, `RuntimeInstaller.dll` (packed and unpacked),
  `SweetPeaSupport.dll`, and UXP `5.js` / `desktop.js`.
- In-app update check, Adobe Downloads cleanup, pre-download free-space check,
  hardened installer-set mirrors and a download timeout.
- **Default Tauri 2 UI** (Home, Install, Topaz, Options, Pop-up fixes, Help, Log) with
  theme switcher, install wizard, pop-up fix panels, live engine status and
  animated loading states. The AutoIt engine exposes the headless `-ui-*` CLI,
  engine logs, `-tab` routing and `-nosplash` for it.
- **Topaz page** (separate from the Adobe workflow): download/install Topaz
  Video 1.8.0, apply the custom patch or restore originals, and download the
  Neuroserver AI models directly with pinned ETag/size checks and resuming.
- Persistent **Last patch run** result card and full per-file engine logs,
  including skipped-file reasons.
- Classic tabbed window in `GenP-Auto-engine.exe` for advanced options and the
  full downloader controls.
- External links open in your normal desktop browser, not from the elevated
  process.

## Topaz

The **Topaz** page is separate from Adobe patching. It detects Topaz Video
1.8.0 (formerly Topaz Video AI) and carries the custom patch pack targeting
Topaz Video 1.8.0. The shipped catalogue currently lists only Topaz Video;
Photo AI and Gigapixel AI support is deferred to a later release. It can
download and install the
official Topaz Video 1.8.0 MSI, apply the custom RLM/TAuth patch, restore the
originals, and download the AI models used by the Topaz 1.8.0 model manager.

The model packages (Starlight mini standard and RTX, the shared Starlight 2.6 /
Starlight Fast 3 package, Hyperion 2.5, Starlight Sharp and Starlight HQ)
are fetched from Topaz's public CDN with pinned ETag/size checks, resumed when
possible, extracted into the Topaz model store and registered for local use.
Close Topaz before patching it or installing models. Model downloads can be
several GB. Registering them switches Topaz to manual model mode, so Topaz's
own model update checks are skipped. The release ships only the 1.8.0 custom
patch pack; obsolete activator scripts are not included.

See [docs/TOPAZ.md](docs/TOPAZ.md) and
[docs/TOPAZ_MODELS.md](docs/TOPAZ_MODELS.md).

## Third-party plugins

GenP-Auto currently migrates plugins/presets you already have installed and
patches Adobe apps. It does **not** provide a plugin download store or crack
third-party plugins. A catalogue-driven plugin installer is technically
possible; the feasibility, package format, integration plan and limits are
written up in [docs/PLUGIN_DOWNLOADS.md](docs/PLUGIN_DOWNLOADS.md). It is a
design proposal, not part of v4.2.2.10.

## Requirements

- Windows 10/11 (x64), starting `GenP-Auto.exe` as administrator.
- Microsoft Edge WebView2 Runtime for the new default window.
- Internet access for Adobe downloads, the live version list and (optionally)
  the GitHub update check.
- Enough free disk space for the `Adobe Downloads` cache.

## Notes and limits

- The EXEs and installer are unsigned, so Windows SmartScreen may warn.
- Keep `GenP-Auto.exe`, `GenP-Auto-engine.exe` and `config.ini` together.
  The installer puts README, AGB and Credits in the installation's `docs`
  folder; the portable ZIP keeps README beside the EXEs.
- The legacy startup "System Notice" self-hash popup/title override is removed;
  the normal GenP-Auto window title is always used.
- The embedded OVD is the GenP v4.2.1 downloader. It reports
  `DOWNLOAD COMPLETE` and stages `setup.exe` plus `products\...`. GenP-Auto
  completes that output with missing `Application.json` files, packages and
  Adobe's `Set-up.exe` + `packages` + `resources` before installing.
- The complete automated chain was verified on 2026-12-15 in a clean Windows
  Sandbox and on a normal Windows desktop with After Effects 27.0.1: real
  4.66 GiB OVD download, missing `Application.json`/package/installer-set
  completion, silent install, migration and automatic patch. `AfterFXLib.dll`
  matched the expected patched hash, its `.bak` matched the original, and
  After Effects 27.0.1 started successfully on the normal desktop. The
  v4.2.2.4–v4.2.2.10 builds include verified exact-build profiles for the
  five support files that earlier builds left unchanged.
- The real CC 6.11.1.1.9 package was identified and its ContainerBL/HDPIM
  6.11.1.6 profiles were added and verified against the official binaries. A
  live CC 6.11.1.1.9 install could not be completed in the sandbox because
  Adobe's installer requires a sign-in; 4.9.0.515 is the legacy fallback.
- Migration rules for Premiere Pro, Media Encoder, Audition, Illustrator and
  InDesign are fixture-tested; check your installed layout if something looks
  missing. After Effects and Photoshop were checked against installed layouts.
- Some Adobe changes need new patch profiles. Unsupported builds stay
  unpatched and show the normal statuses; see
  [Patch statuses and logs](#patch-statuses-and-logs).
- `config.ini` must stay next to `GenP-Auto-engine.exe`. Keep your `.bak`
  backups when upgrading from older GenP versions; do not delete them to
  silence a warning.
- The current v4.2.2.10 release was not subjected to a fresh multi-GB Adobe
  E2E, live elevated UI clicks, or a silent installer install/uninstall test.
  See [docs/VERIFICATION.md](docs/VERIFICATION.md) section 22.

## Terms and credits

The installer shows the terms and conditions (AGB) and a Credits page before
installation, and installs them as `docs\AGB.txt` and `docs\CREDITS.txt`. The
source texts are in the repository:

- [AGB (Deutsch)](installer/AGB.de.txt) / [Terms and Conditions (English)](installer/AGB.en.txt)
- [Credits (Deutsch)](installer/CREDITS.de.txt) / [Credits (English)](installer/CREDITS.en.txt)

## Repository layout

| Path | Purpose |
|---|---|
| `work/GenP-v4.2.2-UI/` | Buildable AutoIt engine: `GenP-v4.2.2.au3` (entry, globals, main loop), `includes/` modules and embedded resources. |
| `ui/` | Tauri 2 desktop UI: `ui/web/` (HTML/CSS/JS modules) and `ui/src-tauri/` (Rust bridge); built as `GenP-Auto.exe` and bundled by the installer. |
| `installer/` | Inno Setup installer script, AGB texts and Credits texts. |
| `Topaz/` | Topaz product/model catalogues and custom patch packs (not needed for Adobe patching). |
| `work/screenshots/` | UI screenshots (embedded in this README). |
| `analysis/` | Research, verification scripts and test helpers. |
| `docs/` | Build, compatibility, downloader, patch-status, plugin feasibility, UI, Topaz and verification notes. |
| `GenP-Auto/` | Local release folder (runtime files only). |

The release binaries and archives are not tracked in Git; they are published
through GitHub Releases. Build and test procedure:
[docs/BUILD.md](docs/BUILD.md). Documentation index:
[docs/README.md](docs/README.md). Current work state and next steps:
[HANDOFF.md](HANDOFF.md).

## Credits

- **Pyno (painsko)** — UI redesign, automated Adobe download/install flow,
  migration engine and rules, automatic patch-after-install, release and
  maintenance.
- **Uncia** — original GenP.
- The GenP/CGP communities, **MP79/MP7909** (embedded Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
