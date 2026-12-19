# Fast Adobe build validation plan

Status: Phase 1 implemented, 2026-12-19. Phases 2-4 remain proposed.

Related: [current app/build support list](ADOBE_APP_BUILD_SUPPORT.md),
[profile config](../work/GenP-v4.2.2-UI/config.ini),
[patch statuses](PATCH_STATUS.md) and [verification history](VERIFICATION.md).

## Goal

For any Adobe app and build, answer four questions quickly:

1. Is this exact build already covered by a verified profile?
2. If not, do existing patch patterns still match it?
3. Can a candidate patch be proven in a disposable copy?
4. Does a real app still start and do useful work after that patch?

The first three answers should be available in minutes without changing the
operator's installed apps. Only the last step needs a live app environment.

## Next patch targets (operator decision, 2026-12-19)

After the current exact-build validation work, the next apps to get verified
patch coverage are, in this order:

1. **Photoshop Elements** (first target; exact editor profile added 2026-12-19
   after Tier 0-2; support row `Current`, evidence level `live` after the
   Tier 3 workflow passed on the host. Only `PhotoshopElementsEditor.exe` is
   exact-covered.)
2. **Acrobat** (Tier 0-1 finished 2026-12-19, section 36: official Acrobat Pro
   64-bit package 26.3.22210.0 admin-extracted; six generic-only files probed,
   eight active candidate hits covering all six. Tier 2 copy validation passed
   in section 37: patch, `.bak`, idempotence, restore and zero outside changes
   for all six files. No exact profile or live smoke yet; next is profile
   promotion and Tier 3.)
3. **Animate**
4. **Adobe Bridge**
5. **Premiere Elements**

The remaining goals still show **No** in
[ADOBE_APP_BUILD_SUPPORT.md](ADOBE_APP_BUILD_SUPPORT.md). Acrobat, Animate
and Bridge have generic patterns only; Premiere Elements has no patch target
yet. Acrobat's Tier 0-1 probe is in section 36 and its Tier 2 copy validation
is in section 37 of [VERIFICATION.md](VERIFICATION.md): all six files patch
deterministically in isolated copies and restore to original, with full
original/patched SHA-256 pairs recorded. No exact profile is added and no live
smoke exists yet. A `Current` row requires an exact original/patched profile
and the Tier 0-2 copy checks; Tier 3 live smoke is recorded separately before
calling a build live-verified. Photoshop Elements 27.0.0.0 is the first target with
copy-level evidence and a passed Tier 3 live workflow (sections 34 and 35 of
[VERIFICATION.md](VERIFICATION.md)). The Organizer, HDPIM and PSE UXP hub
files are not part of the exact editor profile.

## What already exists

The repository already has most of the building blocks. Do not replace them
with a second patch engine.

- `config.ini` has 85 target files, 93 pattern sets, 18 exact-build entries and
  242 patch definitions. `[ExactBuilds]` pins original and patched SHA-256
  pairs; `[CustomPatterns]` lists candidate patch names per file.
- The headless test engine accepts a read-only scan:
  `GenP-clitest.exe -ui-scan <result.json>`. On 2026-12-19 it classified all
  installed Adobe files in one run and reported `Patched`, `Unpatched`,
  `Modified`, `Unknown`, `Skipped`, `Unsupported` per file.
- `analysis/verify_matrix.py` compares patch patterns against extracted
  official packages. It already understands the AutoIt wildcard syntax.
- `analysis/test_patch_status.py` and the per-feature test scripts check
  status rules, exact-build verification and failure paths.
- The AE 27 work has a full-copy lab and an ExtendScript project/render smoke
  script. Its evidence is in
  [the AE scheduler evidence record](evidence/ae27-genuine-popup-scheduler-fix-2026-12-19.md).

The missing piece is a thin reporting layer that turns a scan and the profile
config into an answer per app/build, and a repeatable path for testing a new
build without guessing.

## Recommended workflow

### Tier 0: inventory and coverage in under a minute, read-only

1. Run the existing `-ui-scan` into `work\adobe-probe\<date>\scan.json`.
2. Join each scanned file with `config.ini`:
   - basename and file version, including the AE sibling-library fallback
     used for versionless `5.js`/`desktop.js`;
   - whether `[ExactBuilds]` has `name|version`;
   - whether the current hash is the expected original, patched output, or
     something else;
   - whether only an older named profile or generic patterns would apply.
3. Group the result per app and version and emit one of four conclusions:
   - **Exact profile, hash match:** run the copy check in Tier 2.
   - **Exact key exists, hash differs:** this is a new build, not a supported
     original. Continue at Tier 1.
   - **No exact key, candidate patterns exist:** generic/legacy coverage
     only. Continue at Tier 1 before making any support claim.
   - **No target or pattern:** not supported for patching. File left
     untouched; a new target/profile is required.
4. Show helper gaps separately from core-file gaps. A missing support helper
   is usually optional; an unsupported core file means the licensing patch
   did not apply.

The implemented Phase 1 entry point runs the existing read-only scan and then
explains it against the config and evidence ledger:

```powershell
work\GenP-clitest\GenP-clitest.exe -ui-scan work\adobe-probe\<date>\scan.json
python analysis\adobe_build_probe.py explain --scan work\adobe-probe\<date>\scan.json
python analysis\adobe_build_probe.py explain --scan work\adobe-probe\<date>\scan.json --json
```

The scan and generated reports stay under the git-ignored `work\adobe-probe\`
or `work\adobe-build-probe\` roots. Only reviewed evidence summaries belong
under `docs\evidence\`.

No file in `Program Files` is written, no UAC prompt is needed and no app is
started in this tier.

### Tier 1: read-only candidate probe in minutes

Only needed when a build is new or has no exact profile.

1. Extract or copy only the files under test from the official package into
   `work\adobe-build-probe\<app>-<version>\`. A full install is not needed
   for binary analysis.
2. Record file version, size and SHA-256. Try the same path and basename
   lookup order as the engine.
3. Simulate each existing `[Patches]` entry in memory using the same `??`
   semantics as `verify_matrix.py`. Report every pattern with a hit count
   and file offset. Do not write the file here.
4. Prefer patterns that are already a verified original/patched pair once the
   new original hash is accepted. Generic hit counts alone are only a
   candidate signal.
5. For UXP JavaScript, run the existing structural transform on a copy and
   compare the full output hash if a known profile exists. Do not accept
   "looks similar".
6. Also check the upstream GenP update set first. A newer upstream config can
   provide candidate patterns/offsets cheaply; it still has to pass the same
   local hash and copy checks below.

Stop here if no candidate matches. A missing hit is the concrete place to
research a new semantic patch or offset; do not edit live files to discover
it.

### Tier 2: engine copy check in minutes

1. Copy the candidate app files into the ignored test layout under
   `work\adobe-build-probe\<app>-<version>\install\`. Keep sibling files
   needed by version fallback (for example `AfterFXLib.dll` beside the AE
   UXP scripts).
2. Use a scratch config and the current test engine against that root, never
   against installed `Program Files` files. The profile is promoted only if
   the engine can apply it through its normal path.
3. Require all of these:
   - original and patched full-file SHA-256 values are recorded;
   - `.bak` is byte-identical to the original;
   - patched file is byte-identical to the reviewed output;
   - a repeated run is idempotent;
   - restore returns the original;
   - no file outside the test root changes.
4. For a new build, both the new original and new complete patched output need
   a hash pair before adding it to `[ExactBuilds]`. One matching pattern is
   not enough.

This tier proves that the patch mechanism works. It does not yet prove that
the app works with the patched files.

### Tier 3: isolated app smoke test

Only after a candidate passes Tier 2:

1. Use a disposable copy, Windows Sandbox or a separate VM. Do not make a
   first live test in the operator's working install.
2. Close the app, apply the candidate profile, then launch and wait through
   the observed failure window. For AE 27.0.1.10 that window was 164-194 s;
   the validated soak was 900.8 s in the lab and 972.8 s live.
3. Automate a small useful workflow and save a result file. AE already has
   `ae-validation.jsx` for create/edit/save/H.264 render (`RESULT: PASS`).
   Add one small script per app in priority order:
   - Photoshop: create a new document, draw or set text, save a PSD.
   - Illustrator: create a document, add an object or text, save an AI file.
   - InDesign: create a one-page document, place text, save an INDD.
   - Premiere Pro: create a project and import a small generated clip.
   - Media Encoder: add a tiny export job and finish one encode.
   - Lightroom: launch and import a small generated image; record the result.
4. Capture the main window title, process state, recent log lines and a small
   screenshot. Check specifically for blocking Adobe Genuine/license dialogs.
   Mark **Live verified** only when the smoke result passes.
5. Record the result in `docs/VERIFICATION.md` and update the support list.

The scripted workflow is deliberately small. It is meant to catch a broken
patch or a blocking prompt, not to re-test every product feature.

## Tool: `analysis/adobe_build_probe.py` (Phase 1 implemented)

The first phase is a small pure-Python 3.12 reporter, not a new patcher. It
runs without elevation and without AutoIt compile steps when given a scan
JSON. It reads the version resource and full SHA-256 of the scanned files for
the local verification checks.

### Commands

Phase 1 implements `explain`:

```text
python analysis\adobe_build_probe.py explain --scan work\adobe-probe\<date>\scan.json
python analysis\adobe_build_probe.py explain --scan work\adobe-probe\<date>\scan.json --json
```

`--config <path>` and `--evidence <path>` override the canonical config and
ledger for tests. The following commands are proposed for later phases and
are not implemented yet:

```text
python analysis\adobe_build_probe.py inspect <file> --app PHSP
python analysis\adobe_build_probe.py compare --before <old.json> --after <new.json>
```

### Inputs

- The canonical `work/GenP-v4.2.2-UI/config.ini`.
- A JSON written by `GenP-clitest.exe -ui-scan`.
- The saved Adobe manifest snapshots
  [app versions](evidence/adobe-manifest-app-versions-2026-12-14.txt) and
  [products](evidence/adobe-manifest-products-2026-12-14.txt); and later a
  fresh manifest snapshot.
- A small, reviewed evidence ledger, stored at
  `analysis/adobe_support_evidence.json`, keyed by app and build. Each entry
  says `live`, `fixture`, `profile-only` or `generic` and links to the
  evidence record. A `family|*` key is the app-wide generic fallback. This
  keeps the generated report from inventing a support level from the presence
  of a profile alone. `test_adobe_build_probe.py` checks that the ledger,
  support table and `[ExactBuilds]` versions do not drift apart.

### Output

Human-readable output plus `--json`:

```text
APP                   BUILD          PROFILE            EVIDENCE       NEXT
After Effects 2027    27.0.1.10      exact: 7/8 files   live           keep / no action
Media Encoder 2027    27.0.1.6       exact: 1/1 files   profile-only   live smoke
After Effects 2026    26.3.0.87      uxp: 3,generic: 6  none           Tier 1 candidate probe (6 needed, 3 unknown)
After Effects 2026    9.3.0.0        generic: 1        none           Tier 1 candidate probe (1 unknown)
Unknown new build     28.x           no exact key       none           Tier 1 candidate probe
```

For each app/build, the implemented report also shows a per-file table:
relative file, version token (including the After Effects sibling-library
fallback), SHA-256 prefix, exact key present or absent, profile/pattern set,
exact hash match, current scan state and the one recommended next action.
Exit codes: `0` all files settled, `2` pending, unknown or unreadable files,
`3` usage/config/evidence error.

### Implementation notes

- Reuse the path and basename lookup order from `patch-engine.au3`; do not
  invent a different order in the report.
- Reuse the wildcard matcher from `verify_matrix.py` for the read-only
  candidate mode. If a candidate later passes, confirm it through the real
  engine; never promote from the Python match alone.
- Do not add a second write path. The engine remains the only thing that
  modifies a candidate copy or a release file.
- Ignore generated reports under `work\adobe-build-probe\`; only final evidence
  summaries belong in `docs\evidence\`.
- `analysis/test_adobe_build_probe.py` fails if the exact-build versions,
  current support rows and evidence ledger drift apart.

## Priority order

1. **Read-only reporter for installed builds (implemented 2026-12-19).** The
   engine scan already works; `explain` now adds the grouped explanation.
2. **Photoshop 28.0.1.8 and 28.2.0.3774.** These have exact core profiles and
   the 143.js package fixture is already available. Use Photoshop first to
   prove the non-AE Tier 2/Tier 3 path.
3. **Premiere Pro 27.0.1.7 and Beta 27.1.0.72; Media Encoder 27.0.1.6 and
   Beta 27.1.0.71.** Media Encoder is installed locally and its core already
   scans `Patched`; a launch/export smoke is the closest missing proof.
4. **Illustrator 31.0.1.8; InDesign 22.0.1.10; Lightroom 10.0.1.0.**
5. **After Effects Beta 27.1.0.70.** Core-only exact profile; helper coverage
   and the Genuine-alert path were not established for this build.
6. **AE 2026 and legacy branches.** Triage the current `Modified`/`Unknown`
   files before adding another profile. Do not treat them as a regression of
   the 27.0.1.10 profile.
7. **Operator-selected next patch targets.** Photoshop Elements 27.0.0.0 has
   its exact editor profile, Tier 0-2 copy evidence and a passed Tier 3 live
   create/edit/save PSD workflow (section 35). Acrobat build 26.3.22210.0 has
   its Tier 0-1 probe (section 36) and passed Tier 2 copy validation (section
   37); the next step is exact-profile promotion and Tier 3 live smoke. Then
   continue with Animate, Adobe Bridge and Premiere Elements in that order and
   in line with the scope above. Other generic-only families wait behind them.

## Suggested delivery phases

| Phase | Deliverable | Practical result |
|---|---|---|
| **1, implemented** | `adobe_build_probe.py explain` + evidence ledger + one current-machine report | A read-only answer in seconds for every installed file |
| **2, next** | `inspect` with read-only pattern candidates and JSON output | New build triage without package installation |
| **3** | copy-lab runner using the current test engine | Know whether an exact profile or candidate patches and restores |
| **4** | one smoke script per priority app in an isolated environment | Evidence needed to label other builds live verified |

Phase 1 did not wait for downloads or app installs and is tested entirely from
the files already in the workspace.

## Guards and acceptance criteria

- No analysis tier writes to `C:\Program Files\Adobe` or to a user's live app
  directory. Live tests happen only in an isolated copy/VM with explicit
  setup.
- A file is never called supported because a generic pattern matched. It
  needs an exact-build pair or a reviewed, tested release profile.
- Adding or changing a profile also updates the counts, tests, verification
  record and this support list.
- Release version changes still follow the normal release checklist. This
  probe is a development tool; it must not create a release or bump a version.
- Success for the first version: with one scan JSON, a new contributor can
  tell in under two minutes which files are patched, which are only profile
  matched, which are generic candidates, and which have no coverage.

## Immediate next step

Phase 1 is implemented and covered by `analysis\test_adobe_build_probe.py`.
Photoshop Elements 27.0.0.0 is the first operator target with an exact editor
profile and a passed Tier 3 live workflow; its ledger evidence is now `live`.
Acrobat build 26.3.22210.0 completed its read-only Tier 0-1 probe on
2026-12-19 (section 36 of [VERIFICATION.md](VERIFICATION.md)) and passed Tier 2
copy validation of all six files the same day (section 37): deterministic
patched hashes, byte-identical `.bak`, no-op repeat, production restore and
zero outside changes. Next is exact-profile promotion followed by Tier 3 live
smoke in an isolated environment. Then continue with Animate, Adobe Bridge and
Premiere Elements in the priority order above.
