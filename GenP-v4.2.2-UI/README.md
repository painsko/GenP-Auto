# GenP v4.2.2 - Modern UI Community Build

This build continues the GenP v4.2.1 AutoIt source line using the maintained
v4.2.2 community update set, with a redesigned interface and an automated
Adobe app download, install and migration flow added on top.

## Run

Keep `config.ini` and `Skull.ico` next to `GenP-v4.2.2-UI.exe` in a writable
folder. Start the EXE as administrator, press **Search**, select the wanted
files and press **Patch**.

## UI changes

- New compact 1.5 second splash screen.
- Dark title/header band with monogram logo, version and consolidated links.
- Rebuilt Main tab layout, spacing, progress bars and action buttons.
- Options tab reorganised into white cards with clearer labels.
- Tool tabs use a consistent card/action layout with tooltips.
- Downloads tab (in front of Log) with human-readable app names, version and
  language selection, download/install controls and one-click migration.
- Fixed click-through handling: decorative card/header labels no longer sit
  above controls in the hit-test order, so the Downloads dropdowns and the
  top-right Wiki, Stoat and Source/issues links are clickable.
- Header links are now underlined and carry tooltips. The "Before You Update"
  notice uses the same dark brand header, a clean white card and modern buttons,
  is centred on the main window, and keeps only its issue-report link clickable.
- External links are opened through the normal desktop shell context instead of
  from GenP's elevated process. This avoids Chromium-based browsers such as
  Brave crashing with `0x80000003` when a link is clicked from an
  administrator session.
- Log tab uses a monospace font and clearer Copy / Diagnostics buttons.

## Creative Cloud / app compatibility

- Signature and profile set from the GenP v4.2.2 community source:
  84 target files, 86 custom pattern sets, 241 patch definitions, 11 exact
  build profiles.
- Verified against Adobe Creative Cloud Desktop **6.11.0.478.6** (the installed
  version in `patch_states.ini` is **6.11.0.479**). All relevant v4.2.2
  signatures matched the official package's `AppsPanelBL.dll`,
  `ContainerBL.dll` and `HDPIM.dll`.
- **Creative Cloud 6.11.1 (component files 4.9.0.515) support added.** GenP now
  detects the 6.11.1 binaries by version and applies the generic `Acc2` /
  `Acc3` sites that the official GenP v4.2.1 config uses (the GenP wiki
  compatibility list, updated 2026-12-13, lists CC 6.11.1.1.9 as supported by
  v4.2.1). Verified by pattern checks and SHA-256 original/patched profiles for
  `AppsPanelBL.dll`, `ContainerBL.dll` and both `HDPIM.dll` variants; no live
  6.11.1 Creative Cloud shell test was possible in this environment.
- Includes the 2027 app profiles shipped with the v4.2.2 update set
  (Photoshop 2027 UXP target and AE / Premiere Pro / Media Encoder 27
  profiles).

## Downloading, installing and migrating apps

Open the **Downloads** tab.

1. Choose the app by its normal name (After Effects, Photoshop, Premiere Pro,
   Media Encoder, Illustrator, ...), the version and the language. Version lists
   are loaded from Adobe's live product manifest.
2. **Download && install** downloads the packages with the embedded Adobe
   downloader without showing a console, installs the app with Adobe's own
   `Set-up.exe` (silent mode, target `C:\Program Files\Adobe`), then migrates
   plugins and presets from the previous installed version.
3. **Download only** keeps the installer set for a later manual run. **Refresh
   list** reloads the manifest. **Open folder** opens `Adobe Downloads` next to
   the EXE. **Console** opens the advanced interactive downloader console.
4. **Migrate plugins && presets** runs the migration on its own for already
   installed old/new versions. **Open migration log** shows every copied,
   backed-up and skipped file.

Progress and a live log are shown in a dialog; downloading and installation can
be cancelled. Downloads are staged in `Adobe Downloads` next to the EXE.

Migration currently covers:

- **After Effects:** third-party entries in `Support Files\Plug-ins`
  (Adobe folders such as `(AdobePSL)`, `Cineware by Maxon`, `Effects`,
  `Extensions`, `Format` and `Keyframe` are skipped), third-party ScriptUI
  panels, user scripts and presets under `%APPDATA%\Adobe\After Effects`, and
  `Documents\Adobe\After Effects ...\User Presets`.
- **Photoshop:** third-party entries in the app's `Plug-ins` folder and user
  presets under `%APPDATA%\Adobe\Adobe Photoshop ...\Presets`.

Files are matched by destination path, so an already-present plugin or preset
is never added a second time. Existing files are never overwritten unless the
incoming file is newer; a replaced file is first copied to a
`.genp-backup-YYYYMMDD-HHMMSS` backup. Identical files and destinations that
are the same age or newer are skipped. Every action is written to
`migration_log.txt` next to the EXE.

Notes:

- The downloader obtains Adobe's installer components (Set-up.exe plus its
  runtime packages) automatically. On the test network its fixed IPFS gateway
  was unreachable, so the complete multi-GB download and a real app installation
  could not be exercised end-to-end. The manifest list, the hidden downloader
  start/cancel path, the installer's `--silent=1` switch and the migration logic
  were verified separately.
- The downloader may fall back to English (US) when the requested language is
  not offered by a build; the dialog writes the actual language into the log.
- Patching a newly installed app is not part of the automated flow: after the
  install finishes, use **Search** and **Patch** on the Main tab as usual.

## Upgrading from 4.2.1

GenP 4.2.2 treats a 4.2.1 `patch_states.ini` as an older baseline. Keep your
`.bak` backups, start this build in its own folder, and allow it to create a
fresh baseline. Existing patched files can be recognised via their `.bak`
backups.

## Checks performed

- AutoIt3 syntax check (`Au3Check -q`): 0 errors / 0 warnings.
- Source `g_aExpectedCounts` matches the config section counts:
  TargetFiles 84, RuntimeInstallers 2, FirewallTrust 36, DefaultPatterns 1,
  CustomPatterns 86, ExactBuilds 11, Patches 241.
- Every pattern named in `[CustomPatterns]` exists in `[Patches]`.
- Creative Cloud 6.11.0 patterns still match; 6.11.1 `Acc2`/`Acc3` fallback
  matches 8 / 1 / 1 / 1 sites and the computed patched hashes equal the profiles
  in the source.
- Manifest helper parsed the saved Adobe v6 manifest (59 apps with Windows
  versions; Photoshop 28.0.1, After Effects 27.0.1, Premiere Pro 27.0.1,
  Media Encoder 27.0.1 and Illustrator 31.0.1 present).
- Hidden OVD download was started from the new UI (Photoshop 28.0.1) and
  cancelled from the GenP task dialog; no console window or prompt was needed.
- Migration fixture test passed for copy, identical skip, newer destination
  skip, backup+replace, built-in skip and dry-run modes.
- UI click-through regression passed with a real mouse click: the app dropdown
  opened, changed After Effects to Media Encoder, and the version dropdown
  filled from the live manifest (27.0.1). Only the three header links retain
  click notification; decorative labels no longer intercept clicks.
- UI polish was checked from the full-resource test build: the updated notice
  renders without clipped text, its title/labels are transparent to mouse
  input, and only the report-issues link keeps `SS_NOTIFY`.
- Final EXE: PE x64, `requireAdministrator` manifest, file version 4.2.2.0,
  valid 80-byte `GENP_SELFHASH_01` trailer, embedded resources present.

SHA-256 checksums are in `SHA256SUMS.txt`.

Derived from the GenP AutoIt source and community-maintained v4.2.2 update set.
Credits: Uncia, the GenP/CGP communities, MP79/MP7909, TheMythologist and the
upstream contributors referenced in the source.
