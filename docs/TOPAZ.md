# Topaz integration (custom apps, custom patch packs)

Status: engine, bridge, UI, official Topaz installer downloads and the first
real pack (Topaz Video 1.8.0) are implemented on 2026-12-16 in the WIP branch
`wip/topaz-1.8.0`. The 1.8.0 pack has been checked statically against the
official installer payload but still needs a live test on an installed Topaz
Video 1.8.0. Version stays 4.2.2.8.1 until the operator approves a release.

The goal is one **Topaz** page in the new UI that downloads/installs Topaz
apps, applies a per-version custom patch and can restore the originals. The
Topaz workflow is deliberately separate from the Adobe/GenP pipeline:

- it has its own catalogue, detection, patch packs, state file and backups;
- it never scans the Adobe root or uses `config.ini` patch patterns;
- it only performs declared file copies and fixed byte patches; a patch pack
  cannot supply a command.

## File map

| Path | Role |
|---|---|
| `Topaz/catalog.ini` | Topaz product definitions (aliases, exe names, install/model folder names) and pinned installer sources |
| `Topaz/patches/<id>/<folder>/pack.ini` | One patch pack: version range + copy/bytes actions |
| `Topaz/patches/video-ai/1.8.0/` | Shipped Topaz Video 1.8.0 pack (licence + RLM/TAuth byte patches) |
| `Topaz/examples/video-ai/pack.ini` | Documented example pack |
| `Topaz/downloads/` | Runtime download destination (ignored) |
| `Topaz/backups/<id>/<stamp>/` | Originals saved before a pack overwrites them (ignored) |
| `Topaz/topaz_state.ini` | Applied files, backups, hashes and pack metadata (ignored) |
| `work/GenP-v4.2.2-UI/includes/topaz.au3` | Engine module (detection, download, MSI install, pack apply/restore, CLI) |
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

[Action2]
Type=bytes
To={INSTALL}\example.dll
ExpectSha256=<sha256 of the complete original file>
Mode=offset
Offset=0x1234
Find=74
Replace=EB
Optional=1
```

Target tokens: `{INSTALL}`, `{MODELS}`, `{DATA}`, `{PROGRAMDATA}`,
`{PROGRAMFILES}`, `{APPDATA}`, `{LOCALAPPDATA}`, `{USERPROFILE}`,
`{PRODUCT}`. Unknown tokens, relative absolute-less targets, source traversal
(`..`), directory targets and unknown action types are rejected. A `bytes`
action requires `ExpectSha256`, `Mode=offset`, `Offset`, `Find` and `Replace`;
the old bytes must match, the replacement must have the same length, and the
complete original file must have the expected SHA-256. `Optional=1` skips a
missing target (for components that are not installed) while a present file
with a different hash remains an error. A larger binary change has to ship as
a prepatched file in `payload/` and use a `copy` action.

Product versions are matched in this order, per pack folder: `Version` in the
`[Pack]` section, otherwise the folder name. Trailing `.0` components are
ignored, so a file version `7.1.5.0` matches `Version=7.1.5`.

## Apply / verify / restore

Apply (`-ui-topaz-patch <id> <out.json>` or the UI button):

1. Refuse while a product exe is running.
2. Skip if the recorded patch for the same product version and pack version is
   still fully verified.
3. For every action: back up an existing target under
   `Topaz/backups/<id>/<stamp>/`, then copy the source or apply the fixed byte
   patch, and verify the SHA-256 of the written file.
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

The UI exposes **Download & install** for each catalogue installer, **Apply
patch**, **Restore original** and **Install from file…**, and shows the
verified count for the pack. The result card stays on the page.

## Installers and downloads

`-ui-topaz-install <id> <installer.msi> <out.json>` runs
`msiexec /i "<msi>" /qn /norestart /l*v "<Topaz>\logs\topaz-install-<id>.log"`,
then waits for detection. `-ui-topaz-download-install <id> <version>
<out.json>` downloads the matching `[Download.<id>.<version>]` entry from
`catalog.ini` with `InetGet` (background, progress written to the action JSON),
verifies the pinned size and SHA-256, and then runs the same MSI install. A
file already in `Topaz/downloads` with the right SHA-256 is reused. Both paths
accept `.msi` files only, require administrator rights for the install and
refuse while the product is running. `.exe` installers are not handled.

`catalog.ini` currently lists the official Topaz Video 1.8.0 installer:
`https://downloads.topazlabs.com/deploy/TopazVideoStudio/1.8.0/TopazVideo-1.8.0.msi`
(322,076,672 bytes,
SHA-256 `9ffda35fab0f7755300cd642462040ee51faee66eac602785d2eae28339d067e`).

## CLI / bridge

Engine modes (see `includes/ui-cli.au3` dispatch and `includes/topaz.au3`):

```text
-ui-topaz-status  <out.json>
-ui-topaz-patch   <product-id> <out.json>
-ui-topaz-restore <product-id> <out.json>
-ui-topaz-install <product-id> <installer.msi> <out.json>
-ui-topaz-download-install <product-id> <version> <out.json>
```

Rust commands in `commands/topaz.rs` write status to the UI cache directory
and poll `topaz-action.json` like the Adobe install bridge. `pick_installer`
opens a `.msi` file picker. The UI state lives in `state.topaz`; the screen is
registered in `SCREENS`, `boot.js`, `events.js` and the sidebar.

## Tests

- `analysis/test_topaz_patch.au3` includes the real `topaz.au3` and exercises:
  catalogue parsing, pack/version matching (exact, file version, list, `Any`),
  apply (replace + create in a new folder + fixed byte patch), optional missing
  actions, backups, hashes, idempotent re-apply, `Modified` detection,
  rejection of a missing payload, source traversal, wrong file hash, wrong
  bytes and wrong replacement length, restore, state cleanup, JSON output,
  token expansion, download catalogue parsing and progress JSON.
- `analysis/test_topaz_patch.py` runs it with the AutoIt interpreter and is
  part of `analysis/run_fast_checks.ps1`.

## Pending

1. Live launch on the real 1.8.0 install succeeded: the app started with
   `User_ - Floating License` and v1.8.0, the pack applied/verified 4 files
   (main rlm1611, OFX rlm1611, network.dll, license.lic) and skipped the absent
   MediaCore copy. Still untested: processing/export with a real model and the
   MediaCore plugin copy (it is not installed on this machine).
2. The 1.8.0 pack applies the RLM 16.1.1 checkout patch (file offset 0x2A80E,
   `74` -> `EB`) to the main app and both plugin copies, writes
   `%ProgramData%\Topaz Labs LLC\Topaz Video\models\license.lic` and changes the
   TAuth tier helper in `network.dll` (offset 0x28691,
   `0C 8B 83 80` -> `0C 90 B8 02`). The two stale `E9` network patterns from
   the old activator are not carried over; see `docs/TOPAZ_1.8.0_ANALYSIS.md`.
3. The app's own model download stalls at `Downloading Starlight Fast 3...
   0%` after the first-run download dialog; no files are written and no TCP
   connection opens. The CDN model files are public and directly fetchable,
   but the app seems to wait for an authenticated account token (the install
   has no `auth.tpz`). A custom model downloader in the Topaz page is a
   possible fallback once the app's expected on-disk unpack/layout is known.
4. The network tier helper patch may be unnecessary when the RLM licence is
   accepted; test future builds without it. Detection with the real install
   worked: the app was found via `Topaz Video` / version `1.8.0.0` and the
   `Topaz Video` uninstall entry.
5. Add more installer versions to the catalogue only together with a matching
   pack.
