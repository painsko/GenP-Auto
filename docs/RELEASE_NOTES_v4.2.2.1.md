# GenP-Auto v4.2.2.1 (beta hotfix)

Beta hotfix for the v4.2.2 line. It makes the manual installer fallback
visible and clearer when Adobe's automatic silent installation fails.

## Highlights

- **Visible manual installer fallback:** the Downloads tab now has a card
  titled **Automatic install failed? Run the installer yourself** with a
  **Run installer manually** button. The tab description also points to it.
- **Better install-failure dialog:** when the automatic install exits with an
  Adobe error code, the dialog lists running Adobe programs, shows the setup
  path and the manual steps, and offers **Run installer manually** before it
  closes. The Downloads tab keeps the instruction in its last-result line.
- **Manual start:** the button finds the selected app/version's complete
  installer set (or the newest `Adobe Downloads\Install_*` folder), warns about
  running Adobe applications, and starts `setup.exe` (or `Set-up.exe`) in its
  normal window. No multi-GB re-download is needed.
- **Version handling:** the tool version is now `4.2.2.1`; patch-state version
  comparison supports four-part versions (`4.2.2.1` is newer than `4.2.2`).
- **Release tooling:** `analysis\build_compile.ps1` reads `g_Version` from the
  source for the EXE metadata, and `analysis\package_release.py` names the ZIP
  from the same version.
- Documentation and preview screenshot (`work/screenshots/downloads_manual.png`)
  updated.

## Assets

- `GenP-Auto-v4.2.2.1.zip` - runtime files plus the user README
  (`GenP-Auto.exe`, `config.ini`, `Skull.ico`, `README.md`).
- `GenP-Auto.exe` - the release executable.

SHA-256:

- `GenP-Auto.exe`:
  `2BC184323E525BC57E9D5AFBB165957400B2D9DEFDFD10C708FACBDC781D57D0`
- `GenP-Auto-v4.2.2.1.zip`:
  `1F2ED4608E64095F2A71EDB699E421B6FE12F0B762618C6F8E388FC55089A794`

## Notes

- This is a pre-release/beta hotfix. The stable `v4.2.2` release remains
  available.
- The manual-install button was verified in a preview build (layout plus the
  "no installer set" path). A real Adobe installer launch from the button with
  all Adobe applications closed is still pending confirmation.
- The downloader behavior and patch profiles are unchanged from v4.2.2.
- This project is provided for educational and research purposes only.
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
