# GenP-Auto v4.2.2.3 (beta)

GenP-Auto is a community build of GenP for Windows. It patches Adobe Creative
Cloud apps and adds one automated workflow: **download, install, migrate
plugins and presets, then patch the new app**.

> **Beta:** this pre-release for the v4.2.2 line completes the silent install
> chain for real Adobe packages and patches the new app fully automatically.
> After the embedded downloader finishes, GenP-Auto fetches the missing
> `Application.json` files and packages and stages Adobe's `Set-up.exe`,
> `packages` and `resources`. The completion dialog closes itself after a
> successful install and the automatic patch starts without a tab switch;
> when it finishes, GenP-Auto returns to the Downloads tab (now the second
> tab). Existing v4.2.2.1 downloads are completed in place. Close all Adobe
> apps first; if the automatic install still fails, **Run installer manually**
> starts the completed `Set-up.exe`.

> **For educational and research purposes only.**
> This is an unofficial community project and is not affiliated with Adobe.
> Use it at your own risk and only with software you are allowed to modify.

## Files in this folder

- `GenP-Auto.exe` - start this file as administrator.
- `config.ini` - patch configuration. Keep it next to the EXE.
- `Skull.ico` - window and tray icon. Keep it next to the EXE.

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
   the newly installed app automatically.
5. No extra step is needed. After a successful install GenP-Auto closes the
   task dialog itself, starts the queued patch, and returns to the Downloads
   tab with the patch result. The full log remains on the **Log** tab.

Use these buttons when needed:

- **Download only** - keep the installer set in `Adobe Downloads` next to the
  EXE and install it later.
- **Refresh list** - reload the app versions from Adobe's live manifest.
- **Open folder** - open the `Adobe Downloads` folder.
- **Run installer manually** - start `Set-up.exe` from the newest downloaded
  installer set in its normal window. Close all Adobe apps first; after
  installation, use **Search** and **Patch** on the **Main** tab.
- **Console** - open the advanced downloader console.
- **Migrate plugins && presets** - copy plugins/presets from older installed
  versions without downloading or patching.
- **Open migration log** - show what was copied, backed up or skipped.

## Notes

- Downloads are stored in `Adobe Downloads` next to the EXE. A cancelled
  download continues with completed packages on the next run.
- After the downloader finishes, GenP-Auto completes the installer folder with
  the missing `Application.json` files and packages and with Adobe's
  `Set-up.exe` + `packages` + `resources`. The installer-set download is about
  178 MiB and is cached for future installs.
- If **Download && install** fails with an Adobe installer exit code, the
  download is still complete. Close all Adobe apps (including older After
  Effects versions that are rendering), then use **Run installer manually**;
  do not download the multi-GB set again.
- Keep `GenP-Auto.exe`, `config.ini` and `Skull.ico` together. Do not copy an old
  `patch_states.ini` from another GenP version into this folder; let GenP-Auto
  create a fresh baseline.
- The EXE is unsigned. Windows SmartScreen may warn you; choose **More info** ->
  **Run anyway** only if you downloaded the file from the official repository.
- Creative Cloud Desktop 6.11.0 and 6.11.1 are supported. The v4.2.2 update set
  also includes the 2027 app profiles.
- Migration rules cover After Effects, Photoshop, Premiere Pro, Media Encoder,
  Audition, Illustrator and InDesign. Lightroom Classic uses shared user
  folders and needs no per-version migration.
- The full automated download -> install -> automatic patch chain was verified
  with After Effects 27.0.1 in a clean Windows Sandbox on 2026-12-15, and on a
  normal Windows desktop on the same day (download, silent install, migration,
  automatic patch, then a working After Effects 27.0.1 start). Some support
  files with unverified exact builds are intentionally left unchanged. Test
  the full flow on your own machine before relying on it for other apps.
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
