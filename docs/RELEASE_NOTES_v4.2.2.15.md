# Wasaaaaaaaaaaaaaaa

**GenP-Auto v4.2.2.15 beta · 20 December 2026**

This is a beta pre-release for issue #11. It adds a selectable Adobe install
location and fixes two issues reported in the follow-up comment.

## New in this beta

- **Choose where Adobe apps are installed.** The Tauri **Install** screen now
  has an **Install location** field with a folder picker, defaulting to
  `C:\Program Files\Adobe`. The chosen parent folder is saved in
  `[Options] InstallDir`, written into Adobe's installer data, and used for
  installed-folder detection, migration and later scans. The classic manual
  installer fallback uses the same setting.
- **UXP patching on non-UTF-8 Windows languages.** After Effects 27.0.1.10
  `5.js` and `desktop.js` are now decoded and saved as UTF-8 instead of being
  changed by the Windows ANSI code page. The verified exact-build hashes are
  produced on Chinese and other non-UTF-8 code-page installations. Legacy
  non-UTF-8 files keep a lossless ANSI fallback.
- **Correct app names for custom Adobe parent folders.** Apps installed in a
  folder such as `E:\Work\Adobe After Effects 2027` or
  `E:\Work\Adobe Premiere Pro 2027` now appear under their real app group
  instead of **Other**. The beta year is also found from a sibling folder.

## Also included since v4.2.2.14

- Patching Creative Cloud's `ContainerBL.dll` now stops the running Creative
  Cloud client first, avoiding the "could not open target for writing" abort.
- The README now has a supported Adobe app versions table, kept in sync with
  the full support document by a test.

## Please send issues and feedback

Issues and feedback for the new features are very welcome. Please try the new
Install location, the UXP patching on your Windows language, and custom
install folders, then report anything that does not work in the
[issue tracker](https://github.com/painsko/GenP-Auto/issues). Include the
beta version, your steps and the relevant log lines if you can.

## Known limits

- The beta has not yet been tried in a live multi-GB Adobe install into a
  custom folder, on a real Windows account using code page 936, or in a
  click-through of the actual Tauri window. The automated and browser checks
  cover the supporting paths listed below.
- The installer and EXEs are unsigned, so Windows SmartScreen may warn.
- The stable v4.2.2.14 release and all older releases remain unchanged.

## Verification

- Strict fast checks with rebuilt test and source EXEs: **24 passed, 0 failed,
  0 skipped**. AutoIt regression harness: 97 checks pass, including real
  After Effects 27.0.1.10 UXP fixtures, custom app groups, install path
  validation, driver.xml update, custom-root detection and migration.
- Rust unit tests: 2 passed. The Tauri release UI built successfully. A
  headless Chrome demo smoke checked the new field, picker, install argument
  wiring and the Done state.
- Not tested: a live custom-folder Adobe install through Set-up.exe, a real
  CP936 Windows account, and an actual Tauri WebView click-through.

## Downloads and checksums

The installer, portable ZIP and `SHA256SUMS.txt` are attached to this release.
Both packages contain the same beta UI and engine, version `4.2.2.15`.

- `GenP-Auto-Setup-v4.2.2.15.exe`: 75,673,073 bytes, SHA-256
  `0258DD0B043434187238F887D6C337ACA7B228A4C3706B71B8D4538D7CD0B1F6`
- `GenP-Auto-v4.2.2.15.zip`: 74,775,652 bytes, SHA-256
  `69E77FFB2CA8300A20AB4274E403853F8710B1043510F67357AD2A2928562D3F`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `A846BE8B7517B093E050BC2E24B34F24C995A38D966B92A8621315CEA6E51D58`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,652,736 bytes,
  SHA-256 `3475F69E7305D512966FA840DAA237AC1BE4D96BA449D0C94BFD4CA813886BA8`;
  FileVersion `4.2.2+15`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,248,400 bytes, SHA-256
  `F3D188ACB85A1F19F7E574053A25A8DEDCB90493A8A902E97244FFA37E26F513`;
  FileVersion/ProductVersion `4.2.2.15`, valid self-hash trailer and
  `requireAdministrator` manifest.

Use the installer if you want Start Menu shortcuts and an uninstaller under
Windows **Installed apps**. Use the portable ZIP if you prefer to extract
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\` and `README.md`
into a folder and run `GenP-Auto.exe` as administrator.
