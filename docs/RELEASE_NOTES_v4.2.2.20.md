# GenP-Auto v4.2.2.20

**GenP-Auto v4.2.2.20 · 29 December 2026**

GenP-Auto v4.2.2.20 is a follow-up release for the Photoshop, Illustrator and
Lightroom Classic reports from v4.2.2.19, the reproduced Application.json
preparation failure, the Adobe process cleanup crash, the Acrobat installer and
the Creative Cloud downloader entry. It includes the complete v4.2.2.19 release.

## Fixes

- **Photoshop 2027 28.1.0.12 now matches the working GenP 4.2.1 result
  (issues #18, #24 and the remaining popup from #15).** The previous exact
  profile produced `B3F4DD1D...` and reporters still saw trial or General
  Terms prompts. The corrected profile applies the GenP 4.2.1 large-file
  pattern list with the profile-scoped Good1, Profile2, ProfileExpired8A and
  ProfileExpired9 writes and produces
  `0D2FFAC3...71125C`. Restore `Photoshop.exe` from `Photoshop.exe.bak`
  before patching again. The exact UXP profiles for `6.js`, `desktop.js` and
  `524.js` and the shared 143.js handler remain.
- **Illustrator 31.0.1.8 executable correction (issue #20).** The previous
  `F668C579...` output still showed the General Terms popup. The corrected
  profile reproduces GenP 4.2.1's large-file result `A6E57A43...B49B453B`.
  Restore `Illustrator.exe` from `Illustrator.exe.bak` before patching again.
  The exact profiles for `4.js`, `desktop.js` and `524.js` remain unchanged.
- **Lightroom Classic 16.0.1.1 executable correction (issue #25).** The
  previous synthetic profile produced `43355F06...`; the corrected
  seven-pattern list matches GenP 4.2.1's result `F7220E93...604CB8` after 78
  raw hits merge into 70 replacements. Restore `Lightroom.exe` from
  `Lightroom.exe.bak` before patching again.
- **Application.json is read as UTF-8 (issue #22).** The generated package
  completion script now uses `Get-Content -Raw -Encoding UTF8`. The reporter's
  detail log showed `ConvertFrom-Json : Invalid JSON primitive` from Windows
  PowerShell reading Adobe's UTF-8 application data with the ANSI code page.
- **Adobe process cleanup no longer stops GenP-Auto itself (issue #31).**
  GenP-Auto now excludes its own PID, its own executable path and GenP
  processes from Adobe process detection. When GenP-Auto ran from an
  Adobe-named folder, the old path check counted itself and the Yes action
  terminated its own process. Background Adobe processes and services still
  count in the prompt by design.

## Acrobat and Creative Cloud downloader

- **Acrobat uses Adobe's direct unified installer (issue #29).** Acrobat's
  product manifest has no build GUID and the embedded OVD could not download
  it. GenP-Auto now resolves Adobe's per-product manifest, downloads the
  official `Acrobat_DC_Web_x64_WWMUI.exe` installer with progress, size
  verification and HTTP Range resume, and offers manual fallback when a build
  rejects silent mode. The installer runs with documented silent switches and
  the chosen install folder. A live 1,621,129,760-byte download was verified
  and the file has a valid Adobe Authenticode signature. The silent
  installation itself was not exercised on a clean machine. Acrobat is also
  listed in the classic Downloads tab again.
- **Creative Cloud is no longer offered in the downloader (issue #30).**
  `KCCC` has no build GUID and the per-product manifest still points to the
  legacy `ACCCx4_9_0_515.zip`. Creative Cloud itself is installed from Adobe's
  website; the Install screen now says so in English and Simplified Chinese.
  A direct KCCC install request returns a clear message instead of the old
  `JSONDecodeError`.

## Also included from v4.2.2.19

- Photoshop 2026 27.2.0.15 exact profile matching GenP 4.2.1 (issue #17).
- The WinTrust guard for Photoshop while Camera Raw 19.1 or newer is installed
  (issue #21) and persistent installer-data diagnostics (issue #22).
- The complete v4.2.2.18, v4.2.2.17 and v4.2.2.16 content: Acrobat 26.3.22075.0
  and NGL 1.17.0.4 profiles, the Photoshop 28.1.0.12 UXP profiles, the
  **Plugins** page for Maxon / Red Giant and Boris FX, the Tiefblau theme and
  earlier download and Lightroom fixes.

## Please send issues and feedback

Issues and feedback are very welcome in the
[issue tracker](https://github.com/painsko/GenP-Auto/issues). Please include
the version, your steps and the relevant log lines if you can. If you already
patched Photoshop 28.1.0.12, Illustrator 31.0.1.8 or Lightroom Classic
16.0.1.1 with an earlier release, restore the executable from its `.bak`
before running Patch again.

## Known limits

- The corrected Photoshop 28.1.0.12, Illustrator 31.0.1.8 and Lightroom
  Classic 16.0.1.1 profiles are verified on official files and fixtures. Live
  app launches and popup checks were not run; reporter confirmation is still
  pending.
- The Acrobat silent installation and post-install patch result were not
  verified on a real clean install. The live manifest, full download, file
  signature, resume, local fixture flow and workspace detection were verified.
- Issue #31's report that Photoshop, Premiere Pro and Lightroom were skipped
  after choosing No still needs the reporter's Activity Log and exact builds.
- Issue #30's Photoshop 600 second stall is network dependent and was not
  reproduced; the reporter has the updated guidance.
- The v4.2.2.20 packages were not exercised in a fresh multi-GB Adobe
  download-to-patch run, a full live elevated UI click-through, or a silent
  installer install/uninstall run.
- The installer and EXEs are unsigned, so Windows SmartScreen may warn.
- v4.2.2.19 and all earlier releases remain published and unchanged.

## Verification

- Strict fast checks with rebuilt test and source EXEs: **41 passed, 0 failed,
  0 skipped** in 134.1 s; documentation links checked 47 files with no missing
  links. The release build results are recorded below after the build.
- The corrected Photoshop, Illustrator and Lightroom profile tests pass
  against their official fixtures; reverting to the old profiles fails.
- `test_package_completion.py` passes with the UTF-8 generated script check and
  the real AutoIt manifest completion; `test_adobe_process_safety.py` passes 6
  checks; `test_acrobat_direct_download.py` passes 26 checks; UI i18n and
  support-status tests pass.
- Release build results: Tauri release build finished in 34.44 s; Inno Setup
  7.1.1 compiled in 9.047 s; the portable ZIP has 15 entries and `testzip`
  passed; `release_checksums.py --check` passed. The engine build in
  `build_release.ps1` hit the known Aut2Exe exit-0 no-output flake; the
  verified source EXE from the strict fast-check runner was copied to
  `GenP-Auto/GenP-Auto-engine.exe` and `build_release.ps1 -SkipEngine`
  completed successfully.

## Downloads and checksums

The installer, portable ZIP and `SHA256SUMS.txt` are attached to the release.
Both packages contain the same UI and engine, version `4.2.2.20`.

- `GenP-Auto-Setup-v4.2.2.20.exe`: 75,734,034 bytes, SHA-256
  `B5DBB8A1F1B69E6DBB35FD07467BFD0729881304ED7317C3FCD66318E70896FC`
- `GenP-Auto-v4.2.2.20.zip`: 74,671,968 bytes, SHA-256
  `5B96CDF0D533E2EEC3805B31CA6769D81149DED9AED40B3B335B8B5FC7494370`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `63B57CE94E382F3DEC86FB7A4DA6D447C13E8B7E1582F242956120C1EEC5B946`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,600,000 bytes,
  SHA-256 `1A7CFEF7EA0317DFEBE8BD1222DBE796818CC259E89AF64E83FD5E691C25DAF7`;
  FileVersion/ProductVersion `4.2.2+20`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,288,848 bytes, SHA-256
  `B3D43E51099094014721FB8EA7C616CBA92466D38F3B7257E24062A8862C25D5`;
  FileVersion/ProductVersion `4.2.2.20`, valid self-hash trailer and
  `requireAdministrator` manifest.

Use the installer if you want Start Menu shortcuts and an uninstaller under
Windows **Installed apps**. Use the portable ZIP if you prefer to extract
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\`, `Plugins\`
and `README.md` into a folder and run `GenP-Auto.exe` as administrator.
