# Verification evidence

Date: 2026-12-14. Workspace root: `F:\Projekte\Apps\AfterEffectsTry`.

This file records what was actually checked. Items that were not tested are
listed under "Not verified".

## 1. Source and config consistency

Command:

```powershell
python analysis\verify_source_config.py
```

Result (also in `docs/evidence/source-config-check.txt`):

- `g_Version` = 4.2.2, config `ConfigVer` = `"4.2.2"`.
- Counts match: TargetFiles 84, RuntimeInstallers 2, FirewallTrust 36,
  DefaultPatterns 1, CustomPatterns 82, ExactBuilds 11, Patches 239.
- Every pattern listed in `[CustomPatterns]` exists in `[Patches]`.
- 2027 target present:
  `143.js|Adobe Photoshop 2027\Required\UXP\com.adobe.nfp.gallery\js\143.js`.
- Result: PASS.

## 2. AutoIt syntax check

```powershell
Set-Location work\GenP-v4.2.2-UI
..\..\tools\autoit\install\Au3Check.exe -q GenP-v4.2.2.au3
# exit code 0, no warnings/errors
```

The final check is recorded in `work/GenP-v4.2.2-UI/au3check.log` and
`docs/evidence/au3check.txt`: exit code 0, no output/warnings.

## 3. Pattern matching against Creative Cloud

Command:

```powershell
python analysis\verify_matrix.py
```

Saved outputs:

- `docs/evidence/pattern-matrix-2026-12-14.txt` - full matrix for 4.2.1/4.2.2
  configs vs CC 6.11.0.478.6 and CC 6.11.1 extracts.
- `docs/evidence/pattern-matrix-422-only.txt` - older single-config matrix.
- `docs/evidence/cc-binaries-2026-12-14.txt` - extracted file sizes/versions/
  MD5.

Key results:

- **CC 6.11.0.478.6** with the v4.2.2 config: the patterns for
  `AppsPanelBL.dll`, `ContainerBL.dll` and `HDPIM.dll` match (see
  `COMPATIBILITY.md` for the pattern list).
- **CC 6.11.1** with the v4.2.2 config: all relevant patterns have 0 matches.
- Old v4.2.1 generic patterns `Acc2` and `Acc3` still hit some sites in the
  6.11.1 files (8 and 1 respectively), but these are not verified patches.

## 4. Final release EXE check

File: `GenP-v4.2.2-UI/GenP-v4.2.2-UI.exe`.
Saved summary: `docs/evidence/final-exe-check.txt`.

- Size: 72,117,328 bytes
- PE machine: 0x8664 (x64)
- Manifest: `requireAdministrator` present, `asInvoker` absent
- Self-hash trailer:
  - magic `GENP_SELFHASH_01`
  - SHA-256 of the first `size-80` bytes matches the stored 64-byte uppercase
    hex string (`selfhash_ok=True`)
- File SHA-256:
  `2355d9fe34be5f84c316c6e1ff9769fa09c2002db97d9ae98c1abf2bdbda9610`
- File version metadata (from `GenP-v4.2.2-UI.exe` VersionInfo):
  - FileDescription: GenP - Adobe Creative Cloud patcher
  - FileVersion: 4.2.2.0
  - ProductName: GenP
  - ProductVersion: 4.2.2.0
  - CompanyName: GenP
  - LegalCopyright: GenP 2026

Release folder checksums (`GenP-v4.2.2-UI/SHA256SUMS.txt`):

```
2355d9fe34be5f84c316c6e1ff9769fa09c2002db97d9ae98c1abf2bdbda9610  GenP-v4.2.2-UI.exe
9ec8d994a3a7b0ef8d5f322e578a6facd6f0af9af259d7876d9819a8b1845058  config.ini
1532311559d17cf7ecc0be72fb47ec7d0ea086c414e2280566e0803133fd1d50  Skull.ico
e7235026fa89371aae7f903ea41e388e90417e9a0ccb07285b576c5296e8778a  README.md
```

AutoIt-Ripper inventory of embedded payloads (13 items):

- `script.au3` (1,943,955 bytes) - verified to contain the new UI strings
  (e.g. "Installed Adobe apps and files", "Download Adobe apps").
- `config.ini` (56,474 bytes)
- `resources\mitmproxy\main.exe` (18,401,223)
- `resources\ccx-start-10.8.1.zip` (23,414,588)
- `resources\lightroom\guard.ini` (242)
- `resources\lightroom\LightroomServiceGuard.exe` (17,408)
- `resources\FullAdobeClean.ps1` (27,904)
- `upx.exe` (599,040)
- `resources\UpdateHostsFile.ps1` (9,301)
- `resources\RemoveGudeLogs.ps1` (2,414)
- `resources\mitmproxy\mitmdump.exe` (27,514,794)
- `resources\mitmproxy\mitmproxy_genuine_fullguard.py` (13,128)
- `wintrust.dll` (382,712)

AutoIt-Ripper's extracted script may normalise identifiers (for example to
uppercase), so a case-sensitive `FileInstall(` substring check is not a reliable
test. The working source and the full-test build do use real FileInstall calls
(confirmed by the resource inventory and the fulltest run).

## 5. UI checks

- Lightweight preview build compiled without syntax errors.
- Main window captured; all nine tab items found via controls (AutoIt test).
- Tabs captured: main, options, wintrust, hosts, proxy, firewall, ags, downloads,
  log. Screenshots live in `work/screenshots/` and selected ones in release.
- Screens include the dark header, logo, version, new Options cards, Downloads
  tab and new splash.
- The Downloads tab button handler was exercised:
  - in the stub preview it produces the "could not be extracted" message (expected
    because FileInstall is stubbed for previews);
  - in the full-resource test build it extracted the embedded OVD `main.exe` and
    opened the downloader console. See section 6.

## 6. Downloader checks

- `analysis/autoit/main.exe --help` output saved in
  `docs/evidence/ovd-help.txt`. Options include `-s`, `-v`, `-d`, `-l`, `-u`,
  `--skipExisting`.
- Version listings from the live manifest were captured during the session:
  Photoshop 28.0.1, After Effects 27.0.1, Premiere Pro 27.0.1, Media Encoder
  27.0.1, Illustrator 31.0.1 (plus older versions).
- Full-resource test:
  - Built `work/GenP-fulltest/GenP-fulltest.exe` from the same source with
    `#RequireAdmin` removed.
  - Launched with TEMP/TMP/LOCALAPPDATA/APPDATA redirected to
    `work/fulltest-env` because DSH blocks child-process writes outside the
    workspace.
  - AutoIt test clicked Downloads -> Open app downloader.
  - Result: console titled "Adobe Older Versions Downloader" was found;
    `work/fulltest-env/GenP_OVD/main.exe` existed and was 18,401,223 bytes.
  - This validates the OVD extraction/launch path, not an actual multi-GB app
    download or install.

## 7. Build/reproducibility checks

- Final build via `analysis\build_compile.ps1` with `-WithMetadata`:
  - compiler exit 0, elapsed ~12.2 s,
  - compiled size 72,117,248 bytes before trailer, 72,117,328 after trailer,
  - appended self-hash value equals previous SHA-256,
  - final SHA-256 as above.
- Release zip created with Compress-Archive and tested with Python `zipfile`
  (`testzip()` returned None). Contents: EXE, config, icon, README, checksums,
  four screenshots.
- Original root `GenP-v4.2.1.exe`, `config.ini`, `patch_states.ini` were not
  modified by the UI/build work.

## 8. Not verified

- No live Creative Cloud installation was available. We did not run the final
  EXE with admin, launch Creative Cloud, patch real target files with the new
  build, or observe the CC shell after patching.
- No real Adobe app installer was downloaded or installed via the OVD in this
  session; install-to-normal-folder behaviour is based on the OVD's generated
  driver XML and decompiled code.
- Plugins/presets migration does not exist yet and has not been tested.
- 6.11.1 support does not exist yet; only the negative match results are proven.
- 2027 app patch profiles were not tested against downloaded 2027 binaries.
- The release is unsigned; Defender/SmartScreen behaviour in a normal user
  session was not assessed end-to-end.

## Reproduce the checks (minimal)

```powershell
cd F:\Projekte\Apps\AfterEffectsTry
python analysis\verify_source_config.py
python analysis\verify_matrix.py
python -c "import hashlib,struct;b=open(r'GenP-v4.2.2-UI/GenP-v4.2.2-UI.exe','rb').read();pe=struct.unpack_from('<I',b,0x3c)[0];print(len(b),hex(struct.unpack_from('<H',b,pe+4)[0]),b'requireAdministrator' in b, b[-64:]==hashlib.sha256(b[:-80]).hexdigest().upper().encode())"
```

Expected final line: `72117328 0x8664 True True`.
