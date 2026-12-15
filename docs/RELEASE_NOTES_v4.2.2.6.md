# GenP-Auto v4.2.2.6

Stable release, 2026-12-15. **The redesigned Tauri 2 UI is now the default
window.** The release archive contains the new UI, the AutoIt engine, the
configuration and the quick-start README.

## Highlights

### New default UI

- `GenP-Auto.exe` is now the new Tauri 2 window. It starts on **Home**, scans
  your Adobe apps automatically and offers the single next action (**Patch
  now** / **Check again** / **Install an app**).
- Screens: **Home**, **Install**, **Options**, **Pop-up fixes**, **Help**,
  **Log**.
- **Install** is a wizard: choose app, version and language, then follow
  Download -> Installer data -> Install -> Migrate -> Patch -> Done with
  overall progress, clear success/failure panels, **Try again** and **Open
  full window**.
- **Options** writes the supported `config.ini` settings directly (scan,
  patching, app, update and cleanup options) and switches the window between
  System, Light and Dark.
- **Pop-up fixes** shows live engine state for Hosts, WinTrust, Proxy,
  Firewall and AGS and runs the main actions from the new window.
- **Help** has quick answers, the GenP Wiki/guides, Source/issues, Stoat
  updates and Credits; **Log** shows the latest engine activity.

### Engine and packaging

- `GenP-Auto-engine.exe` is the AutoIt engine and the classic tabbed window.
  The new UI starts it automatically for scan, patch, install, options and
  pop-up actions; the engine keeps all patching, download, installer,
  migration and state logic.
- The new UI embeds a `requireAdministrator` manifest so the engine it starts
  inherits elevation. The engine keeps its own administrator manifest and
  self-hash trailer.
- **Open full window** (sidebar or advanced cards) starts the classic window
  with `-nosplash`. The classic window keeps the in-app update check
  (**Check updates**), **Download only**, **Refresh list**, **Open folder**,
  **Run installer manually**, **Console**, **Migrate plugins && presets**,
  **Open migration log** and **Clean up downloads**.
- Release ZIP: `GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`,
  `README.md`. No installer is required; WebView2 Runtime is needed for the
  new window (normally preinstalled with Windows/Edge).
- New build tooling: `analysis/build_ui.ps1` builds the Tauri release UI into
  `GenP-Auto/GenP-Auto.exe`; `analysis/build_release.ps1` builds the engine
  and UI and packages the ZIP.
- Tauri requires a semver version, so the UI uses `4.2.2+6` (numeric Windows
  file version 4.2.2.6, FileVersion string `4.2.2+6`). The engine and
  `config.ini` are 4.2.2.6.

### Included from v4.2.2.5

Everything merged into `main` for v4.2.2.5 remains included:

- Full-scope automatic patching (configured root, `Program Files\Adobe`,
  `Common Files\Adobe` and a custom install root) and the automatic
  continuation after a manually started installer closes.
- After Effects 27 migration including `Scripts\Startup`, `Scripts\Shutdown`
  and non-built-in `Presets` folders.
- Headless engine CLI (`-clara-scan`, `-clara-patch`, `-clara-install`,
  `-clara-popup`), engine logs, classic `-tab` routing and `-nosplash`.
- In-app GitHub update check in the classic window, Adobe Downloads cleanup
  with an opt-in delete-after-install mode and a pre-download free-space check.
- Verified exact-build profiles for the five remaining After Effects
  27.0.1.10 support files, real Creative Cloud 6.11.1.1.9 profiles
  (ContainerBL/HDPIM 6.11.1.6) and the legacy 4.9.0.515 fallback.
- Safer AdobeUpdateService handling, hardened installer-set mirrors,
  embedded Skull icon, removed legacy "System Notice" popup and CI
  verification automation.

## Verification in this build

Full commands, outputs and hashes: [docs/VERIFICATION.md](VERIFICATION.md)
section 16 and `docs/evidence/release-v4.2.2.6-2026-12-15.txt`.

- `Au3Check` exit 0; `verify_source_config.py` PASS (source and config
  `4.2.2.6`, all expected counts OK); `check_doc_links.py` no missing links;
  `run_fast_checks.ps1 -Strict -RebuildTestExe -BuildSourceExe`: **11 passed,
  0 failed, 0 skipped**; `test_ui_clickthrough.py`: PASS.
- `node --check clara/ui/app.js` exit 0; `cargo build --release` for the Tauri
  UI succeeds (9,337,856 bytes).
- Release UI smoke test (elevated `GenP-Auto.exe` from the release folder,
  UAC approved): the window opens, finds `GenP-Auto-engine.exe` next to it,
  starts a headless `-clara-scan`, waits for it and receives the scan JSON
  (27 files found, 5 patched, 22 need patching). The non-admin test build
  with a no-admin test engine passed the same launch + engine discovery +
  scan path. No system-changing UI action was run.
- Artifact checks: both EXEs are PE x64 with `requireAdministrator`; the
  engine has a valid `GENP_SELFHASH_01` trailer and FileVersion/ProductVersion
  4.2.2.6; the ZIP has 4 entries and `testzip() = None`.

## Not verified / notes

- No fresh multi-GB download/install/patch E2E with the v4.2.2.6 build; the
  v4.2.2.3 automatic-chain E2E remains the last full run.
- The new UI was smoke-tested through launch + engine discovery + headless
  scan. Patch, install, options, pop-up-fix and classic-window buttons were
  not clicked on the final elevated build against live Adobe files.
- Creative Cloud 6.11.1.1.9 live install/launch remains blocked at Adobe's
  installer sign-in; the profiles are binary-verified only.
- Other Adobe apps (Photoshop, Premiere, etc.) are fixture-tested only.
- The release EXEs are unsigned (SmartScreen warning). The new UI needs
  Microsoft Edge WebView2 Runtime (normally preinstalled).
- The update check lives in the classic full window; the new window links to
  the Releases page from Help.
- Some Adobe updates need new patch profiles; unsupported builds stay
  unpatched and show the normal statuses.

## Checksums

- `GenP-Auto.exe` (new UI): 9,337,856 bytes, SHA-256
  `C3476823F6D9A5A43F177FF066D5AF3B8A63B0CF457AA74A0A309642188EB634`
- `GenP-Auto-engine.exe` (engine / classic window): 72,206,928 bytes, SHA-256
  `7DE59F22C1390AE7C777426F50158E43848507E8905747619599E72DFE795B29`
- `GenP-Auto-v4.2.2.6.zip`: 74,604,941 bytes, SHA-256
  `3B48418AD7461E3764F12FBFE7E60B3F7E555663FAD8550DE4DC266C487CC97A`

## Install

Extract `GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini` and `README.md`
into one writable folder and start `GenP-Auto.exe` as administrator. Existing
`Adobe Downloads` folders and `.bak` backups can be kept. No installer is
required.
