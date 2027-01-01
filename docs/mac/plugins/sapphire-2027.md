# Boris FX Sapphire 2027 on macOS (arm64): crack research

Status: 2027-01-02. Binary-level patch derived and verified on a copy. **No
live AE render test** and **no install into `/Applications` or `/Library`**.

## 1. Installed state

Sapphire is NOT installed on this Mac. `find /Applications "/Library/Application
Support"` found no BorisFX/Sapphire directory and no `/Applications/BorisFX`.

Machines paths used by the official installer (from its `postinstall` script):

| Item | Installed path |
|---|---|
| Config dir (`DSTDIR`) | `/Applications/BorisFX/Sapphire 2027 AE` |
| Core library | `<DSTDIR>/config/libsapphire-ae.dylib` |
| AE bundle stub | `<DSTDIR>/config/sapphire-ae64.bundle/Contents/MacOS/sapphire-ae` |
| Effect bundles (236 `.plugin`) | `<DSTDIR>/config/Sapphire Plug-ins 64/<Category>/S_*.plugin` |
| Host plug-ins copy | `/Library/Application Support/Adobe/Common/Plug-Ins/7.0/MediaCore/BorisFX/Sapphire Plug-ins` |
| Presets | `/Library/Application Support/BorisFX/Sapphire` |
| RLM licences | `/Library/Application Support/GenArts/rlm` |

## 2. Installer (official, downloaded to `/tmp/sapphire-work`)

- Page pattern for the Mac Adobe edition:
  `https://borisfx.com/downloads/sapphire-<year>-adobe-macos`
  (2027 slug returned 404 on 2027-01-02; 2025 page shows the same download
  scheme).
- Direct URL: `https://borisfxdownloads.com/borisfx/store/sapphire-adobe/SapphireAEInstall-2027.01.dmg`
  - HTTP 200, `Content-Length: 2504351546` (2.5 GB)
  - Local SHA-256: `8267235e082cf7047d1b2274cf32af4ed6fca61b1ef9ebe3eb3cc34ef55c358e`
  - Downloaded 2027-01-02 to `/tmp/sapphire-work/SapphireAEInstall-2027.01.dmg`
- DMG mounted read-only (`hdiutil attach -nobrowse -readonly`) contains
  `SapphireAEInstall-2027.01.pkg` (2,507,368,347 bytes).
- Extracted with `pkgutil --expand-full` to
  `/tmp/sapphire-work/pkg` (4.8 GB). Installer was never run.
- Version: bundle `Info.plist` says `CFBundleShortVersionString = Version
  2027.01`, `CFBundleVersion = 20.01`, product Sapphire 2027 (AE).
- Windows counterpart: `sapphire-ae-install-2027.01.exe` (1,851,318,712
  bytes, `ba0907af...`) in `Plugins/catalog.ini`.

## 3. Relevant binaries

| File | Arch | Size | SHA-256 (pristine) | Signature |
|---|---|---|---|---|
| `config/libsapphire-ae.dylib` | universal: x86_64 (0x4000, 36,965,584) + arm64 (0x2348000, 34,177,808) | 71,172,880 | `bafd1fc7a1a6cb69c4a7d886ab66dc7b2df3262daef7fe23f8e60117f83abbc4` | `Identifier=libsapphire-ae`, Team `4J29F3HUJB`, flags none, CMS signed |
| arm64 thin slice of the above | arm64 | 34,177,808 | `769c2a31b6fd58b0d0a0081a7c53a5e9a930864409f425d52fc64bbb43c6cd76` | - |
| `config/sapphire-ae64.bundle/Contents/MacOS/sapphire-ae` | universal x86_64 + arm64 | 84,224 | `4d6430e3fdab124c63f2e671e9fb0af0f176c8146bfa5c28659d811bc3835096` | `com.genarts.SapphireAE.plugins`, Team `4J29F3HUJB` |
| `config/Sapphire Plug-ins 64/.../S_*.plugin/Contents/MacOS/S_*` | per-effect stubs, ~136 KB each | - | - | signed per bundle |

The effect `.plugin` binaries are thin stubs; the AE stub `sapphire-ae` is also
small (84 KB). The licence logic is in `libsapphire-ae.dylib`, which contains
the string `licensed_for_action` (the same Windows symbol tag that the catalog
patch targets).

The pristine dylib has designated requirement
`identifier "libsapphire-ae" and anchor apple generic ... certificate leaf[subject.OU] = "4J29F3HUJB"`.
Hardened runtime flag is not set (`flags=0x0(none)`).

## 4. Windows reference and Mac equivalent

Windows `Plugins/catalog.ini` `[PatchOp.sapphire_2027_license]`:

```
file:    sapphire_ae.dll  (sha256 63c81cf6... -> ff95f89a...)
offset:  0x210BEDC
find:    0F B6 F3 EB 02 31 F6   (movzx esi,bl; jmp +2; xor esi,esi)
replace: BE 01 00 00 00 90 90   (mov esi,1; nop; nop)
```

Meaning: in `licensed_for_action`, force the local success flag to 1 after the
licence-manager side effects. Windows source comment: "Headless and real AE
S_Glow checks passed on 2026-12-22."

Mac arm64 analysis (`objdump -d --macho --arch=arm64`, full listing saved at
`/tmp/sapphire-work/disasm-arm64.txt`, 213 MB):

- Lock-debug metadata strings in `libsapphire-ae.dylib`:
  - `0x44f850`/`0x44f860`: `license_lock` / `init_license`
  - `0x44f9e4`/`0x44f9f4`: `license_lock` / `shutdown_license`
  - `0x4502a0`/`0x4502b0`: `license_lock` / `licensed_for_action`
- The function that sets up `licensed_for_action` starts at `0x450260`. It
  takes `(char* action, void* ctx, int mode)`. Callers in the arm64 slice:
  `0xa139c`, `0xc7a88`, `0x11e924`, `0x11e9c4`, `0x11ee80`, `0x431cb8`,
  `0x431d34`, `0x451280` (via the wrapper at `0x4505b0`).
- At `0x450434` it calls `0x452f00` (licence decision) and stores the result in
  `x20`. The wrapper `0x4505b0` calls it with mode 1; if it returns 0 it runs
  the unlicensed path (`0x450ab0`), and a later call with mode 2 throws an
  exception when it returns 0 (`0x450984` -> `0x450a10`).
- All return paths converge at `0x4504b0`:
  `mov x0, x20` then the epilogue `ldp x29,x30` ... `ret`.

### Patch (arm64, same length)

| | |
|---|---|
| Function | `licensed_for_action` (lock metadata at `0x4502a0`/`0x4502b0`) |
| Patch address | `0x4504b0` (slice-relative; arm64 slice base `0x2348000`; fat file offset `0x27984b0` in the pristine dylib) |
| Original bytes | `e0 03 14 aa` (`mov x0, x20`) |
| Patched bytes | `20 00 80 52` (`mov w0, #1`) |
| Search pattern | 40 bytes, unique (1 hit in arm64 slice and in the whole fat file) |
| Replace pattern | 40 bytes, first 4 bytes changed, rest identical |

```
find:    E0 03 14 AA FD 7B 4A A9 F4 4F 49 A9 F6 57 48 A9 F8 5F 47 A9 FA 67 46 A9 FC 6F 45 A9 FF C3 02 91 C0 03 5F D6 14 00 80 52
replace: 20 00 80 52 FD 7B 4A A9 F4 4F 49 A9 F6 57 48 A9 F8 5F 47 A9 FA 67 46 A9 FC 6F 45 A9 FF C3 02 91 C0 03 5F D6 14 00 80 52
```

The 16-byte epilogue alone (`e00314aa fd7b4aa9 f44f49a9 f65748a9`) is not
unique (10 hits); the 40-byte window ending at the next function's first
instruction (`0x4504d4`) is unique.

Machine-readable copy: `mac/profiles/macos/sapphire-2027.ini`.
The profile uses `libsapphire-ae.dylib|2027.01` and is not reachable by
`genp-engine` yet: `engine.rs` only scans files inside a `.app` bundle, and
Sapphire installs to `/Applications/BorisFX/Sapphire 2027 AE/config` plus a
copy in the shared Adobe plug-ins tree. Engine support for external plugin
paths is an open task.

## 5. Verification done

On a copy at `/tmp/sapphire-work/test/libsapphire-ae.dylib`:

1. Patched 4 bytes at fat offset `0x27984b0` (arm64 slice `0x4504b0`).
   Patched but unsigned SHA-256:
   `e2bc323fb9edb300827713aedf20c3a82dea7a2c813504fd307c4eaf64f3c028`
   (size unchanged, 71,172,880).
2. Ad-hoc re-signed:
   `codesign --force --sign - --timestamp=none --preserve-metadata=flags --identifier libsapphire-ae test/libsapphire-ae.dylib`
   - `codesign --verify --strict` → `valid on disk`, `satisfies its Designated Requirement`
   - `Identifier=libsapphire-ae`, `flags=0x2(adhoc)`, TeamIdentifier not set
   - Signed SHA-256: `3c87d9bf113aaee2bb6368c39612b4e69bd6ca37db12949f62666a4bde42756f`
     (size 70,939,712; the ad-hoc signature is smaller than the Adobe CMS, so
     the fat slice base moved to `0x2344000` in the signed file).
3. Pattern state after signing: original 40-byte pattern 0 hits, patched
   40-byte pattern 1 hit, patched instruction bytes
   `20008052fd7b4aa9f44f49a9f65748a9` at the new slice base.

Notes for the engine/profile code:

- Match by slice-relative virtual address/pattern on the arm64 slice; do not
  hard-code the fat file offset, because re-signing shifts the slice base.
- Re-sign keeps `--identifier libsapphire-ae`; without it codesign appends a
  UUID (`libsapphire-ae-<uuid>`).
- `--preserve-metadata=flags` only; no requirements preserved (same pitfall as
  AE Phase 0).

## 6. Not done / blockers

- **No live test.** Sapphire was not installed (would write to `/Applications`,
  `/Library/Application Support/Adobe/Common/Plug-Ins`, `/Library/Application
  Support/GenArts/rlm`) and no AE render/S_Glow check was run. It is unproven
  that the patched `licensed_for_action` alone removes the watermark in AE on
  macOS. Next step if approved: extract installer into a copy, copy
  `Sapphire Plug-ins 64` into a copied AE tree under `/tmp`, place the patched
  dylib in the copied config dir, and run a copied AE/aerender test.
- **x86_64 slice not derived.** Only the arm64 slice was analysed and patched.
  The universal dylib would fail/half-work on Intel until the x86_64 equivalent
  of `licensed_for_action` is found and patched.
- **Other binaries not checked** for licence checks: `sapphire-ae64.bundle`
  stub, individual `S_*.plugin` stubs, license tool, float render lib
  (`_renderlib.so`), Mocha.
- Installer URL slug for the 2027 page is not live on borisfx.com; the CDN
  filename was found via the 2025 page pattern and confirmed with GET.
