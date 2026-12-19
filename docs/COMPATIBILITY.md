# Creative Cloud compatibility research

Last updated: 2026-12-19.

For the current per-app build coverage and the fast build-validation workflow,
see [ADOBE_APP_BUILD_SUPPORT.md](ADOBE_APP_BUILD_SUPPORT.md) and
[ADOBE_BUILD_VALIDATION_PLAN.md](ADOBE_BUILD_VALIDATION_PLAN.md).

> **Correction (v4.2.2.4):** The package that earlier sections call
> "CC 6.11.1" (`analysis/_downloads/ACCCx4_9_0_515.zip`, component versions
> 4.9.0.515 / 4.3.0.256) is actually a **2019 Creative Cloud 4.9.0.515 build**,
> not CC 6.11.1. The KCCC manifest URL served that legacy asset. The labels
> below are kept for history; treat "6.11.1 fallback" in those sections as the
> legacy 4.9.0.515/4.3.0.256 fallback. The real public CC 6.11.1.1.9 package
> and the new exact profiles are documented in
> [Real Creative Cloud 6.11.1.1.9 support](#real-creative-cloud-611119-support-v423).

## Short version

| CC build | Status in this workspace |
|---|---|
| Creative Cloud Desktop 6.11.0.478.6 / 6.11.0.479 (components 6.11.0.x) | v4.2.2 signature set verified against the official package; applicable patterns match `AppsPanelBL.dll`, `ContainerBL.dll`, `HDPIM.dll`. This is what the final build ships. |
| Legacy package previously called 6.11.1 (components 4.9.0.515, HDCore HDPIM 4.3.0.256) | Kept as a **legacy fallback** with the generic `Acc2`/`Acc3` sites and SHA-256 profiles for its binaries. It is not a CC 6.11.1 build. |
| Creative Cloud Desktop **6.11.1.1.9** (2026-12-08 package) | **Supported by v4.2.2.4.** AppsPanelBL 6.11.0.479 uses the 6.11.0 profile; ContainerBL 6.11.1.6 and HDPIM 6.11.1.6 have new exact profiles. See the section below for hashes and live-test status. |

The user's root `patch_states.ini` previously reported
`Creative Cloud=v6.11.0.479` with four CC files patched
(`Adobe Desktop Service.exe`, `ContainerBL.dll`, `AppsPanelBL.dll`, `HDPIM.dll`).

No installed Creative Cloud was available on the machine searched in the
previous session. Compatibility conclusions are based on the official packages
and the pattern-matching engine, not on a live patched CC shell test.

## How the Adobe packages were obtained

### Live product manifest

The OVD decompiled code in
`upstream/v4.2.1-hotfix/GenP/resources/mitmproxy/decompiled_main.py` uses:

```
https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v6/products/all?_type=xml&channel=ccm&channel=sti&platform=win64&productType=Desktop
```

Request headers used by the downloader:

```
X-Adobe-App-Id: accc-apps-panel-desktop
User-Agent: Adobe Application Manager 2.0
X-Api-Key: CC_HD_ESD_1_0
Cookie: fg=<26 random uppercase letters/digits>======
Accept-Encoding: gzip, deflate
```

The response was saved as `analysis/_downloads/manifest_v6.xml`. On 2026-12-14
it listed KCCC versions including `6.11.1`, `6.11.0`, `6.10.0`, ... as well as
the 2027 app versions.

A compact extraction of the latest versions in that manifest is in
`docs/evidence/adobe-manifest-app-versions-2026-12-14.txt`.

KCCC's per-product manifest is:

```
https://ccmdls.adobe.com/AdobeProducts/KCCC/1/win64/manifest.xml
```

The manifest it served on 2026-12-14 contained:

```
asset_path: http://ccmdl.adobe.com/AdobeProducts/KCCC/1/win64/ACCCx4_9_0_515.zip
asset_size: 341513727
```

The 6.11.1 package was downloaded as
`analysis/_downloads/ACCCx4_9_0_515.zip`. The exact `Host` and `User-Agent`
headers mattered: a browser UA got HTTP 403; `User-Agent: Creative Cloud` worked.
`analysis/_downloads/validation.xml` contains Adobe's segment hashes for it.

### Creative Cloud 6.11.0 standalone package

The operator's browser direct-download link (Adobe helpx) was:

```
https://ccmdls.adobe.com/AdobeProducts/StandaloneBuilds/ACCC/ESD/6.11.0/478.6/win64/ACCCx6_11_0_478_6.zip
```

Downloaded to `analysis/_downloads/ACCCx6_11_0_478_6.zip` (325,658,691 bytes).
`User-Agent: Creative Cloud` and `Accept-Encoding: identity` were used. As of
that date, Adobe's helpx direct-download page still pointed at 6.11.0.478.6
while the live product manifest already offered 6.11.1.

Winget's `Adobe.CreativeCloud` manifest for version `6.11.1.1.9` points at the
online stub:
`https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v1/wam/download?sapCode=KCCC&wamFeature=nuj-live`
(SHA-256 `B42469FA137CDB033385B48A1BE303581B5D3B9FCE195D88C65E8301A340CFB5`).
The stub was downloaded as `analysis/_downloads/Creative_Cloud_Set-Up_latest.exe`;
it is an online installer, not the package. The offline package listed above is
the useful artifact.

### Extracting the package modules

The outer package ZIP contains `Set-up.exe`, `packages/` and `resources/`.
Inside `packages/**/` the actual app files are in `.pima` files, which are
themselves ZIP archives, with `.pimx` metadata XML alongside. To find a target:

```python
import zipfile, io
z = zipfile.ZipFile("ACCCx...zip")
for n in z.namelist():
    if n.endswith(".pima"):
        inner = zipfile.ZipFile(io.BytesIO(z.read(n)))
        for member in inner.namelist():
            if member.lower() in {"appspanelbl.dll", "containerbl.dll", "hdpim.dll"}:
                ...
```

Extracted binaries:

- 6.11.0: `analysis/cc6110/extracted/`
  - `packages_ADC_ADS_ADS__Adobe Desktop Service.exe`
  - `packages_ADC_ADS_ADS__ContainerBL.dll`
  - `packages_ADC_AppsPanel_AppsPanel__AppsPanelBL.dll`
  - `packages_ADC_HDBox_HDBox__HDPIM.dll`
  - plus Creative Cloud UI variants and Adobe Update Helper.
- 6.11.1: `analysis/cc6111/extracted/`
  - `packages_ACC_ACCC_ACCC__ContainerBL.dll`
  - `packages_ACC_ACCC_ACCC__Creative Cloud.exe`
  - `packages_ACC_AppsPanel_AppsPanel__AppsPanelBL.dll`
  - `packages_ACC_HDCore_HDCore__HDPIM.dll`
  - `packages_ADC_ADS_ADS__Adobe Desktop Service.exe`
  - `packages_ADC_HDBox_HDBox__HDPIM.dll`
  - plus Adobe Update Helper.

File versions/sizes/MD5 values are in
`docs/evidence/cc-binaries-2026-12-14.txt`.

Layout changes from 6.11.0 to 6.11.1:

- ContainerBL.dll moved from the ADS package to the ACC package.
- HDPIM.dll now exists in both `ACC/HDCore` and `ADC/HDBox` (the HDCore one is
  4.3.0.256; the HDBox one is 4.9.0.515).
- Everything else relevant is version 4.9.0.515 instead of 6.11.0.x.
- The bytes are substantially different; a naive fixed-byte-run comparison
  found no reliable 6.11.0 -> 6.11.1 correspondence.

## Pattern engine and verification method

GenP's config model:

- `[CustomPatterns]` maps a file name (or `file|path fragment`) to a list of
  patch names.
- `[Patches]` maps a patch name to `"search hex"|"replace hex"`.
- `??` is the wildcard. `analysis/verify_matrix.py` converts each byte pair to a
  regex byte or `.` and counts non-overlapping matches. The real AutoIt engine
  expands contiguous `??` runs into `(.{N})` on a hex string, which is
  equivalent for our purposes.
- For verification, "match" is determined on the unpatched official binary.
  The resulting patched bytes are not yet exercised in a real CC installation.

The verification configs used:

- GenP 4.2.1 original config: `analysis/autoit/config.ini`
- GenP 4.2.2 config: `work/GenP-v4.2.2-UI/config.ini` and reference copies.

## Result: v4.2.2 config vs CC 6.11.0.478.6

Source: `docs/evidence/pattern-matrix-2026-12-14.txt` (the "CC 6.11.0.478.6
GenP 4.2.2" section). Summary:

| File | Patterns that match | Notes |
|---|---|---|
| `AppsPanelBL.dll` (5,795,816 bytes, 6.11.0.479) | `Acc1` (1), `Acc2Entitlement` (2), `Acc2EntitlementWide` (1), `AccOSHook611` (1), `AccOSCaveA611` (1), `AccOSCaveB611` (1), `AccOSLiteral611` (1), `AccOSRdata611` (1), `AccOSRange611` (1) | `AccOSCaveAUpgrade611` and `AccOSCaveBUpgrade611` had no match on this package; those are likely for a different 6.11.0 build/variant. |
| `ContainerBL.dll` (4,341,216 bytes, 6.11.0.483) | `Acc3Container` (1), `AccAppsPanelValidation611` (1) | |
| `HDPIM.dll` from ADC/HDBox (3,554,792 bytes, 6.11.0.478) | `Acc3HDPIM` (1), `PimCore1` (1), `PimOSRange611` (1) | `PimCore1_v26`, `PimCore2`, `PimWF_B`, `PimWF_Legacy`, `PimWF_Jumper` did not match this build; they are for other builds. |

The old v4.2.1 config additionally patched `Adobe Desktop Service.exe` with
`AccAds` (matched in 6.11.0.483) and used more generic `Acc2`/`Acc3` patterns.
The v4.2.2 community update set removed the ADS target and replaced the generic
CC patterns with the targeted 6.11 patterns above.

Config profile indicators (v4.2.2 community baseline; this follow-up release
adds four 6.11.1 keys and two generic patch entries):

- 84 target files, 82 custom pattern sets, 239 patch entries, 11 exact-build
  profiles in the baseline; 86 custom pattern sets and 241 patch entries in the
  final release.
- 2027-era targets/profiles are present, e.g. a Photoshop 2027 UXP JS target
  and exact-build profiles for AE 27.0.1.10, Premiere Pro 27.0.1.7,
  Media Encoder 27.0.1.6, Photoshop 28.0.1.8/28.2.0.3774, etc.
- The OVD's live manifest on 2026-12-14 listed Photoshop 28.0.1,
  After Effects 27.0.1, Premiere Pro 27.0.1, Media Encoder 27.0.1 and
  Illustrator 31.0.1.

## Result: v4.2.2 config vs CC 6.11.1

Source: same evidence file, "CC 6.11.1 GenP 4.2.2" section.

- All patterns assigned to `AppsPanelBL.dll`, `ContainerBL.dll` and both
  `HDPIM.dll` variants have **0 matches** on the 4.9.0.515 files.
- For reference, the old v4.2.1 generic patterns still match some sites:
  `Acc2` matched 8 sites in `AppsPanelBL.dll`; `Acc3` matched once in
  `ContainerBL.dll` and once in each `HDPIM.dll` variant; `AccAds` did not match
  the 6.11.1 ADS binary. These are now used as the 6.11.1 fallback, based on
  the official compatibility list; see the implementation section below.
- `Adobe Desktop Service.exe` is not targeted by v4.2.2's CC pattern set at all.

## Public-source check (as of 2026-12-14)

- `TheMythologist/GenP`: latest release `v4.2.1-hotfix` (2026-07-26).
- `etherized/GenP`: latest Lemmy v4.2.1 (2026-07-28).
- `CodeFloe/RegardlessSomewhere/GenP`: latest release `v4.2.2` (tag
  `v4.2.2-codefloe.11`), source/config archived locally. README/RELEASE-NOTES
  do not mention 6.11.1 support.
- `IbrahimParkar30/GenP`: release v4.2.2 (same source/config hash).
- `CodeFloe/RegardlessSomewhere/GenP-Revised` v1.0.1: C# rewrite; its profile
  catalog contains CC 6.11.0 profiles ("AppsPanelBL 6.11.0.479", "HDpim
  6.11.0.478", "ContainerBL 6.11.0.483") but no 6.11.1 ones. The JSON profiles
  are saved in `analysis/_downloads/genp_revised_profiles/`. The source zip
  download hit HTTP 429 and was not saved; the repo can be fetched later.
- Chinese forum threads reference GenP 4.2.3 / 4.2.3R and GenP-Revised 1.0.1;
  the forum was unreachable from this environment, so no newer signature set
  was obtained. Treat any third-party binary as needing independent verification.
- The official GenP wiki (`wiki.dbzer0.com/genp-guides/guide/`, updated
  2026-10-10) still lists **GenP v4.2.1 with Config v4.2.1** as the current
  release. Its compatibility list, updated 2026-12-13, lists Creative Cloud
  **6.11.1.1.9** as working with that release. GenP 4.2.1's config uses the
  generic `Acc2`/`Acc3` patterns, which is what the 6.11.1 fallback in this
  build applies.
- A fresh GitHub repository search on 2026-12-14 found no newer GenP 4.2.3
  source (the CodeFloe repositories returned 404 in this session; their 4.2.2
  archives remain under `analysis/reference/`). No newer signature set was
  obtained.
- `qweweqwq/adobe-patch-audit` is a Python config-audit tool that fetches GenP
  configs; its config sources also resolved to older v3/v4 configs. It was not a
  source of new signatures.

## 6.11.1 support implemented in the v4.2.2-UI build (2026-12-14)

- `[Patches]` now has `Acc2` and `Acc3` (exact v4.2.1 generic definitions;
  the v4.2.2 community config had replaced them with 6.11.0-specific names).
- `[CustomPatterns]` has four version-specific keys:

  | Key | Value |
  |---|---|
  | `appspanelbl.dll\|4.9.0.515` | `"Acc2"` |
  | `containerbl.dll\|4.9.0.515` | `"Acc3"` |
  | `hdpim.dll\|4.9.0.515` | `"Acc3"` |
  | `hdpim.dll\|4.3.0.256` | `"Acc3"` |

- `_CC6111PatternKey()` in `work/GenP-v4.2.2-UI/includes/patch-profiles.au3` selects
  the version-specific key for `AppsPanelBL.dll`, `ContainerBL.dll` and both
  `HDPIM.dll` variants when `FileGetVersion()` matches. Both the normal
  pattern path (`ExecuteSearchPatterns`) and the large-file path
  (`_PatchLargeFileWithPatterns`) use the override. 6.11.0 files keep the
  v4.2.2 specific pattern list.
- `_CreativeCloudNativeProfile()` now returns build-specific original and
  patched SHA-256 profiles for 6.11.1 files. The existing block/status/output
  verification functions use those profiles, so the 6.11.1 originals are
  accepted and patched outputs are verified.
- Counts updated: CustomPatterns 82 -> 86, Patches 239 -> 241. TargetFiles 84,
  ExactBuilds 11 and the other sections are unchanged.

Hash profiles derived by applying the patterns exactly like the GenP engine:

| File | Version | Original SHA-256 | Patched SHA-256 |
|---|---|---|---|
| `AppsPanelBL.dll` | 4.9.0.515 | `E509AFCEC295E12D2720D6EFF90D07E01718BD276C8FD8D12B9B001C1AD4BF26` | `24CE95302EFCB387C668ECAF97A2054A51E1510A5161F7AD76F7381D203E0ADE` |
| `ContainerBL.dll` | 4.9.0.515 | `64453903D35884A4973BEFCCC7F7A1EF4261489CEAEF29E66F54637AF8796015` | `14D36B9C803782D36FFF8ED1790D6649ABD562ED43107AA4FE5B52F748F57D8D` |
| `HDPIM.dll` (HDCore) | 4.3.0.256 | `5725BE2A849EB715C14901B8141E05612B6BC9841C029F499A95EFACCB143ED0` | `DCF12C992AE5F4D04964ED07E1A9DAA799EAE73C07312534736FC5BDC55260DB` |
| `HDPIM.dll` (HDBox) | 4.9.0.515 | `0026DFCD26FCB45DD9E6B4C44AF1480292002F48DFE1FB5ACC1FAE730ECCADA1` | `B7D9CE5158115F559E1D580A1911F3304EFB6F37CC603493CC194292FA3CE36B` |

Verification: `python analysis/verify_cc6111.py` (RESULT: PASS) checks the
keys, the 8 / 1 / 1 / 1 hit counts, the patched hashes present in the source,
and that the 6.11.0 specific patterns and profiles still match. Output is in
`docs/evidence/cc6111-verification-2026-12-14.txt`; raw hash output is in
`docs/evidence/cc6111-generic-patch-hashes-2026-12-14.txt`.

`AccAds` was not added for 6.11.1 because it has no match in the 6.11.1 ADS
binary. `Acc1` also has no 6.11.1 match. The fallback is based on the official
GenP compatibility list; no Creative Cloud 6.11.1 shell was available to test
the patched binaries live.

Do not silently overwrite root `config.ini` or `patch_states.ini`; the operator's
current CC 6.11.0.479 setup and original 4.2.1 EXE must remain usable.

## After Effects 27.0.1.10 support-file profiles (v4.2.2.4)

Earlier builds patched `AfterFXLib.dll` (27.0.1.10) via the ExactBuilds entry
and intentionally left five support files unchanged because they were reported
as an unverified newer build. v4.2.2.4 adds verified exact-build profiles for all
five:

| File | Original SHA-256 | Patched SHA-256 | Notes |
|---|---|---|---|
| `dvaappsupport.dll` | `8B51632D9A026F9F155B9C1BE6C25DA7414122AA57585CAC71BE4C65A86AE0B3` | `97F0EE95FF3EE9399AC33641D19700709C72366C3D80BAE310875C76295C4F2B` | 1 hit (TeamProjectEnabler2) |
| `SweetPeaSupport.dll` | `14F1B347CCF4E92D994BE583B489C29291372B9B3D97AC4949F7CD27E513D0EB` | `4E2BE4B4AECD53E972BF7F81E9306711752BD9E38C73A4DECABC61ECFDC79DD9` | 10 writes across HevcMpegEnabler3/4/5 |
| `RuntimeInstaller.dll` (packed) | `9E6711DE32FCFDBEBBD529C5D8A2C38E9656314079526611AD7FEF41A70D8FDC` | - | UPX-packed input; auto-unpacked before patching |
| `RuntimeInstaller.dll` (unpacked) | `F08516087A4DFABF291D185A27DDF20455E9E04BCE61C0EEE8BE6AECF71A69F8` | `28768D11C0BA1C3C3823230EDD99A75093648EDA162A6BAC8F60E3081D132565` | HevcMpegEnabler3 hits twice; other listed patterns 0 hits |
| `5.js` (UXP `com.adobe.ccx.start`) | `16CB952ACDA85C45CD42530AAD19CB4D5448297B759496D8746EA5AE23DDBC98` | `B02E0EF5E27FB5CC53F1F5093F4B78DECD213429CDCE1540ED5EDB2ABFE6D7FB` | Built-in UXP string/regex handler; no version resource |
| `desktop.js` (UXP `com.adobe.ccx.start`) | `E12CB33CA74086EFA94D5F5C870DD7AF2F51209FAD85E4600EE1E8A200DBE503` | `3026F93152DBAD571300E3CE36EAAD440B65919F55178ABA88EECEAF506EEA99` | Built-in UXP string/regex handler; no version resource |

Source support added with the profiles:

- `_UpdatedBuildProfile()` returns four fields (`key`, unpacked original,
  patched output, packed pre-unpack original). ExactBuilds entries may carry
  either two hashes (`original|patched`) or three
  (`packed-original|patched|unpacked-original`, used for `RuntimeInstaller.dll`).
- `_ExactBuildVersionToken()` derives `27.0.1.10` for non-versioned
  `5.js`/`desktop.js` from the sibling `AfterFXLib.dll`, so their keys are
  `5.js|27.0.1.10` and `desktop.js|27.0.1.10`.
- `_UpdatedBuildBlockReason()`/`_UpdatedBuildStatus()` accept the packed
  pre-unpack hash as an unpatched state and still require the unpacked
  original as `.bak`.
- `_PatchAdobeUXPComponent()` now rejects UXP output whose SHA-256 differs
  from the exact-build patched hash before writing.
- The JS CustomPatterns values use the `@uxp` sentinel. It only satisfies the
  non-empty-pattern gate; the UXP handler performs the transform from its
  built-in rules. `analysis/verify_source_config.py` skips `@...` names.

Verification (copies only; C:\Program Files was never modified):

- `work/profile-research/verify_ae2701_profiles.py`: 121/121 checks passed;
  independent replication of the AutoIt discovery/writer semantics and the
  UXP transform sequence.
- Integrated AutoIt harness against the modified production source:
  28/28 assertions passed. It confirmed all five profiles are recognized by
  `_UpdatedBuildProfile`, the startup block is empty for all five, the host
  files resolve as `Unpatched`, the DLLs and UXP scripts patch to the derived
  hashes with the originals in `.bak`, RuntimeInstaller is accepted packed,
  auto-unpacked and patched with the unpacked original in `.bak`, and a
  tampered UXP input/output is rejected.
- Evidence: `work/profile-research/outputs/` and
  `work/profile-research/ae2701-support-profiles.md`.

## After Effects 27.0.1.10 Genuine-alert popup fix (post-v4.2.2.11 source)

The Genuine alert is created by AE's own Eagle/DVAPHL popup delegate in
`jpeg_wrapper.dll`, not by CCX Start or by an Adobe Genuine Service process.
Clearing `EBWebView` or disabling `com.adobe.ccx.start` did not stop it.
Disabling the DVAPHL popup scheduler at `jpeg_wrapper.dll` RVA `0x5a6630`
(file offset `0x5a5a30`) with a one-byte `ret` prevents the alert window from
being created. The separate DVAPHL consent delegate and the existing license
patches are unchanged.

| File | Version | Original SHA-256 | Patched SHA-256 | Change |
|---|---|---|---|---|
| `jpeg_wrapper.dll` | 27.0.1.10 | `EBF18435BB660807055C361F1D3D5F5465C07F6C0C90A6B4DCD801C9B32CFDDA` | `C38AA954910665C5D6ED8C5A16D490525B6D608200250C7364CF48A008F7C009` | RVA `0x5a6630`: `48 89 4C 24 08 48 83 EC 38 FF 15 21` to `C3 89 4C 24 08 48 83 EC 38 FF 15 21` |

The 12-byte pattern is unique in the verified binary. The profile is gated by
the exact original and patched hashes and adds `jpeg_wrapper.dll` for
`Adobe After Effects 2027\Support Files\jpeg_wrapper.dll` to TargetFiles.
An isolated lab run showed no alert for 900.8 seconds, and an ExtendScript
created, edited, saved and rendered a project on the patched binary. A rebuilt
`GenP-clitest.exe` applied the patch to an isolated harness copy and wrote the
verified original as the `.bak`. The installed DLL now has the same patched
hash and the original `.bak`. A live installed AE process ran 972.8 seconds
(16 min 12.8 s) without a guard: the patched DLL was loaded, the main window
remained visible and enabled, no `DesktopApp` alert window appeared, and no
WebView2 process was created. See
[the evidence record](evidence/ae27-genuine-popup-scheduler-fix-2026-12-19.md)
and [VERIFICATION.md section 30](VERIFICATION.md#30-ae-27-genuine-alert-popup-scheduler-fix-2026-12-19-post-v42211-source).

## Real Creative Cloud 6.11.1.1.9 support (v4.2.2.4)

The real package was downloaded from Adobe's StandaloneBuilds/ESD path on
2026-12-15:

```
https://ccmdls.adobe.com/AdobeProducts/StandaloneBuilds/ACCC/ESD/6.11.1/1.9/win64/ACCCx6_11_1_1_9.zip
```

HTTP 200, 325,938,146 bytes, SHA-256
`48AB4F7B906FB5367E78055BAADFAFEBAD3F39E20894E57227F9FAC3895D164F`,
entries dated 2026-12-08, `ApplicationInfo.xml` version `6.11.1.1.9`. Its
components are not all `6.11.1.x`: AppsPanelBL and the 32-bit Creative Cloud
executable are `6.11.0.479`, while ContainerBL, HDPIM, Adobe Desktop Service
and Adobe Update Helper are `6.11.1.6` (Creative Cloud x64 is `6.11.1.8`).

v4.2.2.3 only had profiles for the legacy 4.9.0.515/4.3.0.256 package, so a
real 6.11.1.1.9 scan mapped ContainerBL/HDPIM 6.11.1.6 to the 6.11.0 profiles
and blocked them by SHA-256. v4.2.2.4 adds:

| File | Version | Original SHA-256 | Patched SHA-256 | Pattern list / hits |
|---|---|---|---|---|
| `AppsPanelBL.dll` | 6.11.0.479 | `4C1158F488EF264D37311C18C1A99AB3C006507A58E42AA616B8EEC59AF23178` | `6924F19E5C9EBEA3CC0851D53AE518D3B61CA244D76503ADD83AB5004BF26473` | existing 6.11.0 profile, 10 hits |
| `ContainerBL.dll` | 6.11.1.6 | `4B3199CE0FC4E765EF84E546A6A4D7C4190282C8D94A6C742FD8A862C75C1E2A` | `82F69E58BDF0F5E72BC83096072016CCFF3D3C7EE22B7CA437B6C1D409477289` | generic `containerbl.dll` list, 2 hits |
| `HDPIM.dll` | 6.11.1.6 | `FE782426C5D675513933E249A63CE9103F864A0A7FF424005BF7522A2BE9544C` | `1B65AB2C7E8F98C8A08559F0FC546BADE84E454C79179F83047654C435994F00` | generic `hdpim.dll` list, 3 hits |

The 6.11.1.6 profiles are in `_CreativeCloudNativeProfile()`. The real HDPIM
pattern list gets three hits: `Acc3HDPIM`, `PimCore1`, and `PimOSRange611`.
`analysis/verify_cc6111.py` checks the source hashes and, when
`work/cc6111-live/esd6111-binaries/` is present, recomputes the
original/patched hashes from the real binaries: **PASS**. The 4.9.0.515 /
4.3.0.256 legacy fallback remains available and is now labelled as legacy.

Follow-up for issue #6 (unreleased): HDPIM.dll 6.11.1.6 was still rejected by
the separate OS-override gate in `_CCOSNativeBuildSupported`, which compared
against the older 6.11.0 hash. That skipped `PimOSRange611`, produced an
incomplete patch, and made verification restore the original. The gate now
compares the original backup/live hash with the same
`_CreativeCloudNativeProfile` used by verification. The real 6.11.1.6 HDPIM
fixture patches to `1B65AB2C7E8F98C8A08559F0FC546BADE84E454C79179F83047654C435994F00`
with the verified original backup.

Adobe Desktop Service 6.11.1.6 is not in the v4.2.2 target set; it is not
profiled here. The live 6.11.1.1.9 install/patch/launch test is **BLOCKED**:
Adobe's installer requires an Adobe sign-in and no credential-free/offline
silent path was found, so no live 6.11.1.1.9 shell was installed. Binary-level
profile/pattern verification passed; details and evidence are in
`docs/VERIFICATION.md` section 14 and
`docs/evidence/v4.2.2.4-cc6111-live.md`.

## Open risks

- Adobe may change the CC component layout again; version detection/signature
  coverage will need maintenance.
- The real 6.11.1.1.9 package is verified by pattern matches and SHA-256
  profiles, but a live install/patch/launch could not be completed because
  Adobe's installer requires a sign-in. The legacy 4.9.0.515 fallback is
  binary-verified only. The hash guard blocks unknown or future builds safely.
- The 2027 app profiles are from the 4.2.2 update set; no live 2027 app patch
  test was performed in this session.
- No full end-to-end test of patched CC was possible without an installed
  Creative Cloud environment; AE was tested end to end.
