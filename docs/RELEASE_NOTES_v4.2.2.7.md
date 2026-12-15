# GenP-Auto v4.2.2.7 (NOT PUBLISHED)

Prepared release notes, 2026-12-15. **This version is not published.** An
earlier build was withdrawn from GitHub on 2026-12-15 after the installer
failed on the operator's machine with "Zugriff verweigert" while creating its
temporary folder. The installer has been reworked to a **per-user
installation** (no elevation of the installer itself) and tested non-elevated
from the Downloads folder; the current published stable release remains
v4.2.2.6. Do not publish this version without explicit operator approval.

**Planned change:** GenP-Auto is distributed as a Windows installer. The
installer bundles the new Tauri 2 UI, the AutoIt engine, the configuration
and the documentation into one setup executable.

## Highlights

### Windows installer

- `GenP-Auto-Setup-v4.2.2.7.exe` is the only release download (no ZIP needed).
- Installs per-user to `%LOCALAPPDATA%\Programs\GenP-Auto` (changeable in the
  wizard; the installer itself needs no administrator rights):
  `GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`.
- Shows the **terms and conditions (AGB)** on the license page and a separate
  **Credits** page before installation. Both are available in German and
  English; the installer selects the language at the start (German/English).
- Documentation is installed under `docs\`: `README.md`, `AGB.txt` and
  `CREDITS.txt`. The **README is no longer placed next to the EXEs**; it is
  available through the Start Menu shortcuts **README**, **AGB** and
  **Credits**.
- Creates a Start Menu group (GenP-Auto, README, AGB, Credits, Uninstall), an
  optional desktop shortcut, a registered uninstaller and can start GenP-Auto
  after installation. The finish-page **Launch GenP-Auto** entry uses
  `ShellExecute` with the `runas` verb, so Windows shows the normal UAC
  prompt instead of an "requires elevation" error.
- Before an upgrade overwrites `config.ini`, the existing file is copied to
  `config.ini.bak` in the installation folder.
- The installer and the EXEs are unsigned (SmartScreen warning is expected).

### UI and engine

- The **Tauri 2 UI is the default window** (Home, Install, Options, Pop-up
  fixes, Help, Log) and `GenP-Auto-engine.exe` is the AutoIt engine plus the
  classic full window (**Open full window**).
- Home app cards now show the matching Adobe app icon (Ae, Ps, Pr, Me, Ai,
  Id, Au, Lr, Cc, ...) and a selection checkbox. Apps can be patched
  individually with **Patch selected**; **Select all** and the bulk **Patch
  all** option remain. The engine's `-clara-patch` mode accepts optional app
  group filters for this. Status chips no longer have a leading dot, and the
  sidebar/tool icons are fixed-box aligned.
- The new UI keeps the embedded `requireAdministrator` manifest; the engine
  keeps its own administrator manifest and self-hash trailer.
- Tauri semver version is `4.2.2+7` (numeric Windows file version 4.2.2.7);
  the engine and `config.ini` are 4.2.2.7.
- All v4.2.2.6 features remain: full-scope automatic patching, automatic
  continuation after a manual installer run, AE 27 migration additions,
  headless `-clara-*` engine CLI, update check in the classic window, Downloads
  cleanup and free-space check, AE 27.0.1.10 and CC 6.11.1.1.9 profiles,
  AdobeUpdateService handling, hardened installer-set mirrors, embedded icon
  and CI checks.

### Build tooling

- Installer script: `installer/GenP-Auto.iss` (Inno Setup 7).
- AGB and Credits texts: `installer/AGB.de.txt`, `installer/AGB.en.txt`,
  `installer/CREDITS.de.txt`, `installer/CREDITS.en.txt`.
- `analysis/build_installer.ps1` compiles the installer (reads the version
  from the engine source and verifies it against the installer script).
- `analysis/build_release.ps1` now builds engine + UI + installer; pass
  `-PortableZip` to additionally create the optional portable ZIP with
  `analysis/package_release.py`.

## Verification in this build

Full commands, outputs and hashes: [docs/VERIFICATION.md](VERIFICATION.md)
section 17 and `docs/evidence/release-v4.2.2.7-2026-12-15.txt`.

- `run_fast_checks.ps1 -Strict -RebuildTestExe -BuildSourceExe`: **11 passed,
  0 failed, 0 skipped**; `test_ui_clickthrough.py` PASS; `Au3Check` exit 0;
  `verify_source_config.py` PASS (source and config 4.2.2.7);
  `check_doc_links.py` no missing links.
- `node --check clara/ui/app.js` exit 0; `cargo build --release` succeeds.
- Installer compiled successfully with Inno Setup 7.1.1; FileVersion/Product
  Version 4.2.2.7.
- Finish-page launch entry uses `shellexec` + `Verb: "runas"` +
  `runascurrentuser` (compiled; the checkbox itself requires a UAC prompt and
  was not clicked in the automated test).
- Selective engine patch filter tested with the no-admin test build (0 files
  for an unmatched filter; exactly one already-patched Media Encoder file for
  that group). Headless Edge previews verified Home dark/light, app icons,
  single selection, Select all and the patch-selected merge.
- Silent installer test (non-elevated, German UI, installer copied to the
  Downloads folder, default per-user path): install exit 0; files installed
  to `%LOCALAPPDATA%\Programs\GenP-Auto` with `docs\README.md`, `docs\AGB.txt`
  and `docs\CREDITS.txt`; per-user Start Menu shortcuts (GenP-Auto, README,
  AGB, Credits, Uninstall) created; uninstall exit 0 and the Start Menu group
  removed. The earlier "Zugriff verweigert" report came from running the
  unsigned installer directly inside the DSH workspace folder
  `F:\Projekte\Apps\AfterEffectsTry`, where unsigned executables are not
  allowed to write to `%TEMP%` in this environment; copying it to Downloads
  and running it there works. The uninstaller intentionally leaves
  user-created files such as `config.ini.bak` and Adobe downloads.
- The elevated release UI smoke test from v4.2.2.6 (launch, engine discovery,
  headless scan) applies unchanged; the UI code differs only in the version
  string.

## Not verified / notes

- No fresh multi-GB download/install/patch E2E with v4.2.2.7; the v4.2.2.3
  automatic-chain E2E remains the last full run.
- The installer wizard pages were compiled and the silent install/uninstall
  path was exercised; AGB and Credits pages were not clicked through
  interactively in this session.
- Patch, install, options, pop-up-fix and classic-window buttons were not
  clicked on the final elevated build against live Adobe files.
- The Home per-app selection and **Patch selected** / **Patch all** buttons
  were exercised in the demo preview and with engine CLI filter tests, not
  yet clicked in the elevated release UI against live Adobe files.
- Creative Cloud 6.11.1.1.9 live install/launch remains blocked at Adobe's
  installer sign-in; the profiles are binary-verified only.
- Other Adobe apps (Photoshop, Premiere, etc.) are fixture-tested only.
- The installer and EXEs are unsigned; Microsoft Edge WebView2 Runtime is
  needed for the new UI. The in-app update check remains in the classic full
  window.

## Checksums

- `GenP-Auto-Setup-v4.2.2.7.exe`: 75,557,961 bytes, SHA-256
  `3F14D6DC4A5E3464141226420FA98E68D54FD009C8CD62B4AEAC1715B84F6843`
- `GenP-Auto.exe` (new UI, inside installer): 9,315,328 bytes, SHA-256
  `8ECA41A15BB776A35E5A1AB298FC088708F845536BDE0193F4D12322381BB76E`
- `GenP-Auto-engine.exe` (engine/classic window, inside installer):
  72,206,928 bytes, SHA-256
  `834C1BE3E2884A906801ACD95E1E343227A07B791BD0B3EE957F72491F41B11D`

## Install

Copy `GenP-Auto-Setup-v4.2.2.7.exe` to a normal writeable folder such as
`Downloads` (do not run it from inside the project workspace) and start it.
The installer needs no administrator rights: accept the terms and conditions,
review the credits and follow the installer. It installs the
application into `%LOCALAPPDATA%\Programs\GenP-Auto`, creates Start Menu
entries and starts GenP-Auto when requested. The installer runs without
administrator rights; GenP-Auto.exe asks for administrator rights when it
starts.
