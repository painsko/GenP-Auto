# UI redesign notes

The UI work is in `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3`; the release folder
`GenP-v4.2.2-UI/` contains the built EXE and screenshots.

## Visual direction

- Window enlarged from 595x610/685 to **660x720** client area.
- Dark slate header band with monogram tile `G`, title, version, subtitle and
  three header links (Wiki, Stoat, Source/issues).
- Windows 11 DWM rounded corners and dark title bar requested through
  `DwmSetWindowAttribute` (attributes 33 and 20/19), failure-tolerant on
  older Windows.
- Light content background `0xFBF8F6`, white cards, accent blue `0xF6823B`
  (AutoIt stores colors as `0xBBGGRR`; all values are in the source comments).
- Consistent Segoe UI fonts; monospace `Consolas` for the log.
- Compact splash (`560x320`, popup, dark) shown for ~1.5 s (was ~5 s).
- Tab strip at y=80 with fixed tab-item width **72 px**; this was reduced from
  74 px so all nine tabs fit after adding Downloads.
- Tab order: Main(0), Options(1), WinTrust(2), Hosts(3), Proxy(4), Firewall(5),
  AGS(6), **Downloads(7)**, Log(8). `$g_iLogTabIndex` was changed from 7 to 8.

## Source changes

Inserted before `MainGui()`:

- `_UiApplyWindowChrome($hWnd)` - DWM corner/dark title bar.
- `_UiSetText(...)` - font/color/background helper.
- `_UiStyleProgress($id, $iColor)` - progress bar theming helper.
- `_UiCardBase`, `_UiCardTitle`, `_UiToolCard` - white card helpers.
- `_UiButton`, `_UiCheckbox` - button/checkbox helpers.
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
Global Const $g_cUiProgressBack = 0xF0E8E2
Global Const $g_cUiError = 0x2828C6
```

New global control IDs: `$idBtnOpenDownloader`, `$idBtnOpenDownloadsFolder`.
New event cases in the main `Select` near `$idBtnSaveOptions` call
`_LaunchAdobeDownloader()` / `_OpenAdobeDownloadsFolder()`.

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
- Tool tabs (WinTrust, Hosts, Proxy, Firewall, AGS, Downloads) use a white info
  card at 20,118 (170 px high; Proxy has a status line inside) and three column
  action buttons at y=308 / 354, 190x38.
- Downloads tab also has a "How it works" card at 20,366 with examples and the
  current download folder path.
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
the existing `hL_WM_COMMAND` OR-check still works. The footer repository/Stoat
labels are now the other two header links.

The Save Options button's system icon (`imageres.dll` index 5358) rendered as a
broken icon on this Windows build; it was removed. Other imageres indexes
(Path, Search, Patch, Modified, Restore, Copy) were kept and looked correct in
screenshots.

## Screenshots

Source files: `work/screenshots/` and release `GenP-v4.2.2-UI/screenshots/`.

- `main.png` - main tab after the splash.
- `splash.png` - new 1.5 s splash.
- `options.png` - options cards.
- `downloads.png` - new Downloads tab.
- Also captured during testing under `work/screenshots/`: `wintrust.png`,
  `hosts.png`, `proxy.png`, `firewall.png`, `ags.png`, `log.png`.

The main splash screenshot shows the new dark splash with the orange G tile,
progress bar and credits. The release folder includes four key screenshots.

## Preview / test workflow

See `BUILD.md` for full commands. Summary:

1. `python analysis\make_preview.py` creates a scrapable preview source with
   `#RequireAdmin` removed and FileInstall stubbed.
2. Compile with `analysis\build_compile.ps1` to `work/GenP-preview/GenP-preview.exe`.
3. `analysis\capture_preview.ps1` starts it via `ProcessStartInfo`
   (`UseShellExecute=$false`) and saves `main.png`.
4. `tools\autoit\install\AutoIt3_x64.exe analysis\capture_tabs.au3` clicks all
   tabs with `_GUICtrlTab_ClickTab` and captures each page.
5. `analysis\capture_splash.ps1` gets the splash at ~450 ms and the main window
   later.

The full resource test build (`make_fulltest.py`) confirms that the new
Downloads button, when clicked, extracts the real OVD `main.exe` and opens the
"Adobe Older Versions Downloader" console once TEMP/APPDATA are redirected to a
workspace folder (see `BUILD.md` for why). The UI preview alone uses the stub,
so clicking the Downloads button there only shows the "could not be extracted"
message.

## Validation performed

- `Au3Check` exit 0, no errors/warnings after the final UI edits.
- 9 tab items found in the preview; all tab screenshots captured.
- Downloader test in full-resource build:
  - button clicked and real `main.exe` extracted (18,401,223 bytes) to redirected
    temp;
  - console window titled "Adobe Older Versions Downloader" found;
  - OVD version listing confirmed 2027 app versions (see `DOWNLOADER.md`).
- Main EXE was not run interactively as admin; only the non-admin test copy was
  automated. Final EXE checks (PE x64, manifest, self-hash, embedded files) are in
  `VERIFICATION.md`.

## Ideas / not done

- The tool tabs have a lot of vertical whitespace; a future UI pass could add
  per-tab help cards or a status card if desired.
- The migration feature (plugins/presets) is likely best exposed as a new tab
  ("Migration" / "Apps") or in the Downloads tab after the install flow is
  defined. Preserve existing control IDs and tab-index handling if adding tabs.
- The current Downloads tab still tells the user to enter product codes such as
  PHSP/AEFT. The operator wants this replaced with friendly app names and an
  automated download/install flow in the next session; update that text and the
  underlying flow together.
- The inner `GenP v4.2.2` list info screen still uses the old centered list-view
  text; it is functional but not part of the header redesign.
- The release README mentions "UI preview covered all nine tabs"; this was done
  with the preview harness.
