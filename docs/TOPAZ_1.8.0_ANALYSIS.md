# Topaz Video 1.8.0 - analysis of the old activators (2026-12-16)

Inputs inspected:

- `Topaz/downloads/TopazVideo-1.8.0.msi` (322,076,672 bytes) - official installer,
  product version 1.8.0.0.
- Old activator scripts (`TopazVideo-Activator.cmd`,
  `TopazVideo-Activator-Complete.cmd`) from the initial research scaffold.
  These obsolete `.cmd` files are not part of the 4.2.2.10 release tree.
- Official 1.7.2 MSI (`TopazVideo-1.7.2.msi`, 336,953,344 bytes) and 1.3.0 MSI
  (314,634,240 bytes) were also pulled from
  `https://downloads.topazlabs.com/deploy/TopazVideoStudio/<version>/TopazVideo-<version>.msi`
  for comparison (analysis only; the installers are not committed).

## Installer contents (1.8.0)

The MSI contains an embedded `TPS.cab` (1791 entries). The relevant files and
their SHA-256:

| Installed file | Source cab file | SHA-256 |
|---|---|---|
| `rlm1611.dll` (16.1.1.0) | `fil74F24B...` / `fil92046B...` / `fil1787EE...` | `15ccfef37a7f3edd045454932ea3e68e8ed58926197d3fb828c5530f835d4786` |
| `network.dll` | `networkMainDLL` | `30487a2749b4460719224db69d07f2aa545fe7ba6a02b371e6d5c64912edbb6b` |
| `topaz_rlm.dll` (1.0.0.0) | `fil32EE3A...` | `6c58f166f9dccdbbc965002abd7452627130b3f1d25fe591fb61b909c4feec65` |
| `videoai.dll` (2.0.43.0) | `fil102DCAA...` | `0ac2638f7e8fda23782ee5e33a691ed21503aa87bc04f192e02eeff5d58ebc3f` |
| `Topaz Video.exe` (1.8.0.0) | `mainappEXE` | `09a333f59fb266dec8f7730298df6d1e1729afb1a99a35dac8509a776b9a3d83` |

`rlm1611.dll` is installed in **three** places:

1. `C:\Program Files\Topaz Labs LLC\Topaz Video\rlm1611.dll` (main app)
2. `C:\Program Files\Common Files\OFX\Plugins\Topaz Video.ofx.bundle\Contents\Win64\rlm1611.dll` (OFX plugin)
3. `C:\Program Files\MediaCore\Topaz Labs LLC\Topaz Video\rlm1611.dll` (MediaCore plugin)

The old activator only patched copy 1. The plugin copies are identical
(SHA-256 above). `network.dll` is only in the main app directory.

Comparison files (1.7.2 and 1.3.0) confirm:

- `rlm1611.dll` is **bit-identical** across 1.7.2 and 1.8.0 (and has the same
  2024-12-18 PE timestamp). It is still RLM 16.1.1.
- `network.dll` changed between 1.7.2 and 1.8.0.
- `topaz_rlm.dll`, `videoai.dll` and `Topaz Video.exe` changed.

## Old activator #1 (`TopazVideo-Activator.cmd`)

| Step | What it does | 1.8.0 status |
|---|---|---|
| `rlm1611.dll` `$bytes[0x2A80E] = 0xEB` | Changes a `je short` (0x74) inside the RLM 16.1.1 checkout/product-validation path to an unconditional jump | **Still valid**: byte at file offset 0x2A80E is still 0x74, and the DLL is bit-identical to 1.7.2 |
| `network.dll` `E9 7E 58` -> `B0 01 C3` | Replaces the start of a function thunk with `mov al,1; ret` | **Pattern absent** in 1.3.0, 1.7.2 and 1.8.0 |
| `network.dll` `E9 7C 5D` -> `B0 01 C3` | Same | Absent in 1.3.0/1.8.0; in 1.7.2 the only match is an unrelated Qt cleanup thunk |
| `network.dll` `0C 8B 83 80` -> `0C 90 B8 02` | Rewrites the helper used by `TAuth::tier()` so the non-RLM tier becomes 2 | **Still valid**: pattern at file offset **0x28691** in 1.8.0 (0x28471 in 1.7.2) |
| Create `%ProgramData%\Topaz Labs LLC\Topaz Video\models\license.lic` | RLM licence line `LICENSE topazlabs tvai_floating 99999999 permanent uncounted hostid=ANY customer=User_` | Product string `tvai_floating` is still present in 1.8.0 `network.dll` and `videoai.dll` |

## Old activator #2 (`TopazVideo-Activator-Complete.cmd`, dated 2026-11-20)

- Its `rlm1611.dll` offset **0x6417 is not valid** on this RLM 16.1.1 DLL. At
  0x6417 the byte is the second byte (0x82) of the `jmp 0x180006f9a` at
  0x6416; setting it to 0xEB would redirect that jump to a different target
  and corrupt the parser. The file is bit-identical to the 1.7.2 file, so the
  same applies there. Do not reuse this part.
- The network.dll replacements are the same three patterns as activator #1;
  only the `0C 8B 83 80` pattern survives in 1.8.0.
- It writes a ProgramData `config.ini` (`[Settings] cloudEnabled=false...`)
  and sets a machine-wide environment variable `TVAI_LICENSE_MODE=LOCAL`.
  `TVAI_LICENSE_MODE` does **not** appear in any 1.8.0 binary. `cloudEnabled`
  appears in `tutils.dll`. These two steps are unverified (probably legacy).
- It deletes `%LOCALAPPDATA%\Topaz Labs LLC\Topaz Video\auth.json` and
  `auth.tpz` if present. This may be relevant if old auth tokens interfere
  with the fake RLM licence.

## Current licence entry points (1.8.0)

- `network.dll` exports `TAuth` (Qt meta-object based) with `tier`, `online`,
  `isOnline`, `isRlmFlow`, `checkout`, `heartbeat`, etc. and imports
  `topaz_rlm.dll` (`RlmHandler::checkout`, `isLicenseCached`, ...). Still
  uses the product string `tvai_floating`.
- `videoai.dll` contains `TAuthManager`/`FloatingAuthManager` used by the
  processing engine, with flags `isLoggedIn`, `isOwned`, `isPro`, `isLegacy`
  and an RLM checkout path. This is a second place licensing is checked.
- The main QML references `auth.rlmBlockOperation`, `auth.actionBlock`,
  `auth.isFloatingLicense`, `auth.isLoggedIn`, `auth.isOwned`.
- Main EXE still scans `models\*.lic` (`*.lic`, `.lic`, "Found lic file that's
  not machine ID"), so `license.lic` / `Topaz.lic` name flexibility is likely,
  but needs a live test.

## Implemented 1.8.0 pack (not yet live-tested)

See `Topaz/patches/video-ai/1.8.0/`:

- copy `license.lic` to `{MODELS}\license.lic`;
- binary-patch `rlm1611.dll` (main copy required, plugin copies optional) at offset
  0x2A80E: `74` -> `EB`;
- binary-patch main `network.dll` (optional) at offset 0x28691:
  `0C 8B 83 80` -> `0C 90 B8 02`.

The patcher's **bytes** action type (offset + expected SHA-256 + expected bytes
+ same-length replacement) and `Optional=1` handling are implemented. The pack
was applied to copies of the real 1.8.0 binaries (3 required files patched and
restored, the missing plugin copies skipped) with the AutoIt harness; the
optional plugin targets were not present on the build machine.

Still open:

1. Live test on an installed Topaz Video 1.8.0 (does the main app accept the
   licence, are local exports enabled without watermark?).
2. If the app still blocks, inspect `TAuth`/`AuthManager` flags and consider
   patching the main EXE (`Topaz Video.exe`) or the `videoai.dll` license
   state, and/or clearing old auth files.
3. Decide whether the `network.dll` tier patch is needed at all (it is
   ineffective when `TAuth::isRlmFlow` is true, because `tier()` returns 1
   before calling the helper).
4. The two stale `E9` network patches from the old activator are not carried
   over.

## Model downloads (checked 2026-12-16)

Local model definitions are installed into
`C:\ProgramData\Topaz Labs LLC\Topaz Video\models` (the MSI root is
`CommonAppDataFolder`): `astra.json`, `astrafast.json`, `astrahq.json`,
`astrasharp.json`, `hyp-2.json`, `neuroserver.json`, `slm-1.json` and
`slp-2.5.json`. Each definition contains a `validate_install` block with a
`zipHash` and, for some, a `modelFilePath` relative to the public model host
`https://video-models.topazlabs.com`.

Range requests against those files succeed **without a login or cookie**:

| URL path | Size (bytes) |
|---|---|
| `/slp-2.5/20260731.0/slp26.zip` | 7,890,418,435 |
| `/hyp-2/20260506.0/windows/hyp-2.zip` | 7,287,770,262 |
| `/astrafast/astrafast.zip` | 6,439,256,676 |
| `/astrasharp/astrasharp.zip` | 3,096,502,241 |
| `/astrahq/astrahq.zip` | 3,028,372,048 |
| `/astra/astra.zip` | 3,020,624,263 |

The app's Model manager QML (`XModelManagerController`, download dialogs) does
not reference `auth` or the login state in its download path. The current
URLs, ETag checks and inner folders are declared in the QML backend
(`pyrunnerBackend`), not in the older `validate_install` JSON files. The CDN
files themselves are not account-gated. Cloud-only models (for example
Starlight 2.7 on 1.8.0) have no local model file and are processed on Topaz
servers, so they cannot be enabled locally by a patch. The live test below
shows that public file URLs alone are not enough for the app's own downloader:
it first waits for a `CheckDownload` metadata response.

A direct model downloader is now implemented in the GenP-Auto Topaz page; see
`docs/TOPAZ_MODELS.md` for the package list, exact sources and store layout.

## Live test (2026-12-16)

The patcher was applied to the real Topaz Video 1.8.0 install from an
elevated AutoIt harness (UAC). Detection found version `1.8.0.0` at
`C:\Program Files\Topaz Labs LLC\Topaz Video` and the model folder at
`C:\ProgramData\Topaz Labs LLC\Topaz Video\models`. The pack applied and
verified 4 files: `license.lic`, the main `rlm1611.dll`, the OFX-plugin
`rlm1611.dll` and `network.dll`. The MediaCore plugin copy is not installed
on this machine and was skipped by its `Optional=1` action. State reported
`Patched` with `4/4` verified files.

Starting `Topaz Video.exe` showed the normal main window ("Video 1 -
Default"). The top bar displayed **"User_ - Floating License"** and
`v1.8.0`, so the fake `tvai_floating` RLM licence was accepted and the app
did not ask for a Topaz account to start.

After dismissing the welcome overlay, the first-run **"Download AI models"**
dialog listed Hyperion 2.5, Starlight Fast 3, Starlight HQ, Starlight mini,
Starlight 2.6 and Starlight Sharp. Selecting Starlight Fast 3 and invoking
**Download now** closed the dialog and changed the top-right indicator to
**"Downloading Starlight Fast 3... 0%"**. It stayed at 0% for several
minutes:

- no new files appeared under the Topaz models folder (only the JSON
  definitions, `tvai.tz` and our `license.lic` are present);
- no new files appeared in LocalAppData/AppData/Temp;
- no TCP connections were open for the Topaz process;
- no `auth.tpz` or account auth file exists.

The app stayed responsive, and File > Model manager and File > Neuroserver
model manager both opened. The Neuroserver model manager shows the same
"Download AI models" dialog and the selected model displayed a busy
indicator. The model manager's regular view showed "(0/35)" selected models.

The RLM patch is sufficient to start Topaz Video 1.8.0 with a Floating
License, but the app's own model download did not start in that test. Later
QML analysis (below) showed that the download waits for a `CheckDownload`
metadata response (ETag and Content-Length) before it begins. The restricted
agent session that launched Topaz also failed Windows Schannel HTTPS requests
for every host (curl and .NET; Python/OpenSSL still worked) and blocked HKCU
writes. The 0% stall may therefore be an artifact of that environment rather
than an account gate; the built-in downloader still needs a test in a normal
user session. The direct CDN download path is independent of this metadata
flow and is implemented in GenP-Auto.

## Model downloader QML (extracted after the live test)

Zlib-compressed QML resources in `Topaz Video.exe` were decompressed to
inspect the downloaded sources. The relevant objects are `pyrunnerBackend`
(model configuration and download items), `NeuroserverPaths` (detection
paths), `PyrunnerDownloadItem` and the Neuroserver download manager.

The 1.8.0 configuration uses these sources (Windows):

| Model | Cloud id | Local folder | Current download URL |
|---|---|---|---|
| Starlight mini (standard) | `slm-1` | `astra` | `https://video-models.topazlabs.com/astra/astra.zip` |
| Starlight mini (RTX, >20 GB VRAM) | `slm-1` | `astra` | `https://video-models.topazlabs.com/astra/astra-rtx.zip` |
| Starlight 2.6 / Starlight Fast 3 | `slp-2.6`, `slf-3` | `slp26` | `https://video-models.topazlabs.com/slp-2.5/20261023.0/slp26.zip` |
| Hyperion 2.5 | `hyp-2` | `hyp-2` | `https://video-models.topazlabs.com/hyp-2/20260716.0/hyp-2.zip` |
| Starlight Sharp | `wonder-1` | `astrasharp` | `https://video-models.topazlabs.com/astrasharp/astrasharp.zip` |
| Starlight HQ | `slhq-1` | `astrahq` | `https://video-models.topazlabs.com/astrahq/astrahq.zip` |

Starlight 2.6 and Starlight Fast 3 share the same `slp26` download item. The
`slp26` and `hyp-2` URLs are newer than the paths in the local
`validate_install` JSON definitions (`20260731.0` and `20260506.0`); the QML
configuration is authoritative for the app. The RTX archive shares the
`blob.4043...` file with the standard archive, so both can coexist in the
same `astra` folder.

The download manager saves a package under the configured model root
(`settings.veaiDataFolder`, default `...\Topaz Video\models`), extracts it
into `<root>/models`, then records the server ETag. It starts the transfer
only after a `CheckDownload` request returns an ETag and Content-Length. Its
`PyrunnerDownloadItem.needsUpdate()` requires the detection files to exist, a
non-empty stored ETag and a matching cloud ETag (when one is known). The
settings key `HKCU\Software\Topaz Labs LLC\Topaz Video` holds the ETag values
(`astraModelsETag`, `slpETag`, `hdrETag`, `starlightSharpModelsETag`,
`starlightHQModelsETag`). The `starlightMiniManuallyDownloaded` flag makes the
manager skip its network model checks entirely. GenP-Auto writes both the
ETag and this flag after a direct install.

The detection lists from `NeuroserverPaths` are the exact `models/<folder>/blob.*`
paths used by the runtime. GenP-Auto carries those lists in
`Topaz/models.ini`, checks them before and after extraction, and uses the
same nested store layout.

## Topaz log evidence from the live session

The Topaz UI session from the live test wrote `*.tzlog` files in the GenP
working directory because that was the process working directory. The 18:04
log records:

```text
Auth state changed: Owned
NetworkRequestManager::handleCheckDownload
... clientResource "/astra/astra.zip" ... domain "video-models.topazlabs.com"
... clientResource "/astrasharp/astrasharp.zip" ...
... clientResource "/slp-2.5/20261023.0/slp26.zip" ...
... clientResource "/hyp-2/20260716.0/hyp-2.zip" ...
video/status Request failed: SSL server verification failed (10)
Network error. Status Code: QNetworkReply::UnknownNetworkError (0) Error: No credentials
Unable to create project %USERPROFILE%\Documents/Topaz Video Projects/Default/project.tvai
```

So the app did have the "Owned" auth state and did request the same public
model URLs as the QML analysis. The session failed at Windows TLS
(`SSL server verification failed`, `No credentials`) and could not create
project folders in Documents. The earlier `Downloading ... 0%` stall is
therefore at least partly an artifact of the restricted agent session and
not proof of an account/token gate. The built-in downloader still needs a
run from a normal desktop session. The GenP downloader bypasses this
metadata step and was live-tested on 2026-12-16 with Starlight mini: the
download, extraction, 3/3 detection files, ETag setting and manual flag
were verified.
