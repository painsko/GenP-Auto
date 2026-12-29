# GenP-Auto

GenP-Auto is a Windows desktop tool for a single Adobe workflow: download an
Adobe app, install it, migrate existing plugins and presets, then patch it.
A separate page handles Topaz Video 1.8.0 with its AI model packages and Topaz
Photo 1.8.2. The project is an unofficial community build and is not
affiliated with Adobe or Topaz Labs.

![GenP-Auto Home in the light Tauri UI](work/screenshots/ui-home-4.2.2.7-light.png)

> **For educational and research purposes only.** Use it only with software you
> are allowed to modify. The EXEs and installer are unsigned.

## Features

- Guide an Adobe install from download to patch, with live progress, a manual
  installer fallback, and automatic migration and patching afterwards. Acrobat
  uses Adobe's official unified installer; Creative Cloud itself is installed
  from Adobe's website.
- Patch installed Adobe apps with verified build profiles. Unsupported builds
  stay unpatched and are reported per file instead of being changed blindly.
  Recent coverage includes the Acrobat 26.3.22210.0 and 26.3.22075.0 sets with
  their NGL helpers (1.17.0.7 and 1.17.0.4), the Photoshop Elements 27.0.0.0
  editor, Photoshop 2026 27.2.0.15 and Photoshop 2027 28.1.0.12.
- Review per-app build coverage on the in-app **App support** page and report
  an unsupported or broken build with the prefilled issue action.
- Migrate existing plugins and presets for supported Adobe apps. After Effects
  migration also covers third-party preset folders and startup/shutdown scripts.
- Stop the After Effects 27 Genuine alert with the verified exact-build fix,
  and apply pop-up fixes from the app: Hosts, WinTrust, Proxy, Firewall, and
  AGS. The Hosts update still starts the per-session Genuine-alert watchdog
  as a fallback for other builds; run it again after a reboot.
- Install and patch Topaz Video 1.8.0 or Topaz Photo 1.8.2. Topaz Video also
  has direct Neuroserver model downloads with pinned ETag and size checks.
- Install, patch or restore supported plugin suites on the **Plugins** page:
  Maxon App, Red Giant, Cinema 4D, Sapphire 2027 and Continuum 2027. Suite
  cards show host support, state and a combined Install action.
- Use the Tauri 2 UI for daily work or open the classic tabbed window for
  advanced downloader controls, logs, and the full option set.

## Download and installation

Get the newest packages from the
[GitHub Releases page](https://github.com/painsko/GenP-Auto/releases). The
current release is
[v4.2.2.20](https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.20).

| Package | Use it for |
|---|---|
| `GenP-Auto-Setup-v4.2.2.20.exe` | Per-user installation in `%LOCALAPPDATA%\Programs\GenP-Auto`, with Start Menu shortcuts and an uninstaller. The wizard itself needs no administrator rights. |
| `GenP-Auto-v4.2.2.20.zip` | Portable use. Extract it to a writable folder and keep `GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\`, `Plugins\`, and `README.md` together. |

v4.2.2.20 follows up the reports from v4.2.2.19. Photoshop 2027 28.1.0.12,
Illustrator 31.0.1.8 and Lightroom Classic 16.0.1.1 now use pattern lists that
reproduce GenP 4.2.1's large-file patch results (issues #18, #20 and #25).
Affected users must restore `Photoshop.exe`, `Illustrator.exe` or
`Lightroom.exe` from its `.bak` before patching again. The package completion
script now reads Adobe's `Application.json` as UTF-8, fixing the reproduced
`Invalid JSON primitive` preparation failure (issue #22). GenP-Auto no longer
stops its own process during Adobe process cleanup when it runs from an
Adobe-named folder (issue #31). Acrobat now downloads through Adobe's official
unified installer path with resume and manual fallback (issue #29). Creative
Cloud itself is no longer offered in the downloader and is installed from
Adobe's website (issue #30). It includes everything from v4.2.2.19 and earlier
releases: the Photoshop profiles, WinTrust guard, **Plugins** page, Tiefblau
theme and earlier download fixes. Issues and feedback are welcome in the
[issue tracker](https://github.com/painsko/GenP-Auto/issues); please include
the version and your steps or logs.

Start `GenP-Auto.exe` as administrator. It needs Windows 10/11 x64, Microsoft
Edge WebView2 Runtime, internet access for downloads and update checks, and
enough free disk space for downloaded Adobe packages. Release notes for this
version are in
[docs/RELEASE_NOTES_v4.2.2.20.md](docs/RELEASE_NOTES_v4.2.2.20.md). The
[installed user guide](GenP-Auto/README.md) describes the shipped build and
its files.

### Uninstall

The installer registers an uninstaller under Windows **Installed apps** and
adds **Uninstall GenP-Auto** to the Start Menu group. It removes the installed
program files and shortcuts. An interactive uninstall asks whether to also
remove app-generated downloads, logs, state files and the WebView cache;
**No** is the default and keeps them. Cleanup only removes known GenP-Auto
paths, so a custom install folder with unrelated files is preserved.

For an unattended full cleanup, run the generated uninstaller with
`/PURGEDATA`:

```powershell
& "$env:LOCALAPPDATA\Programs\GenP-Auto\unins000.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /PURGEDATA
```

Omit `/PURGEDATA` to keep downloads, logs, state files and cached data. The
bundled uninstaller includes this prompt in v4.2.2.20.

## Supported Adobe app versions

These are the newest Adobe builds with a verified patch profile. **Current**
means an exact original/patch profile exists for that version; **Older only**
means only the listed older builds are covered; **Limited** means a profile
exists but the app still requires an online Adobe subscription and does not
run with the local patch. The table shows build coverage, not a live test of
every app. The same list is in the app under **Support > App support**; apps
without a profile and the technical details are in
[docs/ADOBE_APP_BUILD_SUPPORT.md](docs/ADOBE_APP_BUILD_SUPPORT.md).

| App | Patch | Version |
|---|---|---|
| After Effects | Current | 27.0.1.10 |
| After Effects Beta | Current | 27.1.0.70 |
| Photoshop | Current | 28.1.0.12, 28.0.1.8, 27.2.0.15 |
| Photoshop Beta | Current | 28.2.0.3774 |
| Premiere Pro | Current | 27.0.1.7 |
| Premiere Pro Beta | Current | 27.1.0.72 |
| Media Encoder | Current | 27.0.1.6 |
| Media Encoder Beta | Current | 27.1.0.71 |
| Illustrator | Current | 31.0.1.8 |
| InDesign | Current | 22.0.1.10 |
| Lightroom | Limited | 10.0.1.0 |
| Lightroom Classic | Older only | 15.6.0.2, 16.0.0.13, 16.0.1.1 |
| Photoshop Elements | Current | 27.0.0.0 |
| Acrobat | Current | 26.3.22210.0, 26.3.22075.0, 1.17.0.7, 1.17.0.4 |

**Limited** applies to the cloud-based Lightroom (Adobe Lightroom CC). Its
10.0.1.0 profile patches `lightroom.exe`, but the app still opens Adobe's
online NGL subscription check and cannot be used as patched (issue #14). Use
Lightroom Classic instead.

Creative Cloud Desktop has separate code-level profiles (6.11.1.1.9 binary
verified, no live install test); see
[docs/COMPATIBILITY.md](docs/COMPATIBILITY.md). If your build is not listed,
GenP-Auto leaves its files unchanged and reports them as not verified or
skipped. Topaz Video 1.8.0 and Topaz Photo 1.8.2 are covered separately on the
[Topaz page](#topaz).

## Quick start

1. **Home:** Start `GenP-Auto.exe` as administrator. It scans installed Adobe
   apps automatically. Select apps with their cards or circular checkmark,
   then choose **Patch selected** or **Patch all**. **Check again** rescans.
2. **Install:** Open **Install**, select an app, version, and language, and
   optionally change **Install location** (default `C:\Program Files\Adobe`)
   with the folder picker or by typing the parent folder, then choose
   **Install & patch**. The wizard runs Download, Installer data, Install,
   Migrate, Patch, and Done. On failure, use **Try again** or
   **Open full window**. Acrobat uses Adobe's official unified installer;
   Creative Cloud itself is installed from Adobe's website.
3. **Check the result:** Read the **Last patch run** card. If files remain,
   choose **Open full log** and read the per-file reason. A `.bak` backup is
   created before a file is changed.
4. **Adjust:** Use **Options** for supported `config.ini` settings and
   **Appearance** for System, Light, or Dark. Use **Pop-up fixes** for Hosts,
   WinTrust, Proxy, Firewall, and AGS controls.
5. **Topaz:** Use the **Topaz** page to download and install Topaz Video 1.8.0
   or Topaz Photo 1.8.2, apply or restore a patch, and for Topaz Video also
   download or register AI models. Close Topaz before changing its files.
   Topaz Photo's installer downloads its own model set; those models are not
   listed on the page.
6. **Get help:** **App support** lists covered app builds. **Help / Log**
   contains quick answers, links, credits, update checks, and recent engine
   activity. **Open full window** starts the classic window with the advanced
   controls.

## Patch status and safety

Home counts a file under **Needs patching** only when it is an original file
or a changed file that the patch engine can try. Files with no verified patch
for the installed build appear under **Not verified** or **Unsupported build**
instead of being counted as required work. The engine remembers no-match
results in the `[Unverified]` section of `patch_states.ini`, keyed by file
hash, patching configuration, and engine version.

The log is the source of truth for each file. If it reports a failed rollback
or a changed backup, stop and restore the original from its `.bak` or reinstall
that Adobe app. Do not delete `.bak` files to hide a warning. The complete
status and log-message reference is in
[docs/PATCH_STATUS.md](docs/PATCH_STATUS.md).

## Configuration

Keep `config.ini` next to `GenP-Auto-engine.exe`. The **Options** screen writes
supported settings immediately; the UI theme is stored separately in the
app's WebView settings. An installer upgrade backs up the existing
`config.ini` and merges the saved `[Options]` values and custom Adobe/WinTrust
paths into the new configuration. Keep separate state files such as
`patch_states.ini` and custom hosts lists when upgrading.

The **Install location** field writes the chosen Adobe parent folder to
`[Options] InstallDir` before the install starts. The default is
`C:\Program Files\Adobe`. GenP-Auto writes this folder into Adobe's generated
`products\driver.xml`, uses it for installed-folder detection and migration,
and includes it in later scans. The classic full window's installer fallback
uses the same setting.

## Development

Read [AGENTS.md](AGENTS.md) first for the working rules, then
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the component map and
[docs/BUILD.md](docs/BUILD.md) for the complete toolchain and build traps.

The main stack is an AutoIt 3.3.16.1 engine, a Tauri 2 desktop UI with plain
JavaScript modules and a Rust host, an Inno Setup 7.1.1 installer, and
Python/Node verification scripts. You need Windows, AutoIt, Rust with the MSVC
toolchain, Inno Setup 7.1.1, Python 3.12 or newer, and Node.js. The web UI has
no npm dependencies and needs no build step. Local AutoIt and Inno Setup
installs live under the ignored `tools/` folder.

Run these commands from the repository root in Windows PowerShell:

```powershell
# Fast checks: syntax, Python and Node tests, and documentation links
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1

# CI-style check: also rebuild the test EXE and the source EXE
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1 -BuildTestExe -BuildSourceExe

# Build the engine, Tauri UI, installer, and portable ZIP (release work only)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_release.ps1
```

Fixture-dependent checks are skipped unless the ignored fixtures exist.
`-Strict` turns those skips into failures on a fully provisioned machine.
`-IncludeUiTest` is opt-in because it drives the real mouse on an interactive
desktop. The full test list is in the header of
[analysis/run_fast_checks.ps1](analysis/run_fast_checks.ps1) and the evidence
history is in [docs/VERIFICATION.md](docs/VERIFICATION.md). For UI development,
see [ui/README.md](ui/README.md).

```text
ui/                         Tauri 2 UI: web frontend and Rust host
work/GenP-v4.2.2-UI/        Canonical AutoIt engine source, config, resources
work/GenP-v4.2.2-UI/includes/  Engine feature modules (patch, install, Topaz, UI)
installer/                  Inno Setup script, terms, and credits
Topaz/                      Topaz catalogues and the Video 1.8.0 / Photo 1.8.2 patch packs
analysis/                   Build, migration, patch, and verification scripts
docs/                       Architecture, build, compatibility, and test evidence
GenP-Auto/                  Release inputs and binaries; do not edit by accident
```

## Known issues and limits

The [supported Adobe app versions](#supported-adobe-app-versions) table shows
the newest covered builds. Per-app build coverage and evidence levels are
listed in [docs/ADOBE_APP_BUILD_SUPPORT.md](docs/ADOBE_APP_BUILD_SUPPORT.md).
The plan for fast validation of new builds is in
[docs/ADOBE_BUILD_VALIDATION_PLAN.md](docs/ADOBE_BUILD_VALIDATION_PLAN.md).
Phase 1 of that plan is implemented as
`python analysis\adobe_build_probe.py explain --scan <scan.json>`.

- The v4.2.2.20 packages were not exercised in a fresh multi-GB Adobe
  download-to-patch run, a full live elevated UI click-through, or a silent
  installer install/uninstall run. See [docs/VERIFICATION.md](docs/VERIFICATION.md).
- The code fix for [GitHub issue #6](https://github.com/painsko/GenP-Auto/issues/6)
  is included; reporter confirmation remains open.
- After Effects 27.0.1.10's **Adobe Genuine Service Alert** is fixed at its
  source: patch After Effects 2027 with v4.2.2.20 and restart it. The fix
  disables the popup scheduler in `jpeg_wrapper.dll` for this exact build.
  Other builds still rely on the hosts update and per-session watchdog
  fallback. A literal five-day wall-clock test was not run; the alert page
  uses fixed text and no local countdown string was found.
- Creative Cloud 6.11.1.1.9 profiles are binary-verified, but a live install
  and launch is blocked at Adobe's installer sign-in. The 4.9.0.515 fallback is
  binary-verified too. After Effects 27.0.1 is the main app tested end to end.
- Topaz support covers Video 1.8.0 and Photo 1.8.2. Gigapixel AI is not
  included. Topaz Photo's image processing/export, built-in updater, uninstall
  and plugin paths were not tested, and its models are not managed by the
  Topaz page. Processing and exporting video with the installed Starlight
  mini model remains unverified.
- The **Plugins** page manages the supported Maxon / Red Giant and Boris FX
  suites from `Plugins\catalog.ini`. The separate third-party plugin download
  store is a design proposal only. See
  [docs/PLUGIN_DOWNLOADS.md](docs/PLUGIN_DOWNLOADS.md).
- The installer and EXEs are unsigned, so Windows SmartScreen may warn.

## Support, credits, and license

Use the [issue tracker](https://github.com/painsko/GenP-Auto/issues) for bug
reports and the [releases page](https://github.com/painsko/GenP-Auto/releases)
for downloads. The complete documentation index is
[docs/README.md](docs/README.md); current work state is in
[HANDOFF.md](HANDOFF.md).

- **Pyno (painsko):** UI redesign, automated Adobe workflow, migration,
  patching, releases, and maintenance.
- **Uncia:** original GenP.
- **MP79/MP7909**, **TheMythologist**, and upstream contributors referenced in
  the source.
- The GenP and CGP communities.

Terms and credits shown by the installer are in
[installer/AGB.en.txt](installer/AGB.en.txt),
[installer/AGB.de.txt](installer/AGB.de.txt),
[installer/CREDITS.en.txt](installer/CREDITS.en.txt), and
[installer/CREDITS.de.txt](installer/CREDITS.de.txt). This repository contains
no repository-level license file; the installer terms and the licenses of
bundled third-party components apply to their respective parts.
