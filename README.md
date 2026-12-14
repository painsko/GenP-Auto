# GenP workspace (AfterEffectsTry)

This workspace holds the original GenP v4.2.1-hotfix deployment plus the completed
modernised v4.2.2-UI build and the research artefacts needed to continue with
Creative Cloud 6.11.1 and the app downloader.

## Start here

- [HANDOFF.md](HANDOFF.md) - current state, next-session tasks, constraints learned the hard way.
- [docs/README.md](docs/README.md) - documentation map.
- [GenP-v4.2.2-UI/](GenP-v4.2.2-UI/) - release folder: EXE, config, icon, checksums, screenshots, README.
- [GenP-v4.2.2-UI.zip](GenP-v4.2.2-UI.zip) - the same release as an archive.
- [work/GenP-v4.2.2-UI/](work/GenP-v4.2.2-UI/) - the buildable v4.2.2 source, resources and build output.

## Status at 2026-12-14

Completed:

- Clean upstream v4.2.1-hotfix and community v4.2.2 source obtained and preserved.
- AutoIt 3.3.16.1 toolchain installed under `tools/`.
- UI redesigned (splash, header, tabs, options cards, tooltips, new Downloads tab).
- Final x64 release built and verified with resources, metadata and the self-hash trailer.
- Creative Cloud 6.11.0.478.6 / 6.11.0.479 signature compatibility verified against the official package.
- App downloader wired into the UI and exercised in a full-resource test build.
- 2027 app versions confirmed available through the downloader (e.g. Photoshop 28.0.1, After Effects 27.0.1).

Not implemented yet - deferred by the operator to the next session:

- Creative Cloud **6.11.1** patch signatures (components 4.9.0.515). Public sources checked so far do not contain them.
- Downloader UX: normal users should not have to know raw SAP codes such as
  `PHSP`/`AEFT`; show human-readable app names (Photoshop, After Effects, ...)
  and automate the console/download steps.
- Automated flow that installs apps into `C:\Program Files\Adobe` and migrates
  plugins/presets from older versions.

## Original workspace files

These were present before the agent work and were left untouched:

- `GenP-v4.2.1.exe`
- `config.ini`
- `patch_states.ini`

The old root `config.ini` is a 4.2.1 config; the new release carries its own
4.2.2 `config.ini`. Do not mix the old `patch_states.ini` into the new tool
folder without accepting the upgrade prompt.

## Notes

- This is not a git repository yet. The next session is instructed to initialize
  a local git repository first; see the "First step in the next session" section
  in [HANDOFF.md](HANDOFF.md).
- Large research downloads live under `analysis/_downloads/`, extracted reference
  repositories under `analysis/reference/`, and scratch/test builds under `work/`.
- See [docs/WORKSPACE_MAP.md](docs/WORKSPACE_MAP.md) for a complete inventory.
