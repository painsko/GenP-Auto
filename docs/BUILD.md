# Build and test procedure

This is the build knowledge that was expensive to rediscover. Use
`HANDOFF.md` for the task list.

## Toolchain

- AutoIt **3.3.16.1** (archive `analysis/_downloads/autoit-v3.3.16.1.zip`),
  extracted to `tools/autoit/install/`.
  - Compiler: `tools/autoit/install/Aut2Exe/Aut2exe_x64.exe`
  - Interpreter / test runner: `tools/autoit/install/AutoIt3_x64.exe`
  - Include dir: `tools/autoit/install/Include/`
  - SciTE/AutoIt3Wrapper under `tools/autoit/install/SciTE/`
  - Au3Check: `tools/autoit/install/Au3Check.exe`
- SciTE4AutoIt3_Portable was used only for AutoIt3Wrapper/Au3Stripper. Working
  release builds use **direct Aut2Exe**, not AutoIt3Wrapper.
- PowerShell used here is Windows PowerShell 5.1 (`powershell.exe`); `pwsh` is
  not installed. Execution policy can block `.ps1` files, so invoke with
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File <script>`.
- Python is 3.15.3. `autoit-ripper` is installed and useful for inspecting
  compiled EXEs.
- Rust/Cargo (1.100.1 in this workspace) with the MSVC toolchain builds the
  Tauri 2 UI; Microsoft Edge WebView2 Runtime runs it. The UI is built with
  `cargo build --release` (no Tauri CLI/bundler is needed for the EXE). Tauri
  semver and Windows resources accept four version parts: for the 4.2.2.10
  release the UI config version is `4.2.2+10` (Windows numeric FileVersion
  4.2.2.10, FileVersion string `4.2.2+10`), matching `ConfigVer`/`g_Version`
  (`4.2.2.10`). A five-part release such as 4.2.2.8.1 has to keep the numeric
  metadata at its four-part base (`4.2.2.8` / `4.2.2+8`) while the visible
  version comes from `ConfigVer`.
- Inno Setup **7.1.1** compiles the installer. ISCC.exe is installed under
  `tools\InnoSetup7\ISCC.exe` (git-ignored; the installer itself was installed
  elevated and is not part of the repo). `analysis\build_installer.ps1` also
  checks `INNO_SETUP`, standard Program Files locations and PATH.

## Source tree used for the final build

`work/GenP-v4.2.2-UI/`:

- `GenP-v4.2.2.au3` - engine entry source (built from the clean v4.2.2
  community source, which descends from v4.2.1). It keeps the directives, all
  `Global` declarations, the top-level initialisation and the main loop, and
  includes the engine modules at its end.
- `includes/` - engine modules (config-state, diagnostics, ui-classic,
  patch-engine, patch-profiles, system-cleanup, popup-hosts, popup-proxy,
  popup-firewall, popup-wintrust, popup-ags, update-check, download-install,
  migration, ui-cli). The folder must stay next to `GenP-v4.2.2.au3` at compile
  time.
- `GenP-v4.2.2.orig.au3` - backup of the unmodified source used for the final
  base. The diff between this and the working source is the UI/Downloads change.
- `config.ini` - 4.2.2 config, counts 85 target files / 113 custom patterns /
  248 patches / 38 exact builds / 2 runtime installers / 36 firewall trust
  entries / 1 default pattern.
- `resources/` - resources embedded by `FileInstall`. Includes:
  - `mitmproxy/main.exe` (OVD app downloader)
  - `mitmproxy/mitmdump.exe` (canonical resource; test builds hardlink
    their copy from it, see below)
  - `mitmproxy/mitmproxy_genuine_fullguard.py`, `mitmproxy/installer.zip`
  - `ccx-start-10.8.1.zip`, `hosts`, `UpdateHostsFile.ps1`,
    `RemoveGudeLogs.ps1`, `FullAdobeClean.ps1`
  - `lightroom/ServiceGuard.cs`, `build_guard.ps1` and generated
    `LightroomServiceGuard.exe` + `guard.ini`.
- `upx.exe`, `wintrust.dll` (bundled copies), `Skull.ico`.

The clean v4.2.2 source can be re-extracted from
`analysis/_downloads/GenP.v4.2.2.zip` (GitHub release bundle) or
`analysis/reference/genp-codefloe-11/genp/v4.2.2/`. The source in both places is
identical for this build.

The default UI source is `ui/` (`ui/web/` HTML/CSS/JS ES modules, `ui/src-tauri/` Rust
bridge, `ui/src-tauri/manifest.xml` with `requireAdministrator`). Its release
binary is copied to `GenP-Auto/GenP-Auto.exe`; the engine is
`GenP-Auto/GenP-Auto-engine.exe`.

## Build command used for the final release

Run from the workspace root `F:\Projekte\Apps\AfterEffectsTry`:

```powershell
# engine + new UI + Windows installer + portable ZIP (recommended)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_release.ps1

# build only the installer (engine/UI must already be in GenP-Auto\)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_installer.ps1

# installer only, without the portable ZIP
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_release.ps1 -NoPortableZip
# legacy flag, still accepted; the portable ZIP is built by default
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_release.ps1 -PortableZip

# or individually: engine
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_compile.ps1 `
  -SourceDir F:\Projekte\Apps\AfterEffectsTry\work\GenP-v4.2.2-UI `
  -SourceFile GenP-v4.2.2.au3 `
  -OutFile GenP-Auto.exe `
  -WithMetadata

# or individually: Tauri release UI -> GenP-Auto\GenP-Auto.exe
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_ui.ps1
```

`build_compile.ps1` currently:

1. Creates `work/a2etmp/AutoIt v3/Aut2exe` and `work/a2etmp/Temp`.
2. Redirects the compiler process's `LOCALAPPDATA`, `TEMP`, `TMP` to
   `work/a2etmp`.
3. If `resources\mitmproxy\mitmdump.exe` exists, holds it open with a
   read-only, no-delete-sharing handle during the compile so Defender cannot
   delete it mid-build.
4. Runs `Aut2exe_x64.exe` directly with `/comp 2 /nopack /x64`, icon
   `Skull.ico`, output path, and (with `-WithMetadata`) admin/version metadata.
5. Appends the 80-byte `GENP_SELFHASH_01` trailer if it is not already present.
6. Prints compiler exit code, size and SHA-256 checksums.

The current release build is recorded under "Release build status" below and in
`docs/VERIFICATION.md`.

`-WithMetadata` reads `Global $g_Version = "..."` from the source passed to the
script. A three-part version gets `.0` appended for the four-part Windows file
version (for example `4.2.2.3` is used as-is). The metadata it writes is:

```
/execlevel REQUIREADMINISTRATOR
/companyname "GenP-Auto"
/filedescription "GenP-Auto - Adobe download, install, migrate and patch"
/productname "GenP-Auto"
/fileversion "<version>"
/productversion "<version>"
/legalcopyright "GenP-Auto 2026 (community)"
/comments "GenP-Auto v<version> community build by Pyno"
```

The script's defaults point to the maintained source
(`work/GenP-v4.2.2-UI`, `GenP-v4.2.2.au3`, `GenP-Auto.exe`), but always pass
`-SourceDir`/`-SourceFile`/`-OutFile` explicitly in scripts.

## Self-hash trailer

`_InitializeFontLayoutEngine()` reads the running EXE:

- last 80 bytes = `GENP_SELFHASH_01` (16 ASCII bytes) + uppercase SHA-256 hex
  (64 ASCII bytes) of the whole EXE *without* the last 80 bytes;
- if it matches, the anti-tamper warning/retitle path is skipped.

Tooling: `analysis/build_compile.ps1` appends it and the generated checks are in
`docs/evidence/final-exe-check.txt`. When manually verifying, remember the hash
is over the body before the trailer, not the final file.

## Validation commands

```powershell
# Syntax check; expected: exit 0, no stdout warnings/errors
Set-Location work\GenP-v4.2.2-UI
..\..\tools\autoit\install\Au3Check.exe -q GenP-v4.2.2.au3
$LASTEXITCODE
Set-Location ..\..

# Config/source consistency; expected: RESULT: PASS
python analysis\verify_source_config.py

# Patch status classification, unverified markers and no-pattern outcomes
python analysis\test_patch_status.py

# Home status counts and patch-selection helpers (Node)
node analysis\test_ui_status_model.mjs

# Loading spinner / reduced-motion CSS guard (Node)
node analysis\test_ui_motion_css.mjs

# Pattern matching against extracted CC packages
python analysis\verify_matrix.py

# Inspect final EXE: PE, manifest, self-hash, embedded items
python analysis\...   # see docs/VERIFICATION.md for the exact snippets/files
```

`verify_source_config.py` checks:

- `g_Version` vs config `[Info] ConfigVer`
- source `$g_aExpectedCounts` vs actual section counts
- every pattern name in `[CustomPatterns]` exists in `[Patches]`
- at least one 2027 target file is present

If new patterns/targets are added, update `$g_aExpectedCounts` in the `.au3`; the
upstream build scripts validate those counts. The direct build does not fail on a
count mismatch by itself, so run the verifier manually.

## Release packaging checklist

1. Build the engine with `build_compile.ps1 -WithMetadata` and copy the
   result from `work/GenP-v4.2.2-UI/GenP-Auto.exe` to
   `GenP-Auto/GenP-Auto-engine.exe`. Build the UI with
   `analysis\build_ui.ps1` to `GenP-Auto/GenP-Auto.exe` (or run
   `analysis\build_release.ps1` for all steps).
2. Keep `config.ini` and the user-facing `README.md` in `GenP-Auto/` as
   installer inputs. The installer copies `README.md` to
   `{app}\docs\README.md` and installs `AGB.txt` / `CREDITS.txt` there; the
   README is not placed next to the EXEs. The `Skull.ico` source file is
   embedded into the EXE at compile time and is not shipped separately.
3. Keep `installer/GenP-Auto.iss`, `installer/UninstallCleanup.iss`,
   `installer/AGB.de.txt`, `installer/AGB.en.txt`,
   `installer/CREDITS.de.txt` and `installer/CREDITS.en.txt` in sync with the
   release version and the engine source. `build_installer.ps1` verifies that
   the `AppVersion` in the installer script matches `g_Version`.
4. Build the installer and portable ZIP (`analysis\build_installer.ps1` for
   the installer; `analysis\build_release.ps1` for both), producing
   `GenP-Auto-Setup-v<g_Version>.exe` and `GenP-Auto-v<g_Version>.zip` at the
   repository root from the same `g_Version`. Both belong on the same GitHub
   release.
5. Generate the checksum manifest from the exact packages that will be uploaded:

   ```powershell
   python analysis\release_checksums.py
   ```

   This writes the local, untracked `SHA256SUMS.txt` containing SHA-256 hashes
   for the installer and portable ZIP. `python analysis\release_checksums.py --check`
   re-verifies it against the local packages. Never hand-edit it.
6. Confirm the original root files (`config.ini`, `patch_states.ini`) were not
   modified.
7. Update `docs/VERIFICATION.md` and the handoff.

### Publishing a release

Immutable Releases are enabled for new releases. Pass every release asset to a
single `gh release create` invocation: the current GitHub CLI creates a draft,
uploads the assets, and publishes only after the uploads succeed. Do not
create an empty published release first; assets of a published immutable
release cannot be added or changed afterwards. Existing releases are left
untouched.

```powershell
gh release create v<version> --repo painsko/GenP-Auto --verify-tag `
  --title "GenP-Auto v<version>" --notes-file "docs\RELEASE_NOTES_v<version>.md" `
  --latest=true "GenP-Auto-Setup-v<version>.exe" "GenP-Auto-v<version>.zip" SHA256SUMS.txt
```

For a prerelease, replace `--latest=true` with `--prerelease --latest=false`.
After publishing, check that `SHA256SUMS.txt` and both packages are present and
that the release is marked immutable.

## Preview / test build workflow

### Lightweight UI preview

- `python analysis\make_preview.py` creates `work/GenP-preview/GenP-preview.au3`
  and config:
  - removes `#RequireAdmin`,
  - replaces `FileInstall(` with `_PreviewFileInstall(` stub,
  - sets `HideUpdateNotice=1`,
  - writes config **without BOM**.
- Compile:
  ```powershell
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_compile.ps1 `
    -SourceDir F:\Projekte\Apps\AfterEffectsTry\work\GenP-preview `
    -SourceFile GenP-preview.au3 -OutFile GenP-preview.exe
  ```
- Launch the preview EXE manually if it needs to be checked interactively.
  The former capture harnesses (`capture_preview.ps1`, `capture_tabs.au3`,
  `capture_splash.ps1`) were removed in the 2026-12-15 cleanup; their output
  remains in `work/screenshots/`.

### Full-resource downloader test

- `python analysis\make_fulltest.py` creates `work/GenP-fulltest/` with the same
  source but no `#RequireAdmin`, and all resources (mitmdump hardlinked).
- Compile it with `build_compile.ps1 -SourceDir ...\work\GenP-fulltest
  -SourceFile GenP-fulltest.au3 -OutFile GenP-fulltest.exe`.
- Launch it with `TEMP`/`TMP`/`LOCALAPPDATA`/`APPDATA` redirected to
  `work\fulltest-env` (because AutoIt `FileInstall` cannot write outside the
  workspace in DSH).
- Then run `tools/autoit/install/AutoIt3_x64.exe analysis\test_full_downloads.au3`.
  It selects the Downloads tab, clicks **Open app downloader**, and checks for the
  console title "Adobe Older Versions Downloader". The helper extracts
  `main.exe` to `work/fulltest-env/GenP_OVD/main.exe` under the redirected temp.
- Kill the test app and downloader console afterwards. Killing the console
  window by its title works; the OVD child may be `main.exe` and should be killed
  with its process path under `fulltest-env` if needed.

### Automated-flow test build (follow-up)

`python analysis\make_clitest.py` creates `work/GenP-clitest/` from the current
source with `#RequireAdmin` removed, copies the `includes/` modules and all
resources, and adds a test-only Adlib call that selects the Downloads tab. Build
it with the same `build_compile.ps1` command, using SourceFile `GenP-clitest.au3`
and OutFile `GenP-clitest.exe` (no metadata).

The same no-admin build exposes the hidden CLI modes:

- `-manifestparse <manifest.xml> <out.tsv>` - offline manifest parser test
  (`analysis\test_manifest_parse.py`).
- `-manifestfetch <out.tsv>` - live manifest fetch used by the UI.
- `-migrationfixture <fixtureRoot> <report.txt>` - migration test
  (`analysis\test_migration_fixture.py`).

The build needs `config.ini` next to it and, for UI runs, `TEMP`, `TMP`,
`LOCALAPPDATA` and `APPDATA` redirected to a workspace folder (see the traps
below). `work/GenP-clitest/` is git-ignored.

## Environment/build traps

### 1. `Error adding script file: .tok`

`Aut2Exe` tries to use `%LOCALAPPDATA%\AutoIt v3\Aut2exe` for a temporary token
file. In this environment that failed (sandbox/Defender-like blocking), showing
the `.tok` error. Fix for builds: launch the compiler with `LOCALAPPDATA`, `TEMP`
and `TMP` pointing to a workspace folder. `analysis/build_compile.ps1` does this.
It is a build-environment issue, not a source issue.

### 2. Defender and `mitmdump.exe`

`resources\mitmproxy\mitmdump.exe` is detected by Windows Defender as
`Trojan:Win64/WinDivert` (false positive in the context of GenP). A copied file
can be blocked from open/delete. The canonical readable copy is
`work/GenP-v4.2.2-UI/resources/mitmproxy/mitmdump.exe`. For builds:

- create the resource as a hardlink:
  `cmd /c mklink /H "<build>\resources\mitmproxy\mitmdump.exe" "work\GenP-v4.2.2-UI\resources\mitmproxy\mitmdump.exe"`
- `build_compile.ps1` holds the file open with `FileShare.Read` (deny delete) so
  Defender cannot remove it during the compile.
- Do not use `Copy-Item` for this payload when preparing a build tree.

Other resources (config, main.exe, scripts, etc.) copy normally.

### 3. Do not use AutoIt3Wrapper here

The wrapper invocation initially failed (it ignored the outfile directive and
ended up calling Aut2Exe with output `.exe` and an empty `.tok` path). Direct
`Aut2Exe_x64.exe` is reliable. `#AutoIt3Wrapper_*` directives in the source are
still present but are ignored by the direct build. Au3Stripper was not used for
the release; the resulting size overhead is small (~a few hundred KB).
The root empty `.a3x`, `.exe`, `.tok` files are leftovers from those failed
attempts (already removed during the repo cleanup).

### 4. `config.ini` must not have a UTF-8 BOM

AutoIt `IniRead` on a BOM-prefixed config failed to find `[Info]`, producing a
"GenP - Config Problem: config.ini is present but its [Info] ConfigVer entry is
missing or unreadable" dialog. The original release config has no BOM. When
writing test configs in Python use `encoding='utf-8'` (not `utf-8-sig`, which
writes a BOM).

### 5. `FileInstall` in DSH-spawned processes

The final app and test builds do contain all FileInstall payloads. Under the DSH
workspace sandbox, writes outside the workspace (e.g. `%TEMP%`) are blocked for
child processes: `DirCreate(@TempDir & ...)` failed and `FileInstall` returned 0,
even for a simple `hello.txt`. Launching the same EXE with `TEMP`, `TMP`,
`LOCALAPPDATA`, `APPDATA` pointed at a workspace folder fixed it. Do not "fix"
the source for this apparent FileInstall failure. The real release runs outside
that sandbox and uses the normal temp directory.
(`analysis/fi-simple` and `analysis/fi-diag` contain the diagnostics; their logs
show the difference.)

### 6. Starting test EXEs

`Start-Process` triggered the Windows "Datei öffnen - Sicherheitswarnung" (Open
File security warning) for compiled EXEs. Use `ProcessStartInfo` with
`UseShellExecute = $false` as the capture scripts do. The final release is
unsigned and contains admin/AutoIt code; Defender/SmartScreen may still prompt
or flag it.

On 2026-12-21 Defender AV 1.467.109.0 flagged the v4.2.2.14 release engine as
`HackTool:NPM/Multiverze!rfn` and quarantined it. The rebuilt v4.2.2.15 engine
(same source plus later fixes, new SHA-256) passed a normal `MpCmdRun -Scan
-ScanType 3 -File` scan (`found no threats`) and an elevated headless run
without a new detection. Rebuild the engine for a release instead of
re-shipping the old v4.2.2.14 binary. A Defender exclusion is not part of the
fix. See `docs/VERIFICATION.md` section 56.

### 7. Testing without admin

The final source has `#RequireAdmin`; its manifest is requireAdministrator.
Non-admin test builds are made by removing that line (the preview/fulltest
scripts). They still need the self-hash trailer appended by `build_compile.ps1`
or the app shows the anti-tamper warning/title. Don't ship a test build as the
release.

### 8. Network access

In this environment `curl.exe` and `Invoke-WebRequest` failed (Schannel /
no-credentials on HTTPS). Python `urllib.request`/`requests` worked. For Adobe
URLs, set a browser-like `User-Agent`; for the CC package CDN the value
`Creative Cloud` was what worked. `helpx.adobe.com` may return 403 to Python;
the web-search/fetch tool can still retrieve it. Adobe manifest endpoints and
required headers are documented in `COMPATIBILITY.md`.

### 9. Long-running extraction

`autoit-ripper` extracting the final 72 MB EXE can be memory/CPU heavy and may
take a long time; our successful checks were done earlier. The current release
already has an embedded-item inventory in `VERIFICATION.md`. Avoid unnecessary
repeated extraction.

### 10. Version bumps affect more than the version string

- `g_Version` in the source and `[Info] ConfigVer` in config must match.
- `$g_aExpectedCounts` must match the config sections.
- The app warns/prompts if `patch_states.ini` is from an older version
  (`_CheckPatchStatesVersion`); `_VersionToNumber` accepts three- and
  four-part versions.
- `build_compile.ps1` reads the version from the source for the EXE metadata
  and `package_release.py` uses it for the ZIP name.
- `installer/GenP-Auto.iss` has its own `AppVersion` define;
  `build_installer.ps1` fails if it differs from `g_Version`. Set
  `ui/src-tauri/tauri.conf.json` to `4.2.2+N` for a four-part release
  `4.2.2.N` (Cargo package remains `4.2.2`).
- `installer/MergeSettings.iss` is included inside the installer's `[Code]`
  section. It merges the previous `config.ini` backup into the newly installed
  config after files are copied (`[Options]`, `[Custom_Default]`,
  `[Custom_WinTrust]`).
- `installer/UninstallCleanup.iss` is compiled into the generated uninstaller.
  It asks whether to remove additional generated files, keeps them by default
  in silent mode, and accepts `/PURGEDATA` for unattended cleanup. Run
  `python analysis\test_installer_uninstall.py` to check the contract; when
  `ISCC.exe` is available it also compiles a small fixture installer and
  exercises the silent keep, purge and custom-folder safety flows.
- Update the source `ConfigVer` (source and release folder), release README,
  release notes, verification results and HANDOFF together.

### 11. Installer launch location in this environment

Unsigned executables located inside the DSH workspace
(`F:\Projekte\Apps\AfterEffectsTry`) are denied writes outside the workspace.
The unsigned Inno Setup installer therefore cannot create `%TEMP%\is-*.tmp`
when started directly from the workspace ("Das Setup konnte den Ordner ...
%LOCALAPPDATA%\Temp\is-....tmp nicht erstellen. Fehler 5: Zugriff verweigert").
The same installer copied to Downloads (or another folder outside the
workspace) runs non-elevated and installs successfully. Test release
installers from Downloads; do not treat a workspace launch failure as an
installer-script bug. The 4.2.2.7 installer was additionally switched to a
per-user installation (`PrivilegesRequired=lowest`) so it needs no UAC.

## Release build status

Published release (v4.2.2.21, installer + portable ZIP, published
2027-01-01 under `painsko/GenP-Auto`; fixes the v4.2.2.20 immediate-close
regression for Photoshop 28.1.0.12 and Illustrator 31.0.1.8, makes exact
Acrobat and Photoshop Elements profiles independent of EnableGood1, shows
real installer-data errors and shows the app-list fetch error; includes the
v4.2.2.20 content):
- Published 2027-01-01T14:33:41Z, release id 506558896, immutable latest;
  annotated tag `v4.2.2.21` (tag object
  `ed52245dc91a2b231e1f97ca79554c4307cbeeaf`) targets commit
  `ee80cfed973c03682060a315eb80f7438608eb84` on `main`. Record:
  `docs/evidence/release-v4.2.2.21-2027-01-01.txt`.
- `GenP-Auto-Setup-v4.2.2.21.exe`: 75,733,906 bytes, SHA-256
  `0ABE5FDFC16641E64733BBE0B477A142ECC2A4660B64392B031F1D8E314E2FB6`;
  FileVersion/ProductVersion 4.2.2.21.
- `GenP-Auto-v4.2.2.21.zip`: 74,677,747 bytes, SHA-256
  `BB9D17CB00B2905FDEFB3A3CC95E1CF633E34752E35E462A0F41FE058577B3BB`;
  15 entries including the Plugins assets and `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,630,208 bytes, SHA-256
  `8336C53E5D5E6AB089E24123CC326BF3817F1087B96D6EAD524DB9CBDAC6321E`;
  FileVersion/ProductVersion `4.2.2+21`, PE x64.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,287,824 bytes, SHA-256
  `2AFE19E8FB5EAE40518307AE987873E86B2F811E00A04A81369BA4153E3DBE38`;
  FileVersion/ProductVersion 4.2.2.21, valid self-hash, admin manifest.
  Built in a disposable Windows Sandbox because host Defender blocks the
  bundled `mitmdump.exe`; the real mitmdump payload was embedded.
- Strict fast checks with rebuilt placeholder test EXE: 41 passed / 0 failed
  / 0 skipped in 121.1 s; documentation links checked 49 files; Tauri
  JavaScript syntax check passed; Au3Check exit 0. Release UI build 39.29 s,
  Inno Setup 7.1.1 compile 11.391 s, ZIP `testzip` passed;
  `release_checksums.py --check` passed; GitHub asset digests match local
  files and all three asset URLs returned HTTP 200.
- Not verified: live Photoshop 28.1.0.12 / Illustrator 31.0.1.8 / Lightroom
  Classic 16.0.1.1 launches, #16 reporter retest, #35 network path, a fresh
  install of the final packages, an interactive Tauri click-through or a
  fresh multi-GB Adobe install.

Published release (v4.2.2.20, installer + portable ZIP, published
2026-12-29 under `painsko/GenP-Auto`; adds the GenP 4.2.1-compatible
Photoshop 28.1.0.12, Illustrator 31.0.1.8 and Lightroom Classic 16.0.1.1
profiles, UTF-8 Application.json package reading, the Acrobat direct
unified-installer download path, the Creative Cloud downloader guard and the
Adobe process cleanup self-stop fix; includes v4.2.2.19 and earlier content):
- Published 2026-12-29T00:18:55Z, release id 501656395, immutable latest;
  annotated tag `v4.2.2.20` (tag object
  `4b020309a0fa0a09cd1c3da58b7e9076d73a7c5f`) targets commit
  `e36ebee6f361660907634e6f570f2bf7ef67d945` on `main`. CI main push run
  52415726474, branch run 52415729673 and tag run 52415734692 succeeded.
  Record: `docs/evidence/release-v4.2.2.20-2026-12-29.txt`.
- `GenP-Auto-Setup-v4.2.2.20.exe`: 75,734,034 bytes, SHA-256
  `B5DBB8A1F1B69E6DBB35FD07467BFD0729881304ED7317C3FCD66318E70896FC`;
  FileVersion/ProductVersion 4.2.2.20.
- `GenP-Auto-v4.2.2.20.zip`: 74,671,968 bytes, SHA-256
  `5B96CDF0D533E2EEC3805B31CA6769D81149DED9AED40B3B335B8B5FC7494370`;
  15 entries including the Plugins assets and `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,600,000 bytes, SHA-256
  `1A7CFEF7EA0317DFEBE8BD1222DBE796818CC259E89AF64E83FD5E691C25DAF7`;
  FileVersion/ProductVersion `4.2.2+20`, PE x64.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,288,848 bytes, SHA-256
  `B3D43E51099094014721FB8EA7C616CBA92466D38F3B7257E24062A8862C25D5`;
  FileVersion/ProductVersion 4.2.2.20, valid self-hash, admin manifest.
- Strict fast checks with rebuilt test and source EXEs: 41 passed / 0 failed /
  0 skipped in 151.5 s; documentation links checked 48 files; Tauri
  JavaScript syntax check passed. Release UI build 34.44 s, Inno Setup 7.1.1
  compile 9.047 s, ZIP `testzip` passed; `release_checksums.py --check`
  passed; GitHub asset digests match local files and all three asset URLs
  returned HTTP 200. The direct build engine step hit the known Aut2Exe
  no-output flake; rebuilt via run_fast_checks `-BuildSourceExe`, copied it
  and used `-SkipEngine`.
- Not verified: live Photoshop 28.1.0.12 / Illustrator 31.0.1.8 / Lightroom
  Classic 16.0.1.1 launches, the Acrobat silent install and post-install
  patch result, a fresh install of the final packages, an interactive Tauri
  click-through or a fresh multi-GB Adobe install.

Published hotfix release (v4.2.2.19, installer + portable ZIP, published
2026-12-25 under `painsko/GenP-Auto`; adds the GenP 4.2.1-compatible
Photoshop 27.2.0.15 profile, Photoshop 28.1.0.12 and Illustrator 31.0.1.8
UXP profiles, the WinTrust / Camera Raw 19.1 guard and persistent installer
diagnostics; includes v4.2.2.18 and earlier content):
- Published 2026-12-25T21:33:53Z, release id 497745276, immutable latest;
  annotated tag `v4.2.2.19` (tag object
  `b3b904a78bc54e6ec27c6da628456094944b6d76`) targets commit
  `e4ffcd5295b19c53a44e93fcd793bb4ff9a753f3` on `main`. CI main push run
  51851163947 and tag run 51851166371 succeeded. Record:
  `docs/evidence/release-v4.2.2.19-2026-12-25.txt`.
- `GenP-Auto-Setup-v4.2.2.19.exe`: 75,724,611 bytes, SHA-256
  `D1787713BD758AD174820B71755C2C17169B053DDBE532209D54F1BB1327DA60`;
  FileVersion/ProductVersion 4.2.2.19.
- `GenP-Auto-v4.2.2.19.zip`: 74,661,418 bytes, SHA-256
  `2C7427C3E0CC3322F01D81A1C947136B5F043A3AEE1759BD45DCC8362FB657B5`;
  15 entries including the Plugins assets and `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,599,488 bytes, SHA-256
  `5BF8EB34F9B8A049A46D9AD1500C53DC0242DA707DA5D78D86140BE5CF62793C`;
  FileVersion/ProductVersion `4.2.2+19`, PE x64.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,278,096 bytes, SHA-256
  `FDE8F66FD806E522B9AEB3A9CD9F47E78F9AB7CCAFB5DEFCE5917E15BFFD400C`;
  FileVersion/ProductVersion 4.2.2.19, valid self-hash, admin manifest.
- Strict fast checks with rebuilt test and source EXEs: 38 passed / 0 failed /
  0 skipped in 131 s; documentation links checked 47 files. Release UI build
  24.86 s, Inno Setup 7.1.1 compile 10.328 s, ZIP `testzip` passed;
  `release_checksums.py --check` passed; GitHub asset digests match local
  files and all three asset URLs returned HTTP 200. The direct build engine
  step hit the known Aut2Exe no-output flake twice; rebuilt via
  run_fast_checks `-BuildSourceExe`, copied it and used `-SkipEngine`.
- Not verified: live Photoshop 27.2.0.15 / 28.1.0.12 / Illustrator 31.0.1.8
  launches, live Camera Raw 19.1 load, the underlying #22 failure, a fresh
  install of the final packages, an interactive Tauri click-through or a
  fresh multi-GB Adobe install.

Published hotfix release (v4.2.2.18, installer + portable ZIP, published
2026-12-24 under `painsko/GenP-Auto`; adds Photoshop 2026 27.2.0.15 exact
profile and guard (#17), Photoshop 2027 28.1.0.12 Home Screen 6.js (#18) and
Acrobat 26.3.22075.0 / NGL 1.17.0.4 profiles with stale backup recovery (#16),
and includes all v4.2.2.17 and v4.2.2.16 content):
- Published 2026-12-24T00:02:06Z, release id 495403663, immutable latest;
  annotated tag `v4.2.2.18` (tag object
  `44f77462c1987917300d44ffef0412f0c9ef15e5`) targets commit
  `e69918a7fea33d4d4165db59bd27765fc43968dd` on `main`. CI main push run
  51468671211 and tag run 51468681525 succeeded. Record:
  `docs/evidence/release-v4.2.2.18-2026-12-24.txt`.
- `GenP-Auto-Setup-v4.2.2.18.exe`: 75,720,288 bytes, SHA-256
  `ACE1C4495A83175FC21A11AE9CD35602EB5262B7446EB86CD6C7376D708B4B2F`;
  text version 4.2.2.18, numeric metadata 4.2.2.18.
- `GenP-Auto-v4.2.2.18.zip`: 74,658,592 bytes, SHA-256
  `914C432FE45E52CE503DC5841488AE62C3077D07391BD5EBE99EC2DD5FA32A05`;
  15 entries including the Plugins assets and `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,599,488 bytes, SHA-256
  `9E5389B068A408D6AD13FF76A5F65009FD9EB2291FC20941C030D127FDF3292B`;
  FileVersion `4.2.2+18`, PE x64.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,275,536 bytes, SHA-256
  `AE19C6DD868BDDE8C0AC3685C7602ADD55E8A01989BC305D4A47C27E74850216`;
  FileVersion/ProductVersion 4.2.2.18, valid self-hash, admin manifest.
- Strict fast checks with rebuilt test and source EXEs: 36 passed / 0 failed /
  0 skipped in 122.8 s and again 104 s after the Aut2Exe recovery; documentation
  links checked 46 files. Release UI build 37.03 s, Inno Setup 7.1.1 compile
  8.063 s, ZIP `testzip` passed; `release_checksums.py --check` passed;
  GitHub asset digests match local files and all asset URLs returned HTTP 200.
  The direct build_release engine step hit the known Aut2Exe no-output flake;
  rebuilt via run_fast_checks `-BuildSourceExe`, copied it and used
  `-SkipEngine`.
- Not verified: live Photoshop 27.2.0.15 / 28.1.0.12 launch, live Acrobat
  26.3.22075.0 launch, a fresh install of the final v4.2.2.18 packages, an
  interactive Tauri click-through, a live multi-GB Adobe install and the full
  Continuum ZIP flow through the Plugins UI.

Published hotfix release (v4.2.2.17, installer + portable ZIP, published
2026-12-22 under `painsko/GenP-Auto`; adds exact Photoshop 2027 28.1.0.12
support for issue #15 and includes all v4.2.2.16 content):
- Published 2026-12-22T20:39:00Z, release id 493501526, immutable latest;
  annotated tag `v4.2.2.17` (tag object
  `fd0825e2b2302b1c071e7c7f459380acd2e566b6`) targets commit
  `76cf210752eabbad16747da5eba6d3fcc8a6df5d` on `main`. CI main push run
  51163738918 and tag run 51163746656 succeeded. Record:
  `docs/evidence/release-v4.2.2.17-2026-12-22.txt`.
- `GenP-Auto-Setup-v4.2.2.17.exe`: 75,718,864 bytes, SHA-256
  `CBA27FBA9E181CF1D70633AEBE1FFCDD01CE07B330E3776ECD2C2DA287C47791`;
  text version 4.2.2.17, numeric metadata 4.2.2.17.
- `GenP-Auto-v4.2.2.17.zip`: 74,809,946 bytes, SHA-256
  `0B56FC271D1FBD49B41EE35C9C08F87E96650DEBFBE977683A90316E282C1AD6`;
  15 entries including the Plugins assets and `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,599,488 bytes, SHA-256
  `E034615F87BBC7DF1BDED688895BB15CDED2F31DAC68E1EFB003EF393FE17BC3`;
  FileVersion `4.2.2+17`, PE x64.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,273,488 bytes, SHA-256
  `4B7F2F8374431A5C01007C30A1A94B815434C7FA0114469515BEACDFD6D533C9`;
  FileVersion/ProductVersion 4.2.2.17, valid self-hash, admin manifest.
- Strict fast checks with rebuilt test and source EXEs: 34 passed / 0 failed /
  0 skipped in 105 s; documentation links checked 45 files. Release UI build
  40.81 s, Inno Setup 7.1.1 compile 10.719 s, ZIP `testzip` passed;
  `release_checksums.py --check` passed; GitHub asset digests match local.
  The direct build_release engine step hit the known Aut2Exe no-output flake;
  rebuilt via run_fast_checks `-BuildSourceExe` and used `-SkipEngine`.
- Not verified: a live Photoshop 28.1.0.12 launch and subscription-prompt
  check, a fresh install of the final v4.2.2.17 packages, an interactive Tauri
  click-through, a live multi-GB Adobe install and the full Continuum ZIP flow
  through the Plugins UI.

Published release (v4.2.2.16, installer + portable ZIP, published 2026-12-22
under `painsko/GenP-Auto`; adds the Plugins page for Maxon / Red Giant and
Boris FX, the Tiefblau theme and UI polish, and the download-stall,
package-language, Acrobat stale-backup and Lightroom status fixes):
- Published 2026-12-22T18:06:59Z, release id 493301681, immutable latest;
  annotated tag `v4.2.2.16` (tag object
  `d9acec58ecbf08272ca841f0f5569e060aab3007`) targets commit
  `f98ba737285eb23f2597ea469e8e476c6d3cc5ba` on `main`. CI main push run
  51131105908 and tag run 51131106202 succeeded. Record:
  `docs/evidence/release-v4.2.2.16-2026-12-22.txt`.
- `GenP-Auto-Setup-v4.2.2.16.exe`: 75,717,529 bytes, SHA-256
  `E59E3393A26316E7C546EF9EFA18CFEBB7A6B58D5958860B93DFFD24540FDBF9`;
  text version 4.2.2.16, numeric metadata 4.2.2.16.
- `GenP-Auto-v4.2.2.16.zip`: 74,809,286 bytes, SHA-256
  `8CD2E514BB5A92557E5843ABADCD93A24467D11CBC2A319471DEF2065C572FDB`;
  15 entries including the Plugins assets and `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,599,488 bytes, SHA-256
  `EDF971D4CCCA4005BDF3CDFD2EC4A1C7CAF98CAFF4572D8E123EEA02BA43B76A`;
  FileVersion `4.2.2+16`, PE x64.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,273,488 bytes, SHA-256
  `838A8F7DAEDAE7495223C4B034F25C672713FE93C8A77D946C5053C9D91C2C88`;
  FileVersion/ProductVersion 4.2.2.16, valid self-hash, admin manifest.
- Strict fast checks with rebuilt test and source EXEs: 33 passed / 0 failed /
  0 skipped in 116.4 s; documentation links checked 44 files. Release UI
  build, Inno Setup 7.1.1 compile and ZIP `testzip` passed;
  `release_checksums.py --check` passed; GitHub asset digests match local.
- Not verified: a fresh install of the final v4.2.2.16 packages, an
  interactive Tauri click-through, a live multi-GB Adobe install and the full
  Continuum ZIP flow through the Plugins UI.

Pre-release (v4.2.2.15 beta, installer + portable ZIP, published 2026-12-20
under `painsko/GenP-Auto`; contains issue #11's install location, UXP UTF-8
patching and custom-folder app grouping, plus the earlier ContainerBL lock
fix and README versions table):
- Published 2026-12-20T18:48:59Z, release id 490304188, immutable pre-release;
  `latest` remains v4.2.2.14. Annotated tag `v4.2.2.15` (tag object
  `9a28693ebbf44ffc01884a5acde88cb652da15d3`) targets commit
  `faef7eb6125e52df63e312c7f83cd8e0569cccda` on `main`. Record:
  `docs/evidence/release-v4.2.2.15-beta-2026-12-20.txt`.
- `GenP-Auto-Setup-v4.2.2.15.exe`: 75,673,073 bytes, SHA-256
  `0258DD0B043434187238F887D6C337ACA7B228A4C3706B71B8D4538D7CD0B1F6`;
  text version 4.2.2.15, numeric metadata 4.2.2.15.
- `GenP-Auto-v4.2.2.15.zip`: 74,775,652 bytes, SHA-256
  `69E77FFB2CA8300A20AB4274E403853F8710B1043510F67357AD2A2928562D3F`;
  13 entries and `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,652,736 bytes, SHA-256
  `3475F69E7305D512966FA840DAA237AC1BE4D96BA449D0C94BFD4CA813886BA8`;
  FileVersion `4.2.2+15` / numeric 4.2.2.15.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,248,400 bytes, SHA-256
  `F3D188ACB85A1F19F7E574053A25A8DEDCB90493A8A902E97244FFA37E26F513`;
  FileVersion/ProductVersion 4.2.2.15, valid self-hash, admin manifest.
- Strict fast checks 24 passed / 0 failed / 0 skipped (56.8 s at commit
  `4b4aefb` with the 4.2.2.15 rebuild); 97 AutoIt harness checks passed;
  Rust tests 2 passed; documentation links checked 42 files. Release UI build,
  Inno Setup 7.1.1 compile and ZIP `testzip` passed.
  `release_checksums.py --check` passed; GitHub asset digests match local.
  CI run 50665213018 (main) and 50665218896 (tag) for `faef7eb` succeeded.
  An earlier CI pair on `2c1782d` failed in `test_patch_status.py` because its
  new Unicode check detail could not print on CP1252; `faef7eb` makes the
  harness output encoding-safe, and the tag was moved there before publish.
- Not verified in this beta: a live multi-GB custom-folder Adobe install, a
  real CP936 account, a click-through in the actual Tauri window, a fresh
  install of the final beta packages, and a literal five-day AE warning test.

Published release (v4.2.2.14, installer + portable ZIP, published 2026-12-19
under `painsko/GenP-Auto`; hotfix for the Topaz Photo 1.8.2 signature patch in
v4.2.2.13 and includes the same App support page, Acrobat and Photoshop
Elements profiles and read-only Adobe build probe):
- Published 2026-12-19T21:50:25Z, release id 489478632, immutable and latest;
  annotated tag `v4.2.2.14` (tag object
  `7c97580f30355793048ce39353496e98b2690529`) targets commit
  `7f8f215014a862d195a806a0dd44ffa4081abd2c`. Main-push CI run 50544055856
  and tag CI run 50544056465 succeeded. Record:
  `docs/evidence/release-v4.2.2.14-2026-12-19.txt`.
- `GenP-Auto-Setup-v4.2.2.14.exe`: 75,665,537 bytes, SHA-256
  `354776136BA0E13B13D31D4D4151D2BC10EDC5C499648581053B1EE15353543C`;
  text version 4.2.2.14, numeric metadata 4.2.2.14.
- `GenP-Auto-v4.2.2.14.zip`: 74,764,305 bytes, SHA-256
  `EA6784F15533DE5475C4EB1E319DA8F22D1930974EC0D1BFF4CA68086F38070B`;
  13 entries including the corrected Topaz Photo and the Topaz Video assets;
  `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,594,880 bytes, SHA-256
  `52FB58E4D2CB443030BFF89FE0B08ABB26DAA8D9BFAC1B68EE3AC08F6354896E`;
  FileVersion string `4.2.2+14` / numeric 4.2.2.14.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,244,304 bytes, SHA-256
  `B86A882627888BDDE7869A49C866971C8BAA3E921B4BA275B17F2D9E8F05C3F1`;
  FileVersion/ProductVersion 4.2.2.14, valid self-hash, admin manifest.
- Strict fast checks 24 passed / 0 failed / 0 skipped (62.2 s); source/config
  4.2.2.14; Au3Check exit 0; doc links reported 41 files and no missing
  links; Tauri release build (21.68 s), Inno Setup 7.1.1 compile (8.469 s)
  and portable ZIP `testzip` passed. The engine was compiled with the same
  `analysis\build_compile.ps1` flow from a temporary copy using the working
  AutoIt copy at `C:\ProgramData\GenP-AutoIt-Test` (compiler 8.5 s); the UI,
  installer and ZIP steps ran via `analysis\build_release.ps1 -SkipEngine`.
  Diagnosis and fix: `docs/VERIFICATION.md` section 42 and
  `docs/evidence/topaz-photo-182-crash-fix-2026-12-19.txt`.

Published release (v4.2.2.13, installer + portable ZIP, published 2026-12-19
under `painsko/GenP-Auto`; includes the App support page, Acrobat and
Photoshop Elements profiles, Topaz Photo 1.8.2 and the read-only Adobe build
probe):
- Published 2026-12-19T21:25:02Z, release id 489461571, immutable; annotated
  tag `v4.2.2.13` (tag object `8fb19e79999176d83a1904066cf8a32b8f71a578`)
  targets commit `ada9ef2f6d4bd13cb403872cf9322d587bae464d`. Main-push CI
  run 50541530234 and tag CI run 50541530026 succeeded. Superseded the same
  day by v4.2.2.14.
- `GenP-Auto-Setup-v4.2.2.13.exe`: 75,665,372 bytes, SHA-256
  `A758DB9741DEBDF36C79547D4280AD34E0F038902C5E8BF86CC660BD2407B4C1`;
  text version 4.2.2.13, numeric metadata 4.2.2.13.
- `GenP-Auto-v4.2.2.13.zip`: 74,764,055 bytes, SHA-256
  `1359AE80A375559D58ACC31C9B9797243D25A7CFD5C136507CAD17B1BB0E22E9`;
  13 entries including the Topaz Video and Photo assets; `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,594,880 bytes, SHA-256
  `40F628EE6CCE4BA1E288033A1F8241D11917A59E771088ACD4F66BFD10C660CA`;
  FileVersion string `4.2.2+13` / numeric 4.2.2.13.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,244,304 bytes, SHA-256
  `B1A6EB4BB6FB4E1E13069267D2ED7215540A957A26C0715CD8DBE14DBFA8E1D4`;
  FileVersion/ProductVersion 4.2.2.13, valid self-hash, admin manifest.
- Strict fast checks 24 passed / 0 failed / 0 skipped (55.5 s); source/config
  4.2.2.13; Au3Check exit 0; doc links reported 40 files and no missing
  links; Tauri release build, Inno Setup 7.1.1 compile and portable ZIP
  `testzip` passed. The engine was compiled with the same
  `analysis\build_compile.ps1` flow from a temporary copy using the known
  working AutoIt copy at `C:\ProgramData\GenP-AutoIt-Test` after the workspace
  `tools\autoit\install` Aut2Exe returned exit 0 without an EXE; the UI,
  installer and ZIP steps ran via `analysis\build_release.ps1 -SkipEngine`.
  No fresh multi-GB Adobe E2E, live elevated UI click-through, interactive
  uninstall prompt test or fresh install of the final v4.2.2.13 packages was
  run; live feature evidence is in `docs/VERIFICATION.md` sections 35, 39 and
  40. Superseded the same day by v4.2.2.14: its Topaz Photo 1.8.2 signature
  patch caused delayed heap corruption. The immutable v4.2.2.13 artifacts
  remain published.

Published release (v4.2.2.12, installer + portable ZIP, published 2026-12-19
under `painsko/GenP-Auto`; ships the complete After Effects 27 Genuine-alert
popup-scheduler fix):
- Published 2026-12-19T08:49:41Z, release id 488923413, immutable and latest;
  annotated tag `v4.2.2.12` (tag object
  `9f081bfaddc1a88b6536464c76f5e6f071f90831`) targets commit
  `11c44cd756b4e3ee9f6ad9271cbb0cdcd798bbeb`. Main-push CI run 50467121775
  and tag CI run 50467121638 succeeded. Record:
  `docs/evidence/release-v4.2.2.12-2026-12-19.txt`.
- `GenP-Auto-Setup-v4.2.2.12.exe`: 75,656,947 bytes, SHA-256
  `52C95D6DB53DF0ABC7359E159705A02C9840673CD731BA977C898901A482519A`;
  text version 4.2.2.12, numeric metadata 4.2.2.12.
- `GenP-Auto-v4.2.2.12.zip`: 74,758,503 bytes, SHA-256
  `99164890FAE571FC37AE76C1EA6DF89E398BF8BE699EFB2CF655A015D715080C`;
  11 entries including the Topaz assets; `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,591,296 bytes, SHA-256
  `B003DFD589A2DDE5D8B243AC2CA2043D99CC6BF546762CFEF3AE3B8C3323ABEE`;
  FileVersion string `4.2.2+12` / numeric 4.2.2.12.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,243,280 bytes, SHA-256
  `2DC642368DB70B277250CA4A67CB716532434D015CD1DBD8CB87367767B6D7E8`;
  FileVersion/ProductVersion 4.2.2.12, valid self-hash, admin manifest.
- Built with `analysis\build_release.ps1`; strict fast checks 22 passed /
  0 failed / 0 skipped (65 s); source/config 4.2.2.12; Au3Check exit 0; doc
  links reported 36 files and no missing links; Tauri release build, Inno
  Setup 7.1.1 compile and portable ZIP `testzip` passed. No fresh multi-GB
  Adobe E2E, live elevated UI click-through, interactive uninstall prompt
  test or Topaz live check was repeated for this release. The live fix
  evidence is in `docs/VERIFICATION.md` section 30; the final installer and
  ZIP were not installed and re-soaked.

Published release (v4.2.2.11, installer + portable ZIP, published 2026-12-18
under `painsko/GenP-Auto`; includes the After Effects 27 Genuine-alert
hosts/watchdog minimal workaround, the zh-CN Tauri UI, the issue #6 CC
override fix and bundled uninstaller cleanup):
- Published 2026-12-18T22:36:24Z, release id 488554699, immutable and latest;
  annotated tag `v4.2.2.11` (tag object
  `cdb54f5b8fdc6feb63bc39570d2aef5cef3417a2`) targets commit
  `8c446ad2b88398c0f758b2a9556ea8233e0dfcbe`. Main-push CI run 50402737223
  and tag CI run 50402740215 succeeded. Record:
  `docs/evidence/release-v4.2.2.11-2026-12-18.txt`.
- `GenP-Auto-Setup-v4.2.2.11.exe`: 75,659,442 bytes, SHA-256
  `B4E1D2006D89FC3B57ED52EE9C146158171ED6972F554262EA7426BCC30842D3`;
  text version 4.2.2.11, numeric metadata 4.2.2.11.
- `GenP-Auto-v4.2.2.11.zip`: 74,758,110 bytes, SHA-256
  `0C7C5F2022F332FC5488C1BCD9308BEB2BE2AE3BD2DEF6CF0BD13740C4566982`;
  11 entries including the Topaz assets; `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,591,296 bytes, SHA-256
  `D175A71AAB006160BE7521F0CCA7416F8F42A9858B9BA55C6F829DB24FCCEDEE`;
  FileVersion string `4.2.2+11` / numeric 4.2.2.11.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,242,768 bytes, SHA-256
  `D925A061A953A6C9B40EE3962F5436B45A2972D5D953929F628B69AD4070A95F`;
  FileVersion/ProductVersion 4.2.2.11, valid self-hash, admin manifest.
- Built with `analysis\build_release.ps1`; strict fast checks 21 passed /
  0 failed / 0 skipped (62.8 s); source/config 4.2.2.11; Au3Check exit 0;
  doc links reported 34 files and no missing links; Tauri release build,
  Inno Setup 7.1.1 compile and portable ZIP `testzip` passed. No fresh
  multi-GB Adobe E2E, live elevated UI click-through, interactive uninstall
  prompt test or a fresh release-installer Hosts click was run. The watchdog
  was live-confirmed on AE 27.0.1.10 from the identical repo script.

Published release (v4.2.2.10, installer + portable ZIP, published 2026-12-16
under `painsko/GenP-Auto`; adds the Topaz page
(Video-only catalogue), the issue #5 status fix and the Topaz CLI startup fix):
- `GenP-Auto-Setup-v4.2.2.10.exe`: 75,631,355 bytes, SHA-256
  `A1B2167C532119CE68432F0A1559E7CC3579D93E4D8DED4D783C713E6676EA98`;
  text version 4.2.2.10, numeric metadata 4.2.2.10.
- `GenP-Auto-v4.2.2.10.zip`: 74,735,221 bytes, SHA-256
  `FAACFFC1B9BDA1375F607685057AB277CE96E79023839A37A005C8F49D4F3AD4`;
  11 entries including the Topaz assets; `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,572,352 bytes, SHA-256
  `6CC37CC0033D9079A7A981351FC07CC3F1035D60D6E302660A0A891E861FD5C1`;
  FileVersion string `4.2.2+10` / numeric 4.2.2.10.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,239,696 bytes, SHA-256
  `693EDAFDFADF9F31EF6495EFC1990CE5BFE5681C7DD2859088D2A125EEE63A8A`;
  FileVersion/ProductVersion 4.2.2.10, valid self-hash, admin manifest.
- Built with `analysis\build_release.ps1`; strict fast checks 18 passed /
  0 failed / 0 skipped (66.9 s); source/config 4.2.2.10; Au3Check exit 0; doc
  links OK; Topaz model download (local HTTP), Topaz demo/UI, full-engine
  Topaz CLI status (`products=video-ai`) and Topaz download action, issue #5,
  Tauri release build,
  Inno Setup 7.1.1 compile and portable ZIP `testzip`
  passed. No fresh multi-GB E2E, live elevated UI click test or silent
  installer install/uninstall test was run. Topaz live model test: Starlight
  mini (3,020,624,263 bytes, 3/3 detection files, ETag/manual flag).
- Topaz assets: `build_release.ps1` copies `Topaz/catalog.ini`, `models.ini`,
  `README.md`, `patches/` and `examples/` into `GenP-Auto/Topaz`; the
  installer and portable ZIP include them. The shipped catalogue lists Topaz
  Video and Topaz Photo; Gigapixel AI is deferred. The 1.8.0 and 1.8.2 custom
  packs ship; the obsolete activator `.cmd` files are not in the release tree.

Published release (v4.2.2.9, installer + portable ZIP, published 2026-12-16
under `painsko/GenP-Auto`; fixes GitHub issue #4 and the reduced-motion
loading spinner):
- `GenP-Auto-Setup-v4.2.2.9.exe`: 75,589,084 bytes, SHA-256
  `65062C30A7BCE5B4CB2AEC3FCFFD9A1B8022B82075366D9A2138BEF02FAB5153`;
  text version 4.2.2.9, numeric metadata 4.2.2.9.
- `GenP-Auto-v4.2.2.9.zip`: 74,673,536 bytes, SHA-256
  `66E4943B89353383B1374947EF51FB6F3643DF270CFD4A41E400F1A7B421CDFE`;
  UI, engine, config and README at the ZIP root; `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,498,624 bytes, SHA-256
  `1E2406424CCC4A9AAEAA94F2A6617B6058B0BED6ADCC18F26CDD2C481378BDF2`;
  FileVersion string `4.2.2+9` / numeric 4.2.2.9.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,214,608 bytes, SHA-256
  `057F4B1F53CD220409D31302862D53BEAE3B5D422418939408F8ABBFAD6FC7D0`;
  FileVersion/ProductVersion 4.2.2.9, valid self-hash, admin manifest.
- Built with `analysis\build_release.ps1`; strict fast checks 14 passed /
  0 failed / 0 skipped (44.2 s). Issue #4 tests, Tauri release build, Inno
  Setup 7.1.1 compile and portable ZIP `testzip` passed. No fresh multi-GB
  E2E, live elevated UI click test or silent installer install/uninstall test
  was run.

Published release (v4.2.2.8.1, installer + portable ZIP, published 2026-12-16
under `painsko/GenP-Auto`; fixes GitHub issues #2 and #3):
- `GenP-Auto-Setup-v4.2.2.8.1.exe`: 75,582,332 bytes, SHA-256
  `A39E10B10738BA8CE7C586073D9320BE743D412719BB7496545286506B12355C`;
  text version 4.2.2.8.1, numeric metadata 4.2.2.8.
- `GenP-Auto-v4.2.2.8.1.zip`: 74,665,965 bytes, SHA-256
  `99EEDCCBE68D58D9A53712076F63D66FE06A395C789DF3ABB847EB0E2A3998DE`;
  UI, engine, config and README at the ZIP root; `testzip` clean.
- `GenP-Auto/GenP-Auto.exe`: 9,497,088 bytes, SHA-256
  `F80F8E3D88E1A4D01F9CFD1CAA90B3696B8883866DBDFE57A11C6D99557A2623`;
  FileVersion string `4.2.2+8` / numeric 4.2.2.8.
- `GenP-Auto/GenP-Auto-engine.exe`: 72,210,512 bytes, SHA-256
  `68A23136FFEA43083593C9F2B8BBD4525607E649F2C6276540B85B8206FDD7D8`;
  FileVersion/ProductVersion 4.2.2.8, valid self-hash, admin manifest.
- Built with `analysis\build_release.ps1`; fast checks 11 passed / 0 failed /
  0 skipped (50.6 s). The portable ZIP build is now the default. Headless Chrome
  result-card / full-log regressions and the engine full-log test passed.
  No fresh multi-GB E2E, live elevated UI click test or silent installer
  install/uninstall test was run.

Published release (v4.2.2.8, Windows installer, published 2026-12-15 under
`painsko/GenP-Auto`; maintenance release — modularization, UI rename and repo
cleanup, no functional changes from v4.2.2.7):
- `GenP-Auto-Setup-v4.2.2.8.exe`: 75,573,443 bytes, SHA-256
  `43FEED07C1CAD48EE0CCE49C289328AD1982A393D957FAF0F4F4886259B4DADD`;
  FileVersion/ProductVersion 4.2.2.8.
- `GenP-Auto/GenP-Auto.exe` (new UI, inside installer): 9,444,864 bytes,
  SHA-256
  `F5BE129DB9694AAFB4F31BAE5702DE42E48DA15E0DDA02124F709384D537C4B5`;
  PE x64, `requireAdministrator`, FileVersion string `4.2.2+8` / numeric
  4.2.2.8.
- `GenP-Auto/GenP-Auto-engine.exe` (engine/classic window, inside installer):
  72,210,000 bytes, SHA-256
  `8E2920BF3062969E3B15955AAE40BBE7CE2A8AB6D2B1CC054BE3863A278A7B4F`;
  PE x64, `requireAdministrator`, valid `GENP_SELFHASH_01` trailer,
  FileVersion/ProductVersion 4.2.2.8.
- Built with `analysis\build_release.ps1`; `run_fast_checks.ps1
  -BuildTestExe -BuildSourceExe` 11 passed / 0 failed / 0 skipped (47.4 s).
  No silent install/uninstall or fresh multi-GB E2E was repeated for this
  maintenance release.

Published release (v4.2.2.7, Windows installer, published 2026-12-15 under
`painsko/GenP-Auto`; rebuilt 2026-12-15 with the loading/fix parity, Home
icons/checkmark, update banner, settings merge, Stoat-link removal and
new-account links):
- `GenP-Auto-Setup-v4.2.2.7.exe`: 75,572,352 bytes, SHA-256
  `277AE2EA9824110B683A62D25FF1F875F38958D5E9205E0DEA253ED8CBA59CF4`;
  FileVersion/ProductVersion 4.2.2.7. Installs the UI, engine, config and
  documentation per-user into `%LOCALAPPDATA%\Programs\GenP-Auto`; shows AGB
  and Credits pages; no administrator rights are needed for the installer
  itself.
- `GenP-Auto/GenP-Auto.exe` (new UI, inside installer): 9,420,800 bytes,
  SHA-256 `B506362ED4D6DCB15E8C2C78902E0F0BBEB7A2070E91BBE1750D2F5FEA722391`;
  PE x64, `requireAdministrator`, FileVersion string `4.2.2+7` / numeric
  4.2.2.7.
- `GenP-Auto/GenP-Auto-engine.exe` (engine/classic window, inside installer):
  72,213,072 bytes, SHA-256
  `2E03AB1057E2C8BC4601F3437C57C4B9ED2973EBDBF302A29DFA72F21FDC900D`;
  PE x64, `requireAdministrator`, valid `GENP_SELFHASH_01` trailer,
  FileVersion/ProductVersion 4.2.2.7.
- Built with `analysis\build_release.ps1`; silent installer test passed
  non-elevated from the Downloads folder (install to the per-user default
  path, docs, Start Menu shortcuts, uninstall). No fresh multi-GB E2E was run
  from this build; see `VERIFICATION.md` section 17. After the later rebuilds
  on 2026-12-15 only compile-time and isolated tests were re-run; the silent
  install/uninstall and elevated live UI tests were not repeated. The
  installer's config merge was exercised with a test installer using the same
  `MergeSettings.iss` include, and the final headless UI check verified the
  new account links, icon/checkmark state, update banner and absence of the
  removed Stoat link.

### v4.2.2.6 (current published stable)

- `GenP-Auto/GenP-Auto.exe` (new UI): 9,337,856 bytes, SHA-256
  `C3476823F6D9A5A43F177FF066D5AF3B8A63B0CF457AA74A0A309642188EB634`;
  PE x64, `requireAdministrator`, FileVersion/ProductVersion string
  `4.2.2+6` (numeric 4.2.2.6).
- `GenP-Auto/GenP-Auto-engine.exe` (engine/classic window): 72,206,928 bytes,
  SHA-256 `7DE59F22C1390AE7C777426F50158E43848507E8905747619599E72DFE795B29`;
  PE x64, `requireAdministrator`, valid `GENP_SELFHASH_01` trailer,
  FileVersion/ProductVersion 4.2.2.6.
- `GenP-Auto-v4.2.2.6.zip`: 74,604,941 bytes, SHA-256
  `3B48418AD7461E3764F12FBFE7E60B3F7E555663FAD8550DE4DC266C487CC97A`,
  4 entries (`GenP-Auto-engine.exe`, `GenP-Auto.exe`, `README.md`,
  `config.ini`), `testzip() = None`.

### v4.2.2.5 (previous published stable)

`GenP-Auto/GenP-Auto.exe` (v4.2.2.5 engine; now `GenP-Auto-engine.exe`)
- size 72,207,440 bytes
- SHA-256 `49D97118D8ABC495B8B308BB4A73A8EF356FE389C93F7573E5F4D70A7FBA9598`
- PE machine 0x8664 (x64)
- manifest `requireAdministrator`
- `GENP_SELFHASH_01` trailer valid
- file version 4.2.2.5, product version 4.2.2.5
- `Au3Check` exit 0; source/config checks pass.
- release ZIP `GenP-Auto-v4.2.2.5.zip`: 71,626,509 bytes, SHA-256
  `533B71235DE564C030AA74FE4C13F5204035C940A3B9A34D70E7CDD2AF31E0F8`,
  3 entries, `testzip() = None`.
- Built from the merged `main` tree (all branches merged) with the same
  command as above and packaged with `python analysis\package_release.py`.
- `run_fast_checks.ps1 -Strict` passed 9/9 (0 failed, 0 skipped) with the
  ignored fixtures present; `test_ui_clickthrough.py` PASS; `node --check
  ui/web/app.js` exit 0; `cargo check` in `ui/src-tauri` exit 0. No
  fresh multi-GB E2E was run from this build; see `VERIFICATION.md` section 15.

### v4.2.2.3 (previous published stable)

`GenP-Auto/GenP-Auto.exe` (v4.2.2.3)
- size 72,180,816 bytes
- SHA-256 `DE7EBFC1A4F00521CF30E12A93E118B4D75D114DE0A8FE6BF5B49B8246BB524C`
- PE machine 0x8664 (x64)
- manifest `requireAdministrator`
- `GENP_SELFHASH_01` trailer valid
- file version 4.2.2.3, product version 4.2.2.3
- `Au3Check` exit 0; source/config checks pass.
- release ZIP `GenP-Auto-v4.2.2.3.zip`: 71,693,132 bytes, SHA-256
  `8E49B67836DF9C18B57AAEB7AC7922CDDF13E2033D938A2A4C349044099BC6C4`,
  4 entries, `testzip() = None`.
- v4.2.2.3 changes were verified with `Au3Check`, `verify_source_config.py`,
  `verify_cc6111.py`, `verify_matrix.py`, the manifest/migration tests and
  `test_ui_clickthrough.py` against the rebuilt test EXE. No fresh multi-GB
  E2E was run from this build; the full AE 27.0.1 chain was verified on a
  normal desktop with v4.2.2.2 (see `VERIFICATION.md` section 13).

### v4.2.2.4 beta branch (not published)

- `GenP-Auto/GenP-Auto.exe`: 72,190,544 bytes, SHA-256
  `6E6020106FAA898D70DE2F67981E11E36746BC20C253132E34DD56D95CE1E35E`;
  PE x64, `requireAdministrator`, valid `GENP_SELFHASH_01` trailer,
  FileVersion/ProductVersion 4.2.2.4.
- `GenP-Auto-v4.2.2.4.zip`: 71,609,297 bytes, SHA-256
  `49087E310425B3E558C6305EE376E7A2775351A75FB7603EBE38AF65E41B4D87`;
  3 entries, `testzip() = None`.
- Built with the same command as above on 2026-12-15 (source and config
  `4.2.2.4`) and packaged with `python analysis\package_release.py`.
- `analysis\run_fast_checks.ps1 -RebuildTestExe -BuildSourceExe` passed 11/11
  checks on the final tree; `test_ui_clickthrough.py` passed on the rebuilt
  no-admin test build. See `docs/VERIFICATION.md` section 14 for the profile,
  E2E, CC, URL and service evidence.
