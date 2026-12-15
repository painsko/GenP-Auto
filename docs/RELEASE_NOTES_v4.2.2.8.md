yoyoyooooooo, this time only a more practical release for me (the dev :) ) if u have questions or feature ideas, open a issue

# GenP-Auto v4.2.2.8

Maintenance release, 2026-12-15. No functional changes – the app behaves the
same as v4.2.2.7.

## Highlights

### Codebase modularized

- The AutoIt engine was split into 15 focused include modules under
  `work/GenP-v4.2.2-UI/includes/`; the former `GenP-adobeApps.au3` is gone.
- The Tauri frontend is split into ES modules (state, API, demo, UI, events,
  update, boot and screens) and the Rust bridge into modules under
  `ui/src-tauri/src/`.
- The UI source was renamed from its old working name `clara/` to `ui/`.
  Internal engine flags are now `-ui-scan`, `-ui-patch`, `-ui-install` and
  `-ui-popup` (replacing the old `-clara-*` names).

### Repository cleanup

- Removed old 4.2.1 leftovers (`config.ini`, `patch_states.ini` at repo root),
  generated log files, duplicate extracted binaries and one-off research/debug
  scripts.
- Build and test scripts were updated for the new module layout.

## Verification

- `run_fast_checks.ps1 -BuildTestExe -BuildSourceExe`: 11 passed, 0 failed,
  0 skipped.
- `Au3Check`, source/config check, `verify_cc6111.py`, `verify_matrix.py`,
  doc-link check, manifest parse test and migration tests passed.
- `cargo build --release` for the Tauri UI, Node syntax check for all UI
  modules, and Inno Setup installer compile succeeded.

## Notes

- GenP-Auto is still distributed as a Windows installer; functionality and
  installation behavior are unchanged from v4.2.2.7.
- The installer and EXEs are unsigned; Microsoft Edge WebView2 Runtime is
  needed for the new UI.
- No fresh multi-GB Adobe download/install/patch E2E was run for this
  maintenance release.

## Checksums

- `GenP-Auto-Setup-v4.2.2.8.exe`: 75,573,443 bytes, SHA-256 `43FEED07C1CAD48EE0CCE49C289328AD1982A393D957FAF0F4F4886259B4DADD`
- `GenP-Auto.exe` (new UI, inside installer): 9,444,864 bytes, SHA-256
  `F5BE129DB9694AAFB4F31BAE5702DE42E48DA15E0DDA02124F709384D537C4B5`
- `GenP-Auto-engine.exe` (engine/classic window, inside installer):
  72,210,000 bytes, SHA-256
  `8E2920BF3062969E3B15955AAE40BBE7CE2A8AB6D2B1CC054BE3863A278A7B4F`

## Install

Download `GenP-Auto-Setup-v4.2.2.8.exe` from the release page and run it.
The installer needs no administrator rights. GenP-Auto installs per-user,
creates Start Menu entries and can start the app on the finish page.
`GenP-Auto.exe` asks for administrator rights when it starts.
