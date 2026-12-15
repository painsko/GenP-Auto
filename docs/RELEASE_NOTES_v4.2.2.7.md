Well Well Well, I updated the UI to be cleaner and intuitive for u guys. Thank me later or just call me Masterdebater and enjoy the update!!!!!

# GenP-Auto v4.2.2.7

Stable release, 2026-12-15. **GenP-Auto is now distributed as a Windows
installer**, and the redesigned Tauri 2 window is the default UI.

**Repository:** https://github.com/painsko/GenP-Auto
The project now lives under Pyno's new GitHub account. Links, issue/release
links and credits in the app use `painsko`; existing settings and themes carry
over.

## Highlights

### Windows installer

- `GenP-Auto-Setup-v4.2.2.7.exe` is the release download; no ZIP is needed.
- Installs per-user to `%LOCALAPPDATA%\Programs\GenP-Auto` (changeable in the
  wizard). The installer itself needs no administrator rights; the app still
  requests administrator rights when it starts.
- Shows the terms and conditions (AGB) on the license page and a separate
  Credits page, in German or English.
- Installs `README.md`, `AGB.txt` and `CREDITS.txt` under `docs\`, creates a
  Start Menu group, an optional desktop shortcut and a registered uninstaller.
- The finish-page **Launch GenP-Auto** entry uses `ShellExecute` with the
  `runas` verb, so Windows shows the normal UAC prompt.
- **Settings survive updates:** before an upgrade the existing `config.ini` is
  backed up; after installing, the saved `[Options]` values and the
  `[Custom_Default]` / `[Custom_WinTrust]` paths are merged into the new
  `config.ini`. The UI theme is stored in the app's WebView settings, and
  separate files such as `patch_states.ini` and custom hosts lists are kept.
- The installer and EXEs are unsigned; a SmartScreen warning is expected.

### UI and engine

- **Home:** app cards keep their Adobe app icons and use a circular, animated
  selection checkmark. Clicking the card also toggles selection; **Select all**
  / **Clear selection** toggles all patchable apps. **Patch selected** patches
  only the chosen apps; **Patch all** remains available.
- **Loading states:** labelled spinners, skeleton placeholders and animated
  loading-to-loaded transitions across Home, Install, Options, Log and
  Pop-up fixes.
- **Pop-up fixes:** the in-app panels now expose the full set of controls:
  hosts editing, schedules and list URL; WinTrust per-app trust/untrust, trust
  path and registry keys; proxy targeting and log; firewall per-app rules plus
  the Windows Firewall shortcut; and AGS remove/dummy/restore.
- **Update check:** the new UI checks GitHub at startup (when **Check for
  updates at startup** is enabled) and through **Check for updates** on Help.
  A newer release appears in an **Update available** banner with **View
  release** and **Dismiss**.
- **Help:** now links the Wiki/guides, the new repository (Source/issues) and
  Releases. The old Stoat updates link has been removed.
- **Engine fixes:** headless admin-gated actions no longer abort in
  hosts/firewall/AGS/WinTrust flows, and the Windows reboot prompt and DNS
  cache prompt no longer block headless actions. This fixes the hosts update
  failure in the new UI. New popup actions and a line-based args file give the
  UI the same controls as the classic window.
- All v4.2.2.6 features remain: the Tauri 2 UI, full-scope automatic patching,
  automatic continuation after a manual installer run, After Effects 27
  migration, headless `-clara-*` engine CLI, Adobe Downloads cleanup and
  free-space check, verified After Effects 27.0.1.10 and Creative Cloud
  6.11.1.1.9 profiles, safer AdobeUpdateService handling and embedded icon.

## Verification

- `run_fast_checks.ps1 -Strict -RebuildTestExe`: **10 passed, 0 failed,
  0 skipped**; `Au3Check`, `verify_source_config.py`, `verify_cc6111.py`,
  `verify_matrix.py`, `check_doc_links.py`, the manifest parse test and the
  migration tests passed.
- `node --check` for the UI; `cargo build --release` for the Tauri UI;
  Inno Setup 7.1.1 installer compile succeeded.
- Headless Chrome demo checks: Adobe app icons and the circular checkmark,
  loading transitions, update banner from startup and Help (simulated newer
  release), dismiss/re-show, no Stoat link, new repository links and no JS
  exceptions.
- The installer's update-settings merge was tested with a separate test
  installer using the same `MergeSettings.iss` code: custom `[Options]` values
  and custom Adobe/WinTrust paths were preserved while new keys kept their
  defaults.

## Not verified / notes

- No fresh multi-GB download/install/patch E2E with v4.2.2.7.
- Live elevated system-changing actions (WinTrust, firewall, AGS, proxy,
  hosts on the real system) were not automatically exercised.
- Creative Cloud 6.11.1.1.9 live install/launch remains blocked at Adobe's
  installer sign-in; the profiles are binary-verified only.
- Other Adobe apps (Photoshop, Premiere, etc.) are fixture-tested only.
- The installer and EXEs are unsigned; Microsoft Edge WebView2 Runtime is
  needed for the new UI.

## Checksums

- `GenP-Auto-Setup-v4.2.2.7.exe`: 75,572,352 bytes, SHA-256
  `277AE2EA9824110B683A62D25FF1F875F38958D5E9205E0DEA253ED8CBA59CF4`
- `GenP-Auto.exe` (new UI, inside installer): 9,420,800 bytes, SHA-256
  `B506362ED4D6DCB15E8C2C78902E0F0BBEB7A2070E91BBE1750D2F5FEA722391`
- `GenP-Auto-engine.exe` (engine/classic window, inside installer):
  72,213,072 bytes, SHA-256
  `2E03AB1057E2C8BC4601F3437C57C4B9ED2973EBDBF302A29DFA72F21FDC900D`

## Install

Download `GenP-Auto-Setup-v4.2.2.7.exe` from the release page and run it.
The installer needs no administrator rights; accept the terms and conditions,
review the credits and follow the wizard. GenP-Auto installs per-user, creates
Start Menu entries and can start the app on the finish page. `GenP-Auto.exe`
asks for administrator rights when it starts.
