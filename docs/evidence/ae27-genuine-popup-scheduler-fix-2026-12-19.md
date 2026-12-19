# AE 27 Genuine-alert popup-scheduler fix evidence (2026-12-19)

Target: After Effects 27.0.1.10 on Windows, source version 4.2.2.11 (no release,
tag, version bump, or published artifact changed).

## Root cause path found in an isolated copy

The lab copied the installed `Adobe After Effects 2027` tree to
`F:\Projekte\Apps\AE27-Genuine-DeepDive\AE27-copy`, used the existing user's
profile copied under `live-profile-backup-20261218-2355`, and redirected the
three AE profile paths through junctions plus `TEMP`/`TMP` to `runtime`/`temp`
for the duration of the lab runs. The original profile directories were
restored from the backup after testing.

The alert reproduced with the same 800x570 `DesktopApp` window, child title
`Adobe Genuine Service Alert`, and stack:

```
CreateWindowExW
  jpeg_wrapper.dll+0x5d4d78
  jpeg_wrapper.dll+0x6285dc
  jpeg_wrapper.dll+0x474d60
  jpeg_wrapper.dll+0x318ef3
  dvacore.dll+0x238512
  dvacore.dll+0xe0660
  MEE.dll+0x15306
  MEE.dll+0x16325
  dvacore.dll+0xe0879
  dvacore.dll+0x238cec
```

The `DesktopApp` WNDPROC is `jpeg_wrapper.dll+0x5af8c0`. Patching the earlier
CCX Start `VMStatusChanged` path was ruled out: disabling the
`com.adobe.ccx.start` plugin directory in the lab copy still produced the alert
at 163.7 s after resume (`ccx-disabled-01`).

Clearing the WebView user-data directory (`EBWebView`) was also not enough.
The alert still appeared at 164.7 s (`webview-cleared-01`) and the newly
created History database had one visit with the same alert URL and `gtoken`.
Therefore the locally cached WebView profile is not required to trigger or
populate the alert.

The native trigger sequence was captured by attaching read-only Frida probes:

- `dvaphl_run_checks` entered at 00:07:13.799.
- `dvaphl_run_heartbeat` entered at 00:07:17.490.
- `DVAPHLPopupDelegate` method at `jpeg_wrapper.dll+0x5a6630` ran at
  00:07:17.489-.490. It schedules `jpeg_wrapper.dll+0x318ee0` via the host
  helper `AfterFX.exe+0x93c0` (`dvacore::threads::AsyncCallFromMainThread`).
- `jpeg_wrapper.dll+0x474cb0` is the timer callback. It calls
  `jpeg_wrapper.dll+0x627a60` unless `AfterFX.exe+0xa220` asks for a 30 s
  retry, `IsPrepareToQuit` is true, or its `ctx+0x120` already-shown byte is
  set. `0x627a60` calls `jpeg_wrapper.dll+0x5d4510`, which registers and shows
  the `DesktopApp` window and starts WebView2 through the private
  `CreateWebViewEnvironmentWithOptionsInternal` export.

## Verified fix

The verified lab change is one byte in `jpeg_wrapper.dll`:

- Original SHA-256: `EBF18435BB660807055C361F1D3D5F5465C07F6C0C90A6B4DCD801C9B32CFDDA`
- Patched SHA-256: `C38AA954910665C5D6ED8C5A16D490525B6D608200250C7364CF48A008F7C009`
- RVA `0x5a6630`, file offset `0x5a5a30`
- Original bytes at that site: `48 89 4C 24 08 48 83 EC 38 FF 15 21`
- Patched bytes at that site: `C3 89 4C 24 08 48 83 EC 38 FF 15 21`
- The 12-byte search pattern occurs exactly once in this binary. A shorter
  5-byte prefix was rejected during testing because it occurred 4180 times.

The one-byte change makes `DVAPHLPopupDelegate` scheduling return immediately.
It leaves the separate `DVAPHLConsentDelegate` path (`0x5a6600`) and the
existing license patches intact.

## Lab verification

- `popup-scheduler-ret-01`: patched lab `jpeg_wrapper.dll` hash `C38A...F7C009`,
  started 00:09:12 local, driver ran 900.8 s (to 00:24:13). The trace recorded
  no `DesktopApp` or `CreateWindowExW`, no WebView2 API/process, and no alert
  window. The main AE window was visible and enabled at the end.
- The ExtendScript `work-native/ae-validation.jsx` ran from the isolated
  profile's `Scripts\Startup` folder with the same patched binary. It reported:
  `START version=27.0.1x10`, `QUEUED render template=H.264 - Match Render
  Settings - 15 Mbps`, `SAVED project`, `RENDERED`, `RESULT: PASS`. It wrote a
  133,615-byte `.aep` and a 101,099-byte H.264 `.mp4` (valid `ftyp`/`mdat`).
- Evidence files live under
  `F:\Projekte\Apps\AE27-Genuine-DeepDive\analysis\logs\patched-04-isolated.jsonl`,
  `ccx-disabled-01.jsonl`, `webview-cleared-01.jsonl`,
  `popup-scheduler-ret-01.jsonl`, and `analysis\EXPERIMENTS.md`.

## Config and engine checks

- Both `config.ini` copies gained target 85, the version-gated key
  `jpeg_wrapper.dll|27.0.1.10`, the 12-byte `AE27GenuinePopupSchedulerOff`
  patch, and the exact-build hashes above. The expected counts in the AutoIt
  source and debug copy are updated to 85/92/17/242 for
  TargetFiles/CustomPatterns/ExactBuilds/Patches.
- Final `analysis/run_fast_checks.ps1 -Strict -RebuildTestExe -BuildSourceExe
  -ShowOutput` passed: 22 passed, 0 failed, 0 skipped in 83.8 s, including
  `test_ae27_genuine_popup_patch.py`, `check_doc_links.py` (35 files, no
  missing links), and a forced rebuild of both EXEs. The final source engine
  is 72,243,280 bytes with SHA-256
  `A87A6B9D49D7251FF3C8046D30D3FFEB001D2CD3F7D634F7090F69AA48E3314C`.
- A read-only `GenP-clitest.exe -ui-scan` on the live installation reported
  `AfterFXLib.dll`, `dvaappsupport.dll`, `RuntimeInstaller.dll`,
  `SweetPeaSupport.dll`, `5.js`, and `desktop.js` as Patched, and
  `jpeg_wrapper.dll` as Unpatched. Result JSON:
  `work/ae27-popup-fix/scan-before.json`.
- A separate engine harness at `work/ae27-engine-harness` pinned the custom
  scan root to a copy and used the `Other` filter. `GenP-clitest.exe -ui-patch`
  reported `ok: true`, `changed: 1`, wrote the original hash to
  `jpeg_wrapper.dll.bak`, and produced patched hash `C38A...F7C009` through
  the normal AutoIt patch engine. Result JSON:
  `work/ae27-engine-harness/harness-patch.json`.

## Live installation and verification

The earlier attempt from this session was blocked: its token could not write
below `C:\Program Files`. A live `GenP-clitest.exe -ui-patch ... "After
Effects 2027"` attempt returned code 2 with `Patch ABORTED - could not create
.bak (file in use?)`. A direct `CreateNew` write probe in the same Support
Files directory was denied, and Windows Sudo is disabled on this machine. The
local installed GenP-Auto app at
`C:\Users\pinom\AppData\Local\Programs\GenP-Auto` was updated with the
rebuilt engine (`A87A...314C`) and new config (`7E68...9CBD`), with the prior
files preserved as `*.20261219-ae27-popup.bak`; the Tauri UI EXE was not
changed.

The later elevated GenP run applied the profile. Read-only file checks at
09:36 found the installed `jpeg_wrapper.dll` at patched SHA-256
`C38AA954910665C5D6ED8C5A16D490525B6D608200250C7364CF48A008F7C009`, last
written at 09:19:15, and its `.bak` at original SHA-256
`EBF18435BB660807055C361F1D3D5F5465C07F6C0C90A6B4DCD801C9B32CFDDA`.

Read-only PowerShell/CIM and `EnumWindows` snapshots at 09:36:14 and 09:36:35
local confirmed the live installed AE. Process 21508 started from
`C:\Program Files\Adobe\Adobe After Effects 2027\Support Files\AfterFX.exe`
at 09:20:22.332 with a project loaded. Its elapsed time was 952.2 s and then
972.8 s (16 min 12.8 s). It had loaded
`C:\Program Files\Adobe\Adobe After Effects 2027\Support Files\jpeg_wrapper.dll`
(the patched file), was responding, and its main AE window was visible and
enabled. No `DesktopApp` top-level window or alert title existed. AE had no
WebView2 child and no WebView2 process had been created after its start. Its
11 children were crashpad, dynamiclinkmanager, AdobeIPCBroker, seven CEP HTML
engines and CCXProcess. Explorer was its parent. No AE Genuine guard process
or scheduled task was running. This is the live, watchdog-free 15+ minute
confirmation.

## Five-day wording

The alert page at `https://www.adobe.com/de/genuine/ic-ng-ses-exp-cx1-nc.html`
returned the same static heading (`IN 5 TAGEN VERLIERST DU DEN ZUGRIFF AUF
DEINE ANWENDUNG`) with and without the license query parameters. No countdown
or `5 days` string exists in the installed AE Support Files binaries; the
only search hit was an unrelated MediaFoundation phrase. The observed
`gtoken` URL was also created fresh in an empty WebView profile. The observed
16.2-minute live soak and 15-minute lab soak are therefore evidence about the
alert path, not a literal day-boundary test; no wall-clock advance was
performed. The installed license patch behavior remained unchanged in the
lab, and no alert or access loss occurred through the live 16.2-minute soak
with the popup scheduler disabled.
