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

Current state (2026-12-24): `main` is the integration branch. The latest
release is **GenP-Auto v4.2.2.18**
(`GenP-Auto-Setup-v4.2.2.18.exe` and `GenP-Auto-v4.2.2.18.zip`). This hotfix
adds the exact Photoshop 2026 27.2.0.15 profile (issue #17), the Photoshop
2027 28.1.0.12 Home Screen 6.js patch (issue #18 and the remaining activation
window from #15), and the Acrobat 26.3.22075.0 / NGL 1.17.0.4 profiles with
stale-backup recovery (issue #16). It includes v4.2.2.17 and v4.2.2.16: the
**Plugins** page for Maxon / Red Giant and Boris FX (Sapphire 2027.0.1 and
Continuum 2027.0.2), the Tiefblau theme and UI polish, and the download-stall,
Photoshop package-language, Acrobat stale-backup and Lightroom cloud status
changes. The installer does a per-user installation to
`%LOCALAPPDATA%\Programs\GenP-Auto` with no UAC needed; the portable ZIP holds
the UI, engine, config, Topaz and Plugins assets and README at its root. The
release includes the Tauri 2 UI in English and Simplified Chinese, the in-app
App support page, exact-build profiles for Acrobat 26.3.22210.0 / 26.3.22075.0
with NGL 1.17.0.7 / 1.17.0.4, Photoshop 28.1.0.12 / 28.0.1.8 / 27.2.0.15,
Photoshop Beta 28.2.0.3774 and the Photoshop Elements 27.0.0.0 editor, Topaz
Photo 1.8.2 and Topaz Video 1.8.0 support, and the After Effects 27
Genuine-alert popup-scheduler fix. The visible app version and Windows binary
metadata use 4.2.2.18 (`tauri.conf.json` 4.2.2+18). The classic window remains
available as **Open full window**. See [VERIFICATION.md](VERIFICATION.md)
section 72 for the release, section 71 for the issue #16 fix, section 70 for
the issue audit, section 69 for issue #18, section 68 for issue #17, section
67 for v4.2.2.17, section 66 for the issue #15 fix, section 65 for v4.2.2.16,
section 63 for the Boris FX validation, section 46 for the v4.2.2.15 beta,
section 42 for the v4.2.2.14 hotfix evidence, section 41 for the v4.2.2.13
release, section 40 for Topaz Photo, section 39 for Acrobat, section 35 for
Photoshop Elements, section 33 for the probe, section 32 for App support, and
section 30 for the AE popup-scheduler fix.
For what is verified for each Adobe app and build, and how new builds should
be triaged, see [ADOBE_APP_BUILD_SUPPORT.md](ADOBE_APP_BUILD_SUPPORT.md) and
[ADOBE_BUILD_VALIDATION_PLAN.md](ADOBE_BUILD_VALIDATION_PLAN.md).
