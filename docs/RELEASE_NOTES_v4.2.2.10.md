please speed i need dis, no more patch issues

# GenP-Auto v4.2.2.10

Feature release, 2026-12-16. It adds a separate Topaz page for installing,
patching and restoring Topaz Video 1.8.0 and for downloading its AI models
directly. The release also includes the issue #5 status fix (no longer left
under **Needs patch** when no verified patch matches) and everything from
v4.2.2.9.

## Highlights

### New Topaz page

- **Topaz Video 1.8.0 installation and custom patch.** The Topaz page downloads
  the official 322,076,672-byte MSI from the pinned Topaz URL, verifies its
  SHA-256, installs it silently, and offers the custom 1.8.0 patch pack. The
  pack applies the RLM 16.1.1 checkout patch to the main app and plugin copies,
  writes the RLM licence and adjusts the TAuth tier helper. A backup-based
  **Restore original** is included.
- **Topaz gem icon and Refresh hardening.** The Topaz sidebar entry and Topaz
  Video card use a custom gem icon. Refresh now always starts a fresh status
  check, shows `Refreshing…` with a spinner on the button and `Checking…` in
  the section while it runs, and times out a stuck engine check after 20
  seconds.
- **Only Topaz Video is listed for now.** The shipped Topaz catalogue contains
  Topaz Video 1.8.0 only; Topaz Photo AI and Gigapixel AI support is deferred
  to a later release. The status check initializes the Topaz module before the
  early engine CLI dispatch, so the page loads correctly even with Topaz not
  installed.
- **Official installer and patch live-tested.** A real Topaz Video 1.8.0
  installation starts as `User_ - Floating License`; the pack applies and
  verifies 4 files and skips the absent MediaCore copy.
- **Direct AI model downloads.** The page downloads the Neuroserver packages
  used by the Topaz 1.8.0 model manager from the public Topaz CDN. Each package
  is checked against a pinned ETag and byte size, transferred with curl
  (`--continue-at -` for resuming), extracted into the nested Topaz model
  store, checked against the runtime detection paths, and registered in Topaz
  by writing its ETag and `starlightMiniManuallyDownloaded=true`.
- **Models offered:** Starlight mini (standard), Starlight mini RTX (for RTX
  cards with more than 20 GB VRAM), the shared Starlight 2.6 + Starlight Fast
  3 package, Hyperion 2.5, Starlight Sharp and Starlight HQ.
- **Live model test.** Starlight mini was downloaded from the pinned
  `astra.zip` (3,020,624,263 bytes), extracted to 3/3 detection files and
  registered. The engine status reported `installed: true`, `app_ready: true`;
  `astraModelsETag` and `starlightMiniManuallyDownloaded` were verified in the
  Topaz settings.
- **Manual model mode.** Registering models this way makes Topaz skip its own
  network model-update checks. GenP manages the model packages instead. Close
  Topaz before patching or installing a model.
- **Only the 1.8.0 custom pack ships.** The obsolete activator scripts from
  the Topaz research are not part of this release.

### Issue #5: no verified patch is not pending work

- **Modified files with no matching patch now settle as Not verified.** After
  **Patch all** finds no applicable verified pattern for a changed file, the
  file is no longer left under **Needs patch**; it becomes **Not verified**.
  The result is remembered by file hash, patching configuration and engine
  version, so later **Patch all** runs skip it until one of those changes.
- **UXP files without a verified correction are handled the same way.** An
  unsupported Photoshop `143.js` (for builds without the neural path) or a UXP
  file whose input does not match a verified hash becomes **Not verified**,
  with a clear `No verified UXP correction applies` log line.
- **Real failures still need attention.** If reading, backing up, writing,
  rolling back or verifying a file fails, or a computed UXP output does not
  match its verified profile, the file stays under **Needs patch** and the log
  names the failure.
- **The Home counts stay honest.** **Needs patching** counts only
  `Unpatched` + `Modified`; **Not verified** shows `Unknown`, `Skipped`,
  `Unverified` and `Unsupported`.
- **Everything from v4.2.2.9 is included**, including the issue #4 status
  display and the reduced-motion spinner fix.

## Version 4.2.2.10

- This is a normal four-part release. `g_Version`, both `config.ini` files and
  the installer use `4.2.2.10`; `tauri.conf.json` uses `4.2.2+10` (Windows
  numeric FileVersion 4.2.2.10). The visible app version comes from
  `config.ini`.
- The release ships the Tauri 2 UI, engine/classic window, `config.ini`,
  `README.md`, `Topaz/` assets and the installed documentation.

## Verification

- `analysis\run_fast_checks.ps1 -Strict -RebuildTestExe -BuildSourceExe`:
  **18 passed, 0 failed, 0 skipped** (66.9 s); source/config 4.2.2.10; Au3Check
  exit 0; documentation link check OK (30 files); test EXE
  72,239,184 bytes; source EXE 72,239,696 bytes, PE x64,
  `requireAdministrator`, self-hash OK, version 4.2.2.10.
- Topaz/issue #5 regressions passed: `test_topaz_patch.py` (catalogue,
  local-HTTP download/resume/extract/register flow, patch apply/restore),
  `test_ui_topaz_models.mjs`, `test_patch_status.py`, `test_ui_status_model.mjs`
  and `test_ui_motion_css.mjs`. `verify_cc6111.py`, `verify_matrix.py`, the
  manifest test and both migration tests passed.
- The full-engine `Topaz CLI status` regression test returned valid JSON with
  only `video-ai` in the shipped product list (Topaz Photo AI and Gigapixel AI
  are not included).
- The full-engine `Topaz download action` test resolves a catalogue download
  row, reaches the downloader and returns a JSON failure for an unreachable
  loopback URL; the former 2D-array subscript crash is fixed. In the UI the
  **Download & install** button now sits on the Topaz Video card when the app
  is not installed; the old separate installer download section is removed.
- Topaz Video 1.8.0 live patch: the installed app starts as
  `User_ - Floating License`; the patch pack applies/verifies 4 files and skips
  the absent MediaCore copy. The direct Starlight mini model download was
  live-tested with the production engine function: 3,020,624,263 bytes, 3/3
  detection files, ETag and manual-mode setting set, status
  `installed: true`, `app_ready: true`.
- Operator live test in the installed Tauri UI (2026-12-16): the Topaz page
  downloaded/installed Topaz Video 1.8.0, applied the custom patch (4/4 files)
  and completed the Starlight mini download (3/3 detection files). The UI
  status then reported the installed product, the patched state and the
  installed model.
- Tauri release build and Inno Setup 7.1.1 installer compile succeeded. The
  portable ZIP has 11 entries and `testzip` returned `None`. The UI EXE
  reports FileVersion string `4.2.2+10`; the engine/installer report
  4.2.2.10.
- A headless Chrome smoke of the demo backend rendered the Topaz page with the
  Topaz Video card, six model rows and the Topaz nav/screen active. This is not a
  live click-through of the Tauri release EXE.
- Not verified for this release: a fresh multi-GB Adobe download/install/patch
  E2E, live elevated UI click tests, a silent installer install/uninstall run,
  a full click-through of every Topaz control, and the app's
  built-in Topaz downloader in a normal desktop session.

## Checksums

- `GenP-Auto-Setup-v4.2.2.10.exe`: 75,631,355 bytes, SHA-256
  `A1B2167C532119CE68432F0A1559E7CC3579D93E4D8DED4D783C713E6676EA98`
- `GenP-Auto-v4.2.2.10.zip`: 74,735,221 bytes, SHA-256
  `FAACFFC1B9BDA1375F607685057AB277CE96E79023839A37A005C8F49D4F3AD4`
- `GenP-Auto.exe` (new UI, inside both packages): 9,572,352 bytes, SHA-256
  `6CC37CC0033D9079A7A981351FC07CC3F1035D60D6E302660A0A891E861FD5C1`
- `GenP-Auto-engine.exe` (engine/classic window, inside both packages):
  72,239,696 bytes, SHA-256
  `693EDAFDFADF9F31EF6495EFC1990CE5BFE5681C7DD2859088D2A125EEE63A8A`

## Install

Download `GenP-Auto-Setup-v4.2.2.10.exe` and run it. The installer needs no
administrator rights, installs per-user and can start the app on the finish
page. `GenP-Auto.exe` asks for administrator rights when it starts.

Prefer a portable copy? Download `GenP-Auto-v4.2.2.10.zip`, extract it to a
normal writable folder and start `GenP-Auto.exe` as administrator.

## Notes and limits

- No fresh multi-GB Adobe download/install/patch E2E, live elevated UI click
  test or silent installer install/uninstall run was performed for this
  release.
- The Topaz integration targets Topaz Video 1.8.0 only. Topaz Photo AI and
  Gigapixel AI are not listed in this release; support is deferred.
- The Topaz page was exercised through the engine and in the installed Tauri
  UI: Topaz Video 1.8.0 was installed, the custom patch was applied (4/4) and
  Starlight mini was downloaded. A full click-through of every remaining Topaz
  control (Restore, Register, manual installer, other models) was not run.
- The app's own Topaz model downloader was not retested from a normal desktop
  session; in the restricted test session its requests failed at Windows TLS.
  The direct GenP model downloader is verified independently.
