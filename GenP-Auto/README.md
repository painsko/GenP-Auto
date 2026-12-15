# GenP-Auto v4.2.2.5

GenP-Auto is a community build of GenP for Windows. It patches Adobe Creative
Cloud apps and adds one automated workflow: **download, install, migrate
plugins and presets, then patch the new app**.

> This release continues the v4.2.2 automated chain: after the embedded
> downloader finishes, GenP-Auto fetches the missing `Application.json` files
> and packages and stages Adobe's `Set-up.exe`, `packages` and `resources`.
> The completion dialog closes itself after a successful install and the
> automatic patch starts without a tab switch; when it finishes, GenP-Auto
> returns to the Downloads tab. v4.2.2.5 merges all development branches: it
> adds an in-app update check against GitHub releases, Adobe Downloads cleanup
> with a pre-download free-space check, verified exact-build profiles for the
> remaining After Effects 27.0.1 support files, and full-scope automatic
> patching including the automatic continuation after a manual installer run.

> **For educational and research purposes only.**
> This is an unofficial community project and is not affiliated with Adobe.
> Use it at your own risk and only with software you are allowed to modify.

## Files in this folder

- `GenP-Auto.exe` - start this file as administrator.
- `config.ini` - patch configuration. Keep it next to the EXE.
- `README.md` - this quick start, notes and credits.

The window/tray icon is embedded in `GenP-Auto.exe`; no separate icon file is
needed.

Extract all files into one writable folder (for example
`C:\Tools\GenP-Auto`). Do not run the EXE directly from inside the ZIP.

## Requirements

- Windows 10 or 11, 64-bit.
- Administrator rights (Windows asks for permission when the EXE starts).
- Internet access for the live app list and Adobe downloads.
- Enough free disk space for the Adobe installer sets (several GB).

## Quick start

### 1. Patch already installed apps

1. Start `GenP-Auto.exe` as administrator.
2. Open the **Main** tab and press **Search**.
3. Select the files you want to patch and press **Patch**.
4. Wait until the status shows completion. A `.bak` backup is created before a
   file is changed.

### 2. Download, install, migrate and patch automatically

1. Open the **Downloads** tab.
2. Choose the app (After Effects, Photoshop, Premiere Pro, Media Encoder,
   Illustrator, InDesign, Audition, ...), the version and the language.
3. Press **Download && install**.
4. GenP-Auto downloads the app packages and completes any missing Adobe
   installer data, installs the app silently into `C:\Program Files\Adobe`,
   copies plugins and user presets/scripts from older versions, then patches
   every unpatched Adobe file it can find automatically (the new app plus
   shared Adobe components and other installed Adobe apps).
5. No extra step is needed. After a successful install GenP-Auto closes the
   task dialog itself, starts the queued patch, and returns to the Downloads
   tab with the patch result. The full log remains on the **Log** tab.

Use these buttons when needed:

- **Download only** - keep the installer set in `Adobe Downloads` next to the
  EXE and install it later.
- **Refresh list** - reload the app versions from Adobe's live manifest.
- **Open folder** - open the `Adobe Downloads` folder.
- **Run installer manually** - start `Set-up.exe` from the newest downloaded
  installer set in its normal window. Close all Adobe apps first. When the
  installer window closes, GenP-Auto automatically migrates plugins/presets
  and patches everything it can find.
- **Console** - open the advanced downloader console.
- **Migrate plugins && presets** - copy plugins/presets from older installed
  versions without downloading or patching.
- **Open migration log** - show what was copied, backed up or skipped.
- **Clean up downloads** - show the disk space used by `Adobe Downloads` and
  remove downloaded installer sources. The installer framework cache is kept.
- **Check updates** (header) - check GitHub for a newer GenP-Auto release; a
  newer release is also shown there automatically after the startup check.

## Notes

- Downloads are stored in `Adobe Downloads` next to the EXE. A cancelled
  download continues with completed packages on the next run.
- The **Options** tab has **Delete installer sources after a successful
  install** (off by default). Before any download, GenP-Auto checks free disk
  space for the planned packages plus a reserve.
- After the downloader finishes, GenP-Auto completes the installer folder with
  the missing `Application.json` files and packages and with Adobe's
  `Set-up.exe` + `packages` + `resources`. The installer-set download is about
  178 MiB and is cached for future installs.
- If **Download && install** fails with an Adobe installer exit code, the
  download is still complete. Close all Adobe apps (including older After
  Effects versions that are rendering), then use **Run installer manually**;
  do not download the multi-GB set again.
- Keep `GenP-Auto.exe` and `config.ini` together. Do not copy an old
  `patch_states.ini` from another GenP version into this folder; let GenP-Auto
  create a fresh baseline.
- The EXE is unsigned. Windows SmartScreen may warn you; choose **More info** ->
  **Run anyway** only if you downloaded the file from the official repository.
- The legacy startup "System Notice" self-hash popup and the spoofed
  "Not Official" window title are removed; GenP-Auto starts directly with its
  normal title.
- Creative Cloud Desktop 6.11.0 and 6.11.1 are supported. The v4.2.2 update set
  also includes the 2027 app profiles. v4.2.2.5 includes exact profiles for the
  real CC 6.11.1.1.9 package (ContainerBL/HDPIM 6.11.1.6), verified against
  the official binaries; a live CC 6.11.1.1.9 install could not be tested in
  the sandbox because Adobe's installer requires a sign-in. The old 4.9.0.515
  fallback is kept as a legacy profile.
- Automatic patching scans the full Adobe scope: the configured root,
  `Program Files\Adobe` and `Common Files\Adobe`, plus a custom install root.
  When a manually started installer exits, GenP-Auto automatically runs the
  migration and prepares the automatic patch.
- The startup update check contacts GitHub's public releases API. Set
  `CheckForUpdates=0` under `[Options]` in `config.ini` to disable it; the
  **Check updates** link still works for a manual check.
- Migration rules cover After Effects, Photoshop, Premiere Pro, Media Encoder,
  Audition, Illustrator and InDesign. Lightroom Classic uses shared user
  folders and needs no per-version migration. For After Effects 27 the
  migration also carries over third-party folders under `Support Files\Presets`
  and non-built-in top-level preset folders, plus third-party scripts from
  `Scripts\Startup` and `Scripts\Shutdown` (for example the Video Copilot /
  FX Console panel and presets).
- The repository also contains the new Tauri 2 frontend source in `clara/`
  (Home, Install, Options, Pop-up fixes, Help, Log). It is not part of this
  release archive and is built separately with Cargo; see `clara/README.md`
  in the repository. The classic window and all patching/download logic are
  unchanged and stay in `GenP-Auto.exe`.
- The full automated download -> install -> automatic patch chain was verified
  with After Effects 27.0.1 in a clean Windows Sandbox on 2026-12-15, and on a
  normal Windows desktop on the same day (download, silent install, migration,
  automatic patch, then a working After Effects 27.0.1 start). The five After
  Effects 27.0.1.10 support files (`dvaappsupport.dll`, `RuntimeInstaller.dll`,
  `SweetPeaSupport.dll`, UXP `5.js` and `desktop.js`) now have verified
  exact-build profiles. Test the full flow on your own machine before relying
  on it for other apps.
- Some Adobe updates may need new patch profiles. Unsupported builds stay
  unpatched and show the normal Search/Patch status.

## Links

- Repository: https://github.com/leg1tfx/GenP-Auto
- Releases: https://github.com/leg1tfx/GenP-Auto/releases
- Build and verification notes: `docs/BUILD.md` and `docs/VERIFICATION.md` in
  the repository.

## Credits

- **Pyno (leg1tfx)** - UI redesign, automated Adobe download/install flow,
  migration engine and rules, automatic patch-after-install, release and
  maintenance.
- **Uncia** - original GenP.
- The GenP/CGP communities, **MP79/MP7909** (embedded Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
