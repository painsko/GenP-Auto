# Workspace map

Last checked: 2026-12-15.

Approximate sizes are volatile. At this snapshot the published
installer `GenP-Auto-Setup-v4.2.2.7.exe` is 75,572,352 bytes; research/test
downloads under `analysis/` and `work/` are untracked. On 2026-12-15 large
re-downloadable archives, duplicate Adobe installer trees, build caches and
scratch screenshots were removed; the strict-check fixtures
(`analysis/cc6110`, `analysis/cc6111`,
`analysis/reference/genp-4.2.2-release`, `analysis/_downloads/manifest_v6.xml`)
remain.

## Root

| Path | Purpose |
|---|---|
| `README.md` | User-facing project overview: download, quick start, features, repo layout. |
| `HANDOFF.md` | Next-session handoff. |
| `docs/` | Full documentation and generated evidence. |
| `GenP-Auto/` | Final release folder - runtime files only (new UI EXE, engine EXE, `config.ini`, `README.md`). |
| `ui/` | Tauri 2 desktop UI (Home, Install, Options, Pop-up fixes, Help, Log): `ui/web/` HTML/CSS/JS ES modules, `ui/src-tauri/` Rust bridge; built with Cargo and shipped as `GenP-Auto/GenP-Auto.exe`. |
| `installer/` | Inno Setup 7 installer script, `MergeSettings.iss` (upgrade settings merge) and the AGB/Credits texts (German and English). |
| `work/GenP-v4.2.2-UI/` | Buildable source and resources used to produce the release. |
| `config.ini` | Pre-existing local deletion (`git status` `D`); original 4.2.1 config. Do not restore/stage without the operator. |
| `patch_states.ini` | Pre-existing local deletion; original patch state for Creative Cloud v6.11.0.479. Do not restore/stage without the operator. |
| `analysis/` | Research, decompiled sources, downloads, reference repos, verification scripts. |
| `tools/` | AutoIt 3.3.16.1, SciTE/AutoIt3Wrapper, Au3Stripper, Inno Setup 7 (installer compiler). |
| `upstream/` | Extracted `TheMythologist/GenP` repository, including the clean v4.2.1-hotfix source. |
| `work/` | Final working source and research screenshots; scratch/test builds are recreated by scripts under `analysis/`. |

A local git repository now exists (`.git`, branch `main`). The baseline commit
`bce97ae` contains the pre-follow-up state; later commits add the 6.11.1
fallback, automated downloads/installs, migration, the v4.2.2.4 candidate and
the merged Tauri 2 redesign. The repository now has a single worktree:
`F:\Projekte\Apps\AfterEffectsTry` on `main`. `beta` and the Tauri UI redesign branch were
merged into `main` for v4.2.2.5 and their local branches/worktrees were removed
after the release (`origin/beta` still exists as a stale remote branch).
Reproducible downloads, extracted packages, compiler tools and test
The `GenP-Auto/` folder holds the installer inputs; `installer/GenP-Auto.iss`
packages them and installs the README/AGB/Credits into `docs\` in the install
folder. The final release binaries
(`GenP-Auto/GenP-Auto.exe`, `GenP-Auto/GenP-Auto-engine.exe`,
root `GenP-Auto-Setup-v4.2.2.7.exe`) and build outputs
are untracked/git-ignored; the release binaries are published as GitHub
Release assets. `GenP-Auto/` keeps the four runtime files (UI, engine,
`config.ini`, short user README). Older release ZIPs are published on GitHub.
The latest raw sandbox E2E
results are in `work/e2e-results/` (untracked); committed evidence is in
`docs/evidence/`.

## Release folder

`GenP-Auto/` (runtime files + short user README). The local folder was rebuilt
on 2026-12-15 from the modularized working source; it is **not** the published
release. The installer build was verified against it and the published
`GenP-Auto-Setup-v4.2.2.7.exe` was restored afterwards.

- `GenP-Auto.exe` - 9,444,864 bytes (local working build), v4.2.2.7, Tauri 2
  default UI, x64, `requireAdministrator`; the Skull icon is embedded.
- `GenP-Auto-engine.exe` - 72,210,000 bytes (local working build), v4.2.2.7,
  x64, admin manifest, self-hash trailer; the AutoIt engine and classic window.
- `config.ini` - 4.2.2.7 config (57,949 bytes) with 91 custom patterns,
  16 exact builds and 241 patches.
- `README.md` - quick start, notes and credits for end users.

Developer documentation, checksums and screenshots are not part of the release;
they stay in the repository (`docs/`, `work/screenshots/`).
Current UI preview: `work/screenshots/update-detected-preview.png` (simulated
newer release in the demo backend).

Hashes of the local working builds:
- UI: `01B708F8358FD53FD0EFB891CAE3210A89816412A602E1E5DCDDB45A32D6B756`
- Engine: `C7509BF15E70079D374F652FE27203720296A2383A5F9C416A1FD2CB90759C7C`

Published v4.2.2.7 release assets (GitHub):
- UI: `B506362ED4D6DCB15E8C2C78902E0F0BBEB7A2070E91BBE1750D2F5FEA722391`
- Engine: `2E03AB1057E2C8BC4601F3437C57C4B9ED2973EBDBF302A29DFA72F21FDC900D`

## work/

### `work/GenP-v4.2.2-UI/` - keep

- `GenP-v4.2.2.au3` - engine entry source (directives, all globals, top-level
  initialisation, main loop and the include list).
- `includes/` - engine modules split from the former monolith on 2026-12-15:
  config-state, diagnostics, ui-classic, patch-engine, patch-profiles,
  system-cleanup, popup-hosts, popup-proxy, popup-firewall, popup-wintrust,
  popup-ags, update-check, download-install, migration, ui-cli. The former
  `GenP-adobeApps.au3` no longer exists. Hidden helper modes (`-manifestparse`,
  `-manifestfetch`, `-migrationfixture`, `-dlplanbytes`, `-dlfindws`) live in
  `includes/download-install.au3`, `includes/migration.au3` and
  `includes/ui-cli.au3`.
- `GenP-v4.2.2.orig.au3` - the unmodified v4.2.2 source backup (before UI
  changes).
- `config.ini`, `Skull.ico`, `upx.exe`, `wintrust.dll` (patched bundled copy).
- `resources/` - all embedded resources, including the Lightroom guard binary and
  `mitmdump.exe` hardlinked to `analysis/autoit/mitmdump.exe` (do not replace the
  hardlink with a copied file; Defender may block it).
- `au3check.log` - final Au3Check run record (exit code 0, no output).

### Disposable/test directories

The scratch and test trees (`GenP-preview`, `GenP-fulltest`, `GenP-clitest`,
`fulltest-env`, `clitest-env`, `clitest-shots`, `baseline`, `mig-fixture*`,
`a2etmp`, `a2etest`, `fi-diag`, `fi-simple`, migration reports) were removed in
the final cleanup. They are git-ignored and recreated by the scripts under
`analysis/` (`make_preview.py`, `make_fulltest.py`, `make_clitest.py`, and the
test scripts). `work/screenshots/` remains as the screenshot archive.

## analysis/

### Original decompilation (`analysis/autoit/`, `analysis/README.md`)

The starting point before this agent work was a recovery of the original
`GenP-v4.2.1.exe` AutoIt payload using `autoit-ripper`. `analysis/README.md` has
the provenance (SHA-256, EA06 encoding, official release match).

Important files:

- `analysis/autoit/script.au3` - full recovered v4.2.1 script (12,003 lines).
- `analysis/autoit/GenP-core.au3` - GenP code slice (from the main code onward).
- `analysis/autoit/config.ini` - embedded release config.
- `analysis/autoit/main.exe`, `mitmdump.exe`, `wintrust.dll`, `upx.exe`,
  `ccx-start-10.8.1.zip`, `mitmproxy_genuine_fullguard.py`,
  `UpdateHostsFile.ps1`, `RemoveGudeLogs.ps1` - extracted embedded resources.
- `analysis/extract_genp.py` - reproduction script for the extraction.

### Downloaded sources and packages (`analysis/_downloads/`)

The large installers and source archives below were removed in the 2026-12-15
cleanup and can be re-fetched with `analysis/fetch_assets.py`. The manifests
and `genp_revised_profiles/` remain as strict-check/research fixtures.

| File / directory | Notes |
|---|---|
| `GenP-v4.2.1-hotfix.zip` (~205 MB) | GitHub tag archive from TheMythologist/GenP. |
| `GenP.v4.2.2.zip` (~66 MB) | IbrahimParkar30/GenP v4.2.2 release bundle containing the actual `v4.2.2/GenP/GenP-v4.2.2.au3`, config and resources. |
| `GenP-4.2.2-source.zip` (~3.7 MB) | GitHub tag source archive; contains a nested `GenP-main.zip` of older content, not the newest source. |
| `GenP-v4.2.2-codefloe.11-src.zip` (~271 MB) | CodeFloe repository archive at the v4.2.2-codefloe.11 tag; source differs only in repo scaffolding, config/source match GitHub 4.2.2. |
| `autoit-v3.3.16.1.zip`, `SciTE4AutoIt3_Portable.zip` | AutoIt toolchain. |
| `ACCCx6_11_0_478_6.zip` (~311 MB) | Official Creative Cloud Desktop 6.11.0.478.6 standalone package. |
| `ACCCx4_9_0_515.zip` (~326 MB) | Creative Cloud 6.11.1 package fetched from the live KCCC manifest; components 4.9.0.515. |
| `Creative_Cloud_Set-Up.exe`, `Creative_Cloud_Set-Up_latest.exe` | Adobe online installer stubs (2.1 MB / 3.2 MB). |
| `manifest_v6.xml`, `kccc_..._manifest.xml` | Saved Adobe product/product manifests. |
| `genp_revised_profiles/` | Four JSON profile files fetched from the GenP-Revised repository (`catalog.json`, `reviewed-build-profiles.json`, `reviewed-beta-profiles.json`, `uxp-license-profiles.json`). CC profiles cover 6.11.0 only. |
| `GenP...` other names | Various working-source comparisons downloaded while choosing a base. |

### Extracted Creative Cloud packages

- `analysis/cc6110/` and `analysis/cc6111/` contain outer-package PIM archives
  (`*.pima`), PIM metadata (`*.pimx`) and relevant extracted binaries under
  `extracted/`. File names encode the package path and original file name.
- Binary metadata/hashes: `docs/evidence/cc-binaries-2026-12-14.txt`.

### Reference repos (`analysis/reference/`)

Only `genp-4.2.2-release/` remains after the cleanup (used by the strict
checks); the other fetched clones below were removed and can be re-fetched.

- `genp-codefloe-11/` - CodeFloe `GenP` tag, including the clean v4.2.2 source.
- `genp-4.2.2-release/` - extracted GitHub v4.2.2 release bundle.
- `genp-4.2.2-main/`, `genp-4.2.2-src/`, `genp-curious/`,
  `adobe-patch-audit/`, `genp-abdulhai/` - other fetched references/older
  archives; not used directly for the final build.

### Scripts in `analysis/`

| Script | Purpose |
|---|---|
| `build_compile.ps1` | Working direct-`Aut2Exe_x64` build. Handles temp redirection, mitmdump protection, optional v4.2.2 metadata and self-hash trailer. |
| `modify_genp_ui.py` | One-shot transform that inserts the new UI helpers/MainGui and other UI edits into the v4.2.2 source. Re-running it is not safe once source has diverged. |
| `ui_new_maingui.au3` | The helper + new `MainGui` code block used by `modify_genp_ui.py`. |
| `make_preview.py` | Creates a lightweight preview source (no `#RequireAdmin`, `FileInstall` stubbed, config without BOM/HideUpdateNotice=1). |
| `make_fulltest.py` | Creates the full-resource test source (no `#RequireAdmin`, real resources). |
| `build_compile.ps1 -WithMetadata` | Adds v4.2.2 version info (fixed strings). |
| `capture_preview.ps1`, `capture_splash.ps1` | Start test builds with `UseShellExecute=$false` and save window screenshots; `capture_preview.ps1 -TempRoot` redirects TEMP/APPDATA for full-resource tests. |
| `capture_tabs.au3`, `capture_tabs.ps1` | AutoIt/UIAutomation tab screenshot harnesses; AutoIt harness successfully captured all nine tabs. |
| `test_full_downloads.au3` | Clicks the Downloads tab/button and checks for the downloader console. |
| `test_downloads.au3`, `debug_downloads.au3` | Preview/debug variants of downloader button testing. |
| `verify_source_config.py` | Checks version, expected section counts and pattern references. |
| `verify_cc6111.py` | Checks the version-specific 6.11.1 fallback keys, hit counts, SHA-256 profiles and 6.11.0 regression. |
| `cc6111_generic_patch.py` | Applies the `Acc2`/`Acc3` fallback like GenP and prints original/patched hashes. |
| `cc_generic_compare.py` | Compares generic v4.2.1 and specific v4.2.2 CC patterns across both packages. |
| `make_clitest.py` | Creates the no-admin full-resource test build with the hidden CLI modes and an auto-selected Downloads tab. |
| `test_migration_fixture.py` | Synthetic old/new After Effects tree test for copy/backup/skip/dry-run migration behavior. |
| `test_manifest_parse.py` | Offline manifest-helper test against the saved Adobe v6 manifest. |
| `test_ui_clickthrough.py` | Real-mouse UI regression test for the Downloads dropdowns/header-link hit-testing fix. |
| `verify_matrix.py` | Applies the GenP pattern-match logic across 4.2.1/4.2.2 configs and CC 6.11.0/6.11.1 extracted files. |
| `verify_patterns.py`, `verify_patterns_422.py` | Earlier, fixed-target verification scripts. Note `verify_patterns_422.py` still targets `analysis/cc6111/extracted`. |
| `cc_manifest_probe.py`, `probe_cc_links.py`, `probe_winget_cc.py` | Adobe manifest/winget discovery helpers. |
| `parse_manifest_versions.py` | Extracts latest product versions from the saved `manifest_v6.xml` into `docs/evidence/`. |
| `parse_manifest_products.py` | Extracts SAP-code to display-name map into `docs/evidence/`. |
| `fetch_assets.py` | Download upstream source and AutoIt archives. |
| `probe_*.py`, `search_new_patterns.py`, `probe_genp422.py` | Source/version reconnaissance helpers. |
| `fuzzy_611_to_6111.py`, `fuzzy_out.txt` | Naive 6.11.0-to-6.11.1 fixed-byte-run comparison; did not find a usable pattern candidate. |
| `decode_strings.py`, `compile_debug.ps1` | Earlier decoding/debugging helpers. |

## tools/autoit/

- AutoIt 3.3.16.1 x64 and x86 interpreters/compiler (`install/AutoIt3_x64.exe`,
  `install/Aut2Exe/Aut2exe_x64.exe`, `install/Aut2Exe/Aut2exe.exe`).
- SciTE portable + `AutoIt3Wrapper` under `install/SciTE/AutoIt3Wrapper/`.
- Au3Stripper under `install/Au3Stripper/`.
- Include files under `install/Include/`.

## upstream/

Extracted repository archive at tag `v4.2.1-hotfix` (all older version directories
are present). Important clean sources:

- `upstream/v4.2.1-hotfix/GenP/GenP-v4.2.1.au3`
- `upstream/v4.2.1-hotfix/GenP/config.ini`
- `upstream/v4.2.1-hotfix/GenP/resources/mitmproxy/decompiled_main.py` - this is
  the OVD decompiled source; use it when investigating install/download/migration.
- `upstream/v4.2.1-hotfix/GenP/resources/mitmproxy/main.exe`.

## Original vs release config

- Root `config.ini`: 4.2.1 config (32,636 bytes, HideUpdateNotice=1), kept for
  the old 4.2.1 patch states. The original `GenP-v4.2.1.exe` and the root
  release ZIP were deleted on request (they remain in Git history).
- `GenP-Auto/config.ini` and `work/GenP-v4.2.2-UI/config.ini`: 4.2.2 config
  (56,724 bytes), includes CC 6.11 patterns, 2027 app target,
  84/86/241/11 counts.
- The release folder carries no `patch_states.ini`; a fresh baseline will be
  created. Do not copy the old 4.2.1 state file over silently.
