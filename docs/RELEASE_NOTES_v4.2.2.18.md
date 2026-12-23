# GenP-Auto v4.2.2.18

**GenP-Auto v4.2.2.18 · 24 December 2026**

GenP-Auto v4.2.2.18 is a hotfix for three Photoshop and Acrobat build-support
issues and includes the complete v4.2.2.17 release.

## Fixes

- **Photoshop 2026 27.2.0.15 no longer crashes after patching (issue #17).**
  The build now has an exact executable profile (`FF9B96A5...7B253EA5` original
  to `471BCA7C...338020D2` patched) with the verified GenP 3.8.0 Photoshop 27.2
  pattern set. Other unverified Photoshop 2026 builds from 27.2 onward are
  blocked instead of receiving the legacy generic patch that changed 12 spots
  in 27.2.0.15 and crashed it. If an older build already patched your
  Photoshop, restore `Photoshop.exe` from `Photoshop.exe.bak` before patching
  again.
- **Photoshop 2027 28.1.0.12 Home Screen trial prompt is patched (issue #18).**
  The skipped `Required\UXP\com.adobe.ccx.start\js\6.js` now has a verified
  28.1.0.12 profile. It sets `AppLicenseMode` to `PAID` (original `9A2AABEB...`
  to `D64FDEEE...`). After Patch all, 6.js should show Patched instead of
  Skipped. This is also the remaining activation window reported under #15:
  the #15 executable and 143.js patch had applied correctly.
- **Acrobat 26.3.22075.0 and NGL 1.17.0.4 patch again after an update
  (issue #16).** Exact profiles were added for the four Acrobat files at
  26.3.22075.0 and the two NGL helpers at 1.17.0.4. A stale `.bak` from the
  previous build no longer leaves all six rows Modified: Patch all replaces
  the stale backup with the verified original and patches the files. The
  newer Acrobat 26.3.22210.0 and NGL 1.17.0.7 profiles remain supported.

## Also included from v4.2.2.17

- Photoshop 2027 28.1.0.12 exact executable profile and 143.js support
  (issue #15).
- The complete v4.2.2.16 release: the **Plugins** page for Maxon / Red Giant
  and Boris FX, the Tiefblau theme and UI polish, and the fixes for stalled
  downloads (issue #12), Photoshop installer exit 182 (issue #13), stale
  Acrobat backups and the Lightroom cloud support status (issue #14).

## Please send issues and feedback

Issues and feedback are very welcome in the
[issue tracker](https://github.com/painsko/GenP-Auto/issues). Please include
the version, your steps and the relevant log lines if you can.

## Known limits

- The Photoshop 27.2.0.15, Photoshop 28.1.0.12 Home Screen and Acrobat
  26.3.22075.0 profiles are verified at fixture or copy-lab level on the
  official files. A live desktop launch and prompt check was not run for them.
- The v4.2.2.18 packages were not exercised in a fresh multi-GB Adobe
  download-to-patch run, a full live elevated UI click-through, or a silent
  installer install/uninstall run.
- Lightroom cloud remains **Limited**. The shipped Traffic proxy certificate
  and system-proxy setup were not verified end to end.
- The installer and EXEs are unsigned, so Windows SmartScreen may warn.
- v4.2.2.17 and all earlier releases remain published and unchanged.

## Verification

- Strict fast checks with rebuilt test and source EXEs: **36 passed, 0 failed,
  0 skipped**.
- The Photoshop 27.2.0.15 and 28.1.0.12 profiles reproduce their exact patched
  hashes; the 28.1.0.12 Home Screen 6.js fixture reproduces the PAID output.
- The Acrobat 26.3.22075.0 copy-lab with stale `.bak` files scanned as six
  Unpatched, then patched to the six exact outputs with the verified originals
  in `.bak`; a second run changed nothing. The new Acrobat regression test
  passes and its counterprobe fails when the profile rows are reverted.
- Tauri release UI build, Inno Setup 7.1.1 compile and portable ZIP `testzip`
  passed; `release_checksums.py --check` passed; GitHub asset digests match
  the local files.
- Not tested: a live Adobe install from the new packages, an interactive
  Tauri click-through of the new release, a real Photoshop 27.2.0.15 or
  28.1.0.12 launch, a live Acrobat 26.3.22075.0 launch, and the Continuum ZIP
  flow through the Plugins UI.

## Downloads and checksums

The installer, portable ZIP and `SHA256SUMS.txt` are attached to this release.
Both packages contain the same UI and engine, version `4.2.2.18`.

- `GenP-Auto-Setup-v4.2.2.18.exe`: 75,720,288 bytes, SHA-256
  `ACE1C4495A83175FC21A11AE9CD35602EB5262B7446EB86CD6C7376D708B4B2F`
- `GenP-Auto-v4.2.2.18.zip`: 74,658,592 bytes, SHA-256
  `914C432FE45E52CE503DC5841488AE62C3077D07391BD5EBE99EC2DD5FA32A05`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `73D3956D6A3A1F7E309F54B9D39D36EAEE6BB259F5ECE197463E164D8B9A723F`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,599,488 bytes,
  SHA-256 `9E5389B068A408D6AD13FF76A5F65009FD9EB2291FC20941C030D127FDF3292B`; FileVersion `4.2.2+18`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,275,536 bytes, SHA-256 `AE19C6DD868BDDE8C0AC3685C7602ADD55E8A01989BC305D4A47C27E74850216`; FileVersion/ProductVersion
  `4.2.2.18`, valid self-hash trailer and `requireAdministrator` manifest.

Use the installer if you want Start Menu shortcuts and an uninstaller under
Windows **Installed apps**. Use the portable ZIP if you prefer to extract
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\`, `Plugins\`
and `README.md` into a folder and run `GenP-Auto.exe` as administrator.
