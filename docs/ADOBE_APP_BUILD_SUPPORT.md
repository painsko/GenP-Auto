# Adobe app and build support

Status: 2026-12-19, GenP-Auto v4.2.2.12

The same list is in the app under **Support > App support** in the post-v4.2.2.12 UI source.

| App | Patch | Version |
|---|---|---|
| After Effects | Current | 27.0.1.10 |
| After Effects Beta | Current | 27.1.0.70 |
| Photoshop | Current | 28.0.1.8 |
| Photoshop Beta | Current | 28.2.0.3774 |
| Premiere Pro | Current | 27.0.1.7 |
| Premiere Pro Beta | Current | 27.1.0.72 |
| Media Encoder | Current | 27.0.1.6 |
| Media Encoder Beta | Current | 27.1.0.71 |
| Illustrator | Current | 31.0.1.8 |
| InDesign | Current | 22.0.1.10 |
| Lightroom | Current | 10.0.1.0 |
| Lightroom Classic | Older only | 15.6.0.2, 16.0.0.13, 16.0.1.1 |
| Photoshop Elements | Current | 27.0.0.0 |
| Acrobat | No | - |
| Animate | No | - |
| Audition | No | - |
| Adobe Bridge | No | - |
| Character Animator | No | - |
| Dreamweaver | No | - |
| Substance 3D Designer | No | - |
| Substance 3D Modeler | No | - |
| Substance 3D Painter | No | - |
| Substance 3D Sampler | No | - |
| Substance 3D Stager | No | - |
| Substance 3D Viewer | No | - |
| InCopy | No | - |
| Dimension | No | - |
| Fresco | No | - |
| XD | No | - |
| Premiere Elements | No | - |

Remaining next patch targets (planned, not supported yet): Acrobat, Animate, Adobe Bridge, Premiere Elements. Photoshop Elements 27.0.0.0 now has an exact editor profile with Tier 0-2 copy evidence and a startup smoke; the sign-in dialog blocked a full live workflow.

## Technical notes

- Source: `work/GenP-v4.2.2-UI/config.ini` has 85 targets, 93 custom pattern sets, 18 exact-build entries and 242 patch entries. `Current` means an exact original/patch SHA-256 profile exists for that version. It is not the same as a live app test.
- Only After Effects 27.0.1.10 is live verified: 900.8 s lab, 972.8 s installed run without a guard, and a scripted create/edit/save/H.264 render pass. The other `Current` profiles are binary/profile-level or copy-fixture-level only and were not live-patched and launched here.
- Other apps cover only their core file. AE 27.0.1.10 covers seven files, including the Genuine-alert `jpeg_wrapper.dll` fix. AE Beta 27.1.0.70 covers only `AfterFXLib.dll`. Photoshop Elements 27.0.0.0 covers only `PhotoshopElementsEditor.exe`; its Organizer and HDPIM files are not covered by the exact profile. Helpers without an exact profile can still be `Skipped`.
- `Older only` means no exact profile for the current build; the listed versions have older version-specific handlers. `No` means no exact-build profile. Acrobat, Animate, Audition, Bridge, Character Animator, Dreamweaver and Substance 3D have generic patterns only, as do older Photoshop Elements builds; those are not version-verified. InCopy, Dimension, Fresco, XD and Premiere Elements have no patch target.
- The AE Genuine-alert patch applies only to AE 27.0.1.10, not to Media Encoder or Premiere Pro. Creative Cloud Desktop has separate code-level profiles (6.11.1.1.9 binary verified, no live install test).
- Local read-only scan on 2026-12-19: AE 2027 had 7 `Patched` and 1 `Skipped`; Media Encoder 2027 core was `Patched`; AE 2026 had 4 `Modified`, 2 `Unpatched` and 4 `Unknown`; installed `HDPIM.dll` 6.10.0.252 was `Unsupported`.
- Photoshop Elements 27.0.0.0 is the Adobe Photoshop Elements 2027 package 27.1.0.62; AutoIt `FileGetVersion` reports its fixed file version as `27.0.0.0`. Official trial installer 6.7.0.278, source package hashes and copy-lab results are in [VERIFICATION.md](VERIFICATION.md) section 34. The editor patches from `A31E5381...FB04083` to `1A0516A8...848114B9`; the backup is byte-identical, a second run changes nothing, a tampered hash is blocked without changes, and the production restore function returns the original. In a clean Windows Sandbox the patched editor stayed alive and responsive for 120 s but the Adobe ID sign-in dialog blocked a create/edit/save workflow, so evidence remains `fixture` and not live-verified; the Organizer remains a generic candidate.
- Phase 1 of the validation plan is implemented in
  `analysis/adobe_build_probe.py explain --scan <scan.json>`. It groups the
  scan by app/build, joins exact profiles and candidate pattern sets, and shows
  the reviewed evidence level and next action per file. The 2026-12-19
  current-machine report is in
  [evidence/adobe-build-probe-2026-12-19.txt](evidence/adobe-build-probe-2026-12-19.txt).
- Details: [PATCH_STATUS.md](PATCH_STATUS.md), [COMPATIBILITY.md](COMPATIBILITY.md), [VERIFICATION.md](VERIFICATION.md), [ADOBE_BUILD_VALIDATION_PLAN.md](ADOBE_BUILD_VALIDATION_PLAN.md).
