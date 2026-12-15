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
| [RELEASE_NOTES_v4.2.2.7.md](RELEASE_NOTES_v4.2.2.7.md) | Prepared v4.2.2.7 installer notes (NOT published; withdrawn pending operator approval). |
| [RELEASE_NOTES_v4.2.2.6.md](RELEASE_NOTES_v4.2.2.6.md) | Current published v4.2.2.6 release notes (new Tauri 2 UI default). |
| [RELEASE_NOTES_v4.2.2.5.md](RELEASE_NOTES_v4.2.2.5.md) | Previous v4.2.2.5 release notes (published). |
| [RELEASE_NOTES_v4.2.2.4.md](RELEASE_NOTES_v4.2.2.4.md) | Previous v4.2.2.4 release notes (never published). |
| [RELEASE_NOTES_v4.2.2.3.md](RELEASE_NOTES_v4.2.2.3.md) | Previous v4.2.2.3 release notes (published). |
| [evidence/](evidence/) | Generated check outputs (pattern matrix, source/config check, binary hashes, self-hash check, OVD help). |

Current state (2026-12-15): `main` is the integration branch. The current
**published** stable release is still **GenP-Auto v4.2.2.6** (portable ZIP
with `GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `README.md`).
The **v4.2.2.7 Windows installer** (`GenP-Auto-Setup-v4.2.2.7.exe`) is built
locally but **not published**: its GitHub release was withdrawn on
2026-12-15 pending operator approval. The "Zugriff verweigert" error was
caused by launching the unsigned installer from inside the DSH workspace
(unsigned executables there cannot write to `%TEMP%` in this environment);
the installer was switched to a per-user installation
(`%LOCALAPPDATA%\Programs\GenP-Auto`, no UAC) and re-tested non-elevated
from the Downloads folder. The prepared installer bundles the new Tauri 2 UI
(`GenP-Auto.exe`), the AutoIt engine/classic window (`GenP-Auto-engine.exe`),
`config.ini` and the documentation (`docs\README.md`, `docs\AGB.txt`,
`docs\CREDITS.txt`); the README is installed into `docs` and linked from the
Start Menu, not placed next to the EXEs. Do not publish it without explicit
operator approval. The new UI is the
default window (Home, Install, Options, Pop-up fixes, Help, Log); Home has
per-app checkboxes with software icons for **Patch selected** / **Patch all**;
the classic tabbed window remains available as **Open full window**. All features of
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
