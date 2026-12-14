# GenP-Auto v4.2.2

GenP-Auto is the GenP v4.2.2 community build with an automated Adobe
download, install, migrate and patch workflow.

## Highlights

- **Real OVD flow fixed:** the embedded GenP v4.2.1 OVD prints `DOWNLOAD COMPLETE`
  and stages `setup.exe` + `products\driver.xml`. GenP-Auto now accepts that
  behavior and rejects `DOWNLOAD INCOMPLETE`. The newer
  `Set-up.exe` + `packages` + `resources` layout is also accepted.
- **Download progress:** the expected package size is resolved from Adobe's
  manifest, dependencies and application JSON; the progress bar shows
  downloaded/total payload bytes and is capped at 99% until completion.
- **Automatic patch after install:** after a successful install and migration,
  the new app folder is scanned and unpatched files are queued; the normal
  Patch handler starts automatically when the task dialog closes.
- **More migration rules:** Premiere Pro, Media Encoder, Audition, Illustrator
  and InDesign added; Lightroom Classic is recognised as using shared user
  folders. After Effects and Photoshop rules remain.
- **Credits:** UI redesign, automated download/install, migration,
  auto-patch integration and maintenance by **Pyno (leg1tfx)**.
- **Renamed release:** `GenP-Auto.exe`, `GenP-Auto/`, `GenP-Auto-v4.2.2.zip`.
- Fixed the clipped "Plugins, presets and migration" help text on the
  Downloads tab.

## Assets

- `GenP-Auto-v4.2.2.zip` - root-level archive with the runtime files and the
  user README (`GenP-Auto.exe`, `config.ini`, `Skull.ico`, `README.md`).
- `GenP-Auto.exe` - the release executable (`GenP-Auto/GenP-Auto.exe`).

SHA-256 of `GenP-Auto.exe`:
`b5d8de6a5e4447414cc5d04a839c46bc1f241d029aead757fb02ad6ba5e78f7f`

## Notes

- This project is provided for educational and research purposes only.
- A real After Effects 27.0.1 download (~4.66 GiB) completed with the embedded
  OVD. The silent install, migration and auto-patch sequence was fixed
  afterwards; confirm the full end-to-end run on the target machine or a clean
  VM.
- Migration rules for Premiere Pro, Media Encoder, Audition, Illustrator and
  InDesign are fixture-tested; AE/PS rules were verified against the installed
  layouts.
- The release is unsigned; Windows Defender/SmartScreen behavior is not
  assessed.

## Credits

- **Pyno (leg1tfx)** - UI, download/install automation, migration engine and
  rules, automatic patch-after-install, release and maintenance.
- **Uncia** - original GenP.
- The GenP/CGP communities, **MP79/MP7909** (Adobe Previous Version
  Downloader), **TheMythologist** and the upstream contributors referenced in
  the source.
- Unofficial community build; not affiliated with Adobe.
