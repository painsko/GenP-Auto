# App downloader ("Older Versions Downloader") - how it works now and what is planned

Status (2026-12-14): the old manual console is still available, and the
GenP-Auto v4.2.2.1 build also has the automated human-friendly flow: manifest
app/version/language selection, hidden OVD download with an expected-size
progress bar, silent install into `C:\Program Files\Adobe`, plugin/preset
migration and automatic patching of the new install. A real After Effects
27.0.1 download (~4.66 GiB) completed; the silent install path was fixed
against the actual OVD output/layout afterwards. See "Automated flow
(implemented 2026-12-14)" below.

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
   - tries to set the console icon to `Skull.ico` if present;
   - logs to the GenP log.
3. `_OpenAdobeDownloadsFolder()` opens the `Adobe Downloads` folder next to the
   EXE (creates it if needed).

The same helper is called from the Options Save path after unchecking the
checkbox.

Important: the cmd window title is used by the helper and by
`test_full_downloads.au3`. Do not rename it without updating both.

## Automated flow (implemented 2026-12-14)

Source: `work/GenP-v4.2.2-UI/GenP-adobeApps.au3` (included by
`GenP-v4.2.2.au3`). Extra includes: `ComboConstants.au3`, `GUIComboBox.au3`.

### Downloads tab UI

The tab now has:

- **App** combo: 27 human-readable apps (After Effects, Photoshop, Premiere Pro,
  Media Encoder, Illustrator, InDesign, Audition, Character Animator,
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
platforms with a `languageSet` (with `buildGuid` or manifest URL) are included,
and versions are sorted newest first. The tab shows the TSV result; the temporary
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
   UI remains responsive and can show progress and cancel.
4. Downloads run hidden with live log and Cancel. Before starting the OVD, the
   hidden helper mode `-dlplanbytes` resolves Adobe's manifest, dependencies and
   application JSON to an expected payload size. While the OVD runs, GenP-Auto
   sums the payload bytes in the newest `Install_<SAP>_<version>_*` folder and
   shows `downloaded / total`. The bar is capped at 99% until completion; if the
   total cannot be resolved, it falls back to the tqdm percentage/pulse.
5. Success requires exit code 0 **and** the marker `DOWNLOAD COMPLETE` in the
   OVD log (the OVD in the EXE is the GenP v4.2.1 build; it does not print
   `- VERIFIED`). `DOWNLOAD INCOMPLETE` is rejected. The old/new installer
   layouts are both accepted: the real OVD stages `setup.exe` +
   `products\driver.xml`; the newer layout additionally has `packages` and
   `resources`.
6. Cancel terminates the process tree and leaves completed packages for the next
   attempt (`--skipExisting`).
7. The staged set is found as
   `Adobe Downloads\Install_<SAP>_<version>_<language>` containing `Set-up.exe`,
   `products\driver.xml` (and optionally `packages`, `resources`).

### Install

The staged `setup.exe` (case-insensitive; newer sets may call it `Set-up.exe`) is run from its workspace with `--silent=1`.
`--silent=1` was determined empirically from the OVD's embedded Adobe Installer
6.5.0.348: `--silent`, `-silent`, `--mode=silent` and `--silent=true` still
showed the "Adobe Installer" GUI, while `--silent=1` ran headless and returned
an exit code. The generated `products\driver.xml` already contains
`<InstallDir>C:\Program Files\Adobe</InstallDir>` and the chosen language, so
GenP does not need to pass them. After the installer exits, GenP checks the exit
code and finds the new/changed app folder under `C:\Program Files\Adobe`.

If the installer exits non-zero, the task dialog now makes clear that the
download itself completed: it shows the setup path and any Adobe programs that
are still running, explains the manual steps, and offers **Run installer
manually**. The same button is always available on the Downloads tab and starts
the newest complete installer set in its normal window. No re-download is
needed.

Partially verified: the complete After Effects 27.0.1 download succeeded
(~4.66 GiB) and the OVD output/layout was observed. The silent install,
migration and auto-patch run still need one real end-to-end confirmation.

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
- `analysis/verify_cc6111.py`, `analysis/cc6111_generic_patch.py` - CC 6.11.1
  fallback verification.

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
  and prints `DOWNLOAD COMPLETE`. It does not fetch the fixed IPFS installer
  set used by the newer decompiled source.
- The installer's `--silent=1` switch was verified with the embedded installer
  6.5.0.348; one full silent install of a real downloaded app is still pending.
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
- It writes an installer set: `Set-up.exe`, `packages/`, `resources/` and
  generated metadata (`driver.xml`, application JSON etc.).
- The generated `driver.xml` has an `<InstallDir>` value. In the decompiled OVD
  it is hardcoded as `C:\Program Files\Adobe` (check `DRIVER_XML` in
  `decompiled_main.py`). So **when the user runs the generated `Set-up.exe` as
  administrator, the app is installed into the normal Adobe install root by
  default**. The OVD/GenP itself does not run `Set-up.exe`.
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

No full Adobe app install was performed. No download of a multi-GB app package
was performed; the listing of available 2027 versions and the installer-set
generation path were the checks.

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
tab, Downloads is 7). Inserting tabs before Log requires updating that constant.

## Useful references

- `upstream/v4.2.1-hotfix/GenP/resources/mitmproxy/decompiled_main.py` - OVD logic
  (product manifest, installer set generation, driver XML).
- `analysis/autoit/main.exe` - same OVD binary resource.
- `docs/evidence/ovd-help.txt` - captured help.
- `docs/evidence/adobe-manifest-products-2026-12-14.txt` - SAP code to product
  name mapping; `analysis/parse_manifest_products.py` regenerates it.
- `docs/evidence/adobe-manifest-app-versions-2026-12-14.txt` - latest app
  versions from the saved Adobe manifest (`analysis/parse_manifest_versions.py`).
- `docs/BUILD.md` - test build harness and required env redirection.
- `docs/WORKSPACE_MAP.md` - resource/asset locations.
