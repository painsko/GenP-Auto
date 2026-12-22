# GenP-Auto v4.2.2.17

**GenP-Auto v4.2.2.17 · 22 December 2026**

GenP-Auto v4.2.2.17 is a hotfix for Photoshop 2027 build 28.1.0.12 and
includes the complete v4.2.2.16 release.

## Fixes

- **Photoshop 2027 28.1.0.12 is now supported (issue #15).** The exact
  executable profile covers the original build (`8EC2BABC...77F914E`) and
  patches it to the verified output (`B3F4DD1D...82940403`). The 143.js UXP
  handler also accepts 28.1.0.12; its file content is unchanged from the
  verified 28.0.1.8 fixture.
- **No more `Unsupported` status for Photoshop.exe 28.1.0.12.** Before this
  fix the engine reported `Photoshop: this build requires a separate
  compatibility check`, left Photoshop.exe unpatched and the app still showed
  the subscription prompt. The new profile was derived from the official
  Adobe Photoshop 28.1.0.12 package.

## Also included from v4.2.2.16

- The **Plugins** page for Maxon / Red Giant and Boris FX, including Sapphire
  2027.0.1 and Continuum 2027.0.2.
- The Tiefblau theme and UI polish.
- Fixes for stalled downloads (issue #12), Photoshop installer exit 182
  (issue #13), stale Acrobat backups and the Lightroom cloud support status
  (issue #14).

## Please send issues and feedback

Issues and feedback are very welcome in the
[issue tracker](https://github.com/painsko/GenP-Auto/issues). Please include
the version, your steps and the relevant log lines if you can.

## Known limits

- The Photoshop 28.1.0.12 profile is verified at fixture level with the
  official original executable and the 143.js fixture. A real install, launch
  and subscription-prompt check on a desktop was not run for this release.
- The v4.2.2.17 packages were not exercised in a fresh multi-GB Adobe
  download-to-patch run, a full live elevated UI click-through, or a silent
  installer install/uninstall run.
- Lightroom cloud remains **Limited**. The shipped Traffic proxy certificate
  and system-proxy setup were not verified end to end.
- The installer and EXEs are unsigned, so Windows SmartScreen may warn.
- v4.2.2.16 and all earlier releases remain published and unchanged.

## Verification

- Strict fast checks with rebuilt test and source EXEs: **34 passed, 0 failed,
  0 skipped** in 105 s.
- The real 28.1.0.12 original executable fixture patches to the exact recorded
  output with a verified `.bak`; the 143.js fixture patches to its verified
  output. The counterprobe with the core fix reverted fails 15 checks.
- Tauri release UI build, Inno Setup 7.1.1 compile and portable ZIP `testzip`
  passed; `release_checksums.py --check` passed; GitHub asset digests match
  the local files.
- Not tested: a live Adobe install from the new packages, an interactive
  Tauri click-through of the new release, a real Photoshop 28.1.0.12 launch
  and the Continuum ZIP flow through the Plugins UI.

## Downloads and checksums

The installer, portable ZIP and `SHA256SUMS.txt` are attached to this release.
Both packages contain the same UI and engine, version `4.2.2.17`.

- `GenP-Auto-Setup-v4.2.2.17.exe`: 75,718,864 bytes, SHA-256
  `CBA27FBA9E181CF1D70633AEBE1FFCDD01CE07B330E3776ECD2C2DA287C47791`
- `GenP-Auto-v4.2.2.17.zip`: 74,809,946 bytes, SHA-256
  `0B56FC271D1FBD49B41EE35C9C08F87E96650DEBFBE977683A90316E282C1AD6`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `9251FA26E3C78A9861E585041F52731E956F2E6BD2C58164AB7EA1D4AECE0DE9`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,599,488 bytes,
  SHA-256 `E034615F87BBC7DF1BDED688895BB15CDED2F31DAC68E1EFB003EF393FE17BC3`;
  FileVersion `4.2.2+17`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,273,488 bytes, SHA-256
  `4B7F2F8374431A5C01007C30A1A94B815434C7FA0114469515BEACDFD6D533C9`;
  FileVersion/ProductVersion `4.2.2.17`, valid self-hash
  trailer and `requireAdministrator` manifest.

Use the installer if you want Start Menu shortcuts and an uninstaller under
Windows **Installed apps**. Use the portable ZIP if you prefer to extract
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\`, `Plugins\`
and `README.md` into a folder and run `GenP-Auto.exe` as administrator.
