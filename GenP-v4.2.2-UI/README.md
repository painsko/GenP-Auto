# GenP v4.2.2 - Modern UI Community Build

This build continues the GenP v4.2.1 AutoIt source line using the maintained
v4.2.2 community update set, with a redesigned interface added on top.

## Run

Keep `config.ini` and `Skull.ico` next to `GenP-v4.2.2-UI.exe` in a writable
folder. Start the EXE as administrator, press **Search**, select the wanted
files and press **Patch**.

## UI changes

- New compact 1.5 second splash screen.
- Dark title/header band with monogram logo, version and consolidated links.
- Rebuilt Main tab layout, spacing, progress bars and action buttons.
- Options tab reorganised into white cards with clearer labels.
- Tool tabs use a consistent card/action layout with tooltips.
- New **Downloads** tab in front of **Log** for the embedded Adobe app
  downloader.
- Log tab uses a monospace font and clearer Copy / Diagnostics buttons.
- The Log tab index was updated for the new tab; existing Log focus calls were
  verified.

## Creative Cloud / app compatibility

- Signature and profile set from the GenP v4.2.2 community source:
  84 target files, 82 custom pattern sets, 239 patch definitions, 11 exact
  build profiles.
- Verified against Adobe Creative Cloud Desktop **6.11.0.478.6** (the installed
  version in `patch_states.ini` is **6.11.0.479**). All relevant v4.2.2
  signatures matched the official package's `AppsPanelBL.dll`,
  `ContainerBL.dll` and `HDPIM.dll`.
- Includes the 2027 app profiles shipped with the v4.2.2 update set
  (Photoshop 2027 UXP target and AE / Premiere Pro / Media Encoder 27
  profiles).
- Adobe's live manifest is also offering a newer **6.11.1** bundle whose
  component files use the 4.9.0.515 layout. That branch is newer than the
  available v4.2.2 signature set and is **not covered** by this build. If
  Creative Cloud has already updated to 6.11.1, do not rely on this tool to
  patch the Creative Cloud shell until updated signatures are available.

## Downloading new / old apps

Open the **Downloads** tab and press **Open app downloader**. The embedded
downloader reads Adobe's live product manifest and supports current and older
versions. It was verified to list, among others:

- Photoshop 28.0.1
- After Effects 27.0.1
- Premiere Pro 27.0.1
- Media Encoder 27.0.1
- Illustrator 31.0.1

Downloads are stored in `Adobe Downloads` next to the EXE. Installing a
downloaded app needs administrator rights. The downloader itself is a console
program; follow its prompts for product code, version and language.

## Upgrading from 4.2.1

GenP 4.2.2 treats a 4.2.1 `patch_states.ini` as an older baseline. Keep your
`.bak` backups, start this build in its own folder, and allow it to create a
fresh baseline. Existing patched files can be recognised via their `.bak`
backups.

## Checks performed

- AutoIt3 syntax check (`Au3Check`): 0 errors / 0 warnings.
- Source `g_aExpectedCounts` matches the v4.2.2 config section counts:
  TargetFiles 84, RuntimeInstallers 2, FirewallTrust 36, DefaultPatterns 1,
  CustomPatterns 82, ExactBuilds 11, Patches 239.
- Every pattern named in `[CustomPatterns]` exists in `[Patches]`.
- Final EXE: PE x64, `requireAdministrator` manifest, file version 4.2.2.0,
  valid 80-byte `GENP_SELFHASH_01` trailer, embedded resources present.
- UI preview covered all nine tabs; the new Download button was exercised in a
  full-resource test build and launched the embedded downloader successfully.

SHA-256 checksums are in `SHA256SUMS.txt`.

Derived from the GenP AutoIt source and community-maintained v4.2.2 update set.
Credits: Uncia, the GenP/CGP communities, MP79/MP7909, TheMythologist and the
upstream contributors referenced in the source.
