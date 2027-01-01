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
| [AE_GENUINE_ALERT_PLAN.md](AE_GENUINE_ALERT_PLAN.md) | Completed and live-verified plan for the After Effects 27 Genuine-alert popup-scheduler fix, shipped in v4.2.2.12. |
| [MODULARIZATION_PLAN.md](MODULARIZATION_PLAN.md) | Engine/frontend/Rust modularization and UI rename (2026-12-15). |
| [COMPATIBILITY.md](COMPATIBILITY.md) | Creative Cloud 6.11.0 vs 6.11.1, package extraction, pattern-match evidence, implemented 6.11.1 fallback and its limits. |
| [ADOBE_APP_BUILD_SUPPORT.md](ADOBE_APP_BUILD_SUPPORT.md) | Current Adobe app/build list; also available in the app under Support > App support. |
| [ADOBE_BUILD_VALIDATION_PLAN.md](ADOBE_BUILD_VALIDATION_PLAN.md) | Plan and tool design for fast, low-risk validation of new Adobe apps and builds, including the implemented Phase 1 read-only reporter and the operator-selected next patch targets. |
| [DOWNLOADER.md](DOWNLOADER.md) | The embedded Adobe app downloader, the new human-friendly automated download/install flow, migration rules and open limits. |
| [PATCH_STATUS.md](PATCH_STATUS.md) | Patch status labels, harmless skipped files, and the log messages that require restoring a backup. |
| [PLUGIN_DOWNLOADS.md](PLUGIN_DOWNLOADS.md) | Feasibility/design for a curated third-party plugin store, including the 2026-12-16 Keyflame/Buzzheavier/Team V.R source check (idea only, not implemented). |
| [TOPAZ.md](TOPAZ.md) | Topaz page, product detection, official installer downloads, custom copy/bytes patch packs, direct Neuroserver model downloads, MSI install and CLI. |
| [TOPAZ_MODELS.md](TOPAZ_MODELS.md) | Pyrunner/Neuroserver model package sources, ETag/size pins, nested model store, Topaz ETag registration and downloader flow. |
| [TOPAZ_1.8.0_ANALYSIS.md](TOPAZ_1.8.0_ANALYSIS.md) | Analysis of the old Topaz activators against the official 1.8.0 installer, which offsets/patterns survive, the shipped 1.8.0 pack and the model-manager QML findings. |
| [VERIFICATION.md](VERIFICATION.md) | Commands, outputs, test evidence and known unverified areas. |
| [SESSION_LOG.md](SESSION_LOG.md) | Chronological record of the work, discoveries and dead ends. |
| [handoff-log.md](handoff-log.md) | Archive of the detailed handoff that preceded the short living `HANDOFF.md`. |
| [RELEASE_NOTES_v4.2.2.21.md](RELEASE_NOTES_v4.2.2.21.md) | v4.2.2.21 release notes (Photoshop and Illustrator crash regression reverted, Acrobat and Photoshop Elements EnableGood1 fix, installer-data and app-list error details). |
| [RELEASE_NOTES_v4.2.2.20.md](RELEASE_NOTES_v4.2.2.20.md) | v4.2.2.20 release notes (GenP 4.2.1-compatible Photoshop, Illustrator and Lightroom profiles, UTF-8 package data, Acrobat direct installer, Creative Cloud guard, process self-stop fix). |
| [RELEASE_NOTES_v4.2.2.19.md](RELEASE_NOTES_v4.2.2.19.md) | v4.2.2.19 release notes (Photoshop and Illustrator follow-up profiles, WinTrust / Camera Raw guard, installer diagnostics). |
| [RELEASE_NOTES_v4.2.2.18.md](RELEASE_NOTES_v4.2.2.18.md) | v4.2.2.18 release notes (Photoshop 27.2.0.15 and 28.1.0.12 hotfixes, Acrobat 26.3.22075.0 support). |
| [RELEASE_NOTES_v4.2.2.17.md](RELEASE_NOTES_v4.2.2.17.md) | v4.2.2.17 release notes (Photoshop 2027 28.1.0.12 hotfix, issue #15). |
| [RELEASE_NOTES_v4.2.2.16.md](RELEASE_NOTES_v4.2.2.16.md) | v4.2.2.16 release notes (Plugins tab for Maxon / Red Giant and Boris FX, Tiefblau theme, download, Acrobat and Lightroom fixes). |
| [RELEASE_NOTES_v4.2.2.15.md](RELEASE_NOTES_v4.2.2.15.md) | v4.2.2.15 beta release notes (install location, UXP UTF-8 patching, custom-folder app grouping). |
| [RELEASE_NOTES_v4.2.2.14.md](RELEASE_NOTES_v4.2.2.14.md) | v4.2.2.14 release notes (Topaz Photo 1.8.2 crash hotfix). |
| [RELEASE_NOTES_v4.2.2.13.md](RELEASE_NOTES_v4.2.2.13.md) | Previous v4.2.2.13 release notes (App support page, Acrobat and Photoshop Elements profiles, Topaz Photo 1.8.2). |
| [RELEASE_NOTES_v4.2.2.12.md](RELEASE_NOTES_v4.2.2.12.md) | Previous v4.2.2.12 release notes (After Effects 27 Genuine-alert popup-scheduler fix). |
| [RELEASE_NOTES_v4.2.2.11.md](RELEASE_NOTES_v4.2.2.11.md) | Previous v4.2.2.11 release notes (After Effects Genuine-alert workaround, zh-CN UI, issue #6 fix, uninstaller cleanup). |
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

Current state (2027-01-01): `main` is the integration branch. The latest
release is **GenP-Auto v4.2.2.21**
(`GenP-Auto-Setup-v4.2.2.21.exe` and `GenP-Auto-v4.2.2.21.zip`). This release
restores the v4.2.2.19 executable profiles for Photoshop 2027 28.1.0.12 and
Illustrator 31.0.1.8 to fix the immediate-close regression from v4.2.2.20
(issues #18, #20 and #36). Lightroom Classic 16.0.1.1 keeps the v4.2.2.20
profile and remains unauthorized (#33, #37 and #38). Exact Acrobat and
Photoshop Elements profiles are independent of EnableGood1 (#16), installer
data failures show the real error (#32), and the Modern UI surfaces the
app-list fetch error (#35). It includes the v4.2.2.20 content: the Acrobat
direct installer and Creative Cloud downloader guard, UTF-8 Application.json
reading, the Adobe process cleanup self-stop fix, the WinTrust guard, the
**Plugins** page, Tiefblau theme and earlier download and Lightroom changes.
The installer does a per-user installation to `%LOCALAPPDATA%\Programs\GenP-Auto`
with no UAC needed; the portable ZIP holds the UI, engine, config, Topaz and
Plugins assets and README at its root. The visible app version and Windows
binary metadata use 4.2.2.21 (`tauri.conf.json` 4.2.2+21). The classic window
remains available as **Open full window**. See [VERIFICATION.md](VERIFICATION.md)
for the verification and release record.
For what is verified for each Adobe app and build, and how new builds should
be triaged, see [ADOBE_APP_BUILD_SUPPORT.md](ADOBE_APP_BUILD_SUPPORT.md) and
[ADOBE_BUILD_VALIDATION_PLAN.md](ADOBE_BUILD_VALIDATION_PLAN.md).
