# YEEE HAW, NEW SUPPORTED APPS (ALSO TOPAZ PHOTO SUPPORT) ETC.

**GenP-Auto v4.2.2.13 · 19 December 2026**

This release includes the work completed since v4.2.2.12: an in-app App
support page, verified exact-build support for Acrobat 26.3.22210.0 and
Photoshop Elements 27.0.0.0, Topaz Photo 1.8.2 support, and the read-only
Adobe build probe.

## New supported apps

### Acrobat 26.3.22210.0 and NGL 1.17.0.7

- Added six exact-build profiles: four Acrobat files and two NGL helpers.
  Covered files are Acrobat.dll, acrodistdll.dll, acrotray.exe,
  AdobeCollabSync.exe, adobe_licensing_wf_acro.exe and
  adobe_licensing_wf_helper_acro.exe. Acrobat.exe is the launcher and is not a
  target file in the existing app group.
- Verified on a real install: the official package installed, the exact
  profiles patched all six files and wrote original `.bak` files, a repeat
  apply was a no-op, and a tampered copy was refused unchanged.
- Live workflow: patched Acrobat combined two generated one-page PDFs into a
  saved and reopened two-page PDF (4,786 bytes) and displayed both pages.
- Limit: the info splash may stay on `Abonnement wird abgerufen...` until it
  is closed; closing it exposes the normal Acrobat window. No Adobe sign-in was
  completed and no Genuine or license error dialog appeared. Only the six
  configured files are covered.

### Photoshop Elements 27.0.0.0

- Added the exact editor profile for `PhotoshopElementsEditor.exe` 27.0.0.0.
  The original SHA-256 is
  `A31E53818997DFB78A8E6581D32F287574BF16CB5E9F63CF0E6FEC247FB04083` and
  the patched SHA-256 is
  `1A0516A82951E63BAB76A0DD41280EC39096FA19A61541C0749F174C848114B9`.
- Copy tests passed for patch, backup, repeat, tampered-hash refusal, restore
  and re-patch.
- Live workflow: the installed editor was patched with its original `.bak`,
  signed in with the operator's Adobe ID, then created a 796x345 RGB document
  with a text layer and saved a verified 102,678-byte PSD.
- Limit: only the editor is exact-covered. Organizer, PSE UXP hub JS files and
  other helpers remain unpatched. A transient Adobe error dialog 12082
  appeared after sign-in and was gone when the editor opened; its cause was
  not investigated.

### Topaz Photo 1.8.2

- The Topaz page now lists Topaz Photo (`photo-ai`) and offers the official
  Topaz Photo 1.8.2 installer download.
- Added a three-action patch pack: the `tpai_floating` licence copy, the
  `rlm1611.dll` checkout patch, and the `Topaz Photo.exe` signature-check
  bypass required by 1.8.2. Every byte patch is gated by its exact original
  hash.
- Live verified: official install, engine apply Patched 3/3, an idempotent
  repeat, and a patched launch showing the Pro badge, `User_ - floating
  license` and `v1.8.2` without sign-in. Copy-lab: 48 checks passed, including
  restore and tampered-hash rejection.
- Limit: image processing/export, the built-in updater, uninstall, the
  Photoshop/Lightroom plugin paths and a normal-session built-in model
  download were not tested. Topaz Photo models are downloaded by its own
  installer; `models.ini` has no `photo-ai` rows and the Topaz page's AI model
  list remains Video-only.

## App support page and issue reporting

- The Tauri UI has a new **App support** screen in the Support group with an
  **App | Patch | Version** table for 30 apps: 13 Current, 1 Older only and
  16 No.
- A primary **Open an issue on GitHub** button at the top opens a prefilled
  report with fields for app/build, GenP-Auto version, what happened, and the
  Home/Log status or log. Help has matching **Report an issue** and **Open app
  support** actions at the top.
- English and Simplified Chinese text, light and dark themes, 1080x760 and
  920x640 layouts, live language switching and scroll-to-top were
  browser-tested. The page was not clicked through in a real Tauri window.

## Diagnostics and verification tooling

- Added Phase 1 of `analysis/adobe_build_probe.py`, a read-only reporter that
  combines a `-ui-scan` JSON with the reviewed app/build evidence ledger and
  explains exact, generic, profile-only and live evidence per file. It never
  changes app files; `python analysis\adobe_build_probe.py explain --scan
  <scan.json>` is the documented entry point.
- This phase adds no inspect/compare command, copy-lab runner or app smoke
  scripts.

## Version 4.2.2.13

- `g_Version`, both `config.ini` files, the installer metadata, Tauri config
  (`4.2.2+13`) and UI fallback report `4.2.2.13`.
- Installer and portable ZIP include the updated engine, UI, config, README
  and Topaz assets.
- Still a 64-bit Windows 10/11 build. No version or artifact from older
  releases is changed.

## Verification

- Strict fast checks: **24 passed, 0 failed, 0 skipped** (55.5 s);
  source/config 4.2.2.13; Au3Check exit 0; documentation link check
  40 files with no missing links.
- Release build: engine, Tauri release UI, Inno Setup 7.1.1 installer and the
  11-entry portable ZIP passed `testzip`; `release_checksums.py --check`
  passed and the GitHub asset digests match the local packages.
- Not re-run for this release: a fresh multi-GB Adobe download/install/patch
  E2E, a full interactive elevated UI click-through, interactive
  installer/uninstall prompts, and a fresh install of the final v4.2.2.13
  packages. The live Acrobat, Photoshop Elements and Topaz Photo evidence was
  recorded before final packaging on the same product source and configuration
  except for the version string.
- GitHub issue #6 remains open pending reporter confirmation. Topaz Video
  export with Starlight mini and the literal five-day AE warning test remain
  open.

## Downloads and checksums

- `GenP-Auto-Setup-v4.2.2.13.exe`: 75,665,372 bytes, SHA-256
  `A758DB9741DEBDF36C79547D4280AD34E0F038902C5E8BF86CC660BD2407B4C1`
- `GenP-Auto-v4.2.2.13.zip`: 74,764,055 bytes, SHA-256
  `1359AE80A375559D58ACC31C9B9797243D25A7CFD5C136507CAD17B1BB0E22E9`
- `SHA256SUMS.txt`: 186 bytes, SHA-256
  `44E022E267EEDE8AFFF10A9D5A15BA2E8FD9F748EB69053BE249EBBF75387BB2`
- `GenP-Auto/GenP-Auto.exe` (Tauri UI, in both packages): 9,594,880 bytes,
  SHA-256 `40F628EE6CCE4BA1E288033A1F8241D11917A59E771088ACD4F66BFD10C660CA`;
  FileVersion `4.2.2+13`.
- `GenP-Auto/GenP-Auto-engine.exe` (AutoIt engine, in both packages):
  72,244,304 bytes, SHA-256
  `B1A6EB4BB6FB4E1E13069267D2ED7215540A957A26C0715CD8DBE14DBFA8E1D4`;
  FileVersion/ProductVersion `4.2.2.13`, valid self-hash trailer and
  `requireAdministrator` manifest.

## Install

Download `GenP-Auto-Setup-v4.2.2.13.exe` and run it. The wizard needs no
administrator rights and installs per user under
`%LOCALAPPDATA%\Programs\GenP-Auto`. `GenP-Auto.exe` itself requests
administrator rights when it starts because patching and installing Adobe
apps need them.

Prefer a portable copy? Download `GenP-Auto-v4.2.2.13.zip`, extract it to a
normal writable folder and start `GenP-Auto.exe` as administrator. Keep
`GenP-Auto.exe`, `GenP-Auto-engine.exe`, `config.ini`, `Topaz\` and
`README.md` together.
