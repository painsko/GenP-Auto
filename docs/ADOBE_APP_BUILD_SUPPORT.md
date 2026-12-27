# Adobe app and build support

Status: 2026-12-25, GenP-Auto v4.2.2.19

The same list is in the app under **Support > App support**. The
[README](../README.md#supported-adobe-app-versions) mirrors the rows with a
patch profile as the quick version table.

| App | Patch | Version |
|---|---|---|
| After Effects | Current | 27.0.1.10 |
| After Effects Beta | Current | 27.1.0.70 |
| Photoshop | Current | 28.1.0.12, 28.0.1.8, 27.2.0.15 |
| Photoshop Beta | Current | 28.2.0.3774 |
| Premiere Pro | Current | 27.0.1.7 |
| Premiere Pro Beta | Current | 27.1.0.72 |
| Media Encoder | Current | 27.0.1.6 |
| Media Encoder Beta | Current | 27.1.0.71 |
| Illustrator | Current | 31.0.1.8 |
| InDesign | Current | 22.0.1.10 |
| Lightroom | Limited | 10.0.1.0 |
| Lightroom Classic | Older only | 15.6.0.2, 16.0.0.13, 16.0.1.1 |
| Photoshop Elements | Current | 27.0.0.0 |
| Acrobat | Current | 26.3.22210.0, 26.3.22075.0, 1.17.0.7, 1.17.0.4 |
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

Remaining next patch targets (planned, not supported yet): Animate, Adobe Bridge, Premiere Elements. Acrobat now has exact profiles for its six configured files and passed its Tier 0-3 validation workflow (sections 36-39 of [VERIFICATION.md](VERIFICATION.md)). Photoshop Elements 27.0.0.0 now has an exact editor profile with Tier 0-2 copy evidence and a passed Tier 3 live workflow (section 35 of [VERIFICATION.md](VERIFICATION.md)).

## Technical notes

- Source: `work/GenP-v4.2.2-UI/config.ini` has 85 targets, 113 custom pattern sets, 38 exact-build entries and 248 patch entries. `Current` means an exact original/patch SHA-256 profile exists for that version. It is not the same as a live app test. `Limited` means the profile exists, but the app still requires an online Adobe subscription and does not run with the local patch.
- Photoshop 28.1.0.12 now uses an exact executable profile that reproduces GenP 4.2.1's large-file pattern result (`8EC2BABC...77F914E` original -> `0D2FFAC3...71125C` patched). The v4.2.2.17 to v4.2.2.19 profile produced another output, `B3F4DD1D...82940403`, and reporters on #15, #18 and #24 still saw trial or Terms prompts even after all five UXP files showed Patched. The corrected list includes the profile-scoped `photoshop-28.1.0.12-Good1`, `Profile2`, `ProfileExpired8A` and `ProfileExpired9` writes. The UXP exact profiles remain: `6.js|28.1.0.12` (`9A2AABEB...9EF1E22E` -> `59FF878E...7BDF681831`), `desktop.js|28.1.0.12` (`2C954DA5...CF5A0520` -> `081FEFBB...1942CDF5`) and `524.js|28.1.0.12` (`9D6362A7...0E4C1D93A` -> `21610506...5DEDB0921`), plus the shared 143.js handler. Evidence level is `fixture`: no live Photoshop launch or licensing smoke has been recorded yet. Affected users must restore `Photoshop.exe` from its `.bak` before applying this profile. See [VERIFICATION.md](VERIFICATION.md) sections 66, 69, 74 and 81, [evidence/issue15-photoshop-281-profile-2026-12-22.txt](evidence/issue15-photoshop-281-profile-2026-12-22.txt), [evidence/issue18-photoshop-281-home-2026-12-23.txt](evidence/issue18-photoshop-281-home-2026-12-23.txt), [evidence/issue18-photoshop-281-uxp-followup-2026-12-24.txt](evidence/issue18-photoshop-281-uxp-followup-2026-12-24.txt) and [evidence/issue18-photoshop-281-genp-patterns-2026-12-27.txt](evidence/issue18-photoshop-281-genp-patterns-2026-12-27.txt).
- Photoshop 27.2.0.15 has an exact executable profile derived from the official Adobe package (`FF9B96A5...7B253EA5` original, `1F3152FA...E02E4A954` patched). It reproduces GenP 4.2.1's large-file pattern result, which includes its Good1 write, using a profile-scoped `photoshop-27.2.0.15-Good1` entry. The v4.2.2.18 profile produced `471BCA7C...` and was reported to still crash. Other unverified Photoshop 2026 builds from 27.2 onward are blocked instead of receiving the legacy generic patterns. Evidence level is `fixture`: the binary was patched and hash-checked, but no installed Photoshop launch smoke was recorded. See [VERIFICATION.md](VERIFICATION.md) sections 68 and 73, [evidence/issue17-photoshop-272-profile-2026-12-23.txt](evidence/issue17-photoshop-272-profile-2026-12-23.txt) and [evidence/issue17-photoshop-272-followup-2026-12-24.txt](evidence/issue17-photoshop-272-followup-2026-12-24.txt).
- Illustrator 31.0.1.8 now uses an exact executable profile that reproduces GenP 4.2.1's large-file pattern result (`F5041E87...A6A155B` original -> `A6E57A43...B49B453B` patched). The v4.2.2.18 and v4.2.2.19 output `F668C579...169E054F` came from a different profile, and #20's reporter still saw the General Terms popup with every UXP file showing Patched. The corrected list includes the profile-scoped `illustrator-31.0.1.8-Good1`, `ProfileExpired8A` and `ProfileExpired9` writes. Exact profiles for `4.js`, `desktop.js` and `524.js` remain, applying the shared generic UXP fixes. `dvaappsupport.dll` remains intentionally skipped because it is a Dynamic Link helper, not a UXP entitlement script. Evidence level is `fixture`; no live Illustrator launch was run. Affected users must restore `Illustrator.exe` from its `.bak` before applying this profile. See [VERIFICATION.md](VERIFICATION.md) sections 75 and 82 and [evidence/issue20-illustrator-31018-uxp-2026-12-24.txt](evidence/issue20-illustrator-31018-uxp-2026-12-24.txt), [evidence/issue20-illustrator-31018-patterns-2026-12-27.txt](evidence/issue20-illustrator-31018-patterns-2026-12-27.txt).
- Lightroom Classic 16.0.1.1 now uses the GenP 4.2.1 large-file pattern result (`BF633604...E905FB` original -> `F7220E93...604CB8` patched). The previous local profile produced `43355F06...FFBFFB0`; issue #25's video shows a fresh v4.2.2.19 install with Lightroom.exe Patched and four helpers Not required, then the app's splash closes on startup. The corrected seven-pattern list applies Banner, Banner2, CmpEax63, the profile-scoped `lightroom-classic-16.0.1.1-Good1`, ProfileExpired9_LR, ValidateLicense4 and GenCmpEax1. Evidence level is `fixture`; no live Lightroom Classic launch or crash-log verification exists yet. Affected users must restore `Lightroom.exe` from its `.bak` before applying this profile. See [VERIFICATION.md](VERIFICATION.md) section 83 and [evidence/issue25-lightroom-classic-1601-patterns-2026-12-27.txt](evidence/issue25-lightroom-classic-1601-patterns-2026-12-27.txt).
- **Lightroom here is the cloud-based Lightroom (Adobe Lightroom CC), not Lightroom Classic.** Issue #14 and the live reproduction on 2026-12-21 showed that the official Lightroom 10.0.1.0 build matches the exact original hash `03207146...93DB`, and the engine patches it to the recorded output `B66751B9...4BAEA5` with a verified `.bak`. Launching that patched app still opens the online NGL licensing workflow (`workflow.licenses.adobe.com/de_DE/starttrial`): with the hosts blocklist it shows error 12082, with the bundled proxy it shows 502/12121, and with the hosts allowlisted the signed server profile reports `PROFILE_UNAVAILABLE` (no purchase) and Lightroom ends at error 20502 or 18000. The cloud app requires the subscription check on Adobe's servers, so a local patch profile cannot satisfy it. Use Lightroom Classic. Evidence: [VERIFICATION.md](VERIFICATION.md) section 58.
- Three `Current` rows are live verified: After Effects 27.0.1.10 (900.8 s lab, 972.8 s installed run without a guard, and a scripted create/edit/save/H.264 render pass), Photoshop Elements 27.0.0.0 (installed exact editor patch, operator Adobe sign-in, new document with text saved as PSD and verified), and Acrobat 26.3.22210.0 / NGL 1.17.0.7 (official install, six-file exact patch, combined two generated PDFs into a saved and verified two-page PDF). Acrobat's startup info splash showed `Abonnement wird abgerufen...` until dismissed and no Adobe sign-in was completed; details and caveat are in [VERIFICATION.md](VERIFICATION.md) section 39. The other `Current` profiles are binary/profile-level or copy-fixture-level only and were not live-patched and launched here.
- Other apps mostly cover only their core file. AE 27.0.1.10 covers seven files, including the Genuine-alert `jpeg_wrapper.dll` fix. AE Beta 27.1.0.70 covers only `AfterFXLib.dll`. Photoshop Elements 27.0.0.0 covers only `PhotoshopElementsEditor.exe`; its Organizer and HDPIM files are not covered by the exact profile. Acrobat exact-covers four files at 26.3.22210.0 (`Acrobat.dll`, `acrodistdll.dll`, `acrotray.exe`, `AdobeCollabSync.exe`) and two NGL helpers at 1.17.0.7; `Acrobat.exe` is not a `[TargetFiles]` target. Illustrator 31.0.1.8 also covers `4.js`, `desktop.js` and `524.js` (issue #20). Helpers without an exact profile can still be `Skipped`.
- `Older only` means no exact profile for the current build; the listed versions have older version-specific handlers. `No` means no exact-build profile. Animate, Audition, Bridge, Character Animator, Dreamweaver and Substance 3D have generic patterns only, as do older Photoshop Elements builds and non-exact Acrobat builds; those are not version-verified. InCopy, Dimension, Fresco, XD and Premiere Elements have no patch target.
- The AE Genuine-alert patch applies only to AE 27.0.1.10, not to Media Encoder or Premiere Pro. Creative Cloud Desktop has separate code-level profiles (6.11.1.1.9 binary verified, no live install test).
- Local read-only scan on 2026-12-19: AE 2027 had 7 `Patched` and 1 `Skipped`; Media Encoder 2027 core was `Patched`; AE 2026 had 4 `Modified`, 2 `Unpatched` and 4 `Unknown`; installed `HDPIM.dll` 6.10.0.252 was `Unsupported`.
- Photoshop Elements 27.0.0.0 is the Adobe Photoshop Elements 2027 package 27.1.0.62; AutoIt `FileGetVersion` reports its fixed file version as `27.0.0.0`. Official trial installer 6.7.0.278, source package hashes, copy-lab results and the sandbox startup are in [VERIFICATION.md](VERIFICATION.md) section 34; the host live workflow is in section 35. The editor patches from `A31E5381...FB04083` to `1A0516A8...848114B9`; the backup is byte-identical, a second run changes nothing, a tampered hash is blocked without changes, and the production restore function returns the original. On the host, only `PhotoshopElementsEditor.exe` was patched through the test engine's exact profile path, the operator signed in to Adobe, and edited text was saved to a 796x345 PSD whose two layers and non-white pixels were verified. A transient Adobe error dialog with code 12082 appeared after sign-in and was gone when the editor opened; its cause was not investigated. Evidence is now `live`; the Organizer, HDPIM and PSE UXP hub files remain generic candidates and were not patched.
- Acrobat 26.3.22075.0 (2026-11-02 continuous update) and its NGL 1.17.0.4 helpers have exact original/patched pairs since 2026-12-24, from the official AcrobatDCx64Upd2600322075.msp applied to the official WWMUI base. They fix the stale `.bak` block from issue #16: an older backup no longer leaves all six files Modified, and Patch all recovers and patches them. Copy-lab verified; evidence level is `fixture`, no installed 26.3.22075.0 launch was run. See [VERIFICATION.md](VERIFICATION.md) section 71 and [evidence/issue16-acrobat-26322075-profile-2026-12-24.txt](evidence/issue16-acrobat-26322075-profile-2026-12-24.txt).
- Acrobat (64-bit) build 26.3.22210.0 is the official Acrobat Pro 64-bit package downloaded on 2026-12-19 (WWMUI zip, details in section 36 of [VERIFICATION.md](VERIFICATION.md)). Exact profiles cover four 26.3.22210.0 files and the two NGL helpers at 1.17.0.7; `Acrobat.exe` is not a target. Tier 2 copy validation in section 37 passed patch, `.bak`, idempotence, production restore, hash guard and zero outside changes. Tier 3 passed on the host after operator-approved UAC: all six installed originals matched and were patched, Acrobat combined two generated PDFs into a saved two-page PDF, and the output was reopened and verified (section 39). The first-launch `Abonnement wird abgerufen...` info splash had to be dismissed and no Adobe sign-in was completed; no Genuine/license error dialog appeared. Evidence level is `live`.
- Phase 1 of the validation plan is implemented in
  `analysis/adobe_build_probe.py explain --scan <scan.json>`. It groups the
  scan by app/build, joins exact profiles and candidate pattern sets, and shows
  the reviewed evidence level and next action per file. The 2026-12-19
  current-machine report is in
  [evidence/adobe-build-probe-2026-12-19.txt](evidence/adobe-build-probe-2026-12-19.txt).
- Details: [PATCH_STATUS.md](PATCH_STATUS.md), [COMPATIBILITY.md](COMPATIBILITY.md), [VERIFICATION.md](VERIFICATION.md), [ADOBE_BUILD_VALIDATION_PLAN.md](ADOBE_BUILD_VALIDATION_PLAN.md).
