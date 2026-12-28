# App downloader ("Older Versions Downloader") - how it works now and what is planned

Status (2026-12-15): the old manual console is still available, and the
GenP-Auto v4.2.2.3 build also has the automated human-friendly flow: manifest
app/version/language selection, hidden OVD download with an expected-size
progress bar, silent install into `C:\Program Files\Adobe`, plugin/preset
migration and automatic patching of the new install. Since v4.2.2.3 the
completion dialog closes itself after a successful install and the automatic
patch runs without a tab switch, then returns to the Downloads tab. The real After Effects
27.0.1 download (~4.66 GiB) completed and was followed by the silent install
and automatic patch; the missing installer data from the embedded OVD is
completed by GenP-Auto (see "Automated flow (implemented 2026-12-14,
install-chain completed 2026-12-15)" below and `VERIFICATION.md`).

## What the tool is

The embedded resource `resources/mitmproxy/main.exe` (18,401,223 bytes) is a
PyInstaller-packaged Adobe Previous Version Downloader (OVD) by MP7909,
integrated into GenP. Its decompiled Python source is available at:

`upstream/v4.2.1-hotfix/GenP/resources/mitmproxy/decompiled_main.py`

It is a console application. `--help` output is saved at
`docs/evidence/ovd-help.txt`:

```
Adobe Previous Version Downloader
usage: main.exe [-h] [-l INSTALLLANGUAGE] [-s SAPCODE] [-v VERSION]
                [-d DESTINATION] [-u URLVERSION] [-A AUTH] [--skipExisting]
    -l  en_US / en_GB / ALL
    -s  App SAP code e.g. PHSP, PPRO, AEFT
    -v  Version string e.g. 25.9.1
    -d  Download destination folder
    -u  Manifest version: 4, 5, or 6 (default: 6)
    -A  Optional Adobe auth token
    --skipExisting
```

Without arguments it is interactive (asks for manifest version, app, version,
etc.). The product list and versions come from Adobe's live manifest (v6 by
default), so new releases appear as soon as Adobe publishes them. Verified
listings on 2026-12-14 included:

- Photoshop: 28.0.1, 28.0, 27.11.2, ...
- After Effects: 27.0.1, 27.0, 26.5.4, ...
- Premiere Pro: 27.0.1, 27.0, 26.5.4, ...
- Media Encoder: 27.0.1, 27.0, 26.5.4, ...
- Illustrator: 31.0.1, 31.0, 30.8.3, ...

The network/product-manifest details are in `COMPATIBILITY.md`.

## How GenP starts it now

1. User opens **Downloads** tab -> **Open app downloader** (or Options ->
   "Open app downloader on save").
2. `_LaunchAdobeDownloader()` (in the source) runs:
   - checks for an existing window titled `Adobe Older Versions Downloader` and
     activates it instead of starting a duplicate;
   - removes/creates `%TEMP%\GenP_OVD`;
   - `FileInstall("resources\mitmproxy\main.exe", "…\GenP_OVD\main.exe", 1)`;
   - sets environment variable `GENP_DOWNLOADS_DIR = @ScriptDir & "\Adobe Downloads"`;
   - opens `cmd.exe /k "title Adobe Older Versions Downloader & color 0F & mode con cols=100 & .\main.exe"`
     visible on screen;
   - sets the console icon from the icon embedded in `GenP-Auto.exe`;
   - logs to the GenP log.
3. `_OpenAdobeDownloadsFolder()` opens the `Adobe Downloads` folder next to the
   EXE (creates it if needed).

The same helper is called from the Options Save path after unchecking the
checkbox.

Important: the cmd window title is used by the helper and by
`test_full_downloads.au3`. Do not rename it without updating both.

## Automated flow (implemented 2026-12-14, install-chain completed 2026-12-15)

Source: `work/GenP-v4.2.2-UI/includes/download-install.au3` (included by
`GenP-v4.2.2.au3` through its module list). Extra includes: `ComboConstants.au3`, `GUIComboBox.au3`.

### Downloads tab UI

The tab now has:

- **App** combo: 28 human-readable apps (After Effects, Photoshop, Premiere Pro,
  Media Encoder, Illustrator, InDesign, Acrobat, Audition, Character Animator,
  Dreamweaver, Animate, Lightroom Classic, Lightroom, Bridge, Fresco, Substance
  3D apps and their Beta variants). The SAP code is only an internal mapping.
- **Version** combo: initially `Latest available`; replaced by the real version
  list for the chosen app when Adobe's live manifest is loaded. Defaults to the
  newest version.
- **Language** combo: 17 common language codes plus `ALL`. The default follows
  the Windows UI language (`@OSLang`); for this machine it is `de_DE`.
- Buttons: **Download && install**, **Download only**, **Refresh list**,
  **Open folder**, **Run installer manually**, **Console** (advanced manual
  console), **Migrate plugins && presets**, **Open migration log**.
- Inline status and last-result text plus the progress/cancel task dialog.

Changing the app in the combo triggers `_DlOnAppSelectionChanged()` through the
WM_COMMAND `CBN_SELCHANGE` notification; it loads the manifest if needed and
refills the version list. Raw product codes are no longer requested from normal
users.

### Manifest helper

`_DlLoadManifest()` starts the compiled GenP with the hidden helper mode
`-manifestfetch <out.tsv>` and shows a small modal loading dialog with Cancel.
The helper process downloads:

```
https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v6/products/all?_type=xml&channel=ccm&channel=sti&platform=win64&productType=Desktop
```

with the same Adobe headers as the OVD (`X-Adobe-App-Id`, `User-Agent`,
`X-Api-Key`, random `fg=` cookie, `Accept-Encoding: identity`) using
`WinHTTP.WinHttpRequest.5.1`, then parses it with `MSXML2.DOMDocument` and
writes a TSV of `SAP<TAB>displayName<TAB>versions`. Only `win64`/`win32`
platforms with a `languageSet` that has a `buildGuid` are included, plus
Acrobat (`APRO`) which has a `manifestURL` and is fetched by the direct
installer path below. Creative Cloud (`KCCC`) is omitted because it has no
build GUID and is installed with Adobe's official Creative Cloud installer.
Versions are sorted newest first. The tab shows the TSV result; the temporary
files are deleted afterwards.

Helper modes are dispatched before GUI creation. `_Singleton` is skipped for
these helper processes, so they can run while the GenP UI is open.

### Download

1. `_DlEnsureOvdExe()` extracts the embedded `main.exe` into
   `%TEMP%\GenP_OVD_Auto\` (separate from the manual console's `GenP_OVD`).
2. The OVD is started hidden with:

   ```
   main.exe -l <language> -s <SAP> -v <version> -d "<GenP>\Adobe Downloads" -u 6 --skipExisting
   ```

   With `-u 6`, `-s`, `-v` and `-l` all provided, the decompiled OVD reaches no
   `input()` call and needs no console interaction.
3. GenP runs it through a hidden `cmd.exe /d /s /v:on /c` command that redirects
   stdout/stderr to `ovd.log` and writes the exit code to a small file, so the
   UI remains responsive and can show progress and cancel. stdin is redirected
   from NUL so a hidden child never waits for console input.
4. Downloads run hidden with live log and Cancel. Before starting the OVD, the
   hidden helper mode `-dlplanbytes` resolves Adobe's manifest, dependencies and
   application JSON to an expected payload size. While the OVD runs, GenP-Auto
   sums the payload bytes in the newest `Install_<SAP>_<version>_*` folder and
   shows `downloaded / total`. The bar is capped at 99% until completion; if the
   total cannot be resolved, it falls back to the tqdm percentage/pulse.
   If neither the log nor the package bytes change for 10 minutes
   (`$g_iDlStallSeconds = 600`), the process tree is stopped with
   "Download stalled"; completed packages are kept for the next attempt.
5. Success requires exit code 0 **and** the marker `DOWNLOAD COMPLETE` in the
   OVD log (the OVD in the EXE is the GenP v4.2.1 build; it does not print
   `- VERIFIED`). `DOWNLOAD INCOMPLETE` is rejected.
6. Cancel terminates the process tree and leaves completed packages for the next
   attempt (`--skipExisting`).
7. The staged set is found as
   `Adobe Downloads\Install_<SAP>_<version>_<language>`.

#### Completing the OVD output (v4.2.2.2)

The embedded OVD only writes `setup.exe` and `products\...`. That output is not
enough for a real Adobe install:

- each product needs `products\<SAP>\application.json`; without it Adobe's
  installer fails with exit code 107 ("Could not find 'Application.json'");
- the OVD skips some non-core packages (for AE 27.0.1, the CCX manifest and
  components zips), even though the installer uses them;
- `Set-up.exe`, `packages\` and `resources\` (the Adobe installer framework) are
  not included.

After the OVD completes, `_DlEnsureApplicationData()` resolves the selected
product from `products\driver.xml`, fetches Adobe's live application JSON for
the main product and each dependency, and writes
`products\<SAP>\application.json` (UTF-8, no BOM). It then runs a small
PowerShell helper that reads those application JSON files, downloads any
missing packages from the manifest CDN (with per-file size verification),
skips language/architecture conditions that do not apply, and reports the
number of completed files. On success it writes `.genp-appdata-ok` into the
installer folder.

`_DlEnsureInstallerSet()` then checks the cached installer framework under
`Adobe Downloads\_installer`. If it is missing, the tool downloads the public
`installer-set.zip` (primary URL: the v4.2.2.1 release asset, with fallbacks),
verifies its SHA-256, extracts the inner `installer` directory, verifies
`Set-up.exe` by size and SHA-256, and copies `Set-up.exe`, `packages` and
`resources` into the workspace. Existing v4.2.2.1 downloads are completed
in-place; completed packages are reused. Extraction uses the .NET
`System.IO.Compression.ZipFile` API because Windows PowerShell in the clean
sandbox could not autoload the `Microsoft.PowerShell.Archive` module
(`Expand-Archive`).

The completed workspace therefore contains `Set-up.exe`, `packages\`,
`resources\`, `products\driver.xml`, and product folders with both their
packages and `application.json`. The download-only flow leaves this complete
workspace for a later manual install.

### Direct Acrobat installer

The embedded OVD cannot download Acrobat. Its v6 product node has no build
GUID, and Adobe publishes Acrobat through a per-product manifest with a
primary EXE asset instead of an application JSON package list.

`_DlStartDirectManifestFlow()` handles `APRO` before the OVD starts:

1. Resolve the Acrobat `manifestURL` from Adobe's live product manifest and
   fetch the product manifest from `https://ccmdls.adobe.com` using the same
   Adobe headers.
2. Select the primary `EXE` asset. For Acrobat 26.1 this is
   `Acrobat_DC_Web_x64_WWMUI.exe` (1,621,129,760 bytes).
3. Download it with a streaming PowerShell helper into
   `Adobe Downloads\Install_APRO_<version>_<language>\`. The helper supports
   HTTP Range resume from a `.part` file, verifies the manifest size and keeps
   the file for retries. The hidden task dialog shows bytes from the growing
   file and the existing 600 second stall watchdog applies.
4. Write `.genp-direct-installer` into the workspace. Workspace lookup,
   newest-workspace lookup, `_DlFindSetupExe` and the manual installer button
   all recognize this marker.
5. Download only stops with the installer ready. Download and install runs the
   downloaded installer silently with `/sAll /rs /msi ALLUSERS=1 EULA_ACCEPT=YES
   SUPPRESS_APP_LAUNCH=YES` and an `INSTALLDIR` property under the chosen
   install base (default `C:\Program Files\Adobe\Acrobat DC`). Exit codes 0,
   3010 and 1641 are accepted as success. On failure the downloaded installer
   is offered through the existing manual installer path.
6. After installation the normal migrate, scan and patch pipeline runs. The
   Acrobat install folder prefix is `Acrobat` (`Acrobat DC`).

Creative Cloud (`KCCC`) is intentionally not offered. A direct `-ui-install`
request for it returns a clear unsupported message that points to Adobe's
official installer instead of failing inside the OVD with `JSONDecodeError`.

### Install

The staged `Set-up.exe` is preferred (the old OVD `setup.exe` is the fallback)
and is run from its workspace with `--silent=1`.
`--silent=1` was determined empirically from the OVD's embedded Adobe Installer
6.5.0.348: `--silent`, `-silent`, `--mode=silent` and `--silent=true` still
showed the "Adobe Installer" GUI, while `--silent=1` ran headless and returned
an exit code. The generated `products\driver.xml` contains the chosen language
and `<InstallDir>C:\Program Files\Adobe</InstallDir>` by default.

The Tauri **Install** screen has an **Install location** field for this parent
folder. The Rust host validates the absolute path, stores it in
`[Options] InstallDir` in `config.ini`, and passes it as the optional sixth
argument to `-ui-install`. Before Adobe's installer runs, the engine rewrites
only the `<InstallDir>` value in `products\driver.xml` (XML-escaping the path,
or inserting the element into `<RequestInfo>` when an older file lacks it).
The install-location rules are checked by `analysis/test_patch_status.au3`.
After the installer exits, GenP checks the exit code and finds the new or
changed app folder under the default Adobe root and under the chosen parent.
Migration collects older installs from both roots, and later scans include
`InstallDir`. The classic window's manual installer fallback reads the same
setting.

If the installer exits non-zero, the task dialog now makes clear that the
download itself completed: it shows the setup path and any Adobe programs that
are still running, explains the manual steps, and offers **Run installer
manually**. The same button is always available on the Downloads tab and starts
the newest complete installer set in its normal window. No re-download is
needed.

Verified on 2026-12-15 in a clean Windows Sandbox with After Effects 27.0.1:
the full automated chain downloaded the 4.66 GiB set, completed the application
data and installer framework, installed After Effects 27.0.1 and patched
`AfterFXLib.dll` to the expected GenP hash. The completed installer set also
installed manually with `Set-up.exe` exit code 0. The optional post-patch launch
check showed an Adobe DynamicLink startup error dialog; details and limits are
in `VERIFICATION.md`.

### Migration

After a successful install, or from **Migrate plugins && presets**, GenP builds
a plan and executes it with progress and cancel. The plan has four actions:
`COPY`, `BACKUP_COPY`, `SKIP_IDENTICAL`, `SKIP_NEWER`, plus `SKIP_BUILTIN`.

- Identical files (same size and SHA-256) are skipped.
- Files are matched by destination path, so an already-present plugin or preset
  is never added a second time; the planner only merges missing or newer files.
- If the destination is the same age or newer than the source, it is skipped.
- If the source is newer, the existing destination is copied to
  `<name>.genp-backup-YYYYMMDD-HHMMSS` first, then replaced.
- The destination is never replaced without a backup; source files are never
  modified.
- Every action is written to `migration_log.txt` next to the EXE; the dialog
  shows counts.
- The planner also tracks destination paths already claimed by a newer source
  version so an older source version cannot override it.

Rules implemented (verified against the installed After Effects 2026 layout):

- **After Effects (AEFT)**
  - `<old>\Support Files\Plug-ins` -> `<new>\Support Files\Plug-ins`, skipping
    built-in top-level entries `(AdobePSL)`, `Cineware by Maxon`, `Effects`,
    `Extensions`, `Format`, `Keyframe`.
  - `<old>\Support Files\Scripts\ScriptUI Panels` -> the new folder, skipping
    built-ins `About the ScriptUI Panels folder.txt`,
    `Create Nulls From Paths.jsx`, `VR Comp Editor.jsx`.
  - `%APPDATA%\Adobe\After Effects\<old major.minor>\Scripts` and `Presets`
    -> the new version's folders.
  - `Documents\Adobe\After Effects <old major+2000>\User Presets` -> the new
    version's folder.
- **Photoshop (PHSP)**
  - `<old>\Plug-ins` -> `<new>\Plug-ins` (built-ins are considered to live in
    `Required\Plug-ins`).
  - `%APPDATA%\Adobe\Adobe Photoshop <version>\Presets` -> the new version's
    folder.
- **Premiere Pro (PPRO):**
  `Documents\Adobe\Premiere Pro\<version>\Profile-*` and
  `%APPDATA%\Adobe\Premiere Pro\<version>\Effect Presets and Custom Items.prfpset`.
- **Media Encoder (AME):** `Documents\Adobe\Adobe Media Encoder\<version>`.
- **Audition (AUDT):** `Support Files\Plug-ins` and
  `%APPDATA%\Adobe\Audition\<version>`.
- **Illustrator (ILST):** `Presets\<locale>\Scripts`.
- **InDesign (IDSN):** app-level `Scripts` and
  `%APPDATA%\Adobe\InDesign\Version <major.minor>\<locale>\Scripts`.
- **Lightroom Classic (LTRM):** plugins/presets live in shared user folders, so
  no per-version migration is performed.
- The new app-specific rules are fixture-tested; real-layout verification for
  the additional apps is still recommended. Migration does not copy CEP
  extensions because the CEP extension folders are shared between app versions.

Per-app version folder mapping uses the embedded executable's version and the
Adobe year convention (After Effects major 26 -> 2026, Photoshop major 27 ->
2026). The target app folder is found from a before/after snapshot of
`C:\Program Files\Adobe`.

Test fixture: `analysis/test_migration_fixture.py` builds synthetic old/new
After Effects installs, AppData and Documents trees, runs the compiled helper
CLI (`-migrationfixture`) and verifies copy, identical skip, newer-destination
skip, backup+replace, built-in skip and dry-run behaviour. The test passes; see
`docs/evidence/migration-fixture-test-2026-12-14.txt`.
`analysis/test_migration_extra.py` adds fixtures for Premiere Pro, Media
Encoder, Audition, Illustrator, InDesign and Lightroom Classic.

Other new helper/test scripts:

- `analysis/make_clitest.py` - no-admin, full-resource test build source with
  automatic Downloads-tab selection for UI capture; the CLI test build is
  ignored in git under `work/GenP-clitest/`.
- `analysis/test_manifest_parse.py` - offline manifest parse test against
  `analysis/_downloads/manifest_v6.xml`.
- `analysis/verify_cc6111.py` - CC 6.11.1 fallback verification.

Verification evidence:

- `manifest-parse-test-2026-12-14.txt` (59 apps; Photoshop 28.0.1, After
  Effects 27.0.1, Premiere Pro 27.0.1, Media Encoder 27.0.1, Illustrator 31.0.1
  present; sorted newest first).
- Live helper fetch from the same test build succeeded (~4.8 s) and matched the
  saved manifest.
- GUI test: changing the app combo from After Effects to Photoshop loaded the
  manifest and filled the version combo with `28.0.1`.
- Hidden download test: clicking Download only for Photoshop 28.0.1 started the
  download without a console/prompt; the task dialog showed progress and Cancel
  stopped it. Only ~96 MB of the 2.57 GB first package had been fetched in the
  test; the partial folder was removed afterwards.

Known limitations:

- The embedded OVD is the GenP v4.2.1 build, not the newer v4.2.1-hotfix
  downloader described in the decompiled source. It downloads the packages
  directly, copies its bundled HDBox `setup.exe`, writes `products\driver.xml`
  and prints `DOWNLOAD COMPLETE`. It does not write `Application.json`, the
  full CCXP package set or the installer framework; GenP-Auto now completes
  those, and the v4.2.2.2 clean-sandbox E2E verified the result. It also cannot
  fetch Acrobat or Creative Cloud; Acrobat uses the direct installer path and
  Creative Cloud is not listed in the downloader.
- The installer's `--silent=1` switch was verified with the embedded installer
  6.5.0.348 and with the staged `Set-up.exe`; the complete After Effects 27.0.1
  silent install and automatic patch were verified in the v4.2.2.2 E2E.
- Language availability comes from OVD; if the chosen language is not offered,
  OVD falls back to English (US) and the UI logs the actual downloaded language.
- Patching after install is automatic: GenP-Auto scans the new install folder
  while the task dialog is open, queues unpatched/modified/unknown files, and
  the existing Patch handler starts on the Main tab when the dialog closes.
- Migration rules exist for After Effects, Photoshop, Premiere Pro, Media
  Encoder, Audition, Illustrator and InDesign; Lightroom Classic needs no
  per-version migration.

## What the OVD does with downloads

- It queries Adobe's live XML product manifest and resolves the selected version
  to a product application JSON and package list.
- It downloads the packages (or reuses them with `--skipExisting`) into an
  `Install_<SAP>_<version>_<language>` folder under `GENP_DOWNLOADS_DIR`.
- It writes `products\driver.xml` and copies its bundled HDBox `setup.exe`.
  The embedded OVD does **not** write `Application.json`, the skipped CCXP
  packages, or the newer installer framework (`Set-up.exe`, `packages`,
  `resources`); GenP-Auto completes those as described above.
- The generated `driver.xml` has an `<InstallDir>` value. In the decompiled OVD
  it is hardcoded as `C:\Program Files\Adobe` (check `DRIVER_XML` in
  `decompiled_main.py`). So **when the completed set's `Set-up.exe` is run as
  administrator, the app is installed into the normal Adobe install root by
  default**. GenP-Auto runs it with `--silent=1` in the automated flow.
- The OVD does not migrate any user data, presets or third-party plugins.

So currently there are two different folders:

1. Staging/installer downloads: `@ScriptDir\Adobe Downloads\Install_...`
   (controlled by GenP via `GENP_DOWNLOADS_DIR`).
2. Final app installation: normally `C:\Program Files\Adobe\Adobe <App>
   <Version>\...` (controlled by the generated installer's `driver.xml`/Adobe
   setup).

## Verification of the downloader path

In a full-resource test build (`work/GenP-fulltest`, `#RequireAdmin` removed,
same UI/source as release):

- Clicking **Open app downloader** on the Downloads tab extracted the real
  `main.exe` to the redirected temp folder
  (`work/fulltest-env/GenP_OVD/main.exe`, 18,401,223 bytes) and opened a console
  titled "Adobe Older Versions Downloader".
- Because the agent sandbox blocks writes outside the workspace for child
  processes, the test had to launch with `TEMP`, `TMP`, `LOCALAPPDATA`, `APPDATA`
  redirected to `work/fulltest-env/`. See `BUILD.md` for details. The actual
  release will use the normal Windows temp path.

That initial test did not install an app or download a full multi-GB package;
the listing of available 2027 versions and the installer-set generation path
were the checks. A fresh After Effects 27.0.1 download, real install and
automatic patch were later completed and verified in the v4.2.2.2 E2E; see
`VERIFICATION.md` section 12.

## User request for the next session (verbatim intent)

> "Und dass die Apps, die dann gedownloaded werden über den Dings, falls das
> funktioniert, sag mir mal nochmal, wie das funktioniert wird. Aber dass die
> dann auch in den normalen Ordner runtergeladen werden und auch die ganzen
> Plugins von älteren Versionen und Presets übertragen werden."

Interpretation:

- The apps downloaded through the OVD should end up installed in the normal
  Adobe location (not just an installer staging folder).
- Third-party plugins and presets from older installed versions should be carried
  over to the new version.
- The operator also wants a clear explanation of how the resulting flow works.

## Operator requirements (added 2026-12-14; implemented in the automated flow above)

Additional requirements from the operator after the first handoff:

- **No raw SAP codes for normal users.** Most users do not know what
  `PHSP`, `AEFT`, etc. mean. Replace the code-based interaction with
  human-readable app names (and version/language choices). The old
  Downloads-tab text that said "choose a product code such as PHSP..." and the
  OVD console prompts are to be replaced for normal users.
  The operator said "PHP, IFT" in conversation; the actual OVD/SAP codes are
  `PHSP` (Photoshop) and `AEFT` (After Effects), etc. Do not implement a PHP
  dependency.
- **Automate the flow.** The user should be able to pick an app/version (with
  sensible defaults) in GenP, then the tool should perform the download and
  install behind the UI, without the user driving the OVD console prompt by
  prompt. Show progress/cancel in GenP. A manual/advanced console mode can
  remain as a fallback.
- Combine that automation with the already-requested normal-folder install and
  plugin/preset migration. The final target is a small number of user choices
  followed by an automated download -> install -> migration run.

Useful name mapping (from Adobe's live manifest; the manifest's `displayName`
should be preferred over a hardcoded list where possible):

| SAP code | Manifest displayName | Friendly UI label |
|---|---|---|
| `PHSP` | Photoshop | Photoshop |
| `AEFT` | After Effects | After Effects |
| `PPRO` | Premiere | Premiere Pro |
| `AME` | Media Encoder | Media Encoder |
| `ILST` | Illustrator | Illustrator |
| `IDSN` | InDesign | InDesign |
| `AUDT` | Audition | Audition |
| `LTRM` | Lightroom Classic | Lightroom Classic |
| `LRCC` | Lightroom | Lightroom |

The complete ID-to-name list from the saved manifest is in
`docs/evidence/adobe-manifest-products-2026-12-14.txt` (generated by
`analysis/parse_manifest_products.py`).

## Target folder (confirmed)

The operator confirmed on 2026-12-14 that "normaler Ordner" means
**`C:\Program Files\Adobe`**. The generated OVD `driver.xml` already names this
install directory; the implemented flow runs the installer so apps land there.
Staging of the downloaded installer packages can remain under the GenP folder
or a temporary location. Then run the plugin/preset migration step.

## Original suggested implementation plan (kept for history; superseded by the implementation section above)

### A. Download/install flow

- First make the UI human-friendly: expose the manifest's product display
  names and version list instead of raw SAP codes, then keep the SAP code only
  as the mapping behind the UI. The OVD itself already prints product display
  names when listing versions, so its data source supports this.
- Automate the OVD console interaction. Prefer calling `main.exe` with
  `-s`, `-v`, `-l`, `-d` (and handling its remaining manifest-version/stdin
  prompts), or build a small replacement for the OVD logic; the user should not
  need to see a console for the normal path. Keep an advanced manual option.
- Add a new flow/UI (probably a button "Download and install" or a dedicated
  "Install" button beside the generated installer) that:
  1. runs the OVD non-interactively (the `-s`, `-v`, `-l`, `-d` arguments can
     prefill product/version/language; check whether stdin can skip the remaining
     "Press Enter" prompts), or wraps the interactive OVD;
  2. waits for the installer set to be produced;
  3. launches the generated `Set-up.exe` as administrator, optionally with silent
     switches (to be investigated) and the generated `driver.xml`, so the app
     installs into the normal Adobe root;
  4. records the selected SAP/version and new installation folder for the
     migration step.
- If Adobe's installer cannot be completely automated, at least offer an
  "Install downloaded app" button and a clear status/log; do not pretend it
  installs when it only downloads.
- Keep the download staging folder configurable; consider default to the user's
  normal Downloads folder if that is what the operator meant.
- OVD is a prebuilt PyInstaller exe; to change its internals, either reimplement
  the ~650-line decompiled Python logic and build a replacement with PyInstaller
  (needs Python dependencies/requests), or drive the existing CLI. The AutoIt
  wrapper can call `main.exe` directly without `cmd /k`.

### B. Plugin/preset migration

- Needs a per-app mapping of source (old version) and destination (new version)
  locations. Adobe apps differ significantly; do not assume one folder works
  for all.
- General starting points to verify per app:
  - App install roots under `C:\Program Files\Adobe\Adobe <App> <Version>\`;
    many apps place third-party plugins under an app-specific `Plug-ins` folder.
  - Shared plugin folders (e.g. Photoshop commonly uses
    `C:\Program Files\Common Files\Adobe\Plug-Ins\CC\`).
  - User-level preset/preference locations under `%APPDATA%\Adobe\` and
    Documents folders. Exact paths and which content is user-created vs built-in
    must be checked.
- Prefer copying only user/third-party content, not Adobe's built-in presets and
  plug-ins. If a destination file exists, ask/skip/backup according to policy.
- Make it a reviewable/dry-run operation with a log, backup of overwritten files,
  and admin rights. Consider a dedicated **Migration** tab or a post-install
  prompt in the Downloader flow.
- Files may be large; report progress and provide cancellation, like existing
  scan/patch progress bars.
- Test with synthetic directory trees and preset/plugin files (unit-style) before
  using on a real Adobe install.

## Existing UI/source hooks to reuse

In `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3`:

- `_LaunchAdobeDownloader()`, `_OpenAdobeDownloadsFolder()`
- `$idBtnOpenDownloader`, `$idBtnOpenDownloadsFolder`
- Downloads tab inside `MainGui()` with the "How it works" card
- main-loop event cases for those two IDs
- options checkbox `$idOlderVerDl` and the Save Options path
- OVD globals: `$g_sOVD_DIR`, `$g_sOVD_EXE`, and env var `GENP_DOWNLOADS_DIR`
- log helpers: `MemoWrite`, `LogWrite`

If adding a tab, remember `$g_iLogTabIndex` currently equals 8 (Log is the last
tab, Downloads is 1). Inserting tabs before Log requires updating that constant;
the Downloads index is `$g_iDownloadsTabIndex`.

## Useful references

- `upstream/v4.2.1-hotfix/GenP/resources/mitmproxy/decompiled_main.py` - OVD logic
  (product manifest, installer set generation, driver XML).
- `work/GenP-v4.2.2-UI/resources/mitmproxy/main.exe` - the OVD binary resource.
- `docs/evidence/ovd-help.txt` - captured help.
- `docs/evidence/adobe-manifest-products-2026-12-14.txt` - SAP code to product
  name mapping; `analysis/parse_manifest_products.py` regenerates it.
- `docs/evidence/adobe-manifest-app-versions-2026-12-14.txt` - latest app
  versions from the saved Adobe manifest (`analysis/parse_manifest_versions.py`).
- `docs/BUILD.md` - test build harness and required env redirection.
- `docs/WORKSPACE_MAP.md` - resource/asset locations.

## v4.2.2.4: free-space check, cleanup and installer-set mirrors

### Pre-download free-space check

`_DlStartFlow` now checks free space after the download plan is known and
before the OVD starts:

- needed bytes = planned download size minus the size of an existing workspace
  for the same SAP/version (`_DlFindWorkspace`), plus a 300 MB reserve for the
  installer set and metadata;
- available bytes = `DriveSpaceFree($sStage) * 1048576`;
- if available < needed, the task log records both sizes, the Downloads status
  says `Not enough free disk space.`, and the task dialog explains what to
  free/clean. The OVD is not started.

A failed check is non-destructive. Downloads that fit show the same two sizes
in the task log.

### Cleanup helpers

- `_DlWorkspaceFolders()` lists direct `Install_*` child folders of
  `Adobe Downloads`.
- `_DlIsRemovableWorkspace()` only accepts a direct child whose name starts
  with `Install_` and which is a directory, so the `_installer` framework cache
  and unrelated files can never be removed.
- `_DlCleanupAllWorkspaces()` removes those folders and reports removed count,
  freed bytes and failures.
- `_DlCleanupDownloadsDialog()` is the Downloads-tab **Clean up downloads**
  action: it shows total `Adobe Downloads` size and installer-source size, asks
  for confirmation, then logs/updates the status and last-result labels.
- `[Options] DeleteSourcesAfterInstall=1` (off by default, Options checkbox
  **Delete installer sources after a successful install**) makes a successful
  `Download && install` remove its just-installed workspace after migration
  and auto-patch preparation, and add the freed size to the success summary.
  The `_installer` cache is kept.

### Installer-set fallback URLs

The installer framework is still verified by the pinned SHA-256
(`6490ca587adb40bff3589305fa21f6607ab624cf2feefecd6644f99e3ebf1be2`) after
download. In v4.2.2.4 the URL list in `GenP-v4.2.2-UI/includes/download-install.au3` is:

1. the GitHub asset on the v4.2.2.1 release (verified 186,799,723 bytes,
   matching SHA-256, `Set-up.exe` hash matches);
2. a pinned commit of TheMythologist's GenP LFS mirror:
   `media.githubusercontent.com/media/TheMythologist/GenP/9c3a5c1bac86865c546e5b341b86235ec963b926/.../installer.zip`
   (byte-identical to the primary archive).

The old IPFS gateway (`http://140.238.101.171:8080/...`) timed out and was
removed so it cannot stall the fallback loop. The PowerShell download helper
now uses `Invoke-WebRequest -TimeoutSec 600`. Test evidence is in
`work/fallback-service/` and `docs/VERIFICATION.md` (section 14). The framework
asset should be moved onto a long-lived/current release when the next release
is published; the v4.2.2.1 asset must stay available until then.
