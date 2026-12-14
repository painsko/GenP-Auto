# App downloader ("Older Versions Downloader") - how it works now and what is planned

Status: current download flow is implemented and tested. Install-into-normal-folder
integration and plugin/preset migration are **not implemented**; the operator
deferred that work to a new session.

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

## Latest operator requirements (added 2026-12-14, binding for next session)

Additional requirements from the operator after the first handoff:

- **No raw SAP codes for normal users.** Most users do not know what
  `PHSP`, `AEFT`, etc. mean. Replace the code-based interaction with
  human-readable app names (and version/language choices). The current
  Downloads-tab text that says "choose a product code such as PHSP..." and the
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
install directory; the one-click flow must run the installer so apps land there.
Staging of the downloaded installer packages can remain under the GenP folder
or a temporary location. Then run the plugin/preset migration step.

## Suggested implementation plan (not done)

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
