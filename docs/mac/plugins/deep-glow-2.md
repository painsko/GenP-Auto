# Deep Glow 2 1.1.0 on macOS (arm64 live, x86_64 static): install, patch and test

Status: 2027-01-02. Installed from the official public trial archive into the
user-level MediaCore folder, patched with the engine without admin, and
live-tested in After Effects 2027 27.0.1.10 (arm64). The effect renders
without a watermark or crash. The x86_64 slice has byte patterns and a static
signature check only (no Intel hardware available).

## 1. Package and install location

| Item | Value |
|---|---|
| Official trial URL | `https://plugineverything.com/s/Deep-Glow-2-v110-ma3g.zip` (redirects to `static1.squarespace.com`) |
| Archive | `Deep-Glow-2-v110.zip`, 3,695,450 bytes, SHA-256 `6f1db78188757e4b42839af4dfb42b7af3e958fd703ba9d0573437cf2b1cd8a4` |
| Payload | `Plugin/macOS/DeepGlow2.plugin` (universal x86_64 + arm64) |
| Install path | `/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/DeepGlow2.plugin`; the user-level equivalent works without admin |
| Bundle | `com.adobe.AfterEffects.DeepGlow2`, version 1.1.0, vendor Team `7N99B834QN`, notarized |
| Original binary | 4,624,320 bytes, SHA-256 `1660e394a00537f8edc1ba7c29c7036f7b794484e56ab6c09c9e915d377bcf72` |

The current 1.1.3 aescripts trial endpoint returns HTTP 403 Cloudflare
challenge, so the official Plugin Everything 1.1.0 trial zip is pinned. The
bundle contains a nested universal `libIrisBlurSDK.dylib` with no licence or
trial strings.

## 2. Licence model

The binary embeds `AESCRIPTSLICLIB 4.1.3`. `is_licensed()` reads
`licenseData+0x144` (byte) and `licenseData+0x148` (int; licensed when the
byte is non-zero and the int is not 1). `QueryDynamicFlags` and one
`EffectMain` setup block set `out_flags` bit `0x100000` when not licensed;
`SmartRender` calls `DoWatermark` only when `is_licensed()` is false. The
profile forces `is_licensed` true and clears the flag in both setup paths.

## 3. Patch set (6 patterns, all unique once in the original universal binary)

| Pattern | Slice | Offset | Search | Replace |
|---|---|---|---|---|
| `DeepGlow2IsLicensedArm64` | arm64 | `0x1cb60` (fat `0x260b60`) | `68 0D 00 D0 08 A1 08 91 09 01 40 39 3F 01 00 71 08 05 40 B9 04 19 41 7A E0 07 9F 1A C0 03 5F D6` | `20 00 80 52 C0 03 5F D6 1F 20 03 D5 1F 20 03 D5 1F 20 03 D5 1F 20 03 D5 1F 20 03 D5 1F 20 03 D5` |
| `DeepGlow2DynamicFlagsArm64` | arm64 | `0x1d5b4` (fat `0x2615b4`) | `E9 13 89 1A 08 01 09 2A 28 90 01 B9 00 00 80 52` | `E9 03 1F 2A 08 01 09 2A 28 90 01 B9 00 00 80 52` |
| `DeepGlow2SetupFlagsArm64` | arm64 | `0x1d950` (fat `0x261950`) | `E9 13 89 1A 28 01 08 2A 68 92 01 B9 AE FF FF 17` | `E9 03 1F 2A 28 01 08 2A 68 92 01 B9 AE FF FF 17` |
| `DeepGlow2IsLicensedX86_64` | x86_64 | `0x1d94a` (fat `0x2194a`) | `55 48 89 E5 80 3D 17 79 1C 00 00 0F 95 C0 83 3D` | `B8 01 00 00 00 C3 90 90 90 90 90 90 90 90 90 90` |
| `DeepGlow2DynamicFlagsX86_64` | x86_64 | `0x1e408` (fat `0x22408`) | `C1 E0 14 09 D0 89 86 90 01 00 00 31 C0 5D C3` | `31 C0 90 09 D0 89 86 90 01 00 00 31 C0 5D C3` |
| `DeepGlow2SetupFlagsX86_64` | x86_64 | `0x1e738` (fat `0x22738`) | `0F B6 C1 C1 E0 14 09 D0 89 86 90 01 00 00 E9 D3` | `0F B6 C1 31 C0 90 09 D0 89 86 90 01 00 00 E9 D3` |

Profile: `mac/profiles/macos/deep-glow-2.ini`.

## 4. Validation

- Copy validation: all 6 searches had 1 hit in the original fat file and 0
  hits after patching; all replacements had 1 hit. `codesign --verify
  --deep --strict` passes on the patched bundle; identifier
  `com.adobe.AfterEffects.DeepGlow2` retained.
- arm64 runtime harness: patched `is_licensed=1 qdf_rc=0
  out_flags=0x00000001` (input `0x00100001`, bit `0x100000` cleared);
  original `is_licensed=0 qdf_rc=0 out_flags=0x00100001`.
- Live install without admin: copied the original bundle to
  `~/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/DeepGlow2.plugin`,
  ran `GENP_PLUGINS_ROOT=$HOME genp-engine -ui-plugins-install deep-glow-2`:
  `Patched 1 file(s)`, patch state `Patched` (1/1). Final binary SHA-256
  `4d5ee242124d526d13d7612903e31eaacde9c1d6e3e50837ceb01ae7c923021a`,
  `codesign --verify --deep --strict` valid, identifier retained, flags
  `0x10002(adhoc,runtime)`. Original vendor backup
  `DeepGlow2.plugin.genp-backup/Contents/MacOS/DeepGlow2.bak` is the
  untouched `1660e394...`; `_CodeSignature` is backed up beside it.
- Live AE 2027 arm64: fresh launch listed 1261 effects including
  `PEDG2|Deep Glow 2|Plugin Everything` (160 properties). Applied to a 640x360
  solid RGB (0.2,0.4,0.8), rendered one frame H.264 without dialogs or crash.
  The decoded frame shows an active glow with 91 colours, no watermark text
  and no pure-red pixels; the frame image was inspected manually. The patched
  plugin remains installed in the user-level MediaCore folder.
- Engine fixture test: `plugins_cli.rs` patches a two-slice DeepGlow bundle
  fixture with all 6 patterns, keeps the backup untouched, re-signs, restores
  binary and `_CodeSignature` byte-exactly and removes the backup directory.
- x86_64 is validated statically only; no Rosetta/Intel runtime available.

## 5. Remaining limits

- Live restore of the user-level install was not executed; restore is covered
  by the engine fixture test.
- The vendor installer was not run; only the extracted bundle was copied.
- Restored-state AE load without the patch was not tested.
