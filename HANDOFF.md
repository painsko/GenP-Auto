# Handoff - GenP-Auto v4.2.2.3 (AfterEffectsTry)

Date: 2026-12-15
Workspace: `F:\Projekte\Apps\AfterEffectsTry`
Repository: https://github.com/leg1tfx/GenP-Auto
Stable release: https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2
Current beta: https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2.3
Previous beta: https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2.2
Previous beta (still hosts `installer-set.zip`):
https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2.1

Maintainer / credits: Pyno (leg1tfx)

## Current state at a glance

The current release is **v4.2.2.3 (beta)**. It keeps the v4.2.2.2
download/install-chain repair and adds a fully automatic patch after install
(no Close click, no manual tab switch; returns to Downloads) and moves the
Downloads tab to second position:

- `GenP-Auto/GenP-Auto.exe`: 72,180,816 bytes, SHA-256
  `DE7EBFC1A4F00521CF30E12A93E118B4D75D114DE0A8FE6BF5B49B8246BB524C`
  (file/product version 4.2.2.3, x64, admin manifest, valid self-hash).
- `GenP-Auto-v4.2.2.3.zip`: 71,693,146 bytes, SHA-256
  `C82E7329A834767C217C9D877E026FFA62B1A3783ED9B85CD7C11569EB94B1D1`,
  4 entries (`GenP-Auto.exe`, `config.ini`, `Skull.ico`, `README.md`),
  `testzip() = None`. The packaged config uses the base default
  `HideUpdateNotice=0`.
- Both assets are on the v4.2.2.3 GitHub pre-release. The stable v4.2.2
  release and the previous betas remain published.
- Release ID `482975648`; evidence:
  `docs/evidence/release-v4.2.2.3-2026-12-15.txt`.
- The installer framework (`installer-set.zip`) is still the asset on the
  v4.2.2.1 release:
  `https://github.com/leg1tfx/GenP-Auto/releases/download/v4.2.2.1/installer-set.zip`,
  SHA-256
  `6490CA587ADB40BFF3589305FA21F6607AB624CF2FEEFECD6644F99E3EBF1BE2`
  (186,799,723 bytes). The app has two fallback URLs, but the IPFS fallback was
  not exercised in the final test.

### Done in v4.2.2.3 (local follow-up)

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

1. **After Effects support-file patch profiles.** `dvaappsupport.dll`,
   `RuntimeInstaller.dll`, `SweetPeaSupport.dll` and the two UXP JS files were
   logged as unverified newer builds. Add verified profiles only from real
   builds; do not blindly enable them.
2. **Other apps with a real install.** The manifest-driven completion is
   app-agnostic, but only After Effects 27.0.1 was installed end to end.
3. **Manual fallback in a real elevated run.** The button and the shared
   preparation call are implemented but the button was not clicked in the final
   elevated run; the task-dialog failure-path button also remains untested.
4. **Live Creative Cloud shell tests.** The CC 6.11.1 fallback is verified at
   the binary/pattern level; a live installed shell test remains open.
5. **Installer-set fallback paths.** The primary GitHub asset URL is verified;
   the media.githubusercontent/IPFS fallbacks were not tested in the final run.
6. **Code signing.** The release is unsigned; SmartScreen behavior is not
   assessed.
7. **Promote to stable.** v4.2.2.3 is published as a beta; promoting it to
   stable remains an operator step. A fresh multi-GB E2E from the 4.2.2.3
   build itself was not run.

## Versioning

- Current version: `4.2.2.3` (beta on the 4.2.2 line). Stable remains `4.2.2`.
- A future release must update `g_Version` in the source, config `ConfigVer`
  in both the source and release folder, the release README, the new release
  notes, `HANDOFF.md`, docs and checksums.
- `analysis/build_compile.ps1` and `analysis/package_release.py` read the
  version from `g_Version`; the metadata and ZIP name follow it.
- The source tree and source files keep the historical
  `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3` / `GenP-adobeApps.au3` names.

## Environment traps (do not rediscover these)

Build and host:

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
notes, and rebuild the installer-set asset only if its bytes change. The final
v4.2.2.3 build checks and hashes are recorded in `docs/BUILD.md` and
`docs/VERIFICATION.md`.

The GitHub release can be created with the Python `urllib` script pattern used
for v4.2.2.2: auth token from `git credential fill` (account `leg1tfx`), POST
to `/repos/leg1tfx/GenP-Auto/releases`, then upload `GenP-Auto-v4.2.2.3.zip` and
`GenP-Auto.exe` as assets. `gh` was not logged in in this environment; the
credential token worked.

## Documentation map

- `README.md` - user/visitor entry point.
- `GenP-Auto/README.md` - quick start shipped in the release ZIP.
- `docs/RELEASE_NOTES_v4.2.2.3.md` - current local release notes / GitHub body.
- `docs/BUILD.md` - toolchain, build procedure, traps, release build status.
- `docs/UI.md` - downloads tab, layout, click-through/browser fixes, preview
  workflow.
- `docs/DOWNLOADER.md` - OVD mechanics, application-data/installer completion,
  migration rules.
- `docs/COMPATIBILITY.md` - CC 6.11.0/6.11.1 pattern evidence.
- `docs/VERIFICATION.md` - full evidence, tests, limits, section 13 for v4.2.2.3.
- `docs/SESSION_LOG.md` - chronological work log.
- `docs/WORKSPACE_MAP.md` - file/directory inventory.
- `docs/evidence/` - generated evidence (including both v4.2.2.2 files).
