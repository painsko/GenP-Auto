# Topaz integration (custom apps, custom patch packs)

Status: engine, bridge and UI scaffolding implemented on 2026-12-16. The
Topaz downloader and the real patch files are not wired in yet; they are the
next step. Version stays 4.2.2.8.1 until the operator approves a release.

The goal is one **Topaz** page in the new UI that downloads/installs Topaz
apps, applies a per-version custom patch and can restore the originals. The
Topaz workflow is deliberately separate from the Adobe/GenP pipeline:

- it has its own catalogue, detection, patch packs, state file and backups;
- it never scans the Adobe root or uses `config.ini` patch patterns;
- it only performs declared file copies; a patch pack cannot supply a command.

## File map

| Path | Role |
|---|---|
| `Topaz/catalog.ini` | Topaz product definitions (aliases, exe names, install/model folder names) |
| `Topaz/patches/<id>/<folder>/pack.ini` | One patch pack: version range + copy actions |
| `Topaz/examples/video-ai/pack.ini` | Documented example pack |
| `Topaz/downloads/` | Runtime download destination (ignored) |
| `Topaz/backups/<id>/<stamp>/` | Originals saved before a pack overwrites them (ignored) |
| `Topaz/topaz_state.ini` | Applied files, backups, hashes and pack metadata (ignored) |
| `work/GenP-v4.2.2-UI/includes/topaz.au3` | Engine module (detection, pack apply/restore, local MSI install, CLI) |
| `ui/src-tauri/src/commands/topaz.rs` | Tauri commands `topaz_status`, `start_topaz_action`, `topaz_action_status`, `pick_installer` |
| `ui/web/js/screens/topaz.js` | Topaz screen |
| `analysis/test_topaz_patch.au3` / `.py` | AutoIt regression harness |

For development the engine resolves `Topaz/` in this order:
`GENP_TOPAZ_DIR` -> `<engine dir>\Topaz` -> `<engine dir>\..\..\Topaz` ->
`<engine dir>\..\Topaz`. `analysis/build_release.ps1` copies `catalog.ini`,
`README.md`, `patches/` and `examples/` next to the release EXEs, but not the
runtime directories. The installer and the portable ZIP include those assets.

## Product detection

`Topaz/catalog.ini` describes three products: `video-ai` (Topaz Video AI,
including the 2025 rename to "Topaz Video"), `photo-ai` and
`gigapixel-ai`. Detection first reads the Windows uninstall registry (HKLM
64-bit, HKLM Wow6432Node and HKCU): `DisplayName` matches one of `Aliases`,
then the install folder comes from `InstallLocation`, `UninstallString` or
`DisplayIcon`. If the registry has no match, the engine checks the standard
`Program Files\Topaz Labs LLC` / `Topaz Labs` folders (and the x86 variants)
for the listed `Exe` names. The version comes from `DisplayVersion`, falling
back to the exe file version. Model/licence folders are resolved under
`%ProgramData%\Topaz Labs LLC\<Models name>` and `...\models`.

## Patch pack format

```ini
[Pack]
Version=7.1.5          ; exact version, "7.1.4|7.1.5", or Any
Name=Topaz Video AI 7.1.5 custom patch
Note=provenance / what was changed

[Action1]
Type=copy
From=payload\auth.tpz  ; relative to the pack folder; no .. or absolute paths
To={MODELS}\auth.tpz
```

Target tokens: `{INSTALL}`, `{MODELS}`, `{DATA}`, `{PROGRAMDATA}`,
`{PROGRAMFILES}`, `{APPDATA}`, `{LOCALAPPDATA}`, `{USERPROFILE}`,
`{PRODUCT}`. Unknown tokens, relative absolute-less targets, source traversal
(`..`), directory targets and non-`copy` types are rejected. Only file copies
are supported; a binary patch has to ship as a prepatched file in `payload/`.

Product versions are matched in this order, per pack folder: `Version` in the
`[Pack]` section, otherwise the folder name. Trailing `.0` components are
ignored, so a file version `7.1.5.0` matches `Version=7.1.5`.

## Apply / verify / restore

Apply (`-ui-topaz-patch <id> <out.json>` or the UI button):

1. Refuse while a product exe is running.
2. Skip if the recorded patch for the same product version and pack version is
   still fully verified.
3. For every action: back up an existing target under
   `Topaz/backups/<id>/<stamp>/`, copy the source, verify the SHA-256 of the
   written file against the source.
4. On any failure roll back the files already written and do not update state.
5. Write `Topaz/topaz_state.ini` (`TopazPatch.<id>`): version, pack name/version,
   timestamp, and per action target, backup, existed flag, new hash and
   original hash.

Status is `Not patched` (no state), `Patched` (all recorded files exist and
match their recorded hashes) or `Modified` (state exists but at least one file
changed, e.g. after a Topaz update). Restore validates every backup first, then
copies each original back (or deletes a file the pack created), verifies the
original hash and removes the state section. A missing backup or a failed
verification aborts the restore and keeps the remaining state so it can be
retried.

The UI exposes **Apply patch**, **Restore original** and **Install from file…**
and shows the verified count for the pack. The result card stays on the page.

## Local installer install

`-ui-topaz-install <id> <installer.msi> <out.json>` runs
`msiexec /i "<msi>" /qn /norestart /l*v "<Topaz>\logs\topaz-install-<id>.log"`,
then waits for detection. It currently accepts `.msi` files only, requires
administrator rights and refuses while the product is running. `.exe`
installers and the online downloader are not handled yet.

## CLI / bridge

Engine modes (see `includes/ui-cli.au3` dispatch and `includes/topaz.au3`):

```text
-ui-topaz-status  <out.json>
-ui-topaz-patch   <product-id> <out.json>
-ui-topaz-restore <product-id> <out.json>
-ui-topaz-install <product-id> <installer.msi> <out.json>
```

Rust commands in `commands/topaz.rs` write status to the UI cache directory
and poll `topaz-action.json` like the Adobe install bridge. `pick_installer`
opens a `.msi` file picker. The UI state lives in `state.topaz`; the screen is
registered in `SCREENS`, `boot.js`, `events.js` and the sidebar.

## Tests

- `analysis/test_topaz_patch.au3` includes the real `topaz.au3` and exercises:
  catalogue parsing, pack/version matching (exact, file version, list, `Any`),
  apply (replace + create in a new folder), backups, hashes, idempotent
  re-apply, `Modified` detection, rejection of a missing payload and of source
  traversal, restore, state cleanup, JSON output and token expansion.
- `analysis/test_topaz_patch.py` runs it with the AutoIt interpreter and is
  part of `analysis/run_fast_checks.ps1`.

## Pending (next step)

1. Operator's Topaz downloader: connect its catalogue/download mechanism to
   the `Download & install` section (per-version URLs/size/hash) and add a
   download action that stores files under `Topaz/downloads/`.
2. Operator's patch material: identify the product/version, inspect it,
   build the first real pack (`pack.ini` + `payload/`) and test it against the
   installed Topaz app; the current patch material reportedly no longer works
   for the latest versions and will be adapted.
3. Confirm the real product name/version strings reported by the installer and
   update `Topaz/catalog.ini` if an alias is missing.
