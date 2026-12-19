# Topaz integration assets

This folder is the operator-visible source for the Topaz part of GenP-Auto:

```text
Topaz\
  catalog.ini        product definitions (detection names, exe names, model folders)
                     plus [Download.<product>.<version>] installer sources
  models.ini         Neuroserver AI model packages (pinned URL, ETag, size,
                     ETag settings key, inner folder and detection paths)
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
release EXEs, so the packaged app ships the catalogue, model definitions and
patch packs.

## Product catalogue

`catalog.ini` lists each Topaz product. Detection uses the uninstall-registry
display name (`Aliases`) and falls back to the standard install folders under
`Program Files\Topaz Labs LLC` and `Program Files\Topaz Labs`. `Models` names
the folder under `C:\ProgramData\Topaz Labs LLC` used for model and licence
files. `[Download.<product>.<version>]` sections add official installer
sources (`Url`, `Sha256`, `Size`, `File`); the Topaz page shows one
**Download & install** button per entry.

## Patch packs

See `patches\README.md` and `examples\video-ai\pack.ini`. The patcher never
runs commands from a manifest. It can copy a file or patch a fixed byte range
(with an expected SHA-256 and expected bytes), verifies the written SHA-256 and
keeps a backup for Restore.

## Downloads

`Download & install` on the Topaz page downloads to `Topaz\downloads`, verifies
the pinned size and SHA-256, then installs the MSI silently. If the file is
already in `Topaz\downloads` with the right hash it is reused. **Install from
file…** on a product card still installs a local Topaz `.msi`.

The shipped 1.8.0 pack is in `patches\video-ai\1.8.0`. It applies the RLM
16.1.1 checkout patch to the main app and the two plugin copies, writes the
RLM licence and adjusts the TAuth tier helper. The pack was live-tested on an
installed Topaz Video 1.8.0; the app starts with `User_ - Floating License`.

The shipped 1.8.2 pack is in `patches\photo-ai\1.8.2`. It writes the
`tpai_floating` RLM licence, applies the same checkout byte patch to
`rlm1611.dll`, and redirects the 1.8.2 installation signature verdict branch
in `Topaz Photo.exe` to the normal success cleanup. It was live-tested on an
installed Topaz Photo 1.8.2; the app starts with `User_ - floating license`,
the Pro badge and v1.8.2. Applying a changed pack restores its old backups and
reapplies automatically.

## AI model packages

`models.ini` drives the **AI models** section of the Topaz page. The packages
are the public Neuroserver downloads the Topaz 1.8.0 model manager uses.
GenP downloads and verifies them directly into the Topaz model store and
registers their ETags and Topaz's manual-download flag. See
`docs\TOPAZ_MODELS.md` in the repository for the package sources, layout and
the required registry values. Starlight mini was downloaded through this path
on 2026-12-16; the model files and both Topaz settings were verified.
