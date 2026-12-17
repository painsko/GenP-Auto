# Documentation index

Start with [../AGENTS.md](../AGENTS.md) for how to work in the repo,
[ARCHITECTURE.md](ARCHITECTURE.md) for the component map, and
[../HANDOFF.md](../HANDOFF.md) for the current state. Older handoff snapshots are
in [handoff-log.md](handoff-log.md).

| Document | Contents |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | Component map, UI-to-engine data flow, runtime layout, dependencies, and boundaries. |
| [index.html](index.html) | GPA landing page, live at https://painsko.github.io/GenP-Auto/ via GitHub Pages (`main` / `/docs`); assets live under [assets/](assets/). Verification is in section 26 of [VERIFICATION.md](VERIFICATION.md). |
| [WORKSPACE_MAP.md](WORKSPACE_MAP.md) | What exists where, source provenance, large downloads, how to tell final release from scratch. |
| [BUILD.md](BUILD.md) | AutoIt toolchain, compile command, metadata/self-hash, validation, and every build/environment trap encountered. |
| [UI.md](UI.md) | UI redesign details, code map, preview/test workflow, screenshots. |
| [UI_LOCALIZATION_PLAN.md](UI_LOCALIZATION_PLAN.md) | Plan for translating the Tauri main UI (Simplified Chinese first); scope, design, steps, and tests. |
| [MODULARIZATION_PLAN.md](MODULARIZATION_PLAN.md) | Engine/frontend/Rust modularization and UI rename (2026-12-15). |
| [COMPATIBILITY.md](COMPATIBILITY.md) | Creative Cloud 6.11.0 vs 6.11.1, package extraction, pattern-match evidence, implemented 6.11.1 fallback and its limits. |
| [DOWNLOADER.md](DOWNLOADER.md) | The embedded Adobe app downloader, the new human-friendly automated download/install flow, migration rules and open limits. |
| [PATCH_STATUS.md](PATCH_STATUS.md) | Patch status labels, harmless skipped files, and the log messages that require restoring a backup. |
| [PLUGIN_DOWNLOADS.md](PLUGIN_DOWNLOADS.md) | Feasibility/design for a curated third-party plugin store, including the 2026-12-16 Keyflame/Buzzheavier/Team V.R source check (idea only, not implemented). |
| [TOPAZ.md](TOPAZ.md) | Topaz page, product detection, official installer downloads, custom copy/bytes patch packs, direct Neuroserver model downloads, MSI install and CLI. |
| [TOPAZ_MODELS.md](TOPAZ_MODELS.md) | Pyrunner/Neuroserver model package sources, ETag/size pins, nested model store, Topaz ETag registration and downloader flow. |
| [TOPAZ_1.8.0_ANALYSIS.md](TOPAZ_1.8.0_ANALYSIS.md) | Analysis of the old Topaz activators against the official 1.8.0 installer, which offsets/patterns survive, the shipped 1.8.0 pack and the model-manager QML findings. |
| [VERIFICATION.md](VERIFICATION.md) | Commands, outputs, test evidence and known unverified areas. |
| [SESSION_LOG.md](SESSION_LOG.md) | Chronological record of the work, discoveries and dead ends. |
| [handoff-log.md](handoff-log.md) | Archive of the detailed handoff that preceded the short living `HANDOFF.md`. |
| [RELEASE_NOTES_v4.2.2.10.md](RELEASE_NOTES_v4.2.2.10.md) | v4.2.2.10 release notes (Topaz page and direct AI model downloads; issue #5 status fix). |
| [RELEASE_NOTES_v4.2.2.9.md](RELEASE_NOTES_v4.2.2.9.md) | Previous v4.2.2.9 release notes (issue #4 status display and reduced-motion spinner fix). |
| [RELEASE_NOTES_v4.2.2.8.1.md](RELEASE_NOTES_v4.2.2.8.1.md) | Previous published v4.2.2.8.1 release notes (patch-result/full-log fixes, portable ZIP, longer version). |
| [RELEASE_NOTES_v4.2.2.8.md](RELEASE_NOTES_v4.2.2.8.md) | Previous published v4.2.2.8 release notes (maintenance: modularization, UI rename, repo cleanup). |
| [RELEASE_NOTES_v4.2.2.7.md](RELEASE_NOTES_v4.2.2.7.md) | Previous published v4.2.2.7 release notes (Windows installer, UI and engine updates). |
| [RELEASE_NOTES_v4.2.2.6.md](RELEASE_NOTES_v4.2.2.6.md) | Previous published v4.2.2.6 release notes (portable ZIP, new Tauri 2 UI default). |
| [RELEASE_NOTES_v4.2.2.5.md](RELEASE_NOTES_v4.2.2.5.md) | Previous v4.2.2.5 release notes (published). |
| [RELEASE_NOTES_v4.2.2.4.md](RELEASE_NOTES_v4.2.2.4.md) | Previous v4.2.2.4 release notes (never published). |
| [RELEASE_NOTES_v4.2.2.3.md](RELEASE_NOTES_v4.2.2.3.md) | Previous v4.2.2.3 release notes (published). |
| [evidence/](evidence/) | Generated check outputs (pattern matrix, source/config check, binary hashes, self-hash check, OVD help). |

Current state (2026-12-16): `main` is the integration branch. v4.2.2.8 split
the AutoIt engine into `includes/*.au3`, split the Tauri frontend/Rust into
modules and renamed the UI folder `clara/` -> `ui/` (CLI flags `-ui-*`); see
[MODULARIZATION_PLAN.md](MODULARIZATION_PLAN.md). The current
release is **GenP-Auto v4.2.2.10** (published 2026-12-16)
(`GenP-Auto-Setup-v4.2.2.10.exe` plus `GenP-Auto-v4.2.2.10.zip`, both from
the same `g_Version`). The installer does a per-user installation to
`%LOCALAPPDATA%\Programs\GenP-Auto` with no UAC needed; the portable ZIP holds
the same UI, engine, config, Topaz assets and README at its root. v4.2.2.10
adds the Topaz page (official Topaz Video 1.8.0 install/patch/restore and
direct Neuroserver AI model downloads) and includes the issue #5 status fix:
a no-match `Modified` file or an inapplicable UXP correction becomes
`Unverified`, while real read/backup/write/verification failures stay under
**Needs patch**. It also includes the v4.2.2.9 fixes: for GitHub issue #4,
Home counts only `Unpatched`/`Modified` files under **Needs
patching** and shows `Unknown`/`Skipped`/`Unverified`/`Unsupported` files in a
separate **Not verified** stat. The engine remembers no-match patch attempts
by file hash and configuration/engine fingerprint, and the loading spinner
stays static when Windows animations are disabled. The four-part version
4.2.2.10 is also used for the Tauri and Windows binary metadata
(`tauri.conf.json` 4.2.2+10). The
installer bundles the new Tauri 2 UI (`GenP-Auto.exe`), the AutoIt engine/
classic window (`GenP-Auto-engine.exe`), `config.ini`, the Topaz assets and the documentation
(`docs\README.md`, `docs\AGB.txt`, `docs\CREDITS.txt`); the README is
installed into `docs` and linked from the Start Menu, not placed next to the
EXEs. The previous v4.2.2.9 release remains available. The new UI is the
default window (Home, Install, Topaz, Options, Pop-up fixes, Help, Log); Home has
checkable app cards with Adobe app icons for **Patch selected** / **Patch all**;
the new UI also runs the GitHub update check and shows an Update available
banner; the classic tabbed
window remains available as **Open full window**. Pop-up fixes include the full
set of controls inside each panel (hosts schedules/URL, WinTrust app selection/
trust path/registry keys, proxy targeting/log and per-app firewall rules). All features of
v4.2.2.5 remain: in-app GitHub update check (classic window and new UI), Adobe Downloads
cleanup with a pre-download free-space check, verified exact-build profiles
for the five remaining After Effects 27.0.1.10 support files, real CC
6.11.1.1.9 profiles, safer AdobeUpdateService handling, hardened installer-set
mirrors, CI automation, full-scope automatic patching, automatic continuation
after a manual installer run and the headless `-ui-*` engine CLI. The real
CC 6.11.1.1.9 profiles are binary-verified; live CC install/launch remains
blocked at Adobe's installer sign-in. The v4.2.2.3 automatic-patch E2E passed.
An in-place installer update keeps `config.ini` options and custom Adobe/
WinTrust paths; the UI theme and separate state files are not overwritten.
See VERIFICATION.md section 20 for v4.2.2.9 evidence, section 19 for
v4.2.2.8.1, section 18 for v4.2.2.8, section 17 for v4.2.2.7, section 16 for
v4.2.2.6, section 15 for v4.2.2.5 and section 14 for v4.2.2.4. Section 22
records v4.2.2.10; section 21 records the issue #5 fix details.
Section 23 records the unreleased issue #6 CC OS-override gate fix and UXP
diagnostic improvements (version still 4.2.2.10; no new release published).
