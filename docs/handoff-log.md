# Handoff archive

This file preserves the full HANDOFF.md that was active before the documentation
reorganization on 2026-12-16. New session summaries belong at the top of
`HANDOFF.md`. Move older summaries here when the active log grows past five
entries.

---
# Handoff archive - GenP-Auto (AfterEffectsTry)

Date: 2026-12-16
Workspace: `F:\Projekte\Apps\AfterEffectsTry` (main worktree; `work/wt-topaz-180` holds the merged feature branch)
Repository: https://github.com/painsko/GenP-Auto
Published stable release: https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.10
Maintainer / credits: Pyno (painsko)

## Branch state (2026-12-16)

| Branch | Commit | Remote | Contents |
|---|---|---|---|
| `main` (this worktree) | tag `v4.2.2.10` still at `cc4a0fa`; tag `v4.2.2.9` at `a13b901`; plus unreleased issue #6 fix | pushed after verification; no tag/release change | v4.2.2.10 remains the published release (installer + portable ZIP, release id 485439386); issue #6 fix is unreleased |
| `wip/topaz-1.8.0` (`work/wt-topaz-180`) | `a5fa866` | merged into `main` | Topaz feature branch; can be deleted after the release |

### Unreleased issue #6 work (2026-12-16; release not allowed yet)

- GitHub issue #6 reported v4.2.2.10 still left four files pending: AE `5.js`
  and `desktop.js` (exact-build output mismatch), Photoshop `143.js` (generic
  UXP rejected-or-failed line), and CC `HDPIM.dll` 6.11.1.6 (output
  incomplete, original restored). Maintainer asked on the issue whether the
  patched software still works; no reply was available yet.
- Confirmed CC bug and fixed `_CCOSNativeBuildSupported`: it had hardcoded
  only older 6.11.0 original hashes, so HDPIM 6.11.1.6 skipped
  `PimOSRange611`, produced incomplete output and verification restored the
  original. The gate now uses the original hash from
  `_CreativeCloudNativeProfile` (same profile as verification). Real 6.11.1.6
  HDPIM fixture (original `FE7824...`) now patches to `1B65AB...` with the
  verified original backup.
- AE 27.0.1.10 authentic `5.js` / `desktop.js` originals patch to their
  verified hashes in the AutoIt harness and in a compiled full-engine isolated
  fixture, with and without verified original backups. Photoshop 28.0.1.8
  `143.js` was decoded from the official package (original `4CD882...`) and
  patches to `42315B...` in the fixed harness fixture. The reporter-specific
  AE/Photoshop failure was therefore not reproduced from pristine originals;
  the issue stays open for reporter evidence.
- UXP diagnostics: `_PatchAdobeUXPComponent` now names the specific `-1`
  reason and distinguishes `UXP correction rejected - ...` (state/identity
  check) from `UXP correction failed - ...` (operation/output verification).
  `MyGlobalPatternSearch` writes a neutral follow-up instead of the old
  ambiguous "rejected or failed" summary. Classification unchanged: real
  verification failures stay **Needs patch**, only no-applicable cases become
  `Unverified`; HDPIM now succeeds.
- Tests: `test_patch_status.py` 58 PASS / 0 FAIL including the conditional
  real CC 6.11.1.1.9 HDPIM patch and diagnostics assertions;
  `verify_cc6111.py` 81 OK / 0 FAIL including profile-gate checks;
  `run_fast_checks.ps1 -Strict -RebuildTestExe -BuildSourceExe` 18 / 0 / 0 in
  55.2 s. Source EXE 72,240,208 bytes, SHA-256 `0CCB8B9C...B3B2D3`.
- Not released: version stays 4.2.2.10; no tag/installer/ZIP/GitHub release.
  Release awaits explicit operator permission. Details:
  `docs/VERIFICATION.md` section 23 and `docs/COMPATIBILITY.md` (CC section).

### v4.2.2.10 released on main (published 2026-12-16)

- The release version is `4.2.2.10` (four-part): `g_Version`, both `config.ini`
  files, engine/installer metadata 4.2.2.10 and `tauri.conf.json` `4.2.2+10`.
- The release adds the separate **Topaz** page: Topaz Video 1.8.0 installer
  download/install, the custom RLM/TAuth patch pack and restore, and direct
  Neuroserver model downloads (resumable curl, pinned ETag/size, tar
  extraction, detection verification, ETag/manual-mode registration). The
  shipped catalogue lists only Topaz Video for now; Topaz Photo AI and
  Gigapixel AI are deferred. It also includes the issue #5 status fix and all
  v4.2.2.9 features.
- Topaz tests are in `analysis/test_topaz_patch.py` (local HTTP fixture:
  ETag/size rejection, fresh/resume download, extraction, detection,
  registration hook, cache cleanup), `analysis/test_ui_topaz_models.mjs`
  (demo model action), the full-engine `Topaz CLI status` check and the
  full-engine `Topaz download action` check. The full fast-check set passes
  **18 / 0 / 0** in 66.9 s.
- Pre-publication UI testing found a status crash
  (`Variable used without being declared`, line 44851): the Topaz module's
  globals were declared after the early UI-CLI dispatch and therefore were not
  initialized yet. The Topaz include now sits above the dispatch. The new
  full-engine CLI test runs `-ui-topaz-status` and verifies `products=video-ai`.
  Topaz was uninstalled locally on 2026-12-16 for the operator's fresh UI
  install/download test; the models/patches/settings were removed and the
  user's `Documents\Topaz Video Projects` folder was left in place.
- Second pre-publication fix: the installer download action passed a 2D
  catalogue row directly to the downloader and crashed (`Array variable has
  incorrect number of subscripts`). `_TopazDownloadRow` now resolves the row;
  the new full-engine download-action test returns a JSON failure for an
  unreachable local URL. In the UI, **Download & install** now sits on the
  Topaz Video product card when the app is not installed; the separate
  Download & install section was removed.
- Operator live test after the fixes: the installed Tauri UI downloaded and
  installed Topaz Video 1.8.0 (cached MSI present), applied the custom patch
  (4/4 files, backups present) and downloaded Starlight mini (3/3 files;
  action status `Installed`). A standalone status then reported
  `installed_count: 1`, patch `Patched` and one installed model.
- UI additions and follow-up: a custom Topaz gem icon now marks the sidebar
  entry and product card. Refresh now forces a new status request (bypassing a
  stale loading guard), ignores stale responses, shows `Checking…` while
  loading, shows a spinner/`Refreshing…` on the button and times out after
  20 s. A headless CDP smoke verified post-action Refresh and recovery from a
  simulated stuck loading state.
- Live Topaz checks: the real 1.8.0 patched app starts with
  `User_ - Floating License`; the pack applies/verifies 4 files. The direct
  Starlight mini install was tested through `_TopazCliDownloadModel` in an
  elevated AutoIt interpreter: 3,020,624,263 bytes, 3/3 detection files,
  `astraModelsETag` and `starlightMiniManuallyDownloaded=true`, status
  `installed: true`, `app_ready: true`.
- Release artifacts were built locally with `analysis\build_release.ps1`.
  They are published as GitHub release assets (release id 485439386):
  - `GenP-Auto-Setup-v4.2.2.10.exe`: 75,631,355 bytes, SHA-256
    `A1B2167C532119CE68432F0A1559E7CC3579D93E4D8DED4D783C713E6676EA98`
  - `GenP-Auto-v4.2.2.10.zip`: 74,735,221 bytes, SHA-256
    `FAACFFC1B9BDA1375F607685057AB277CE96E79023839A37A005C8F49D4F3AD4`
    (11 entries including `Topaz/`; `testzip` None)
  - `GenP-Auto/GenP-Auto.exe`: 9,572,352 bytes, SHA-256
    `6CC37CC0033D9079A7A981351FC07CC3F1035D60D6E302660A0A891E861FD5C1`
  - `GenP-Auto/GenP-Auto-engine.exe`: 72,239,696 bytes, SHA-256
    `693EDAFDFADF9F31EF6495EFC1990CE5BFE5681C7DD2859088D2A125EEE63A8A`
- Superseded: the earlier uncommitted **4.2.2.9.1** release draft (tracked
  patch, notes, installer/ZIP) was incorporated into 4.2.2.10. Its notes,
  artifacts and the removed obsolete Topaz activator scripts are preserved in
  the ignored `work/topaz-analysis/release-prep-4.2.2.9.1-20261216/` backup.
- Publication completed on 2026-12-16: main and tag `v4.2.2.10` were pushed;
  GitHub release id 485439386 was created with installer asset 892391756 and
  ZIP asset 892391752, using `docs/RELEASE_NOTES_v4.2.2.10.md` as the body.
  The release is marked latest. Both CI runs (main push 49900786479 and tag
  push 49901042814) passed. GitHub issue #5 was commented and closed as
  completed (comment 7785318825). Asset digests returned by GitHub match the
  local SHA-256 values. Record:
  `docs/evidence/release-v4.2.2.10-2026-12-16.txt`.
- Still unverified: processing/export with the installed Topaz model, a full
  click-through of every Topaz control (Restore, Register, manual installer),
  the app's own Topaz downloader in a normal desktop session, a fresh multi-GB
  Adobe E2E, live elevated UI clicks and a silent installer install/uninstall
  run.

### Issue #5 status fix (included in v4.2.2.10, 2026-12-16)

- GitHub issue #5 reported that after v4.2.2.9 **Patch all** left 11 files under
  **Needs patch** with no changes: 7 `Modified` files that logged no matching
  pattern and 4 `Unpatched` files (three UXP failures and one Creative Cloud
  file restored to its original state).
- Engine fix: `_ResolvePatchStatus` now also lets a matching `[Unverified]`
  marker override `Modified`; `_PatchAdobeUXPComponent` returns `-2` only for
  no-applicable UXP cases (existing unsupported `143.js`, unrecognized
  verified UXP input hash) and `MyGlobalPatternSearch` maps that to
  `no-pattern`. Missing/unreadable files, post-transform consistency failures
  and read/backup/write/rollback/verification failures remain `-1` and stay
  under **Needs patch**.
- Tests: `analysis/test_patch_status.au3` (49 assertions) covers
  Modified+marker including ledger reload, engine-version invalidation and
  marker clear; sequential UXP no-pattern/error outcome preservation; missing
  UXP file `-1`; generic UXP no-change `0`; unsupported `143.js` `-2` with
  unchanged file; missing `143.js` `-1`; and an exact-build profile/output
  mismatch staying `-1` with no backup. `analysis/test_ui_status_model.mjs` models issue #5's
  40-file distribution and expects 1 pending / 29 not verified after the
  no-match run. Full checks passed 14/0/0 (57.5 s) with rebuilt test EXE and
  source EXE; `analysis/test_full_log.py` PASS; all 14 UI modules passed
  `node --check`; Tauri `cargo build --release` PASS. Details:
  `docs/VERIFICATION.md` section 21.
- Included in v4.2.2.10; the previous v4.2.2.9 artifacts still have the old
  behavior. Issue #5 was commented and closed as completed.

- **v4.2.2.9 is published** (2026-12-16): fixes GitHub issue #4 (Home
  separates needed patches from not-verified files; new `Skipped`,
  `Unverified` and `Unsupported` statuses; no-match attempts are remembered;
  new **Not verified** stat) and the reduced-motion loading-spinner fix.
  Issue #4 is closed with a link to the release. Both
  `GenP-Auto-Setup-v4.2.2.9.exe` and `GenP-Auto-v4.2.2.9.zip` are on the
  release page. Details: `docs/RELEASE_NOTES_v4.2.2.9.md` and
  `docs/evidence/`.
- **v4.2.2.8.1 is published** (2026-12-16): fixes the two latest GitHub
  issues (#3 patch-result/full-log, #2 portable ZIP) and adds five-part
  version support. Both `GenP-Auto-Setup-v4.2.2.8.1.exe` and
  `GenP-Auto-v4.2.2.8.1.zip` are on the release page. Details:
  `docs/RELEASE_NOTES_v4.2.2.8.1.md` and `docs/evidence/`.
- `main` now contains the full history/content of both other branches; the
  duplicated engine cherry-picks (`main` vs the Tauri UI redesign branch) had identical
  file content, and `beta`'s docs cleanup matched `main`'s `a08f068`. Both
  merges were clean.
- Cleanup after the release: the `AfterEffectsTry-main` and redesign
  worktrees were removed, the primary workspace was
  switched to `main`, and the local `beta` and Tauri UI redesign branches were
  deleted (both were merged into `main`). `origin/beta` still exists at
  `1a00949` (stale, not pushed); only `main` is local.
- **v4.2.2.8 is published** (maintenance: modularization, UI rename, repo
  cleanup; no functional changes). Details:
  `docs/evidence/release-v4.2.2.8-2026-12-15.txt`.
- **v4.2.2.7 is published** under the new `painsko/GenP-Auto` account. An
  earlier 2026-12-15 build was withdrawn after the installer reported
  "Zugriff verweigert" while creating its `%LOCALAPPDATA%\Temp` folder; the
  per-user installer was fixed, tested from Downloads and republished.
  Details: `docs/evidence/release-v4.2.2.7-2026-12-15.txt`.
- `installer-set.zip` stays on the v4.2.2.1 release under the new account (the
  embedded primary URL in `includes/download-install.au3` now uses `painsko`); it was not
  moved.

## Modularization and UI rename (2026-12-15)

- The AutoIt engine was split from `GenP-v4.2.2.au3` + `GenP-adobeApps.au3`
  into 15 modules under `work/GenP-v4.2.2-UI/includes/`. The entry file keeps
  the directives, all globals, top-level initialisation and the main loop;
  `GenP-adobeApps.au3` was removed. The 478 functions were moved 1:1.
- The Tauri UI was renamed away from its old working name: folder `clara/`
  -> `ui/`, frontend assets `ui/` -> `ui/web/`, engine CLI flags `-clara-*`
  -> `-ui-*` in Rust and AutoIt, `_Clara*` symbols -> `_Ui*`.
- `ui/web/app.js` was split into ES modules under `ui/web/js/` (state, api,
  demo, ui, events, update, boot, screens/*); `ui/src-tauri/src/main.rs` was
  split into `state.rs`, `engine.rs`, `ini.rs`, `util.rs` and `commands/*`.
- No behavior change intended; still two EXEs and the installer file list is
  unchanged. Build/test helpers were updated (`analysis/make_*.py`,
  `run_fast_checks.ps1`, `verify_cc6111.py`, CI JavaScript syntax check).
  Details and verification: `docs/MODULARIZATION_PLAN.md`.
- Repo cleanup (2026-12-15): removed the tracked root `config.ini` and
  `patch_states.ini` (4.2.1 runtime leftovers), removed duplicate extracted
  binaries from `analysis/autoit/` (canonical resources stay in
  `work/GenP-v4.2.2-UI/resources/`; the test builders hardlink from there),
  and deleted one-off research/debug/capture scripts. `analysis/autoit/` is
  git-ignored for regenerated outputs; docs and `.gitignore` were updated.

## Current state

### v4.2.2.9 (2026-12-16)

- GitHub issue #4 is addressed: the Home dashboard no longer counts files
  without a verified patch for the installed build as pending work.
- Engine: `_ResolvePatchStatus` classifies startup blocks after the base state.
  Support helpers for an unverified/unidentified app build are `Skipped`; core
  builds without a profile are `Unsupported`. A patch attempt that finds no
  applicable pattern or UXP correction is recorded as `Unverified` in
  `[Unverified]` in `patch_states.ini`, keyed by the current file MD5 plus a
  fingerprint of the patching configuration and engine version. File, config
  or version changes invalidate the entry and retry on the next Patch all.
- UI: **Needs patching** counts only `Unpatched` + `Modified`. A fourth
  **Not verified** stat shows `Unknown` + `Skipped` + `Unverified` +
  `Unsupported`. Cards use Up to date / No action needed / Needs patch / Not
  verified / Unsupported build / No patch needed. Patch all still checks
  `Unknown` files once; the result card has an info state for no-op runs.
- Spinner: both `@media (prefers-reduced-motion: reduce)` CSS blocks now set
  `animation-iteration-count: 1` (and `animation-delay: 0ms`), so a machine
  with Windows "Animation effects" disabled no longer loops infinite spinners
  at 1 ms. Normal spinners remain 700 ms.
- Version is `4.2.2.9` (`g_Version`/`ConfigVer`/installer AppVersion). It is a
  four-part release: `tauri.conf.json` is `4.2.2+9` (Windows numeric
  FileVersion 4.2.2.9), Cargo package stays 4.2.2, and engine/installer
  metadata are 4.2.2.9.
- Tests: `analysis/test_patch_status.py`,
  `analysis/test_ui_status_model.mjs` and
  `analysis/test_ui_motion_css.mjs` are part of `run_fast_checks.ps1`; see
  `docs/SESSION_LOG.md` section 23 and `docs/VERIFICATION.md` section 20.

### v4.2.2.8.1 (2026-12-16)

- GitHub issues #2 and #3 are implemented:
  - Home keeps a **Last patch run** result card (success/warning, counts,
    engine message) with **Open full log**. A zero-change run reports
    `Patch finished; no files were changed and N file(s) still need patching.`
  - `_UiScanAndPatch` appends `PATCHING: <path>` and
    `SKIPPED: <path> - <reason>` lines; files blocked by profile/backup checks
    are no longer silent in the UI log.
  - **Open full log** writes the combined UI log to `<cache>/ui-full-log.txt`,
    passes `-tab log -uilog <path>`, and the classic window loads it into the
    real Log edit control. Empty classic placeholder bug fixed.
  - UI logs are UTF-8 (no BOM); the Rust log reader decodes lossily.
  - `build_release.ps1` now builds both installer and portable ZIP by default;
    `-NoPortableZip` skips the ZIP, `-PortableZip` remains a no-op alias.
- Version is `4.2.2.8.1` (`g_Version`/`ConfigVer`/installer AppVersion).
  AutoIt and UI update checks compare arbitrary numeric parts; Tauri/Windows
  four-part resource metadata stays at 4.2.2.8 (`tauri.conf.json` remains
  `4.2.2+8`).
- Docs follow-up on `main` (2026-12-16): root `README.md` and
  `GenP-Auto/README.md` were rewritten to explain that `Needs patch` is not an
  error, to list harmless skip reasons and the log lines that require a
  restore, and to point at the new `docs/PATCH_STATUS.md`; the current release
  binaries were not rebuilt. `docs/PLUGIN_DOWNLOADS.md` records the
  third-party plugin-store feasibility/design draft, including the Keyflame /
  Buzzheavier / Team V.R / VFXmed / Download Pirate source check
  (2026-12-16).

### Default UI (v4.2.2.9)

- `GenP-Auto.exe` is the Tauri 2 UI (Home, Install, Options, Pop-up fixes,
  Help, Log), the default window since v4.2.2.6. It embeds
  `requireAdministrator` (`ui/src-tauri/manifest.xml`) and starts the
  engine hidden with the `-ui-*` CLI; it finds `GenP-Auto-engine.exe` next
  to itself (or via `GENP_ENGINE` / `engine\` / repository fallbacks).
- `GenP-Auto-engine.exe` is the AutoIt engine plus the classic tabbed window;
  **Open full window** starts it with `-nosplash` / `-tab`. All patching,
  downloads, installers, migration and state remain in this engine.
- `config.ini` stays next to `GenP-Auto-engine.exe`; options writes from the
  UI go to that file.
- Home lists each app as a selectable card with the Adobe app icon and a
  circular animated checkmark (the card itself also toggles; selected cards are highlighted, with **Select
  all** / **Clear selection** in the toolbar).
  **Patch selected** calls `run_patch_selected` and passes the raw app group
  names to the engine's `-ui-patch` CLI, which filters the scan. **Patch
  all** keeps the full scope. The partial selected-patch result is merged into
  the cached scan.
- Build: `analysis/build_ui.ps1` (`cargo build --release`) copies the UI to
   `GenP-Auto/GenP-Auto.exe`; `analysis/build_release.ps1` builds engine + UI
   and both the Windows installer (`analysis/build_installer.ps1`) and the
   portable ZIP (`-NoPortableZip` skips it; `-PortableZip` is a legacy no-op).
   Non-admin test builds use
  `GENP_UI_NO_ADMIN=1` and `GENP_UI_CACHE_DIR` / `GENP_ENGINE` for
  workspace-local results.
- Tauri/Windows mapping: `tauri.conf.json` version `4.2.2+9` gives Windows
  numeric FileVersion 4.2.2.9 (string `4.2.2+9`); Cargo package version is
  4.2.2. Tauri/Windows accept only four parts. Use `4.2.2+N` for a normal
  four-part release; a five-part release keeps the four-part base in the
  binary metadata and carries the visible version in `ConfigVer`/`g_Version`.
  Do not put a five-part string into `tauri.conf.json`.
- Installer (`installer/GenP-Auto.iss`, Inno Setup 7.1.1 at
  `tools\InnoSetup7\ISCC.exe`): installs `GenP-Auto.exe`,
  `GenP-Auto-engine.exe`, `config.ini` per-user to
  `{localappdata}\Programs\GenP-Auto` (`PrivilegesRequired=lowest`; no UAC
  for the installer, the app still requests admin); shows AGB
  (German/English license files) and a custom Credits page; installs
  `docs\README.md`, `docs\AGB.txt`, `docs\CREDITS.txt`; Start Menu shortcuts
  for app/README/AGB/Credits/Uninstall; optional desktop shortcut; uninstaller;
  post-install launch. Existing `config.ini` is backed up to
  `config.ini.bak` before an upgrade. After installing, the saved `[Options]`
  values and `[Custom_Default]` / `[Custom_WinTrust]` paths are merged into the
  new `config.ini` (`installer/MergeSettings.iss`). README is not next to the EXEs. The
  finish-page launch entry uses `shellexec` + `Verb: "runas"` +
  `runascurrentuser` so it triggers UAC instead of failing with error 740
  ("requires elevated rights").
- **Installer launch trap:** in this environment unsigned executables located
  in the DSH workspace (`F:\Projekte\Apps\AfterEffectsTry`) are denied writes
  outside the workspace, so the unsigned setup cannot create `%TEMP%\is-*.tmp`
  when started directly from the workspace ("Fehler 5: Zugriff verweigert").
  Copy the installer to Downloads/Desktop (or another folder outside the
  workspace) and run it there; tested non-elevated from Downloads: install
  exit 0, docs and per-user Start Menu shortcuts, uninstall exit 0. The
  published release is downloaded to Downloads, so this is a local
  test/launch-location restriction, not an installer bug.

### Engine (v4.2.2.9, all on `main`)

Everything from the v4.2.2.4 candidate:

- In-app update check against GitHub releases (header **Check updates**,
  hidden `-updatecheck` helper, async startup check, `[Options]
  CheckForUpdates=1`).
- Adobe Downloads cleanup: **Clean up downloads** reports used space and
  removes only `Install_*` sources, keeping the `_installer` cache;
  `[Options] DeleteSourcesAfterInstall=0` (opt-in auto-cleanup after a
  successful install); free-space check before the OVD starts.
- Verified AE 27.0.1.10 support profiles for `dvaappsupport.dll`,
  `SweetPeaSupport.dll`, `RuntimeInstaller.dll` (packed and unpacked), and UXP
  `5.js` / `desktop.js`. Counts: targets 84 / runtime installers 2 / firewall
  36 / default patterns 1 / CustomPatterns 91 / ExactBuilds 16 / patches 241.
  `verify_source_config.py` skips `@...` UXP sentinel names.
- Real Creative Cloud 6.11.1.1.9 profiles (ContainerBL/HDPIM 6.11.1.6); the
  old 4.9.0.515 package is the legacy fallback. Binary-verified; live install
  is blocked at Adobe's installer sign-in.
- Robust AdobeUpdateService handling (registered executable, start type, SCM
  state; missing binary is informational, no exit-2 warning).
- Installer-set mirrors hardened: dead IPFS URL removed, media mirror pinned to
  commit `9c3a5c1bac86865c546e5b341b86235ec963b926`, 600 s download timeout.
  Primary URL (v4.2.2.1 `installer-set.zip`, SHA-256
  `6490CA587ADB40BFF3589305FA21F6607AB624CF2FEEFECD6644F99E3EBF1BE2`,
  186,799,723 bytes) and mirror verified.
- CI automation: `.github/workflows/verify.yml` + `analysis/run_fast_checks.ps1`;
  tests use repo-relative roots; the runner redirects child temp into the
  workspace.
- Legacy self-hash "System Notice" popup and spoofed title removed; the
  `GENP_SELFHASH_01` trailer is still verified silently, and test EXEs built by
  `run_fast_checks.ps1` now get the trailer too.
- Embedded Skull icon; the installer bundles `GenP-Auto.exe`,
  `GenP-Auto-engine.exe`, `config.ini` and docs (README/AGB/CREDITS).

Engine bridge and fixes already on `main` (also in the Tauri UI redesign branch):

- Automatic patch scans the full Adobe scope (configured root,
  `Program Files\Adobe`, `Common Files\Adobe` trees with FindACC, and a custom
  install root) without overwriting `$MyDefPath`.
- Manual installer is automatic after it closes: main loop polls
  `_DlPollManualSetup()`, then migrates and prepares the auto-patch.
- AE 27 migration also covers `Scripts\Startup`, `Scripts\Shutdown` and
  non-built-in `Presets` top-level folders.
- Headless engine CLI for the redesign: `-ui-scan <out.json>`,
  `-ui-patch <out.json>`, `-ui-install <sap> <version> <lang> <status.json>`,
  `-ui-popup <action> <out.json>` (status and hosts/WinTrust/proxy/firewall/
  AGS actions). Exit 0 = success, 2 = action needed; the JSON is authoritative;
  `<out>.log` carries phase/status/patch detail lines. Admin actions return
  `ok:false` when the engine is not elevated.
- Classic window accepts `-tab <main|patch|downloads|install|options|wintrust|
  hosts|proxy|firewall|ags|log>`; `-nosplash` opens the classic window without
  the splash (used by the redesign's `open_classic`).
- Pop-up fix actions run through the engine; hosts blocklist lines are counted
  without a fixed address prefix.
- Portable build/test tooling: `analysis/build_compile.ps1` derives repo root
  and tool paths from `$PSScriptRoot`; `run_fast_checks.ps1` accepts the
  repo-relative test scripts; `analysis/package_release.py` now derives ROOT
  from its own location.

### Redesigned UI (`ui/`, v4.2.2.9, merged into `main`)

Tauri 2 frontend with a thin Rust bridge in `ui/`; the AutoIt engine keeps
owning patching, downloads, installers, migration and state. See
`ui/README.md` and `docs/UI_REDESIGN_PLAN.md`.

- Screens: Home, Install, Options, Pop-up fixes, Help, Log.
- Home has selectable app cards with the Adobe app icon, a circular animated
  checkmark and highlighted selection (stat and pop-up-tool icon tiles remain
  removed), plus **Select all** / **Clear selection**; **Patch selected** and
  **Patch all** are both available.
- Theme switcher (System / Light / Dark) stored app-side, applied before first
  paint, Tauri `set_theme`; removed engine status/meta chrome.
- Install wizard (Choose app -> Install -> Done) with numbered sub-steps,
  overall progress, success/failure panels and retry.
- Pop-up fixes detail panels with live engine status and the full set of fix
  controls via `-ui-popup`: hosts edit/schedule/list URL, WinTrust per-app
  trust/untrust/trust path/registry keys, proxy targeting/log, firewall
  per-app rules and Windows Firewall shortcut, plus AGS actions. Loading and
  loaded content swap with a View Transition (CSS fallback).
- Help with **Check for updates**, Wiki/guides, Source/issues, Credits, and
  HTTPS-only `open_external`. At startup (when enabled) the Tauri
  command `check_update` uses the engine's `-updatecheck` helper; a newer
  release shows an **Update available** banner above the screen with
  **View release** / **Dismiss**.
- Shipped by the Windows installer as `GenP-Auto.exe` next to
  `GenP-Auto-engine.exe`. Verified in this session with a non-admin test
  build (launch, `GENP_ENGINE` discovery, headless scan) and the elevated
  release build (UAC approved, release-layout engine discovery, headless
  scan result). Earlier on the branch: `cargo build` (debug), headless Chrome
  previews, engine status and non-admin rejection on the no-admin clitest.
  Limits: patch/install/options/pop-up/classic buttons were not clicked on
  the final elevated build; no real system-changing UI action was run.

## Artifacts and verification

Local v4.2.2.9 artifacts (published under `painsko/GenP-Auto`; untracked
binaries in this worktree):

- `GenP-Auto-Setup-v4.2.2.9.exe`: 75,589,084 bytes, SHA-256
  `65062C30A7BCE5B4CB2AEC3FCFFD9A1B8022B82075366D9A2138BEF02FAB5153`
  (installer; text version 4.2.2.9, numeric metadata 4.2.2.9).
- `GenP-Auto-v4.2.2.9.zip`: 74,673,536 bytes, SHA-256
  `66E4943B89353383B1374947EF51FB6F3643DF270CFD4A41E400F1A7B421CDFE`
  (portable ZIP: UI, engine, config, README at root; `testzip` clean).
- `GenP-Auto/GenP-Auto.exe` (new UI, inside both packages): 9,498,624 bytes,
  SHA-256
  `1E2406424CCC4A9AAEAA94F2A6617B6058B0BED6ADCC18F26CDD2C481378BDF2`
  (x64, `requireAdministrator`, FileVersion string `4.2.2+9` / numeric
  4.2.2.9).
- `GenP-Auto/GenP-Auto-engine.exe` (engine/classic window, inside both
  packages): 72,214,608 bytes, SHA-256
  `057F4B1F53CD220409D31302862D53BEAE3B5D422418939408F8ABBFAD6FC7D0`
  (x64, admin manifest, valid self-hash, numeric metadata 4.2.2.9).
- GitHub release: https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.9
  (id `485099168`; installer asset id `891325711`, ZIP asset id `891325713`;
  target commit `a13b901`).

Checks on the v4.2.2.9 `main` tree:

- `run_fast_checks.ps1 -Strict -RebuildTestExe -BuildSourceExe`:
  **14 passed / 0 failed / 0 skipped**, 44.2 s; source/config 4.2.2.9;
  Au3Check exit 0; doc links (26 files) no missing links;
  `verify_cc6111.py` PASS; `verify_matrix.py` exit 0; manifest and migration
  tests `FAILURES: 0`; test EXE 72,214,096 bytes after self-hash trailer;
  source EXE 72,214,608 bytes, PE x64, `requireAdministrator`, self-hash OK.
- Issue #4 runners `test_patch_status.py`, `test_ui_status_model.mjs` and
  `test_ui_motion_css.mjs` passed; all UI JS modules passed `node --check`.
- `build_release.ps1` produced engine, UI, installer and portable ZIP; Inno
  Setup 7.1.1 compile succeeded, ZIP `testzip` clean, Tauri cargo release
  build passed.
- Environment note: the Defender-flagged `mitmdump.exe` could not be
  hardlinked for the test EXE in this session; `analysis/make_clitest.py` was
  temporarily changed to copy that resource for the test build and reverted.
  No released code or committed test tooling includes that workaround.
- No fresh multi-GB E2E, live elevated UI clicks or silent installer
  install/uninstall run was repeated for this release.

Local v4.2.2.8.1 artifacts (published under `painsko/GenP-Auto`; untracked
binaries in this worktree):

- `GenP-Auto-Setup-v4.2.2.8.1.exe`: 75,582,332 bytes, SHA-256
  `A39E10B10738BA8CE7C586073D9320BE743D412719BB7496545286506B12355C`
  (installer; text version 4.2.2.8.1, numeric metadata 4.2.2.8).
- `GenP-Auto-v4.2.2.8.1.zip`: 74,665,965 bytes, SHA-256
  `99EEDCCBE68D58D9A53712076F63D66FE06A395C789DF3ABB847EB0E2A3998DE`
  (portable ZIP: UI, engine, config, README at root; `testzip` clean).
- `GenP-Auto/GenP-Auto.exe` (new UI, inside both packages): 9,497,088 bytes,
  SHA-256
  `F80F8E3D88E1A4D01F9CFD1CAA90B3696B8883866DBDFE57A11C6D99557A2623`
  (x64, `requireAdministrator`, FileVersion string `4.2.2+8` / numeric
  4.2.2.8).
- `GenP-Auto/GenP-Auto-engine.exe` (engine/classic window, inside both
  packages): 72,210,512 bytes, SHA-256
  `68A23136FFEA43083593C9F2B8BBD4525607E649F2C6276540B85B8206FDD7D8`
  (x64, admin manifest, valid self-hash, numeric metadata 4.2.2.8).
- GitHub release: https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.8.1
  (id `RE_kwDOWTnaNs4c3k3U`; installer asset id `888926931`, ZIP asset id
  `888926930`; target commit `dc13f91`).

Checks on the v4.2.2.8.1 `main` tree:

- `run_fast_checks.ps1 -BuildTestExe -BuildSourceExe`: **11 passed / 0 failed /
  0 skipped**, 50.6 s; source/config 4.2.2.8.1; Au3Check exit 0;
  `verify_cc6111.py` PASS; doc links (23 files) no missing links; manifest
  and migration tests `FAILURES: 0`.
- Headless Chrome regression: failed and successful patch runs render the
  result card; **Open full log** invokes `open_classic(tab="log")`; five-part
  version comparisons pass. Engine test: classic Log tab shows the supplied
  combined log (`analysis/test_full_log.py`); AutoIt version comparison test PASS.
- `build_release.ps1` produced engine, UI, installer and portable ZIP; Inno
  Setup 7.1.1 compile succeeded, ZIP `testzip` clean, Tauri cargo release
  build passed.
- No fresh multi-GB E2E, live elevated UI clicks or silent installer
  install/uninstall run was repeated for this release.

Previous v4.2.2.8 artifacts (published under `painsko/GenP-Auto`; untracked
binaries in this worktree):

- `GenP-Auto-Setup-v4.2.2.8.exe`: 75,573,443 bytes, SHA-256
  `43FEED07C1CAD48EE0CCE49C289328AD1982A393D957FAF0F4F4886259B4DADD`
  (FileVersion/ProductVersion 4.2.2.8; installer asset).
- `GenP-Auto/GenP-Auto.exe` (new UI, inside installer): 9,444,864 bytes,
  SHA-256
  `F5BE129DB9694AAFB4F31BAE5702DE42E48DA15E0DDA02124F709384D537C4B5`
  (x64, `requireAdministrator`, FileVersion string `4.2.2+8` / numeric
  4.2.2.8).
- `GenP-Auto/GenP-Auto-engine.exe` (engine/classic window, inside installer):
  72,210,000 bytes, SHA-256
  `8E2920BF3062969E3B15955AAE40BBE7CE2A8AB6D2B1CC054BE3863A278A7B4F`
  (FileVersion/ProductVersion 4.2.2.8, x64, admin manifest, valid
  self-hash).
- GitHub release: https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.8
  (id `RE_kwDOWTnaNs4c15oT`; installer asset id `887166503`, target commit
  `bd8aeb6`).

Checks on the v4.2.2.8 `main` tree:

- `run_fast_checks.ps1 -BuildTestExe -BuildSourceExe`: 11 passed / 0 failed /
  0 skipped, 47.4 s.
- `Au3Check` exit 0; `verify_source_config.py` PASS (source/config 4.2.2.8);
  `check_doc_links.py` no missing links; `verify_cc6111.py` PASS;
  `verify_matrix.py` exit 0; manifest/migration tests `FAILURES: 0`.
- `build_release.ps1` produced engine, UI and installer; Inno Setup 7.1.1
  compile succeeded. Node syntax check for all UI modules and the Tauri cargo
  release build passed.
- No fresh multi-GB E2E and no interactive elevated UI clicks were run for
  this maintenance release.

Local v4.2.2.7 artifacts (published under `painsko/GenP-Auto`; untracked
binaries in this worktree; rebuilt 2026-12-15 after the loading/fix parity,
Home icons/checkmark, update banner, settings-merge, Stoat-link removal and
new-account updates):

- `GenP-Auto-Setup-v4.2.2.7.exe`: 75,572,352 bytes, SHA-256
  `277AE2EA9824110B683A62D25FF1F875F38958D5E9205E0DEA253ED8CBA59CF4`
  (FileVersion/ProductVersion 4.2.2.7; installer asset).
- `GenP-Auto/GenP-Auto.exe` (new UI, inside installer): 9,420,800 bytes,
  SHA-256
  `B506362ED4D6DCB15E8C2C78902E0F0BBEB7A2070E91BBE1750D2F5FEA722391`
  (x64, `requireAdministrator`, FileVersion string `4.2.2+7` / numeric
  4.2.2.7).
- `GenP-Auto/GenP-Auto-engine.exe` (engine/classic window, inside installer):
  72,213,072 bytes, SHA-256
  `2E03AB1057E2C8BC4601F3437C57C4B9ED2973EBDBF302A29DFA72F21FDC900D`
  (FileVersion/ProductVersion 4.2.2.7, x64, admin manifest, valid
  self-hash).
- GitHub release: https://github.com/painsko/GenP-Auto/releases/tag/v4.2.2.7
  (id `483809545`; installer asset id `886902942`, target commit `35dfe54`).

Checks on the v4.2.2.7 `main` tree:

- `run_fast_checks.ps1 -Strict -RebuildTestExe -BuildSourceExe`: 11 passed /
  0 failed / 0 skipped, 76.3 s.
- `test_ui_clickthrough.py` PASS; `Au3Check` exit 0; `verify_source_config.py`
  PASS (source/config 4.2.2.7); `check_doc_links.py` no missing links;
  `verify_cc6111.py` PASS; `verify_matrix.py` exit 0; manifest/migration
  tests `FAILURES: 0`.
- `node --check ui/web/app.js` exit 0; `cargo build --release` (Tauri UI)
  succeeds; Inno Setup 7.1.1 compiles the installer.
- Loading/fix parity update (2026-12-15): strict fast checks PASS (10/0/0,
  36.9 s); `node --check`; headless Chrome demo tests in dark/light (no JS
  exceptions, view transitions triggered, no stat/pop-up-tool icon tiles and the
  new checkmark control present); cargo
  build release; Inno Setup 7.1.1 compile. A no-admin test build returned the
  new status/catalog fields; a test-only copy (admin check bypassed, hosts path
  redirected) ran hosts update/clean/restore against an isolated hosts file
  (7,622 entries, clean, restore). No elevated live action or installer
  silent-install/uninstall test was run for this rebuild.
- Home icons/update banner/settings pass (2026-12-15): headless Chrome demo
  verified Adobe app icons (Ae/Cc/Ps), the circular checkmark, the update
  banner after startup and a manual Help check, dismiss and re-show, with no
  JS exceptions; cargo release build and Inno Setup 7.1.1 compile succeeded.
  The update preview injected a simulated v4.2.2.8 because no newer real
  release exists. The installer's shared `MergeSettings.iss` function was
  exercised with a test installer from Downloads: custom `[Options]` values,
  `[Custom_Default]` and `[Custom_WinTrust]` paths were preserved while new
  keys stayed at their new defaults and `[Info] ConfigVer` stayed current.
- Release prep (2026-12-15): rebuilt engine, UI and installer with
  `painsko` links, updated credits and the Stoat-link removal. Strict fast
  checks PASS (10/0/0, 26.4 s); `node --check` and `Au3Check` exit 0; a final
  headless Chrome check confirmed no Stoat text, the new repository links,
  Adobe icons, circular checkmark and update banner with no JS exceptions;
  Inno Setup 7.1.1 compile succeeded. No final elevated live action or fresh
  installer silent install/uninstall was run.
- Selective engine filter test (no-admin test build): an unmatched filter
  produced 0 files and "No patchable Adobe files were found."; the filter
  `Media Encoder 2027` returned exactly that group's already-patched file, and
  no file was changed. Headless Edge demo previews checked Home in dark/light,
  one-app selection, Select all and the patch-selected merge.
- Silent installer test (non-elevated, German, installer copied to Downloads,
  default per-user path): install exit 0; UI, engine, config,
  `docs\README.md`, `docs\AGB.txt`, `docs\CREDITS.txt` installed into
  `%LOCALAPPDATA%\Programs\GenP-Auto`; per-user Start Menu shortcuts
  (GenP-Auto, README, AGB, Credits, Uninstall) created; uninstall exit 0 and
  Start Menu group removed. The earlier workspace launch failed with the
  temp-dir access-denied error; see the trap above.
- The elevated release UI smoke test from v4.2.2.6 (launch, engine discovery,
  headless scan: 27 files, 5 patched, 22 need patching) was not repeated after
  the v4.2.2.7 Home changes; the demo preview, `node --check`, `cargo build`
  and engine CLI tests cover the new code, but the live release UI still needs
  the normal manual test.

E2E: the v4.2.2.3 automatic-patch chain passed in a clean Windows Sandbox
(auto-close dialog, no tab switch, AfterFXLib patched, 1 patched / 5 unpatched)
and on the normal desktop with After Effects 27.0.1. No fresh multi-GB E2E was
run with the v4.2.2.7 build. Evidence and team research: `docs/evidence/`
(durable), `work/e2e-results/`, `work/profile-research/`, `work/cc6111-live/`,
`work/fallback-service/`, `work/ci-automation/` (working, untracked), plus
`docs/VERIFICATION.md` section 17.

## What remains (not verified / possible next work)

1. **Fresh E2E for the current build.** Run the full download -> install ->
   migrate -> patch chain with v4.2.2.10; the last full run was v4.2.2.3 and
   patched only `AfterFXLib.dll`, while the later profiles cover the five
   support files left behind.
2. **Manual fallback in a real elevated run.** The automatic continuation
   after a manually started installer was exercised earlier on the
   `main`/Tauri UI redesign work, but not on a live elevated Adobe install in
   this session.
3. **Creative Cloud 6.11.1.1.9 live install/launch** is blocked at Adobe's
   installer sign-in; profiles are binary-verified only. Two-phase harness under
   `work/cc6111-live/live2/`; 4.9.0.515 fallback binary-verified only.
4. **Code signing.** The release is unsigned; SmartScreen behavior is not
   assessed.
5. **Free-space failure branch.** Implemented and source-reviewed; not
   exercised by filling a real disk.
6. **Other apps with a real install.** Only After Effects 27.0.1 was installed
   end to end; the manifest-driven completion is app-agnostic.
7. **Tauri UI / installer follow-ups.** Exercise patch, install, Topaz,
   options, pop-up-fix and classic-window buttons from the new UI on the
   elevated release build; click through the installer AGB/Credits pages interactively
   (the silent install/uninstall path was tested). The installer is present
   and unsigned. Home per-app selection / Patch selected was previewed in the
   demo and tested at the engine CLI level, but the new selection UI still
   needs a live click test in the elevated release build.
8. **Installer-set asset.** Still on the v4.2.2.1 release; the embedded primary
   URL is unchanged. Move it only if the old release is ever removed.
9. **Third-party plugin download store.** Design only; see
   `docs/PLUGIN_DOWNLOADS.md`. Needs a decision on first plugins, package host,
   copy-only vs installer recipes, and catalogue visibility.
10. **Topaz follow-ups.** Click through the Topaz page in the built release UI,
    test the app's own Topaz model downloader in a normal desktop session,
    process/export a video with the installed Starlight mini model, and test the
    MediaCore plugin copy on a machine that has it. Topaz Photo AI and
    Gigapixel AI are intentionally not in the shipped catalogue for now; add
    them later together with matching support and patch packs.

## Versioning notes

- Current release: `4.2.2.10` (installer + portable ZIP, published 2026-12-16
  under `painsko/GenP-Auto`). Previous published stable:
  `4.2.2.9`; earlier `4.2.2.8.1` (five-part), `4.2.2.8`; `4.2.2.4` was never
  published. The uncommitted 4.2.2.9.1 draft was folded into 4.2.2.10.
- Version bumps must update `g_Version` in the source, `[Info] ConfigVer` in
  both source and release config, the wrapper `#AutoIt3Wrapper_Res_*Version`
  lines, `$g_aExpectedCounts`, `verify_source_config.py`, the source
  `ConfigVer`, release README, release notes, docs and checksums.
  `build_compile.ps1` / `package_release.py` read the version from `g_Version`.
  `ui/web/js/demo.js`, `ui/web/js/update.js` and test fallbacks also carry the
  version. For a five-part release Windows/AutoIt/Tauri four-part metadata
  uses the first four parts; `build_compile.ps1`, `run_fast_checks.ps1` and
  `installer/GenP-Auto.iss` (`AppFileVersion`) handle that mapping. The current
  current four-part 4.2.2.10 release uses `tauri.conf.json` `4.2.2+10` and
  `AppFileVersion` 4.2.2.10. For a five-part release keep that four-part base.
  For the Tauri UI set `ui/src-tauri/tauri.conf.json` to `4.2.2+N` only for a
  four-part release (semver build metadata maps to Windows numeric version
  4.2.2.N) and the Cargo package to `4.2.2`; `build_ui.ps1` copies the release
  binary. `installer/GenP-Auto.iss` has `#define AppVersion` and
  `#define AppFileVersion`; `build_installer.ps1` fails if AppVersion differs
  from `g_Version` or AppFileVersion differs from its four-part mapping.
- The engine source is `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3` plus the
  `includes/*.au3` modules (split 2026-12-15); `GenP-adobeApps.au3` no longer
  exists. The Tauri UI lives in `ui/` (`ui/web/` ES modules and
  `ui/src-tauri/` Rust modules) and uses the `-ui-*` engine CLI flags.
- Publish checklist for the next release (ONLY after explicit operator
  approval): run `build_release.ps1`, update
  README/release notes/evidence, commit, tag, push main + tag, create the
  `SHA256SUMS.txt` with `analysis\release_checksums.py`, then create one
  GitHub release with both packages and `SHA256SUMS.txt` as assets (see
  `docs\BUILD.md`, "Publishing a release"), then update README links,
  evidence and HANDOFF. New releases are immutable; never publish an empty
  release before uploading its assets.

## Critical traps

Full lists: `docs/BUILD.md` (build/environment traps), `docs/DOWNLOADER.md`
(OVD/installer mechanics), `docs/UI_REDESIGN_PLAN.md`, `ui/README.md`,
`docs/VERIFICATION.md` (evidence and limits).

- AutoIt `FileOpen` under `%TEMP%` can fail in this environment; keep test builds
  and temp work under `work/`. The runner redirects
  `TEMP`/`TMP`/`LOCALAPPDATA`/`APPDATA` to `work/ci-automation/tmp/env`.
- Test EXEs need the `GENP_SELFHASH_01` trailer (the runner appends it); the
  source removed the popup and title override, do not reintroduce them.
- `config.ini` must be UTF-8 **without BOM**.
- Build with direct `Aut2Exe_x64` via `build_compile.ps1`; do not use
  AutoIt3Wrapper. Test builds drop `#RequireAdmin`; keep the `includes/`
  folder beside the main `.au3`.
- Windows Sandbox: one active sandbox at a time; end runs with
  `shutdown /s /t 10 /f`; do not force-kill VMM processes. The E2E driver must
  be copied to a local writable folder (a mapped read-only folder breaks it).
- Headless/CLI modes must stay hidden: no UI, popup, splash or task dialog;
  classic window opened from the redesign uses `-nosplash`.
- The release UI must keep the `requireAdministrator` manifest
  (`ui/src-tauri/manifest.xml`), otherwise scan/patch/install cannot start
  the elevated engine. Use `GENP_UI_NO_ADMIN=1` only for test builds. The UI
  never picks itself as the engine; it looks for `GenP-Auto-engine.exe`.
- In this DSH environment the Tauri window needs a workspace-local
  `WEBVIEW2_USER_DATA_FOLDER` when the default WebView2 folder is locked, and
  AutoIt child processes need `GENP_UI_CACHE_DIR` inside the workspace if
  they would otherwise write to `%LOCALAPPDATA%`. Both are test-environment
  workarounds, not release requirements. WebView2 Runtime is present on this
  machine (159.0.4402.55).
- Installer: Inno Setup 7.1.1 is at `tools\InnoSetup7\ISCC.exe` (git-ignored).
  `installer/GenP-Auto.iss` carries its own `#define AppVersion` and must match
  `g_Version`; `build_installer.ps1` enforces that. The AGB/Credits texts are
  in `installer/`; the README is installed to `{app}\docs\README.md` (not next
  to the EXEs). The installer backs up an existing `config.ini` to
  `config.ini.bak` before overwriting it on upgrades. The installer and EXEs
  are unsigned.
- `GUICtrlCreateLabel` adds `SS_NOTIFY` and creates a hit-test trap; keep
  `_UiFixStaticHitTesting()` and leave `SS_NOTIFY` only on the header links.
- The repository has a single worktree
  (`F:\Projekte\Apps\AfterEffectsTry`, branch `main`). The ignored fixtures
  (`analysis/cc6110`, `analysis/cc6111`, `analysis/reference/genp-4.2.2-release`,
  `analysis/_downloads/manifest_v6.xml`) live in this workspace for strict
  checks and are not tracked. Build/test scratch (`work/a2etmp*`,
  `work/GenP-clitest`, `work/clitest-env`, `work/mig-fixture*`, `work/ci-automation/logs`,
  `work/ci-automation/tmp`, installer test folders, source EXE build output,
  old release ZIPs) was
  removed after the release; the scripts recreate it.
- Release binaries, installers, ZIPs and multi-GB installer sets are untracked; do not
  commit build outputs.

## Build and verify commands

From the workspace root (`F:\Projekte\Apps\AfterEffectsTry`, branch `main`):

```powershell
# full fast verification (CI-equivalent; redirects child temp into the workspace)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1
# optional: rebuild test/source EXE and run the interactive UI test
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1 `
  -RebuildTestExe -BuildSourceExe -IncludeUiTest

# syntax check
Set-Location work\GenP-v4.2.2-UI
& ..\..\tools\autoit\install\Au3Check.exe -q GenP-v4.2.2.au3
Set-Location ..\..

# source/config and pattern checks
python analysis\verify_source_config.py
python analysis\verify_cc6111.py
python analysis\verify_matrix.py

# build engine + UI + Windows installer + portable ZIP (recommended)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_release.ps1

# build only the installer (GenP-Auto/ inputs must already be built)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_installer.ps1

# installer only, without the portable ZIP
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_release.ps1 -NoPortableZip

# or rebuild just the engine EXE
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_compile.ps1 `
  -SourceDir F:\Projekte\Apps\AfterEffectsTry\work\GenP-v4.2.2-UI `
  -SourceFile GenP-v4.2.2.au3 -OutFile GenP-Auto.exe -WithMetadata

# or rebuild just the Tauri release UI -> GenP-Auto\GenP-Auto.exe
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_ui.ps1

# no-admin, full-resource CLI/UI test build
python analysis\make_clitest.py
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_compile.ps1 `
  -SourceDir F:\Projekte\Apps\AfterEffectsTry\work\GenP-clitest `
  -SourceFile GenP-clitest.au3 -OutFile GenP-clitest.exe

# helper/migration tests
python analysis\test_manifest_parse.py
python analysis\test_migration_fixture.py
python analysis\test_migration_extra.py

# Tauri UI syntax/build check
node --check ui\web\app.js
cargo build --release --manifest-path ui\src-tauri\Cargo.toml
```

After rebuilding final files: update `GenP-Auto/README.md`, rebuild the
installer with `analysis\build_installer.ps1`, regenerate `SHA256SUMS.txt`
with `python analysis\release_checksums.py`, and refresh hashes in the release
notes. Publish all assets in one `gh release create` call (see
`docs\BUILD.md`, "Publishing a release"); `gh` is authenticated and the remote
now points at `https://github.com/painsko/GenP-Auto.git`.

## Documentation map

- `README.md` - user/visitor entry point; `GenP-Auto/README.md` - quick start
  installed as `docs\README.md` by the installer.
- `docs/RELEASE_NOTES_v4.2.2.10.md` - v4.2.2.10 published release notes;
  `docs/RELEASE_NOTES_v4.2.2.9.md` - previous published release notes;
  `docs/RELEASE_NOTES_v4.2.2.8.1.md` - previous published notes;
  `docs/RELEASE_NOTES_v4.2.2.8.md` - previous published notes;
  `docs/RELEASE_NOTES_v4.2.2.7.md` - previous published notes;
  `docs/RELEASE_NOTES_v4.2.2.6.md` - previous published notes;
  `docs/RELEASE_NOTES_v4.2.2.5.md` - previous published notes;
  `docs/RELEASE_NOTES_v4.2.2.4.md` - unpublished candidate notes;
  `docs/RELEASE_NOTES_v4.2.2.3.md` - previous published notes.
- `docs/BUILD.md` - toolchain, build procedure, traps, release build status.
- `docs/UI.md` - classic UI, Downloads tab, click-through/preview workflow,
  Tauri 2 redesign pointers.
- `docs/UI_REDESIGN_PLAN.md`, `ui/README.md` - redesign design and build.
- `docs/DOWNLOADER.md` - OVD mechanics, application-data/installer completion,
  migration rules.
- `docs/COMPATIBILITY.md` - Creative Cloud pattern evidence.
- `docs/PATCH_STATUS.md` - harmless unpatched/skipped files and the log phrases
  that require restoring a `.bak`.
- `docs/PLUGIN_DOWNLOADS.md` - curated third-party plugin download store:
  feasibility, catalogue/package format, engine/UI plan and limits.
- `docs/TOPAZ.md`, `docs/TOPAZ_MODELS.md` and `docs/TOPAZ_1.8.0_ANALYSIS.md` -
  Topaz page, model catalogue/downloader and 1.8.0 patch analysis.
- `docs/VERIFICATION.md` - full evidence, tests, limits (section 22 for
  v4.2.2.10, section 21 for the issue #5 fix details, section 20 for
  v4.2.2.9, section 19 for v4.2.2.8.1, section 18 for v4.2.2.8, section 17 for v4.2.2.7, section 16 for
  v4.2.2.6, section 15 for v4.2.2.5, section 14 for v4.2.2.4, section 13 for
  v4.2.2.3).
- `docs/SESSION_LOG.md` - chronological work log.
- `docs/WORKSPACE_MAP.md` - file/directory inventory.
- `docs/evidence/` - generated evidence;
  `docs/evidence/release-v4.2.2.10-2026-12-16.txt` - v4.2.2.10 release record;
  `docs/evidence/release-v4.2.2.9-2026-12-16.txt` - v4.2.2.9 release record;
  `docs/evidence/release-v4.2.2.8.1-2026-12-16.txt` - v4.2.2.8.1 release record;
  `docs/evidence/release-v4.2.2.8-2026-12-15.txt` - v4.2.2.8 release record;
  `docs/evidence/release-v4.2.2.7-2026-12-15.txt` - v4.2.2.7 release record.
- `.github/workflows/verify.yml`, `analysis/run_fast_checks.ps1` - CI/local
  verification.
