# MUAHAHAHAHAH AFTER EFFECTS POPUP FIXED

**GenP-Auto v4.2.2.12 · 19 December 2026**

This maintenance release ships the complete fix for the After Effects 27
"Adobe Genuine Service Alert". It builds on v4.2.2.11 with no other product
changes.

## After Effects 27 Genuine alert fixed

After Effects 2027 (27.0.1.10) can create an "Adobe Genuine Service Alert"
window after patching. The dialog is owned by After Effects itself and blocks
the main window. The previous release hid that window with a guard. v4.2.2.12
stops it from being created at all.

- The fix is an exact-build patch for `jpeg_wrapper.dll` 27.0.1.10.
- It disables the DVAPHL popup-scheduling entry while leaving the separate
  DVAPHL consent path and the existing license patches unchanged.
- Original SHA-256:
  `EBF18435BB660807055C361F1D3D5F5465C07F6C0C90A6B4DCD801C9B32CFDDA`
- Patched SHA-256:
  `C38AA954910665C5D6ED8C5A16D490525B6D608200250C7364CF48A008F7C009`
- **Update:** Install v4.2.2.12, close After Effects, start GenP-Auto as
  administrator, then scan and patch After Effects 2027. Only
  `jpeg_wrapper.dll` should be shown as Unpatched if the other After Effects
  files were already patched. Restart After Effects afterwards.

The existing hosts entries and per-session guard remain for older or different
After Effects builds. They are not needed for this verified 27.0.1.10 fix.

## Verified

- Installed After Effects 27.0.1.10 ran for 972.8 seconds (16 min 12.8 s)
  with the patched DLL loaded and no watchdog. The main window stayed visible
  and enabled. No `DesktopApp` alert window was present, and there was no
  WebView2 child or new WebView2 process.
- Patched lab copy: 900.8 seconds with no alert or WebView2 creation. An
  ExtendScript created, edited, saved and rendered a project as H.264:
  `RESULT: PASS`.
- Real GenP engine: patched an isolated test copy, changed 1 file, wrote the
  verified original as `.bak`, and produced the patched hash.
- Strict fast checks: **22 passed, 0 failed, 0 skipped** (65 s); source and
  config 4.2.2.12; Au3Check exit 0; documentation link check 36 files with no
  missing links.

## Version 4.2.2.12

- `g_Version`, both `config.ini` files, the installer metadata, Tauri config
  (`4.2.2+12`) and UI fallback report `4.2.2.12`.
- Installer and portable ZIP include the updated engine, UI, config, README
  and Topaz assets.
- Still a 64-bit Windows 10/11 build. No version or artifact from older
  releases is changed.

## Limits

- Verified for After Effects 27.0.1.10 only. Other builds need their own
  exact-hash and pattern verification.
- The five-day warning text was not tested by advancing the clock. This
  release disables the scheduler that opens the alert; it does not claim to
  reset a server-side deadline.
- The live After Effects soak used the verified installed patch and profile
  before final packaging. The v4.2.2.12 packages were not installed and
  re-soaked.
- Not re-run for this release: a fresh multi-GB Adobe download/install/patch
  run, a full interactive elevated UI click-through, interactive
  installer/uninstall prompts, and Topaz live checks.

## Downloads and checksums

- `GenP-Auto-Setup-v4.2.2.12.exe`: 75,656,947 bytes, SHA-256
  `52C95D6DB53DF0ABC7359E159705A02C9840673CD731BA977C898901A482519A`
- `GenP-Auto-v4.2.2.12.zip`: 74,758,503 bytes, SHA-256
  `99164890FAE571FC37AE76C1EA6DF89E398BF8BE699EFB2CF655A015D715080C`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `F37772D87AFC46A654F099AB1E1BBFDAA5B263342C1B877A28AF7581133EA452`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,591,296 bytes,
  SHA-256
  `B003DFD589A2DDE5D8B243AC2CA2043D99CC6BF546762CFEF3AE3B8C3323ABEE`;
  FileVersion `4.2.2+12`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,243,280 bytes, SHA-256
  `2DC642368DB70B277250CA4A67CB716532434D015CD1DBD8CB87367767B6D7E8`;
  FileVersion/ProductVersion `4.2.2.12`, valid self-hash trailer and
  `requireAdministrator` manifest.

## Install

Download `GenP-Auto-Setup-v4.2.2.12.exe` and run it. The wizard needs no
administrator rights and installs per user under
`%LOCALAPPDATA%\Programs\GenP-Auto`. `GenP-Auto.exe` itself requests
administrator rights when it starts because patching and installing Adobe
apps need them.

Prefer a portable copy? Download `GenP-Auto-v4.2.2.12.zip`, extract it to a
normal writable folder and start `GenP-Auto.exe` as administrator. Keep
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\` and
`README.md` together.
