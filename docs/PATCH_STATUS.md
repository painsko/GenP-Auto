# Patch statuses, skipped files and log checks

Last checked against the engine source in GenP-Auto v4.2.2.10 plus the
unreleased issue #6 diagnostics and CC profile-gate fix, 2026-12-16.

This page explains what the Home status labels mean, why a file can be left
unpatched without breaking the app, and which engine log lines need action.
The wording comes from the engine code: `_ResolvePatchStatus`,
`_PatchBlockKind`, `_StartupPatchBlockReason`, `_UpdatedBuildVerifyOutput` and
the app-specific `*VerifyOutput` / `*BlockReason` helpers in
`work/GenP-v4.2.2-UI/includes/patch-profiles.au3`, plus the normal and
large-file patch paths in `patch-engine.au3`.

## Status labels

The engine reports one status per scanned file:

| Engine status | Meaning |
|---|---|
| `Patched` | A verified patched file. |
| `Unpatched` | A recognized original file that the engine can patch now. |
| `Modified` | The file or its `.bak` does not match a known original/patched pair. Review the log before patching. |
| `Unknown` | No verified state is known yet. **Patch all** checks this file once. |
| `Not required` | The engine knows the file needs no additional patch. |
| `Skipped` | An optional support/feature helper for an app build that has no verified helper profile. No file was changed. |
| `Unverified` | A patch attempt found no applicable verified patch or UXP correction for this build. It is remembered for the current file, patching configuration and engine version. |
| `Unsupported` | A core licensing file whose Adobe build has no verified profile yet. |
| `Missing` | The scanned path no longer exists. |

The Home cards condense these statuses:

- **Up to date** — at least one file is `Patched`, and every file is settled.
- **No action needed** — verified files are patched, and the remaining files
  are `Skipped` or `Unverified`. They stay unchanged because no verified patch
  matches this build.
- **Needs patch** — at least one file is `Unpatched` or `Modified`.
  **Patch all** can try it.
- **Not verified** — at least one file still needs a first check (`Unknown`),
  or the app has no confirmed patched file and only skipped/unverified files
  remain.
- **Unsupported build** — a core file's Adobe build has no verified profile
  yet. **Patch all** cannot resolve this until a profile is added.
- **No patch needed** — the app only has `Not required` files.

The summary row counts **Needs patching** as `Unpatched` + `Modified` only.
**Not verified** counts `Unknown` + `Skipped` + `Unverified` + `Unsupported`, so
optional or unmatched helpers are visible without being treated as pending
work. **Patch all** still tries `Unknown` files once; files that produce no
verified change become `Unverified` and are not retried until the app file,
the patching configuration or GenP-Auto's engine version changes.

After a no-match attempt, `Unknown`, `Unpatched` and `Modified` files resolve to
`Unverified` when the remembered entry matches. A real failure while reading,
backing up, writing or verifying a file is different: the file stays
`Unpatched` or `Modified` and under **Needs patching**, and the log line names
the failure. A UXP correction that does not match the file's verified input is
treated as a no-match (`Unverified`), not as an error.

**Needs patch is a file-state label, not an error message.** It does not say
that the app is corrupted or that the current patch failed. It says at least
one scanned file is in a confirmed state the patch engine can work on.

## Why some unmatched files are harmless

The scan mixes two kinds of files:

- **Core licensing files** — the main app executable/library. Examples:
  `AfterFXLib.dll` for After Effects, `Photoshop.exe`,
  `Adobe Premiere Pro.exe`, `Adobe Media Encoder.exe`, `Illustrator.exe`,
  `Public.dll`/`InDesign.exe`, `Lightroom Classic.exe`, and shared Creative
  Cloud components such as `HDpim.dll` and `ContainerBL.dll`.
- **Support and feature helpers** — additional DLLs and UXP scripts. Examples
  in After Effects: `dvaappsupport.dll`, `SweetPeaSupport.dll`,
  `RuntimeInstaller.dll`, `dynamic-torqnative.dll`, `5.js` and `desktop.js`.

Adobe changes the helper files frequently. If a helper build has no verified
profile, `_StartupPatchBlockReason` leaves it alone and the engine reports it
as `Skipped` (or `Unverified` when a patch attempt found no matching change).
The main app can still run when its core file is patched; the unpatched helper
may only affect an optional feature.

The same reasoning does not apply to a skipped or unsupported core file. When
the log says the build needs a compatibility check, the licensing patch was
not applied. The file is intact, but the app may still show activation
prompts.

**Close all Adobe apps before using Patch selected / Patch all from the new
UI.** That path does not prompt to stop Adobe processes. A file in use is
reported as an aborted patch and is left unchanged.

Before writing Creative Cloud's `AppsPanelBL.dll`, `AppsPanelIL.dll`,
`ContainerBL.dll` or `HDPIM.dll`, the engine stops `Creative Cloud.exe` and
`Adobe Desktop Service.exe` itself (unreleased source after v4.2.2.14 for
`ContainerBL.dll`). Other files still need the apps closed first.

## What the log contains

Since v4.2.2.8.1 the headless patch log records each attempted/skipped file:

```text
PATCHING: <path>
SKIPPED: <path> - <reason>
...
RESULT: <summary>
[Patched] <path>
[Unpatched] <path>
[Skipped] <path>
[Unverified] <path>
[Unsupported] <path>
```

The `SKIPPED` reason is the important part. The `RESULT:` line alone only
gives the summary. After a scan or patch run, `Skipped`, `Unverified` and
`Unsupported` files are also logged with their reason, so optional helpers are
not silent in the full log.

The full log is available from the **Last patch run** card or the **Log**
screen's **Open full log** button. The classic Log tab receives the combined
log.

## How unverified files are remembered

When a patch attempt changes nothing and no error occurred, the engine records
the file in `patch_states.ini` under `[Unverified]`. The value is the current
file MD5 plus a fingerprint of the patching configuration and engine version.
The next scan reports that file as `Unverified` instead of repeatedly treating
it as pending.

- An Adobe update changes the file MD5 and retries the file.
- A changed patching configuration or a new GenP-Auto version changes the
  fingerprint and retries the file.
- If you need to force a retry without changing anything, remove that file's
  line from the `[Unverified]` section (keep the rest of
  `patch_states.ini` and all `.bak` files). The old GenP-Auto option **Reset
  Patch States** deletes the whole ledger, including the backup history, so it
  is a last resort.

## Log messages that are safe or expected

These do not indicate data corruption. They mean the engine did not change the
file, or it put the original back.

UXP failure lines now name a concrete reason. `rejected` means a state or
identity check refused the change (for example, an original backup does not
match the reviewed payload); `failed` means an operation or the output
verification failed. Both are real failures and the file stays under **Needs
patch**. Only an explicit `No verified UXP correction applies` result settles
as `Unverified`.

| Engine message (as written to the log) | Meaning |
|---|---|
| `No additional patch required for <App> <version>.` | The file is intentionally not patched and is normally reported as `Not required`. No action. |
| `<App> support files belong to an unverified newer build; no changes made.` | Helper files were left alone because their exact build is not in the profile. The core file may already be patched. No file was changed. Reported as `Skipped`. |
| `No patterns were found or file already patched.` / `No patterns resolved for this file - skipping.` | No patch bytes were applied. Common for already-patched files or a build with no matching profile. The headless UI marks it `Unverified` after the attempt. |
| `No verified UXP correction applies to this file; no changes made: <path>` | The UXP file has no matching verified input or correction for this build. No file was changed. Reported as `Unverified`. |
| `UXP exact-build output differs from the verified profile; file preserved: <file> (expected <hash>..., got <hash>...)` | The computed UXP output did not match the verified profile; no file was changed. The line includes 12-character expected/actual SHA-256 prefixes for diagnosis. The file stays under **Needs patch**; retry after closing the app, or wait for a profile/engine update. |
| `UXP correction rejected - <reason>: <file>` | A state or identity check refused the change before output verification (for example: input file could not be opened, original backup does not match the reviewed payload, or a different live/backup pair is not recognized). The file stays pending unchanged; the reason says what to check. |
| `UXP correction failed - <reason>: <file>` | A read, hash, expected-pattern, computed-output, write or rollback verification failed. The file stays pending; the reason names the failed step. |
| `UXP patch did not complete; generic patterns were not applied: <path>` | Follow-up summary printed after a specific `UXP correction rejected` or `UXP correction failed` line. The earlier line gives the cause; the file stays pending. |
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

## When a newer release arrives

If only optional support files are left unpatched, you can ignore them. A new
GenP-Auto version changes the unverified-file fingerprint, so **Check again**
or **Patch all** after updating retries those files. If a new release adds a
verified profile for that Adobe build, patch normally. Existing `.bak` files
from previous attempts must still match the verified original; do not replace
them with a random copy.
