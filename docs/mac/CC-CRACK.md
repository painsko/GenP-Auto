# Creative Cloud desktop crack on macOS: research notes

Status: arm64 analysis done, candidate ContainerBL patches copy-tested (patch +
ad-hoc re-sign + strict verify). No live test; the real files under
`/Library/Application Support/Adobe` were not modified.

## Installed Creative Cloud on this Mac

| Component | Path | Version | Arch | SHA-256 |
|---|---|---|---|---|
| CC desktop app | `/Applications/Utilities/Adobe Creative Cloud/ACC/Creative Cloud.app` | 6.11.0.479 | - | - |
| AppsPanelBL | `/Library/Application Support/Adobe/Adobe Desktop Common/AppsPanel/AppsPanelBL.bundle/Contents/MacOS/AppsPanelBL` | 6.11.0.479 | arm64 | `c036b600db5e5a16f054df1c4e092e085da7897db4ea36e1a51ea09dc4d9cdf6` |
| ContainerBL | `/Library/Application Support/Adobe/Adobe Desktop Common/ADS/ContainerBL.dylib` | 6.11.0.483 | arm64 only | `8e31cb85c6076e8f8de1e7da13fc6091d35e3cfe67c2e0d1a4051324576e1ca1` |
| HDPIM | `/Library/Application Support/Adobe/Adobe Desktop Common/HDBox/HDPIM.dylib` | 6.11.0.478 | universal (x86_64 + arm64) | `9410fbf2f4bf48b9797254fb8ee447d9806a7c2196df3bd9ad2643a3da89acd2` |
| AppsPanelIL | `/Library/Application Support/Adobe/Adobe Desktop Common/AppsPanel/AppsPanelIL.dylib` | (not analysed) | - | - |

All are signed by Adobe (Team `JQ525L2MZD`) with hardened runtime
(`flags=0x10000(runtime)`), no entitlements embedded in the three BL binaries.

## Verified runtime facts (read-only checks: ps, lsof, ACC.log, codesign)

- The licence/sign-in logic runs in **Adobe Desktop Service (ADS)**, the
  LaunchAgent `com.adobe.AdobeDesktopService` (`/Library/LaunchAgents/com.adobe.AdobeDesktopService.plist`,
  `RunAtLoad=false`). ADS pid 7138 had loaded `ContainerBL.dylib`,
  `AppsPanelBL.bundle` and `AppsPanelIL.dylib` via `lsof`.
- `HDPIM.dylib` is **not** loaded by ADS at rest; it is the on-demand installer
  layer (HDBox/HD workflows).
- The Creative Cloud UI is a CEF web app (log component `ACHP`, `CCAppsUI`,
  `CCDContainer`), logged to `~/Library/Logs/CreativeCloud/ACC/ACC.log` together
  with ADS (`ADCS`, `c3containerBL`). At the time of analysis the UI process was
  not running, only ADS.
- Current login state from ACC.log:
  `SignInStateMachine | Inside isUserSignedIn | DT found. User is signed in`
  (a device token exists). `ProductsAppsBL` resolves product licence status
  (`ResolveAllProducts: Resolved license status of products`) and pushes
  `ACCC_PRODUCT_LICENSE_INFO` to the UI. `CCH_LiveType` logs
  `failed to download entitlement file` every 17 minutes.
- **Library validation blocker:** ADS has hardened runtime and its entitlements
  are only `com.apple.application-identifier`, `com.apple.developer.aps-environment`,
  `com.apple.developer.team-identifier`, `com.apple.security.application-groups`,
  `com.apple.security.cs.allow-jit`. It does **not** have
  `com.apple.security.cs.disable-library-validation`. An ad-hoc re-signed
  `ContainerBL.dylib` (TeamIdentifier `not set`) will therefore be rejected by
  ADS at `dlopen` unless ADS itself is ad-hoc re-signed with
  `com.apple.security.cs.disable-library-validation=true` added. This applies to
  every patched BL library. Any live test needs that step plus admin rights.
- No self-signature checks in ContainerBL/AppsPanelBL: no `Sec*` imports.
  HDPIM imports `SecRequirementCreateWithString` and
  `SecStaticCodeCheckValidity` (called at `0xecfd0`/`0xecfe4`); it validates
  external code objects (string `File details for %s: Code signature check of
  "%s" failed: %s`) and does not verify its own image.

## Windows GenP patches (reference only)

Windows GenP 4.2.2 targets three PE files (`work/GenP-v4.2.2-UI/config.ini`):

- `appspanelbl.dll`: `Acc1`, `Acc2Entitlement`, `Acc2EntitlementWide`,
  `AccOSHook611`, `AccOSCaveA611`, `AccOSCaveB611`, `AccOSLiteral611`,
  `AccOSRdata611`, `AccOSCaveAUpgrade611`, `AccOSCaveBUpgrade611`,
  `AccOSRange611` (OS-override hooks + entitlement check).
- `containerbl.dll`: `Acc3Container`, `AccAppsPanelValidation611`.
- `hdpim.dll`: `Acc3HDPIM`, `PimCore1`, `PimCore1_v26`, `PimCore2`, `PimWF_B`,
  `PimWF_Legacy`, `PimWF_Jumper`, `PimOSRange611`.

The `Acc3*` sites turn a conditional jump (`0F 85 rel32`) into an unconditional
jump (`E9 rel32`); `Acc2Entitlement*` flips an entitlement check return
(`test eax,eax / jne` → `inc al / jne`); `AccAppsPanelValidation611` turns
`test al,al / jne` into an unconditional jump. All are x64 PE bytes; none map
byte-for-byte to the arm64 Mach-O builds. Windows live launch of the patched CC
shell is unverified there as well (`docs/evidence/v4.2.2.4-cc6111-live.md`).

## Candidate patches: ContainerBL 6.11.0.483 arm64 (copy-tested, not live-tested)

The container has full local symbols (objdump resolves `SignInStateMachine::*`,
`NGLLibHelper::*`, `PanelsBLManager::*`, etc.), so the sign-in state machine is
directly addressable. All three sites are forced-return stubs that overwrite the
first 8 bytes (function prologue) with `mov w0,#imm; ret`:

| Candidate | Symbol | File offset | Original (8 bytes) | Patched (8 bytes) | Search len / hits |
|---|---|---|---|---|---|
| `CC611UserSignedIn` | `SignInStateMachine::isUserSignedIn()` | `0xf93d4` | `FF C3 00 D1 F4 4F 01 A9` (`sub sp,sp,#0x30; stp x20,x19,[sp,#0x10]`) | `20 00 80 52 C0 03 5F D6` (`mov w0,#1; ret`) | 40 B / 1 |
| `CC611AccessTokenNotExpired` | `SignInStateMachine::isAccessTokenExpired()` | `0xfdef4` | `FF C3 00 D1 F4 4F 01 A9` | `00 00 80 52 C0 03 5F D6` (`mov w0,#0; ret`) | 32 B / 1 |
| `CC611LoggedOutModeOn` (optional) | `SignInStateMachine::isLoggedOutModeEnabled()` | `0xf9550` | `FF 43 06 D1 FC 6F 16 A9` (`sub sp,sp,#0x190; stp x28,x27,[sp,#0x160]`) | `20 00 80 52 C0 03 5F D6` (`mov w0,#1; ret`) | 32 B / 1 |

Rationale and caveats:

- `isUserSignedIn()` calls `NGLLibHelper::hasDeviceToken()` (`0xef4a0`); with a
  token it returns 1 (logs `DT found. User is signed in`), otherwise it falls
  through other token checks to `mov w0,#0` (`0xf9520`). Forcing `w0=1` makes
  every caller (9 call sites in ContainerBL) treat the user as signed in.
- `isAccessTokenExpired()` compares the stored expiry (fields `+0x478`/`+0x480`)
  against current time and a token counter (`+0x208`/`+0x488`) and returns
  `cset w19, hi`. Forcing `w0=0` reports an always-valid token.
- `isLoggedOutModeEnabled()` reads feature flags `ccd.fw.loggedOut.mode` /
  `ccd.fw.loggedOut.enabled` through `UserContextDataHandler::isLoggedOutFeatureEnabled`
  (`0x1158f4`) and the cohort list; forcing 1 enables logged-out mode. This
  contradicts the signed-in candidates; keep it as a separate experiment.
- None of these is a proven equivalent of the Windows `Acc3Container` /
  `AccAppsPanelValidation611` sites. They target the sign-in state machine, not
  the FFC/NGL entitlement data that decides whether a product shows as
  entitled. Use only with the live test below.

Copy test (in `/tmp/cc-work`, original untouched):

- Applied all three patches to a copy of `ContainerBL.dylib`; pre-sign patched
  sha256 `4493907506b2e9bd876afd0c70d985878651ab218c984ba391f5d96bed285f85`.
- `codesign --force --sign - --timestamp=none --preserve-metadata=flags ContainerBL-patched.dylib`
  → `valid on disk`, `satisfies its Designated Requirement`,
  `flags=0x10002(adhoc,runtime)`, `TeamIdentifier=not set`.
- Post-sign patched sha256 `8e1eb18fc0cdb3ed5c37c52d214c1c6e37b782aa4a9971a99266a73f824995f0`.
- Patterns and hashes are recorded in `mac/profiles/macos/creative-cloud-611.ini`.
  That file is a research record: `genp-engine` cannot scan it yet (path is
  outside any `.app` bundle and `classify_app()` does not map
  "Adobe Desktop Service").

## Unmapped: AppsPanelBL 6.11.0.479 (arm64, stripped)

- 4.4 MB, 3 exported symbols only: `_initialize` `@0xcfd4`, `_processMessage`
  `@0xd0b0`, `_finalize` `@0xd1cc`. The rest is a stripped C++/ObjC generated BL
  runtime (JavaScriptCore bridge imports; 889k disassembly lines).
- Licence strings found in `__cstring`: `shouldShowInAppExperience | %s_%s |
  false | License type is %d` `@0x39b321`, `/result/licenseType` `@0x39a065`,
  `/result/licenseStatus` `@0x39a07a`, `AppNotEntitledDialog` `@0x378579`,
  `ACTIVATE_ALL_INSTALLED_PRODUCTS` `@0x39df23`, `ACCC_PRODUCT_LICENSE_INFO`
  `@0x37ffb7`, `licenseDataFetched` `@0x38ac9b`, `isTrialExpired` `@0x390fd2`.
- Xrefs to the `shouldShowInAppExperience` format string at `0x2ee20` and
  `0x2efd4` (in logging helpers around `0x2eda0` / `0x2ef4c`); the helper
  `0x2ed0c` calls the singleton getter `0xc4c34` and `0xd05f4`, then either
  tail-calls `0x2388c` or returns 1. Not confirmed as the entitlement predicate.
- `ContainerBL` has a related message handler `ProductLaunchHandler::execute`
  (around `0x5bcc0`) that checks `ApplicationContext::isEntryPresentInMaskedPanelList`
  (`0x20000`) and logs `AppsPanel is hidden or masked on the machine, workflow
  is not valid for the user` (`0x22159f`, xref `0x5bf24`) before returning
  status 8. It is a masked-panel check, not clearly the Windows
  `AccAppsPanelValidation611` site.
- Next step for AppsPanelBL: dynamic tracing (LLDB breakpoints on
  `_processMessage` / licence-string xrefs) in a test session, or a longer
  static session. No candidate patch was derived here.

## Unmapped: HDPIM 6.11.0.478 (universal)

- Symbols exist for `PIMWrapper::PIMDBCommunicator::isValidInstallStatus`
  (`0x18ac4c`), `isValidProcessorFamily` (`0x18ac9c`), `WorkFlowManager::*`,
  `HDPIMSession::*` plus CryptoPP. The Windows `Acc3HDPIM`/`PimCore*`/`PimWF*`/
  `PimOSRange611` sites were not mapped. HDPIM is not loaded for the Apps panel
  display at rest, so it is lower priority for "CC shows products as entitled".
- Its x86_64 slice was not analysed.

## Live test plan (requires user admin approval; NOT run)

Prerequisites: admin rights to write `/Library/Application Support/Adobe`, quit
Creative Cloud / ADS / Creative Cloud Helper, and accept that CC may refuse to
start if the signature chain is wrong. Keep backups of every changed file.

1. Stop CC: quit Creative Cloud, `launchctl bootout gui/$(id -u) com.adobe.AdobeDesktopService`
   (or kill ADS + Creative Cloud Helper). Confirm with `pgrep -fl "Adobe Desktop Service|Creative Cloud"`.
2. Back up (root): `ContainerBL.dylib`, `AppsPanelBL.bundle`, `HDPIM.dylib`,
   `Adobe Desktop Service.app` to a scratch dir outside `/Library`.
3. Apply candidate patches to a copy, verify the three offsets, then install
   the patched `ContainerBL.dylib`; add `com.apple.security.cs.disable-library-validation`
   (`<true/>`) to the ADS entitlements plist, ad-hoc re-sign ADS with
   `codesign --force --sign - --timestamp=none --preserve-metadata=flags --entitlements <plist> "Adobe Desktop Service.app"`,
   and re-sign `ContainerBL.dylib` (and later AppsPanelBL/HDPIM when patched).
4. Restart ADS (launch Creative Cloud.app). Check `Console`/ACC.log for
   library-validation errors and whether `isUserSignedIn` logs change; inspect
   the Apps panel state.
5. Rollback: restore the backups, `codesign --force --sign - --timestamp=none`
   is not needed for restored originals (original Adobe signatures return with
   the bytes); restart ADS and confirm CC starts.

Open risks: ADS re-signed ad-hoc loses its Apple Developer identity (aps
environment push, Gatekeeper) — local launch still works if no quarantine bit;
CC may also verify ADS/library signatures through other helpers; the candidate
patches may not change entitlement display at all because FFC/NGL entitlement
data comes from Adobe's servers and the signed-in device-token state.

## Open questions

- What is the Mac CC UI state today (logged out vs signed in, trial/entitled)?
  ACC.log says device token found → signed in. To see the "no sign-in prompt"
  effect the test must start from a signed-out state or clear the device token
  (only in a controlled test copy/profile).
- Does ADS reject ad-hoc `ContainerBL.dylib` even with the added ADS
  entitlement (e.g. because another helper also validates)? Needs the live test.
- `AppsPanelBL` real licensing logic (stripped BL runtime) is the hardest part;
  consider LLDB tracing of `_processMessage` message names and licence string
  xrefs in a live session.
- `AppsPanelIL.dylib` was not analysed (likely Inter-app/Install panel).
- HDPIM x86_64 slice for Intel.
