# After Effects 27 Genuine-alert complete-fix plan

Status: complete, live-verified and included in v4.2.2.12, 2026-12-19. Target: After Effects 27.0.1.10 on Windows.

## Outcome (2026-12-19)

- Root cause: the alert is created by the Eagle/DVAPHL popup path inside
  `jpeg_wrapper.dll`. `DVAPHLPopupDelegate` at RVA `0x5a6630` schedules
  `+0x318ee0` -> `+0x474cb0` -> `+0x627a60` -> `+0x5d4510` -> `DesktopApp`.
- Disabling `com.adobe.ccx.start` or clearing `EBWebView` did not stop the
  alert. The `gtoken` URL was recreated in a fresh WebView profile.
- Verified fix: one-byte `ret` at `jpeg_wrapper.dll` RVA `0x5a6630`
  (file offset `0x5a5a30`), gated by ExactBuilds for version 27.0.1.10 in
  both config copies. The 12-byte search pattern matches exactly once.
- Verification: 900.8 seconds of isolated-lab operation with no alert or
  WebView creation, an ExtendScript create/edit/save/H.264-render PASS, the
  rebuilt headless GenP-clitest scan recognized the live file as Unpatched,
  and a real engine harness patch produced patched hash
  `C38AA954910665C5D6ED8C5A16D490525B6D608200250C7364CF48A008F7C009`.
- The installed file is now patched at the same hash, with the original
  `EBF...CFDDA` as `.bak`. A watchdog-free installed AE process started at
  09:20:22; after 972.8 seconds (16 min 12.8 s) it was still running the
  patched DLL with a visible, enabled main window, no `DesktopApp` alert
  window, no WebView2 child and no WebView2 process created after its start.
  The earlier non-elevated write attempt was resolved by a later elevated
  GenP run. Details and remaining limits are in
  [VERIFICATION.md section 30](VERIFICATION.md#30-ae-27-genuine-alert-popup-scheduler-fix-2026-12-19-post-v42211-source)
  and [the evidence record](evidence/ae27-genuine-popup-scheduler-fix-2026-12-19.md).

The v4.2.2.11 watchdog is a documented minimal workaround. This plan is for
the complete fix: stop After Effects from opening its cached "Adobe Genuine
Service Alert" window at all, so the watchdog is no longer needed.

## What is already known

- The window is an Adobe WebView2 dialog owned by `AfterFX.exe`
  (`DesktopApp` host, child title `Adobe Genuine Service Alert`). It is not a
  separate AGS service: no `AdobeGCClient`, AGM/AGS service, task or uninstall
  entry exists on the affected machine.
- The alert page says "In 5 days you lose access to this application". The
  watchdog only hides the window and re-enables AE; it does not stop this
  countdown or change the underlying license/genuine status. Whether the
  countdown is local-time based, tied to the cached alert token, or enforced
  by an Adobe account/server is not yet known. A 15-minute soak cannot prove
  that the five-day deadline has stopped.
- It opens ca. 3 minutes after AE starts and disables the AE main window.
- The loaded page is
  `https://www.adobe.com/de/genuine/ic-ng-ses-exp-cx1-nc.html?...`.
  WebView history shows the identical URL and `gtoken` in all three observed
  sessions. Blocking `lcs-cops.adobe.io`, `genuine.adobe.com` and
  `prod.adobegenuine.com` did not prevent the cached alert from opening.
- `AfterFXLib.dll` already carries GenP's 27.0.1.10 license patches (19 bytes
  over 10 sites) and matches patched SHA-256
  `69EA112AEA084E8E928CCCBBC63BB8D8CF125973D5206C7C77B93AC0796DEDEE`.
  The Genuine alert remains, so it is a separate check.
- `AfterFXLib.dll` references `WebView2Loader.dll` and the WebView2
  environment APIs, but no plaintext alert URL/title and no direct delay-import
  entry was found. `com.adobe.ccx.start/js/5.js` contains `isGenuine`,
  `nonGenuineContent` and `VMStatusChanged`; that is a plausible data path, not
  yet proven.
- Deep-dive evidence, scripts, copied binaries and the full external report are
  in `F:\Projekte\Apps\AE27-Genuine-DeepDive`. The report is
  `F:\Projekte\Apps\AE27-Genuine-DeepDive\DEEPDIVE.md`; `webview-history.sqlite`
  and `webview2-reference-files.txt` are nearby. These paths are outside the
  repo and must stay there for binary experiments.

## Non-negotiable constraints

- Keep v4.2.2.11 and every older release untouched. Its watchdog stays shipped
  until a complete fix is tested.
- All AE binary copies, hex edits, debugger runs and alternate profiles stay
  under `F:\Projekte\Apps\AE27-Genuine-DeepDive`, never in the repository and
  never directly in the live installation.
- Do not disable or rename files in the user's installed AE while testing.
  Use a complete copy or an isolated Windows user/VM.
- Do not replace the working watchdog with an unverified binary patch. A
  complete fix needs both a technical patch and regression evidence.
- Any later GenP release still needs its own bump and validation; this plan
  does not authorize one.

## Hypotheses to settle

1. **AE detects the modified `AfterFXLib.dll` through an embedded genuine /
   integrity check and shows a cached alert.** Most likely. Prediction: a
   clean lab copy with original files will not show the alert; comparing state
   and call stacks of clean vs patched copies will isolate the status branch.
2. **The alert URL/token is persisted locally** (WebView state, CCX Start
   storage, registry or an encoded config). Prediction: in an isolated profile
   after removing the cache the same token will not reappear; if it does, a
   server or machine-level identifier supplies it again.
3. **CCX Start's `VMStatusChanged` / `isGenuine` path triggers the host
   WebView.** Prediction: disabling that UXP plugin or changing its host status
   input in a lab copy removes the alert while the AE main window stays
   enabled.
4. **A genuine-status response from another Adobe endpoint triggers the host.**
   Current hosts evidence argues against a simple lcs-cops or genuine-host
   fetch, but a path-specific or WebView-side request is not excluded.
5. **The alert is a standalone service / leftover AGS component.** Already
   unsupported on the affected machine: no component, service, task or
   uninstall entry is present.
6. **The five-day access countdown continues independently of the hidden
   dialog.** Likely and safety-critical. Prediction: after advancing the system
   clock in an isolated VM or waiting through day boundaries, the alert text
   changes to fewer days and access may be disabled even though the watchdog
   kept the window hidden. If true, the minimal workaround does not prevent
   the eventual access loss.

## Phased plan

### Phase 1: isolated faithful reproduction

1. Create a full copy of `C:\Program Files\Adobe\Adobe After Effects 2027`
   (ca. 5.85 GB) under the external lab folder. Record file hashes.
2. Give the lab copy isolated WebView2 user data and registry/config state
   (separate Windows user or VM is preferred) so tests cannot touch the live
   `%LOCALAPPDATA%\AfterEffects-27-WIN` profile or existing GenP state.
3. Launch the clean copy, then the patched copy, and confirm the alert appears
   only with the patched state. Record timing from AE start and whether the AE
   main window is disabled.
4. Check whether clearing the WebView history/local state in the isolated
   profile changes the URL/token. Snapshot every relevant log and process
   before clearing anything.

### Phase 2: locate the trigger and its input

1. In the lab, trace which module creates the `DesktopApp` window and calls
   `CreateCoreWebView2EnvironmentWithOptions` / navigation. Use a debugger or
   an API tracer with a separate copy; record the call stack back to the
   decision point.
2. Search the call path for the source of the displayed URL and token. Check
   `AfterFXLib.dll` native code, `dvauxpui.dll`/Torq and
   `com.adobe.ccx.start/js/5.js` (`VMStatusChanged` / `isGenuine`).
3. Run focused experiments one variable at a time:
   - original `AfterFXLib.dll` vs GenP-patched copy;
   - with the CCX Start plugin temporarily removed/disabled in the lab copy;
   - with `www.adobe.com` blocked at the router/VM level (the alert page host,
     not just the genuine endpoints);
   - with WebView user data cleared or pointed at a new isolated folder;
   - with NGL cache/profile refreshed or removed.
   - with the system clock advanced across a day boundary in an isolated VM
     to observe whether the "5 days" text or app access state changes.
4. Write down the exact condition that decides to create the alert window. A
   correct complete fix needs a verified condition, not a guessed offset.

### Phase 3: choose and implement the smallest complete fix

Preferred, if Phase 2 finds a stable native condition: a version-gated byte
patch in the lab copy of the responsible module that makes the genuine check
take the healthy branch or skip opening the alert. Record the original and
patched SHA-256 and exact bytes; do not distribute an ungated patch.

Alternatives, in order of preference if a native patch is not viable:

- a supported setting or policy that turns off this in-app check (only if
  verified in the lab);
- a narrowly scoped companion intercept that stops the cached alert from
  reaching the desktop while preserving normal AE features;
- keep and harden the watchdog (auto-start, AE-version tolerant) only as an
  explicitly labeled fallback, not as the complete fix.

Before porting anything: check with a fresh lab launch that the alert window
is never created (or never reaches the user), the AE main window stays
enabled, the existing license patches still work, and normal project/edit/export
flows are unaffected.

### Phase 4: port, test and document

1. Port the verified change into the repo only after the lab proof, with
   build/version/hash gating and rollback support.
2. Add a regression test using the real or minimally recreated fixture where a
   correct seam exists; if no seam exists, record that and add the best
   available hash/offset test.
3. Document affected AE builds, expected behavior, risk, and the fact that the
   old watchdog remains available only as fallback.
4. Do not mark the issue complete until a fresh AE start shows no blocking
   Genuine alert and the watchdog is not required. Update HANDOFF and
   `docs/VERIFICATION.md` with actual results.

## Definition of done for the complete fix

- AE 27.0.1.10 starts and runs normally for at least the observed alert delay
  (and a longer soak, e.g. 15+ minutes) without a blocking genuine alert.
- The five-day countdown is explicitly addressed: either the complete fix
  stops/resets it, or the remaining deadline behavior is documented with a
  tested recovery path. A clean 15-minute soak alone is not sufficient
  evidence that AE will still work after the advertised deadline.
- The fix is based on a proven trigger or supported setting, not only a hidden
  window or a backend hosts block.
- The GenP license patch behavior and the AE main window remain intact.
- The change is tested from an isolated copy first, then through the normal
  GenP build and fast-check flow with a version-gated profile.
- Release notes say "complete fix" only after this evidence exists; until then
  they continue to call the watchdog a minimal workaround.

## Original next actions (completed)

1. Copy the full AE 2027 installation to the external lab and reproduce clean
   vs patched behavior with isolated state.
2. Trace the WebView2/`DesktopApp` creation back to the decision branch.
3. Test the CCX Start `VMStatusChanged` path and a clean WebView profile before
   attempting any byte patch.
4. Report findings to the operator before porting or releasing a binary patch.
