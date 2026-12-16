# Topaz integration (custom apps, custom patch packs)

Status: merged into `main` for GenP-Auto v4.2.2.10 on 2026-12-16. Engine,
bridge, UI, official Topaz installer downloads, the 1.8.0 pack and direct
Neuroserver model downloads are implemented. The 1.8.0 pack was applied to a
real Topaz Video 1.8.0 install and starts with a Floating License. The direct
model downloader installed Starlight mini live (download, extraction, 3/3
detection files, ETag/manual-mode registration verified). A live run of the
Topaz page in the installed Tauri UI has since verified install, patch
and the Starlight mini download; not every Topaz control has been clicked, and
the app's built-in model downloader still needs a normal-session test.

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
| `Topaz/models.ini` | Neuroserver model packages: pinned URL, ETag, size, ETag settings key, inner folder and detection paths |
| `Topaz/patches/<id>/<folder>/pack.ini` | One patch pack: version range + copy/bytes actions |
| `Topaz/patches/video-ai/1.8.0/` | Shipped Topaz Video 1.8.0 pack (licence + RLM/TAuth byte patches) |
| `Topaz/examples/video-ai/pack.ini` | Documented example pack |
| `Topaz/downloads/` | Runtime download destination (ignored) |
| `Topaz/backups/<id>/<stamp>/` | Originals saved before a pack overwrites them (ignored) |
| `Topaz/topaz_state.ini` | Applied files, backups, hashes and pack metadata (ignored) |
| `work/GenP-v4.2.2-UI/includes/topaz.au3` | Engine module (detection, installer/model download, MSI install, pack apply/restore, CLI) |
| `ui/src-tauri/src/commands/topaz.rs` | Tauri commands `topaz_status`, `start_topaz_action`, `topaz_action_status`, `pick_installer` |
| `ui/web/js/screens/topaz.js` | Topaz screen |
| `analysis/test_topaz_patch.au3` / `.py` | AutoIt regression harness |
| `docs/TOPAZ_MODELS.md` | Model package sources, layout, ETag registration and flow |

For development the engine resolves `Topaz/` in this order:
`GENP_TOPAZ_DIR` -> `<engine dir>\Topaz` -> `<engine dir>\..\..\Topaz` ->
`<engine dir>\..\Topaz`. `analysis/build_release.ps1` copies `catalog.ini`,
`models.ini`, `README.md`, `patches/` and `examples/` next to the release
EXEs, but not the runtime directories. The installer and the portable ZIP
include those assets.

## Product detection

The shipped `Topaz/catalog.ini` lists only `video-ai` (Topaz Video AI,
including the 2025 rename to "Topaz Video"). The engine still supports
additional `[Product.*]` entries; Topaz Photo AI and Gigapixel AI are
intentionally left out for now until matching product support and patch packs
are ready. Detection first reads the Windows uninstall registry (HKLM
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

The UI exposes **Download & install** on the product card for each catalogue
installer when the product is not installed, **Apply patch**, **Restore
original**, **Install from file…** and an **AI models** section with
**Download** / **Register** buttons, and shows the verified count for the
pack. The result card stays on the page.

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

## AI model packages

`Topaz/models.ini` lists the six downloadable Neuroserver packages behind the
1.8.0 model manager (Starlight mini standard/RTX, the shared Starlight 2.6 /
Fast 3 package, Hyperion 2.5, Starlight Sharp and Starlight HQ), with their
public CDN URL, ETag, byte size, destination folder and runtime detection
paths. `-ui-topaz-download-model <product-id> <model-id> <out.json>` (Tauri
action `download-model`) requires a closed Topaz, checks the server ETag/size
with a HEAD request, resumes into a `.part` file, extracts with tar (or
PowerShell `Expand-Archive`) into the nested Topaz model store, verifies the
detection paths and registers the model ETag plus Topaz's manual-download
flag. Details, current package values and the store layout:
`docs/TOPAZ_MODELS.md`.

## CLI / bridge

Engine modes (see `includes/ui-cli.au3` dispatch and `includes/topaz.au3`):

```text
-ui-topaz-status  <out.json>
-ui-topaz-patch   <product-id> <out.json>
-ui-topaz-restore <product-id> <out.json>
-ui-topaz-install <product-id> <installer.msi> <out.json>
-ui-topaz-download-install <product-id> <version> <out.json>
-ui-topaz-download-model <product-id> <model-id> <out.json>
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
- The same harness covers the model catalogue, invalid-row rejection, model
  detection paths and the model status JSON. Its local HTTP fixture also
  covers ETag/size mismatch rejection, fresh download, resumable `.part`
  continuation, tar extraction, detection and the settings registration hook.
- `analysis/test_topaz_patch.py` starts that local HTTP fixture server and
  runs the harness with the AutoIt interpreter; both are part of
  `analysis/run_fast_checks.ps1`.
- `analysis/test_ui_topaz_models.mjs` covers the Topaz model download action
  in the UI demo backend (start, progress, final result and installed state)
  and asserts that the demo lists only `video-ai`.
- `analysis/run_fast_checks.ps1` runs the compiled full-engine test EXE with
  `-ui-topaz-status`; this catches missing Topaz module globals before the
  early UI-CLI dispatch and asserts that the shipped product list contains
  only `video-ai`.
- The same runner also exercises `-ui-topaz-download-install` with a local
  fixture download entry. The action resolves the 2D download row and returns
  a JSON download failure for an unreachable loopback URL instead of crashing.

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
3. The GenP Topaz page now downloads the Neuroserver model packages directly
   (see `docs/TOPAZ_MODELS.md`). The app's own download manager waits for a
   `CheckDownload` metadata response (ETag/Content-Length) before it starts.
   In the restricted builder session used for the live launch, Windows
   Schannel HTTPS and HKCU registry writes were blocked (Python/OpenSSL still
   worked; the Topaz log recorded `SSL server verification failed` / `No
   credentials` and could not create Documents project folders), so the earlier
   `Downloading ... 0%` stall may be an environment artifact rather than an
   account gate. The new direct downloader was live-tested with Starlight mini
   on 2026-12-16 (3,020,624,263 bytes, 3/3 detection files, ETag and manual
   flag set, `app_ready: true`). The built-in downloader still needs a normal
   user-session test. The installed Tauri UI was live-tested for install, patch
   and the Starlight mini download; Restore, Register and the manual installer
   path are still pending.
4. The network tier helper patch may be unnecessary when the RLM licence is
   accepted; test future builds without it. Detection with the real install
   worked: the app was found via `Topaz Video` / version `1.8.0.0` and the
   `Topaz Video` uninstall entry.
5. Add more installer versions to the catalogue only together with a matching
   pack.
6. Topaz Photo AI and Gigapixel AI are not in the shipped catalogue for now.
   Add them later together with matching product support and patch packs.
