# Architecture

GenP-Auto is a Windows desktop application built from three layers: a Tauri 2
web UI and Rust host, an AutoIt engine that owns the system work, and release
packaging around both executables. The UI renders state and sends commands; the
engine scans, downloads, installs, migrates, patches, and records state. The
engine can also run on its own as the classic tabbed window.

## Components

| Component | Location | Responsibility |
|---|---|---|
| Frontend | `ui/web/` | HTML/CSS and plain ES modules. `app.js` boots `js/boot.js`; `js/state.js`, `js/api.js`, `js/events.js`, `js/ui.js`, and `js/update.js` support the screens under `js/screens/`. |
| Rust host | `ui/src-tauri/src/` | Tauri 2 commands registered in `main.rs`. `engine.rs` starts the engine and reads its JSON output; `state.rs` locates the engine and selects the cache directory; `ini.rs` and `util.rs` handle config and helpers. |
| Tauri config | `ui/src-tauri/tauri.conf.json` | Window, frontend distribution path, product name, and bundled version metadata. `manifest.xml` requests elevation for release builds. |
| AutoIt engine | `work/GenP-v4.2.2-UI/GenP-v4.2.2.au3` | Entrypoint with globals, top-level initialization, main loop, and includes. Compiled to `GenP-Auto-engine.exe`. |
| Engine CLI | `work/GenP-v4.2.2-UI/includes/ui-cli.au3` | Hidden `-ui-*` modes that return JSON status, scan, patch, install, pop-up, Topaz and Plugins results to the Rust host. |
| Classic window | `includes/ui-classic.au3` | Tabbed window retained as **Open full window**, including advanced downloader and log controls. |
| Patch engine | `includes/patch-engine.au3`, `includes/patch-profiles.au3` | File scan, exact-build and generic profiles, UXP handling, patch verification, rollback, and status classification. |
| Install and migrate | `includes/download-install.au3`, `includes/migration.au3` | Adobe manifest handling, OVD downloads, installer-set completion, silent install, and plugin/preset migration. |
| State and diagnostics | `includes/config-state.au3`, `includes/diagnostics.au3` | `config.ini` options, `patch_states.ini` ledger, logging, and progress reporting. |
| System fixes | `includes/popup-*.au3`, `includes/system-cleanup.au3`, `includes/update-check.au3` | Hosts, WinTrust, Proxy, Firewall, AGS, cleanup helpers, and GitHub update checks. |
| Topaz | `includes/topaz.au3`, `Topaz/` | Topaz product detection, installer and model downloads, patch pack application/restore, and model registration. |
| Plugins | `includes/plugins.au3`, `Plugins/` | Maxon / Red Giant host/suite catalogue, pinned downloads, hash-gated patch profile (Maxon App, service, C4D pref, OFX/AEX license calls, telemetry hosts), backups, restore and state. |
| Installer | `installer/GenP-Auto.iss`, `installer/MergeSettings.iss` | Inno Setup package layout, shortcuts, upgrade merge of `config.ini`, and AGB/Credits pages. |
| Verification | `analysis/` | Build scripts, patch/migration/Topaz fixtures, UI model tests, and CI runner. |

## Data flow

```mermaid
flowchart LR
  Web["ui/web ES modules"] -->|Tauri invoke| Host["Rust host ui/src-tauri"]
  Host -->|hidden -ui-* CLI| Engine["GenP-Auto-engine.exe (AutoIt)"]
  Engine --> Result["JSON result and engine log in cache dir"]
  Result --> Host
  Host --> Web
  Engine --> Config["config.ini and patch_states.ini"]
  Engine --> System["Adobe apps, backups, downloads, Adobe/Topaz installs"]
  Installer["Inno Setup installer"] --> Runtime["GenP-Auto.exe + engine + config.ini + Topaz/ + docs"]
  Runtime --> Host
  Runtime --> Engine
```

1. The user starts the elevated `GenP-Auto.exe`. Tauri loads the frontend from
   `ui/web/`.
2. A screen calls a Tauri command such as `run_scan`, `run_patch`, `start_install`,
   or a `topaz_*` / `plugins_*` command. The Rust command resolves the engine and a cache
   directory under the app cache folder, which `GENP_UI_CACHE_DIR` can override.
3. The Rust host starts `GenP-Auto-engine.exe` from its own directory with a
   hidden child process and an output path, for example
   `-ui-scan <cache>\scan.json` or `-ui-patch <cache>\scan.json [apps...]`.
   Classic-window commands use the engine directly with `-nosplash` and `-tab`.
4. The AutoIt CLI handler performs the work in the engine modules, writes a JSON
   result and a matching log, then exits. Rust reads the JSON, validates that
   the run completed, and returns it to JavaScript for rendering.
5. The engine reads and updates `config.ini`, `patch_states.ini`, logs, installed
   Adobe/Topaz files, downloads, and `.bak` backups next to the engine or in the
   platform-specific data folders. The Rust host never patches files itself.

## Runtime layout

The release must keep these items together:

| Item | Role |
|---|---|
| `GenP-Auto.exe` | Tauri 2 UI; requests administrator privileges. |
| `GenP-Auto-engine.exe` | AutoIt engine and classic window. |
| `config.ini` | Patch targets, profiles, options, and visible version `ConfigVer`. |
| `patch_states.ini` | Local status ledger. Its `[Unverified]` entries remember no-match results for the current file hash and engine/config fingerprint. |
| `Topaz/` | Topaz catalogues and patch packs, used only by the Topaz page. |
| `Plugins/` | Maxon / Red Giant catalogue (`catalog.ini`) and README. Downloads, `backups\`, logs and `plugin_states.ini` are created at runtime and are not shipped. |
| `docs/README.md`, `docs/AGB.txt`, `docs/CREDITS.txt` | Installed user guide and legal/credits texts. |
| `Adobe Downloads/` | Created at runtime for cached installer sources; not shipped. |

The installer deploys to `%LOCALAPPDATA%\Programs\GenP-Auto` by default. The
portable ZIP contains the same runtime files at its root. `GenP-Auto/` in this
repository is the staging folder for release inputs, not a development scratch
area. Inno Setup also installs and registers `unins000.exe` in Windows
Installed apps and the Start Menu. `installer/UninstallCleanup.iss` adds an
optional post-uninstall cleanup for generated install-folder data and the
per-user Tauri cache; it never recursively deletes a custom install folder.

## Build shape

- `analysis/build_compile.ps1` compiles the AutoIt entrypoint with
  `Aut2exe_x64.exe`, adds Windows metadata through `-WithMetadata`, and appends
  the `GENP_SELFHASH_01` trailer. It must run with the `includes/` folder beside
  the entry source.
- `analysis/build_ui.ps1` builds the Rust/Tauri host with Cargo and copies
  `GenP-Auto.exe` into the release folder. The release manifest requests
  elevation; tests can use the non-admin manifest.
- `analysis/build_installer.ps1` builds the Inno Setup installer from the staged
  `GenP-Auto/` files. `analysis/build_release.ps1` orchestrates engine, UI,
  installer, and portable ZIP. Details and preconditions are in
  [BUILD.md](BUILD.md).

## Dependencies

- Windows 10/11 x64 and Microsoft Edge WebView2 Runtime.
- AutoIt 3.3.16.1 (build and syntax checks; ignored under `tools/autoit/`).
- Rust and Cargo with the MSVC toolchain; Tauri 2, serde, serde_json, and rfd
  crates as declared in `ui/src-tauri/Cargo.toml`.
- Inno Setup 7.1.1 for packaging, normally at ignored
  `tools/InnoSetup7/ISCC.exe`.
- Python 3.12+ and Node.js for tests. There are no npm dependencies for the web
  frontend and no bundler step.

## Boundaries and limits

- The application is Windows-only. The engine owns file mutation and requires
  elevation; child processes inherit the UI's token.
- Profile coverage is finite. Unknown core builds stay `Unsupported`; helpers
  or files without a verified match stay unchanged. Status policy is described
  in [PATCH_STATUS.md](PATCH_STATUS.md) and the exact evidence in
  [VERIFICATION.md](VERIFICATION.md).
- The engine is compiled AutoIt, not a native Rust implementation. A broad UI
  scan can take tens of seconds.
- Topaz support ships the Video 1.8.0 and Photo 1.8.2 product/patch packs. Only
  Topaz Video has rows in the shipped AI model list.
- The **Plugins** tab ships the Maxon / Red Giant and Boris FX catalogue: four
  host chips and five suites: **Maxon App 2027.1.1** (marked `Required=1`),
  Red Giant 2027.1.0 (includes Universe 2027.1.0), Cinema 4D 2027.1.1,
  Sapphire 2027.0.1 and Continuum 2027.0.2. There is no separate Universe
  suite; its old 2026.0.1 installer downgraded Universe and was removed.
  Every suite has a pinned installer. Maxon suites share the `maxon` patch
  profile; the two Boris FX suites use the hash-gated `byte_patch` profiles
  `sapphire-2027` and `continuum-2027`. Continuum's ZIP download is extracted
  with the bundled .NET `ZipFile` before its inner installer runs. A suite card
  has two buttons: Install (download -> install -> patch, in place when
  already installed) and Restore originals. The generic third-party plugin
  download store remains a design only; see
  [PLUGIN_DOWNLOADS.md](PLUGIN_DOWNLOADS.md) and [PLUGINS_TAB_PLAN.md](PLUGINS_TAB_PLAN.md).
- Release artifacts are unsigned, and some live scenarios remain unverified.
  Check the current handoff and verification notes before claiming coverage.

## Related documentation

- [../AGENTS.md](../AGENTS.md): agent working rules, commands, and definition of done.
- [BUILD.md](BUILD.md): toolchain, build procedure, versioning, and build traps.
- [UI.md](UI.md) and [UI_REDESIGN_PLAN.md](UI_REDESIGN_PLAN.md): UI behavior and design.
- [DOWNLOADER.md](DOWNLOADER.md): downloader and installer internals.
- [PATCH_STATUS.md](PATCH_STATUS.md): status and log message reference.
- [VERIFICATION.md](VERIFICATION.md) and [../HANDOFF.md](../HANDOFF.md): evidence and live state.
