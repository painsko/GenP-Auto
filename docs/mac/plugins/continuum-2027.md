# Boris FX Continuum 2027 Adobe on macOS (arm64): licence patch research

Status: patterns derived and verified on copies (binary level + strict
codesign); **not live-tested in After Effects**. Nothing was installed or
modified under `/Library` or `/Applications`.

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

No Continuum files are installed on this Mac yet. Installing the pkg writes to
`/Library` as root and needs admin approval; this task only used the payload
copies in `/tmp/continuum-work`.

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

## Patch set (same-length arm64 stubs)

Replace the first 8 bytes of the function with `mov w0,#1; ret`
(`20 00 80 52 C0 03 5F D6`); the remaining pattern bytes stay unchanged.

| Pattern | Target | arm64 / fat offset | Search (16-byte multiples) | Replace |
|---|---|---|---|---|
| `Continuum2027CommonHasLicense` | `BCC Common 64 AE.dylib` | `0x65b8` / `0xe425b8` | `FA 67 BB A9 F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 09 28 82 52` (28 bytes, 1 hit in fat) | `20 00 80 52 C0 03 5F D6 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 09 28 82 52` |
| `Continuum2027PlusHasLicense` | `BCCPlus` | `0xb93440` / `0x3b5f440` | `FC 6F BB A9 F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 FF 43 0C D1 F6 03 04 AA` (32 bytes, 1 hit in fat) | `20 00 80 52 C0 03 5F D6 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9 FD 03 01 91 FF 43 0C D1 F6 03 04 AA` |

Shorter versions are not unique: 16 bytes match 267 functions in the Common
dylib (shared prologue pattern), 28 bytes match 2 functions in BCCPlus; the
28/32-byte versions above match exactly 1 in the full universal files. The
patterns only hit the arm64 slice; the x86_64 slices keep the original code.

Hashes (universal files):

| File | Original SHA-256 | Patched before re-sign | Patched after ad-hoc re-sign |
|---|---|---|---|
| `BCC Common 64 AE.dylib` | `1297d3ad773cd9ef9c2fdd3c145c01bb5ea409ae11d83f9ec84ef7c52bbbe792` | `36be5a52d1b525303353e4034ade326c23020f102a22273f281ace377fa575ff` | `b02b4dd376992b98be7bfe5706e5e01e5ed2f656eb2d984a53be733e5cb7a047` |
| `BCCPlus` | `b40e11385d10cd5beee2647a35c7557187881894bd2411aa8d4bd085a8b4adb8` | `3f7e9717c8dbabe3e764c21461126e6fbeed21c992ed525905434a599db15726` | `59e5a60b79d84c46edbf6f9d3b22fd9e906a8b25fbf44b123ce012e36184fe1b` |

## Verification performed (copies only)

1. Patched copies under `/tmp/continuum-work/test` with an exact pattern
   replace (1 hit each; offsets `0xe425b8` and `0x3b5f440`).
2. Re-signed copies:
   - `codesign --force --sign - --timestamp=none --preserve-metadata=flags`
     on the dylib copy -> `codesign --verify --strict` OK ("valid on disk",
     "satisfies its Designated Requirement").
   - `codesign --force --deep --sign - --timestamp=none --preserve-metadata=flags`
     on a copied `BCCPlus.bundle` -> `codesign --verify --deep --strict` OK.
   - Both files still report `x86_64 arm64` (`lipo -archs`).
3. Not tested: loading the patched plugins in After Effects and rendering an
   effect (would need the real install into `/Library`, admin rights, stopped
   AE). The Windows patch at the same semantic point was verified live in AE
   (blue frame instead of red-X watermark, `Licensed render 8BitLib`); the Mac
   result is expected to match but is unconfirmed at runtime.

## Limits and next steps

- `genp-engine` profiles currently target files inside a `.app` bundle
  (`mac/rust/crates/genp-cli/src/engine.rs`). Continuum installs into
  `/Library/Application Support/...`, so `mac/profiles/macos/continuum-2027.ini`
  is a pattern record only and cannot be applied by the current engine. A
  non-bundle target stage (absolute target paths or a plugin profile mode) is
  needed before the engine can patch Continuum.
- The real patch needs root (`/Library` is root-owned), a `.bak` backup of
  both files, re-signing after patching (ad-hoc, as above) and a fresh AE
  launch with a BCC test effect (for example BCC Blur) plus a BCC+ effect to
  check the watermark is gone.
- Saving the original payload files before patching is required for restore;
  the installer pkg can restore them by reinstall.
- x86_64 slices are not patched; Intel Macs are unsupported by this pattern.
