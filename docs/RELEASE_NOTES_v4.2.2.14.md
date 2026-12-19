# GenP-Auto v4.2.2.14 - Topaz Photo 1.8.2 hotfix

**GenP-Auto v4.2.2.14 · 19 December 2026**

This hotfix replaces the faulty Topaz Photo 1.8.2 signature-check patch from
v4.2.2.13. Everything else from v4.2.2.13 is included unchanged.

## What was wrong

- The v4.2.2.13 Topaz Photo 1.8.2 pack replaced the entry of the installation
  signature check with a 10-byte return stub. That skipped the routine's
  initialization of two output objects that its caller later destroys.
- The uninitialized objects caused heap corruption (`0xC0000374`). Topaz Photo
  could close by itself after a few seconds: observed crashes happened about
  5-35 seconds after start, also while the app was idle. When an image was
  loaded, the log showed `Failed to decrypt input request` and
  `AI Engine Load Exception: Could not load model`.
- The original Topaz files and the official Topaz Photo 1.8.2 installer were
  not at fault. The defect was in the v4.2.2.13 patch pack.

## Fix

- The pack now changes only the signature-check verdict branch in
  `Topaz Photo.exe`: file offset `0x46767` (RVA `0x47367`),
  `4585FF0F848E010000` -> `E97E02000090909090`. The routine still runs its
  prologue, initializes its output objects and cleans up normally, then takes
  its own success path.
- New patched `Topaz Photo.exe` SHA-256:
  `838de1ddf9c43dc8c5af10f8c6a9c5fac1db057f21d2fd8552861d46fd84b9ec`.
  The original hash (`4d0f1d58...452c`) and the `rlm1611.dll` action are
  unchanged.
- The Topaz state now stores a `PackHash` of the pack manifest. If the manifest
  changes, Apply patch restores the previous backups and reapplies the updated
  pack automatically. Existing v4.2.2.13 state has no `PackHash`, so start
  v4.2.2.14, make sure Topaz Photo is closed, and click **Apply patch** once.
  No manual Restore is required.
- Regression coverage: `analysis/test_topaz_patch.au3` checks the new action
  bytes and that both a pre-`PackHash` state and a changed pack manifest are
  restored and re-applied. `analysis/test_topaz_patch.py` passed.
- Verification: a copy with the new EXE, the patched `rlm1611.dll` and the
  `tpai_floating` licence loaded the same WebP, finished preview processing
  (`Proc image finished`) and stayed responsive for 75 seconds with the
  `Owned` state. The v4.2.2.13 patched install exited with `0xC0000374`
  after about 24-35 seconds; earlier sessions lasted 5-27 seconds.
- Not tested: image export, the built-in updater, uninstall, the
  Photoshop/Lightroom plugin paths and a normal-session built-in model
  download. The 75-second candidate run was stopped by the test harness.

## Included from v4.2.2.13

- The in-app **App support** page with its covered app builds and prefilled
  GitHub issue report.
- Exact-build profiles for Photoshop Elements 27.0.0.0, Acrobat 26.3.22210.0
  and its NGL 1.17.0.7 helpers.
- Topaz Photo 1.8.2 support in the Topaz page, with the corrected patch above.
- The Phase 1 read-only Adobe build probe.
- Earlier fixes remain included: Simplified Chinese Tauri UI, issue #6
  Creative Cloud override fix, bundled uninstaller cleanup and the After
  Effects 27 Genuine-alert popup-scheduler fix.

## Version 4.2.2.14

- `g_Version`, both `config.ini` files, the installer metadata, Tauri config
  (`4.2.2+14`) and UI fallback report `4.2.2.14`.
- Installer and portable ZIP include the updated engine, UI, config, README
  and Topaz assets.
- Still a 64-bit Windows 10/11 build. No version or artifact from older
  releases is changed.

## Verification

- Strict fast checks: **24 passed, 0 failed, 0 skipped** (62.2 s);
  source/config 4.2.2.14; Au3Check exit 0; documentation link check
  41 files with no missing links.
- Release build: engine, Tauri release UI, Inno Setup 7.1.1 installer and the
  portable ZIP passed `testzip`; `release_checksums.py --check` passed and the
  GitHub asset digests match the local packages.
- Not re-run for this release: a fresh multi-GB Adobe download/install/patch
  E2E, a full interactive elevated UI click-through, interactive
  installer/uninstall prompts, and a fresh install of the final v4.2.2.14
  packages.
- GitHub issue #6 remains open pending reporter confirmation. Topaz Photo
  export, Topaz Video export with Starlight mini, and the literal five-day AE
  warning test remain open.

## Downloads and checksums

- `GenP-Auto-Setup-v4.2.2.14.exe`: 75,665,537 bytes, SHA-256
  `354776136BA0E13B13D31D4D4151D2BC10EDC5C499648581053B1EE15353543C`
- `GenP-Auto-v4.2.2.14.zip`: 74,764,305 bytes, SHA-256
  `EA6784F15533DE5475C4EB1E319DA8F22D1930974EC0D1BFF4CA68086F38070B`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `CAC342CBE75C3E1E9AC33D4ABCDF1B7D8B92DCF0D7BA8E51F53FE33F38DA6125`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,594,880 bytes,
  SHA-256 `52FB58E4D2CB443030BFF89FE0B08ABB26DAA8D9BFAC1B68EE3AC08F6354896E`;
  FileVersion `4.2.2+14`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,244,304 bytes, SHA-256
  `B86A882627888BDDE7869A49C866971C8BAA3E921B4BA275B17F2D9E8F05C3F1`;
  FileVersion/ProductVersion `4.2.2.14`, valid self-hash trailer and
  `requireAdministrator` manifest.

## Install

Download `GenP-Auto-Setup-v4.2.2.14.exe` and run it. The wizard needs no
administrator rights and installs per user under
`%LOCALAPPDATA%\Programs\GenP-Auto`. `GenP-Auto.exe` itself requests
administrator rights when it starts because patching and installing Adobe
apps need them.

Prefer a portable copy? Download `GenP-Auto-v4.2.2.14.zip`, extract it to a
normal writable folder and start `GenP-Auto.exe` as administrator. Keep
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\` and
`README.md` together.
