# Clara UI (Tauri 2) — redesign branch

This is the new GenP-Auto experience. The AutoIt engine stays responsible for
all binary patching, downloads, installers, migration and state; Clara only
renders the state and drives the engine through the `-clara-*` CLI modes.

Design document: [docs/CLARA_UI_PLAN.md](../docs/CLARA_UI_PLAN.md).

## Run in development

```powershell
cd clara\src-tauri
cargo run
```

The Rust host finds the engine in this order:

1. `GENP_ENGINE` environment variable (absolute path to the engine EXE),
2. `GenP-Auto.exe` next to the Tauri EXE or in `engine\`,
3. `clara\src-tauri\engine\GenP-Auto.exe`,
4. development fallbacks in the sibling `AfterEffectsTry-main` worktree.

For a stable run, copy `GenP-Auto.exe` and `config.ini` from the main checkout
into `clara\src-tauri\engine\` (the folder is git-ignored) or set:

```powershell
$env:GENP_ENGINE = 'F:\Projekte\Apps\AfterEffectsTry-main\GenP-Auto\GenP-Auto.exe'
cargo run
```

The engine CLI needs the `-clara-scan`, `-clara-patch` and `-clara-install`
modes from the main branch (`c292a7b` or newer).

## What works in this slice

- Home checks all installed Adobe apps via the engine and shows one status
  headline plus the single next action.
- "Patch now" runs the real patch engine and re-renders the final state.
- Install loads the live Adobe manifest, starts the headless install flow and
  follows its phase/status JSON through Download → Installer data → Install →
  Migrate → Patch → Done.
- Scan results are cached in the app cache folder; Home shows the last result
  immediately and refreshes in the background.

Patch and install write into `Program Files\Adobe` and therefore need an
elevated engine. The current preview does not embed an administrator manifest
in the Tauri shell; run the shell as administrator (or approve the engine's
UAC prompt) for write operations. Bundling the engine as a sidecar and a
single startup elevation are the next redesign steps.

The AutoIt engine is still responsible for the scan, which takes roughly
30–40 seconds on a full machine. A future Rust engine port will remove that
delay; for now the UI clearly marks the scan as in progress.

## Structure

| Path | Purpose |
|---|---|
| `ui/index.html` | Home / Install / More screens |
| `ui/styles.css` | visual system |
| `ui/app.js` | state, polling, demo backend for browser previews |
| `src-tauri/src/main.rs` | Tauri commands and engine process bridge |
| `src-tauri/tauri.conf.json` | Tauri 2 configuration |
| `src-tauri/capabilities/default.json` | minimum permissions |
