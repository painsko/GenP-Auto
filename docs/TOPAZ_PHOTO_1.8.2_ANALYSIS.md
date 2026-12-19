# Topaz Photo 1.8.2 - analysis and patch pack (2026-12-19)

This is the analysis behind the shipped `photo-ai` catalogue entry, installer
download and `Topaz/patches/photo-ai/1.8.2` pack. The live check is recorded in
[docs/VERIFICATION.md](VERIFICATION.md) section 40.

## Official installer

- Source: <https://downloads.topazlabs.com/deploy/TopazPhoto/1.8.2/TopazPhoto-1.8.2.msi>
- File: `TopazPhoto-1.8.2.msi`, 1,481,469,952 bytes
- SHA-256: `5f850bad6a706742e7a2bd8901805e0c8a1e04d733b4122addf7c235062137b8`
- Authenticode: Valid, signer `CN=Topaz Labs LLC, O=Topaz Labs LLC`
- Product version: 1.8.2.0 (MSI `ProductVersion=1.8.2`)

The MSI contains `cab1.cab` with 1,641 files (1,967,839,032 bytes
uncompressed). In this session Windows Schannel `curl` could not acquire
credentials, so the download used Python `urllib` with Range resume and a
browser user agent. The pinned size, SHA-256 and Authenticode were verified on
the finished file.

MSI properties and registry rows:

- `ProductName=Topaz Photo`, `ProductCode={DD40D194-2025-489A-89B2-4E530068497F}`,
  `UpgradeCode={60F1A2B5-F111-4B59-8FE4-698B7315E5B0}`, `ALLUSERS=1`.
- Install root: `C:\Program Files\Topaz Labs LLC\Topaz Photo`
- Data root: `C:\ProgramData\Topaz Labs LLC\Topaz Photo`
- It writes `HKLM\SOFTWARE\Topaz Labs LLC\Topaz Photo` with `InstallDir`,
  `ModelDir` and `LogsDir`. `ModelDir` points at the data root; the models
  subfolder is `models`.
- The silent install runs a WiX custom action named `DownloadModelsAction`.
  It fetches the photo model files from `https://image-models.topazlabs.com/v1/`
  into the models folder as part of the install. The installed `.json` model
  definitions stay in that folder too.

Key installed files (flat cabinet name -> installed path):

| File | Cabinet key | Bytes | SHA-256 |
|---|---|---:|---|
| `Topaz Photo.exe` | `mainappEXE` | 609,196,624 | `4d0f1d586271a42825a4158cc4b19c2370218b0793160903fdce2de51a4c452c` |
| `tpai.exe` | `cliappEXE` | 609,197,136 | `01f800183570839fb98abc7aaa6e778b3a1effd039d7e1c5e91e08d6785b7c24` |
| `rlm1611.dll` | `fil74F24B6667B2E667427414F4B8EC9581` | 2,359,912 | `81cef349f2e1a69d25a61927bed72831aaccc270f54420edf864f52654d0e833` |
| `rlm1611_http.dll` | `fil92461221BF1DA3F69C302840350198D5` | 3,029,096 | `2bdc88d307075af9730f797518dfa67be7f45519537300ed9111dabe3d4931ee` |
| `topaz_rlm.dll` | `fil32EE3AC5DCC050B992F739B825CB94A9` | 51,792 | `e34ab4e4801619edaf8302aae7ce646ec4e6e40a33d057204d6229d19ffa6252` |

Both `Topaz Photo.exe` and `tpai.exe` are 1.8.2.0 and import `imageai.dll`,
`OpenImageIO.dll`, `OpenImageIO_Util.dll` and `topaz_rlm.dll`. The
Photoshop `.8bf` plugins live in the same folder and use the same installed
`rlm1611.dll`. Only one `rlm1611.dll` is installed; unlike Topaz Video there
are no OFX or MediaCore copies in the MSI.

## Licence flow

`topaz_rlm.dll` (1.0.0.0) still imports `rlm1611.dll` (16.1.1.0) and exports
the `RlmHandler` checkout, heartbeat, cache and option helpers. It does not
import `rlm1611_http.dll`; that HTTP-flavoured copy is not part of the
normal checkout path and is deliberately not patched.

The Photo executable contains the same RLM path as Topaz Video 1.8.0:

- the RLM product string is `tpai_floating` (main exe file offset `0x24392f90`,
  tpai.exe offset `0x24393210`);
- its data-dir scan string for licence files is `models/*.lic`, so the RLM
  licence target is `{MODELS}\license.lic`, i.e.
  `C:\ProgramData\Topaz Labs LLC\Topaz Photo\models\license.lic`;
- the QML/metatype strings still use `isRlmFlow`, `proTier`,
  `refreshFloatingLicense` and `loggedIn`.

Photo has no separate `network.dll`; its `TAuth` code is linked into the two
application executables. Therefore the Video pack's optional `network.dll`
tier helper has no Photo counterpart here.

## Patch pack

`Topaz/patches/photo-ai/1.8.2/pack.ini` has three actions:

1. Copy `payload\license.lic` to `{MODELS}\license.lic`. Its content is
   `LICENSE topazlabs tpai_floating 99999999 permanent uncounted hostid=ANY customer=User_`.
2. Patch `{INSTALL}\rlm1611.dll` at file offset `0x2A80E` from `74` to `EB`,
   gated by the full original SHA-256
   `81cef349f2e1a69d25a61927bed72831aaccc270f54420edf864f52654d0e833`.
   The resulting file SHA-256 is
   `3f4d6b12b4035d453fbf996077f863f5e99e4e71405b5a330ad73cf861687068`.
3. Patch `{INSTALL}\Topaz Photo.exe` at file offset `0x46767` with
   `4585FF0F848E010000` -> `E97E02000090909090`, gated by the full
   original SHA-256
   `4d0f1d586271a42825a4158cc4b19c2370218b0793160903fdce2de51a4c452c`.
   The resulting file SHA-256 is
   `838de1ddf9c43dc8c5af10f8c6a9c5fac1db057f21d2fd8552861d46fd84b9ec`.

The Photo `rlm1611.dll` is 16.1.1.0 and differs from the Video copy (2,349,568
bytes, SHA-256 `15ccfef3...`) only in a few bytes plus an appended block. The
checkout-site bytes are the same: at `0x2A800` a `call rlm_checkout` stores the
return code, `cmp dword ptr [rsp+0x20], 0`, then at `0x2A80E` `je 0x2A820`.
Changing `74 10` to `EB 10` skips the error store and makes the successful
checkout path continue. This is the same byte patch that was live-tested for
Topaz Video 1.8.0. As with Video, the patcher refuses a changed hash before it
writes the file; a `.bak` of the original is kept and Restore verifies the
original hash.

## Installation signature check (1.8.2)

Applying only the RLM and licence changes is not enough on 1.8.2. The app
starts, logs `Installation error detected. Please re-install, or contact
support if this continues.` and exits. Changing only the trailing
Authenticode byte of `rlm1611.dll` (leaving all loaded code intact), or only
the trailing signature byte of `Topaz Photo.exe`, triggers the same message.
The unpatched app and the original `rlm1611.dll` with the licence file open
normally (the latter shows the license-server error state), so the check is
a file signature check, not a licence parser failure.

The check routine starts at RVA `0x47240`. Its only direct caller in the text
is RVA `0x466a2` (verified by scanning the whole `.text` with Capstone). It
calls `WinVerifyTrust` at RVA `0x47342`; a non-success result sets the result
dword to 1, and another failure path sets it to 2. The caller treats result 1
or 2 as an installation error and logs the message above. The success path
sets the result dword to 0.

The first v4.2.2.13 patch replaced the routine entry with a 10-byte stub:

```text
C7 01 00 00 00 00   mov dword ptr [rcx], 0
48 8B C1            mov rax, rcx
C3                  ret
```

That returned before the routine initialized two output objects that its caller
later destroys. The uninitialized objects caused delayed heap corruption (exit
code `0xC0000374`) after roughly 5-35 seconds, including while the app was
idle. The shipped v4.2.2.14 action instead patches the verdict branch at RVA
`0x47367` (the first instruction is a 9-byte sequence):

```text
45 85 FF 0F 84 8E 01 00 00   test r15d,r15d; je 0x474fe
E9 7E 02 00 00 90 90 90 90   jmp 0x475ea; nops
```

The routine still builds its stack frame, initializes its output objects and
runs its cleanup. The unconditional jump skips only the final verdict checks
and enters the normal success path at `0x475ea`, which sets result 0. The
modified main EXE is not rejected by it. No other direct caller of the routine
exists. The visible result with all three actions is a normal Topaz Photo window with the
`Pro` badge, `User_ - floating license` in the top bar and version `v1.8.2`;
see `docs/evidence/topaz-photo-182-live-2026-12-19.png`.

The unpatched startup logs and window, the patched failure with only RLM,
the main-EXE signature test and the final patched launch were observed with
the host install described in `docs/evidence/topaz-photo-182-live-2026-12-19.txt`.
Frida was used read-only for the stack trace that identified the routine;
it is scratch tooling under `work\topaz-analysis\photo-1.8.2\`.

Copy-lab result with the tracked catalogue and pack on the extracted 1.8.2
`rlm1611.dll` and `Topaz Photo.exe`: all three actions applied (`Patched`,
3/3), both patched hashes above, license file created, backup hashes equal to
the originals, repeat apply was a no-op (`already applied`), restore returned
both original files and removed the created license, re-apply produced the
same two patched hashes, and a tampered DLL was rejected before a change with
no state, main EXE untouched and no leftover license. The full report is in
`docs/evidence/topaz-photo-182-copy-lab-2026-12-19.txt`.
