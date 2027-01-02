# Boris FX Continuum 2027 Adobe on macOS (arm64 and x86_64): install, patch and live test

Status: 2027-01-02. Installed on the test Mac from the installer payload,
patched both dylibs with the engine, and live-tested in After Effects 2027
27.0.1.10 (arm64): classic BCC Blur (`BCC3Blur`) and BCC+ Blur (`BCC_BLUR`)
render without a watermark. **arm64 and x86_64**: both slices are patched;
x86_64 is verified on a copy only (no Intel hardware). Restore returns the
vendor-signed original bundle byte-exactly.

## Target

Windows reference (`work/GenP-v4.2.2-UI/Plugins/catalog.ini`,
`[Suite.continuum-2027]`, `[PatchOp.continuum_2027_license]`):
`Continuum_Common_AE.dll` `hasLicense` at `0x32CD80`
`48 89 5C 24 20 55` -> `B8 01 00 00 00 C3` (`mov eax,1; ret`), verified in AE
on Windows.

## Installer used (official macOS build)

| Item | Value |
|---|---|
| URL | `https://borisfxdownloads.com/borisfx/store/continuum-adobe/Continuum_2027_Adobe_20_0_2_macOS.dmg` |
| Size | 5,635,375,207 bytes |
| SHA-256 | `ee4d6899e4d646ce7e0cbbc5a58fc9d7d5c593aa7ef0302e45a8d6362e1e5c82` |
| Extracted | `pkgutil --expand-full` into `/tmp/continuum-work/pkg-expanded` (work dir, not in repo) |

Install locations (from `PackageInfo` `install-location`):

| File | Install path | Size | UUID |
|---|---|---|---|
| `BCC Common 64 AE.dylib` (payload of `bccAeBitDepthSupport64.pkg`) | `/Library/Application Support/BorisFX/Lib/BCCAE/BCC Common 64 AE.dylib` | 28,396,576 | universal x86_64 + arm64 |
| `BCCPlus` (payload of `bccAeAdobeCC7Filters.pkg`, `Continuum/BCCPlus.bundle`) | `/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/BorisFX/Continuum/BCCPlus.bundle/Contents/MacOS/BCCPlus` | 82,838,160 | universal x86_64 + arm64 |

At research time no Continuum files were installed on this Mac. The live
install from the installer payload was done on 2027-01-02 (see the next
section).

## Installed state (2027-01-02)

Installed by copying the expanded installer payload (vendor installer not run)
and replaying the package layout with a root script:

| Item | Installed path |
|---|---|
| App tools, Particle Illusion, presets, emitters, 3D models | `/Applications/BorisFX/Continuum 2027 Adobe` |
| Classic BCC engine libraries | `/Library/Application Support/BorisFX/Lib/BCCAE/` (`BCC Common 64 AE.dylib`, `BCC_AE_*_64.bundle`, shaders) |
| BCC+ plug-ins and engine | `/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/BorisFX/Continuum/` (184 `.plugin` BCC+ effects, 325 `.bundle` wrappers, `BCCPlus.bundle`) |
| Shared data | `/Library/Application Support/BorisFX/`, `/Users/Shared/.borisfxusagedata` = `0` |

`genp-engine -ui-plugins-list` reports Continuum installed, version 2027.0.2,
patch state `Patched` (2/2). The two targets are
`/Library/Application Support/BorisFX/Lib/BCCAE/BCC Common 64 AE.dylib` and
`/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/BorisFX/Continuum/BCCPlus.bundle/Contents/MacOS/BCCPlus`.

## Engine patch and live AE test (2027-01-02)

- `genp-engine -ui-plugins-patch continuum-2027` (elevated, both targets are
  root-owned under `/Library`) -> `Patched 2 file(s)`.
- Final patched files after both arm64 and x86_64 patterns, both ad-hoc
  signed with strict `codesign` valid:

| File | Original SHA-256 | Final patched SHA-256 | Identifier |
|---|---|---|---|
| `BCC Common 64 AE.dylib` | `1297d3ad773cd9ef9c2fdd3c145c01bb5ea409ae11d83f9ec84ef7c52bbbe792` | `31aa1143c4a0fc98a063d9f66071152944bb3347ab19b01dd26b7cf81dc8398b` | `BCC Common 64 AE` |
| `BCCPlus` (in `BCCPlus.bundle`) | `b40e11385d10cd5beee2647a35c7557187881894bd2411aa8d4bd085a8b4adb8` | `2c2a7f155ed93aa89f7c2c658910b13c788df85064d6de2a3eaf2fc1024ec0c6` | `com.borisfx.BCCPlus.ae` |

- Bundle backups: `BCCPlus` sits inside `BCCPlus.bundle`. The engine moves
  the freshly created `.bak` outside before re-signing into
  `BCCPlus.bundle.genp-backup/Contents/MacOS/BCCPlus.bak` and copies the
  original `Contents/_CodeSignature` to
  `BCCPlus.bundle.genp-backup/Contents/_CodeSignature`. The backup stays
  byte-identical to the vendor original (`b40e1138...`; CodeResources
  `38bf7d7d...`); no `.bak` remains inside the bundle. Re-sign seals only
  the live bundle files.
- Restore roundtrip (elevated): patch -> `Patched 2 file(s)`; restore ->
  `Restored 2 file(s)`. `BCC Common` returned to the vendor hash
  `1297d3ad...`; `BCCPlus` returned to the vendor binary `b40e1138...` and
  `CodeResources` `38bf7d7d...` byte-identical to the installer payload
  (`diff -rq` against payload = 0). Both strict verify valid with
  TeamIdentifier `4J29F3HUJB`; backup folder removed. Re-patch ->
  `Patched 2 file(s)` with the same final hashes `31aa1143...` /
  `2c2a7f15...`. Earlier hashes (`944cdc68...` / `9b452f56...` and the
  ad-hoc `BCCPlus` restore `bd8f05cd...`) are superseded.
- Live AE test in After Effects 2027 (27.0.1.10, arm64): a fresh launch
  listed 1259 effects in `app.effects`, including 184 BCC+ effects (matchName
  `BCC_*`) and classic BCC effects such as `BCC Blur (Obsolete)` (`BCC3Blur`,
  87 properties). The 325 `.bundle` entries in the Continuum MediaCore folder
  are skipped by the AE loader; the classic BCC effects come from the
  `BCC_AE_*` bundles in `Lib/BCCAE`, and the patched `BCCPlus.bundle`
  provides the BCC+ GPU filters.
- Script applied `BCC3Blur` (classic) and `BCC_BLUR` (`BCC+Blur`, 265
  properties) to separate 640x360 solids and rendered one frame each with the
  AE default H.264 template. Both decoded frames are 640x360, 230,400 pixels,
  all exactly RGB (50, 101, 202): one unique colour, no watermark, no licence
  dialog. `S_Glow` in the same final session gave RGB (86, 154, 238).
  Re-run after a fresh AE restart with the final on-disk files gave the same
  result.

## Where the licence check lives (arm64)

`BCC Common 64 AE.dylib` is the direct analogue of `Continuum_Common_AE.dll`.
It exports
`__Z20BCCContextLogManagerPKcS0_bS0_` (`BCCContextLogManager(char const*, char const*, bool, char const*)`)
at arm64 `0x65b8` (file offset `0x65b8` in the thin slice, fat file offset
`0xe425b8`; slice offset `0xe3c000`). The function contains the inlined
`hasLicense` logic and the strings `Did NOT find a license - watermarking [`,
`Found and checked out a valid license [`, `License grace period expired,
watermarking [`, `Unknown exception in hasLicense!`, `Exception in
hasLicense: `. It returns a bool in `w19`/`w0` (`mov w19,#0` at `0x6d34`, `mov w19,#1` at
`0x7170`, epilogue `mov x0,x19` at `0x7224` then `ret`).

Callers: `BCC_AE_8Bit_64.bundle`, `BCC_AE_16Bit_64.bundle` and
`BCC_AE_Float_64.bundle` link the dylib from
`/Library/Application Support/BorisFX/Lib/BCCAE/BCC Common 64 AE.dylib` and
import the symbol. In `BCC_AE_8Bit_64` (thin arm64) the import stub is at
`0x120cc8c`; the single call at `0x1191e88` returns the value straight to its
caller, and the caller at `0x1191cbc` tests it with `cbz w21, ...` before
setting a status flag. So the return value is used as a boolean licence
result.

`BCCPlus.bundle` (the BCC+ GPU filters) does **not** link the Common dylib. It
carries its own copy of the same licence logic: the arm64 function at
`0xb93440` (fat offset `0x3b5f440`; slice offset `0x2fcc000`) references the
same watermark/grace strings, returns `w24` 0/1 (`mov w24,#0` at `0xb93588`,
`mov w24,#1` at `0xb93998`) and has two callers (`0xb26b30`, `0xb484b4`).
Both files are the only Mach-O files in the installer payload that contain the
`Did NOT find a license - watermarking` string.

## Patch set (same-length arm64 and x86_64 stubs)

Replace the first 8 bytes of the function with `mov w0,#1; ret`
(`20 00 80 52 C0 03 5F D6`); the remaining pattern bytes stay unchanged.

| Pattern | Target | arm64 / fat offset | Search (16-byte multiples) | Replace |
|---|---|---|---|---|
| `Continuum2027CommonHasLicense` | `BCC Common 64 AE.dylib` | `0x65b8` / `0xe425b8` | `FA 67 BB A9 F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 09 28 82 52` (28 bytes, 1 hit in fat) | `20 00 80 52 C0 03 5F D6 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 09 28 82 52` |
| `Continuum2027PlusHasLicense` | `BCCPlus` | `0xb93440` / `0x3b5f440` | `FC 6F BB A9 F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 FF 43 0C D1 F6 03 04 AA` (32 bytes, 1 hit in fat) | `20 00 80 52 C0 03 5F D6 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 FF 43 0C D1 F6 03 04 AA` |

Shorter versions are not unique: 16 bytes match 267 functions in the Common
dylib (shared prologue pattern), 28 bytes match 2 functions in BCCPlus; the
28/32-byte versions above match exactly 1 in the full universal files.

### x86_64 patterns

Both x86_64 stubs replace the function entry with `mov eax,1; ret`
(`B8 01 00 00 00 C3`). Each search matches once in the x86_64 slice and once
in the whole fat file, with 0 hits in arm64:

| Pattern | Target | x86_64 slice offset | Search | Replace |
|---|---|---|---|---|
| `Continuum2027CommonHasLicenseX86_64` | `BCC Common 64 AE.dylib` | `0x4e90` | `55 48 89 E5 41 57 41 56 41 54 53 B8 50 11 00 00 E8 E7 4A A8 00 48 29 C4 48 8B 05 89 3D D0 00 48` | `B8 01 00 00 00 C3 41 56 41 54 53 B8 50 11 00 00 E8 E7 4A A8 00 48 29 C4 48 8B 05 89 3D D0 00 48` |
| `Continuum2027PlusHasLicenseX86_64` | `BCCPlus` | `0xcbf420` | `55 48 89 E5 41 57 41 56 41 55 41 54 53 48 81 EC 38 03 00 00 4D 89 C6 49 89 D7 49 89 F4 48 89 FB` | `B8 01 00 00 00 C3 41 56 41 55 41 54 53 48 81 EC 38 03 00 00 4D 89 C6 49 89 D7 49 89 F4 48 89 FB` |

x86_64 patterns were verified on copies only (1 hit before, 1 patched hit
after, 0 in arm64), not on Intel hardware.

Hashes (universal files, final after both slices):

| File | Original SHA-256 | Final patched SHA-256 |
|---|---|---|
| `BCC Common 64 AE.dylib` | `1297d3ad773cd9ef9c2fdd3c145c01bb5ea409ae11d83f9ec84ef7c52bbbe792` | `31aa1143c4a0fc98a063d9f66071152944bb3347ab19b01dd26b7cf81dc8398b` |
| `BCCPlus` | `b40e11385d10cd5beee2647a35c7557187881894bd2411aa8d4bd085a8b4adb8` | `2c2a7f155ed93aa89f7c2c658910b13c788df85064d6de2a3eaf2fc1024ec0c6` |

## Earlier copy verification (superseded by the live test above)

1. Patched copies under `/tmp/continuum-work/test` with an exact pattern
   replace (1 hit each; offsets `0xe425b8` and `0x3b5f440`).
2. Re-signed copies:
   - `codesign --force --sign - --timestamp=none --preserve-metadata=flags`
     on the dylib copy -> `codesign --verify --strict` OK ("valid on disk",
     "satisfies its Designated Requirement").
   - `codesign --force --deep --sign - --timestamp=none --preserve-metadata=flags`
     on a copied `BCCPlus.bundle` -> `codesign --verify --deep --strict` OK.
   - Both files still report `x86_64 arm64` (`lipo -archs`).
3. Copy-level test only; the live install, patch, restore roundtrip and AE
   renders are recorded above.

## Remaining limits

- The x86_64 slices are verified on copies and by static pattern hits only;
  no Intel hardware or Rosetta runtime was available.
- The vendor installer was not run; payload copy and replayed layout were
  verified in AE for the classic BCC and BCC+ render paths.
- Restored-state live AE load (unpatched watermark return) was not tested;
  restore was verified by live payload diff, original code patterns,
  strict codesign, TeamIdentifier and engine re-patch.
- Creating the `.bak` files requires root, as do patch and restore, because
  both targets live under `/Library`.
