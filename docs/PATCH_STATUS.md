# Patch statuses, skipped files and log checks

Last checked against the engine source: GenP-Auto v4.2.2.8.1, 2026-12-16.

This page explains what the Home status labels mean, why a file can be left
unpatched without breaking the app, and which engine log lines need action.
The wording comes from the engine code: `_ResolvePatchStatus`,
`_StartupPatchBlockReason`, `_UpdatedBuildVerifyOutput` and the app-specific
`*VerifyOutput` / `*BlockReason` helpers in
`work/GenP-v4.2.2-UI/includes/patch-profiles.au3`, plus the normal and
large-file patch paths in `patch-engine.au3`.

## Status labels

The UI counts a file as needing a patch when its status is `Unpatched`,
`Modified` or `Unknown`. The per-app card is:

- **Up to date** — at least one file was confirmed patched and no file in that
  app needs patching.
- **Needs patch** — at least one file is `Unpatched`, `Modified` or `Unknown`.
- **No patch needed** — nothing in that app needs patching and no patched file
  was counted (for example every file is `Not required` or `Other`).

`Not required` is a real engine status. `_StartupPatchBlockReason` returns
`No additional patch required for <App> <version>.` for a file the engine
knows needs no extra patch; `_ResolvePatchStatus` maps that to `Not required`,
and `_UiScanAndPatch` does not count it as needed. Some of these files may
already be handled by a built-in content-aware handler.

**Needs patch is a file-state label, not an error message.** It does not say
that the app is corrupted or that the current patch failed. It says at least
one scanned file is not in a confirmed patched state.

## Why some unpatched files are harmless

The scan mixes two kinds of files:

- **Core licensing files** — the main app executable/library. Examples:
  `AfterFXLib.dll` for After Effects, `Photoshop.exe`,
  `Adobe Premiere Pro.exe`, `Adobe Media Encoder.exe`, `Illustrator.exe`,
  `Public.dll`/`InDesign.exe`, `Lightroom Classic.exe`, and shared Creative
  Cloud components such as `HDpim.dll` and `ContainerBL.dll`.
- **Support and feature helpers** — additional DLLs and UXP scripts. Examples
  in After Effects: `dvaappsupport.dll`, `SweetPeaSupport.dll`,
  `RuntimeInstaller.dll`, `5.js` and `desktop.js`.

Adobe changes the helper files frequently. If a helper build has no verified
profile, `_StartupPatchBlockReason` leaves it alone and the scan counts it
conservatively. The main app can still run when its core file is patched;
the unpatched helper may only affect an optional feature. That is why a card
can say **Needs patch** while the app works normally.

The same reasoning does not apply to a skipped core file. When the log says
the build needs a compatibility check, the licensing patch was not applied.
The file is intact, but the app may still show activation prompts.

**Close all Adobe apps before using Patch selected / Patch all from the new
UI.** That path does not prompt to stop Adobe processes. A file in use is
reported as an aborted patch and is left unchanged.

## What the log contains

Since v4.2.2.8.1 the headless patch log records each attempted/skipped file:

```text
PATCHING: <path>
SKIPPED: <path> - <reason>
...
RESULT: <summary>
[Patched] <path>
[Unpatched] <path>
```

The `SKIPPED` reason is the important part. The `RESULT:` line alone only
says how many files still need patching.

Read the full log from the **Last patch run** card or the **Log** screen's
**Open full log** button. The classic Log tab receives the combined log.

## Log messages that are safe or expected

These do not indicate data corruption. They mean the engine did not change
the file, or it put the original back.

| Engine message (as written to the log) | Meaning |
|---|---|
| `No additional patch required for <App> <version>.` | The file is intentionally not patched and is normally reported as `Not required`. No action. |
| `<App> support files belong to an unverified newer build; no changes made.` | Helper files were left alone because their exact build is not in the profile. The core file may already be patched. No file was changed. |
| `No patterns were found or file already patched.` | No patch bytes were applied. Common for already-patched files. If the core file is also skipped as an unsupported build, the app may still ask for activation. |
| `Patch ABORTED - ... File left unchanged.` / `... File left unpatched.` / `... Backup preserved.` | The tool aborted before changing the live file. For `could not create .bak (file in use?)` close all Adobe apps and retry. |
| `... output verification failed; verified original restored.` | The patch did not verify, so the original was restored. Retry after closing Adobe apps. A repeated failure needs a profile update. |
| `Large-file output is incomplete; restoring the preserved original.` | Same safe abort for a large file. Check that no `Rollback failed` line follows it. |
| `Patch output did not match the intended bytes; restoring verified original.` | Safe only if no `Rollback failed` / `Rollback skipped` line follows. |

## Log messages that need attention

These do not necessarily mean the file was damaged, but the patch cannot be
completed from the current state. Restore the clean backup or reinstall the
Adobe app before patching it again.

- `<App>: this build requires a separate compatibility check; only <version>
  has a verified profile.` — core file unsupported; no activation patch was
  applied.
- `... differs from the verified build. Restore its clean backup first.`
- `... backup does not match the verified original.`
- `... preserved backup belongs to a different build or has changed.`
- `... input is not a verified original or current output.`
- `... the verified original backup is missing.`
- `... preserved backup identity is invalid; both files preserved.`
- `Exact build: input does not match its original or complete output: ...`
- `Live file differs from the preserved backup and is not a recognized
  output; both preserved.`
- `Could not verify the live file and backup; both preserved.`
- `Patch ABORTED - live file differs from preserved backup; both left
  unchanged.`
- `Patch ABORTED - backup missing or differs from the input. File left
  unpatched.`

In all of these, the files were preserved, but the current file or its
`.bak` is not the expected clean pair. A `.bak` that does not match the
verified original cannot be trusted for a restore. Keep the files, close the
Adobe app, and restore from a known clean backup or reinstall the app.

## Stop and repair before launching

These messages mean a write, verification or rollback failed and the live file
may not be in a known state. Do **not** launch the affected Adobe app until
the original is restored from the `.bak` (or the classic Restore action) or
the app is reinstalled. Keep the log and the backup for diagnosis.

- `Rollback failed; original remains preserved at: <path>.bak`
- `Exact build rollback failed; preserve and restore the verified original
  backup: <path>.bak`
- `<App> output verification and rollback failed; preserve the original .bak
  and restore before launch` (also the Lightroom/CC variants)
- `<App> output verification failed; restore from the preserved .bak is
  required.`
- `Rollback skipped because the backup changed; preserve it for review:
  <path>.bak`
- `UXP rollback failed; original remains preserved at: <path>.bak`
- `UXP rollback skipped because the backup changed; preserve it for review:
  <path>.bak`
- `... rollback could not restore ...; preserved at ...` (CCX extension
  recovery)
- `Critical Error - UPX failed with code <n>` (the compressed RuntimeInstaller
  path)

Search the full log for `Rollback failed`, `rollback failed`, `restore before
launch`, `restore from the preserved .bak is required` and `backup changed`.
If none of those appear and every failure text says `left unchanged`,
`both preserved` or `original restored`, the engine avoided an unverified
change.

## How to recover a file

1. Close all Adobe apps.
2. Note the file path after `SKIPPED:` / the failed path.
3. If the log says `Rollback failed` / `restore ... required` / `backup
   changed`, do not launch the app.
4. Restore the file from its original `.bak` (the classic window's Restore
   action, or copy the `.bak` over the target while the app is closed) only
   when the `.bak` is known to be the clean original. If it is missing or
   itself reported as invalid, reinstall the Adobe app.
5. Re-scan with **Check again**. Keep `.bak` files until the state is
   clear. Deleting `.bak` files hides the only revert path and makes a later
   restore impossible.

## When a newer profile arrives

If only optional support files are left unpatched, you can ignore them. When a
new GenP-Auto release adds a verified profile for that Adobe build, **Check
again** and patch normally. Existing `.bak` files from previous attempts must
still match the verified original; do not replace them with a random copy.
