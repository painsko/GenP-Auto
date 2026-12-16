AHHHHHHH the version is getting longer AHHHHHH

# GenP-Auto v4.2.2.8.1

Small follow-up release, 2026-12-16. It fixes the two latest GitHub issues
and brings the portable ZIP back alongside the installer.

## Highlights

### Patch results are clear now (#3)

- **Home keeps the result of the last patch run.** The new result card says
  how many files were changed and how many still need patching, instead of
  leaving the counters as the only feedback. A run that changes nothing now
  reports `Patch finished; no files were changed and N file(s) still need
  patching.`
- **Skipped files now have a reason in the log.** The headless engine writes
  `PATCHING: <path>` for files it attempts and `SKIPPED: <path> - <reason>`
  for files that cannot be patched, such as builds without a verified
  compatibility profile. The old log only showed
  `PATCH: Patching 30 file(s)...` followed by the unchanged result.
- **Open full log now opens the real log.** It passes the combined UI log to
  the classic window with `-tab log -uilog <path>`, so the classic Log tab is
  filled and its Copy / Diagnostics buttons work. Before, it showed the empty
  in-memory "Waiting for user action" placeholder.
- Files that still need a patch stay unpatched by design when their build has
  no verified profile. The difference is that the result and the exact reason
  are now visible on Home and in the full log.

### Portable ZIP next to the installer (#2)

- `build_release.ps1` now builds both packages by default:
  `GenP-Auto-Setup-v4.2.2.8.1.exe` and `GenP-Auto-v4.2.2.8.1.zip`. Both are
  generated from the same `g_Version`. Use `-NoPortableZip` to skip the ZIP
  for a local build.
- The portable ZIP contains `GenP-Auto.exe`, `GenP-Auto-engine.exe`,
  `config.ini` and `README.md` at its root. Extract it to a writable folder,
  start `GenP-Auto.exe` as administrator, and keep the files together. It
  creates no Start Menu entries or uninstaller.

### The version got longer, and comparisons handle it

- The release version is now `4.2.2.8.1`. Engine and UI update checks compare
  numeric version parts of any length, so `v4.2.2.8.1` is correctly offered
  to users on `v4.2.2.8`, and a later `v4.2.2.9` is still newer.
- Tauri semver and Windows version resources are limited to four parts. The
  UI EXE keeps `4.2.2+8` / numeric 4.2.2.8, the engine EXE keeps 4.2.2.8,
  and the installer uses four-part numeric metadata with the longer display
  version `4.2.2.8.1`. The visible app version comes from `config.ini`.

## Verification

- `run_fast_checks.ps1 -BuildTestExe -BuildSourceExe`: 11 passed, 0 failed,
  0 skipped (50.6 s); source/config 4.2.2.8.1; Au3Check exit 0;
  `verify_cc6111.py` PASS; `check_doc_links.py` no missing links.
- Headless browser regression: failed and successful patch runs render the
  result card with the right counts; **Open full log** calls the classic Log
  tab; five-part version comparison cases pass.
- Engine regression: the classic Log tab displays a supplied combined log in
  its real edit control, including a `SKIPPED` reason.
- AutoIt version comparison test: v4.2.2.8.1 > v4.2.2.8, v4.2.2.9 >
  v4.2.2.8.1, trailing-zero equality and v4.2.2.8 < v4.2.2.8.1 all pass.
- Tauri release build and Inno Setup 7.1.1 compile succeeded; the portable
  ZIP passes `testzip`.
- No fresh multi-GB Adobe download/install/patch E2E and no live elevated UI
  click test were run for this release. A silent installer install/uninstall
  run was not repeated for this patch.

## Checksums

- `GenP-Auto-Setup-v4.2.2.8.1.exe`: 75,582,332 bytes, SHA-256
  `A39E10B10738BA8CE7C586073D9320BE743D412719BB7496545286506B12355C`
- `GenP-Auto-v4.2.2.8.1.zip`: 74,665,965 bytes, SHA-256
  `99EEDCCBE68D58D9A53712076F63D66FE06A395C789DF3ABB847EB0E2A3998DE`
- `GenP-Auto.exe` (new UI, inside both packages): 9,497,088 bytes, SHA-256
  `F80F8E3D88E1A4D01F9CFD1CAA90B3696B8883866DBDFE57A11C6D99557A2623`
- `GenP-Auto-engine.exe` (engine/classic window, inside both packages):
  72,210,512 bytes, SHA-256
  `68A23136FFEA43083593C9F2B8BBD4525607E649F2C6276540B85B8206FDD7D8`

## Install

Download `GenP-Auto-Setup-v4.2.2.8.1.exe` and run it. The installer needs no
administrator rights, installs per-user and can start the app on the finish
page. `GenP-Auto.exe` asks for administrator rights when it starts.

Prefer a portable copy? Download `GenP-Auto-v4.2.2.8.1.zip`, extract it to a
normal writable folder and start `GenP-Auto.exe` as administrator.
