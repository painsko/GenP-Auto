# UI redesign notes

The UI work is in `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3`; the release folder
`GenP-Auto/` contains the built EXE, `config.ini` and `README.md` (the icon is
embedded in the EXE).
The screenshots are kept in `work/screenshots/`.
The downloader, installer and migration code lives in
`work/GenP-v4.2.2-UI/includes/` (`download-install.au3`, `migration.au3`,
`ui-cli.au3`), included by the main source.

## Visual direction

- Window enlarged from 595x610/685 to **660x720** client area.
- Dark slate header band with monogram tile `G`, title, version, subtitle and
  three header links (Wiki, Source/issues, Check updates).
- Windows 11 DWM rounded corners and dark title bar requested through
  `DwmSetWindowAttribute` (attributes 33 and 20/19), failure-tolerant on
  older Windows.
- Light content background `0xFBF8F6`, white cards, accent orange `0xF6823B`
  (the values in the source are RGB).
- Consistent Segoe UI fonts; monospace `Consolas` for the log.
- Compact splash (`560x320`, popup, dark) shown for ~1.5 s (was ~5 s).
- Tab strip at y=80 with fixed tab-item width **72 px**; this was reduced from
  74 px so all nine tabs fit after adding Downloads.
- Tab order (v4.2.2.3): Main(0), **Downloads(1)**, Options(2), WinTrust(3),
  Hosts(4), Proxy(5), Firewall(6), AGS(7), Log(8). The constants are
  `$g_iDownloadsTabIndex = 1` and `$g_iLogTabIndex = 8`; during patch/restore
  the Main, Downloads and Log tabs stay reachable, other tabs remain locked.

## Source changes

Inserted before `MainGui()`:

- `_UiApplyWindowChrome($hWnd)` - DWM corner/dark title bar.
- `_UiSetText(...)` - font/color/background helper.
- `_UiStyleProgress($id, $iColor)` - progress bar theming helper.
- `_UiCardBase`, `_UiCardTitle`, `_UiToolCard` - white card helpers.
- `_UiButton`, `_UiCheckbox` - button/checkbox helpers.
- `_UiMakeStaticLabelsClickThrough($hWnd, $aKeepNotify)` - clears `SS_NOTIFY`
  on decorative labels of any AutoIt GUI, then restores it on the listed
  controls; `_UiFixStaticHitTesting()` applies this to the main window.
- `_LaunchAdobeDownloader()` - extracts and starts the embedded OVD console.
- `_OpenAdobeDownloadsFolder()` - creates/opens the download folder.
- `MainGui()` was fully rewritten with the new layout but keeps the same control
  variable names and event semantics.

Color constants newly declared at the top:

```autoit
Global Const $g_cUiBackground = 0xFBF8F6
Global Const $g_cUiCard = 0xFFFFFF
Global Const $g_cUiHeader = 0x271811
Global Const $g_cUiHeaderMuted = 0xAFA39C
Global Const $g_cUiHeaderLink = 0xFDC593
Global Const $g_cUiText = 0x271811
Global Const $g_cUiTextMuted = 0x80726B
Global Const $g_cUiAccent = 0xF6823B
Global Const $g_cUiLink = 0xA6510F
Global Const $g_cUiProgressBack = 0xF0E8E2
Global Const $g_cUiError = 0x2828C6
```

New global control IDs: `$idBtnOpenDownloader`, `$idBtnOpenDownloadsFolder`.
New event cases in the main `Select` near `$idBtnSaveOptions` call
`_LaunchAdobeDownloader()` / `_OpenAdobeDownloadsFolder()`.
The automated flow adds `$idDlAppCombo`, `$idDlVersionCombo`, `$idDlLangCombo`,
`$idDlStatus`, `$idDlLastResult`, `$idBtnDlInstall`, `$idBtnDlDownload`,
`$idBtnDlRefresh`, `$idBtnDlMigrate`, `$idBtnDlMigrateLog`. `$idBtnOpenDownloader`
is now the advanced **Console** button and `$idBtnOpenDownloadsFolder` the
**Open folder** button.

The old Options -> Save downloader block was refactored to call
`_LaunchAdobeDownloader()`; the option checkbox still exists, relabelled
"Open app downloader on save" in the UI.

The Options tab was rebuilt as five white cards (First run, Scan options, Patch
options, Hosts options, Clean options). The Log tab got a title/hint, larger edit
area, Consolas font and cleaner Copy/Diagnostics buttons.

## Main window layout

MainPage layout in the new `MainGui()` (all coordinates in client pixels):

- Header: 0..80; logo tile 20,16 48x48; title 78,9; version 170,22;
  subtitle 80,46; header links right-aligned at x=474..640.
- Tab control at 0,80 with 660x640.
- Main tab:
  - heading at 20,118; hint at 20,139.
  - list view at 20,160, 620x350; columns 22 / 476 / 105.
  - quick-select buttons at y=522 (5 x 116x28, x=20,146,272,398,524).
  - progress bars at y=560 (620x18) and y=584 (620x5).
  - action buttons at y=602 (5 x 116x38) with the existing imageres resource
    icons and tooltips.
- Options cards begin at y=118; heights and gaps were chosen so all controls
  fit above y=700. See source around `$hOptionsTab` for the exact literals.
- Tool tabs (WinTrust, Hosts, Proxy, Firewall, AGS) use a white info
  card at 20,118 (170 px high; Proxy has a status line inside) and three column
  action buttons at y=308 / 354, 190x38.
- Downloads tab (rebuilt): card at 20,118 (620x160) with App/Version/Language
  combos (y=194), status label at y=226, action row at y=290 (Download &&
  install, Download only, Refresh list, Open folder, Console); second card at
  20,342 (620x184) for migration information and last result; migration buttons
  at y=540. See "Downloads tab" below.
- Log tab: edits at 20,160, 620x456; Copy/Diagnostics at y=630.

Container list column widths were updated in all places where the list-view
columns are created:

- `FillListViewWithInfo`: 0 / 616
- `_PrepStatusScreenLayout`: 0 / 616
- `FillListViewWithFiles`: 22 / 476 / 105

The header text for the "Collapse All" clickable list column is unchanged; the
click handler is `_Collapse_All_Click` and toggles on any column click.

The per-tab "GenP Wiki" labels were removed. Instead the header has one Wiki
link; all `$g_idHyperlink*` variables are assigned the same header control ID so
the existing `hL_WM_COMMAND` OR-check still works. The footer repository label
is now another header link.

The Save Options button's system icon (`imageres.dll` index 5358) rendered as a
broken icon on this Windows build; it was removed. Other imageres indexes
(Path, Search, Patch, Modified, Restore, Copy) were kept and looked correct in
screenshots.

## Screenshots

Source files: `work/screenshots/` (the release folder no longer ships
screenshots).

- `main.png` - main tab after the splash.
- `splash.png` - new 1.5 s splash.
- `options.png` - options cards.
- `downloads.png` - new automated Downloads tab (app, version and language
  combos; migration card and buttons; recaptured from the polished test build
  with the underlined header links).
- Also captured during testing under `work/screenshots/`: `wintrust.png`,
  `hosts.png`, `proxy.png`, `firewall.png`, `ags.png`, `log.png`.
- Tauri 2 UI (v4.2.2.7, built-in demo preview, embedded in the root README;
  refreshed 2026-12-15): `ui-home-4.2.2.7-light.png`,
  `ui-home-4.2.2.7-dark-selection.png`, `ui-install.png`,
  `ui-install-done.png`, `ui-options.png`, `ui-popups.png`, `ui-log.png`;
  update banner preview: `update-detected-preview.png`.

The main splash screenshot shows the new dark splash with the orange G tile,
progress bar and credits.

## Preview / test workflow

See `BUILD.md` for full commands. Summary:

1. `python analysis\make_preview.py` creates a scrapable preview source with
   `#RequireAdmin` removed and FileInstall stubbed.
2. Compile with `analysis\build_compile.ps1` to `work/GenP-preview/GenP-preview.exe`.
3. The former capture harnesses (`capture_preview.ps1`, `capture_tabs.au3`,
   `capture_splash.ps1`) were removed in the 2026-12-15 cleanup; the existing
   screenshots are in `work/screenshots/`.

The full resource test build (`make_fulltest.py`) confirms that the new
Downloads button, when clicked, extracts the real OVD `main.exe` and opens the
"Adobe Older Versions Downloader" console once TEMP/APPDATA are redirected to a
workspace folder (see `BUILD.md` for why). The UI preview alone uses the stub,
so clicking the Downloads button there only shows the "could not be extracted"
message.

The automated flow is tested with the no-admin, full-resource CLI test build
(`analysis\make_clitest.py`), which copies the included source and adds a
test-only Adlib that opens the Downloads tab. Combo changes are driven through
WM_COMMAND in the test harness and, since the follow-up fix, also by a real
mouse click in `analysis\test_ui_clickthrough.py`; the hidden download/cancel
path was exercised with Photoshop 28.0.1. `analysis\test_manifest_parse.py` and
`analysis\test_migration_fixture.py` cover the manifest parser and migration
engine without a network/Adobe install. See `VERIFICATION.md`.

## Downloads tab (automated flow, 2026-12-14)

- App combo: 27 friendly app names mapped to SAP codes in
  `includes/download-install.au3`; no raw code is requested.
- Version combo: `Latest available` until the manifest is loaded, then the real
  versions for the selected app (newest first).
- Language combo: 17 common language codes plus `ALL`; default follows
  `@OSLang` (German `de_DE` on the test machine).
- Combo selection event: `hL_WM_COMMAND` handles `CBN_SELCHANGE` for
  `$idDlAppCombo` and calls `_DlOnAppSelectionChanged()`, which loads the
  manifest if needed and refills the version list.
- Buttons call `_DlStartFlow(True)` (download+install), `_DlStartFlow(False)`
  (download only), `_DlRefreshAppList()`, `_DlRunManualInstaller()` (run the
  downloaded `Set-up.exe` directly, with `setup.exe` as fallback),
  `_DlRunMigrationStandalone()`,
  `_DlOpenMigrationLog()`, plus the existing manual console/open-folder
  functions.
- Task dialog: 600x420 topmost window with step label, progress bar, read-only
  edit log and Cancel/Close button. The main window is disabled while it is
  open. It is used for download, silent install and migration and for the
  standalone migration action. On an install failure it lists running Adobe
  programs, shows the installer path and the manual steps, and offers a
  **Run installer manually** button before the dialog closes.
- Manifest loading has its own small modal dialog with Cancel. It runs the same
  compiled EXE with hidden helper mode `-manifestfetch <out.tsv>`.
- Migration log: `migration_log.txt` next to the EXE; Open migration log opens
  it.

### Manual installer fallback (2026-12-14 follow-up)

- The Downloads tab now has a visible bottom card titled **Automatic install
  failed? Run the installer yourself** with a **Run installer manually**
  button. The top description also points to it.
- `_DlRunManualInstaller()` looks for the selected app/version's complete
  installer set, falls back to the newest `Adobe Downloads\Install_*` folder,
  completes any missing `Application.json`/packages/installer framework first
  (`_DlEnsureApplicationData()` and `_DlEnsureInstallerSet()`), lists currently
  running Adobe programs, asks for confirmation and launches `Set-up.exe`
  (fallback `setup.exe`) in its normal window through `_DlStartManualSetup()`.
- A failed silent install in `_DlStartFlow()` no longer just says "See the log
  above": the task dialog explains that the installer set is complete, shows
  the running Adobe programs and the setup path, and offers the same manual
  start button. The Downloads tab's last-result line keeps the instruction
  after the dialog is closed.
- New globals/functions in `includes/download-install.au3`: `$idBtnDlManual`,
  `_DlFindNewestWorkspace()`, `_DlFindSetupExe()`, `_DlRunningAdobeApps()`,
  `_DlRunManualInstaller()`, `_DlStartManualSetup()`. `_DlTaskFinish()` gained
  optional manual-setup parameters and an optional button.
- UI preview screenshot: `work/screenshots/downloads_manual.png` (captured on
  the pre-v4.2.2.2 build; the Downloads layout is unchanged apart from the
  updated `Set-up.exe` wording).

## Click-through fix (2026-12-14 follow-up)

Symptom reported after the first downloader build: the App / Version / Language
dropdowns in the Downloads tab and the links top right (Wiki, Source/issues)
could not be clicked, while buttons outside the white cards
still worked.

Cause: AutoIt creates static labels with `SS_NOTIFY`. In the new layout the
older, large decorative labels (`_UiCardBase` card backgrounds and the
`$hUiHeaderBg` header background) sit above the newer interactive controls in
Z-order. At a combo point Windows' hit test returned the card label with
`HTCLIENT`, so the click never reached the ComboBox; at a header link it
returned the header background. Clearing `SS_NOTIFY` from the card label at
runtime immediately made the dropdown open, confirming the cause.

Fix: `_UiFixStaticHitTesting()` is called at the end of `MainGui()` after all
controls exist. It uses `_UiMakeStaticLabelsClickThrough()` to enumerate every
`Static` child of `$MyhGUI`, clear `SS_NOTIFY`, and then restore `SS_NOTIFY`
only on the three deliberate header links (`$g_idHyperlinkMain`,
`$g_idRepositoryLink`, `$g_idUpdateLink`). The helper uses `$MyhGUI` itself, not
`GUICtrlGetHandle($MyhGUI)` (that returns 0 for a GUI handle, which was an
intermediate dead end). The three card/header backgrounds, descriptions,
headings and status labels are now click-through, so controls inside cards
(including the Options checkboxes/fields) receive their clicks; only the
intended links keep click notification.

Verification: `python analysis\test_ui_clickthrough.py` launches the
full-resource no-admin test build, checks that only the four header links
retain `SS_NOTIFY`, opens the App dropdown with a real mouse click, changes
After Effects to Media Encoder and waits for the version dropdown to fill from
the manifest (`27.0.1`). Output is in
`docs/evidence/ui-clickthrough-test-2026-12-14.txt`.

## UI polish (2026-12-14 follow-up)

- The header links now use the underline font style so they read as
  clickable links; the Wiki link also has a tooltip (the other two already had
  one).
- The one-time "Before You Update" notice was rebuilt as a 520x450 branded
  dialog: the same dark header band as the main window (monogram, GenP, the
  current version, subtitle), a white content card, the existing message,
  modern buttons and an issue-report link in the new dark-accent `$g_cUiLink`
  colour. It is centred
  on the main window instead of using Windows' default placement, so it follows
  GenP to a second monitor. The title bar caption is
  `GenP-Auto v<version> - Update notice`.
- The notice uses the same generic click-through helper: after building all
  controls, only its report-issues label keeps `SS_NOTIFY`. The OK button gets
  initial focus.
- Runtime check after the polish: only `Report issues with this unofficial
  version` retains `SS_NOTIFY` inside the notice; the card background over it
  returns `HTTRANSPARENT` and the link returns `HTCLIENT`.
  Output: `docs/evidence/ui-polish-2026-12-14.txt`.

## Validation performed

- `Au3Check` exit 0, no errors/warnings after the final UI edits.
- 9 tab items found in the preview; all tab screenshots captured.
- Real mouse click on the Downloads App dropdown opened the list and the
  version combo filled from the live manifest (see above).
- Header links are underlined and the update notice renders as described above
  with only its issue link clickable.

## Browser link fix (2026-12-14 follow-up)

Clicking a header link in the elevated release triggered a Brave crash dialog
with exception `0x80000003` (STATUS_BREAKPOINT). This matches the Chromium
elevated-application link launch problem: `ShellExecute()` from an elevated
process starts the browser elevated, and Chromium browsers can fail in that
context.

`_OpenExternalUrl($sUrl)` now:

- builds `cmd /d /c start "" "<url>"` (URLs are quoted; embedded `"` is doubled);
- when GenP is elevated, starts that command through `_RunInShellToken()` using
  the desktop shell's token and `CreateProcessWithTokenW` with
  `CREATE_NO_WINDOW`;
- when GenP is not elevated, runs the same command through `Run()`;
- falls back to `ShellExecute($sUrl)` only if the command cannot be started.

The three external-link sites (Wiki, Source/issues, update-notice issue link)
call `_OpenExternalUrl()`. `ProcessConstants.au3` was added for
`$PROCESS_ALL_ACCESS`. The diagnostic build confirmed that the link handler sees
the synthetic WM_COMMAND and that `_OpenExternalUrl()` receives each URL; in
the agent session, browser launches from AutoIt child processes did not open a
tab, whereas the same `cmd /c start` from PowerShell did, so the final elevated
launch still requires a normal user-run release test.
- Downloader test in full-resource build:
  - button clicked and real `main.exe` extracted (18,401,223 bytes) to redirected
    temp;
  - console window titled "Adobe Older Versions Downloader" found;
  - OVD version listing confirmed 2027 app versions (see `DOWNLOADER.md`).
- The elevated release EXE was exercised at the window/control level by the
  v4.2.2.2 clean-sandbox end-to-end run (Download && install, silent install and
  automatic patch; see `VERIFICATION.md`). Older UI click-through checks used
  the non-admin test copy. Final EXE checks (PE x64, manifest, self-hash,
  embedded files) are in `VERIFICATION.md`.

## Fully automatic patch after install (v4.2.2.3)

- `_DlTaskFinish()` has an optional `$bAutoClose` parameter. A successful
  install with a queued patch calls it with `True`; the completion dialog
  closes itself after about 900 ms instead of waiting for **Close**.
- The queued automatic patch starts through the normal main-loop
  `$g_bAutoPatchPending` path. While it runs, the Downloads status line shows
  progress; on completion the result is written to the Downloads status and
  last-result lines, and the UI returns to the Downloads tab instead of the Log
  tab. Error/abort paths update the same status line.
- `WM_NOTIFY` tab locking during patch/restore now allows the Downloads tab
  (index 1) in addition to Main and Log.
- `analysis/make_clitest.py` and the UI/e2e helper scripts select Downloads
  with index 1.

## v4.2.2.4 additions

- **Update check:** the header has a fourth link, **Check updates**
  (`$g_idUpdateLink`, y=58; the other three links moved up to y=4/22/40 to fit).
  At startup GenP-Auto runs a hidden self-helper (`-updatecheck`) that queries
  GitHub's latest release and writes a small result file next to the EXE. The
  main loop polls without blocking; when a newer tag exists, the link changes
  to `Update available: <tag>` and clicking it opens the release page. Clicking
  **Check updates** while no update is known runs the check synchronously and
  reports "Up to date", "Update available" or the error. `[Options]
  CheckForUpdates=1` enables the startup check (default).
- **Downloads cleanup:** the Downloads tab has a **Clean up downloads** button
  (414,540,226,36) between the migration controls. It reports the size of
  `Adobe Downloads`, counts downloaded app installer sets and, after
  confirmation, removes only direct `Install_*` folders under that directory.
  The `_installer` framework cache and any other files are kept. The Options
  tab has a new checkbox, **Delete installer sources after a successful
  install** (32,580,400,22), stored as `[Options] DeleteSourcesAfterInstall=0`.
  When enabled, a successful Download && install removes the just-installed
  workspace and reports the freed space.
- **Free-space check:** `_DlStartFlow` checks free space before starting the
  OVD download. It subtracts an existing partial workspace of the same app and
  version, adds a 300 MB reserve for the installer set/metadata, and stops
  with a clear task message if the drive is too full. Available/needed sizes
  are written to the task log.
- The header-link regression now expects four `SS_NOTIFY` labels; the test
  (`analysis/test_ui_clickthrough.py`) was updated accordingly.

## Tauri 2 redesign (merged in v4.2.2.5, default UI since v4.2.2.6)

- The Tauri 2 redesign was merged into `main`; its Windows 11 Fluent
  frontend lives in `ui/` (`ui/web/` HTML/CSS/JS modules and the Rust bridge in
  `ui/src-tauri/`). Since v4.2.2.6 it is the default UI; since v4.2.2.7 the
  Windows installer installs it as `GenP-Auto.exe` next to
  `GenP-Auto-engine.exe` and `config.ini`.
- Screens: Home, Install, Options, Pop-up fixes, Help, Log. The engine keeps
  owning patching, downloads, installers, migration and state; the frontend
  drives it through the hidden `-ui-scan`, `-ui-patch`,
  `-ui-install` and `-ui-popup` CLI modes, reads the engine log files
  and opens the classic window with `-nosplash` / `-tab`.
- Home shows each installed app as a selectable card with the Adobe app icon
  and a circular checkmark (clicking the card also toggles it); selected cards are highlighted, and
  **Select all** / **Clear selection** provides the bulk toggle. Apps can be
  patched individually with
  **Patch selected** (the engine filters `-ui-patch` by the selected app
  groups), and **Patch all** still patches the full scope.
- **Patch selected** / **Patch all** leave a persistent result card on Home.
  It shows the engine's summary (including when no files were changed) and a
  link to **Open full log**; the Log screen reads the combined engine logs and
  the classic Log tab receives the same text with `-tab log -uilog <path>`.
  The result card uses an info state when a run only leaves files unchanged.
- Home separates confirmed work from unverified files: **Needs patching**
  counts only `Unpatched` / `Modified`; a fourth **Not verified** stat counts
  `Unknown` / `Skipped` / `Unverified` / `Unsupported`. App cards use
  **Up to date**, **No action needed**, **Needs patch**, **Not verified**,
  **Unsupported build** and **No patch needed**. **Patch all** still checks
  `Unknown` files once; the engine remembers no-match attempts as `Unverified`
  in `[Unverified]` in `patch_states.ini` (file MD5 + patching-config/engine
  fingerprint). The per-file `SKIPPED` reasons and the log lines that do
  require restoring a `.bak` are documented in `docs/PATCH_STATUS.md`.
- Reduced-motion handling: both `@media (prefers-reduced-motion: reduce)`
  blocks limit animation iterations to one. A machine with Windows
  "Animation effects" disabled previously turned the infinite 700 ms spinner
  into a 1 ms loop (1000 rotations/s); it is now a static indicator while the
  adjacent status text carries the busy state.
- The UI embeds `requireAdministrator` (`ui/src-tauri/manifest.xml`) so
  its engine children inherit elevation; the classic tabs remain available
  via **Open full window** (including Download only, Run installer manually,
  Console and Clean up downloads). The GitHub update check is now also in the
  new UI: the bootstrap option starts a check, Help has **Check for updates**,
  and a newer release shows an **Update available** banner with the release
  link and a Dismiss action.
- See `ui/README.md` and `docs/UI_REDESIGN_PLAN.md` for the design, engine
  lookup order (`GenP-Auto-engine.exe` next to the UI or `GENP_ENGINE`),
  build instructions and the current limits.

## Topaz page (v4.2.2.10)

- The default UI now has a separate **Topaz** screen
  (`ui/web/js/screens/topaz.js`). It is registered in `state.js`, `boot.js`,
  `index.html`, `events.js` and `styles.css`; the Rust bridge is
  `ui/src-tauri/src/commands/topaz.rs` (`topaz_status`, `start_topaz_action`,
  `topaz_action_status`, `pick_installer`).
- The screen loads `topaz_status` and renders product cards (install state,
  patch state, official installer downloads, Apply/ Restore / Install from
  file), an **AI models** list with size and installed/app-ready state, and
  one action card with progress for long-running work. The shipped catalogue
  currently contains Topaz Video and Topaz Photo (1.8.2); Gigapixel AI is
  deferred.
  When the app is not installed, its **Download & install** action sits on the
  product card; the former separate installer download section is gone. The
  Topaz sidebar entry and product card use the custom gem icon. Refresh always
  starts a fresh status request, shows a spinner/`Refreshing…` on the button
  and `Checking…` in the section while loading, disables the button while
  loading and times out a stuck status request after 20 seconds.
- Model rows call `start_topaz_action` with `action="download-model"` plus the
  product and model id. Their labels are **Installed**, **Register** (files
  present, settings missing) and **Download**. The engine does the ETag/size
  checks, resumable curl transfer, extraction, detection and Topaz registry
  updates; the UI never writes the Topaz model folder itself.
- Tests: `analysis/test_ui_topaz_models.mjs` covers the Topaz model action in
  the demo backend; `analysis/test_topaz_patch.py` covers the engine download
  flow. The Rust command surface is checked by the Tauri build; a live
  click-through of the built Topaz page is still pending.

## Plugins page (2026-12-20, unreleased)

- A new top-level **Plugins** screen sits directly after Topaz in the sidebar
  (`data-screen="plugins"`, `ui/web/js/screens/plugins.js`) and is wired through
  `state.js`, `boot.js`, `events.js`, `index.html`, `styles.css` and the
  `en.js`/`zh-CN.js` dictionaries. The Rust bridge is
  `ui/src-tauri/src/commands/plugins.rs` (`plugins_status`,
  `start_plugins_action`, `plugins_action_status`).
- Host chips at the top (After Effects, Premiere Pro, DaVinci Resolve,
  Cinema 4D) come from the engine JSON, which reads `Plugins/catalog.ini`.
  The UI has no second host or suite list: `analysis/test_ui_plugins_catalog.mjs`
  compares the catalogue, the demo backend and the Plugins module strings.
- Selecting a host shows only the suites Maxon documents for that exact suite
  version: Red Giant 2027.1.0 (includes Universe 2027.1.0) for all four hosts
  and Cinema 4D 2027.1.1 for Cinema 4D. There is no separate Universe card.
  Each suite card shows install state, catalogue version, supported hosts,
  installer size/downloaded state and the patch state. A card has exactly two
  buttons: **Install** and **Restore originals**. Install is the single
  combined action: it downloads the pinned installer when it is missing, runs
  the silent installer when the suite is not installed, then applies the
  suite's patch profile automatically. If the suite is already installed (for
  example after Restore originals) it applies the patch in place without
  downloading or installing again. Install is disabled while the suite is
  already patched, while a required host is running, or while an action is
  busy; the engine repeats the running-host check before the patch phase.
- **Maxon App 2027.1.1 is the first card on every host and is marked
  Required.** Its card says "Required for license activation. Install and
  patch Maxon App before the plugin suites work." The other suites show
  "Maxon App is required. Install it first." and their Install buttons stay
  disabled until Maxon App is installed. Without it the Red Giant plugins
  report `FAILED: License needs activation. Please go to Maxon App to assign
  your license.`
- A host process that is running is marked on its chip and a note names the
  applications to close; Install stays disabled for suites whose host is open
  because the Maxon installer refuses to run. Restore originals is disabled
  when no patch is applied.
- One action card (spinner, message, detail) shows long-running work polled
  from `plugins_action_status`. The engine refreshes state in each action
  result, so cards update after Install and Restore. Empty state, "catalogue
  missing" and check-failure messages are translated. The patch status uses
  recorded file size and modification time: a file replaced by a later
  installer turns the state into **Modified** until Install patches it again.
- Tests: the Plugins demo backend covers the combined install flow and restore
  in `analysis/test_ui_plugins_catalog.mjs`; `analysis/test_plugins_patch.py`
  covers the engine module on synthetic fixtures; the fast-check runner also
  runs `-ui-plugins-list` through the rebuilt engine test EXE. The operator
  exercised the real Tauri Plugins window on 2026-12-20: Red Giant 2027.1.0
  and Universe 2026.0.1 were downloaded, installed and patched through the
  screen; Maxon App 2027.1.1 was installed and patched through the combined
  `-ui-plugins-install maxon-app-2027` path after the required-card change
  (see `docs/VERIFICATION.md` sections 48-49).

## Main UI localization (2026-12-17, unreleased)

The Tauri main UI can be displayed in English (`en`) or Simplified Chinese
(`zh-CN`). Engine output, the classic AutoIt window, the installer and the
README/AGB/CREDITS stay English. The plan and scope decisions are in
[UI_LOCALIZATION_PLAN.md](UI_LOCALIZATION_PLAN.md).

- Runtime: `ui/web/js/i18n/index.js` exports `t(key, vars)`, `setLanguage`,
  `getLanguage`, `resolveUiLanguage`, `normalizeLanguage` and
  `applyTranslations`. Dictionaries are plain ES modules: `en.js` is the
  source of truth and `zh-CN.js` must define the same keys. `{name}` is
  interpolated; plural entries are `{ one, other }`, selected with
  `Intl.PluralRules`.
- Static markup: `data-i18n` replaces an element's text; `data-i18n-aria-label`,
  `-title`, `-placeholder` and `-alt` translate attributes. Put `data-i18n` on
  a text-only leaf. Elements that mix an icon or spinner with text need a
  wrapping `<span>`. `data-i18n-rich` templates use `{slotName}` tokens for
  inline `<em>`, `<strong>` or `<code>` children marked `data-i18n-slot`. The
  runtime moves those children into the translated template and never injects
  HTML.
- Language choice: Options > Appearance > Display language. The select stores
  `genp-auto-ui-language` in `localStorage`, in the same profile as the theme.
  With no stored value the UI follows `navigator.language`: a `zh-*` tag
  becomes `zh-CN`, everything else becomes `en`. `?lang=zh-CN` or `?lang=en`
  overrides the choice for demo previews, like `?theme=`.
- Switching applies the static translations, sets `<html lang>`, reruns the
  render functions and refreshes the update banner, an open pop-up detail and
  busy button labels, then persists the value. No reload and no Rust command.
- Do not translate protocol values: file status strings, phase codes, option
  keys, Topaz action ids and Adobe language codes stay untouched. Display text
  for statuses, phases and the five `POPUP_TOOLS` entries lives in the
  dictionaries; `STEP_NAMES` holds display keys.
- Engine `message` fields, logs and Rust error strings stay English. Toasts
  that wrap them translate only the surrounding sentence.
- Fonts: `--font` lists `Microsoft YaHei UI`, `Microsoft YaHei` and
  `Noto Sans SC` after Segoe; the monospace stacks keep the same CJK fallbacks.
  The display-language select uses the auto-width `language-select` class.
- Tests: `analysis/test_ui_i18n.mjs`, registered in
  `analysis/run_fast_checks.ps1`, checks dictionary parity, non-empty values,
  placeholder parity, plural shape, `data-i18n` and JS key references,
  language normalization/resolution and the dynamic key families (Adobe
  language labels, step labels, `POPUP_TOOLS`).
- Verified 2026-12-17 in the demo backend with headless Chrome: every screen,
  all five pop-up detail panels, live switches (including rich text, an open
  pop-up detail and an in-flight scan) with no console errors and no horizontal
  overflow at 1080 x 760 or 920 x 640. See `VERIFICATION.md` section 25.

## App support page (shipped in v4.2.2.13)

- The Tauri main UI adds an **App support** screen in the sidebar Support
  group, next to **Help**. It is `#screen-support`, registered in `SCREENS` in
  `ui/web/js/state.js`, imported by `boot.js` and rendered by
  `ui/web/js/screens/support.js` from `ui/web/js/support-data.js`.
- The page shows a semantic table with **App | Patch | Version** for the same
  30 apps as [ADOBE_APP_BUILD_SUPPORT.md](ADOBE_APP_BUILD_SUPPORT.md):
  12 `Current`, 1 `Limited` (the cloud Lightroom, see issue #14),
  1 `Older only` (Lightroom Classic) and 16 `No`. Statuses are badges with
  text (not color only) and use existing success, warning and neutral theme
  tokens. The table is rebuilt through `textContent` when the language
  changes.
- A primary **Open an issue on GitHub** action is the first content below the
  page heading and sits above the table. **Help** gets a matching top callout
  with **Report an issue** and **Open app support** actions before Quick start.
  Both issue actions open a prefilled
  `https://github.com/painsko/GenP-Auto/issues/new` URL with app/build,
  GenP-Auto version, what happened, and the Home/Log status or log fields. The
  buttons use the existing `data-external-url` handler and open in the normal
  browser.
- `setScreen()` now resets the main content scroll to top, so the issue action
  stays directly visible after navigating from a scrolled page.
- English and Simplified Chinese keys for the page, callout, table and status
  labels live in the existing `en.js` and `zh-CN.js` dictionaries. The sidebar
  icon uses the Segoe info glyph `E946`.
- Tests: `analysis/test_ui_support_status.mjs` checks that the 30 in-app rows
  exactly match the Markdown support list, the top placement and both issue
  URLs, and the screen wiring. Headless Chrome in demo mode covered English
  and Simplified Chinese, light and dark themes, 1080 x 760 and 920 x 640,
  live language switching, Help-to-App-support navigation, and no horizontal
  overflow. The Tauri release UI was compiled to a scratch output to confirm
  the assets bundle. See `VERIFICATION.md` section 32.
- This page was added after v4.2.2.12 and first shipped in the v4.2.2.13 UI
  binary and release packages.

## Ideas / not done

- The tool tabs have a lot of vertical whitespace; a future UI pass could add
  per-tab help cards or a status card if desired.
- Migration rules cover After Effects, Photoshop, Premiere Pro, Media Encoder,
  Audition, Illustrator and InDesign (Lightroom Classic uses shared user
  folders); the newer rules are fixture-tested, while real-layout checks remain.
  Adding another app is a rule-table change in `includes/migration.au3`.
- A clean interactive After Effects startup after patching was not verified: the
  optional sandbox launch check started `AfterFX.exe` but showed a DynamicLink
  startup error dialog. See `VERIFICATION.md`.
- The inner `GenP-Auto list` info screen still uses the old centered list-view
  text; it is functional but not part of the header redesign.
- The UI preview covered all nine tabs; this was done with the preview harness.

## UI polish pass (2026-12-20, unreleased)

After the operator asked to improve the UI, this pass kept the Windows 11
Fluent baseline and tightened hierarchy, state clarity, small-window
behaviour and light-theme caption contrast. No screen, engine call, Rust
command or option was added or renamed.

Design choices for this pass:

- Layout: the 860 px content column and card grid stay. Home's four counters
  are one connected summary strip instead of four separate cards.
- Colour: Windows accent blue and the Fluent status tokens remain the only
  action and status colours. A summary number is tinted only when it is
  meaningful (green for patched files, amber for files that need a patch).
- Type: native Segoe UI Variable with tabular numerals, Cascadia Mono for the
  log. The packaged app stays offline and uses no web fonts.
- Surface: translucent cards with 1 px borders and the gentle Mica gradient
  stay. Disabled secondary buttons now use the Fluent disabled surface.
- Interaction: the hover lift is limited to app cards that can be selected.
  Topaz model actions are quiet secondary buttons and a finished model is a
  status pill instead of a disabled primary button.

Changes:

- Home (`ui/web/index.html`, `js/screens/home.js`, `styles.css`): `#stats`
  is one bordered container with four cells; each cell shows its number above
  the label. `renderStats()` sets `data-tone="ok"` on the patched counter and
  `data-tone="warn"` on the needs-patching counter when their value is above
  zero, and clears the tone when there is no scan. The 980 px media block now
  keeps the strip in 2 x 2 cells instead of four full-width cards, which
  removes 171 px of height at the minimum 920 x 640 window (1237 -> 1066 px
  document height). The select-all toolbar is grouped on the left, and app
  cards with `data-selectable="false"` no longer lift on hover.
- Topaz (`js/screens/topaz.js`, `styles.css`): model rows get hairline
  dividers and only secondary Download / Register buttons. An installed and
  registered model shows a green Installed pill and no button. The new
  `#topazModelMeta` shows the installed / total model count; `#topazMeta`
  shows installed / total products. Both strings come from i18n (en and
  zh-CN) instead of the raw English engine message.
- Plugins (`js/screens/plugins.js`, `styles.css`): host chips show a count
  pill, carry an `aria-label` with host, suite count and Running when
  relevant, and expose `aria-controls="pluginsGrid"` (the grid is a
  `tabpanel`). `#pluginsMeta` counts the installed / total suites for the
  active host via `plugins.metaSuites` in both languages; the old engine
  message counted all suites regardless of the selected host.
- Buttons and accessibility (`styles.css`, i18n): the
  `.secondary:disabled:not(.is-loading)` rule gives disabled secondary buttons
  the disabled surface and disabled ink (opacity 1); `.secondary` and `.ghost`
  get press feedback. The light `--faint` token changed from `#8a8a8a` to
  `#696969` (at least 4.5:1 on the light canvas, sidebar tint and cards), which
  affects nav captions, inactive wizard steps and hints. `#8a8a8a` was 3.16:1
  on the light canvas.
- Tests: new `analysis/test_ui_polish.mjs`, registered in
  `analysis/run_fast_checks.ps1`, guards the strip, the 2 x 2 narrow layout,
  the tone logic, the disabled style, secondary Topaz buttons, the installed
  pill, localized meta strings, host counts and aria, and the light faint
  contrast.

Evidence screenshots:
[home before](evidence/ui-polish-2026-12-20-home-before.png),
[home after](evidence/ui-polish-2026-12-20-home-after.png),
[home 920 before](evidence/ui-polish-2026-12-20-home-920-before.png),
[home 920 after](evidence/ui-polish-2026-12-20-home-920-after.png),
[Topaz before](evidence/ui-polish-2026-12-20-topaz-before.png),
[Topaz after](evidence/ui-polish-2026-12-20-topaz-after.png),
[Plugins after](evidence/ui-polish-2026-12-20-plugins-after.png).

### Status chips follow-up (2026-12-20)

The operator asked to drop the second status sentence under the card header.
The pill on the right now carries installed and patch state in one short
label; the old full sentence is the pill's title (tooltip).

- Plugins: `patchSummary()` returns `{ label, tone, detail }` and the
  `plugin-status-chip` shows `Not installed`, `Installed · not patched`,
  `Installed & patched`, `Patch outdated`, `Unsupported build` or
  `No patch available`. The separate `Required` chip stays. Installed cards
  show the plain `Version x` meta; not installed cards omit it.
- Topaz: product cards use the same combined states. The duplicate
  `Not installed` meta line is omitted, installed cards show `Version x`, and
  the pack line is shortened to `Patch pack {version}` while the full pack
  name stays as the line's title.
- CSS: `.topaz-patchline` and `.topaz-dot` are removed. `.topaz-chip` never
  wraps and has `is-ok`, `is-warn` and `is-info` tones (`is-installed` remains
  for the model pills). `.topaz-grid` stacks at 980 px instead of 700 px so
  the longer pills do not squeeze card headers at the 920 px minimum window.
- i18n: new keys in en and zh-CN are `topaz.state.installedPatched`,
  `topaz.state.notPatched`, `topaz.state.modified`, `topaz.state.noPatch`,
  `topaz.patchPackVersion`, `plugins.version`, `plugins.state.installedPatched`,
  `plugins.state.notPatched`, `plugins.state.modified`,
  `plugins.state.untracked` and `plugins.state.noPatch`.
- Tests: `analysis/test_ui_polish.mjs` now also guards the removed status
  line, the combined chips, the tone classes, the 980 px grid rule and the new
  i18n keys. Evidence screenshots:
  [Topaz before](evidence/ui-status-chips-2026-12-20-topaz-before.png),
  [Topaz after](evidence/ui-status-chips-2026-12-20-topaz-after.png),
  [Plugins before](evidence/ui-status-chips-2026-12-20-plugins-before.png),
  [Plugins after](evidence/ui-status-chips-2026-12-20-plugins-after.png),
  [Topaz 920](evidence/ui-status-chips-2026-12-20-topaz-920-after.png),
  [Plugins 920](evidence/ui-status-chips-2026-12-20-plugins-920-after.png).

### Background design proposals (preview only, 2026-12-20)

The operator asked for background variants. Four proposals plus the current
gradient were rendered in light and dark at 1080 x 760 from the demo Home
screen. These previews only override `body` background in the browser; none of
round 1 was adopted (production later took G Tiefblau from round 2, see below).

| Variant | Direction |
|---|---|
| A · Ruhig | Almost flat cool grey with one soft light wash at the top. Closest to Windows Settings. |
| B · Warm | Warm paper white with an orange glow top right. Closer to the old GenP brand. |
| C · Raster | Cool paper with a very fine dot grid. Technical, tool-like. |
| D · Aurora | Pale teal, violet and a hint of orange. Most colourful, still washed out. |

Files: `work/ui-bg-variants/sheet-light.png`, `sheet-dark.png`, the individual
`<slug>-<theme>.png` screenshots, and `work/_ui_bg_variants.mjs` plus
`work/_make_bg_sheets.py`.

### Background design proposals, round 2 (2026-12-20; G Tiefblau applied 2026-12-21)

The operator asked for more versions. Four further directions were rendered
the same way (demo Home, 1080 x 760, light and dark; preview CSS only at the
time).

| Variant | Direction |
|---|---|
| E · Bloom | Large, soft colour fields in the corners, like a calm Windows Bloom wallpaper. |
| F · Lichtfall | Diagonal, softly blurred light bands over a cool gradient. |
| G · Tiefblau | Stronger blue-grey content and a dark tinted navigation pane. |
| H · Kontur | Fine concentric rings from two corners, like a sonar. |

Files: `work/ui-bg-variants/sheet-round2-light.png`,
`sheet-round2-dark.png`, `work/ui-bg-variants/round2/<slug>-<theme>.png`,
`work/_ui_bg_variants_round2.mjs` and `work/_make_bg_sheets_round2.py`.

### Tiefblau theme applied (2026-12-21)

The operator picked **G Tiefblau** from round 2. The production theme now uses
the cooler blue-grey canvas in light and dark and a permanently dark tinted
sidebar:

- Light: body gradient from `#dde8f3` through `#e8eef5` to `#f2f3f3` with a
  blue radial wash; sidebar gradient `rgba(22, 41, 64, 0.97)` to
  `rgba(16, 31, 50, 0.97)`, nav ink `#dfe9f3`, caption `#8ea3b8`, accent
  `#7cc8ff`, classic button `#9bb0c5`.
- Dark: body gradient `#141a22` to `#171a1e` to `#191817` with a cyan radial
  wash; sidebar `rgba(10, 15, 22, 0.96)` to `rgba(9, 13, 18, 0.96)`, active
  row `rgba(255, 255, 255, 0.09)`, classic button `#93a7b8`.
- Sidebar-only tokens (`--sidebar-ink`, `--sidebar-brand-ink`,
  `--sidebar-muted`, `--sidebar-nav-ink`, `--sidebar-hover`,
  `--sidebar-active`, `--sidebar-accent`, `--sidebar-caption`,
  `--sidebar-separator`, `--sidebar-classic-ink`,
  `--sidebar-classic-hover-ink`) replace the shared `--nav-hover`,
  `--nav-active` and `--separator` tokens, so the light content ink never
  leaks into the tinted pane.
- Guard: `analysis/test_ui_theme_tiefblau.mjs` checks both theme blocks, the
  sidebar rules and AA contrast for every sidebar text colour against both
  ends of the sidebar gradient (lowest 5.67:1).
- Screenshots: `docs/evidence/ui-tiefblau-2026-12-21-<screen>-<theme>.png`
  for Home, Plugins and Topaz at 1080 x 760 in light and dark.
