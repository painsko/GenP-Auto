# GenP-Auto v4.2.2.4

Beta-branch build for the selected v4.2.2.3 follow-up work. The `beta` branch
is not published yet; the last published stable release is v4.2.2.3.

## Highlights

- **Real update check.** The header has a fourth link, **Check updates**. At
  startup a hidden self-helper queries GitHub's latest release; if a newer
  version exists the link becomes `Update available: <tag>` and opens the
  release page. Clicking **Check updates** runs the check synchronously and
  reports up to date / update available / error. `[Options]
  CheckForUpdates=1` enables the startup check.
- **Adobe Downloads cleanup.** The Downloads tab has **Clean up downloads**,
  which reports how much disk space `Adobe Downloads` uses and removes only
  downloaded `Install_*` installer sources after confirmation. The
  `_installer` framework cache is kept. The Options tab adds **Delete
  installer sources after a successful install** (off by default). Before a
  download starts, GenP-Auto checks free disk space against the planned size
  (minus an existing partial workspace + a 300 MB reserve) and stops early
  with a clear message if the drive is too full.
- **After Effects 27.0.1.10 support-file profiles.** The five files that were
  previously left as "unverified newer build" now have verified exact-build
  profiles: `dvaappsupport.dll`, `SweetPeaSupport.dll`, `RuntimeInstaller.dll`
  (packed and unpacked states) and the UXP `5.js` / `desktop.js` scripts. This
  needed a small source extension (optional packed-original ExactBuilds field,
  app-version token for non-versioned UXP files, exact UXP output check).
- **Real Creative Cloud 6.11.1.1.9 profiles (correction included).** The
  package earlier documented as "CC 6.11.1" (`ACCCx4_9_0_515.zip`) is actually
  a 2019 legacy 4.9.0.515 build. v4.2.2.4 adds exact profiles for the real
  2026-12-08 CC 6.11.1.1.9 package: `ContainerBL.dll` and `HDPIM.dll`
  6.11.1.6 (plus AppsPanelBL 6.11.0.479 via the existing 6.11.0 profile). The
  4.9.0.515 fallback remains available and is now labelled legacy.
- **Safer AdobeUpdateService handling.** `_ReloadAdobeNow` checks that the
  service's registered executable exists and the service is not disabled before
  trying to start it, then logs a clear informational message instead of the
  misleading `exit 2` warning on machines where Adobe removed the binary.
- **Installer-set mirrors hardened.** The dead IPFS mirror was removed; the
  remaining third-party mirror is pinned to a verified commit; the PowerShell
  download uses a 600-second timeout. The archive SHA-256 check remains the
  content authority.
- **CI verification automation.** `.github/workflows/verify.yml` and
  `analysis/run_fast_checks.ps1` run Au3Check, source/config checks, doc-link
  checks, fixture tests and a source EXE build/validation on pushes/PRs and
  locally.
- **Test portability.** The manifest and migration tests now resolve the
  repository root relative to their own location; the runner no longer needs
  the legacy `F:\...` shim.
- **Legacy "System Notice" popup removed.** The startup self-hash warning
  ("You did not obtain this version from official sources..." / the
  "GenP v4.1.0 - Not Official SSource..." window title) is gone. The
  `GENP_SELFHASH_01` trailer is still checked silently and validated by the
  build tooling; the test-EXE build now also appends and verifies it.
- **Embedded icon.** The Skull icon is compiled into `GenP-Auto.exe`; the
  release ZIP now contains only `GenP-Auto.exe`, `config.ini` and `README.md`.

## Verification in this build

Full commands, outputs, E2E evidence and hashes are in
[docs/VERIFICATION.md](VERIFICATION.md) section 14. Summary:

- `Au3Check` exit 0; `verify_source_config.py` PASS
  (84 targets / 2 runtime installers / 36 firewall entries / 1 default pattern
  / 91 custom patterns / 16 exact builds / 241 patches); `verify_cc6111.py`
  PASS; `verify_matrix.py` exit 0; manifest and migration fixture tests
  `FAILURES: 0`; `check_doc_links.py` reports no missing links.
- `test_ui_clickthrough.py` PASS on the rebuilt no-admin test build (four
  header links are the only `SS_NOTIFY` labels; real mouse click opens the app
  dropdown; app selection changes; version list fills from Adobe's manifest).
- Update check exercised live against GitHub (CLI helper wrote
  `status=ok/tag=v4.2.2.3/url=...`), the manual **Check updates** link opened
  the "up to date" dialog, and an older-version test build changed its link to
  `Update available: v4.2.2.3`.
- Cleanup exercised with a 3 MB fake `Install_*` workspace: confirmation showed
  the sizes, the workspace was removed, `_installer` was kept and the result
  dialog reported one set / 3 MB freed.
- AE 27.0.1.10 profiles: independent verifier 143/143 and 138/138 checks;
  integrated production-function AutoIt harness 28/28 assertions; all five host
  files recognized as exact profiles with `Unpatched` status and empty startup
  block, patched copies match the derived hashes, RuntimeInstaller
  packed→unpacked→patched works, and tampered UXP input/output is rejected.
- Installer-set URLs: primary and pinned mirror verified by size/SHA-256; IPFS
  mirror dead and removed. AdobeUpdateService: root cause (missing executable)
  confirmed; the parsing/state fix passed 19 harness checks.
- Creative Cloud: `verify_cc6111.py` now checks the real 6.11.1.1.9 binaries
  (original/patched hashes and hit counts) and passes; the 2019 package is
  documented as the legacy fallback.
- The clean-sandbox v4.2.2.3 E2E of the automatic flow **PASSED**: the
  completion dialog closed by itself (no Close click), the patch was already
  running 1.69 s later, and the Downloads tab stayed selected. It patched
  `AfterFXLib.dll` and reported `1 patched, 5 unpatched or unknown` — the five
  support files that v4.2.2.4 now covers. The real CC 6.11.1.1.9 profiles are
  verified against the official binaries, but the live CC install/patch/launch
  test is **blocked** at Adobe's installer sign-in (no credential-free path);
  see VERIFICATION.md section 14 and `work/cc6111-live/SUMMARY.md`.

## Not verified / notes

- Not published; the installer framework asset is still tied to the v4.2.2.1
  release and should be moved to the new release when it is published.
- Other Adobe apps (Photoshop, Premiere, etc.) are not installed end to end in
  this session; their migration rules stay fixture-checked. The manual
  installer fallback and the task-dialog failure button remain unclicked in the
  final elevated flow.
- A live Creative Cloud 6.11.1.1.9 shell could not be installed in the sandbox
  because Adobe's installer requires a sign-in; the new 6.11.1.6 profiles are
  binary-verified only.
- The release EXE is unsigned (SmartScreen warning) and the update check
  contacts GitHub's public API at startup unless `CheckForUpdates=0`.
- Some Adobe updates need new patch profiles; unsupported builds stay
  unpatched and show the normal Search/Patch status.

## Install

Extract `GenP-Auto.exe`, `config.ini` and `README.md` into one
writable folder and start `GenP-Auto.exe` as administrator. Existing
`Adobe Downloads` folders and `.bak` backups can be kept.
