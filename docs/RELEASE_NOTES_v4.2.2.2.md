# GenP-Auto v4.2.2.2 (beta hotfix)

Beta hotfix for the v4.2.2 line. It repairs the automatic download → install
chain for real Adobe app packages. The download, install and automatic patch
chain was verified end to end with After Effects 27.0.1.

## What was wrong

The embedded GenP v4.2.1 OVD downloads the multi-GB app packages but does not
produce everything Adobe's installer needs:

- it does not write `Application.json` for the main product or its
  dependencies; Adobe's installer fails with exit code 107 ("Could not find
  'Application.json'");
- it skips some non-core packages (for After Effects 27.0.1, the CCX manifest
  and components zips), and
- it does not stage Adobe's installer framework (`Set-up.exe`, `packages`,
  `resources`).

The v4.2.2.1 manual fallback made the installer reachable, but the OVD output
was still incomplete for a real install.

## Highlights

- **Completes the downloaded folder:** after the OVD finishes, GenP-Auto
  fetches the exact `Application.json` files for the selected app and every
  dependency using Adobe's manifest/build GUIDs, then downloads any missing
  packages from Adobe's CDN with size checks. A completed folder is marked
  with `.genp-appdata-ok`.
- **Stages the Adobe installer framework:** downloads the verified
  `installer-set.zip`, extracts `Set-up.exe`, `packages` and `resources`, and
  caches the set under `Adobe Downloads\_installer` for reuse. The set is
  verified by archive SHA-256 and by the `Set-up.exe` size/hash.
- **Reuses existing downloads:** a v4.2.2.1 workspace is upgraded in place;
  the multi-GB app packages are skipped by the OVD and the missing data is
  added. The manual fallback runs the same preparation before starting
  `Set-up.exe`.
- **Set-up.exe preferred:** the automated install and the manual fallback now
  prefer `Set-up.exe` (the old OVD `setup.exe` remains as fallback).
- **Robust extraction:** the installer framework is extracted with the .NET
  `ZipFile` API instead of the PowerShell `Expand-Archive` module.
- **Version `4.2.2.2`** (beta hotfix on the 4.2.2 line).

## Verified with After Effects 27.0.1

- A clean Windows Sandbox (WDAGUtilityAccount, administrator) run verified the
  real 4.66 GiB OVD download, automatic `Application.json` and package
  completion, installer-set staging, silent installation with Adobe
  `Set-up.exe` and automatic GenP patching. The local front-end verifier
  reported `CORE RESULT: PASS`.
- `AfterFXLib.dll` matched the expected GenP-patched SHA-256
  `69EA112AEA084E8E928CCCBBC63BB8D8CF125973D5206C7C77B93AC0796DEDEE`; its
  `.bak` matched the expected original
  `478E84256763C15E1EA836E52CEE285121C9BF8F681EF8A49C3901DDF7296BA5`.
- The completed installer set was also installed manually in the sandbox with
  `Set-up.exe --silent=1` (exit code 0). The download and application-data
  completion were also verified separately against an existing OVD-only
  folder.
- Full evidence is in `VERIFICATION.md` (v4.2.2.2 section).

## Known limits / not verified

- The automatic patch log leaves five After Effects support files unchanged
  because GenP's configuration has no verified patch build for them
  ("unverified newer build"): `dvaappsupport.dll`, `RuntimeInstaller.dll`,
  `SweetPeaSupport.dll`, and the UXP plugin files `5.js` and `desktop.js`.
- The best-effort launch check after patching started `AfterFX.exe`, but the
  sandbox screenshot shows an Adobe `DynamicLink` startup error dialog
  (`Crash in progress ... Increase wait time to 2`); a clean interactive After
  Effects startup was not verified by this run. The installation and the
  `AfterFXLib.dll` patch-hash checks passed.
- Other apps use the same manifest-driven completion, but were not exercised
  with a real install in this release. The manual fallback button was not
  clicked in a real elevated run; its preparation path is the same as the
  verified automated flow.

## Assets and checksums

- `GenP-Auto-v4.2.2.2.zip` - 71,691,903 bytes; runtime files plus the user README
  (`GenP-Auto.exe`, `config.ini`, `Skull.ico`, `README.md`).
- `GenP-Auto.exe` - 72,179,792 bytes; the release executable.

SHA-256:

- `GenP-Auto.exe`:
  `E14A2638EF59BE322C9916666BB67742967A579A43600DE88F8D6989F76B8522`
- `GenP-Auto-v4.2.2.2.zip`:
  `406AE923D6E4AACC5B52DAB889A61AA8D2A09A78EC28B4BDCA3344C30D643A3F`

The app downloads the installer framework from
`https://github.com/leg1tfx/GenP-Auto/releases/download/v4.2.2.1/installer-set.zip`
(SHA-256
`6490CA587ADB40BFF3589305FA21F6607AB624CF2FEEFECD6644F99E3EBF1BE2`,
186,799,723 bytes); that asset was uploaded to the v4.2.2.1 release. The tool
also has fallback URLs.

## Notes

- This is a pre-release/beta hotfix. The stable `v4.2.2` release remains
  available.
- The release is unsigned; Windows Defender/SmartScreen behavior is not
  assessed.
- This project is provided for educational and research purposes only.

## Credits

- **Pyno (leg1tfx)** - UI, download/install automation, migration engine and
  rules, automatic patch-after-install, release and maintenance.
- **Uncia** - original GenP.
- The GenP/CGP communities, **MP79/MP7909** (Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
- Unofficial community build; not affiliated with Adobe.
