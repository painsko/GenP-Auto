# Phase 0: Mac feasibility gate

Goal: prove that one patched Mac Adobe app still launches after an ad-hoc
re-sign. This is the hard go/no-go gate of the Mac port
([plan](../../plans/mac-port-rust.md), sections 5 and 6).

Target app for the first spike: **After Effects 2027 (AE 27)** on Apple Silicon
(`/Applications/Adobe After Effects 2027/Adobe After Effects 2027.app`).

## Current state

- Tooling is ready: `mac/scripts/inspect-app.sh`, `mac/scripts/adhoc-resign.sh`,
  `mac/scripts/gate0.sh`.
- Blocked on input: no Adobe app is installed on this Mac (`/Applications` has
  no `Adobe *.app`). Install After Effects 2027 through Creative Cloud, or point
  the scripts at a copied bundle.
- No pattern set exists yet for any Mac build. Pattern research needs the app
  binary and is the actual Phase 0 work.
- The Windows AE 27.0.1.10 `jpeg_wrapper.dll` Genuine-alert patch
  (`analysis/test_ae27_genuine_popup_patch.py`, pattern
  `AE27GenuinePopupSchedulerOff`) is PE data and cannot be reused on Mach-O. It
  is a reference for what the licence/Genuine check looks like, not a Mac
  profile.

## Procedure

1. Install After Effects 2027 for testing. Keep a clean copy of the original
   app bundle before any patch work, for example
   `ditto "/Applications/Adobe After Effects 2027/Adobe After Effects 2027.app" <backup>`.
2. Inspect the bundle:

   ```sh
   bash mac/scripts/inspect-app.sh "<App.app>" "$HOME/mac-inspect.txt"
   ```

   Read the report: bundle id, version, Mach-O list with arch slices,
   signature state, entitlements, UXP JS files. For AE 2027 expect the main
   executable plus helpers and frameworks (for example `aerendercore`,
   `GPUSniffer`, `dynamiclinkmanager`, `AfterFXLib`), and the bundled
   `jpeg_wrapper` and UXP files.
3. Locate the licence check in the Mach-O binary and UXP JS files. Record each
   pattern with its architecture and build (exact build and generic entry),
   same data shape as the Windows profiles but in a Mac-scoped file
   (`mac/profiles/macos/aftereffects-2027.ini`).
4. Patch a copy only. Never patch the installed app in place.
5. Re-sign and verify the copy:

   ```sh
   bash mac/scripts/adhoc-resign.sh "<work>/<App.app>"
   ```

6. Launch the copy with SIP on and confirm the app opens and passes its licence
   check:

   ```sh
   bash mac/scripts/gate0.sh "<App.app>" --work-dir "<dir>" --patch-command "<cmd>"
   ```

   Without `--patch-command` the gate records `inspect-only`. The patch command
   gets `GENP_APP_PATH` pointing at the copied bundle and must exit non-zero on
   failure.
7. Read `gate0-report.json` in the work dir. `status` is `pass` only when
   patch, re-sign, verify and launch all succeed.

## Go/no-go criteria (from plan section 6)

Proceed only if all are true:

1. One Mac Adobe app can be patched, re-signed and launched on Apple Silicon
   with SIP enabled, repeatably from a script.
2. The change is contained to a small, identifiable pattern set that can be
   re-derived when Adobe ships a new build.
3. Intel works or a clear fallback is defined.
4. Backup and restore returns the original app to a launchable state.
5. Legal review approves distribution of the tool.

## Pitfalls

- Helper apps, embedded frameworks, XPC services and dylibs each carry their own
  signature. Sign inner code first, then the bundle. `adhoc-resign.sh` sorts by
  path depth for this reason.
- Any byte change to a Mach-O file invalidates its signature. Re-sign after
  every patch, or the app is killed at launch on Apple Silicon.
- Patch Mach-O files in place and keep the file size. Appending bytes after
  the embedded signature makes `codesign` fail strict validation
  ("main executable failed strict validation").
- If a patch breaks the bundle seal (for example a new resource file),
  `codesign` refuses to sign nested items one by one. `adhoc-resign.sh` then
  falls back to `codesign --force --deep`, still verified strictly after.
- Hardened runtime flags and entitlements must survive the re-sign. The script
  extracts existing entitlements per item and passes them back to `codesign`.
- Universal apps carry arm64 and x86_64 slices. Patch points can differ per
  slice; record both or fail clearly when a slice is unsupported.
- UXP/CEP JavaScript files are covered by the bundle seal too. Editing them
  also needs a re-sign of the enclosing bundle.
- Verify with `codesign --verify --deep --strict`. `spctl --assess` always
  rejects ad-hoc signatures and is not a useful gate for this phase.
- Gatekeeper quarantine attributes on copied or downloaded bundles can block a
  launch. Use `--clear-quarantine` only on work copies.
- Keep backups of every original file (`.bak` next to the file) and restore
  before re-testing, so results are repeatable.

## Not tested here

The gate scripts are syntax-checked only. No Adobe app exists on this machine,
so inspect, re-sign and launch are untested against a real bundle. They use
standard macOS tools (`ditto`, `codesign`, `lipo`, `plutil`, `open`,
`xattr`).
