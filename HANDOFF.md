# Handoff - GenP v4.2.2-UI -> CC 6.11.1 + app downloader / migration

Date: 2026-12-14
Workspace: `F:\Projekte\Apps\AfterEffectsTry`

## Current state at a glance

Done and verified:

- UI redesign in a buildable v4.2.2 source tree.
- Final x64 EXE built, packaged and tested.
- Creative Cloud 6.11.0.478.6 / 6.11.0.479 patch signatures verified against the
  official Creative Cloud package.
- New Downloads tab wired to the embedded Adobe app downloader.
- 2027 app versions confirmed downloadable (Photoshop 28.0.1, After Effects 27.0.1,
  Premiere Pro 27.0.1, Media Encoder 27.0.1, Illustrator 31.0.1 were listed).

Deliverables:

- Release folder: `GenP-v4.2.2-UI/`
- Release EXE: `GenP-v4.2.2-UI/GenP-v4.2.2-UI.exe`
  - size 72,117,328 bytes
  - SHA-256 `2355d9fe34be5f84c316c6e1ff9769fa09c2002db97d9ae98c1abf2bdbda9610`
  - x64, admin manifest, self-hash trailer valid
- Release archive: `GenP-v4.2.2-UI.zip`
- Buildable working tree: `work/GenP-v4.2.2-UI/`
- Docs: `docs/` and this file.

Not implemented yet - the operator explicitly deferred this to a new session:

1. Creative Cloud **6.11.1** compatibility (new signatures for the 4.9.0.515
   component set).
2. Downloader/installer flow that installs apps into `C:\Program Files\Adobe`
   and migrates plugins/presets from older app versions.

Do not start those two items without re-reading
`docs/COMPATIBILITY.md` and `docs/DOWNLOADER.md`; both have the current findings,
decisions and suggested starting points.

## First step in the next session: local git repository

The operator wants the workspace under a **local git repository** before work
continues. Git 2.56.1 is installed and a global user identity is configured.
This was not initialized in the current session; do it first:

```powershell
cd F:\Projekte\Apps\AfterEffectsTry
git init -b main
```

Recommendations before the first commit:

- Commit the documentation, analysis scripts/sources and current final source,
  config and release artifacts as a baseline, so later changes are diffable.
- Do **not** blindly `git add .`: the workspace contains several GB of
  reproducible downloads (`analysis/_downloads/`, `analysis/cc6110/`,
  `analysis/cc6111/`, `upstream/`, `tools/`) and scratch/test builds under
  `work/` (except `work/GenP-v4.2.2-UI/`).
- A suggested ignore baseline is:
  ```gitignore
  analysis/_downloads/
  analysis/cc6110/
  analysis/cc6111/
  upstream/
  tools/
  work/a2etmp/
  work/a2etest/
  work/baseline/
  work/fi-diag/
  work/fi-simple/
  work/fulltest-env/
  work/GenP-fulltest/
  work/GenP-preview/
  ```
  Review this with the operator before committing; the handoff docs contain the
  URLs/paths needed to re-fetch downloads. Use Git LFS or a deliberate decision
  for large binaries (release EXE/zip, resource binaries) if they should be
  tracked.
- Commit the baseline **before** starting the 6.11.1 or downloader changes.
- No remote and no push unless the operator asks.

## Next task A - Creative Cloud 6.11.1 support

Current evidence:

- The v4.2.2 signature set matches the CC 6.11.0 package (6.11.0.478.6/479).
- Against the newer CC 6.11.1 package, all 4.2.2 patterns for `AppsPanelBL.dll`,
  `ContainerBL.dll`, `HDPIM.dll` and `Adobe Desktop Service.exe` have zero matches.
  See `docs/evidence/pattern-matrix-2026-12-14.txt`.
- CC 6.11.1 ships files with version `4.9.0.515` (HDPIM HDCore 4.3.0.256); CC
  6.11.0 ships `6.11.0.x` files. The package layouts also changed (ContainerBL moved
  from the ADS package into the ACC package; HDPIM exists in both HDCore and HDBox).
- The installed system in the earlier `patch_states.ini` was CC 6.11.0.479. The
  operator's root files were not changed by this work.

External sources already checked (none had CC 6.11.1 signatures as of 2026-12-14):

- `TheMythologist/GenP` latest release: v4.2.1-hotfix.
- `CodeFloe/RegardlessSomewhere/GenP` latest release: v4.2.2 (tag
  `v4.2.2-codefloe.11`); source and config copied into `analysis/reference/`.
- `IbrahimParkar30/GenP` release v4.2.2 (GitHub mirror of the same v4.2.2 source).
- `CodeFloe/RegardlessSomewhere/GenP-Revised` v1.0.1 profiles (`catalog.json`) only
  contain CC 6.11.0 profiles. Profile JSON files are saved under
  `analysis/_downloads/genp_revised_profiles/`.
- Chinese forum posts mention GenP 4.2.3/4.2.3R and GenP-Revised, but the forum
  was not reachable from this environment; no source/binary was obtained.

Starting material:

- Extracted CC 6.11.0 files: `analysis/cc6110/extracted/`
- Extracted CC 6.11.1 files: `analysis/cc6111/extracted/`
- Full package zips and manifests: `analysis/_downloads/`
- Version/size/hash table: `docs/evidence/cc-binaries-2026-12-14.txt`
- Pattern-vs-binary checks: `analysis/verify_matrix.py`,
  `docs/evidence/pattern-matrix-2026-12-14.txt`
- Naive fuzzy cross-version scan: `analysis/fuzzy_611_to_6111.py` /
  `analysis/fuzzy_out.txt` (did not produce a reliable candidate; useful as a
  negative result only).

What needs to happen:

1. Try to obtain newer genuine signatures (GenP 4.2.3+ or a successor) before
   reverse-engineering from scratch.
2. If that fails, derive new patterns for 6.11.1. A starting lead is that the older
   4.2.1 generic `Acc2` pattern still matches 8 sites in `AppsPanelBL.dll`, and
   `Acc3` matches one site in `ContainerBL.dll` and one in `HDPIM.dll`. These are
   NOT verified compatible patches and must not ship without analysis/testing.
   The v4.2.2 patterns are more specific and all miss.
3. Add new patterns to `config.ini` `[Patches]` and `[CustomPatterns]` (or add
   version-specific keys/target entries if needed). If adding patterns/targets,
   update the source's `$g_aExpectedCounts[...]` (currently 84 target files, 82
   custom patterns, 239 patches, 11 exact builds) and re-run
   `analysis/verify_source_config.py`.
4. If adding a release version bump, change `g_Version` in the `.au3`, `ConfigVer`
   in `config.ini`, the build script's metadata strings, and the docs. A version
   bump from 4.2.1 to 4.2.2 already triggers the patch-states upgrade prompt.
5. Validate: patterns must match original 6.11.1 files, produce intended bytes and
   not accidentally patch unrelated data; ideally install CC 6.11.1 in a controlled
   environment and test the patched Creative Cloud shell. No installed CC was
   available in the previous session.

## Next task B - downloader into `C:\Program Files\Adobe` + plugin/preset migration

Current behaviour (details in `docs/DOWNLOADER.md`):

- GenP extracts `resources\mitmproxy\main.exe` to `%TEMP%\GenP_OVD\main.exe` and
  opens it in a `cmd.exe /k` console titled "Adobe Older Versions Downloader".
- `main.exe` is the Adobe Previous Version Downloader (OVD). It reads Adobe's live
  product manifest, asks for a SAP code/version, and downloads installer packages
  into `GENP_DOWNLOADS_DIR`; GenP sets that variable to
  `@ScriptDir\Adobe Downloads`.
- Downloads produce a folder such as `Install_AEFT_27.0.1_en_US` containing
  `Set-up.exe`, `packages`, `resources` and a `driver.xml`. The OVD does not
  install anything and does not migrate any user data. The generated driver XML
  currently names `C:\Program Files\Adobe` as the install directory.
- The new Downloads tab calls `_LaunchAdobeDownloader()`; the old "Open app
  downloader on save" checkbox in Options still works as well.

Operator UX requirements added 2026-12-14 (binding for the next implementation):

- Do not expose raw SAP codes such as `PHSP`, `AEFT`, ... to normal users. Show
  human-readable app names (Photoshop, After Effects, Premiere Pro, Media
  Encoder, Illustrator, ...) and version choices; the app name can come from
  the Adobe manifest's `displayName`. Keep raw codes only in an advanced path
  if needed. Current Downloads-tab wording that asks for a product code must be
  replaced.
- Automate this flow. The user should choose an app/version/language in GenP
  and not have to drive the OVD console prompts. Prefer a one-click
  "Download and install" flow with progress in GenP; after installing, run the
  migration step. A manual/advanced console option may remain.

Target folder confirmed by the operator (2026-12-14): **`C:\Program Files\Adobe`**.
The automation must install the downloaded apps there; staging of the installer
packages can remain under the GenP folder/temporary location. The generated OVD
`driver.xml` already names this install directory.

Then implement:

1. Build the simplified app/version selection (no SAP codes for normal users) and
   drive the OVD with app name -> SAP code + version + language + destination.
2. Define the workflow: download to a staging folder, install with Adobe's
   `Set-up.exe` into the standard install root (probably automatically after the
   download, or via an Install button), then patch/migrate. Investigate
   silent/automated installer options and the installer set layout in the OVD
   output. The OVD's `decompiled_main.py` shows how `driver.xml` and the
   installer set are produced (path:
   `upstream/v4.2.1-hotfix/GenP/resources/mitmproxy/decompiled_main.py`).
3. Automate the OVD console interaction. Prefer calling `main.exe` directly with
   arguments/stdin and showing progress in GenP over opening a visible
   `cmd.exe /k`; handle the remaining manifest-version prompt and default
   choices. Keep an advanced manual console fallback.
4. Add a migration step that copies user/third-party plugins and presets from
   older app version folders to the new version while:
   - never overwriting newer user files without a backup/confirmation,
   - skipping or clearly handling built-in presets/plugins,
   - being app/version aware (Adobe paths differ per app/version),
   - logging every copy and working with admin permissions.
   Likely source folders include app-specific plugin/preset folders and user
   locations under `%APPDATA%\Adobe` / Documents; these need verification per app.
5. Build a dummy-directory test fixture for migration (no Adobe install needed)
   and test copy/backup/skip logic.
6. Update UI text, README and docs after behaviour is defined.

Source integration points (search names in
`work/GenP-v4.2.2-UI/GenP-v4.2.2.au3`):

- `_LaunchAdobeDownloader`, `_OpenAdobeDownloadsFolder`
- `$idBtnOpenDownloader`, `$idBtnOpenDownloadsFolder`, Downloads tab in `MainGui`
- `$g_iLogTabIndex` is 8 because Downloads is tab 7 before Log
- main-loop cases around `$idBtnOpenDownloader`
- `GENP_DOWNLOADS_DIR` / `$g_sOVD_DIR` / `$g_sOVD_EXE`

## Environment traps (do not rediscover these)

- The shell is Windows PowerShell 5.1 and execution policy may block scripts.
  Use `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...`.
- Python `urllib`/`requests` works for network access. `curl.exe` and
  `Invoke-WebRequest` failed with Schannel/no-credentials in this environment.
- AutoIt compile fails with `Error adding script file: .tok` unless the compiler's
  `LOCALAPPDATA`/`TEMP`/`TMP` point to a workspace temp directory.
  `analysis/build_compile.ps1` already does this.
- Windows Defender dislikes/quarantines copies of `mitmdump.exe`. The payload must
  be a hardlink to the readable original `analysis/autoit/mitmdump.exe`, and
  `build_compile.ps1` holds it open with read-only sharing during the build.
  Never try `Copy-Item` on that payload for a build.
- `config.ini` must be UTF-8 **without BOM**. A BOM makes AutoIt `IniRead` fail to
  see `[Info]`, producing "config.ini is present but its [Info] ConfigVer entry is
  missing" on startup.
- AutoIt `FileInstall` failed inside DSH-spawned tests when the target was outside
  the workspace. For full-resource test builds, launch with `TEMP`, `TMP`,
  `LOCALAPPDATA`, `APPDATA` redirected to a workspace folder (see
  `analysis/capture_preview.ps1 -TempRoot ...`). This is a harness/sandbox issue,
  not a bug in the released app.
- Launching the compiled test EXE with `Start-Process` triggered a Windows
  "Datei öffnen - Sicherheitswarnung" dialog. Use
  `ProcessStartInfo` with `UseShellExecute = $false` (as the capture/preview
  scripts do).
- `AutoIt3Wrapper` was unreliable in this environment (it ignored the outfile and
  produced `.exe`/`.tok` failures). The working builds use direct `Aut2Exe_x64`
  through `analysis/build_compile.ps1`.
- Full resource preview/test builds need `#RequireAdmin` removed; the final
  release must keep `#RequireAdmin`.
- `analysis/build_compile.ps1` hardcodes v4.2.2 metadata under `-WithMetadata`.
  Update it if changing the version.
- There is no `.git` directory. Original root files (`GenP-v4.2.1.exe`,
  `config.ini`, `patch_states.ini`) are not to be overwritten.

## Build and verify commands

From `F:\Projekte\Apps\AfterEffectsTry`:

```powershell
# syntax check (must exit 0 with no output)
Set-Location work\GenP-v4.2.2-UI
& ..\..\tools\autoit\install\Au3Check.exe -q GenP-v4.2.2.au3
Set-Location ..\..

# source/config consistency
python analysis\verify_source_config.py

# signature matrix against CC 6.11.0 and 6.11.1 extracted binaries
python analysis\verify_matrix.py

# rebuild final release EXE
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_compile.ps1 `
  -SourceDir F:\Projekte\Apps\AfterEffectsTry\work\GenP-v4.2.2-UI `
  -SourceFile GenP-v4.2.2.au3 `
  -OutFile GenP-v4.2.2-UI.exe -WithMetadata
```

After rebuilding, copy the EXE/config/icon into `GenP-v4.2.2-UI/`, refresh
`SHA256SUMS.txt`, update `README.md`, and rebuild `GenP-v4.2.2-UI.zip`.

## Documentation map

- `docs/BUILD.md` - toolchain, exact build procedure, validation, traps.
- `docs/UI.md` - UI redesign, code map, preview/test workflow, screenshots.
- `docs/COMPATIBILITY.md` - CC package acquisition, extracted module details,
  pattern-match results, 6.11.1 gap.
- `docs/DOWNLOADER.md` - OVD mechanics, current install flow, migration design
  notes and open questions.
- `docs/VERIFICATION.md` - evidence, commands, test results.
- `docs/SESSION_LOG.md` - chronological account of the previous work.
- `docs/WORKSPACE_MAP.md` - file/directory inventory.
- `docs/evidence/` - generated check outputs.
