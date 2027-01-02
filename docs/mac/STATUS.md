# Mac port phase status

Status board for the Mac port plan ([plans/mac-port-rust.md](../../plans/mac-port-rust.md)).
Updated 2027-01-02.

| Phase | Scope | State | Notes |
|---|---|---|---|
| 0 | Mac feasibility spike (patch, re-sign, launch one app) | Passed (arm64 gate) | AE 2027 27.0.1.10 arm64 live: `genp-engine -ui-patch` with `mac/profiles/macos/aftereffects-2027.ini` (3 patterns in `AfterFXLib`), deep re-sign, strict verify, launch to Home screen without licence prompt or NGL error 224. Live in-place patch of `/Applications` AE now works through the app (see below). Open: Intel/x86_64, live restore, legal review. See [PHASE-0.md](PHASE-0.md). |
| 1 | Rust core and Mac host skeleton | Done | `genp-core` has config, state, profiles, backup, scan plan and SHA-256. `genp-cli` implements `-ui-scan`, `-ui-patch` and `-ui-plugins-*` with the JSON contract. Tauri host runs on macOS as `GenP-Auto.app` (bundled engine and profiles), hides Windows-only screens via `html[data-platform]`, and has a macOS Options picker for the apps folder. |
| 2 | Mach-O scan, patch, backup, re-sign | In progress | `genp-platform-macos` does Mach-O/FAT parsing, bundle + Info.plist, codesign query/resign/verify, launch. Re-sign signs per item with `--preserve-metadata=flags`, verifies, and falls back to deep signing with top-level entitlements. Patching a root-owned app in `/Applications` uses a user-owned staging copy in the product folder (ditto), patch, ad-hoc re-sign, then swap into place; the original stays as `<name>.genp-original`. macOS App Management permission is needed once for GenP-Auto. Workspace tests green. Live patch + re-sign + launch verified on AE 2027 arm64 from `/Applications`. |
| 3 | Profiles for first apps (Photoshop, Illustrator, Premiere Pro, After Effects) | In progress | First Mac profile live: `mac/profiles/macos/aftereffects-2027.ini` (AE 27.0.1.10 arm64). Plugin profiles: Maxon App 2027.1.1 (`maxon-app`), Sapphire 2027.0.1, Continuum 2027.0.2, plus research record `creative-cloud-611.ini`. Engine plugin modes `-ui-plugins-list/install/patch/restore` are implemented for the three suites; no installer download. Plugins are not installed on the test Mac, so plugin tests use fixture copies with the real profiles. No live AE plugin render test yet. Photoshop, Illustrator, Premiere Pro still need installed apps and research. |
| 4 | Migration and cross-platform feature parity | Not started | Needs Phases 1 to 3. |
| 5 | Packaging and distribution (DMG, Developer ID, notarization) | In progress | `mac/scripts/build-app.sh` builds release engine + UI, stages `mac/dist/GenP-Auto.app` (engine in `Contents/Resources/engine`, profiles in `Contents/Resources/profiles/macos`, icns icon), ad-hoc signs it, and creates `GenP-Auto-4.2.2-macOS-arm64.dmg`. No Developer ID signing and no notarization yet. |

## Changes on 2027-01-02

- `-ui-patch` patches root-owned apps without a Terminal chown: when target files are not writable it clones the app bundle with `ditto` into a hidden staging bundle in the same product folder, patches and re-signs the copy, swaps it into place, and keeps the original as `<name>.genp-original`. Swap errors roll back and keep the installed app untouched.
- `-ui-scan` / `-ui-patch` find apps inside Adobe product folders (one level below `/Applications`) and emit valid JSON for `roots`.
- `-ui-plugins-list/install/patch/restore` support Maxon App 2027, Sapphire 2027 and Continuum 2027 (detect, patch, backup, re-sign, restore; install patches an installed suite; download/install of official packages is unavailable on macOS).
- Tauri host: Options screen has a macOS Apps folder picker (stored in `~/Library/Application Support/com.leg1tfx.genpauto/apps-root.txt`, default `/Applications` and `~/Applications`), engine and profiles are found inside the app bundle, and the Plugins screen is adapted for macOS.
- UI icons formerly using Segoe Fluent Icons / Segoe MDL2 Assets are inline SVG masks; the Windows font dependency is removed.
- Plugin catalogue: the 2027-01-02 selection from the main PC is mapped in [Plugins/SELECTION.md](../../Plugins/SELECTION.md). Windows has 5 supported suites and 11 planned suites; macOS lists 3 supported suites (Maxon App, Sapphire, Continuum) and 12 planned suites (Red Giant plus the 11 new packages). Planned entries show "In progress" and refuse download and install. Topaz Video stays on the Windows Topaz page; macOS Topaz is a later task.
- Workspace tests: `cargo test --workspace --manifest-path mac/rust/Cargo.toml` green (7 genp-cli unit, 9 cli, 2 plugins_cli, 26 genp-core, 1 genp-platform, 19 genp-platform-macos).

Phase 0 gate passed on Apple Silicon (AE 2027 arm64). Next work: live plugin
patch tests once the official suites are installed, Photoshop/Illustrator/Premiere
Pro profiles, Developer ID and notarization, Intel/x86_64.
