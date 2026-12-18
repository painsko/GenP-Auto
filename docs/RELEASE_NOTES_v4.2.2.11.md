# GenP-Auto v4.2.2.11

Maintenance release, 2026-12-18. It includes the work completed since
v4.2.2.10: the zh-CN Tauri UI, the issue #6 Creative Cloud override fix, the
bundled uninstaller cleanup, and a **minimal workaround for the After Effects
27 "Adobe Genuine Service Alert"**. Version 4.2.2.11 is a normal four-part
release.

## After Effects 27 Genuine alert: minimal workaround

**This is a minimal workaround until a complete fix is available, not a
permanent removal of the alert.**

After Effects 2027 (27.0.1.10) can show an `Adobe Genuine Service Alert` window
after it has been patched. The window is an Adobe WebView2 dialog hosted by
After Effects itself; it is not a separate Genuine Service process. It
disables the After Effects main window until it is dismissed. Blocking the
licensing endpoints alone did not stop it because After Effects reopened the
same cached alert URL and token.

What v4.2.2.11 changes:

- **Complete Genuine host pair.** `Update hosts` now always adds
  `0.0.0.0 genuine.adobe.com` and `0.0.0.0 prod.adobegenuine.com` when the
  remote telemetry list omits them, and flushes the Windows DNS cache. The
  same fallback is applied by the scheduled hosts writer.
- **After Effects alert guard.** The Hosts `Update hosts` action installs and
  starts a hidden, single-instance PowerShell guard
  (`%LOCALAPPDATA%\GenP-Auto\AeGenuineGuard.ps1`). Every 600 ms it finds the
  visible `DesktopApp` window owned by `AfterFX` whose child is titled
  `Adobe Genuine Service Alert`, hides that window, and re-enables the After
  Effects main window.
- **Use it:** In GenP-Auto open **Pop-up fixes -> Hosts -> View fix -> Update
  hosts** once after installing this release. The guard then watches for the
  rest of the Windows session. The Hosts update action does not create a
  logon task: after a reboot or sign-out, click **Update hosts** once again
  to restart the guard.
- **Verified live:** With the guard running, AE 27.0.1.10 was restarted at
  23:20:31. Its alert WebView opened at 23:23:32; the watchdog hid the alert
  window and left the After Effects main window enabled and usable.
- **Limit:** The guard does not patch After Effects and does not remove the
  alert from Adobe's binaries. It keeps the alert out of the way until the
  trigger inside After Effects is fully understood. A future AE update may
  change the window and require an updated guard. The underlying investigation
  continues.

## Other changes in this release

### Simplified Chinese Tauri UI

- The Tauri main UI now ships a complete Simplified Chinese (`zh-CN`)
  dictionary for every screen, with English fallback, placeholder and
  dictionary-parity tests, and a display-language selector in Options.
- The language follows the Windows UI language by default. `?lang=en` or
  `?lang=zh-CN` previews a language without changing the setting. Engine log
  text and the classic window stay English in this release.

### GitHub issue #6: Creative Cloud 6.11.1.1.9 override fix

- The OS-override gate now uses the reviewed Creative Cloud native profile,
  so HDPIM 6.11.1.6 in the CC 6.11.1.1.9 package is allowed to apply
  `PimOSRange611` and patches to the verified output hash.
- UXP failures now name the specific rejected or failed step. Exact-build
  mismatches include 12-character expected and actual SHA-256 prefixes.
- The real CC 6.11.1.1.9 HDPIM fixture patches to its verified output and
  preserves its verified original backup.

### Bundled uninstaller cleanup

- The installer registers the generated uninstaller under Windows
  **Installed apps** and adds **Uninstall GenP-Auto** to the Start Menu group.
- An interactive uninstall asks whether to also remove GenP-Auto downloads,
  logs, state files and per-user cache. **No** is the default.
- Silent uninstall keeps data; `/PURGEDATA` removes only known GenP-Auto data.
  A custom install folder is never recursively deleted, so unrelated files
  survive.
- The installer includes the cleanup prompt in German and English.

### Other

- CI hardening, pinned GitHub Actions versions, release checksum tooling and
  the static GitHub Pages landing page are included from main.
- Documentation and verification records cover the new uninstaller prompt,
  the AE guard, localization and the issue #6 fixture results.

## Version 4.2.2.11

- `g_Version`, both `config.ini` files, the installer metadata and the engine
  report `4.2.2.11`.
- Tauri config uses `4.2.2+11` (numeric Windows FileVersion `4.2.2.11`).
- The archive is a normal ZIP containing the UI, engine, `config.ini`,
  `README.md` and the `Topaz/` assets at its root.

## Verification

- `analysis\run_fast_checks.ps1 -Strict -RebuildTestExe -BuildSourceExe`:
  **21 passed, 0 failed, 0 skipped** (62.8 s); source/config 4.2.2.11;
  Au3Check exit 0; documentation link check 34 files, no missing links;
  rebuilt test EXE 72,242,768 bytes and source EXE 72,242,768 bytes (PE x64,
  `requireAdministrator`, self-hash OK, version 4.2.2.11).
- Release build: engine 72,242,768 bytes (SHA-256 above), Tauri UI 9,591,296
  bytes (SHA-256 above), Inno Setup 7.1.1 compiled the installer in 9.734 s,
  and the portable ZIP passed `testzip` with 11 entries. `release_checksums.py
  --check` confirms `SHA256SUMS.txt` against both packages.
- Live watchdog test: AE 27.0.1.10 started at 23:20:31. At 23:23:32 a fresh
  alert WebView opened; at 23:24:24 its `DesktopApp` host was hidden while
  AE's main window was visible and enabled. It was still hidden/enabled at
  23:24:50 and 23:26:36. The hidden child was titled `Adobe Genuine Service
  Alert`. This used the same guard script that the engine embeds and installs.
- Regression coverage: hosts required-domains and DNS-flush tests (7 AutoIt
  cases), guard wiring checks, issue #6/UXP status tests, CC 6.11.1.1.9
  fixture, Topaz patch/download tests, UI/status/i18n tests, installer
  cleanup contract and fixture flows, manifest and migration tests, plus the
  rebuilt full-engine Topaz CLI and download-action checks.
- Not re-run for this release: a fresh multi-GB Adobe download/install/patch
  E2E, the full interactive elevated UI click-through, interactive
  install/uninstall prompt clicks, and a new install of this exact installer
  followed by a Hosts click that deploys the guard from `%LOCALAPPDATA%`.
  The live guard catch used the identical script started from the repo path;
  installer deployment is covered by the compiled resource and static test.
- Known open items: GitHub issue #6 reporter confirmation; the After Effects
  Genuine alert is only worked around and still needs a complete fix.

## Downloads and checksums

- `GenP-Auto-Setup-v4.2.2.11.exe`: 75,659,442 bytes, SHA-256
  `B4E1D2006D89FC3B57ED52EE9C146158171ED6972F554262EA7426BCC30842D3`
- `GenP-Auto-v4.2.2.11.zip`: 74,758,110 bytes, SHA-256
  `0C7C5F2022F332FC5488C1BCD9308BEB2BE2AE3BD2DEF6CF0BD13740C4566982`
- `SHA256SUMS.txt` on the release page contains the same two SHA-256 values.
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,591,296 bytes,
  SHA-256 `D175A71AAB006160BE7521F0CCA7416F8F42A9858B9BA55C6F829DB24FCCEDEE`; FileVersion string `4.2.2+11`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,242,768 bytes, SHA-256 `D925A061A953A6C9B40EE3962F5436B45A2972D5D953929F628B69AD4070A95F`; FileVersion
  `4.2.2.11`, valid self-hash trailer and `requireAdministrator` manifest.

## Install

Download `GenP-Auto-Setup-v4.2.2.11.exe` and run it. The wizard needs no
administrator rights and installs per user under
`%LOCALAPPDATA%\Programs\GenP-Auto`. `GenP-Auto.exe` itself requests
administrator rights when it starts because patching and installing Adobe
apps need them.

Prefer a portable copy? Download `GenP-Auto-v4.2.2.11.zip`, extract it to a
normal writable folder and start `GenP-Auto.exe` as administrator. Keep
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\` and
`README.md` together.
