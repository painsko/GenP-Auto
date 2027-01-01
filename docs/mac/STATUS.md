# Mac port phase status

Status board for the Mac port plan ([plans/mac-port-rust.md](../../plans/mac-port-rust.md)).
Updated 2027-01-01.

| Phase | Scope | State | Notes |
|---|---|---|---|
| 0 | Mac feasibility spike (patch, re-sign, launch one app) | Passed (arm64 gate) | AE 2027 27.0.1.10 arm64 live: `genp-engine -ui-patch` with `mac/profiles/macos/aftereffects-2027.ini` (3 patterns in `AfterFXLib`), deep re-sign, strict verify, launch to Home screen without licence prompt or NGL error 224. Open: Intel/x86_64, live restore, legal review. See [PHASE-0.md](PHASE-0.md). |
| 1 | Rust core and Mac host skeleton | Done (code level) | `genp-core` has config, state, profiles, backup, scan plan and SHA-256. `genp-cli` implements `-ui-scan` and `-ui-patch` JSON contract. Tauri host compiles on macOS (`cargo check`), hides Windows-only screens via `html[data-platform]`. Open: real app start (no `tauri build` run). |
| 2 | Mach-O scan, patch, backup, re-sign | In progress | `genp-platform-macos` does Mach-O/FAT parsing, bundle + Info.plist, codesign query/resign/verify, launch. Re-sign signs per item with `--preserve-metadata=flags`, verifies, and falls back to deep signing with top-level entitlements. Workspace tests green. Live patch + re-sign verified on AE 2027 arm64. |
| 3 | Profiles for first apps (Photoshop, Illustrator, Premiere Pro, After Effects) | In progress | First Mac profile live: `mac/profiles/macos/aftereffects-2027.ini` (AE 27.0.1.10 arm64). Photoshop, Illustrator, Premiere Pro still need installed apps and research. |
| 4 | Migration and cross-platform feature parity | Not started | Needs Phases 1 to 3. |
| 5 | Packaging and distribution (DMG, Developer ID, notarization) | Not started | Needs a working Mac build. |

Phase 0 gate passed on Apple Silicon (AE 2027 arm64). Phase 3 can start for the
next apps; the downloader and system helpers stay out until later phases.
