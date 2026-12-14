# GenP workspace (AfterEffectsTry)

This workspace holds the original GenP v4.2.1-hotfix deployment plus the
modernised v4.2.2-UI build, the Creative Cloud compatibility research and the
follow-up implementation of Creative Cloud 6.11.1 support and automated app
download/install/migration.

## Start here

- [HANDOFF.md](HANDOFF.md) - current state, remaining work, constraints learned the hard way.
- [docs/README.md](docs/README.md) - documentation map.
- [GenP-v4.2.2-UI/](GenP-v4.2.2-UI/) - release folder: EXE, config, icon, checksums, screenshots, README.
- [GenP-v4.2.2-UI.zip](GenP-v4.2.2-UI.zip) - the same release as an archive.
- [work/GenP-v4.2.2-UI/](work/GenP-v4.2.2-UI/) - the buildable v4.2.2 source
  (`GenP-v4.2.2.au3` + included `GenP-adobeApps.au3`), resources and build output.

## Status at 2026-12-14 (follow-up session)

Completed:

- Local git repository initialized (`main`, baseline commit `bce97ae`, no remote).
- Clean upstream v4.2.1-hotfix and community v4.2.2 source obtained and preserved.
- AutoIt 3.3.16.1 toolchain installed under `tools/`.
- UI redesigned (splash, header, tabs, options cards, tooltips, automated Downloads tab).
- Final x64 release built and verified with resources, metadata and the self-hash trailer.
- Creative Cloud 6.11.0.478.6 / 6.11.0.479 signature compatibility verified against
  the official package.
- Creative Cloud 6.11.1 (component 4.9.0.515) fallback implemented: version-
  specific `Acc2`/`Acc3` keys and SHA-256 original/patched profiles for
  AppsPanelBL, ContainerBL and both HDPIM variants. Verified at binary level;
  live shell not tested.
- Downloads tab now uses human-readable app names, versions from Adobe's live
  manifest and language selection; hidden download with progress/cancel;
  silent install through Adobe's staged `Set-up.exe`; automatic After Effects /
  Photoshop plugin and preset migration with backup/skip logging.
- Fixed decorative card/header labels swallowing mouse clicks: the Downloads
  dropdowns and the three top-right header links are clickable; verified with a
  real-mouse regression test.
- UI polish: header links are underlined with tooltips, and the one-time
  "Before You Update" notice now uses the dark brand header, a white card and
  modern buttons, centred on the main window.
- Browser links now open through the normal desktop shell token when GenP runs
  elevated, avoiding the Chromium/Brave `0x80000003` crash caused by launching
  the browser from an administrator process.
- Manifest parse test, hidden download start/cancel test, migration fixture
  test and UI combo/migration-button tests passed.

Not covered / remaining:

- Complete real multi-GB app download and a real Adobe app installation could
  not be exercised because the OVD's fixed installer-set IPFS gateway timed out
  on this network. The OVD's installer-set fetch must succeed for a full install.
- No live Creative Cloud 6.11.1 or 6.11.0 shell test was possible in this
  environment.
- Migration rules currently exist only for After Effects and Photoshop.
- Patching of newly installed apps is manual (Search -> Patch on Main tab).

## Deliverables

- Release folder: `GenP-v4.2.2-UI/`
- Release EXE: `GenP-v4.2.2-UI/GenP-v4.2.2-UI.exe`
  - size 72,154,704 bytes
  - SHA-256 `e28ec83bc5871eea43f5738b33721a2413c4d410f6cfdd0bd0fefd53263d9241`
  - x64, admin manifest, self-hash trailer valid
- Release archive: `GenP-v4.2.2-UI.zip`
- Buildable working tree: `work/GenP-v4.2.2-UI/`
- Docs: `docs/` and this file.

## Original workspace files

These were present before the agent work and were left untouched:

- `GenP-v4.2.1.exe`
- `config.ini`
- `patch_states.ini`

The old root `config.ini` is a 4.2.1 config; the new release carries its own
4.2.2 `config.ini`. Do not mix the old `patch_states.ini` into the new tool
folder without accepting the upgrade prompt.

## Notes

- The workspace is a local git repository (`main`). Reproducible downloads,
  extracted packages, third-party references, the AutoIt toolchain and scratch
  test builds are ignored via `.gitignore`; see [docs/WORKSPACE_MAP.md](docs/WORKSPACE_MAP.md).
- Large research downloads live under `analysis/_downloads/`, extracted
  reference repositories under `analysis/reference/`, and scratch/test builds
  under `work/` (all ignored except the buildable release source tree).
