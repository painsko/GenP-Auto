# Mac port phase status

Status board for the Mac port plan ([plans/mac-port-rust.md](../../plans/mac-port-rust.md)).
Updated 2027-01-01.

| Phase | Scope | State | Notes |
|---|---|---|---|
| 0 | Mac feasibility spike (patch, re-sign, launch one app) | Blocked | Gate scripts ready (`mac/scripts/gate0.sh`, `inspect-app.sh`, `adhoc-resign.sh`). Target app: After Effects 2027. No Adobe app installed on this Mac, no Mac pattern set yet. See [PHASE-0.md](PHASE-0.md). |
| 1 | Rust core and Mac host skeleton | Done (code level) | `genp-core` has config, state, profiles, backup, scan plan and SHA-256. `genp-cli` implements `-ui-scan` and `-ui-patch` JSON contract. Tauri host compiles on macOS (`cargo check`), hides Windows-only screens via `html[data-platform]`. Open: real app start (no `tauri build` run). |
| 2 | Mach-O scan, patch, backup, re-sign | In progress | `genp-platform-macos` does Mach-O/FAT parsing, bundle + Info.plist, codesign query/resign/verify, launch. Tests: 55 workspace tests green. Live test on a real Adobe app still blocked by Phase 0. |
| 3 | Profiles for first apps (Photoshop, Illustrator, Premiere Pro, After Effects) | Blocked | Needs Phase 0 result and installed apps. |
| 4 | Migration and cross-platform feature parity | Not started | Needs Phases 1 to 3. |
| 5 | Packaging and distribution (DMG, Developer ID, notarization) | Not started | Needs a working Mac build. |

Open gate: Phase 0. Do not build the downloader or other helpers before it
passes.
