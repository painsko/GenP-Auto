# GenP-Auto v4.2.2

GenP-Auto is the GenP v4.2.2 community build with a redesigned interface and
one automated Adobe workflow: **download, install, migrate plugins and presets,
then patch the new app**. It is based on the GenP v4.2.2 AutoIt source and
community update set.

**Repository:** https://github.com/leg1tfx/GenP-Auto  
**Maintainer / credits:** UI redesign, automated download/install, migration,
auto-patch integration and maintenance by **Pyno**.

## Run

Keep `config.ini` and `Skull.ico` next to `GenP-Auto.exe` in a writable folder.
Start the EXE as administrator. Existing patching still works the classic way:
press **Search**, select the files and press **Patch**.

## Automated download, install, migrate and patch

Open the **Downloads** tab.

1. Choose the app by its normal name (After Effects, Photoshop, Premiere Pro,
   Media Encoder, Illustrator, InDesign, Audition, ...), the version and the
   language. Version lists are loaded from Adobe's live product manifest.
2. Press **Download && install**. GenP-Auto:
   - calculates the expected package size from Adobe's manifest and package
     data and shows an overall download progress bar with downloaded/total
     size;
   - downloads packages through the embedded Adobe Previous Version Downloader
     (OVD) without showing a console, with live log and Cancel;
   - checks the real OVD completion marker (`DOWNLOAD COMPLETE`) and the real
     installer layout (`setup.exe` plus `products\driver.xml`; the newer
     `Set-up.exe` + `packages` + `resources` layout is also accepted);
   - runs Adobe's own `setup.exe --silent=1` into `C:\Program Files\Adobe`;
   - migrates third-party plugins and user presets/scripts from older installed
     versions;
   - scans the newly installed app folder and queues the patch automatically.
     After closing the task dialog, patching starts on the Main tab.
3. **Download only** keeps the installer set for a later manual run.
   **Refresh list** reloads the manifest. **Open folder** opens
   `Adobe Downloads` next to the EXE. **Console** opens the advanced
   interactive downloader console.
4. **Migrate plugins && presets** runs migration on its own for already
   installed old/new versions. **Open migration log** shows every copied,
   backed-up and skipped file.

Downloads are staged in `Adobe Downloads` next to the EXE. A cancelled download
reuses completed packages on the next run (`--skipExisting`).

## Migration rules

Migration is built on a plan with `COPY`, `BACKUP_COPY`, `SKIP_IDENTICAL`,
`SKIP_NEWER` and `SKIP_BUILTIN` actions. Files are matched by destination path,
so existing files are not added a second time. A destination that is the same
age or newer is skipped; a newer source replaces an older destination only
after the old file is copied to `<name>.genp-backup-YYYYMMDD-HHMMSS`. Source
files are never modified. Every action goes to `migration_log.txt` next to the
EXE.

Currently covered:

- **After Effects:** third-party entries in `Support Files\Plug-ins`
  (Adobe folders such as `(AdobePSL)`, `Cineware by Maxon`, `Effects`,
  `Extensions`, `Format` and `Keyframe` are skipped), third-party ScriptUI
  panels, user scripts and presets under `%APPDATA%\Adobe\After Effects`, and
  `Documents\Adobe\After Effects <year>\User Presets`.
- **Photoshop:** third-party entries in the app's `Plug-ins` folder and user
  presets under `%APPDATA%\Adobe\Adobe Photoshop <year>\Presets`.
- **Premiere Pro:** `Documents\Adobe\Premiere Pro\<version>\Profile-*`
  (settings, workspaces, keyboard shortcuts and user presets) and
  `%APPDATA%\Adobe\Premiere Pro\<version>\Effect Presets and Custom Items.prfpset`.
- **Media Encoder:** `Documents\Adobe\Adobe Media Encoder\<version>` (user
  presets and profiles).
- **Audition:** `Support Files\Plug-ins` (third-party plugins placed there by
  installers such as the Loupedeck plugin) and
  `%APPDATA%\Adobe\Audition\<version>` (user presets and effect presets).
- **Illustrator:** custom scripts under `Presets\<locale>\Scripts`.
- **InDesign:** app-level `Scripts` plus user scripts under
  `%APPDATA%\Adobe\InDesign\Version <major.minor>\<locale>\Scripts`.
- **Lightroom Classic:** plugins (`%APPDATA%\Adobe\Lightroom\Modules`) and
  presets are stored in shared user folders, so no per-version migration is
  needed.

Shared CEP/UXP extensions and shared Premiere/Audition plug-in locations are
not copied; they stay available to every version. Rules for the additional
apps are verified with synthetic fixtures; the AE/PS rules were originally
verified against the installed layouts.

## Creative Cloud / app compatibility

- Signature and profile set from the GenP v4.2.2 community source: 84 target
  files, 86 custom pattern sets, 241 patch definitions, 11 exact build
  profiles.
- Verified against Adobe Creative Cloud Desktop **6.11.0.478.6** (installed
  version in `patch_states.ini`: **6.11.0.479**). All relevant v4.2.2
  signatures matched the official package's `AppsPanelBL.dll`,
  `ContainerBL.dll` and `HDPIM.dll`.
- **Creative Cloud 6.11.1 (component files 4.9.0.515) support added.** GenP-Auto
  detects the 6.11.1 binaries by version and applies the generic `Acc2` /
  `Acc3` sites from the official GenP v4.2.1 config. Verified by pattern checks
  and SHA-256 original/patched profiles for `AppsPanelBL.dll`, `ContainerBL.dll`
  and both `HDPIM.dll` variants; no live 6.11.1 Creative Cloud shell test was
  possible in this environment.
- Includes the 2027 app profiles shipped with the v4.2.2 update set.

## UI changes

- Compact 1.5 second splash screen and dark header with the GenP-Auto brand.
- Rebuilt Main tab layout, progress bars and action buttons.
- Options tab reorganised into cards with clearer labels.
- Downloads tab with human-readable app/version/language selectors, download and
  install, download-only, refresh, open folder, advanced console, migration and
  migration-log controls.
- Fixed click-through handling so decorative card/header labels no longer sit
  above controls; the Downloads dropdowns and top-right links are clickable.
- External links open through the normal desktop shell context instead of
  GenP-Auto's elevated process, avoiding Chromium-based browser crashes such as
  Brave `0x80000003`.
- Log tab uses a monospace font and clearer Copy / Diagnostics buttons.

## Notes and limits

- The embedded OVD is the GenP v4.2.1 OVD. Its downloader prints
  `DOWNLOAD COMPLETE` (not `DOWNLOAD COMPLETE - VERIFIED`) and stages
  `setup.exe` + `products\...`. GenP-Auto accepts that layout.
- A real After Effects 27.0.1 download (~4.66 GiB) completed successfully with
  the embedded OVD. The automated silent install, migration and auto-patch path
  was fixed afterwards based on that run; a complete end-to-end run should
  still be confirmed on the target machine.
- `--silent=1` was determined empirically for the embedded Adobe Installer
  6.5.0.348. The installer set may behave differently if Adobe changes it.
- The downloader may fall back to English (US) when the requested language is
  not offered by a build; the dialog writes the actual language into the log.
- The download progress total comes from Adobe's manifest, dependencies and
  application JSON. The OVD may skip a few tiny package entries, so the bar
  can stay just below 100% until completion; it is capped at 99% while running
  and reaches 100% when the downloader finishes.
- The release is unsigned; Windows Defender/SmartScreen behavior is not
  assessed.

## Upgrading from 4.2.1 / earlier builds

GenP 4.2.2 treats a 4.2.1 `patch_states.ini` as an older baseline. Keep your
`.bak` backups, start GenP-Auto in its own folder, and allow it to create a
fresh baseline. Existing patched files can be recognised via their `.bak`
backups.

## Checks performed

- AutoIt3 syntax check (`Au3Check -q`): 0 errors / 0 warnings.
- Source `g_aExpectedCounts` matches the config section counts: TargetFiles 84,
  RuntimeInstallers 2, FirewallTrust 36, DefaultPatterns 1, CustomPatterns 86,
  ExactBuilds 11, Patches 241.
- Every pattern named in `[CustomPatterns]` exists in `[Patches]`.
- Creative Cloud 6.11.0 patterns still match; 6.11.1 `Acc2`/`Acc3` fallback
  matches 8 / 1 / 1 / 1 sites and the computed patched hashes equal the profiles
  in the source.
- Manifest helper parsed the saved Adobe v6 manifest (59 apps with Windows
  versions; Photoshop 28.0.1, After Effects 27.0.1, Premiere Pro 27.0.1,
  Media Encoder 27.0.1 and Illustrator 31.0.1 present).
- Download-plan helper resolved After Effects 27.0.1 plus all dependencies to
  4,999,745,016 bytes, matching the actual downloaded package set.
- Workspace detection accepted the real OVD layout (`setup.exe` + `products\driver.xml`).
- Migration fixtures passed for After Effects, Photoshop, Premiere Pro, Media
  Encoder, Audition, Illustrator, InDesign and Lightroom Classic.
- Final EXE: PE x64, `requireAdministrator` manifest, file version 4.2.2.0,
  valid 80-byte `GENP_SELFHASH_01` trailer, embedded resources present.

SHA-256 checksums are in `SHA256SUMS.txt`.

## Credits

- **Pyno (leg1tfx)** - UI redesign, automated Adobe download/install flow,
  migration engine and rules, automatic patch-after-install, this release and
  maintenance.
- **Uncia** - original GenP.
- The GenP/CGP communities, **MP79/MP7909** (embedded Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
- GenP-Auto is an unofficial community build and is not affiliated with Adobe.
