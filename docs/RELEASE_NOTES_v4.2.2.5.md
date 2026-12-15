# GenP-Auto v4.2.2.5

Stable release, 2026-12-15. This release integrates all branches into `main`:
`beta` (the unpublished v4.2.2.4 candidate) and `clara-redesign` (the Tauri 2
redesign source and its engine bridge). The release archive still contains the
classic AutoIt engine: `GenP-Auto.exe`, `config.ini` and `README.md`. The
Tauri 2 frontend lives in `clara/` in the repository and is built separately.

## Highlights

### Merged work

- `main`, `beta` and `clara-redesign` are now one line of development on
  `main`; the duplicated engine cherry-picks were reconciled and the engine
  files are identical across the merged branches.
- Everything from the unpublished v4.2.2.4 candidate is included (see below).
- Everything from `main`/`clara-redesign` after v4.2.2.4 is included (see
  below), including the Tauri 2 redesign source.

### Automatic patching and install flow

- Automatic patch scans the full Adobe scope: the configured root,
  `Program Files\Adobe`, the `Common Files\Adobe` tree with FindACC, and a
  custom install root, without overwriting `$MyDefPath`.
- The manual installer is automatic after it closes: the main loop polls
  `_DlPollManualSetup()`, then migrates and prepares the automatic patch.
- After Effects 27 migration also covers `Scripts\Startup`, `Scripts\Shutdown`
  and non-built-in `Presets` top-level folders.

### Headless engine interface for the redesigned UI

- New hidden CLI modes: `-clara-scan <out.json>`, `-clara-patch <out.json>`,
  `-clara-install <sap> <version> <lang> <status.json>` and
  `-clara-popup <action> <out.json>` (status plus hosts/WinTrust/proxy/firewall/
  AGS actions). Exit code 0 = success, 2 = action needed; the JSON is
  authoritative and `<out>.log` carries phase/status/patch detail lines.
  Admin actions return `ok:false` when the engine is not elevated.
- The classic window accepts
  `-tab <main|patch|downloads|install|options|wintrust|hosts|proxy|firewall|ags|log>`
  and `-nosplash` (used by the redesign's **Open full window** action).
- Pop-up fix actions run through the engine (`-clara-popup`); the hosts
  blocklist count no longer depends on a fixed address prefix.
- Engine logs and tab routing are available for the redesigned UI.

### Tauri 2 redesign source (`clara/`)

- Windows 11 Fluent frontend: Home, Install, Options, Pop-up fixes, Help and
  Log screens; theme switcher (System / Light / Dark); install wizard with
  numbered sub-steps, overall progress, success/failure panels and retry;
  pop-up fix detail panels with live engine status and the main actions;
  Help with Wiki/guides, Source/issues, Stoat updates and Credits.
- Not part of the release ZIP. Build it from the repository with Cargo in
  `clara\src-tauri` and point it at `GenP-Auto.exe` (see `clara/README.md`).
  The Tauri shell does not embed an administrator manifest yet; run it as
  administrator (or approve the engine's UAC prompt) for write operations.

### Included from the v4.2.2.3 stable line

- **Real update check.** Header link **Check updates**, async startup check
  through the hidden `-updatecheck` helper against GitHub releases,
  update-available link/colour, manual check dialog and
  `[Options] CheckForUpdates=1`.
- **Adobe Downloads cleanup.** **Clean up downloads** reports used space and
  removes only `Install_*` installer sources, keeping the `_installer` cache.
  Options adds **Delete installer sources after a successful install**
  (`DeleteSourcesAfterInstall=0` default). A pre-download free-space check
  stops early with a clear message.
- **After Effects 27.0.1.10 support-file profiles** for `dvaappsupport.dll`,
  `SweetPeaSupport.dll`, `RuntimeInstaller.dll` (packed and unpacked) and the
  UXP `5.js` / `desktop.js` scripts (84 targets / 2 runtime installers /
  36 firewall entries / 1 default pattern / 91 custom patterns / 16 exact
  builds / 241 patches).
- **Real Creative Cloud 6.11.1.1.9 profiles** (ContainerBL/HDPIM 6.11.1.6,
  AppsPanelBL 6.11.0.479 via the existing 6.11.0 profile); the 2019 4.9.0.515
  package remains the legacy fallback.
- **Safer AdobeUpdateService handling** (registered executable, start type,
  SCM state; missing binary is informational, no `exit 2` warning).
- **Installer-set mirrors hardened:** dead IPFS mirror removed, media mirror
  pinned to a verified commit, PowerShell download timeout 600 s; archive
  SHA-256 remains the authority. The primary `installer-set.zip` asset stays
  on the v4.2.2.1 release.
- **CI verification automation:** `.github/workflows/verify.yml` and
  `analysis/run_fast_checks.ps1`; tests use repo-relative roots and the runner
  redirects child temp into the workspace.
- **Embedded icon and slim release folder:** the Skull icon is compiled into
  `GenP-Auto.exe`; the ZIP contains only `GenP-Auto.exe`, `config.ini` and
  `README.md`.
- **Legacy "System Notice" popup removed.** The `GENP_SELFHASH_01` trailer is
  still verified silently; the normal GenP-Auto window title is always used.

## Verification in this build

Full commands, outputs and hashes are in [docs/VERIFICATION.md](VERIFICATION.md)
section 15 and `docs/evidence/release-v4.2.2.5-2026-12-15.txt`.

- `Au3Check` exit 0; `verify_source_config.py` PASS (source and config
  `4.2.2.5`, all expected counts OK); `check_doc_links.py`: no missing links;
  `verify_cc6111.py` PASS; `verify_matrix.py` exit 0; manifest parse and
  migration fixture tests `FAILURES: 0`.
- `analysis/run_fast_checks.ps1 -Strict`: **9 passed, 0 failed, 0 skipped**
  (after rebuilding the test EXE and the source EXE).
- `test_ui_clickthrough.py`: PASS (four header links, real click opens the app
  dropdown, selection changes, version list fills from Adobe's manifest).
- `node --check clara/ui/app.js` exit 0; `cargo check` in `clara/src-tauri`
  exit 0.
- Release EXE: 72,207,440 bytes, PE x64, `requireAdministrator`, valid
  `GENP_SELFHASH_01` trailer, FileVersion/ProductVersion 4.2.2.5; ZIP:
  71,626,509 bytes, 3 entries (`GenP-Auto.exe`, `README.md`, `config.ini`),
  `testzip() = None`.
- The v4.2.2.3 automatic-patch E2E in a clean Windows Sandbox and the AE
  27.0.1 normal-desktop run remain the last full end-to-end runs; the
  v4.2.2.4/v4.2.2.5 deltas are covered by the profile harnesses, feature
  smoke tests and the checks above.

## Not verified / notes

- No fresh multi-GB download/install/patch E2E was run with the v4.2.2.5
  build; the silent-install flow and the manual-installer automatic
  continuation were not exercised on a live Adobe install in this session
  (the latter's poll path was exercised previously on the
  `main`/`clara-redesign` work).
- Creative Cloud 6.11.1.1.9 live install/launch remains blocked at Adobe's
  installer sign-in; the profiles are binary-verified only.
- Other Adobe apps (Photoshop, Premiere, etc.) are fixture-tested only.
- The Tauri 2 shell was verified with `node --check`, `cargo check` and the
  earlier debug build/headless previews; a native Tauri window runtime check
  and real system-changing actions from the redesign were not run here. The
  shell is not bundled in this release.
- The release EXE is unsigned (SmartScreen warning) and the update check
  contacts GitHub's public API at startup unless `CheckForUpdates=0`.
- Some Adobe updates need new patch profiles; unsupported builds stay
  unpatched and show the normal Search/Patch status.

## Checksums

- `GenP-Auto.exe`: 72,207,440 bytes, SHA-256
  `49D97118D8ABC495B8B308BB4A73A8EF356FE389C93F7573E5F4D70A7FBA9598`
- `GenP-Auto-v4.2.2.5.zip`: 71,626,509 bytes, SHA-256
  `533B71235DE564C030AA74FE4C13F5204035C940A3B9A34D70E7CDD2AF31E0F8`

## Install

Extract `GenP-Auto.exe`, `config.ini` and `README.md` into one writable folder
and start `GenP-Auto.exe` as administrator. Existing `Adobe Downloads` folders
and `.bak` backups can be kept.
