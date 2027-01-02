# Plugins catalogue

`catalog.ini` is the single source of truth for the GenP-Auto **Plugins** tab.
It defines the host selector, installable Maxon / Red Giant and Boris FX
suites, the pinned installer downloads and the hash-gated patch operations.
The engine returns it as JSON; the UI does not keep a second list.

Planned packages from the 2027-01-02 selection are listed with `Status=planned`
and a `Note=`. They have no installer fields and no patch profile. The engine
reports `planned: true` and state `Planned`; download and install refuse them
with "This plugin package is planned and not available yet." The UI shows an
"In progress" chip and disabled action buttons. See [SELECTION.md](SELECTION.md)
for the selected packages, their mapping and the next steps.

## Host compatibility sources

The `Hosts=` lists were copied from the Maxon release notes for the exact suite
version:

| Suite | Release notes | Hosts used in the catalogue |
|---|---|---|
| Maxon App 2027.1.1 | Maxon prerequisite (`Required=1`, not a plugin suite): needed for license activation | After Effects, Premiere Pro, DaVinci Resolve, Cinema 4D |
| Red Giant 2027.1.0 (includes Universe 2027.1.0) | https://support.maxon.net/hc/en-us/articles/13764887933596-Red-Giant-2027-1-0-December-9-2026 | After Effects, Premiere Pro, DaVinci Resolve, Cinema 4D |
| Cinema 4D 2027.1.1 | Maxon product installer (standalone application, listed under the Cinema 4D host) | Cinema 4D |

Other documented hosts (Autograph, Final Cut Pro, Motion, Avid Media Composer,
Unreal, Vegas Pro) are not part of the GenP-Auto host selector yet, so their
suites are not shown in the tab.

## Pinned installers

All URLs are official Maxon CDN links. The SHA-256 and byte size were measured
on the downloaded installers on 2026-12-20; all three URLs answered HTTP 200
with the pinned Content-Length on the same day.

| Suite | File | Size | SHA-256 |
|---|---|---|---|
| Maxon App 2027.1.1 | `Maxon_App_2027.1.1_Windows.exe` | 45,472,512 | `921F0BE313A8F9BC14222FEF340423A6EE1BB6C335ACE90E5EA317D6757EABB7` |
| Red Giant 2027.1.0 | `RedGiant-2027.1.0_Win.exe` | 3,794,906,616 | `61B27CAC7B9BD9488B1C6EE2206001D3C5884A177E0431307B326D97C3915679` |
| Cinema 4D 2027.1.1 | `Cinema4D_2027_2027.1.1_Win.exe` | 1,318,997,728 | `44DE4B902E8C0B8D78F23D3A70D09E64DC7CDD186E4A916479D3D68AB3C3FBCE` |
| Sapphire 2027.0.1 | `sapphire-ae-install-2027.01.exe` | 1,851,318,712 | `BA0907AF1CB41B222B4D637AD5B437D8AA1439E1685B35B42932B041933C4855` |
| Continuum 2027.0.2 | `Continuum_2027_Adobe_20_0_2_Windows.zip` | 3,710,125,195 | `816B292D1D4FDCF4A194DFBF6A1141D7E55D21380D2CE5458700992ACE0C3215` |

Silent install arguments: `--mode unattended --unattendedmodeui none`
(Maxon installer framework); Maxon App adds `--do_not_execute_maxonapp 1
--elevated 1`. The Red Giant installer exits 1 while a host application such
as Cinema 4D or After Effects is running, so the engine checks the host
processes before installing.

The two Boris FX packages come from the official public manifest checked on
2026-12-22. Sapphire and Continuum use the Adobe-host Inno installer with
`/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-`. The Continuum download is a
ZIP archive; `Archive=zip` and `InnerInstaller=BCC20_AE_WinESD.exe` make the
engine extract it with .NET `ZipFile` and run the inner installer. Both
suites target After Effects and Premiere Pro.

**Maxon App is required** (`Required=1`): without it the Red Giant plugins
report `FAILED: License needs activation. Please go to Maxon App to assign
your license.` It installs `Maxon.exe` and the Red Giant Service, which the
`maxon` profile then patches. The UI marks it with a Required badge and keeps
the Install buttons of the other suites disabled until Maxon App is installed.

## Patch profile `maxon`

Universe 2027.1.0 is installed by the Red Giant 2027.1.0 installer. There is
no separate Universe suite; do not add the old 2026.0.1 Universe installer
back, because it downgrades Universe.

The profile is shared by the three suites. It is idempotent, backs up every
changed file under `Plugins\backups\<profile>\`, stores its records in
`Plugins\plugin_states.ini`, and refuses files whose SHA-256 is not a recorded
original or patched value.

Ordered steps:

1. `maxonapp_strings`: `Maxon.exe` 2027.1.1, three `0x6E` -> `0x7A` bytes at
   `0x21d241`, `0x222051`, `0x22653e` (`maxon.net` -> `maxon.zet`).
   SHA-256 `E719B094...DC09F5` -> `E9BB25DA...F244ABB`.
2. `maxon_service`: Red Giant Service 2027.1.1 runtime patch. The licensing
   call at file offset `0xab9b80` becomes `mov eax,0` (the same prefix/postfix
   pattern as the OFX files) and `antipiracy` becomes `0ntipiracy` at
   `0xcf1fa0`. SHA-256 `99456135...FFDCD3B7` -> `86DCACAF...D18DABF0`.
   The service is stopped before writing and started again afterwards.
3. `c4d_licensetype`: every
   `%APPDATA%\Maxon\Maxon Cinema 4D*\licensetype.prf` gets license type 4
   (uint32 little endian) in its last four bytes. A `.prepatch.bak` copy is
   written before the first change.
4. `redgiant_ofx`: six Red Giant OFX binaries from 2027.1.0. The 5-byte
   `call rel32` license check is replaced by `B8 00 00 00 00` using the
   prefix/postfix pattern; original and patched SHA-256 pairs are listed in
   `catalog.ini`.
5. `redgiant_aex`: the same pattern in Red Giant / Maxon AEX folder trees.
   Files with `Topaz` or `rlm1611` in their path are skipped before reading.
   Original and patched hashes are gated for twelve known AEX builds,
   including the two Universe 2027.1.0 files that come with the Red Giant
   2027.1.0 installer (`Universe_Glow_Glow_AE_Fx.aex` and
   `Universe_Utilities_Unmult_Premium_AE_Fx.aex`).
6. `telemetry_hosts`: adds a marked block with `127.0.0.1 et.maxon.net` and
   `127.0.0.1 et-test.maxon.net` to the Windows hosts file (read-only attribute
   is restored) and flushes the DNS cache. Restore removes only that block;
   the Adobe blocklist has its own markers and is never edited by this step.

`Restore` copies the recorded backups back (or removes the telemetry block),
verifies the original hashes and clears the profile state. It refuses files
that changed since the patch was applied.

## Boris FX 2027 profiles

The `sapphire-2027` and `continuum-2027` profiles use the generic `byte_patch`
operation. It is hash-gated by the whole original and patched SHA-256, checks
the exact original bytes at the configured file offset, records a backup and
is idempotent / restorable like the Maxon profile.

- `sapphire-2027`: `sapphire_ae.dll` 140,306,432 bytes, SHA-256
  `63C81CF6...37FC6A3` -> `FF95F89A...CF9EA2`, offset `0x210BEDC`, bytes
  `0FB6F3EB0231F6` -> `BE010000009090`. This forces the local success flag in
  `licensed_for_action` after its license-manager side effects. Verified
  headlessly and with an S_Glow render in After Effects 27.0.1.
- `continuum-2027`: `Continuum_Common_AE.dll` 16,350,720 bytes, SHA-256
  `903CC054...1541B05F` -> `719CB882...E5B82C72`, offset `0x32CD80`, bytes
  `48895C242055` -> `B801000000C3` (`mov eax,1; ret` at `hasLicense`). Verified
  with a real After Effects 27.0.1 BCC Blur render through the installed
  Continuum 2027.0.2 code; the unmodified build showed the license error and
  black/red-X reference frame, while the patched build rendered the blue frame.

An `Archive=zip` installer is extracted under the Plugins root's `downloads`
directory before `InnerInstaller` is started. The archive and inner installer
path are part of the pinned catalogue entry.

The UI exposes one combined **Install** action: download the pinned installer
(if it is not on disk yet), run the silent installer (if the suite is not
installed yet) and then apply the patch profile automatically. An already
installed suite (for example after Restore) is patched in place without
downloading again. The status records each patched file's size and modification
time; a file replaced by a later installer turns the state into `Modified`
until Install patches it again.

The byte values come from the standalone Maxon tool
(`F:\Projekte\Apps\Maxon\PATCHES.md` and `HANDOFF.md`, 2026-12-20).
