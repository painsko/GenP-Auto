# Workspace map

Last checked: 2026-12-22.

Approximate sizes are volatile. At this snapshot the v4.2.2.10 release
installer `GenP-Auto-Setup-v4.2.2.10.exe` is 75,631,355 bytes and the portable
ZIP `GenP-Auto-v4.2.2.10.zip` is 74,735,221 bytes; research/test
downloads under `analysis/` and `work/` are untracked. On 2026-12-15 large
re-downloadable archives, duplicate Adobe installer trees, build caches and
scratch screenshots were removed; the strict-check fixtures
(`analysis/cc6110`, `analysis/cc6111`,
`analysis/reference/genp-4.2.2-release`, `analysis/_downloads/manifest_v6.xml`)
remain.

On 2026-12-22 the operator approved a second cleanup. It removed the Rust
target cache (`ui/src-tauri/target`), Adobe and Topaz extracted trees and
copy-labs, duplicate plugin installers, the Lightroom installer download,
four clean worktrees (their branches remain), the research backup folders
and the staged installer archives, including `work/ae-sandbox/downloads` and
`work/boris-research/downloads`. The workspace went from 75.41 GB / 76,484
files to 7.33 GB / about 10,200 files. A per-path manifest is in
`work/_cleanup-2026-12-22/removed.csv`; `HANDOFF.md` "Workspace cleanup" has
the details and the locked leftovers. Historical paths below that point to
removed backups, installers or worktrees describe the state at the time.

## Root

| Path | Purpose |
|---|---|
| `README.md` | User-facing project overview: download, quick start, features, repo layout. |
| `HANDOFF.md` | Next-session handoff. |
| `docs/` | Full documentation and generated evidence. |
| `GenP-Auto/` | Final release folder - runtime files only (new UI EXE, engine EXE, `config.ini`, `README.md`). |
| `ui/` | Tauri 2 desktop UI (Home, Install, Options, Pop-up fixes, Help, Log): `ui/web/` HTML/CSS/JS ES modules, `ui/src-tauri/` Rust bridge; built with Cargo and shipped as `GenP-Auto/GenP-Auto.exe`. |
| `installer/` | Inno Setup 7 installer script, `MergeSettings.iss` (upgrade settings merge) and the AGB/Credits texts (German and English). |
| `Topaz/` | Topaz product/model catalogues and the custom Topaz Video 1.8.0 patch pack. |
| `work/GenP-v4.2.2-UI/` | Buildable source and resources used to produce the release. |
| `config.ini` | Removed from the repository in the 2026-12-15 cleanup (4.2.1 runtime leftover; still in Git history). |
| `patch_states.ini` | Removed from the repository in the 2026-12-15 cleanup (old patch state; still in Git history). |
| `analysis/` | Research, decompiled sources, downloads, reference repos, verification scripts. |
| `tools/` | AutoIt 3.3.16.1, SciTE/AutoIt3Wrapper, Au3Stripper, Inno Setup 7 (installer compiler). |
| `upstream/` | Extracted `TheMythologist/GenP` repository, including the clean v4.2.1-hotfix source. |
| `work/` | Final working source and research screenshots; scratch/test builds, logs and worktrees are git-ignored and recreated by scripts under `analysis/`. |

A local git repository now exists (`.git`, branch `main`). The baseline commit
`bce97ae` contains the pre-follow-up state; later commits add the 6.11.1
fallback, automated downloads/installs, migration, the v4.2.2.4 candidate and
the merged Tauri 2 redesign. The main worktree is
`F:\Projekte\Apps\AfterEffectsTry` on `main`; the temporary
`work/wt-topaz-180` worktree held the merged `wip/topaz-1.8.0` branch and was
removed in the 2026-12-22 cleanup; the local branch remains. `beta` and the
Tauri UI redesign branch were merged into `main` for v4.2.2.5 and their local
branches/worktrees were removed
after the release (`origin/beta` still exists as a stale remote branch).
Reproducible downloads, extracted packages, compiler tools and test
The `GenP-Auto/` folder holds the installer inputs; `installer/GenP-Auto.iss`
packages them and installs the README/AGB/Credits into `docs\` in the install
folder. The final release binaries
(`GenP-Auto/GenP-Auto.exe`, `GenP-Auto/GenP-Auto-engine.exe`,
root `GenP-Auto-Setup-v4.2.2.10.exe` / `GenP-Auto-v4.2.2.10.zip`) and build outputs
are untracked/git-ignored; the release binaries are published as GitHub
Release assets. `GenP-Auto/` keeps the runtime files (UI, engine, `config.ini`,
short user README and the `Topaz/` assets). Older release ZIPs are published
on GitHub.
The latest raw sandbox E2E
results are in `work/e2e-results/` (untracked); committed evidence is in
`docs/evidence/`.

## Release folder

`GenP-Auto/` (runtime files + short user README + Topaz assets). The local
folder is the published v4.2.2.10 release build (built 2026-12-16).

- `GenP-Auto.exe` - 9,572,352 bytes, v4.2.2.10 (resource version 4.2.2+10), Tauri 2
  default UI, x64, `requireAdministrator`; the Skull icon is embedded.
- `GenP-Auto-engine.exe` - 72,239,696 bytes, v4.2.2.10 (resource version 4.2.2.10),
  x64, admin manifest, self-hash trailer; the AutoIt engine and classic window.
- `config.ini` - 4.2.2.10 config (57,950 bytes) with 91 custom patterns,
  16 exact builds and 241 patches.
- `README.md` - quick start, notes and credits for end users.
- `Topaz/` - `catalog.ini`, `models.ini`, README, the shipped 1.8.0 custom pack
  and the example manifest.

Developer documentation, checksums and screenshots are not part of the release;
they stay in the repository (`docs/`, `work/screenshots/`).
Current UI preview: `work/screenshots/update-detected-preview.png` (simulated
newer release in the demo backend).

Hashes of the v4.2.2.10 release assets:
- Installer: `A1B2167C532119CE68432F0A1559E7CC3579D93E4D8DED4D783C713E6676EA98`
- Portable ZIP: `FAACFFC1B9BDA1375F607685057AB277CE96E79023839A37A005C8F49D4F3AD4`
- UI: `6CC37CC0033D9079A7A981351FC07CC3F1035D60D6E302660A0A891E861FD5C1`
- Engine: `693EDAFDFADF9F31EF6495EFC1990CE5BFE5681C7DD2859088D2A125EEE63A8A`

Previous v4.2.2.9 release assets (GitHub):
- Installer: `65062C30A7BCE5B4CB2AEC3FCFFD9A1B8022B82075366D9A2138BEF02FAB5153`
- Portable ZIP: `66E4943B89353383B1374947EF51FB6F3643DF270CFD4A41E400F1A7B421CDFE`
- UI: `1E2406424CCC4A9AAEAA94F2A6617B6058B0BED6ADCC18F26CDD2C481378BDF2`
- Engine: `057F4B1F53CD220409D31302862D53BEAE3B5D422418939408F8ABBFAD6FC7D0`

Previous v4.2.2.8.1 release assets (GitHub):
- Installer: `A39E10B10738BA8CE7C586073D9320BE743D412719BB7496545286506B12355C`
- Portable ZIP: `99EEDCCBE68D58D9A53712076F63D66FE06A395C789DF3ABB847EB0E2A3998DE`
- UI: `F80F8E3D88E1A4D01F9CFD1CAA90B3696B8883866DBDFE57A11C6D99557A2623`
- Engine: `68A23136FFEA43083593C9F2B8BBD4525607E649F2C6276540B85B8206FDD7D8`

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
  `mitmdump.exe` (canonical resource; test builds hardlink their copy from it;
  do not replace such a hardlink with a copied file, Defender may block it).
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
- `analysis/autoit/config.ini` - embedded release config (still used as the
  4.2.1 fixture by `verify_matrix.py`/`verify_patterns.py`).
- `analysis/extract_genp.py` - reproduction script for the extraction. It can
  recreate the embedded resources under the git-ignored `analysis/autoit/`;
  the canonical build copies live in `work/GenP-v4.2.2-UI/resources/`.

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
| `make_preview.py` | Creates a lightweight preview source (no `#RequireAdmin`, `FileInstall` stubbed, config without BOM/HideUpdateNotice=1). |
| `make_fulltest.py` | Creates the full-resource test source (no `#RequireAdmin`, real resources). |
| `build_compile.ps1 -WithMetadata` | Adds v4.2.2 version info (fixed strings). |
| `test_full_downloads.au3` | Clicks the Downloads tab/button and checks for the downloader console. |
| `test_downloads.au3`, `debug_downloads.au3` | Preview/debug variants of downloader button testing. |
| `verify_source_config.py` | Checks version, expected section counts and pattern references. |
| `verify_cc6111.py` | Checks the version-specific 6.11.1 fallback keys, hit counts, SHA-256 profiles and 6.11.0 regression. |
| `make_clitest.py` | Creates the no-admin full-resource test build with the hidden CLI modes and an auto-selected Downloads tab. |
| `test_migration_fixture.py` | Synthetic old/new After Effects tree test for copy/backup/skip/dry-run migration behavior. |
| `test_manifest_parse.py` | Offline manifest-helper test against the saved Adobe v6 manifest. |
| `test_ui_clickthrough.py` | Real-mouse UI regression test for the Downloads dropdowns/header-link hit-testing fix. |
| `verify_matrix.py` | Applies the GenP pattern-match logic across 4.2.1/4.2.2 configs and CC 6.11.0/6.11.1 extracted files. |
| `verify_patterns.py`, `verify_patterns_422.py` | Earlier, fixed-target verification scripts. Note `verify_patterns_422.py` still targets `analysis/cc6111/extracted`. |
| `parse_manifest_versions.py` | Extracts latest product versions from the saved `manifest_v6.xml` into `docs/evidence/`. |
| `parse_manifest_products.py` | Extracts SAP-code to display-name map into `docs/evidence/`. |
| `fetch_assets.py` | Download upstream source and AutoIt archives. |

### Installer diagnostics (`analysis/diagnostics/`)

`Collect-AdobeDiagnostics.ps1` and its launcher `Run-AdobeDiagnostics.cmd`
collect OS, Adobe product, process, service, installer-log and GenP temp-log
data for a failed Adobe install and ZIP the result for support. The default
output goes to the Desktop (fallback: the script folder). Generated
`AdobeInstall-Diagnostics-*` folders and ZIP archives contain machine logs and
are git-ignored.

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

- Root `config.ini`/`patch_states.ini`: 4.2.1 runtime leftovers, removed from the
  repository in the 2026-12-15 cleanup (they remain in Git history). The original
  `GenP-v4.2.1.exe` and the root release ZIP were deleted earlier.
- `GenP-Auto/config.ini` and `work/GenP-v4.2.2-UI/config.ini`: 4.2.2 config
  (56,724 bytes), includes CC 6.11 patterns, 2027 app target,
  84/86/241/11 counts.
- The release folder carries no `patch_states.ini`; a fresh baseline will be
  created. Do not copy the old 4.2.1 state file over silently.
