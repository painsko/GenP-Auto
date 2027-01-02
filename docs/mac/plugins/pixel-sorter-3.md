# Pixel Sorter 3 3.1.0 on macOS (arm64 live, x86_64 static): install, patch and test

Status: 2027-01-02. Installed from the public GitHub release archive, patched
with the engine without admin, and live-tested in After Effects 2027
27.0.1.10 (arm64). A 1280x720 render is watermark-free and does not crash.
The x86_64 slice has a byte pattern and a static signature check only (no
Intel hardware available).

## 1. Package and install location

| Item | Value |
|---|---|
| Release page | `https://github.com/PixelSorterStudio/Releases/releases/tag/PixelSorter3_v3.1.0` |
| Asset | `PixelSorter3_v3.1.0.zip`, 4,283,702 bytes, SHA-256 `dd6c7523facd0a1a77beec12bb42d4923bb7d9b347fcdc2452240704253c45b6` |
| Payload | `Mac/PixelSorter3.plugin` (universal x86_64 + arm64), PDF, Windows `.aex` |
| Install path | `/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/PixelSorter3.plugin` |
| Bundle | `com.pss.AEPixelSorter3`, version 3.1.0, vendor Team `9TJ9D565BJ`, notarized |
| Original binary | 6,678,336 bytes, SHA-256 `6e1d44e91e86155ab88c2a3e3dcfd75d0659694c77a91ff5c94fa9c383fa5f00` |

There is no installer: copy `PixelSorter3.plugin` to MediaCore. After Effects
also loads the same bundle from the user-level folder
`~/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore` without
admin; that path was used for the unprivileged live tests.

## 2. Licence model and vendor crash fix

The plugin uses the embedded `psslic` library (`psslic::verify_license`) and
the legacy aescripts library. `verify_license` returns a bool and writes the
licensed byte at `config+0x110`. The trial flag clamps output to 960x540 and
draws a red cross overlay.

The pristine v3.1.0 binary also has a vendor bug on arm64:
`pixel_sorter::utils::Info::~Info()` frees offsets `0x40`, `0x18` and `0x0`
as heap pointers, but the real layout stores scaled width/height at
`0x40/0x48` and input width/height at `0x18/0x1c`. The first live test with
only the licence patch crashed in AE during render at `UniversalRender+7532`
with `pointer being freed was not allocated`; the pristine binary reproduces
the same crash. The profile therefore also skips the three invalid inline
frees in the render path, the standalone arm64 destructor and the x86_64
destructor.

## 3. Patch set (8 patterns, all unique once in the original universal binary)

| Pattern | Slice | Offset | Search | Replace |
|---|---|---|---|---|
| `PixelSorter3TrialBypassArm64` | arm64 | `0x4e164` (fat `0x3c6164`) | `FF 83 06 D1 FC 6F 17 A9 F4 4F 18 A9 FD 7B 19 A9` | `28 00 80 52 08 40 04 39 20 00 80 52 C0 03 5F D6` |
| `PixelSorter3TrialBypassX86_64` | x86_64 | `0x5669e` (fat `0x5a69e`) | `55 48 89 E5 41 56 53 48 81 EC 70 01 00 00 48 89` | `B8 01 00 00 00 C6 87 10 01 00 00 01 C3 90 90 90` |
| `PixelSorter3CrashSkipA` | arm64 | `0x96d4` (fat `0x3c96d4`) | `E0 5B 49 F9 60 00 00 B4 E0 5F 09 F9 2E 92 06 94` | `E0 5B 49 F9 03 00 00 14 E0 5F 09 F9 2E 92 06 94` |
| `PixelSorter3CrashSkipB` | arm64 | `0x96e4` | `E0 47 49 F9 60 00 00 B4 E0 4B 09 F9 2A 92 06 94` | `E0 47 49 F9 03 00 00 14 E0 4B 09 F9 2A 92 06 94` |
| `PixelSorter3CrashSkipC` | arm64 | `0x96f4` | `E0 3B 49 F9 60 00 00 B4 E0 3F 09 F9 26 92 06 94` | `E0 3B 49 F9 03 00 00 14 E0 3F 09 F9 26 92 06 94` |
| `PixelSorter3CrashSkipD` | arm64 | `0x10470` | `60 22 40 F9 60 00 00 B4 60 26 00 F9 C6 76 06 94` | `0C 00 00 14 60 00 00 B4 60 26 00 F9 C6 76 06 94` |
| `PixelSorter3CrashSkipE` | arm64 | `0x104b8` | `60 22 40 F9 E0 FD FF B5 F0 FF FF 17 FC 6F BE A9` | `FA FF FF 17 E0 FD FF B5 F0 FF FF 17 FC 6F BE A9` |
| `PixelSorter3CrashSkipX86_64` | x86_64 | `0x1028e` | `48 8B 7B 40 48 85 FF 74 09 48 89 7B 48 E8 E0 7A` | `E9 36 00 00 00 85 FF 74 09 48 89 7B 48 E8 E0 7A` |

The arm64 licence stub keeps the config pointer in `x0` (`w8` holds the value
before `strb`). The destructor skip jumps over the three invalid frees and
keeps the real string free. Profile: `mac/profiles/macos/pixel-sorter-3.ini`.

## 4. Validation

- Copy validation: 8 searches had 0 hits after patching and 8 replacements
  had 1 hit. Ad-hoc re-sign with `--identifier com.pss.AEPixelSorter3`,
  `codesign --verify --deep --strict` passes, `lipo -archs` = `x86_64 arm64`.
- arm64 sandbox harness: `verify_license ret=1 byte110=1 byte10f=0 byte111=0`.
- Live AE 2027 arm64, final patched copy at the normal `/Library` install
  path (binary SHA-256 `ef7317522f8a0026d3397c3268ed589d891383c1772d03efb53b509330ecae94`,
  strict verify valid): effect `GG PixelSorter3`, display `Pixel Sorter 3 `,
  category `Pixel Sorter Studio`, 49 properties. A 1280x720 solid RGB
  (0.2,0.4,0.8) rendered one frame; output is 1280x720, 921,600 pixels, one
  colour RGB (50,102,204), 0 red pixels. No red cross, no 960x540 clamp, no
  watermark, no crash.
- Earlier unprivileged harness run on a user-level copy also rendered a
  1280x720 gradient with 225 colours and 0 pure-red pixels, confirming the
  effect is active.
- The external backup `PixelSorter3.plugin.genp-backup/Contents/MacOS/PixelSorter3.bak`
  is the untouched vendor original `6e1d44e9...`; `Contents/_CodeSignature`
  is backed up beside it.
- Engine fixture test: `plugins_cli.rs` patches the two-slice `.plugin`
  fixture, keeps the backup byte-identical, re-signs the bundle, restores
  binary and `_CodeSignature` byte-exactly and removes the backup directory.
- x86_64 is validated statically only; no Rosetta/Intel runtime available.

## 5. Remaining limits

- The live `/Library` copy was patched as the current user because the bundle
  directory is user-owned; its backup directory is root-owned. A live restore
  would need admin to remove that backup directory, so restore is verified by
  the fixture test only.
- The vendor log directory `~/Library/Application Support/Pixel Sorter Studio`
  was created by the AE test runs and left in place.
- Vendor installer and registration dialog were not run; the patch sets
  `verify_license` true and `config+0x110=1` directly.
