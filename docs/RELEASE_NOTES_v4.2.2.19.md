# GenP-Auto v4.2.2.19

**GenP-Auto v4.2.2.19 · 25 December 2026**

GenP-Auto v4.2.2.19 is a follow-up hotfix for Photoshop and Illustrator
build support, the WinTrust / Camera Raw 19.1 conflict and installer
diagnostics. It includes the complete v4.2.2.18 release.

## Fixes

- **Photoshop 2026 27.2.0.15 now matches the working GenP 4.2.1 result
  (issue #17).** The shorter v4.2.2.18 profile still crashed at launch.
  The exact profile now applies the full GenP 4.2.1 large-file pattern set,
  including Good1, and produces
  `1F3152FAE1AA715CFCAA2CB042353C3B9B8B6F52F40595C9961A90EC02E4A954`
  (`039AE569C7E49F80496416B0CB4F1838`). If v4.2.2.18 already patched your
  `Photoshop.exe`, restore it from `Photoshop.exe.bak` before patching again.
- **Photoshop 2027 28.1.0.12 trial and General Terms follow-up (issue #18
  and the activation window from #15).** The release adds exact profiles for
  `6.js`, `desktop.js` and `524.js` and applies the shared UXP fixes. The
  earlier v4.2.2.18 `6.js` output is no longer accepted: restore `6.js` from
  its `6.js.bak` before patching with this release. The skipped support DLLs
  remain unchanged.
- **Illustrator 31.0.1.8 UXP support files (issue #20).** Exact profiles
  now cover `4.js`, `desktop.js` and `524.js` for this build and apply the
  shared UXP fixes. `dvaappsupport.dll` stays skipped. This addresses the
  Adobe General Terms prompt that persisted after the executable itself was
  already patched.
- **WinTrust and Camera Raw 19.1 (issue #21).** WinTrust no longer creates
  `Photoshop.exe.local\wintrust.dll` while Camera Raw 19.1 or newer is
  installed. That redirection made Camera Raw load Photoshop's newer
  `adobe_c2pa.dll`, which lacks the `c2pa_load_settings` function Camera Raw
  19.1 needs. If WinTrust already created the folder, use WinTrust >
  Untrust selected for Photoshop and restart Photoshop. Remove the whole
  `Photoshop.exe.local` folder, not only the DLL: an empty redirection folder
  still redirects DLL loads.

## Installer diagnostics (issue #22)

- A failed installer-data preparation now keeps the specific preparation
  error in the install status message and detailed task log. The new
  "Install detail log" is included in the full log and in
  `install-status.json.detail.log` next to the existing install log.
- Silent failure branches in the package completion and installer-set
  download/extract paths now write a reason. The old generic "Re-run the
  download" text is replaced by a message that points to the detailed log;
  completed packages remain reusable.
- The reporter's underlying #22 failure is still being investigated. The
  missing app/version and detailed logs are requested in the issue; this
  release does not claim a root-cause fix for that failure.

## Also included from v4.2.2.18

- Acrobat 26.3.22075.0 and NGL 1.17.0.4 exact profiles with stale-backup
  recovery (issue #16).
- The complete v4.2.2.17 and v4.2.2.16 content: the Photoshop 28.1.0.12
  executable/143.js profiles, the **Plugins** page for Maxon / Red Giant and
  Boris FX, the Tiefblau theme and earlier download and Lightroom fixes.

## Please send issues and feedback

Issues and feedback are very welcome in the
[issue tracker](https://github.com/painsko/GenP-Auto/issues). Please include
the version, your steps and the relevant log lines if you can.

## Known limits

- The Photoshop 27.2.0.15, Photoshop 28.1.0.12 UXP and Illustrator 31.0.1.8
  profiles are verified on official files and fixtures. A live Photoshop or
  Illustrator launch and prompt check was not run; reporter confirmation is
  still pending.
- The WinTrust / Camera Raw guard was verified with a synthetic Windows
  loader repro and helper tests, not with a live Photoshop + Camera Raw 19.1
  install. A user who already has WinTrust enabled must untrust Photoshop.
- The #22 failure was not reproduced; its diagnostics improvements are
  tested with synthetic missing-data fixtures.
- The v4.2.2.19 packages were not exercised in a fresh multi-GB Adobe
  download-to-patch run, a full live elevated UI click-through, or a silent
  installer install/uninstall run.
- Lightroom cloud remains **Limited**. The shipped Traffic proxy certificate
  and system-proxy setup were not verified end to end.
- The installer and EXEs are unsigned, so Windows SmartScreen may warn.
- v4.2.2.18 and all earlier releases remain published and unchanged.

## Verification

- Strict fast checks with rebuilt test and source EXEs: **38 passed, 0 failed,
  0 skipped** in 131 s; Au3Check exit 0; documentation links checked 47 files
  with no missing links.
- `test_wintrust_camera_raw.py` passes its 14 AutoIt helper checks and the
  static wiring checks. A synthetic Windows loader repro confirmed that an
  empty `app.exe.local` directory also redirects a full-path DLL load, while
  removing the directory restores the plugin copy. A live Photoshop and
  Camera Raw 19.1 launch was not run.
- The updated Photoshop and Illustrator profile regressions pass against
  their official fixture files. Install detail logging and error propagation
  pass the AutoIt and Rust tests; `cargo test` with `GENP_UI_NO_ADMIN=1`
  reports 3 passed.
- Tauri release UI build took 24.86 s; Inno Setup 7.1.1 compiled in 10.328 s;
  the portable ZIP has 15 entries and `testzip` passed;
  `release_checksums.py --check` passed.
- Not tested: a live Photoshop 27.2.0.15, Photoshop 28.1.0.12 or Illustrator
  31.0.1.8 launch, a live Photoshop + Camera Raw 19.1 install, the
  underlying issue #22 failure, a fresh multi-GB Adobe download/install, or
  a full interactive Tauri click-through.

## Downloads and checksums

The installer, portable ZIP and `SHA256SUMS.txt` are attached to the release.
Both packages contain the same UI and engine, version `4.2.2.19`.

- `GenP-Auto-Setup-v4.2.2.19.exe`: 75,724,611 bytes, SHA-256
  `D1787713BD758AD174820B71755C2C17169B053DDBE532209D54F1BB1327DA60`
- `GenP-Auto-v4.2.2.19.zip`: 74,661,418 bytes, SHA-256
  `2C7427C3E0CC3322F01D81A1C947136B5F043A3AEE1759BD45DCC8362FB657B5`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `E5946EE8E9CB67550E7E445288C623593BE2BC49E75C1E1A6B658AB9D20FEA00`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,599,488 bytes,
  SHA-256 `5BF8EB34F9B8A049A46D9AD1500C53DC0242DA707DA5D78D86140BE5CF62793C`;
  FileVersion/ProductVersion `4.2.2+19`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,278,096 bytes, SHA-256
  `FDE8F66FD806E522B9AEB3A9CD9F47E78F9AB7CCAFB5DEFCE5917E15BFFD400C`;
  FileVersion/ProductVersion `4.2.2.19`, valid self-hash trailer and
  `requireAdministrator` manifest.

Use the installer if you want Start Menu shortcuts and an uninstaller under
Windows **Installed apps**. Use the portable ZIP if you prefer to extract
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\`, `Plugins\`
and `README.md` into a folder and run `GenP-Auto.exe` as administrator.
