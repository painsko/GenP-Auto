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

The current pre-release is the
[v4.2.2.1 beta hotfix](https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2.1),
which makes the manual installer fallback visible when Adobe's automatic
silent installation fails.

The release contains the tool plus a short usage README:

- `GenP-Auto.exe`
- `config.ini`
- `Skull.ico`
- `README.md` - quick start, notes and credits

Extract all files into the same writable folder and start `GenP-Auto.exe` as
administrator. No installer is required.

## Quick start

1. **Classic patching:** open the **Main** tab, press **Search**, select the
   Adobe files you want and press **Patch**.
2. **Automated workflow:** open the **Downloads** tab:
   - choose the app (After Effects, Photoshop, Premiere Pro, Media Encoder,
     Illustrator, InDesign, Audition, ...), the version and the language;
   - press **Download && install**. GenP-Auto downloads the installer set,
     installs the app silently, migrates plugins and user presets/scripts from
     older versions, and queues the new app files for patching. If the silent
     installation fails, close all Adobe apps and use **Run installer
     manually** on the Downloads tab; the installer set is already complete.
3. **Download only** keeps the installer set in `Adobe Downloads` next to the
   EXE for a later manual install. **Refresh list** reloads the app versions
   from Adobe's manifest. **Open folder** opens the download folder.
   **Run installer manually** starts the newest downloaded `setup.exe` in its
   normal window.
4. **Migrate plugins && presets** runs the migration on its own for already
   installed old/new versions. **Open migration log** shows what was copied,
   backed up or skipped.

Downloads are staged in `Adobe Downloads` next to the EXE. A cancelled download
reuses completed packages on the next run.

## Features

- Automated download and silent install of Adobe apps via the embedded Adobe
  Previous Version Downloader (OVD), with overall progress and Cancel.
- Automatic patching of newly installed apps after install and migration.
- Visible manual fallback when Adobe's silent installer fails: the failure
  dialog and the Downloads tab explain how to run `setup.exe` yourself.
- Plugin and preset migration for After Effects, Photoshop, Premiere Pro,
  Media Encoder, Audition, Illustrator and InDesign; Lightroom Classic uses
  shared user folders and needs no per-version migration.
- Support for Creative Cloud Desktop 6.11.0 and a version-specific 6.11.1
  fallback, plus the 2027 app profiles from the v4.2.2 update set.
- Redesigned UI with a Downloads tab, clearer Options cards, progress display
  and a monospace log with Copy and Diagnostics.
- External links open in your normal desktop browser, not from the elevated
  process.

## Requirements

- Windows 10/11 (x64), starting `GenP-Auto.exe` as administrator.
- Internet access for Adobe downloads and the live version list.
- A writable folder for the three release files and the `Adobe Downloads`
  cache.

## Notes and limits

- The release is unsigned, so Windows SmartScreen may warn about the EXE.
- The embedded OVD is the GenP v4.2.1 downloader. It reports
  `DOWNLOAD COMPLETE` and stages `setup.exe` plus `products\...`; GenP-Auto
  accepts that layout as well as the newer `Set-up.exe` + `packages` +
  `resources` layout.
- A complete automated download -> install -> migrate -> patch run should still
  be confirmed on your own machine or a clean VM. The real After Effects 27.0.1
  download was tested successfully.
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
