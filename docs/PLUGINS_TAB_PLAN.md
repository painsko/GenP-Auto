# Plugins tab: Maxon / Red Giant integration plan

Status: implemented on 2026-12-20 (unreleased). M1 to M3 are in place, M4 is
partially verified on the host (live status and re-apply against an
already-patched installation), M5 docs and verification are recorded. Date:
2026-12-20.
Source of truth for the standalone tool and the verified byte patches:
`F:\Projekte\Apps\Maxon` (README.md, HANDOFF.md, PATCHES.md, maxon-tool.ps1).

## Operator idea

A new top-level GenP-Auto tab **Plugins**. It is divided by host software
("Software"), for example After Effects. After choosing a host the user sees
the plugin suites that work with it and can download, install and patch them
directly from the app. The first vendor is Maxon / Red Giant. This plan only
describes the integration; the standalone tool in `F:\Projekte\Apps\Maxon`
stays the reference implementation until the port is done.

## What is proven today (2026-12-20)

- Maxon App 2027.1.1 is installed and patched (Maxon.exe strings, service).
- Red Giant 2027.1.0 installs silently and runs licensed in After Effects after
  the AEX patch (operator confirmed the "RED GIANT IS UNLICENSED" overlay is gone).
- Cinema 4D 2026.3.4 starts without a license dialog with `licensetype.prf` = 4.
- Red Giant OFX (6 files) and AEX (11 files) get the license check call replaced
  by `mov eax, 0`; Topaz files must be excluded from the AEX pattern scan.
- Telemetry hosts `et.maxon.net` and `et-test.maxon.net` are mapped to 127.0.0.1.

The full byte list, hashes and URLs are in `F:\Projekte\Apps\Maxon\PATCHES.md`.
That file is the input for the engine port.

## Integration design

### 1. Catalogue as the single source of truth

New engine-owned `Plugins/catalog.ini` (name is a proposal, wording can follow
existing ini conventions). Sections:

- `[Host.<id>]` - display name, order. Proposed hosts: After Effects, Premiere
  Pro, DaVinci Resolve, Cinema 4D.
- `[Suite.<id>]` - vendor, display name, version, installer URL, installer
  SHA-256, installer size, silent arguments, required host apps to close,
  patch profile, host list.
- `[PatchProfile.<id>]` - ordered list of patch operations (see below).

The host compatibility lists must be copied from the Maxon release notes for
the exact suite version. Do not guess: only list hosts that Maxon documents.
A suite can be listed under several hosts (for example Magic Bullet Looks is
available for After Effects and DaVinci Resolve).

The UI must not keep a second list. The Rust command returns the catalogue as
JSON (same idea as the support status data, but generated from the ini) and a
Node test asserts the UI strings/counts still match the catalogue.

### 2. Engine (AutoIt)

New `includes/plugins.au3` plus CLI entry points in `ui-cli.au3` (naming to be
aligned with the existing `-ui-*` flags):

| CLI command | Purpose |
|---|---|
| `-ui-plugins-list` | JSON: hosts, suites, installed state, patch state |
| `-ui-plugins-download <suiteId>` | Download installer with progress, verify SHA-256 |
| `-ui-plugins-install <suiteId>` | Run silent installer (elevated, host apps closed) |
| `-ui-plugins-patch <profileId>` | Apply the patch profile idempotently |
| `-ui-plugins-restore <profileId>` | Restore from `.bak` backups |

Reuse the existing download/install and elevation helpers instead of a second
downloader. Host apps that the installer requires to be closed are reported as
a clear state the UI can show ("close After Effects").

Patch operations to port from `maxon-tool.ps1` / `PATCHES.md`:

1. `maxonapp_strings`: Maxon.exe 2027.1.1, three `0x6E` -> `0x7A` bytes
   (`maxon.net` -> `maxon.zet`), SHA-256 gated.
2. `maxon_service`: install the bundled patched `Red Giant Service 2026.1.0`
   (SHA-256 7D87E173...), stop/start service, backup the previous binary.
3. `c4d_licensetype`: every `%APPDATA%\Maxon\Maxon Cinema 4D*\licensetype.prf`
   gets value 4 (uint32 little endian) in the last 4 bytes.
4. `redgiant_ofx`: six files, pattern: prefix `448B4C24...2440` + opcode E8
   (or B8 when already patched) + 4 bytes + postfix `89442420837C24200074`,
   replace the 5-byte call with `B8 00 00 00 00`.
5. `redgiant_aex`: same pattern in the Red Giant / Maxon AEX folder tree.
   Skip every path that matches `Topaz` or `rlm1611` (a Topaz rlm1611.dll also
   matched the byte pattern during the standalone test and had to be restored).
6. `telemetry_hosts`: add `127.0.0.1 et.maxon.net` and
   `127.0.0.1 et-test.maxon.net` through the existing hosts blocklist helper
   (`includes/hosts-domains.au3`), with the same marker/readonly handling.

Every patch step needs: original-hash gate, `.bak` backup before the first
change, idempotent second run, and a refusal with a clear message when a file
has an untracked version. Patch state belongs in the existing state file or a
small `plugin_states.ini` beside it.

### 3. Rust host

New `ui/src-tauri/src/commands/plugins.rs` (registered in `commands/mod.rs`):

- `plugins_catalog()` -> hosts + suites + state JSON from the engine
- `plugins_download(suite_id)`, `plugins_install(suite_id)`,
  `plugins_patch(profile_id)`, `plugins_restore(profile_id)`

Long running work uses the same engine job/log event pattern as the Topaz page;
the UI gets progress and the final JSON result.

### 4. UI

- `index.html`: nav button `data-screen="plugins"` (i18n `nav.plugins`),
  placed after Topaz.
- `ui/web/js/screens/plugins.js`: host chips (After Effects, Premiere Pro,
  DaVinci Resolve, Cinema 4D), suite cards for the selected host, status,
  Download / Install / Patch / Restore buttons, progress and log.
- i18n keys in both `en.js` and `zh-CN.js` (existing i18n test must pass).
- Clear note when a host app is open, because the Red Giant installer refuses
  to run while Cinema 4D (or other host apps) is running.
- Empty state and "catalogue missing" state.
- Do not show suites for hosts that Maxon does not list for that version.

### 5. Tests and docs

- `analysis/test_ui_plugins_catalog.mjs`: catalogue parses, every suite has a
  known host and patch profile, UI host labels come from the catalogue.
- AutoIt test (see `analysis/test_patch_status.au3` style) with synthetic
  fixtures: pattern match, idempotence, hash-gate refusal, `.bak` restore,
  Topaz path never touched, hosts line written once.
- Register the new checks in `analysis/run_fast_checks.ps1`.
- Update `docs/UI.md`, `docs/ARCHITECTURE.md`, `docs/VERIFICATION.md` and
  `HANDOFF.md` with real results only.

## Operator decisions (2026-12-20)

- UI change (operator, 2026-12-20 22:00, implemented the same evening): each
  suite card has only two buttons. **Install** combines Download, Install and
  Patch in one action; **Restore originals** stays the second button. An
  already installed suite is patched in place by Install without downloading
  again. This supersedes the earlier "Download & install" note.
- Scope: Maxon / Red Giant first only. The tab is still named **Plugins**.
- Host split inside the tab: a chip/row selector at the top (operator: Variante A):
- Telemetry hosts: added only inside the plugin patch step (`telemetry_hosts`),
  not in the Adobe hosts blocklist.
- Cinema 4D is listed in the Plugins tab as an installable item next to the
  Red Giant suites.
- Download URLs are pinned per catalogue release (no live scraping for now).
- Runtime patching instead of a bundled payload (operator: Option B).

## Payload or runtime patch

Option A, bundle the payload: ship the already patched Red Giant Service
2026.1.0 (about 17 MB) in the release and copy it over the installed service.

- Deterministic and offline; simple engine code; works today.
- The release grows by about 17 MB and contains a modified Maxon binary.
- Antivirus/SmartScreen may flag the archive; trust is unchanged from today.
- The payload is version pinned; a later Maxon App update may replace the
  service again, and patch has to run again.

Option B, patch at runtime: download the official Maxon App 2026.1.0 installer
or its service file, extract Red Giant Service.exe and apply the five byte
patches from PATCHES.md in the engine.

- No modified third party binary in the release.
- Needs the official 2026.1.0 installer URL (available), a way to extract the
  service without downgrading the whole Maxon App (not solved yet: the 7z and
  cabarchive attempts failed on the installer payload), and a fallback if the
  installer changes.
- The result on disk is the same patched binary, so antivirus behaviour is
  similar after the patch.

Recommendation: Option A for the first implementation; revisit Option B once
extraction is proven.
## Milestones

- M0: this plan reviewed and accepted.
- M1: `Plugins/catalog.ini` data model, JSON shape, validation test.
- M2: `includes/plugins.au3` operations plus AutoIt tests, CLI round trip.
- M3: Rust commands, `plugins.js` screen, i18n, host split.
- M4: end-to-end on a clean state: Maxon App 2027.1.1, Red Giant 2027.1.0,
  patch profile, C4D start, AE without overlay, restore test.
- M5: docs, verification record, release notes.

## Risks / gotchas

- Every patch is bound to a byte hash of one exact file version. After a Maxon
  or Red Giant update, `patch` must report "untracked version" and stop.
- The patched service payload is 2026.1.0 while the Maxon App UI is 2027.1.1.
  It works today; a Maxon App update may replace the service again.
- The AEX byte pattern also matched `Topaz ... rlm1611.dll`. Exclude Topaz
  paths in the engine implementation (already done in the standalone script).
- The Red Giant installer exits 1 while Cinema 4D (or another host) is open.
- The hosts file is ReadOnly and already contains an Adobe blocklist written
  by GenP-Auto; reuse that code path, do not append a second manager.
- The C4D preference directory has a hash suffix, so enumerate the pattern
  `Maxon Cinema 4D*` instead of hardcoding one path.
- Installation and patches need elevation; reuse the existing GenP-Auto
  elevation flow and keep failures visible in the log.

## UPDATE 2026-12-20 20:50: runtime patch of Red Giant Service 2027.1.1 works

The newest service no longer needs the 2026.1.0 payload and no installer extraction is needed.
On the original 2027.1.1 service (SHA-256 99456135C7E79BF29C7B974514F59829ADAB690DEB46E3632CB8C50CFFDCD3B7)
only two byte changes are enough:

- licensing call -> mov eax,0: same prefix/postfix pattern as the OFX patch
  (prefix 448B4C24684533C0488B542448488B4C2440 + E8 rel32 + 89442420837C24200074),
  call at file offset 0xab9b80 (the only pattern hit in the service).
- string "antipiracy" -> "0ntipiracy" at file offset 0xcf1fa0.

Result hash: 86DCACAFFD9607D8E7C586EF62ADCE89B370B6340B22BF0DA0611D7FD18DABF0.
Verified: `mx1 license list` lists all RLM licenses, `mx1 product use Universe` checks out
(activated yes), Cinema 4D starts with licensetype 4. The older 2026.1.0 patch set
(5 sites incl. WinVerifyTrust thunk) is NOT required for 2027.1.1 (it has no WinVerifyTrust import).
`maxon-tool.ps1` Invoke-PatchService is rewritten to this runtime patch (hash gated); it was
tested manually (copy patched bytes elevated + restart), not yet through the script itself.

Next session: finish M1-M5 from the plan. Use the Maxon session HANDOFF (F:\Projekte\Apps\Maxon\HANDOFF.md)
and PATCHES.md for all byte values.

## Implementation (2026-12-20 evening)

- M1: `Plugins/catalog.ini` defines four hosts and four suites: Maxon App
  2027.1.1 (required prerequisite via `Required=1`), Red Giant 2027.1.0,
  Universe 2026.0.1, Cinema 4D 2027.1.1; pinned official installer URLs with
  SHA-256 and size, the shared `maxon` patch profile and its six ordered
  operations. `Plugins/README.md` records the release-note sources.
- M2: `includes/plugins.au3` implements detection, download, install, the
  hash-gated patch operations (Maxon.exe strings, runtime 2027.1.1 service
  patch, C4D license type, six OFX, twelve gated AEX files with a Topaz/rlm1611
  exclusion, telemetry hosts), backups under `Plugins\backups\<profile>\`,
  `Plugins\plugin_states.ini`, restore and the JSON status. CLI modes are
  `-ui-plugins-list`, `-ui-plugins-download`, `-ui-plugins-install`,
  `-ui-plugins-patch`, `-ui-plugins-restore`.
- M3: Rust commands in `ui/src-tauri/src/commands/plugins.rs`, the
  `ui/web/js/screens/plugins.js` screen (host chips, suite cards, progress
  card, running-host note), en/zh-CN dictionaries and demo backend. The UI
  takes host and suite lists only from the engine JSON.
- Tests: `analysis/test_plugins_patch.py` (AutoIt harness, 55 PASS) and
  `analysis/test_ui_plugins_catalog.mjs`; both are registered in
  `analysis/run_fast_checks.ps1`, together with a `-ui-plugins-list` check on
  the rebuilt engine test EXE. Fast checks: 27 passed, 0 failed, 0 skipped.
- M4 partial: host status reports three installed suites; a live re-apply of
  `maxon` against the already-patched host (temp hosts/state/backups) found
  20 files matching the recorded patched hashes and changed only the temp
  telemetry hosts block. A real download, real silent install, elevated
  patch of unpatched files, live restore and a real Tauri click-through are
  still open.
- M5: `docs/UI.md`, `docs/ARCHITECTURE.md`, `docs/VERIFICATION.md` sections
  47-49 and `docs/evidence/plugins-tab-2026-12-20.txt` record the actual
  results. No version bump, release, commit or push was made.
- Follow-up 22:00-22:25 (operator): the live UI install of Red Giant 2027.1.0
  and Universe 2026.0.1 exposed two Universe 2026.0.1 AEX builds; their
  original/patched pairs were added (12 AEX pairs) and the state now verifies
  recorded Size/MTime. The cards have two buttons: Install (download ->
  install -> patch; in place when already installed) and Restore originals.
  After AE showed "License needs activation", Maxon App 2027.1.1 was added as
  the required suite; the UI marks it Required, gates the other Install
  buttons until it is installed and the engine patches Maxon.exe plus the Red
  Giant Service. Live elevated `-ui-plugins-install maxon-app-2027` gave
  Patched 19/19 and a running service; the service stop now waits for
  STOPPED. Details: `docs/VERIFICATION.md` sections 48 and 49.

Use the Maxon session HANDOFF (F:\Projekte\Apps\Maxon\HANDOFF.md) and
PATCHES.md for the byte values; the runtime 2027.1.1 service patch replaced
the older 2026.1.0 payload approach.