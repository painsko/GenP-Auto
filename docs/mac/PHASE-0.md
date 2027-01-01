# Phase 0: Mac feasibility gate

Goal: prove that one patched Mac Adobe app still launches after an ad-hoc
re-sign. This is the hard go/no-go gate of the Mac port
([plan](../../plans/mac-port-rust.md), sections 5 and 6).

Target app for the first spike: **After Effects 2027 (AE 27)** on Apple Silicon
(`/Applications/Adobe After Effects 2027/Adobe After Effects 2027.app`).

## Result (2027-01-01)

**Gate passed on Apple Silicon (arm64), AE 27.0.1.10.** Repeatable with the
Rust engine on a fresh full-folder copy:

| Step | Command / artifact | Observed |
|---|---|---|
| Profile | `mac/profiles/macos/aftereffects-2027.ini` | 3 byte patterns in `AfterFXLib` |
| Patch | `genp-engine -ui-patch <result.json> --apps-root <copy> --profiles-dir mac/profiles/macos after-effects` | `changed: 1`, status `Patched`, `.bak` created |
| Re-sign | engine after patch (`resign_bundle`) | per-item signing kept old Adobe requirements; engine falls back to deep ad-hoc signing with top-level entitlements, `signed: 1` |
| Verify | `codesign --verify --deep --strict <App.app>` | valid on disk, satisfies its Designated Requirement |
| Launch | `open -n <copy>/Adobe After Effects 2027.app` | Home screen "Willkommen bei After Effects" (Neues Projekt / Projekt öffnen), no licence dialog |
| Project | click "Neues Projekt" | empty project workspace opens (Projekt, Komposition, Zeitleiste), no licence or watermark dialog |
| NGL log | `~/Library/Logs/NGL/NGLClient_AfterEffects127.0.1.log` | no `ErrorID=224`, `ERR_WF_GENERIC_ERROR` or `GetLatestNglProfile` in the test session |
| Repeat | `-ui-scan` and `-ui-patch` again | status `Patched`, `changed: 0`, no re-sign |

The fresh test copy was `/tmp/ae27-fresh` (whole `Adobe After Effects 2027`
folder copied with `ditto`). The installed app in `/Applications` was not
modified or launched for the final check.

### Patch set (arm64, build 27.0.1.10)

Target: `Contents/Frameworks/AfterFXLib.framework/Versions/A/AfterFXLib`
(thin arm64, 48,614,448 bytes, file offset equals vaddr in `__TEXT`). All three
search patterns are 16 bytes and match exactly once. The replace value keeps the
length: 12-byte stub plus the untouched 4 trailing bytes.

| Symbol | Offset | Stub | Effect |
|---|---|---|---|
| `licensingglue::IsValidLicense()` | `0xea17a0` | `mov w0,#1; ret; nop` | reports a valid licence |
| `licensingglue::GetLicenseType()` | `0xea2980` | `mov w0,#3; ret; nop` | reports licence type 3 |
| `aelicensing::ShouldCheckLicense()` | `0x5d6d00` | `mov w0,#0; ret; nop` | skips the licence check and the NGL profile workflow with its error 224 modal |

`ShouldCheckLicense() = 0` is the key patch: with only the two licensing-glue
patches, AE still fetched an NGL profile, failed with HTTP 404 / error 224 and
showed the embedded "After Effects muss … geschlossen werden" workflow page.

The original `AfterFXLib` sha256 is
`07e96d87e90be0b652621afcb1bade9dec07c438551ee0e3d78b0cc29b122ebd`. The
profile has no `[ExactBuilds]` hashes on purpose: ad-hoc re-signing rewrites the
code signature, so the file hash changes after patching. Pattern state is the
source of truth.

### Pitfalls found live

- Copy the **whole** `Adobe After Effects 2027` folder, not only the `.app`
  bundle. A bundle-only copy fails with "Metadatenbrowser fehlt" and
  "CEP-Suite konnte nicht geladen werden".
- Do not use `--preserve-metadata=requirements` when ad-hoc re-signing. The old
  Adobe designated requirement is kept and verification fails with "does not
  satisfy its designated Requirement" on every nested item. Use
  `--preserve-metadata=flags` only, so the hardened-runtime flag survives.
- Per-item signing of AE's 655 code items can still leave nested seals invalid
  ("nested code is modified or invalid"). `codesign --force --deep --sign -`
  with the top-level entitlements verifies strictly and launches. The engine
  tries per-item first, verifies, and falls back to deep signing.
- The first launch of a newly signed copy can show the macOS keychain prompt
  "After Effects möchte auf den Schlüssel „Adobe Licensing Information“
  zugreifen". The user must allow it; the assistant cannot answer it. The
  fresh engine-patched copy did not show the prompt again.
- Crash-recovery dialogs ("Optionen zur Absturzbehebung") come from earlier
  forced kills, not from the patch. Click "Fortsetzen".
- NGL ingest and telemetry errors in the log (HTTP 503, access token errors)
  are harmless. Only `GetLatestNglProfile`, `ErrorID=224` and the workflow
  modal matter.

### Go/no-go check

| Criterion (plan section 6) | Status |
|---|---|
| 1. Patch, re-sign, launch on Apple Silicon with SIP, repeatably from a script | **Met** for AE 27.0.1.10 arm64 via `genp-engine -ui-patch` |
| 2. Small pattern set, re-derivable for new builds | **Met**: 3 unique 16-byte patterns, documented per symbol |
| 3. Intel works or a clear fallback | **Open**: `AfterFXLib` is thin arm64; x86_64 is not covered. Fallback: report `Unsupported` for x86_64 builds until a profile exists |
| 4. Backup and restore returns the original app to a launchable state | **Partly**: `.bak` is created next to `AfterFXLib`. A live restore was not re-run for AE |
| 5. Legal review approves distribution | **Open**, outside code |

Criterion 4 note: restoring the `.bak` original also invalidates the copy's
ad-hoc seal and needs a re-sign of the bundle before the restored copy launches.

## Procedure (verified commands)

```sh
# 1. Copy the full product folder. Never patch the installed app in place.
ditto "/Applications/Adobe After Effects 2027" /tmp/ae27-fresh

# 2. Patch + re-sign with the Rust engine.
cd mac/rust && cargo build -p genp-cli
./target/debug/genp-engine -ui-patch /tmp/ae27-patch.json \
  --apps-root /tmp/ae27-fresh \
  --profiles-dir ../profiles/macos after-effects

# 3. Verify, then launch.
codesign --verify --deep --strict "/tmp/ae27-fresh/Adobe After Effects 2027.app"
open -n "/tmp/ae27-fresh/Adobe After Effects 2027.app"
```

`mac/scripts/gate0.sh` and `mac/scripts/adhoc-resign.sh` remain generic helpers.
`gate0.sh` copies only the `.app` bundle, so it is not sufficient for AE; use
the full-folder copy procedure above. `adhoc-resign.sh` now also retries with a
deep sign when per-item signing does not pass strict verification.

## Not tested here

- Intel (x86_64) Macs; the tested `AfterFXLib` is thin arm64.
- Editing, import and rendering; only the Home screen and opening a new empty project were confirmed.
- A live backup/restore round trip for AE (the `.bak` file is created).
- Other Adobe apps or other AE builds: pattern offsets are build-specific and
  need new research for each build.
