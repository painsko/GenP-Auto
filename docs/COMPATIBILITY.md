# Creative Cloud compatibility research

Last updated: 2026-12-14.

## Short version

| CC build | Status in this workspace |
|---|---|
| Creative Cloud Desktop 6.11.0.478.6 / 6.11.0.479 (components 6.11.0.x) | v4.2.2 signature set verified against the official package; applicable patterns match `AppsPanelBL.dll`, `ContainerBL.dll`, `HDPIM.dll`. This is what the final build ships. |
| Creative Cloud Desktop 6.11.1 (components 4.9.0.515, HDCore HDPIM 4.3.0.256) | **Not supported yet.** All v4.2.2 patterns for the relevant modules have zero matches. The operator wants this added in the next session. |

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

Config profile indicators (v4.2.2):

- 84 target files, 82 custom pattern sets, 239 patch entries, 11 exact-build
  profiles.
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
  the 6.11.1 ADS binary. These are **not** verified compatible patches and must
  not be treated as a 6.11.1 solution.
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
- `qweweqwq/adobe-patch-audit` is a Python config-audit tool that fetches GenP
  configs; its config sources also resolved to older v3/v4 configs. It was not a
  source of new signatures.

## Next session: adding 6.11.1 support

Suggested order:

1. Re-check public sources for a newer genuine signature set (especially GenP
   4.2.3+, Official/Revised community releases) before reverse-engineering.
2. If none, reverse-engineer the 4.9.0.515 modules. Useful starting assets:
   - extracted 6.11.0 and 6.11.1 binaries (paths above)
   - `analysis/verify_matrix.py` (extend its `configs` dict with a new config)
   - `analysis/verify_source_config.py`
   - AutoIt-Ripper for script extraction if a newer EXE appears
   - OVD decompiled source for download-specific context
3. Add new pattern names/entries to config:
   - `[Patches]` entries and `[CustomPatterns]` filename mappings.
   - Prefer patterns specific enough that they cannot hit older CC builds.
   - If new targets/paths are needed, update `[TargetFiles]`.
   - Update `$g_aExpectedCounts` counts in `GenP-v4.2.2.au3` (and any other
     hard-coded validation) whenever sections change.
   - Keep `config.ini` BOM-free.
4. Validate on the 6.11.1 extracted files using the verification scripts; then
   ideally test against a real CC 6.11.1 install in a controlled environment.
5. Update version/config/readme/checksums as appropriate and rebuild.

Do not silently overwrite root `config.ini` or `patch_states.ini`; the operator's
current CC 6.11.0.479 setup and original 4.2.1 EXE must remain usable.

## Open risks

- Adobe may change the CC component layout again; version detection/signature
  coverage will need maintenance.
- The current release still has the 4.2.2 model: an update to CC 6.11.1 will
  likely break the CC shell patches until signatures are added.
- The 2027 app profiles are from the 4.2.2 update set; no live 2027 app patch
  test was performed in this session.
- No full end-to-end test of patched CC or apps was possible without an installed
  Creative Cloud environment.
