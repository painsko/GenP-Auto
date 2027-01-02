# macOS plugins 2027: blocked, gated or unusable packages (2027-01-02)

Status: research complete for the remaining Wave 1 to Wave 4 packages.
Work ran without admin: no vendor installer was executed and no system path
was written. Scratch artefacts stayed under `/tmp/genp-plugins` and were
removed afterwards. All unlisted packages remain `planned` in the macOS
catalogue; no patch profile is claimed without a payload.

## Unprivileged AE finding

After Effects 2027 also scans
`~/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore` for
plugins. This path is user-writable, needs no admin prompt and was verified
with `PixelSorter3.plugin` (live render) and `FXConsole.plugin` (Plugin
Loading.log shows `LoadPluginList` / `Loading` for the bundle). It is the
supported test/install path when admin is not available. ScriptUI panels in
`~/Library/Preferences/Adobe/After Effects/27.0/Scripts/ScriptUI Panels` were
not registered by AE in this test.

## Blocked or unusable packages

| Package | Evidence | Blocker |
|---|---|---|
| `videocopilot-fx-console` | Official zip via `https://videocopilot.net/dl/saxT2sTajf`: `FXConsole_1.0.7_Installer_Mac_2026.zip`, 3,842,795 bytes, SHA-256 `387c1516408c77946262a0e1a944ed29c0d12300898ed622903a5bc534e9e0fd`. Payload: `FXConsole.plugin` (universal signed, Team `462FK78NZ8`, binary SHA-256 `f7c7220a...`, bundle ID `net.videocopilot.FXConsole`) and `FX Console.jsx` (4,084 bytes, SHA-256 `a2ff167e...`). Installer `scripts.vcpack` contains the same JSX unchanged; it does not ship or generate the `icons` folder or the referenced `button0Hex`..`button4Hex` variables. | Free, no patch needed. Native plugin loads from the user MediaCore folder, but the dockable ScriptUI panel fails statically (undefined globals, missing icons); AE did not register the panel script. The native shortcut could not be verified by script; vendor installer was not run. Remains planned. |
| `twitch` | `CS6-CC_Mac_Twitch.zip`, 1,205,606 bytes, SHA-256 `7e6333ae151eab3012d1d45de6b2dc973dca2c4fe12987f03ade4b0e283a6436`. Plugin binary 1,336,984 bytes, SHA-256 `ff25218a...`, x86_64 only, `LC_VERSION_MIN_MACOSX 10.5`, links Carbon and `libstdc++.6.dylib`. | AE 2027 has only an arm64 slice, so the x86_64-only plugin cannot load even under Rosetta. No patch derived; no trial/licence strings found. |
| `videocopilot-optical-flares` | `OpticalFlaresInstaller_1.3.5_Mac.2.zip`, 39,290,458 bytes, SHA-256 `2d809d43...`; inside DMG `OpticalFlaresInstaller_1.3.5_Mac.dmg`, 40,253,396 bytes, SHA-256 `71afd322...`. `OpticalFlares64.plugin` is x86_64 only (SHA-256 `dcd75a86...`); `OpticalFlares32.plugin` is i386 only. | No arm64 slice; AE 2027 arm64 cannot load it. Licence strings (`OpticalFlaresLicense.lic`, `No valid Optical Flares license detected`) were noted but no patch was derived. |
| `crates-godrays` | `ProductionCrate-Portal-2.4.27-universal.dmg`, 176,593,354 bytes, SHA-256 `64685a1f...`; Electron app `com.productioncrate.loginmanager` with `app.asar` 37,388,195 bytes, SHA-256 `646658de...`. No `.plugin`/`.aex`/`.bundle`/`.jsx` payload in the DMG; JS uses login tokens and `rest.productioncrate.com` `download-plugin`. | Account login required; package is only a manager/downloader, no static payload or profile derivable. |
| `animation-composer-4` | `MisterHorseProductManager_3.8.1.dmg`, 14,171,794 bytes, SHA-256 `22832e44...`; app `com.misterhorse.ProductManager` 3.8.1, main binary SHA-256 `dcf47423...`. No plugin, panel or preset payload; strings reference `UnifiedPluginInstallerAgent` and product downloads. | Manager/account-gated; DMG contains no Animation Composer payload. |
| `revision` | Official RE:Vision Effections 2611 URL `https://revisionfx.s3.amazonaws.com/wp-content/uploads/EFXN26AEInstaller.dmg` returns 403 AccessDenied; redirect `https://files.revisionfx.com/EFXN26AEInstaller.dmg` returns a 5-byte `stub`. Older 2609 / Twixtor 8 links are 403 or 404. | Vendor download gate; no payload available, no profile derived. |
| `laforge-suite` | No direct package URL; official pages require ProductionCrate Portal account login. Same Portal DMG as above is only the Electron manager. | Account-gated; no payload available. |
| `glitchify` | Gumroad product page: price USD 35, `free_trial: null`, no demo/trial link; compatibility CS6+. | Paid product without public trial; no payload available. |
| `flow-1-5-2` | aescripts trial/product URLs return HTTP 403 with `cf-mitigated: challenge`; trial distributed through aescripts Manager with an account. | Cloudflare challenge and account/Manager gate; no payload inspected. |
| `redgiant-2027` | Direct DMG `https://mx-app-blob-prod.maxon.net/mx-package-production/installer/macos/maxon/redgiant/releases/2027.1.0/RedGiant-2027.1.0_Mac.dmg` returns HTTP 200, 4,545,009,738 bytes (not downloaded in this pass). Universe 2026.0.1 Mac DMG is 2,242,249,023 bytes, also direct. | Managed and licensed through Maxon App / Red Giant Service and a MyMaxon account; 4.5 GB package not downloaded, no service patch derived. See `maxon-redgiant.md`. |
| `maxon-app-2027` | Direct ZIP `https://mx-app-blob-prod.maxon.net/mx-package-production/installer/macos/maxon/maxonapp/releases/2027.1.1/Maxon_App_2027.1.1_Mac.zip` returns HTTP 200, 46,008,343 bytes, SHA-256 `d2269bb8160412155a7c979f467336c0730f97379d7fd04bdc865f79118c895a`; DMG also HTTP 200, 46,503,080 bytes. | Existing identity-string profile on copies (`mac/profiles/macos/maxon-redgiant-2027.ini`); installer writes `/Applications/Maxon.app`, `/Library/...` and launch daemons, so it was not run without admin. `genp-engine` still has no external Maxon install path. |

## Notes

- The FX Console download was made with the official public redirect and the
  DMG was mounted read-only; it was never executed.
- No third-party mirrors were used for blocked packages.
- `maxon-redgiant.md` holds the existing Maxon App copy-level patch record and
  the cleanup notes from the earlier installer test.
