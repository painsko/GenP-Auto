# Topaz integration assets

This folder is the operator-visible source for the Topaz part of GenP-Auto:

```text
Topaz\
  catalog.ini        product definitions (detection names, exe names, model folders)
  patches\           custom patch packs (custom patch for Topaz apps)
  examples\          example pack manifest
  downloads\         downloaded Topaz installers (created at runtime; ignored)
  backups\           originals saved by the patcher (created at runtime)
  topaz_state.ini    applied-patch state (created at runtime)
```

The engine looks for this folder in this order:

1. `GENP_TOPAZ_DIR` (development and tests),
2. `Topaz` next to the engine EXE (release layout),
3. `..\..\Topaz` relative to the engine (source tree).

At build time `analysis\build_release.ps1` copies this folder next to the
release EXEs, so the packaged app ships the catalogue and patch packs.

## Product catalogue

`catalog.ini` lists each Topaz product. Detection uses the uninstall-registry
display name (`Aliases`) and falls back to the standard install folders under
`Program Files\Topaz Labs LLC` and `Program Files\Topaz Labs`. `Models` names
the folder under `C:\ProgramData\Topaz Labs LLC` used for model and licence
files.

## Patch packs

See `patches\README.md` and `examples\video-ai\pack.ini`. The patcher never
runs commands from a manifest; it copies files, verifies SHA-256 and keeps a
backup for Restore.

## Downloads

The Topaz downloader and its per-version installer sources are wired in here
once available. Until then the Topaz page supports installing a local Topaz
`.msi` file (select it in the app), applying a patch pack and restoring the
originals.
