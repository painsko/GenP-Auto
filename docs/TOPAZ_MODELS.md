# Topaz AI model packages (Neuroserver)

Topaz Video 1.8.0 downloads its large local AI models (Starlight, Hyperion)
through the in-app model manager. The manager first asks the server for an
ETag and Content-Length (`CheckDownload`) and only starts the transfer after
that metadata arrives. GenP's Topaz page downloads the same public packages
directly from `video-models.topazlabs.com` and installs them into the Topaz
model store. This avoids the app's online metadata/update flow and works for
offline use.

The sources and detection paths below were taken from the QML resources
embedded in the installed Topaz Video 1.8.0 executable
(`pyrunnerBackend` / `NeuroserverPaths`). The metadata JSON files that ship in
`ProgramData` are older for some models and are not used for URLs or ETags.

## Packages

| GenP id | Topaz name | Inner folder | Size (bytes) | ETag key | Notes |
|---|---|---|---:|---|---|
| `slm` | Starlight mini | `astra` | 3,020,624,263 | `astraModelsETag` | Standard package |
| `slm-rtx` | Starlight mini (RTX 20 GB+) | `astra` | 3,089,532,204 | `astraModelsETag` | For RTX GPUs with more than 20 GB VRAM |
| `slp` | Starlight 2.6 + Starlight Fast 3 | `slp26` | 8,144,817,442 | `slpETag` | Both models share this package |
| `hdr` | Hyperion 2.5 | `hyp-2` | 7,324,577,842 | `hdrETag` | |
| `sls` | Starlight Sharp | `astrasharp` | 3,096,502,241 | `starlightSharpModelsETag` | |
| `slhq` | Starlight HQ | `astrahq` | 3,028,372,048 | `starlightHQModelsETag` | |

The exact URLs, ETags, model file names and detection-path lists are in
[Topaz/models.ini](../Topaz/models.ini). `Detect` contains the same
`models/<folder>/blob.*` paths the Topaz runtime checks for an installed
model. The ETag is a strong CDN validator owned by Topaz; the live sources
currently return ETags such as `"58c6e52e27e9bfaadcfeab52fc3d5bbd-361"` for
`astra.zip`. In `models.ini` the surrounding quotes are written as `%22`
because AutoIt's INI reader removes enclosing quote characters; the loader
decodes them again before comparing with the HTTP header and writing the
Topaz setting.

The Starlight mini variants are separate rows because 1.8.0 selects between
them from the GPU. GenP does not choose automatically: install the standard
package on normal systems and the RTX package on RTX cards with more than
20 GB VRAM. The two archives share one blob, so the `astra` folder can hold
the union if both are installed.

## Store layout

The Topaz setting `HKCU\Software\Topaz Labs LLC\Topaz Video\veaiDataFolder`
points to the model root (default
`C:\ProgramData\Topaz Labs LLC\Topaz Video\models`). Topaz detection paths are
`models/<folder>/blob.*` relative to that root, so the files are installed to
`<root>\models\<folder>\...`:

```
%ProgramData%\Topaz Labs LLC\Topaz Video\models\models\slp26\blob.*
```

Downloads and extraction use `<root>\.genp-model-cache\<id>-<etag hash>\...`
and `<root>\models` respectively. The cache is removed after success; a
`.part` file is kept if a transfer fails so curl can resume it. The ETag hash
in the cache name prevents resuming a partial file against a different
package version.

## Engine flow

`-ui-topaz-download-model <product> <model> <status-file>` (Rust action
`download-model`) performs:

1. Verify Topaz is installed and closed.
2. Check whether every detection path already exists. If so, return success
   after refreshing the app settings.
3. HEAD the pinned URL with curl and require the ETag and Content-Length to
   match `models.ini`.
4. Download to `.part` with curl (`--continue-at -` for resume), writing
   `DOWNLOAD` progress into the action status file.
5. Extract with `tar.exe` into `<root>\models`; if tar is unavailable or
   fails, fall back to PowerShell `Expand-Archive`.
6. Re-check all detection paths.
7. Write the ETag under its `etagKey` in the Topaz settings registry key and
   set `starlightMiniManuallyDownloaded` to `true`.
8. Delete the cached archive and return a final action JSON.

The app's QML only accepts a model as current when the files are present and
the ETag setting is non-empty. The manual flag makes the model manager skip
its network update checks entirely. GenP uses that mode because the direct
packages are verified by the ETag/size pinned in `models.ini` instead of the
app's online check.

If the user later wants Topaz's own model update checks back, remove the
`starlightMiniManuallyDownloaded` value (or set it to `false`).

## UI and catalogue

The Topaz page has an **AI models** section below the product cards. Each row
shows the package name, size and state (`Not installed`, `Incomplete (n/m)`,
`Files present — register`, or `Installed`). The action is disabled while
another Topaz action runs, when the product is not installed, or when the
model is installed and registered.

`models.ini` is copied with the Topaz assets by `build_release.ps1` and
included by `build_installer.ps1` / `GenP-Auto.iss`. The catalogue is pinned
to Topaz Video 1.8.0. If Topaz later changes a model URL, ETag or content,
the HEAD check fails without downloading or replacing files; update
`models.ini` for that release.

## Verification status

- `analysis/test_topaz_patch.au3` covers catalogue parsing, ETag/enables
  fields, invalid-row rejection, detection paths, and model JSON.
- The automated local HTTP fixture (`test_topaz_patch.py`) covers HEAD
  parsing, ETag/size mismatch rejection, fresh download, resumable curl
  continuation, tar extraction, detection and the registration hook. The
  harness captures the two settings (ETag key and manual-download flag)
  through a file-backed test hook so it can run without registry access;
  production still writes them to HKCU.
- Live verification (2026-12-16): the production `_TopazCliDownloadModel`
  function was run from an elevated AutoIt interpreter and installed Starlight
  mini from the pinned `astra.zip` (3,020,624,263 bytes). The HEAD ETag/size
  check passed, tar produced the three expected `astra` blobs, the Topaz
  settings received `astraModelsETag` = the pinned quoted ETag and
  `starlightMiniManuallyDownloaded` = `true`, and the action status reported
  `installed: true`, `app_ready: true` and `3/3` detection files. The compiled
  engine shell/Tauri button path was not exercised from that UAC helper (the
  engine was launched through the AutoIt interpreter instead); the compiled
  engine calls the same function from its CLI mode.
