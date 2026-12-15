# Documentation index

Entry point and handoff: [../HANDOFF.md](../HANDOFF.md).

| Document | Contents |
|---|---|
| [WORKSPACE_MAP.md](WORKSPACE_MAP.md) | What exists where, source provenance, large downloads, how to tell final release from scratch. |
| [BUILD.md](BUILD.md) | AutoIt toolchain, compile command, metadata/self-hash, validation, and every build/environment trap encountered. |
| [UI.md](UI.md) | UI redesign details, code map, preview/test workflow, screenshots. |
| [COMPATIBILITY.md](COMPATIBILITY.md) | Creative Cloud 6.11.0 vs 6.11.1, package extraction, pattern-match evidence, implemented 6.11.1 fallback and its limits. |
| [DOWNLOADER.md](DOWNLOADER.md) | The embedded Adobe app downloader, the new human-friendly automated download/install flow, migration rules and open limits. |
| [VERIFICATION.md](VERIFICATION.md) | Commands, outputs, test evidence and known unverified areas. |
| [SESSION_LOG.md](SESSION_LOG.md) | Chronological record of the work, discoveries and dead ends. |
| [RELEASE_NOTES_v4.2.2.7.md](RELEASE_NOTES_v4.2.2.7.md) | Current v4.2.2.7 release notes (published stable; Windows installer). |
| [RELEASE_NOTES_v4.2.2.6.md](RELEASE_NOTES_v4.2.2.6.md) | Previous v4.2.2.6 release notes (published; new Tauri 2 UI default). |
| [RELEASE_NOTES_v4.2.2.5.md](RELEASE_NOTES_v4.2.2.5.md) | Previous v4.2.2.5 release notes (published). |
| [RELEASE_NOTES_v4.2.2.4.md](RELEASE_NOTES_v4.2.2.4.md) | Previous v4.2.2.4 release notes (never published). |
| [RELEASE_NOTES_v4.2.2.3.md](RELEASE_NOTES_v4.2.2.3.md) | Previous v4.2.2.3 release notes (published). |
| [evidence/](evidence/) | Generated check outputs (pattern matrix, source/config check, binary hashes, self-hash check, OVD help). |

Current state (2026-12-15): `main` is the integration branch and **GenP-Auto
v4.2.2.7** (`GenP-Auto-Setup-v4.2.2.7.exe`, the Windows installer) is the
published stable release. The installer bundles the new Tauri 2 UI
(`GenP-Auto.exe`), the AutoIt engine/classic window (`GenP-Auto-engine.exe`),
`config.ini` and the documentation (`docs\README.md`, `docs\AGB.txt`,
`docs\CREDITS.txt`). The README is installed into the `docs` folder and
linked from the Start Menu, not placed next to the EXEs. The new UI is the
default window (Home, Install, Options, Pop-up fixes, Help, Log); the classic
tabbed window remains available as **Open full window**. All features of
v4.2.2.5 remain: in-app GitHub update check (classic window), Adobe Downloads
cleanup with a pre-download free-space check, verified exact-build profiles
for the five remaining After Effects 27.0.1.10 support files, real CC
6.11.1.1.9 profiles, safer AdobeUpdateService handling, hardened installer-set
mirrors, CI automation, full-scope automatic patching, automatic continuation
after a manual installer run and the headless `-clara-*` engine CLI. The real
CC 6.11.1.1.9 profiles are binary-verified; live CC install/launch remains
blocked at Adobe's installer sign-in. The v4.2.2.3 automatic-patch E2E passed.
See VERIFICATION.md section 17 for v4.2.2.7 evidence, section 16 for v4.2.2.6,
section 15 for v4.2.2.5 and section 14 for v4.2.2.4.
