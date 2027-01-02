# Selected plugin packages (main PC)

Date: 2027-01-02. Source: the plugin list from the operator's main PC
(installed in After Effects 2026 and 2027, Adobe stock effects excluded).
The selection below is now in both catalogues as catalogue entries. Packages
without installer data or a verified patch profile are marked `Status=planned`
and show "In progress" in the Plugins tab. They have no download, install or
patch support yet and the engine refuses those actions.

- Windows catalogue: `Plugins/catalog.ini` (5 supported suites, 11 planned).
- macOS catalogue: `mac/rust/crates/genp-cli/src/plugins.rs` (5 supported
  suites, 10 planned; Red Giant is supported on Windows and planned on macOS).
- Topaz Video is not part of the Plugins tab. The Windows Topaz page covers
  Topaz Video 1.8.0 with its patch pack; macOS Topaz support is a later task.

## Mapping

| Selected package | Catalogue id | Windows | macOS |
|---|---|---|---|
| Boris FX Continuum (507 effect files) | `continuum-2027` | Supported | Supported (installed, arm64+x86_64 patched, arm64 live AE render and vendor-signed restore verified 2027-01-02; x86_64 static copy check) |
| Boris FX Sapphire (294 effect files) | `sapphire-2027` | Supported | Supported (installed, arm64+x86_64 patched, arm64 live AE render verified 2027-01-02; x86_64 static copy check) |
| Red Giant Universe (106), Red Giant VFX (13), Trapcode (12), Magic Bullet (8), Maxon Studio | `redgiant-2027` | Supported (Red Giant 2027.1.0 includes all five) | Planned (direct DMG pinned; Maxon App login and Red Giant Service gate) |
| LaForge Suite (37 effects) | `laforge-suite` | Planned | Planned |
| RE:Vision (16 effects) | `revision` | Planned | Planned |
| Video Copilot: Optical Flares | `videocopilot-optical-flares` | Planned | Planned (1.3.5 payload x86_64/i386 only, no arm64 slice) |
| Video Copilot: FX Console (also ScriptUI panel) | `videocopilot-fx-console` | Planned | Planned (free zip pinned; native plugin loads in user MediaCore, ScriptUI panel JSX broken upstream) |
| Deep Glow 2 | `deep-glow-2` | Planned | Supported (user-level install, patched, arm64 live AE render verified 2027-01-02; x86_64 static copy check) |
| twitch | `twitch` | Planned | Planned (payload x86_64 only, no arm64 slice) |
| Glitchify | `glitchify` | Planned | Planned (paid Gumroad, no public trial) |
| Crate's Godrays | `crates-godrays` | Planned | Planned (ProductionCrate Portal login manager only) |
| Pixel Sorter 3 | `pixel-sorter-3` | Planned | Supported (installed, patched with vendor crash fix, arm64 live AE render verified 2027-01-02; x86_64 static copy check) |
| Animation Composer 4 | `animation-composer-4` | Planned | Planned (Mister Horse Product Manager only) |
| Flow 1.5.2 | `flow-1-5-2` | Planned | Planned (Cloudflare challenge and aescripts account/Manager gate) |
| Topaz Video (with Frame Interpolation) | Topaz page, not Plugins | Supported (Topaz Video pack) | Later |

The Windows catalogue already had Maxon App 2027.1.1, Red Giant 2027.1.0 and
Cinema 4D 2027.1.1; Cinema 4D was not part of this selection and stays in the
catalogue. The macOS engine supports Maxon App, Sapphire, Continuum, Pixel
Sorter 3 and Deep Glow 2. The remaining blockers are recorded in
`docs/mac/plugins/blocked-2027.md`.

## Full selected list (65 entries)

### Big packages

- Boris FX Continuum (507 effect files)
- Boris FX Sapphire (294 effect files)
- Red Giant Universe (106 effects)
- LaForge Suite (37 effects: Crates effects, CRT Factory, VHS, Hologram, Aurora)
- Red Giant VFX: Bang, ChromaDisp, DepthGenerator, King Pin, LensDistortion, LensFlare, OpticalGlow, Primatte Keyer, Reflection, Shadow, SceneLight, SpotClone, Supercomp
- Trapcode: Particular, Form, Mir, Tao, Lux, Horizon, Geo, Echospace, Sound Keys, 3D Stroke, Shine, Starglow
- Magic Bullet: Looks, Colorista IV, Cosmo II, Denoiser III, Mojo II, Renoiser, Film, Bez Friend
- RE:Vision: Twixtor, RSMB, DEFlicker, DE:Noise, FieldsKit, RE:Fill, RE:Flex, RE:Grade, RE:Lens, RE:Map, RE:Match, REZup, ShadeShape, SmoothKit, Video Gogh, PVFeather (disabled on the main PC)

### Single plugins

- Video Copilot: Optical Flares, FX Console, Deep Glow 2
- Glitch and light: twitch, Glitchify, Crate's Godrays
- Pixel Sorter Studio: Pixel Sorter 3
- Tools: Animation Composer 4, Maxon Studio (included in Red Giant 2027)
- Only 2027: Topaz Video (with Frame Interpolation)

### Panels (CEP extensions)

- Flow 1.5.2

### ScriptUI panels

- FX Console

## Next sessions (one package per step)

For every planned package (blockers and gates: `docs/mac/plugins/blocked-2027.md`):

1. Pin the official installer: Windows and macOS URL, version, SHA-256, size
   and silent arguments.
2. Add detection (install path or uninstall entry) and the suite fields in
   `Plugins/catalog.ini` and the macOS `SUITES` table.
3. Derive a hash-gated patch profile on the main PC with the real installed
   plugin; record hashes and offsets in `PatchOp.*` / `mac/profiles/macos`.
4. Add fixture tests (Windows AutoIt harness, macOS CLI tests) and verify
   install, patch, idempotence and restore.
5. Test in a live After Effects 2026 and 2027 session. Then remove
   `Status=planned`, update `Plugins/README.md`, this file and
   `docs/mac/STATUS.md`.

Suggested order:

- Free tools first: FX Console, Animation Composer 4, Flow 1.5.2 (check if any
  patch is needed at all).
- RE:Vision bundle and LaForge Suite (one installer each, many effects).
- Video Copilot Optical Flares, Deep Glow 2, Pixel Sorter 3, twitch, Glitchify,
  Crate's Godrays.
- Red Giant 2027 on macOS: official DMG, detection, OFX/AEX/Service patches
  and a live AE test (Windows Red Giant is already supported).
- Topaz Video on macOS (separate Topaz work, not the Plugins tab).
