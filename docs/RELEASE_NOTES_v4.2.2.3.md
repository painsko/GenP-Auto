# GenP-Auto v4.2.2.3 (beta)

Follow-up beta for the v4.2.2 line. It keeps the complete automatic download →
install → migrate → patch chain from v4.2.2.2 and removes the remaining manual
steps in that chain.

## Highlights

- **Fully automatic patch after install:** after a successful silent install,
  the completion dialog no longer waits for a **Close** click. GenP-Auto closes
  it itself after a short moment and starts the queued patch immediately. The
  patching stays on the Downloads tab; when it finishes the tool returns to the
  Downloads tab and shows the patch result there and in the activity log.
- **Downloads is now the second tab:** order is Main, Downloads, Options,
  WinTrust, Hosts, Proxy, Firewall, AGS, Log. New tab constants
  `$g_iDownloadsTabIndex` and `$g_iLogTabIndex` replace the old hardcoded
  index.
- **Clearer automatic status:** the Downloads status line reports progress while
  the automatic patch runs and gives a final patched/unpatched summary. If the
  automatic patch is cancelled at the Adobe-process or config prompt, the same
  line says so and points to the Main tab.
- **Desktop verification:** the v4.2.2.2 chain was run on a normal Windows
  desktop on 2026-12-15 with After Effects 27.0.1. Download, silent install,
  migration (3091 files, 0 errors) and automatic patch completed;
  `AfterFXLib.dll` was patched and After Effects 27.0.1 started and worked.
  The earlier clean-sandbox DynamicLink launch dialog did not reproduce on the
  normal desktop.

## Verification in this build

- `Au3Check` exit 0; `verify_source_config.py`, `verify_cc6111.py`,
  `verify_matrix.py`, `test_manifest_parse.py`, `test_migration_fixture.py`
  and `test_migration_extra.py` pass.
- `test_ui_clickthrough.py` passed on the rebuilt no-admin test build: the
  Downloads tab is reachable at index 1, the three header links are the only
  controls that retain `SS_NOTIFY`, the app dropdown opens with a real mouse
  click, and the version list fills from Adobe's live manifest.
- Release EXE (v4.2.2.3, x64, admin manifest, self-hash valid):
  72,180,816 bytes, SHA-256
  `DE7EBFC1A4F00521CF30E12A93E118B4D75D114DE0A8FE6BF5B49B8246BB524C`.
- Release ZIP `GenP-Auto-v4.2.2.3.zip` (4 entries, `testzip() = None`):
  71,693,146 bytes, SHA-256
  `C82E7329A834767C217C9D877E026FFA62B1A3783ED9B85CD7C11569EB94B1D1`.

## Not verified

- No fresh multi-GB download/install E2E was run from the 4.2.2.3 build itself;
  the real desktop run that proved the AE chain used 4.2.2.2. The 4.2.2.3
  changes are UI/flow changes covered by compilation, source checks and the UI
  regression test.
- The elevated manual-fallback button, the task-dialog failure-path button,
  live Creative Cloud 6.11.1 shell, installer-set fallback URLs and code
  signing remain open as listed in `HANDOFF.md`.
- The five After Effects support files without verified build profiles are
  still left unchanged by design.

## Install

Extract `GenP-Auto.exe`, `config.ini`, `Skull.ico` and `README.md` into one
writable folder and start `GenP-Auto.exe` as administrator. Existing
`Adobe Downloads` folders and `.bak` backups can be kept.
