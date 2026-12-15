# Handoff - GenP-Auto (AfterEffectsTry)

Date: 2026-12-15
Workspace: `F:\Projekte\Apps\AfterEffectsTry`
Repository: https://github.com/leg1tfx/GenP-Auto
Published stable release: https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2.3
Maintainer / credits: Pyno (leg1tfx)

## Branch state (2026-12-15)

| Branch | Commit | Remote | Contents |
|---|---|---|---|
| `beta` (this worktree) | `1a00949` | `origin/beta` | v4.2.2.4 candidate |
| `main` | `fedbb60` | `origin/main` + 8, not pushed | `beta` + engine fixes and the headless CLI for the redesign |
| `clara-redesign` | `8e4df3b` | local only (worktree `..\AfterEffectsTry-clara`) | `main` content (engine files identical) + Tauri 2 redesign in `clara/` |

- v4.2.2.4 is not tagged or published. Last published stable: v4.2.2.3
  (release ID `482975648`; evidence:
  `docs/evidence/release-v4.2.2.3-2026-12-15.txt`).
- Operator decision (2026-12-15): do not publish v4.2.2.4 yet; continue the
  redesign on `clara-redesign`.
- `main` and `clara-redesign` carry the same engine changes as separate commits
  (cherry-picks); they are not merged or pushed. Compare content before
  integrating.
- Historical v4.2.2.2/v4.2.2.3 details are in `docs/SESSION_LOG.md`,
  `docs/VERIFICATION.md`, `docs/BUILD.md` and the release notes.

## Current state

### Engine

In v4.2.2.4 (all three branches):

- In-app update check against GitHub releases (header **Check updates**,
  hidden `-updatecheck` helper, async startup check, `[Options] CheckForUpdates=1`).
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
  tests use repo-relative roots; runner redirects child temp into the workspace.
- Legacy self-hash "System Notice" popup and spoofed title removed; the
  `GENP_SELFHASH_01` trailer is still verified silently, and test EXEs built by
  `run_fast_checks.ps1` now get the trailer too.

After v4.2.2.4, on `main` and `clara-redesign` (engine files identical):

- Automatic patch scans the full Adobe scope (configured root,
  `Program Files\Adobe`, `Common Files\Adobe` trees with FindACC, and a custom
  install root) without overwriting `$MyDefPath`.
- Manual installer is automatic after it closes: main loop polls
  `_DlPollManualSetup()`, then migrates and prepares the auto-patch.
- AE 27 migration also covers `Scripts\Startup`, `Scripts\Shutdown` and
  non-built-in `Presets` top-level folders.
- Headless engine CLI for the redesign: `-clara-scan <out.json>`,
  `-clara-patch <out.json>`, `-clara-install <sap> <version> <lang> <status.json>`,
  `-clara-popup <action> <out.json>` (status and hosts/WinTrust/proxy/firewall/
  AGS actions). Exit 0 = success, 2 = action needed; the JSON is authoritative;
  `<out>.log` carries phase/status/patch detail lines. Admin actions return
  `ok:false` when the engine is not elevated.
- Classic window accepts `-tab <main|patch|downloads|install|options|wintrust|
  hosts|proxy|firewall|ags|log>`; `-nosplash` opens the classic window without
  the splash (used by the redesign's `open_classic`).
- Portable build/test tooling: `analysis/build_compile.ps1` derives repo root
  and tool paths from `$PSScriptRoot`; `run_fast_checks.ps1` accepts the
  repo-relative test scripts.

### Redesigned UI (`clara-redesign` only)

Tauri 2 frontend with a thin Rust bridge in `clara/`; the AutoIt engine keeps
owning patching, downloads, installers, migration and state. See
`clara/README.md` and `docs/UI_REDESIGN_PLAN.md` on that branch.

- Screens: Home, Install, Options, Pop-up fixes, Help, Log.
- Theme switcher (System / Light / Dark) stored app-side, applied before first
  paint, Tauri `set_theme`; removed engine status/meta chrome.
- Install wizard (Choose app -> Install -> Done) with numbered sub-steps,
  overall progress, success/failure panels and retry.
- Pop-up fixes detail panels with live engine status and the main actions via
  `-clara-popup`; advanced options still open the classic tool.
- Help with Wiki/guides, Source/issues, Stoat updates, Credits, and
  HTTPS-only `open_external`.
- Verified: `node --check clara/ui/app.js`, `cargo build` (debug), headless
  Chrome previews (light/dark, screens/states), engine status and non-admin
  rejection on the no-admin clitest, hidden-window build, no-splash scan.
  Not verified: real system-changing actions on the host and a native Tauri
  window runtime check.

## Artifacts and verification

Local v4.2.2.4 artifacts (untracked release binaries):

- `GenP-Auto/GenP-Auto.exe`: 72,190,544 bytes, SHA-256
  `6E6020106FAA898D70DE2F67981E11E36746BC20C253132E34DD56D95CE1E35E`
  (file/product version 4.2.2.4, x64, admin manifest, valid self-hash).
- `GenP-Auto-v4.2.2.4.zip`: 71,609,297 bytes, SHA-256
  `49087E310425B3E558C6305EE376E7A2775351A75FB7603EBE38AF65E41B4D87`
  (3 entries: `GenP-Auto.exe`, `config.ini`, `README.md`; `testzip() = None`).

Checks on the v4.2.2.4 tree: `run_fast_checks.ps1 -RebuildTestExe
-BuildSourceExe` 11/11; `test_ui_clickthrough.py` PASS; AE profile harness
28/28; `verify_source_config.py` PASS; `verify_cc6111.py` PASS;
`verify_matrix.py` exit 0; manifest/migration tests 0 failures.

Checks on `main`: `run_fast_checks.ps1` 7 PASS / 3 SKIP (CC fixtures and the
ignored manifest snapshot are absent); migration fixture/extra tests 0
failures; Au3Check clean. A real headless scan on the host found 27 files
across After Effects 2026/2027, Media Encoder 2027 and CC/Common Files:
5 already patched, 22 need patching (no headless patch run; it would change
the operator's live installs). Pop-up CLI checked for `status` and the
admin-required result; a temporary build created the main window hidden;
`-clara-scan` ran without the splash.

E2E: the v4.2.2.3 automatic-patch chain passed in a clean Windows Sandbox
(auto-close dialog, no tab switch, AfterFXLib patched, 1 patched / 5 unpatched).
No fresh multi-GB E2E was run with the v4.2.2.4 build. Evidence and teammate
summaries: `docs/evidence/` (durable), `work/e2e-results/`,
`work/profile-research/`, `work/cc6111-live/`, `work/fallback-service/`,
`work/ci-automation/` (working, untracked), plus `docs/VERIFICATION.md`
section 14.

## What remains (not verified / possible next work)

1. **Integrate and push branches.** `main` is 8 commits ahead of
   `origin/main`; `clara-redesign` is local only. Reconcile the duplicated
   engine commits, then decide whether to merge `clara-redesign` into `main`
   (or vice versa).
2. **Publish v4.2.2.4 (when the operator approves).** Tag `v4.2.2.4`, create
   the GitHub release with `GenP-Auto-v4.2.2.4.zip` + `GenP-Auto/GenP-Auto.exe`,
   move/keep the `installer-set.zip` asset on a long-lived release, and update
   the README download links.
3. **Creative Cloud 6.11.1.1.9 live install/launch is blocked** at Adobe's
   installer sign-in; no credential-free/offline path was found. Profiles are
   implemented and binary-verified. A two-phase harness for a host/VM with
   CC 6.11.1.1.9 already installed is under `work/cc6111-live/live2/`; the
   legacy 4.9.0.515 fallback is binary-verified only.
4. **Fresh v4.2.2.4 E2E.** The v4.2.2.4 build itself (with the five new AE
   profiles and the new UI) was not run end to end; the v4.2.2.3 run patched
   only `AfterFXLib.dll` and left five support files unpatched, the gap
   v4.2.2.4 closes.
5. **Other apps with a real install.** Only After Effects 27.0.1 was installed
   end to end; the manifest-driven completion is app-agnostic.
6. **Manual fallback in a real elevated run.** The button and the shared
   preparation call work in code, but the button and the failure-path button
   were not clicked in an elevated run.
7. **Code signing.** The release is unsigned; SmartScreen behavior is not
   assessed.
8. **Free-space failure branch.** Implemented and source-reviewed; not
   exercised by filling a real disk.
9. **UI follow-ups.** Real host pop-up actions were not executed; advanced
   pop-up options open the classic tool; the Rust engine port and bundling the
   engine as a sidecar are future work (see `docs/UI_REDESIGN_PLAN.md`).

## Versioning notes

- Current version: `4.2.2.4` (unpublished beta). Last published stable:
  `4.2.2.3`.
- Publish checklist: commit, tag `v4.2.2.4`, upload ZIP + EXE, keep/move the
  `installer-set.zip` asset, update README links and release notes.
- Version bumps must update `g_Version` in the source, `[Info] ConfigVer` in
  both source and release config, `$g_aExpectedCounts`,
  `verify_source_config.py`, the source `ConfigVer`, release README, release
  notes, docs and checksums. `build_compile.ps1` / `package_release.py` read
  the version from `g_Version`.
- The source tree and files keep the historical
  `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3` / `GenP-adobeApps.au3` names.

## Critical traps

Full lists: `docs/BUILD.md` (build/environment traps), `docs/DOWNLOADER.md`
(OVD/installer mechanics), `docs/UI_REDESIGN_PLAN.md`, `clara/README.md`,
`docs/VERIFICATION.md` (evidence and limits).

- AutoIt `FileOpen` under `%TEMP%` can fail in this harness; keep test builds
  and temp work under `work/`. The runner redirects
  `TEMP`/`TMP`/`LOCALAPPDATA`/`APPDATA` to `work/ci-automation/tmp/env`.
- Test EXEs need the `GENP_SELFHASH_01` trailer (the runner appends it); the
  v4.2.2.4 source removed the popup and title override, do not reintroduce
  them.
- `config.ini` must be UTF-8 **without BOM**.
- Build with direct `Aut2Exe_x64` via `build_compile.ps1`; do not use
  AutoIt3Wrapper. Test builds drop `#RequireAdmin`; keep `GenP-adobeApps.au3`
  beside the main `.au3`.
- Windows Sandbox: one active sandbox at a time; end runs with
  `shutdown /s /t 10 /f`; do not force-kill VMM processes. The E2E driver must
  be copied to a local writable folder (a mapped read-only folder breaks it).
- Headless/CLI modes must stay hidden: no UI, popup, splash or task dialog;
  classic window opened from the redesign uses `-nosplash`.
- `GUICtrlCreateLabel` adds `SS_NOTIFY` and creates a hit-test trap; keep
  `_UiFixStaticHitTesting()` and leave `SS_NOTIFY` only on the header links.
- Root `config.ini` and `patch_states.ini` deletions are pre-existing local
  state (the operator's CC setup uses them); do not stage or restore them.
- Release binaries, ZIPs and multi-GB installer sets are untracked; do not
  commit build outputs.

## Build and verify commands

From the workspace root:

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

# source/config and pattern checks
python analysis\verify_source_config.py
python analysis\verify_cc6111.py
python analysis\verify_matrix.py

# rebuild the final release EXE
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_compile.ps1 `
  -SourceDir F:\Projekte\Apps\AfterEffectsTry\work\GenP-v4.2.2-UI `
  -SourceFile GenP-v4.2.2.au3 -OutFile GenP-Auto.exe -WithMetadata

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
`GenP-Auto/README.md`, rebuild the ZIP with `python analysis\package_release.py`,
and refresh hashes in docs/release notes. The GitHub release can be created
with the Python `urllib` pattern used for v4.2.2.2 (token from
`git credential fill`, account `leg1tfx`; `gh` was not logged in here).

## Documentation map

- `README.md` - user/visitor entry point; `GenP-Auto/README.md` - quick start
  shipped in the ZIP.
- `docs/RELEASE_NOTES_v4.2.2.4.md` - current (unpublished) release notes;
  `docs/RELEASE_NOTES_v4.2.2.3.md` - published notes.
- `docs/BUILD.md` - toolchain, build procedure, traps, release build status.
- `docs/UI.md` - classic UI, Downloads tab, click-through/preview workflow.
- `docs/DOWNLOADER.md` - OVD mechanics, application-data/installer completion,
  migration rules.
- `docs/COMPATIBILITY.md` - Creative Cloud pattern evidence.
- `docs/VERIFICATION.md` - full evidence, tests, limits (section 13 for
  v4.2.2.3, section 14 for v4.2.2.4).
- `docs/SESSION_LOG.md` - chronological work log.
- `docs/WORKSPACE_MAP.md` - file/directory inventory.
- `docs/evidence/` - generated evidence; `docs/UI_REDESIGN_PLAN.md` - redesign
  plan (on `clara-redesign`).
- `.github/workflows/verify.yml`, `analysis/run_fast_checks.ps1` - CI/local
  verification.
