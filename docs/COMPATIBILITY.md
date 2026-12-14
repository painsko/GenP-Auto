# Creative Cloud compatibility research

Last updated: 2026-12-14.

## Short version

| CC build | Status in this workspace |
|---|---|
| Creative Cloud Desktop 6.11.0.478.6 / 6.11.0.479 (components 6.11.0.x) | v4.2.2 signature set verified against the official package; applicable patterns match `AppsPanelBL.dll`, `ContainerBL.dll`, `HDPIM.dll`. This is what the final build ships. |
| Creative Cloud Desktop 6.11.1 (components 4.9.0.515, HDCore HDPIM 4.3.0.256) | **Supported by this build.** Version-specific fallback uses the generic `Acc2`/`Acc3` sites from official GenP v4.2.1, with SHA-256 profiles for all four 6.11.1 binaries. Pattern/hash verification passed; no live CC 6.11.1 shell test was possible. |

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

Request headers used by the downloader (and by `analysis/cc_manifest_probe.py`):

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
- The bytes are substantially different; naive fixed-byte-run matching
  (`analysis/fuzzy_611_to_6111.py`) found no reliable 6.11.0 -> 6.11.1
  correspondence.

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

- `_CC6111PatternKey()` in `work/GenP-v4.2.2-UI/GenP-adobeApps.au3` selects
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

Hash profiles derived by applying the patterns exactly like the GenP engine
(from `analysis/cc6111_generic_patch.py`):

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

## Open risks

- Adobe may change the CC component layout again; version detection/signature
  coverage will need maintenance.
- 6.11.1 support is verified by pattern matches, SHA-256 profiles and the
  official compatibility list, but was not exercised in a live 6.11.1
  Creative Cloud shell. The hash guard blocks unknown or future builds safely.
- The 2027 app profiles are from the 4.2.2 update set; no live 2027 app patch
  test was performed in this session.
- No full end-to-end test of patched CC or apps was possible without an installed
  Creative Cloud environment.
