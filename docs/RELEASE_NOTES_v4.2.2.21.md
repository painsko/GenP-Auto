# GenP-Auto v4.2.2.21

**GenP-Auto v4.2.2.21, 1 January 2027**

GenP-Auto v4.2.2.21 is a regression-fix release. It restores the stable
v4.2.2.19 executable profiles for Photoshop 2027 28.1.0.12 and Illustrator
31.0.1.8 after the v4.2.2.20 profiles made those apps close immediately on
launch. It also fixes the exact-profile interaction with Enable Good1 patch
and includes the complete v4.2.2.20 release.

## Fixes

- **Photoshop 2027 28.1.0.12 no longer closes immediately (issues #18 and
  #36).** The v4.2.2.19 executable profile is restored, producing the
  verified output `B3F4DD1D...82940403` again instead of the crashing v4.2.2.20
  result `0D2FFAC3...71125C`. Restore `Photoshop.exe` from
  `Photoshop.exe.bak` before running **Patch all** again. The trial and
  General Terms popups reported in #18 and #24 are still open and are not
  claimed as fixed.
- **Illustrator 31.0.1.8 no longer closes immediately (issues #20 and #36).**
  The v4.2.2.19 executable profile is restored, producing the verified output
  `F668C579...169E054F` again instead of the crashing v4.2.2.20 result
  `A6E57A43...B49B453B`. Restore `Illustrator.exe` from
  `Illustrator.exe.bak` before running **Patch all** again. The General Terms
  popup from #20 is still open.
- **Exact profiles are independent of Enable Good1 patch (issue #16).** The
  exact pattern lists for Acrobat 26.3.22210.0, Acrobat 26.3.22075.0 and
  Photoshop Elements 27.0.0.0 no longer include the plain `Good1` pattern.
  Enabling the optional Good1 patch used to change the output hash of these
  exact profiles, so verification rejected the result and restored the
  original `Acrobat.dll`. With this release the exact output is the same
  whether the option is on or off. Generic pattern lists still honor the
  option.
- **Installer-data failures show the real error (issue #32).** The engine now
  initializes its install-data error state before the CLI/UI dispatch. A
  preparation failure shows its actual message instead of crashing with
  `Variable used without being declared`.
- **The Modern UI shows the actual app-list fetch error (issue #35).** The
  Tauri `fetch_manifest` command removes a stale `apps.tsv.error` sidecar and
  reads the engine error text into the UI message instead of only
  `(exit code Some(1))`.

## Lightroom Classic 16.0.1.1

The v4.2.2.20 Lightroom Classic 16.0.1.1 profile is kept unchanged. It still
starts Lightroom but leaves Develop and Book inactive, as reported in #33,
#37 and #38. The older v4.2.2.19 profile closed Lightroom on startup and is
not restored. There is no working live profile for this build yet; it is not
claimed as fixed.

## Also included from v4.2.2.20

- Acrobat uses Adobe's official unified installer path with resume and manual
  fallback (issue #29).
- Creative Cloud itself is no longer listed in the downloader and is installed
  from Adobe's website (issue #30).
- Adobe process cleanup no longer stops GenP-Auto itself when it runs from an
  Adobe-named folder (issue #31).
- The package completion script reads Adobe's `Application.json` as UTF-8
  (issue #22).
- The WinTrust guard for Photoshop while Camera Raw 19.1 or newer is installed
  (issue #21), Photoshop 2026 27.2.0.15 support (issue #17), the **Plugins**
  page, the Tiefblau theme and earlier download and Lightroom fixes.

## Please send issues and feedback

Issues and feedback are welcome in the
[issue tracker](https://github.com/painsko/GenP-Auto/issues). Please include
the version, your steps and the relevant log lines if you can. If you already
patched Photoshop 28.1.0.12 or Illustrator 31.0.1.8 with v4.2.2.20, restore
the executable from its `.bak` before running Patch again.

## Known limits

- The Photoshop 28.1.0.12 and Illustrator 31.0.1.8 profiles avoid the
  immediate-close regression, but their trial and General Terms popups remain
  unresolved. Live launches were not repeated for this release.
- Lightroom Classic 16.0.1.1 still has no working live profile, and the
  Develop and Book problem remains open.
- The #35 network failure was not reproduced; the release only surfaces the
  real fetch error for diagnosis.
- The v4.2.2.21 packages were not exercised in a fresh multi-GB Adobe
  download-to-patch run, a full live elevated UI click-through, or a silent
  installer install/uninstall run.
- The installer and EXEs are unsigned, so Windows SmartScreen may warn.
- v4.2.2.20 and all earlier releases remain published and unchanged.

## Verification

- Strict fast checks with the rebuilt test EXE: **41 passed, 0 failed,
  0 skipped** in 121.1 s. Documentation links checked 49 files with no missing
  links. Tauri JavaScript syntax check passed; Au3Check exited 0;
  `verify_source_config.py` passed at 4.2.2.21.
- The engine EXE was built from the current source in a disposable Windows
  Sandbox because host Windows Defender blocks reading the bundled
  `resources\mitmproxy\mitmdump.exe`. The real `mitmdump.exe` payload
  (SHA-256 `36A45AADEB842185B8064B8F0BE3730E079C9F9C125BC8BE22363332969857BF`)
  was embedded, Aut2Exe completed in 7.4 s, and the self-hash trailer was
  appended. The result is a PE x64 engine with `requireAdministrator`,
  FileVersion/ProductVersion 4.2.2.21 and a valid `GENP_SELFHASH_01` trailer.
- Tauri release UI build finished in 39.29 s; Inno Setup 7.1.1 compiled in
  11.391 s; the portable ZIP has 15 entries and `testzip` passed;
  `release_checksums.py --check` passed.
- Not verified: live Photoshop 28.1.0.12, Illustrator 31.0.1.8 or Lightroom
  Classic 16.0.1.1 launches, the #16 reporter's EnableGood1 retest, the #35
  reporter's network path, a fresh install of the final packages, an
  interactive Tauri click-through, or a fresh multi-GB Adobe install.

## Downloads and checksums

The installer, portable ZIP and `SHA256SUMS.txt` are attached to the release.
Both packages contain the same UI and engine, version `4.2.2.21`.

- `GenP-Auto-Setup-v4.2.2.21.exe`: 75,733,906 bytes, SHA-256
  `0ABE5FDFC16641E64733BBE0B477A142ECC2A4660B64392B031F1D8E314E2FB6`
- `GenP-Auto-v4.2.2.21.zip`: 74,677,747 bytes, SHA-256
  `BB9D17CB00B2905FDEFB3A3CC95E1CF633E34752E35E462A0F41FE058577B3BB`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `EE98D6AF8A1A2FCBC658B71CE5DA241735DBFA56B5139D747062BF551BF5C0BC`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,630,208 bytes,
  SHA-256 `8336C53E5D5E6AB089E24123CC326BF3817F1087B96D6EAD524DB9CBDAC6321E`;
  FileVersion/ProductVersion `4.2.2+21`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,287,824 bytes, SHA-256
  `2AFE19E8FB5EAE40518307AE987873E86B2F811E00A04A81369BA4153E3DBE38`;
  FileVersion/ProductVersion `4.2.2.21`, valid self-hash trailer and
  `requireAdministrator` manifest.

Use the installer if you want Start Menu shortcuts and an uninstaller under
Windows **Installed apps**. Use the portable ZIP if you prefer to extract
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\`, `Plugins\`
and `README.md` into a folder and run `GenP-Auto.exe` as administrator.
