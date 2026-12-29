# GenP-Auto v4.2.2.20

GenP-Auto is a community build of GenP for Windows. It patches Adobe Creative
Cloud apps and adds one automated workflow: **download, install, migrate
plugins and presets, then patch the new app**. A separate optional **Topaz**
page handles Topaz Video 1.8.0, its AI model packages and Topaz Photo 1.8.2.

> **v4.2.2.20:** GenP-Auto is installed with a Windows installer, and the
> same release also ships as a portable ZIP. The default
> window is the redesigned **Tauri 2 UI** (Home, Install, Topaz, Plugins, Options,
> Pop-up fixes, Help, App support, Log). It uses the included AutoIt engine for all
> patching, downloading, installation, migration and state. The classic
> tabbed window is still included as **Open full window** in
> `GenP-Auto-engine.exe`.

> **New in v4.2.2.20:** Photoshop 2027 28.1.0.12, Illustrator 31.0.1.8 and
> Lightroom Classic 16.0.1.1 now use pattern lists that reproduce GenP 4.2.1's
> large-file patch results (issues #18, #20 and #25). Restore the patched
> executable from its .bak before patching again. The package completion
> script reads Adobe's Application.json as UTF-8 (issue #22). Adobe process
> cleanup no longer stops GenP-Auto itself when it runs from an Adobe-named
> folder (issue #31). Acrobat downloads through Adobe's official unified
> installer path with resume and manual fallback (issue #29). Creative Cloud
> itself is installed from Adobe's website and is no longer listed in the
> downloader (issue #30). Issues and feedback are welcome at
> https://github.com/painsko/GenP-Auto/issues.

> **For educational and research purposes only.**
> This is an unofficial community project and is not affiliated with Adobe or
> Topaz Labs.
> Use it at your own risk and only with software you are allowed to modify.

## Installed files

The installer puts the app in `%LOCALAPPDATA%\Programs\GenP-Auto` for your
Windows user and adds a **GenP-Auto** group to your Start Menu. The installer
itself does not need administrator rights; `GenP-Auto.exe` asks for
administrator rights when it starts (patching and installing Adobe apps need
them).

- `GenP-Auto.exe` - start this file as administrator. This is the new default
  UI (Tauri 2).
- `GenP-Auto-engine.exe` - the AutoIt engine and the classic full window.
  `GenP-Auto.exe` starts it automatically; start it directly only when you
  want the classic window on its own.
- `config.ini` - patch configuration. Keep it next to `GenP-Auto-engine.exe`.
- `Topaz\` - Topaz product/model catalogues and the custom Topaz Video 1.8.0
  and Topaz Photo 1.8.2 packs. It is used only by the Topaz page.
- `Plugins\` - the plugin catalogue for the Maxon / Red Giant and Boris FX
  suites on the **Plugins** page.
- `docs\README.md` - this guide (also available from the Start Menu).
- `docs\AGB.txt` - the terms and conditions shown by the installer.
- `docs\CREDITS.txt` - the credits shown by the installer.

The window/tray icon is embedded in the EXEs; no separate icon file is
needed.

Copy `GenP-Auto-Setup-v4.2.2.20.exe` to a normal writeable folder such as
Downloads and start it. The installer needs no administrator rights. Accept
the terms and conditions,
review the credits and follow the installer. It creates the Start Menu
entries for GenP-Auto, README, AGB and Credits; a desktop shortcut is
optional. No separate ZIP extraction is needed. Keep `GenP-Auto.exe`,
`GenP-Auto-engine.exe` and `config.ini` together in the install folder.

Prefer no installation? Download `GenP-Auto-v4.2.2.20.zip` from the same
release page, extract it to a normal writeable folder and start
`GenP-Auto.exe` as administrator. The ZIP contains `GenP-Auto.exe`,
`GenP-Auto-engine.exe`, `config.ini`, the `Topaz\` and `Plugins\` assets and this README. It
creates no Start Menu entries or uninstaller; keep those files together. The
release version is 4.2.2.20, and the Windows file-version metadata uses the
same four-part number.

When you install a newer version over an existing copy, your settings stay:
the installer backs up `config.ini` and merges the saved `[Options]` values and
the `[Custom_Default]` / `[Custom_WinTrust]` paths into the new configuration.
The UI theme is stored in the app's WebView settings, and separate files such
as `patch_states.ini` or custom hosts lists are kept.

## Requirements

- Windows 10 or 11, 64-bit.
- Microsoft Edge WebView2 Runtime (normally already installed with Windows or
  Microsoft Edge; if the new window does not start, install the WebView2
  Runtime from Microsoft).
- Administrator rights (Windows asks for permission when `GenP-Auto.exe`
  starts).
- Internet access for the live app list and Adobe downloads.
- Enough free disk space for the Adobe installer sets (several GB).

## Supported Adobe app versions

These are the newest Adobe builds with a verified patch profile. **Current**
means an exact original/patch profile exists for that version; **Older only**
means only the listed older builds are covered. The table shows build coverage,
not a live test of every app. The same list is in the app under **Support >
App support**; the full list and technical details are in the
[support document](https://github.com/painsko/GenP-Auto/blob/main/docs/ADOBE_APP_BUILD_SUPPORT.md).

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
verified, no live install test); see the
[compatibility document](https://github.com/painsko/GenP-Auto/blob/main/docs/COMPATIBILITY.md).
If your build is not listed, GenP-Auto leaves its files unchanged and reports
them as not verified or skipped. Topaz Video 1.8.0 and Topaz Photo 1.8.2 are
covered separately on the Topaz page.

## Quick start

### Home - patch already installed apps

1. Start **GenP-Auto** from the Start Menu (or `GenP-Auto.exe` as
   administrator).
2. **Home** checks your Adobe apps automatically. Each card shows the Adobe
   app icon. Close all Adobe apps before patching. Select an app with its
   circular checkmark, or click the card
   (selected cards are highlighted);
   use **Select all** / **Clear selection** for every patchable app. Press
   **Patch selected**, or press **Patch all** to patch everything that needs
   it. **Check again** rescans the installed apps.
3. A `.bak` backup is created before a file is changed. The last patch run
   stays visible on Home with the number of files still needing a patch and
   an **Open full log** button. If nothing was changed, the log lists every
   skipped file and the reason it was skipped.
4. Open **App support** in the Support group for the supported versions and
   patch status of every listed app. The page has an **Open an issue on
   GitHub** action at the top with a prefilled report form.

### Install - download, install, migrate and patch

1. Open **Install**.
2. Choose the app (After Effects, Photoshop, Premiere Pro, Media Encoder,
   Illustrator, InDesign, Audition, ...), the version and the language. You
   can change **Install location** with the folder picker or by typing the
   Adobe parent folder (default `C:\Program Files\Adobe`).
3. Press **Install & patch**. The wizard shows the steps Download -> Installer data ->
   Install -> Migrate -> Patch -> Done, with overall progress and clear
   success/failure panels. GenP-Auto downloads the app packages, completes
   missing Adobe installer data, installs silently, copies plugins and user
   presets/scripts from older versions, then patches every unpatched Adobe
   file it can find automatically.
4. If an installer step fails, the wizard offers **Try again** and **Open full
   window**. In the classic window you can also use **Run installer
   manually**, **Download only**, **Clean up downloads** and the migration log.

### Options

- **Options** switches the supported `config.ini` options directly (scan,
  patching, app and cleanup settings). Changes save immediately to
  `config.ini` next to the engine.
- **Appearance** switches the new window between System, Light and Dark.

### Pop-up fixes

- Shows cards for **Hosts**, **WinTrust**, **Proxy**, **Firewall** and **AGS**
  with live engine state, the fix actions and inline results.
- The same panel includes the full set of controls: hosts editing, scheduling
  and list URL; WinTrust per-app selection, trust path and registry keys;
  proxy targeting and log; and per-app firewall rules plus the Windows
  Firewall shortcut. Results and loading states update in place.
- **After Effects 27 Genuine alert:** after updating to v4.2.2.20, run a
  normal scan and patch for After Effects 2027 (27.0.1.10). If the other After
  Effects files are already patched, only `jpeg_wrapper.dll` is shown as
  Unpatched. Close After Effects before patching, then start it again. The
  exact-build patch disables the popup scheduler and prevents the `Adobe
  Genuine Service Alert` window from being created. The main window stays
  usable without a watchdog.
  The existing hosts entries and per-session watchdog from v4.2.2.11 remain
  available as a fallback for other builds. They are not needed for this
  verified After Effects 27.0.1.10 fix.

### Help and Log

- **Help** has a quick start, short answers, a **Check for updates** button,
  links to the GenP Wiki/guides, Source/issues, and Credits.
  When a newer release exists, an **Update available** banner appears above
  the screen with a View release button.
- **App support** lists the covered builds of every supported Adobe app in an
  **App | Patch | Version** table. **Help** has matching **Report an issue**
  and **Open app support** actions at the top.
- **Log** shows the latest scan, patch and install activity from the engine.
  **Open full log** opens the classic Log tab with the same entries loaded,
  ready for Copy or Diagnostics.

### Classic full window

- Use **Open full window** in the sidebar (or each advanced card) to start
  the classic tabbed GenP-Auto window: Main, Downloads, Options, WinTrust,
  Hosts, Proxy, Firewall, AGS and Log.
- The classic window has the in-app **Check updates** link and the full
  downloader controls (**Download only**, **Run installer manually**,
  **Console**, **Migrate plugins && presets**, **Open migration log**,
  **Clean up downloads**). All engine logic is the same.

## Topaz

The **Topaz** page is optional and separate from the Adobe workflow. It detects
Topaz Video 1.8.0 (formerly Topaz Video AI) and Topaz Photo 1.8.2 (formerly
Topaz Photo AI) and carries the custom patch packs for both. The shipped
catalogue lists Topaz Video and Topaz Photo; Gigapixel AI is not included.
It can download/install the official Topaz installer, apply the patch,
restore originals and download the AI model packages used by Topaz Video
1.8.0 (Starlight mini standard and RTX, Starlight 2.6 + Starlight Fast 3,
Hyperion 2.5, Starlight Sharp, Starlight HQ).

Model downloads are checked against pinned ETags/sizes, resumed when possible
and installed into the Topaz model folder. Topaz Photo 1.8.2's installer
downloads its own model set; its models are not listed on the Topaz page.
Close Topaz before patching it or installing models. Model packages can be
several GB; registering one switches Topaz to manual model mode, so Topaz's
own model update checks are skipped. Only the custom 1.8.0 Video and 1.8.2
Photo packs ship; the old activator scripts are not included.

Topaz Photo 1.8.2 was verified for the official install, engine patch and
patched launch with a floating license. Image processing/export, the built-in
updater, uninstall, the Photoshop/Lightroom plugin paths and a normal-session
built-in model download were not tested.

## Plugins

The **Plugins** page installs, patches and restores supported third-party
plugin suites. Host chips cover After Effects, Premiere Pro, DaVinci Resolve
and Cinema 4D. The suite cards are:

- **Maxon App 2027.1.1**, required for the Maxon / Red Giant suites;
- **Red Giant 2027.1.0**, including Universe 2027.1.0;
- **Cinema 4D 2027.1.1**;
- **Sapphire 2027.0.1** (After Effects and Premiere Pro);
- **Continuum 2027.0.2** (After Effects and Premiere Pro).

**Install** downloads the pinned official installer, verifies its size and
SHA-256, installs it and applies the matching hash-gated patch profile.
**Restore originals** writes the recorded backups back. The catalogue is
`Plugins\catalog.ini`. Sapphire and Continuum were verified on After Effects
27.0.1. The full Continuum ZIP download, extraction and install flow through
the UI was not exercised end to end.

## Patch statuses and logs

**Home separates confirmed work from files the engine cannot verify.** Home
only counts a file as **Needs patching** when it is a verified original
(`Unpatched`) or a changed file (`Modified`) that the patch engine can try.
Optional helpers the engine intentionally leaves alone are not pending
patches.

- **Up to date** - all verified files for that app are patched and nothing is
  pending.
- **No action needed** - verified files are patched; remaining files are
  `Skipped` or `Unverified` because no verified patch matches this build.
- **Needs patch** - at least one file is `Unpatched` or `Modified`.
- **Not verified** - at least one file is `Unknown` (still to check) or was
  left unchanged (`Skipped`, `Unverified`, `Unsupported`). **Patch all** checks
  `Unknown` files once.
- **Unsupported build** - a core file's Adobe build has no verified profile
  yet.
- **No patch needed** - only `Not required` files were found for that app.

The engine statuses are `Patched`, `Unpatched`, `Modified`, `Unknown`,
`Not required`, `Skipped`, `Unverified`, `Unsupported` and `Missing`. A
support helper for an app build without a verified helper profile is
`Skipped`. If a patch attempt finds no applicable verified pattern or UXP
correction, the file becomes `Unverified` and is remembered against the file
hash, patching configuration and engine version. **Patch all** does not retry
it until one of those changes.

A real failed read, backup, write or verification attempt is different: the
file stays under **Needs patch**. Open the full log for the failing line. A
UXP file whose verified input or correction does not match is treated as
`Unverified` instead.

Typical harmless examples are After Effects support helpers
(`dvaappsupport.dll`, `SweetPeaSupport.dll`, `RuntimeInstaller.dll`, UXP
`5.js` / `desktop.js`) left unpatched while `AfterFXLib.dll` is patched, or
other helper files for an Adobe build newer than the verified profiles. The
main app can still run, although an optional feature may stay unavailable.

If a **core** file such as `AfterFXLib.dll`, `Photoshop.exe`,
`Adobe Premiere Pro.exe`, `Adobe Media Encoder.exe`, `Illustrator.exe`,
`Public.dll`/`InDesign.exe`, `Lightroom Classic.exe` or a shared Creative
Cloud component has no verified profile for its build, the engine reports it
as `Unsupported` and the licensing patch did not apply. The file is intact,
but the app may still ask for activation.

After a patch run open **Open full log**. The important per-file lines are
`SKIPPED: <path> - <reason>` and `PATCHING: <path>`. The `RESULT:` count alone
does not tell you whether anything is wrong.

The `[Unverified]` section of `patch_states.ini` stores the remembered
no-match results. Deleting a file's entry there (or changing the app, patching
configuration or GenP-Auto version) makes the next **Patch all** retry it.
Keep the rest of `patch_states.ini` and all `.bak` files.

**Usually harmless (no file left in an unknown state):**

- `No additional patch required for <App> <version>.`
- `<App> support files belong to an unverified newer build; no changes made.`
- `No patterns were found or file already patched.`
- `Patch ABORTED ... File left unchanged.` / `File left unpatched.` /
  `Backup preserved.` - close all Adobe apps and retry.
- `... output verification failed; verified original restored.` - safe
  rollback; retry once, then wait for a profile update if it repeats.

**Check or repair before patching again:**

- `<App>: this build requires a separate compatibility check; only <version>
  has a verified profile.`
- `... backup does not match the verified original.`
- `... differs from the verified build.`
- `... preserved backup belongs to a different build or has changed.`
- `... the verified original backup is missing.`

**Stop and restore the `.bak` (or reinstall the Adobe app) if the log
contains:**

- `Rollback failed`
- `output verification and rollback failed` / `preserve ... restore before
  launch`
- `restore from the preserved .bak is required`
- `Rollback skipped because the backup changed`
- `UXP rollback failed` / `UXP rollback skipped`

Do not launch the affected Adobe app until the original is restored. Keep
`.bak` files and the log; deleting a backup removes the only way back. When a
message says **left unchanged**, **both preserved**, **original restored** or
**no changes made**, the engine avoided changing a file it could not verify.

The full explanation with every message is in the repository:
https://github.com/painsko/GenP-Auto/blob/main/docs/PATCH_STATUS.md

## Notes

- Downloads are stored in `Adobe Downloads` next to `GenP-Auto-engine.exe`. A
  cancelled download continues with completed packages on the next run.
- Keep `GenP-Auto.exe`, `GenP-Auto-engine.exe` and `config.ini` together. Do
  not copy an old `patch_states.ini` from another GenP version into this
  folder; let GenP-Auto create a fresh baseline.
- The **Options** screen has **Delete installer sources after a successful
  install** (off by default). Before any download, GenP-Auto checks free disk
  space for the planned packages plus a reserve.
- After the downloader finishes, GenP-Auto completes the installer folder with
  the missing `Application.json` files and packages and with Adobe's
  `Set-up.exe` + `packages` + `resources`. The installer-set download is about
  178 MiB and is cached for future installs.
- If **Install** fails with an Adobe installer exit code, the download is
  still complete. Close all Adobe apps (including older After Effects versions
  that are rendering), then use **Run installer manually** in the classic
  window; do not download the multi-GB set again.
- The installer and the EXEs are unsigned. Windows SmartScreen may warn you;
  choose **More info** -> **Run anyway** only if you downloaded the files from
  the official repository.
- The legacy startup "System Notice" self-hash popup and the spoofed
  "Not Official" window title are removed; GenP-Auto starts directly with its
  normal title.
- Topaz integration targets Topaz Video 1.8.0 and Topaz Photo 1.8.2. Close
  Topaz before patching or installing a model. The Topaz page's direct model
  installer enables Topaz's manual model mode; Topaz's built-in downloader
  remains available separately.
- Acrobat 26.3.22210.0 and its NGL 1.17.0.7 helpers have exact profiles for the
  configured Acrobat files. The startup info window may stay on
  `Abonnement wird abgerufen...` until it is closed; closing it shows the
  normal Acrobat window. Only those six files are covered.
- Photoshop Elements 27.0.0.0 has an exact profile for
  `PhotoshopElementsEditor.exe` only. Organizer, PSE UXP hub and helper files
  are not exact-covered and stay unpatched.
- Creative Cloud Desktop 6.11.0 and 6.11.1 are supported. The v4.2.2 update set
  also includes the 2027 app profiles. v4.2.2.8 includes exact profiles for the
  real CC 6.11.1.1.9 package (ContainerBL/HDPIM 6.11.1.6), verified against
  the official binaries; a live CC 6.11.1.1.9 install could not be tested in
  the sandbox because Adobe's installer requires a sign-in. The old 4.9.0.515
  fallback is kept as a legacy profile.
- Automatic patching scans the full Adobe scope: the configured root,
  `Program Files\Adobe` and `Common Files\Adobe`, plus a custom install root.
  When a manually started installer exits, GenP-Auto automatically runs the
  migration and prepares the automatic patch.
- The classic window's startup update check contacts GitHub's public releases
  API. Set `CheckForUpdates=0` under `[Options]` in `config.ini` to disable
  it; the **Check updates** link still works for a manual check. The new
  window links to the Releases page from **Help**.
- Migration rules cover After Effects, Photoshop, Premiere Pro, Media Encoder,
  Audition, Illustrator and InDesign. Lightroom Classic uses shared user
  folders and needs no per-version migration. For After Effects 27 the
  migration also carries over third-party folders under `Support Files\Presets`
  and non-built-in top-level preset folders, plus third-party scripts from
  `Scripts\Startup` and `Scripts\Shutdown` (for example the Video Copilot /
  FX Console panel and presets).
- Besides migrating existing presets and plugins, the **Plugins** page
  downloads, installs and patches the supported Maxon / Red Giant and Boris
  FX suites listed in `Plugins\catalog.ini`.
- The full automated download -> install -> automatic patch chain was verified
  with After Effects 27.0.1 in a clean Windows Sandbox on 2026-12-15, and on a
  normal Windows desktop on the same day (download, silent install, migration,
  automatic patch, then a working After Effects 27.0.1 start). The five After
  Effects 27.0.1.10 support files (`dvaappsupport.dll`, `RuntimeInstaller.dll`,
  `SweetPeaSupport.dll`, UXP `5.js` and `desktop.js`) have verified
  exact-build profiles. Test the full flow on your own machine before relying
  on it for other apps.
- Some Adobe updates may need new patch profiles. Unsupported builds stay
  unpatched and show the normal statuses in the new window and the classic
  window.

## Links

- Repository: https://github.com/painsko/GenP-Auto
- Releases: https://github.com/painsko/GenP-Auto/releases
- Build and verification notes: `docs/BUILD.md` and `docs/VERIFICATION.md` in
  the repository.

## Credits

- **Pyno (painsko)** - UI redesign, automated Adobe download/install flow,
  migration engine and rules, automatic patch-after-install, release and
  maintenance.
- **Uncia** - original GenP.
- The GenP/CGP communities, **MP79/MP7909** (embedded Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
