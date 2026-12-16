# Third-party plugin downloads: feasibility and design

Status: design draft, not implemented in v4.2.2.8.1.

The short version: **yes, selectable and automatically downloadable plugin
packs fit the current architecture.** The hard part is not the download
button. It is sourcing, hosting, verifying and maintaining packages, and
picking one installation/crack method per plugin. A generic "crack any
plugin" engine is not realistic. A curated catalogue of prepatched packages
with per-plugin install recipes is.

## What the code already gives us

GenP-Auto has most of the transport and UI plumbing a plugin store needs:

- **UI and engine bridge** — Tauri commands call the elevated AutoIt engine
  through `-ui-*` CLI flags and JSON result/status files. A plugin screen can
  follow the same pattern as the app scan/install screens.
- **App and host discovery** — the scan knows installed Adobe app groups and
  their files; `_MigrateAppInfo` in `includes/migration.au3` already holds
  the install naming for After Effects, Photoshop, Premiere Pro, Media
  Encoder, Audition, Illustrator, InDesign and Lightroom Classic.
- **HTTPS download and SHA-256 checks** — the installer-set path writes a
  hidden PowerShell download script, runs it with
  `_DlRunHiddenCapture`, and verifies the result with `_DiagnosticSHA256`.
  The same primitives handle plugin packages.
- **Archives and elevated installation** — packages can be ZIP archives
  extracted with .NET `ZipFile`; copy installs need the already-required
  administrator context, and installer packages can be launched with their
  vendor silent switches.
- **Migration rules** — existing rules already show where third-party plugin
  folders live for each host and how to preserve files on newer versions.
  They currently copy user-installed plugins; they do not download them.
- **Logging and progress** — engine task output, per-file logs and the task
  dialog are reusable. The new plugin flow should write the same kind of
  per-file result lines so failures are diagnosable.

Missing pieces: a plugin catalogue, a package format, a host/version
compatibility table, install recipes, uninstall/rollback, a download queue and
a UI screen.

## What "cracked" means here

There is no single third-party plugin licence check. Packages will fall into
different groups:

- **File-copy plugins** — a `.aex`, `.8bi`, `.aip`, `.prm`, preset or script
  folder. A prepatched package is a normal file copy.
- **Installer-based plugins** — normal EXE/MSI installers with a patched file
  or licence file. They need the vendor's silent switches and a post-install
  verification step.
- **Deep licence systems** — some plugins use dongles, iLok/PACE, RLM/FlexNet,
  CodeMeter, online activation or vendor services. These cannot generally be
  handled by copying a file or by one generic patch. They need a prepared
  package that already deals with that protection, if one exists.
- **Free plugins** — no crack needed, but the same catalogue can install and
  update them.

Because each vendor changes binaries and installers independently, the
current GenP-Auto approach (a generic pattern engine for Adobe files) does not
transfer to third-party plugins. Per-plugin patch engines would mean
reverse-engineering every protected plugin and rerunning that work for every
update. The practical model is a curated **pre-cracked package**.

## Recommended product model

Start with curated plugin packs, not with an automatic cracker.

1. A catalogue lists supported plugins, pinned versions, hosts, sizes,
   SHA-256 hashes and install recipes.
2. The user selects one or more plugins in a **Plugins** screen.
3. The engine checks that a compatible Adobe host is installed, downloads the
   package, verifies its hash, backs up affected files, installs it, verifies
   the result and records the installed version.

The app does not need to understand how each package was cracked. It treats a
package as a signed/hash-pinned installer artifact and follows a small,
explicit recipe. That keeps the engine stable while the catalogue evolves.

### UI

A separate **Plugins** entry in the left navigation fits better than mixing
plugins into the Adobe **Install** wizard. The initial screen only needs:

- plugin cards with name, vendor, supported host and version, version, size
  and installed/available state;
- checkboxes and **Install selected**;
- an **Installed** filter and maybe an uninstall action later;
- a progress/result card or reuse the existing install status area;
- a link to the full plugin log.

The same card model as Home (selectable cards, app icons, checkmarks) would
fit the existing visual language.

### Catalogue and package format

A versioned JSON catalogue can be fetched over HTTPS and cached under the UI
cache directory. Example shape:

```json
{
  "schema": 1,
  "plugins": [
    {
      "id": "example-plugin",
      "name": "Example Plugin",
      "vendor": "Vendor",
      "version": "1.2.3",
      "hosts": ["AEFT"],
      "host_versions": ">=27 <28",
      "size": 12345678,
      "sha256": "0123456789abcdef...",
      "url": "https://example.invalid/packages/example-plugin-1.2.3.zip",
      "install": {
        "type": "copy",
        "files": [
          {
            "from": "payload/Example.aex",
            "to": "{AEFT}\\Support Files\\Plug-ins\\Example\\Example.aex"
          }
        ]
      },
      "detect": {
        "files": ["{AEFT}\\Support Files\\Plug-ins\\Example\\Example.aex"]
      }
    }
  ]
}
```

The pack itself can stay simple:

```text
example-plugin-1.2.3.zip
  manifest.json
  payload/
    Example.aex
    ...
```

Useful catalogue fields:

- `hosts`: host SAP codes such as `AEFT`, `PHSP`, `PPRO`, `ILST`, `LTRM`.
- `host_versions`: a simple numeric range checked against the installed host.
- `url` + `sha256` + `size`: package integrity and progress.
- `install.type`: start with `copy`; add `installer` with exact silent
  switches later.
- `files` / `from` + `to`: copy destinations with host-path tokens such as
  `{AEFT}` / `{PHSP}`.
- `detect`: files/hashes that prove whether the plugin is installed and at
  which version.
- `backup` / `rollback`: which existing files are saved before overwriting.
- `extract`: optional subfolder inside the archive, useful for repacks that
  wrap an installer.
- `notes` / `source`: where the package came from and what was changed.

Keep recipes dumb: no arbitrary PowerShell from the catalogue, only known
actions (`copy`, `installer`, `unzip`, `registry` maybe later). That limits
what a compromised catalogue entry can execute.

### Engine flow and CLI

A new engine module (for example `includes/plugin-store.au3`) can own:

- `_PluginCatalogFetch` / `_PluginCatalogParse`
- `_PluginDetect(host, plugin)`
- `_PluginInstall(pluginIds, statusFile)` — queue, download, verify, extract,
  backup, install, verify, log
- `_PluginRemove(pluginId)` later

Suggested UI CLI modes, following the existing `-ui-*` model:

```text
-ui-plugin-catalog <out.json>
-ui-plugin-install <status.json> <plugin-id> [<plugin-id> ...]
```

Each status JSON has `done`, `ok`, `phase`, `message` and per-plugin details,
so the Rust bridge can poll it like `install_status`. Rust commands can be
thin wrappers; the engine must keep owning the download/install logic because
it already runs elevated and has the path helpers.

Start with sequential installs. A download queue with resume, pause and
parallel downloads can come later; it is not needed for an MVP.

## Host and version checks

The plugin catalogue must not guess Adobe versions. Resolve the installed host
with the same install discovery used by the scan/migration code:

- After Effects 2027 → `AEFT` root under `Program Files\Adobe`;
- Photoshop → `PHSP`; Premiere Pro → `PPRO`; Media Encoder → `AME`;
- Illustrator, InDesign, Audition, Lightroom Classic as their SAP codes.

A plugin should be **unavailable** (not just fail during install) when its host
is missing or its host-version range does not match. That avoids downloading a
large package only to discover that it targets Premiere 26 and the machine has
Premiere 27.

Also check the host's architecture/edition where needed and block installs
while the host is running if the plugin files would be in use. Close-host
confirmation can reuse the existing Adobe-process check.

## Rollback and uninstall

Every plugin pack needs a reversible install even in the MVP:

- before copying, save replaced files under a plugin-specific backup folder;
- record installed files and the installed version in a small state JSON/INI;
- on copy/verification failure, restore the previous files;
- provide uninstall from the UI (or at least a documented manual folder
  removal) after files are closed;
- never overwrite an existing file with no backup unless the package is
  explicitly a files-only add-on.

Do not reuse `patch_states.ini` for plugin ownership. Adobe patch state and
plugin installation state have different lifecycles and failure modes.

## Hosting and content decisions

This is the part that needs an operator decision before coding starts.

- **Don't scrape random download sites.** Links die, CAPTCHA/ad walls break
  automation, and you cannot hash-pin a package that changes silently.
- **Host the packs somewhere you control** (private server, private repo
  assets, or a signed object store). A public GitHub release containing
  cracked commercial plugins is a high risk for takedown and for other people
  redistributing the repository's contents.
- Decide whether the catalogue itself is public or private. Even a public
  catalogue that links to prepatched commercial plugins can be a problem.
- Pin exact versions and keep old packages available for rollback. A plugin
  update that requires a newer Adobe host is a catalogue change, not an app
  update.
- Give every package a provenance note: vendor installer version, source,
  what was patched, and which Adobe build it was tested on.

If the operator wants to distribute the plugin store to the community, the
catalogue/packages may need to be separate from the main public GenP-Auto
repository, similar to how the installer-set asset lives on a release rather
than in the source tree.

## Risks and limits

- **Security**: prepatched packages are third-party binaries that run with
  administrator rights. Pin hashes, review packages before publishing, and
  keep a rollback path. Do not auto-update untouched packages from an
  unsigned catalogue.
- **Compatibility**: Adobe updates and plugin updates break install paths and
  licence checks. Each pack needs an exact host range and a test matrix.
- **Installer variety**: silent switches, per-machine/per-user installs,
  services, drivers and reboots vary. Start with copy-only packs.
- **DRM**: dongle/online-activation plugins may not be crackable locally at
  all. Mark them unsupported instead of promising every plugin.
- **Size**: plugin packs can be hundreds of MB to several GB. Reuse the
  download progress, free-space and cleanup patterns already in the installer
  flow.
- **Support load**: every runtime change produces support questions. A clear
  "Unsupported host build" state and a per-plugin log line are cheaper than
  debugging user reports after the fact.

## Suggested phases

1. **Decide targets** — pick 2–3 simple copy-install plugins for one host
   (After Effects is the easiest starting point), decide where packs will be
   hosted and how they will be selected/testing.
2. **Packaging format** — define the catalogue schema and pack manifest, write
   the packaging tool/checklist and produce one fixture pack.
3. **Engine MVP** — catalog fetch/cache, SHA-256 verification, ZIP extract,
   host detection, copy with backup, verify, result JSON, CLI mode.
4. **UI** — Plugins screen, selection, install button, progress/result, log
   link; demo backend fixtures.
5. **Installer-type packs** — silent install/verify/uninstall recipes for
   plugins that cannot be copy-installed.
6. **Hardening** — catalogue signing, package version constraints, uninstall
   UI, update checks, per-host compatibility matrix.

Roughly, the copy-only MVP is a modest feature: one engine module, two or
three Rust commands, one frontend screen and tests. The ongoing cost is plugin
packaging and validation, not the transport. A generic per-plugin cracker
would be a much larger, open-ended reverse-engineering project and should not
be promised.

## Open decisions for the operator

- Which hosts/plugins are the first targets?
- Where will the packages live (private server, private repo, or another
  storage)?
- Should the plugin catalogue be public while packages are private?
- Is the MVP copy-only, or should installer-based plugins be supported from
  the start?
- Should the Plugins screen be part of the main GenP-Auto UI or a separate
  companion tool?
