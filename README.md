# GenP-Auto (AfterEffectsTry workspace)

**Repository:** https://github.com/leg1tfx/GenP-Auto  
**Release:** https://github.com/leg1tfx/GenP-Auto/releases/tag/v4.2.2
**Maintainer / credits:** UI redesign, automated Adobe download/install,
migration rules, automatic patch-after-install and maintenance by **Pyno**.

This workspace holds the original GenP v4.2.1-hotfix deployment plus the
GenP-Auto v4.2.2 build (based on the GenP v4.2.2 community update set), the
Creative Cloud compatibility research, automated Adobe app download/install,
plugin/preset migration and automatic patching of newly installed apps.

## Start here

- [HANDOFF.md](HANDOFF.md) - current state, remaining work, constraints learned the hard way.
- [docs/README.md](docs/README.md) - documentation map.
- [GenP-Auto/](GenP-Auto/) - release folder with only what is needed to run the
  tool: EXE, config, icon (docs, checksums and screenshots stay in the repo).
- [GenP-Auto-v4.2.2.zip](GenP-Auto-v4.2.2.zip) - the same release as an archive.
- [work/GenP-v4.2.2-UI/](work/GenP-v4.2.2-UI/) - the buildable source
  (`GenP-v4.2.2.au3` + included `GenP-adobeApps.au3`), resources and build output.

## Status

Completed:

- Local git repository (`main`) with remote `origin`
  (`https://github.com/leg1tfx/GenP-Auto.git`) and published GitHub release
  `v4.2.2`; release naming **GenP-Auto** (`GenP-Auto.exe`, release folder
  `GenP-Auto/`, archive `GenP-Auto-v4.2.2.zip`).
- AutoIt 3.3.16.1 toolchain installed under `tools/`.
- UI redesigned (splash, header, tabs, options cards, tooltips, Downloads tab).
- Creative Cloud 6.11.0.478.6 / 6.11.0.479 compatibility retained.
- Creative Cloud 6.11.1 (component files 4.9.0.515, HDPIM HDCore 4.3.0.256)
  implemented as a version-specific fallback. Verified at binary/hash level; no
  live shell test yet.
- Downloads tab with human-readable app/version/language selection,
  **Download && install**, **Download only**, **Refresh list**, **Open folder**,
  **Console**, **Migrate plugins && presets**, **Open migration log**.
- Real Adobe OVD behavior handled: the GenP v4.2.1 OVD prints
  `DOWNLOAD COMPLETE` and stages `setup.exe` + `products\driver.xml` (not
  `DOWNLOAD COMPLETE - VERIFIED` / `Set-up.exe` + `packages` + `resources`).
- Overall download progress: expected size is resolved from Adobe's manifest,
  dependencies and application JSON; progress is calculated from the payload
  bytes in the workspace and capped at 99% until completion.
- Automatic patch after install: after a successful install and migration, the
  new app folder is scanned, unpatched files are queued, and patching starts
  automatically on the Main tab after the task dialog is closed.
- Migration rules for After Effects, Photoshop, Premiere Pro, Media Encoder,
  Audition, Illustrator and InDesign; Lightroom Classic uses shared user
  folders and needs no per-version migration. New rules tested with synthetic
  fixtures.
- Credits for Pyno in the UI (header, splash, info list, diagnostics) and in
  the release documentation.
- Final x64 release built and verified:
  - `GenP-Auto/GenP-Auto.exe`
  - size 72,163,408 bytes
  - SHA-256 `b5d8de6a5e4447414cc5d04a839c46bc1f241d029aead757fb02ad6ba5e78f7f`
  - x64, admin manifest, self-hash trailer valid
  - release config and icon packaged; docs, checksums and screenshots stay in
    the repository
- Release zip `GenP-Auto-v4.2.2.zip` contains only the runtime files
  (`GenP-Auto.exe`, `config.ini`, `Skull.ico`) and validates with
  `zipfile.testzip()`. Documentation, checksums and screenshots stay in the
  repository (`docs/`, `work/screenshots/`).

Not covered / remaining:

- A real After Effects 27.0.1 download (~4.66 GiB) completed with the embedded
  OVD. The automatic silent install, migration and auto-patch path was fixed
  afterwards; a full automated download -> install -> migrate -> patch run
  should still be confirmed end-to-end on the target machine.
- No live Creative Cloud 6.11.1 or 6.11.0 shell test was possible here.
- Migration rules for the additional apps (Premiere Pro, Media Encoder,
  Audition, Illustrator, InDesign) are fixture-tested, not verified against
  every real installed layout; AE/PS rules were verified against the installed
  layouts.
- Patching of newly installed apps is automatic in the flow, but App builds
  without a known patch profile will simply remain unpatched with the normal
  Search/Patch status messages.

## Deliverables

- Release folder: `GenP-Auto/` (runtime files only: EXE, config, icon)
- Release EXE: `GenP-Auto/GenP-Auto.exe`
  - size 72,163,408 bytes
  - SHA-256 `b5d8de6a5e4447414cc5d04a839c46bc1f241d029aead757fb02ad6ba5e78f7f`
  - x64, admin manifest, self-hash trailer valid
- Release archive: `GenP-Auto-v4.2.2.zip` (same three runtime files)
- Buildable working tree: `work/GenP-v4.2.2-UI/`
- Docs: `docs/`, `HANDOFF.md`, this file.

## Original workspace files

These were present before the agent work and were left untouched:

- `GenP-v4.2.1.exe`
- `config.ini`
- `patch_states.ini`

They are local-only: large binaries (this EXE, the release EXE and the release
ZIP) are untracked and git-ignored; the release binaries are published as
GitHub Release assets.

The old root `config.ini` is a 4.2.1 config; the release carries its own 4.2.2
`config.ini`. Do not mix the old `patch_states.ini` into the new tool folder
without accepting the upgrade prompt.

## Notes

- The workspace is a local git repository (`main`). Reproducible downloads,
  extracted packages, third-party references, the AutoIt toolchain, scratch
  test builds and Adobe installer downloads are ignored via `.gitignore`; see
  [docs/WORKSPACE_MAP.md](docs/WORKSPACE_MAP.md).
- Scratch/test builds under `work/` were removed; the scripts under `analysis/`
  recreate them. The release folder and root binaries are untracked.
- Large research downloads live under `analysis/_downloads/`, extracted
  reference repositories under `analysis/reference/`, and scratch/test builds
  under `work/` (all ignored except the buildable release source tree).

## Credits

- **Pyno (leg1tfx)** - UI, automated download/install, migration engine and
  rules, automatic patch-after-install, release and maintenance.
- **Uncia** - original GenP.
- The GenP/CGP communities, **MP79/MP7909** (embedded Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
