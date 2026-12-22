# YAHOOOO PLUGINS NOW AVAILABLE

**GenP-Auto v4.2.2.16 · 22 December 2026**

GenP-Auto v4.2.2.16 is the new main release. It adds the **Plugins** page for
Maxon / Red Giant and Boris FX and brings the Tiefblau theme and the latest
download and patching fixes.

## Plugins

- **New Plugins page.** It shows host chips for After Effects, Premiere Pro,
  DaVinci Resolve and Cinema 4D, plus suite cards for Maxon App 2027.1.1,
  Red Giant 2027.1.0 (including Universe 2027.1.0), Cinema 4D 2027.1.1,
  Sapphire 2027.0.1 and Continuum 2027.0.2.
- **Install in one go.** **Install** downloads the pinned official installer,
  checks its size and SHA-256, installs it and applies the matching patch.
  **Restore originals** writes the saved backups back. Maxon App is marked as
  required for the Maxon / Red Giant suites.
- **New Boris FX suites.** Sapphire 2027.0.1 and Continuum 2027.0.2 support
  After Effects and Premiere Pro. Both were verified with an unwatermarked
  render in After Effects 27.0.1. The full 3.71 GB Continuum ZIP download,
  extraction and install flow through the UI was not exercised end to end.

## Improvements

- **Tiefblau theme.** Light and dark mode use the new blue-grey canvas and
  tinted sidebar. Plugins and Topaz cards use one clear status chip, the Home
  summary is more compact and the Topaz model list is easier to scan. The
  English and Simplified Chinese texts were updated.
- **Clear plugin states.** Suite cards show installed version, host support
  and patch state at a glance. Host chips show how many suites each host
  supports.

## Fixes

- **Stalled downloads no longer hang the Install screen (issue #12).** A
  download that makes no progress for 600 seconds is stopped and reported as
  **Download stalled**. Packages that were already downloaded are kept for the
  next try.
- **Photoshop installer exit 182 (issue #13).** Required packages whose
  language conditions mention several languages are now all downloaded, so
  the installer includes the packages it needs.
- **Acrobat after an Adobe update (issue #14).** A verified original file is
  patched again even when an old backup from the previous build is still next
  to it; the stale backup is replaced with the verified original first.
- **Lightroom cloud (issue #14).** The support status now says **Limited**
  and explains that cloud Lightroom still needs an online Adobe subscription.
- **Maxon App service patch.** The service stop now waits until the service
  is stopped, so the patch no longer fails on a slow stop.

## Also included since v4.2.2.15

- Selectable **Adobe install location** in the Install screen.
- UXP UTF-8 patching on non-UTF-8 Windows code pages.
- Correct app names for custom Adobe parent folders.
- The ContainerBL Creative Cloud lock fix and the README supported-versions
  table.

## Please send issues and feedback

Issues and feedback are very welcome in the
[issue tracker](https://github.com/painsko/GenP-Auto/issues). Please include
the version, your steps and the relevant log lines if you can.

## Known limits

- The v4.2.2.16 packages were not exercised in a fresh multi-GB Adobe
  download-to-patch run, a full live elevated UI click-through, or a silent
  installer install/uninstall run.
- Lightroom cloud remains **Limited**. The shipped Traffic proxy certificate
  and system-proxy setup were not verified end to end.
- The installer and EXEs are unsigned, so Windows SmartScreen may warn.
- The older v4.2.2.15 beta pre-release and all earlier releases remain
  unchanged.

## Verification

- Strict fast checks with rebuilt test and source EXEs: **33 passed, 0 failed, 0 skipped** in 116.4 s.
- Tauri release UI build, Inno Setup 7.1.1 compile and portable ZIP `testzip`
  passed; `release_checksums.py --check` passed; GitHub asset digests match
  the local files.
- Not tested: a live Adobe install from the new packages, an interactive
  Tauri click-through of the new release, and the Continuum ZIP flow through
  the Plugins UI.

## Downloads and checksums

The installer, portable ZIP and `SHA256SUMS.txt` are attached to this release.
Both packages contain the same UI and engine, version `4.2.2.16`.

- `GenP-Auto-Setup-v4.2.2.16.exe`: 75,717,529 bytes, SHA-256
  `E59E3393A26316E7C546EF9EFA18CFEBB7A6B58D5958860B93DFFD24540FDBF9`
- `GenP-Auto-v4.2.2.16.zip`: 74,809,286 bytes, SHA-256
  `8CD2E514BB5A92557E5843ABADCD93A24467D11CBC2A319471DEF2065C572FDB`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `CEDCA7F1DA0599DEF127079EA070F80E3D938AEDAAC503E7AC3F98C3E65D9361`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,599,488 bytes,
  SHA-256 `EDF971D4CCCA4005BDF3CDFD2EC4A1C7CAF98CAFF4572D8E123EEA02BA43B76A`; FileVersion `4.2.2+16`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,273,488 bytes, SHA-256 `838A8F7DAEDAE7495223C4B034F25C672713FE93C8A77D946C5053C9D91C2C88`; FileVersion/ProductVersion
  `4.2.2.16`, valid self-hash trailer and `requireAdministrator` manifest.

Use the installer if you want Start Menu shortcuts and an uninstaller under
Windows **Installed apps**. Use the portable ZIP if you prefer to extract
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\`, `Plugins\`
and `README.md` into a folder and run `GenP-Auto.exe` as administrator.
