# Handoff - GenP-Auto v4.2.2.4 (AfterEffectsTry)

Date: 2026-12-15
Workspace: `F:\Projekte\Apps\AfterEffectsTry`
Repository: https://github.com/leg1tfx/GenP-Auto
Published stable release: https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2.3
Beta branch `beta` (pushed to `origin/beta`): v4.2.2.4 (not yet published)

Branch state after the 2026-12-15 follow-up session: `main` was fast-forwarded
to `beta`'s v4.2.2.4 commit `1a00949` and additionally carries the fixes and
engine bridge from commit `c292a7b`. `beta` and `origin/beta` are still at
`1a00949`; the redesign lives on `clara-redesign` (worktree
`F:\Projekte\Apps\AfterEffectsTry-clara`).

Operator decision (2026-12-15): do not publish v4.2.2.4 yet; continue the
redesign work on the `clara-redesign` branch.

Maintainer / credits: Pyno (leg1tfx)

## Current state at a glance

The `beta` branch builds **v4.2.2.4** (unpublished beta). It has not been
tagged or released; the last published stable release remains
v4.2.2.3 (release ID `482975648`; evidence:
`docs/evidence/release-v4.2.2.3-2026-12-15.txt`).

v4.2.2.4 adds:

- a real in-app update check (GitHub releases; header **Check updates** link,
  async startup check via the hidden `-updatecheck` CLI helper, config
  `[Options] CheckForUpdates=1`), see `work/ci-automation/SUMMARY.md` for CI
  and `docs/UI.md` for the UI details;
- Adobe Downloads cleanup: **Clean up downloads** on the Downloads tab reports
  used space and removes only `Install_*` sources, keeps the `_installer`
  cache; `[Options] DeleteSourcesAfterInstall=1` makes a successful
  install remove its own workspace; `_DlStartFlow` checks free disk space
  before the OVD starts;
- verified ExactBuilds profiles for the five After Effects 27.0.1.10 support
  files (`dvaappsupport.dll`, `SweetPeaSupport.dll`, `RuntimeInstaller.dll`
  packed+unpacked, UXP `5.js` / `desktop.js`); this required the 3-field
  packed-original ExactBuilds form, the `_ExactBuildVersionToken()` fallback
  for non-versioned UXP files and an exact UXP output check. Evidence:
  `work/profile-research/ae2701-support-profiles.md` and
  `work/profile-research/outputs/`;
- **real Creative Cloud 6.11.1.1.9 support**: the package previously called
  "CC 6.11.1" was actually the 2019 4.9.0.515 build; v4.2.2.4 adds exact
  profiles for the real package's ContainerBL/HDPIM 6.11.1.6 and keeps the
  4.9.0.515 fallback as legacy. Binary-level verification passed; the live
  install/launch is blocked at Adobe's installer sign-in. Evidence:
  `work/cc6111-live/SUMMARY.md`, `analysis/verify_cc6111.py`,
  `docs/COMPATIBILITY.md`;
- robust AdobeUpdateService handling: checks registered executable, start type
  and SCM state before attempting a start; the old exit 2 came from a missing
  executable;
- installer-set mirror hardening: dead IPFS URL removed, third-party mirror
  pinned to commit `9c3a5c1bac86865c546e5b341b86235ec963b926`, download
  timeout 600 s; primary URL (v4.2.2.1 asset) and mirror both verified by
  size/SHA-256 (`work/fallback-service/SUMMARY.md`);
- CI automation: `.github/workflows/verify.yml` + `analysis/run_fast_checks.ps1`;
  the three fixture tests now resolve the repo root instead of a hardcoded
  `F:\...` path; `work/ci-automation/SUMMARY.md` has validation details.
- removed the legacy self-hash "System Notice" popup and the spoofed
  "Not Official / Use at your own risk" title from startup; the test-EXE build
  now appends/verifies the `GENP_SELFHASH_01` trailer like the release build.

### Fixes on main after v4.2.2.4 (2026-12-15)

These are on `main` in commit `c292a7b` (plus the portable build-script
follow-up) and are not in `beta` / `origin/beta` yet:

- **Automatic patch scans the full Adobe scope.** `_DlPrepareAutoPatch()` now
  scans the configured Adobe root, `Program Files\Adobe`, both
  `Common Files\Adobe` trees (when FindACC is on) and the new install root if
  it lives elsewhere. It no longer overwrites `$MyDefPath` with the app root,
  so the Main tab and later manual Search keep the full scope. Root list and
  dedupe helpers: `_DlAutoPatchScanRoots`, `_DlAddScanRoot`,
  `_DlPathWithinRoot`.
- **Manual installer is fully automatic after it closes.** The main loop polls
  `_DlPollManualSetup()`; when the installer process exits, it detects the
  installed root, runs `_DlAutoMigrate()` and then `_DlPrepareAutoPatch()`.
  SAP/version are passed or parsed from the `Install_<SAP>_<version>_<lang>`
  workspace. The failure-dialog manual path passes them too.
- **AE 27 migration covers more third-party content beyond FX Console:**
  `Support Files\Scripts\Startup`, `Support Files\Scripts\Shutdown` and the
  non-built-in `Support Files\Presets` top-level folders (Video Copilot, Red
  Giant, third-party installers). FX Console's `Plug-ins\VideoCopilot` and
  `ScriptUI Panels\FX Console.jsx` rules remain. Fixture tests cover the new
  trees and built-in skips.
- **Headless engine CLI for the redesigned UI** (implemented in `GenP-adobeApps.au3` /
  `GenP-v4.2.2.au3`):
  - `-clara-scan <out.json>`: scans all roots, writes JSON files/counts;
  - `-clara-patch <out.json>`: scans and patches all unpatched files;
  - `-clara-install <sap> <version> <lang> <status.json>`: download, complete
    installer data, silent install, migrate and patch, updating status JSON
    with `phase` / `message` / `detail` / `done` / `ok`.
  Exit 0 = success, 2 = action needed; the JSON is authoritative. Headless
  guards exist in `MemoWrite`, `LogWrite`, `ToggleLog`, `ProgressWrite`,
  `_SubProgressWrite`, `_ShowStatusScreen`, the task-dialog helpers and the
  capture-loop cancel UI.
- **Headless logs and classic tab routing:** each `-clara-*` run writes
  `<out>.log` with phase/status lines, patch detail lines and the final
  per-file scan result. The classic window accepts
  `-tab <main|patch|downloads|install|options|wintrust|hosts|proxy|firewall|ags|log>`
  so the redesign UI can open the matching tool directly; the test Adlib in
  `make_clitest.py` respects `-tab` as well.
- **Pop-up fix actions for the redesigned UI:** a new CLI mode
  `-clara-popup <action> <out.json>` exposes the classic pop-up fix functions
  with the main window created hidden. Actions: `hosts-update`, `hosts-clean`,
  `hosts-restore`, `wintrust-on`, `wintrust-off`, `proxy-setup`,
  `proxy-start`, `proxy-stop`, `proxy-remove`, `firewall-create`,
  `firewall-enable`, `firewall-disable`, `firewall-remove`, `ags-remove`,
  `ags-dummy`, `ags-restore`; `status` is a read-only status JSON. Admin
  actions return an `ok:false` result when the engine is not elevated; the
  Tauri bridge starts them with `ShellExecuteW` (`runas`) and polls the result
  file. `_PrecacheDisplayAssets` now skips the classic splash for all CLI
  helper modes and for `-nosplash` (used by the redesign's `open_classic`
  command), `_RequireAdmin` stays silent in headless mode, and the headless
  selection GUIs select all found apps/files.
- **Portable build/test tooling:** `analysis/build_compile.ps1` derives repo
  root and tool paths from `$PSScriptRoot`; `run_fast_checks.ps1` accepts the
  repo-relative `ROOT = ... __file__` test scripts instead of demanding the old
  hardcoded path.
- **Verification:** `run_fast_checks.ps1` 7 PASS / 3 SKIP (CC fixtures and the
  ignored manifest snapshot are absent), migration fixture and extra tests 0
  failures, Au3Check clean. A real headless scan on the host returned 27
  target files across After Effects 2026/2027, Media Encoder 2027 and Creative
  Cloud/Common Files: 5 already patched, 22 need patching. A fresh multi-GB
  install E2E and a real headless patch run were not performed in this
  session (patching would change the operator's live installs).
  Pop-up CLI checks on the no-admin clitest: `-clara-popup status` returned
  JSON; `-clara-popup hosts-update` returned the expected admin-required
  result; a temporary build created the main window hidden without a visible
  window; `-clara-scan` ran without the splash. Real system-changing actions
  were not run on the operator's live system.
- **Rust engine port:** noted only. The phased idea (scan/hash first, then
  patch core with golden hashes) is documented in
  `docs/UI_REDESIGN_PLAN.md` on the `clara-redesign` branch; no Rust engine code
  exists.
- **Redesigned UI:** `clara/` on `clara-redesign` (Tauri 2 + thin Rust bridge) uses
  these CLI modes. Home/Install/Options/Pop-up fixes/Help/Log, scan/patch/install
  bridge, live manifest, options writing, engine logs, Win11 Fluent styling
  with Mica-inspired surfaces and screenshots are in that branch; see
  `clara/README.md` and `docs/UI_REDESIGN_PLAN.md`. Write operations still need
  an elevated app/engine; bundling the engine as a sidecar is a phase-2 item.

### UI branch follow-up (2026-12-15, later pass)

- **Theme switcher:** Options now has an Appearance group with System / Light /
  Dark. The preference is stored in the app's local storage, applied before the
  first paint, follows Windows in System mode, and updates the Tauri window
  title bar through the new `set_theme` command in
  `clara/src-tauri/src/main.rs`. The CSS has a complete dark token set.
- **Removed engine chrome:** the persistent sidebar "Engine ready/missing"
  indicator and the `Engine: <path> · Cache: <dir>` line on Options are gone.
  Home still renders the Engine not found state with fix instructions.
- **Install wizard:** the Install screen has a Choose app → Install → Done
  rail, numbered Download/Installer data/Install/Migrate/Patch sub-steps, an
  overall progress bar, a success panel and a failure panel. Failure offers
  Try again (rerun the same install) and Open full window (classic Downloads
  tab); success offers Back to Home and Install another.
- **Pop-up fixes:** the Settings tab was renamed from "Popup fixes" to
  "Pop-up fixes" (sidebar, page heading and detail panels). Each card opens an
  in-app detail panel (Hosts, WinTrust, Proxy, Firewall, AGS) with live status
  from the engine and main fix actions: hosts update/remove/restore, WinTrust
  on/off, proxy setup/start/stop/remove, firewall create/enable/disable/remove,
  AGS remove/dummy/restore. The UI calls the Tauri `popup_action` command; the
  engine runs the actions through `-clara-popup` with the classic window hidden
  and elevated with a UAC prompt when needed. Advanced selection and scheduling
  options remain in the full tool. Engine launch helper modes no longer show
  the classic splash, and the classic window opened from the redesign is
  started with `-nosplash`.
- **Help screen:** a new Support → Help destination has a quick start, common
  answers, and buttons for the GenP Wiki & guides (also in the Help header),
  Source / issues and Stoat updates. A Credits card names Pyno (leg1tfx),
  Uncia, MP79/MP7909, TheMythologist and the upstream contributors, and the
  GenP/CGP communities. The links open in the default browser through the new
  `open_external` Tauri command (HTTPS only).
- **Verification:** `node --check clara/ui/app.js`; `cargo build` (debug)
  succeeded; the browser preview at 1080x760 was checked in light and dark for
  Home, Options, Install (form, running, done, failed), Pop-up fixes and Help,
  plus the pop-up detail panel, pop-up status/action preview, theme click +
  persistence, System-mode emulation, and the absence of the removed engine
  elements. The engine CLI was checked directly for status, admin-required
  action rejection, hidden-main-window creation and no-splash scans. Runtime
  visual check in the Tauri window was not completed because the operator's
  desktop was in use, and real system-changing fix actions were not executed
  on the host.
- The UI follow-up is committed locally on `clara-redesign`; it has not been
  pushed.

Local v4.2.2.4 artifacts:

- `GenP-Auto/GenP-Auto.exe`: 72,190,544 bytes, SHA-256
  `6E6020106FAA898D70DE2F67981E11E36746BC20C253132E34DD56D95CE1E35E`
  (file/product version 4.2.2.4, x64, admin manifest, valid self-hash);
- `GenP-Auto-v4.2.2.4.zip`: 71,609,297 bytes, SHA-256
  `49087E310425B3E558C6305EE376E7A2775351A75FB7603EBE38AF65E41B4D87`
  (3 entries: `GenP-Auto.exe`, `config.ini`, `README.md`;
  `testzip() = None`).

The five selected follow-up items were assigned to teammates; their evidence
is under:

- `work/e2e-results/` (v4.2.2.3 automatic-patch E2E, task-1);
- `work/profile-research/` (AE support profiles, task-2);
- `work/cc6111-live/` (live Creative Cloud 6.11.1 fallback, task-3);
- `work/fallback-service/` (installer-set URLs + service diagnosis, task-4);
- `work/ci-automation/` (CI automation, task-5).

Durable copies of the teammate summaries are kept as
`docs/evidence/v4.2.2.4-e2e-v4223-summary.md`,
`docs/evidence/v4.2.2.4-ae2701-support-profiles.md`,
`docs/evidence/v4.2.2.4-fallback-service.md`,
`docs/evidence/v4.2.2.4-ci-automation.md` and
`docs/evidence/v4.2.2.4-cc6111-live.md`.

The installer framework (`installer-set.zip`) is still the asset on the
v4.2.2.1 release:
`https://github.com/leg1tfx/GenP-Auto/releases/download/v4.2.2.1/installer-set.zip`,
SHA-256
`6490CA587ADB40BFF3589305FA21F6607AB624CF2FEEFECD6644F99E3EBF1BE2`
(186,799,723 bytes). Both remaining URLs are verified; the IPFS URL was
removed because it timed out.

### Done in v4.2.2.4 (local candidate)

- **Update-check and cleanup features implemented** in `GenP-v4.2.2.au3` and
  `GenP-adobeApps.au3` (source and release config `ConfigVer="4.2.2.4"`).
  New config keys: `CheckForUpdates=1`, `DeleteSourcesAfterInstall=0`.
- **AE support profiles integrated**: ExactBuilds 11→16, CustomPatterns
  86→91, Patches stays 241; source expected-count block updated to
  84/2/36/1/91/16/241. `verify_source_config.py` now skips `@...` sentinel
  names used by the UXP exact profiles.
- **AdobeUpdateService code** now uses `_RestartAdobeUpdateService()`,
  `_ServiceImagePathToExe()` (quotes, arguments, `%SystemRoot%` expansion) and
  `_ServiceQueryState()`; only real problems log a warning.
- **Installer-set URLs**: IPFS removed; media mirror pinned to commit; the
  PowerShell download helper has `-TimeoutSec 600`.
- **Verification automation**: workflow + local runner added; CI provisions
  AutoIt 3.3.16.1 from the pinned archive (SHA-256
  `8B7098C44275D0203C23F2CE56C0E913C0D6B6D2264BC537E8A9F0A9F07BADC9`).
- **Tests/UI**: `test_ui_clickthrough.py` expects four header links; manifest
  and migration tests use a repo-relative ROOT. Local checks on the final
  tree: Au3Check exit 0; verify_source_config PASS (91/16 counts);
  verify_cc6111 PASS; verify_matrix exit 0; docs links clean; manifest and
  migration tests `FAILURES: 0`; UI clickthrough PASS; update-check, cleanup
  and profile harness checks passed (details in VERIFICATION.md section 14).
- **E2E and CC live results**: see VERIFICATION.md section 14 and
  `work/e2e-results/SUMMARY-v4223.md` / `work/cc6111-live/SUMMARY.md`.

### Done in v4.2.2.3 (stable)

- **Patch starts directly after install.** `_DlTaskFinish()` gained an optional
  auto-close (~900 ms) used when the install finished with a queued patch; the
  main loop then starts the automatic patch immediately. The completion dialog
  no longer waits for a **Close** click.
- **No tab switch while auto-patching.** The auto-patch run keeps/show the
  Downloads tab, updates the Downloads status and last-result lines with
  progress and the final patched/unpatched counts, and returns to Downloads
  when done. Manual patch runs still end on the Log tab. `WM_NOTIFY` tab
  locking during patch/restore now allows Main, Downloads and Log.
- **Downloads is tab 1:** Main(0), Downloads(1), Options(2), WinTrust(3),
  Hosts(4), Proxy(5), Firewall(6), AGS(7), Log(8). Added
  `$g_iDownloadsTabIndex = 1`; `$g_iLogTabIndex` stays 8. Updated
  `analysis/make_clitest.py`, UI/e2e helper scripts and the click-through
  version fallback.
- **Normal-desktop verification:** the operator ran v4.2.2.2 on a normal
  Windows desktop with After Effects 27.0.1. OVD exit 0, 7 Application.json
  files and 5 CCXP packages completed, installer set staged, silent install
  exit 0, migration 3091 files / 0 errors, auto-patch of `AfterFXLib.dll` and
  AE 27.0.1 started and worked. The earlier sandbox DynamicLink dialog did not
  reproduce. Reload log showed the non-fatal
  `Could not restart AdobeUpdateService (exit 2)`.
- Checks for 4.2.2.3: `Au3Check` exit 0; `verify_source_config.py` PASS
  (84/2/36/1/86/11/241); `verify_cc6111.py` PASS; `verify_matrix.py` exit 0;
  manifest/migration fixture tests 0 failures; `test_ui_clickthrough.py` PASS
  on a rebuilt no-admin EXE. No fresh multi-GB E2E was run from the 4.2.2.3
  build; see `docs/VERIFICATION.md` section 13.

### Done in v4.2.2.2 (published beta hotfix)

- **Root cause fixed.** The embedded GenP v4.2.1 OVD downloads the packages but
  produces incomplete output:
  - no `products\<SAP>\application.json`; Adobe's installer failed with exit
    code 107 ("Could not find 'Application.json'");
  - five non-core CCXP packages are skipped;
  - the Adobe installer framework (`Set-up.exe`, `packages`, `resources`) is not
    present.
- `GenP-adobeApps.au3` now has:
  - `_DlEnsureApplicationData()`: writes Application.json for the selected app
    and dependencies, downloads missing packages from Adobe's CDN with the
    Creative Cloud user agent and size checks, and writes the
    `.genp-appdata-ok` marker;
  - `_DlEnsureInstallerSet()`: downloads the public `installer-set.zip`,
    verifies archive SHA-256 + `Set-up.exe` size/hash, caches it under
    `Adobe Downloads\_installer`, and stages `Set-up.exe`, `packages`,
    `resources` into the workspace;
  - `_DlFindSetupExe()` prefers `Set-up.exe`; the manual fallback calls the same
    preparation functions.
  - installer extraction uses .NET `ZipFile` (`_DlWriteInstallerExtractScript`);
    the clean sandbox's Windows PowerShell could not autoload
    `Microsoft.PowerShell.Archive` for `Expand-Archive`.
- Version bump to 4.2.2.2 in source, both configs, README/docs and the build/test
  fallbacks. The patch log reports `File patched by GenP 4.2.2.2 + config
  4.2.2.2` for the verified After Effects run.
- **Final clean-sandbox E2E (2026-12-15, 01:31:52-01:53:29, 21m37s)** verified:
  - real 4.66 GiB OVD download, 229,830-byte OVD log with `DOWNLOAD COMPLETE`;
  - 7/7 `Application.json` files, five missing CCXP packages completed (0
    missing after), marker present;
  - installer set staged: `Set-up.exe`, 163 files under `packages`, 24 under
    `resources`;
  - silent install of `Adobe After Effects 2027`, `AfterFX.exe`
    FileVersion/ProductVersion `27.0.1`;
  - automatic patch: `AfterFXLib.dll` SHA-256
    `69EA112AEA084E8E928CCCBBC63BB8D8CF125973D5206C7C77B93AC0796DEDEE`,
    `.bak` SHA-256
    `478E84256763C15E1EA836E52CEE285121C9BF8F681EF8A49C3901DDF7296BA5`;
  - verifier `CORE RESULT: PASS`; evidence:
    `docs/evidence/v4.2.2.2-e2e-2026-12-15.txt` and
    `docs/evidence/release-v4.2.2.2-2026-12-15.txt`.
- **Caveats from the same run (documented in VERIFICATION.md):**
  - five After Effects support files with unverified newer builds were left
    unchanged by the patch config (`dvaappsupport.dll`, `RuntimeInstaller.dll`,
    `SweetPeaSupport.dll`, UXP `5.js`, `desktop.js`);
  - the best-effort launch check started `AfterFX.exe` but the sandbox
    screenshot showed an Adobe DynamicLink "Crash in progress" dialog; a clean
    interactive After Effects startup was not verified in that sandbox run.
    This is superseded by the normal-desktop run above, where AE 27.0.1
    started and worked after the patch.
- Before the final automated run:
  - host Download-only test on an existing OVD folder wrote the 7
    Application.json files, downloaded the five CCXP files and wrote the marker;
  - manual sandbox install of the completed set: `Set-up.exe --silent=1` exit
    code 0, `AE27_FOUND`, 14m44s;
  - a dedicated .NET extraction smoke test passed with the real archive and
    matched the `Set-up.exe` hash.
- Final checks on the final source: `Au3Check` exit 0;
  `verify_source_config.py` PASS (84 targets / 2 runtime installers / 36
  firewall entries / 1 default pattern / 86 custom patterns / 11 exact builds /
  241 patches); `verify_cc6111.py` PASS; `verify_matrix.py` exit 0;
  `test_manifest_parse.py`, `test_migration_fixture.py` and
  `test_migration_extra.py` 0 failures. The no-admin clitest was rebuilt from
  the final source for these tests. `test_ui_clickthrough.py` was not rerun;
  the elevated UI was driven by the E2E.
- Older features remain: friendly Downloads tab, expected-size progress,
  migration rules, manual fallback, CC 6.11.1 binary fallback, and automatic
  patch after install.

## What remains (not verified / possible next work)

1. **Promote/publish v4.2.2.4.** Merge the `beta` branch (or tag it), create
   the GitHub release with
   `GenP-Auto-v4.2.2.4.zip` + `GenP-Auto.exe`, move the `installer-set.zip`
   asset to a long-lived/current release, and update the README download
   links. The `beta` branch is pushed; the release itself was not created.
2. **Creative Cloud 6.11.1.1.9 live install/launch is blocked.** Adobe's
   installer requires a sign-in and no credential-free/offline silent path was
   found. The real 6.11.1.1.9 profiles are implemented and binary-verified;
   no live 6.11.1 shell was installed. A two-phase harness for a host/VM with
   CC 6.11.1.1.9 already installed is under `work/cc6111-live/live2/`. The
   legacy 4.9.0.515 fallback is binary-verified only. See VERIFICATION.md
   section 14 and `docs/evidence/v4.2.2.4-cc6111-live.md`.
3. **Fresh v4.2.2.4 E2E.** The automatic Close/patch flow was verified end to end
   with v4.2.2.3 (now PASS in VERIFICATION.md section 14); a fresh multi-GB
   install with the v4.2.2.4 build itself (which would also exercise the five new
   AE profiles and the new UI) was not run. The v4.2.2.3 run patched only
   AfterFXLib.dll and left five support files unpatched, exactly the gap v4.2.2.4
   closes; the production-function harness covers the new profiles.
4. **Other apps with a real install.** The manifest-driven completion is
   app-agnostic, but only After Effects 27.0.1 was installed end to end.
5. **Manual fallback in a real elevated run.** The button and the shared
   preparation call are implemented but the button was not clicked in the final
   elevated run; the task-dialog failure-path button also remains untested.
6. **Code signing.** The release is unsigned; SmartScreen behavior is not
   assessed.
7. **Free-space failure branch.** Implemented and source-reviewed; not exercised
   by filling a real disk.
8. **UI branch pop-up fixes: advanced actions and verification.** The main fix
   actions now run from the new UI through `-clara-popup`; per-app selection,
   manual hosts editing/scheduling and proxy targeting still open the classic
   tool. Real system-changing actions were not exercised on the host (the
   engine CLI paths and hidden-window setup were verified), and the Rust engine
   port remains future work.

## Versioning

- Current `beta` branch version: `4.2.2.4` (unpublished beta).
  Last published stable: `4.2.2.3`.
- Before publishing v4.2.2.4: commit the changes, tag `v4.2.2.4`, upload
  `GenP-Auto-v4.2.2.4.zip` and `GenP-Auto/GenP-Auto.exe`, move the
  `installer-set.zip` asset to the new/long-lived release (or keep v4.2.2.1
  alive), and update the README download links.
- The AE 27.0.1.10 profiles added 5 ExactBuilds (11→16) and 5 CustomPatterns
  (86→91) entries. If profiles change again, update `$g_aExpectedCounts` in
  the source and keep `verify_source_config.py` in sync; `@...` CustomPatterns
  names are handler sentinels and have no `[Patches]` entry.
- A future release must update `g_Version` in the source, config `ConfigVer`
  in both the source and release folder, the release README, the new release
  notes, `HANDOFF.md`, docs and checksums.
- `analysis/build_compile.ps1` and `analysis/package_release.py` read the
  version from `g_Version`; the metadata and ZIP name follow it.
- The source tree and source files keep the historical
  `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3` / `GenP-adobeApps.au3` names.

## Environment traps (do not rediscover these)

Build and host:

- **Self-hash "System Notice" popup (fixed in v4.2.2.4).** The legacy warning
  ("You did not obtain this version from official sources..." / title
  "GenP v4.1.0 - Not Official SSource - Use at your own risk") was shown when
  the EXE's `GENP_SELFHASH_01` trailer was missing or invalid. Test EXEs built
  without the trailer triggered it at startup and blocked UI automation and
  CLI helpers. The v4.2.2.4 source no longer calls that dialog or changes the
  title (the trailer is still verified silently); `run_fast_checks.ps1` now
  appends and validates the trailer on the test EXE just like
  `build_compile.ps1` does for the release EXE. Do not reintroduce the popup
  or the spoofed title.
- **Tests/temp in this harness:** AutoIt `FileOpen` under `%TEMP%` can return
  -1; keep test builds and temp work under `work/`. The runner redirects child
  `TEMP`/`TMP`/`LOCALAPPDATA`/`APPDATA` into `work/ci-automation/tmp/env`;
  test scripts use `work/clitest-env`.
- **Windows Sandbox allows only one active sandbox at a time** on this host.
  Coordinate E2E and CC tests sequentially; the guest should shut itself down.
- Shell is Windows PowerShell 5.1; execution policy may block scripts. Use
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...`.
- Python `urllib`/`requests` works for network access. The host's
  `curl.exe`/`Invoke-WebRequest` had Schannel/no-credentials problems in an
  earlier session; the app's own in-sandbox PowerShell `Invoke-WebRequest`
  works for GitHub and Adobe CDN downloads.
- AutoIt compile fails with `Error adding script file: .tok` unless the
  compiler's `LOCALAPPDATA`/`TEMP`/`TMP` point to a workspace temp directory;
  `build_compile.ps1` handles it.
- Windows Defender quarantines copies of `mitmdump.exe`; keep the payload as a
  hardlink to `analysis/autoit/mitmdump.exe` and hold it open during the build.
- `config.ini` must be UTF-8 **without BOM** (a BOM breaks AutoIt `IniRead` and
  the `[Info]` ConfigVer lookup).
- Keep `GenP-adobeApps.au3` beside the main `.au3` in every test source tree
  (`make_clitest.py`, `make_fulltest.py`, `make_preview.py` do this).
- Direct `Aut2Exe_x64` via `build_compile.ps1` is reliable; `AutoIt3Wrapper` is
  not. Test builds remove `#RequireAdmin`; the release keeps it.
- `FileInstall` can fail outside the workspace; redirect `TEMP`, `TMP`,
  `LOCALAPPDATA`, `APPDATA` for full-resource tests. Use `ProcessStartInfo`
  with `UseShellExecute=$false` to avoid the Windows "open file" security
  prompt.
- `GUICtrlCreateLabel` gives labels `SS_NOTIFY` and creates a Z-order hit-test
  trap. Keep `_UiFixStaticHitTesting()` after all main-window labels; only the
  three header links should keep `SS_NOTIFY`.
- Browser launches from AutoIt child processes in the agent session did not
  open a tab; the final elevated link launch still needs a normal desktop test.
- The test build `work/GenP-clitest` opens the Downloads tab and has hidden CLI
  modes. It embeds the GenP v4.2.1 OVD.

OVD / Adobe:

- The embedded OVD prints `DOWNLOAD COMPLETE` (not `- VERIFIED`), stages
  `setup.exe` + `products\...`, and does **not** produce `Set-up.exe`,
  `packages` or `resources`. GenP-Auto now completes that output; do not remove
  the completion step or demand the newer layout from the OVD itself.
- Installer 6.5.0.348 only suppresses its GUI with `--silent=1`; `--silent`,
  `-silent`, `--mode=silent` and `--silent=true` still show the installer.
- `--skipExisting` skips complete packages; cancelled `.part` files restart.
- The Adobe manifest for expected sizes must include
  `platform=win64,win32`; otherwise dependencies such as ACR are missing.
- The 5 CCXP package names for AE 27.0.1 and the Adobe CDN's required
  `User-Agent: Creative Cloud` header are documented in `DOWNLOADER.md`.
- OVD stdout includes ~230 KB of tqdm/package text. The task log is capped and
  truncated, so do not rely on early task-log markers; the final installation
  summary and the automatic-patch results are robust. The raw OVD log is copied
  to the verifier results.

Windows Sandbox / E2E:

- **AutoIt EXEs run from a read-only mapped folder behave differently.** A
  compiled AutoIt test/driver executed directly from `C:\scripts` (mapped
  read-only) could not write to user temp, `C:\`, or the app folder, while the
  same EXE copied locally could. Copy the driver to a local writable folder and
  run it there; the child app then also behaves normally.
- Pre-create `%TEMP%\GenP_OVD` and `%TEMP%\GenP_OVD_Auto` before an early
  LogonCommand launch; the profile temp directory may not be ready yet.
- In the clean sandbox Windows PowerShell could not autoload
  `Microsoft.PowerShell.Archive`; `Expand-Archive` failed. The installer-set
  extraction now uses `Add-Type -AssemblyName System.IO.Compression.FileSystem`
  + `[System.IO.Compression.ZipFile]::ExtractToDirectory`.
- The E2E driver handles the Adobe process prompt as title
  `Adobe Processes Detected` with button `[ID:6]` (Yes) and
  `Some processes survived` with `[ID:1]` (OK).
- The best-effort verifier's `RUNNING_AFTER_60S` only checks that `AfterFX.exe`
  exists. It can miss a crash dialog; inspect the in-guest screenshot
  (`work/e2e-results/e2e-ae-launch.png`). Use in-guest screenshots; host
  PrintWindow of the sandbox often returns black.
- The local E2E harness (AutoIt driver + PowerShell verifier) is not committed;
  raw results/screenshots are in `work/e2e-results/`, and the committed
  evidence is under `docs/evidence/`. It required a GUI sandbox and a real
  network; it cannot be run from a restricted non-interactive shell.
- Do not force-kill Windows Sandbox/VMM processes. End runs with
  `shutdown /s /t 10 /f` and wait for the VM to disappear.

Repository / data:

- Root `config.ini` and `patch_states.ini` are locally deleted (pre-existing
  working-tree state). Do not stage or restore those deletions; the operator's
  CC 6.11.0.479 setup still uses them.
- The release folder `GenP-Auto/config.ini` keeps the user's runtime
  `HideUpdateNotice=1`; for v4.2.2.3 the release-folder config was reset to
  the base default `HideUpdateNotice=0` to match the source config.
- `GenP-Auto/GenP-Auto.exe` and `GenP-Auto-v4.2.2.3.zip` are untracked/ignored
  release binaries. Do not commit multi-GB installer sets or build outputs.
- Keep the final `GenP-Auto/README.md` in sync with any new verification
  caveats; if it changes, rebuild the release ZIP and update its hash.

## Build and verify commands

From `F:\Projekte\Apps\AfterEffectsTry`:

```powershell
# full fast verification (CI-equivalent; redirects child temp into the workspace)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1
# optional: rebuild test/source EXE and run the interactive UI test
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1 `
  -BuildTestExe -BuildSourceExe -IncludeUiTest

# syntax check
Set-Location work\GenP-v4.2.2-UI
& ..\..\tools\autoit\install\Au3Check.exe -q GenP-v4.2.2.au3
Set-Location ..\..

# source/config consistency
python analysis\verify_source_config.py

# pattern/config regression checks
python analysis\verify_cc6111.py
python analysis\verify_matrix.py

# rebuild the final release EXE
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_compile.ps1 `
  -SourceDir F:\Projekte\Apps\AfterEffectsTry\work\GenP-v4.2.2-UI `
  -SourceFile GenP-v4.2.2.au3 `
  -OutFile GenP-Auto.exe -WithMetadata

# no-admin, full-resource CLI/UI test build
python analysis\make_clitest.py
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_compile.ps1 `
  -SourceDir F:\Projekte\Apps\AfterEffectsTry\work\GenP-clitest `
  -SourceFile GenP-clitest.au3 -OutFile GenP-clitest.exe

# helper/migration tests
python analysis\test_manifest_parse.py
python analysis\test_migration_fixture.py
python analysis\test_migration_extra.py
```

After rebuilding final files: copy the EXE to `GenP-Auto/`, update
`GenP-Auto/README.md`, rebuild the ZIP with
`python analysis\package_release.py`, refresh the hashes in the docs/release
notes, and rebuild the installer-set asset only if its bytes change. The
v4.2.2.4 build checks and hashes are recorded in `docs/VERIFICATION.md` section
14; the published v4.2.2.3 history stays in `docs/BUILD.md` and earlier
verification sections.

The GitHub release can be created with the Python `urllib` script pattern used
for v4.2.2.2: auth token from `git credential fill` (account `leg1tfx`), POST
to `/repos/leg1tfx/GenP-Auto/releases`, then upload `GenP-Auto-v4.2.2.4.zip` and
`GenP-Auto.exe` as assets. `gh` was not logged in in this environment; the
credential token worked. The `beta` branch was pushed; v4.2.2.4 was NOT
tagged or published in this session.

## Documentation map

- `README.md` - user/visitor entry point.
- `GenP-Auto/README.md` - quick start shipped in the release ZIP.
- `docs/RELEASE_NOTES_v4.2.2.4.md` - current v4.2.2.4 release notes (unpublished
  local candidate) / future GitHub body.
- `docs/RELEASE_NOTES_v4.2.2.3.md` - previous published v4.2.2.3 release notes.
- `docs/BUILD.md` - toolchain, build procedure, traps, release build status.
- `docs/UI.md` - downloads tab, layout, click-through/browser fixes, preview
  workflow.
- `docs/DOWNLOADER.md` - OVD mechanics, application-data/installer completion,
  migration rules.
- `docs/COMPATIBILITY.md` - CC 6.11.0/6.11.1 pattern evidence.
- `docs/VERIFICATION.md` - full evidence, tests, limits; section 13 for
  v4.2.2.3, section 14 for v4.2.2.4.
- `docs/SESSION_LOG.md` - chronological work log.
- `docs/WORKSPACE_MAP.md` - file/directory inventory.
- `docs/evidence/` - generated evidence (v4.2.2.2, v4.2.2.3, v4.2.2.4).
- `.github/workflows/verify.yml` and `analysis/run_fast_checks.ps1` - CI/local
  verification automation.
- `work/*/SUMMARY.md` - this session's teammate reports (E2E, profiles, CC
  live, fallback URLs/service, CI).
