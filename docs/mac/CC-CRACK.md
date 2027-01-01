# Creative Cloud desktop crack on macOS: research notes

Status: recon only (2027-01-01). No CC binary was patched or modified.

## Installed Creative Cloud on this Mac

| Component | Path | Version | Arch | SHA-256 |
|---|---|---|---|---|
| CC desktop app | `/Applications/Utilities/Adobe Creative Cloud/ACC/Creative Cloud.app` | 6.11.0.479 | - | - |
| AppsPanelBL | `/Library/Application Support/Adobe/Adobe Desktop Common/AppsPanel/AppsPanelBL.bundle/Contents/MacOS/AppsPanelBL` | 6.11.0.479 | arm64 | `c036b600db5e5a16f054df1c4e092e085da7897db4ea36e1a51ea09dc4d9cdf6` |
| ContainerBL | `/Library/Application Support/Adobe/Adobe Desktop Common/ADS/ContainerBL.dylib` | 6.11.0.483 | arm64 only | `8e31cb85c6076e8f8de1e7da13fc6091d35e3cfe67c2e0d1a4051324576e1ca1` |
| HDPIM | `/Library/Application Support/Adobe/Adobe Desktop Common/HDBox/HDPIM.dylib` | 6.11.0.478 | universal (x86_64 + arm64) | `9410fbf2f4bf48b9797254fb8ee447d9806a7c2196df3bd9ad2643a3da89acd2` |

All three are signed by Adobe (Team `JQ525L2MZD`) with hardened runtime, so any
patch needs an ad-hoc re-sign and preserves the entitlements. The files live
under `/Library/Application Support/Adobe`, owned by root: only root can write
them. A live test needs admin rights (`request_elevation`), stopped CC
processes and a verified `.bak` restore path.

## What the Windows GenP patches do (reference only)

Windows GenP 4.2.2 targets three 32/64-bit PE files with these profile lists
(`work/GenP-v4.2.2-UI/config.ini`):

- `appspanelbl.dll`: `Acc1`, `Acc2Entitlement`, `Acc2EntitlementWide`,
  `AccOSHook611`, `AccOSCaveA611`, `AccOSCaveB611`, `AccOSLiteral611`,
  `AccOSRdata611`, `AccOSCaveAUpgrade611`, `AccOSCaveBUpgrade611`,
  `AccOSRange611` (OS-override hooks + entitlement check).
- `containerbl.dll`: `Acc3Container`, `AccAppsPanelValidation611`.
- `hdpim.dll`: `Acc3HDPIM`, `PimCore1`, `PimCore1_v26`, `PimCore2`, `PimWF_B`,
  `PimWF_Legacy`, `PimWF_Jumper`, `PimOSRange611`.

The `Acc3*` patches rewrite a conditional jump (`0F 85 rel32`) into an
unconditional jump (`E9 rel32`), that is they force the "pass" path. The
`Acc2Entitlement*` patches flip the return value of the entitlement check
(`test eax,eax / jne` becomes `inc al / jne`), and `AccAppsPanelValidation611`
turns `test al,al / jne` into an unconditional jump. All of these are x64 PE
bytes and have no direct Mach-O equivalent (ARM64 uses different encodings and
the Mac builds are separate code).

Windows evidence for the expected effect: the patched CC shell no longer asks
for an Adobe sign-in ("Anmelden") and shows installed products as entitled.
Windows live launch of the patched 6.11.1 shell is unverified there as well
(`docs/evidence/v4.2.2.4-cc6111-live.md`).

## Mac symbols found (arm64, symtab present)

- ContainerBL (8,552 symbols): `SignInStateMachine::isUserSignedIn()`
  `@0xf93d4`, `isLoggedOutModeEnabled()` `@0xf9550`,
  `isAccessTokenExpired()` `@0xfdef4`, `ExplicitSignIn` `@0xa4b40`,
  `StartSignInWorkflow` `@0xab8bc`, `OnCCDActivationChange` `@0xa44e0`,
  `getLicensingRegistrationID` `@0xa2034`, `NGLLibHelper::getIMSAuthInfo()`
  `@0xf0214`, `ContainerClient` methods around `0x12d000`.
- AppsPanelBL (487 symbols, mostly Objective-C/JS bridge): exports only
  `_initialize` `@0xcfd4`, `_processMessage` `@0xd0b0`, `_finalize` `@0xd1cc`.
  Strings point to the licence logic: `shouldShowInAppExperience ... License
  type is %d`, `/result/licenseType`, `/result/licenseStatus`,
  `/result/overrideFBPForTrial`, `ACTIVATE_ALL_INSTALLED_PRODUCTS`,
  `AppNotEntitled`, `ACCC_PRODUCT_LICENSE_INFO`, `ACCC_DL_ENTITLEMENT`.
- HDPIM (15,860 symbols): installer/HD box code, `PIMWrapper::PIMDBCommunicator`
  (`isValidInstallStatus` `@0x18ac4c`, `isValidProcessorFamily` `@0x18ac9c`),
  `WorkFlowManager::*`, `HDPIMSession::*`, plus CryptoPP. The Windows `PimCore*`
  and `PimWF*` patches live in this layer.

## Next steps (not started)

1. Disassemble the arm64 slices with `objdump -d --start-address/--stop-address`
   and map the Windows patch sites to Mac functions by symbol and behaviour:
   - AppsPanelBL: find the entitlement / license-type handler called from
     `_processMessage` and the `shouldShowInAppExperience` licence-type check.
   - ContainerBL: check `SignInStateMachine::isUserSignedIn()` /
     `isLoggedOutModeEnabled()` and the AppsPanel validation path
     (`AccAppsPanelValidation611` equivalent).
   - HDPIM: check the PIM core install/validation workflow
     (`Acc3HDPIM` / `PimCore*` equivalent).
2. Derive same-length arm64 patches (for example `mov w0,#imm; ret; nop` or
   inverted conditional branches `b.cond` / `cbz`) and record unique 16-byte
   search patterns plus original/patched bytes in a Mac CC profile.
3. Test copy-first: dump originals with `ditto` to `/tmp`, patch copies and
   inspect with `codesign -d`/`otool`, then ask the user for the admin step
   (`request_elevation`) to patch the real files with `.bak` backups, stop CC
   processes, re-sign ad-hoc, relaunch CC and observe the panel.
4. Keep HDPIM's x86_64 slice in mind for Intel: the pattern offsets differ per
   slice.

## Open questions

- What is the Mac CC UI state today (logged out vs signed in, trial/entitled)?
  Check the Creative Cloud window and logs before and after a test.
- Does the CC desktop app itself check `SecStaticCodeCheckValidity` on its
  libraries (HDPIM imports `SecStaticCodeCheckValidity`), so an ad-hoc
  re-signature can make CC reject a patched BL library? Test before going far.
- `AppsPanelBL` is a `.bundle` extension loaded by CC; the real licensing logic
  may also sit in `Adobe Desktop Service.app` (`ADS`) or `CCXProcess`; check
  which process hosts the panel before patching.
