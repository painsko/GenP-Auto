# AGENTS.md

## Project

GenP-Auto is a Windows community build of GenP with a Tauri 2 interface. It
downloads and installs Adobe apps, migrates existing plugins and presets, and
patches the apps. A separate Topaz page handles Topaz Video 1.8.0 and its AI
models, plus Topaz Photo 1.8.2. The project is active for Windows end users.
The latest stable release is v4.2.2.21 on `main`. The v4.2.2.15 beta
pre-release remains published and immutable.

## Stack

- AutoIt 3.3.16.1 engine, compiled directly with `Aut2exe_x64.exe` on Windows.
- Tauri 2: plain JavaScript ES modules in `ui/web/` and a Rust host in
  `ui/src-tauri/` using Tauri 2, serde, serde_json, and rfd.
- Inno Setup 7.1.1 installer scripts under `installer/`.
- Python 3.12+ and Node.js for verification scripts. CI pins Python 3.12.10.
- Windows PowerShell 5.1 is the documented shell; the scripts also support `pwsh`.

## Commands

Run from the repository root in PowerShell. The first command is the normal
check. Only the second rebuilds EXEs. Release work needs maintainer approval.

```powershell
# Fast checks: syntax, tests, and docs links. Add -Strict on a provisioned machine.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1
# CI-equivalent: rebuild test and source EXEs, then run the checks.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1 -BuildTestExe -BuildSourceExe
# Mouse-driven UI test. Opt-in only; needs an interactive desktop.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\run_fast_checks.ps1 -IncludeUiTest
# Full release build: engine, Tauri EXE, installer, and portable ZIP.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File analysis\build_release.ps1
# Tauri UI JavaScript syntax check.
Get-ChildItem ui\web -Recurse -Filter *.js | ForEach-Object { node --check $_.FullName; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE } }
```

- No `npm install` is needed; the web UI has no npm dependencies.
- Toolchain setup and focused tests: [docs/BUILD.md](docs/BUILD.md).
- UI dev layout, engine lookup, and test variables: [ui/README.md](ui/README.md).

## Structure

| Path | Purpose |
|---|---|
| `work/GenP-v4.2.2-UI/` | Canonical AutoIt entrypoint, `includes/` modules, `config.ini`, resources. |
| `ui/web/` | Tauri frontend: `app.js`, ES modules in `js/`, screens in `js/screens/`. |
| `ui/src-tauri/` | Rust host, Tauri commands, manifests, Cargo files, Windows resources. |
| `analysis/` | Build, migration, patch, download, and verification scripts. |
| `installer/` | Inno Setup scripts plus AGB and Credits texts in German and English. |
| `Topaz/` | Topaz catalogues, models, examples, and the Video 1.8.0 / Photo 1.8.2 patch packs. |
| `docs/` | Architecture, build, compatibility, user-facing status, and evidence docs. |
| `GenP-Auto/` | Staged release inputs and local binaries. Release-only files. |
| `work/` | Scratch, generated evidence, fixtures, local build trees. Mostly ignored. |

Untracked files under `work/` may be valuable local test state. Check them
before moving, cleaning, or overwriting anything.

## Architecture

`ui/web/app.js` boots ES modules that render screens and call Tauri commands.
The Rust host runs the AutoIt engine hidden with `-ui-*` flags and reads its
JSON results and logs. The engine, compiled from
`work/GenP-v4.2.2-UI/GenP-v4.2.2.au3` plus `includes/*.au3`, performs all
scanning, patching, downloads, installs, migration, state, and Topaz work.
`config.ini` and `patch_states.ini` live next to the engine; backups use `.bak`.
The host finds the engine through `GENP_ENGINE`, the executable directory, or
the bundled `GenP-Auto` layout. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
for components and data flow.

## Conventions

- Write code comments, documentation, and commit messages in concise English.
  Match recent history; issue-fix commits use `fix: <what> (#<nr>)`.
- Put engine behavior in the relevant `includes/*.au3` module and expose headless
  behavior through `ui-cli.au3`. Add Rust commands under `src/commands/` and
  screens under `ui/web/js/screens/`.
- Register new checks in `analysis/run_fast_checks.ps1` and record actual results
  in [docs/VERIFICATION.md](docs/VERIFICATION.md).
- Keep AutoIt UI helpers prefixed `_Ui`, globals prefixed `$g_`, include filenames
  kebab-case, and Rust/JS identifiers in their existing local style.
- Do not add em dashes to new or edited documentation.

## Issue fixes

Use the `github-issue-fix` workflow for GitHub issues:

1. Read the issue and comments with `gh issue view <nr> --comments`, then read this file and `HANDOFF.md`. Summarize expected, actual, conditions, and unknowns. Ask at most two questions if it cannot be reproduced.
2. Create `fix/issue-<nr>-<short-name>`. Reproduce on the current checkout with a failing test or an explicit observed repro when UI or hardware blocks automation. Do not patch on a guess.
3. Find the root cause, make the smallest clean fix, and avoid unrelated refactors. Add regression coverage.
4. Verify the repro is green, the fast suite passes, and the relevant build works. Check the issue's edge cases and report anything not tested.
5. Update `HANDOFF.md` and verification notes. Commit with `fix: <what> (#<nr>)`. Do not push, open a PR, comment on the issue, or publish without the user's explicit OK.

## Release boundaries

- Do not bump versions, tag, push, or publish without an approved release task. v4.2.2.21 is the latest stable release; all published artifacts are immutable.
- Treat `GenP-Auto/*.exe`, `GenP-Auto/README.md`, root installer/ZIP artifacts, and `SHA256SUMS.txt` as release inputs or outputs. Touch them only during an approved release rebuild, following the checklist in [docs/BUILD.md](docs/BUILD.md).
- Do not commit binaries, archives, installer-set downloads, generated test logs, caches, or local fixtures. `.gitignore` already excludes them.
- Do not modify `.bak` or state files in a user's Adobe/Topaz installation during development or tests.
- Do not reintroduce the removed System Notice popup or title override.

## Gotchas

- Keep `GenP-v4.2.2.au3` and `includes/` together. Build with `analysis/build_compile.ps1`, never AutoIt3Wrapper.
- Keep `config.ini` UTF-8 without BOM and identical in `work/GenP-v4.2.2-UI/` and `GenP-Auto/`. Sync `$g_Version`, `ConfigVer`, installer `AppVersion`, Tauri metadata, docs, and tests on a version change. Read [docs/BUILD.md](docs/BUILD.md) first.
- AutoIt `FileOpen` under `%TEMP%` can fail. Keep test work under `work/`; the fast-check runner redirects child temp directories there.
- Hidden `-ui-*` engine calls must not show a window, splash, popup, or task dialog. The classic window uses `-nosplash`.
- Keep `requireAdministrator` in `ui/src-tauri/manifest.xml`. Use `GENP_UI_NO_ADMIN=1` only for test builds. The UI must resolve `GenP-Auto-engine.exe`, never itself.
- `GENP_ENGINE` overrides the engine path. `GENP_UI_CACHE_DIR` redirects results and logs into the workspace for tests that avoid `%LOCALAPPDATA%`.
- The test runner reports fixture checks as SKIP when ignored inputs are absent. `-Strict` turns those SKIPs into failures.
- Unrelated untracked files may exist. Stage only files you changed and review `git diff` before handing off.

## Local After Effects testing (this workstation)

- The reusable Windows Sandbox bench is documented in `work/ae-sandbox/README.md` and remains available for isolated experiments. It is not mandatory: on 2026-12-22 16:20 the operator directed that the next Sapphire 2027.0.1 and Continuum 2027 patching session run directly on the host PC. Follow the current `HANDOFF.md` priority. Back up installed DLLs and licence state before changing them.
- If the sandbox bench is used, run one task at a time with `work/ae-sandbox/scripts/run-sandbox.ps1`. It uses `wsb start`, then `wsb connect` (required for LogonCommand), waits for `out\complete.json`, and calls `wsb stop`; results stay in the timestamped `work/ae-sandbox/runs\...\out` folder.
- The staged official installers under `work/ae-sandbox/downloads` and `work/boris-research/downloads` were deleted in the operator-approved 2026-12-22 cleanup. Re-download them when a repeat run needs the installers; do not commit them. Read-only/fast checks are unchanged.

## Definition of done

- Run the relevant fast checks and Tauri JavaScript syntax check for UI edits.
  Run a build when source or configuration changed, and disclose skipped,
  blocked, or unrun checks.
- Add regression tests when behavior changes and record the actual result in
  [docs/VERIFICATION.md](docs/VERIFICATION.md).
- Update affected docs and `HANDOFF.md` with the real outcome. Run
  `python analysis\check_doc_links.py` after doc changes.
- Never call work finished before its validation passed or describe an untested
  change or release as verified.

## Handoff protocol

- At session start: read HANDOFF.md before doing anything else.
- At session end (or before context runs out): update HANDOFF.md using the repo-handoff format.
- Never delete open tasks without moving them to Done or noting why.

## Last updated

2027-01-01: Released v4.2.2.21, restoring the v4.2.2.19 executable profiles for Photoshop 28.1.0.12 and Illustrator 31.0.1.8 after the v4.2.2.20 immediate-close regression (issues #18, #20 and #36), keeping the v4.2.2.20 Lightroom Classic 16.0.1.1 profile, making exact Acrobat and Photoshop Elements profiles independent of EnableGood1 (#16), showing real installer-data errors (#32) and surfacing the app-list fetch error in the Modern UI (#35). Includes the v4.2.2.20 content.

2026-12-29: Released v4.2.2.20, with GenP 4.2.1-compatible Photoshop 28.1.0.12, Illustrator 31.0.1.8 and Lightroom Classic 16.0.1.1 profiles (issues #18, #20 and #25), UTF-8 Application.json package reading (issue #22), the Acrobat direct unified-installer download path (issue #29), the Creative Cloud downloader guard (issue #30) and the Adobe process cleanup self-stop fix (issue #31). Includes the v4.2.2.19 content.

2026-12-25: Released v4.2.2.19, with follow-up profiles for Photoshop 27.2.0.15, Photoshop 28.1.0.12 UXP and Illustrator 31.0.1.8 UXP, the WinTrust / Camera Raw 19.1 compatibility guard (issue #21) and persistent installer-data diagnostics (issue #22). Includes the v4.2.2.18 content.

2026-12-24: Released v4.2.2.18, a hotfix for Photoshop 2026 27.2.0.15 (issue #17), Photoshop 2027 28.1.0.12 Home Screen 6.js (issue #18) and Acrobat 26.3.22075.0 / NGL 1.17.0.4 (issue #16). Includes the v4.2.2.17 and v4.2.2.16 content.
