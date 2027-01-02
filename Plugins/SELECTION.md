# Selected plugin packages (main PC)

Date: 2027-01-02. Source: the plugin list from the operator's main PC
(installed in After Effects 2026 and 2027, Adobe stock effects excluded).
The selection below is now in both catalogues as catalogue entries. Packages
without installer data or a verified patch profile are marked `Status=planned`
and show "In progress" in the Plugins tab. They have no download, install or
patch support yet and the engine refuses those actions.

- Windows catalogue: `Plugins/catalog.ini` (5 supported suites, 11 planned).
- macOS catalogue: `mac/rust/crates/genp-cli/src/plugins.rs` (3 supported
  suites, 12 planned; Red Giant is supported on Windows and planned on macOS).
- Topaz Video is not part of the Plugins tab. The Windows Topaz page covers
  Topaz Video 1.8.0 with its patch pack; macOS Topaz support is a later task.

## Mapping

| Selected package | Catalogue id | Windows | macOS |
|---|---|---|---|
| Boris FX Continuum (507 effect files) | `continuum-2027` | Supported | Supported (profile verified on a copy, no live AE render yet) |
| Boris FX Sapphire (294 effect files) | `sapphire-2027` | Supported | Supported (profile verified on a copy, no live AE render yet) |
| Red Giant Universe (106), Red Giant VFX (13), Trapcode (12), Magic Bullet (8), Maxon Studio | `redgiant-2027` | Supported (Red Giant 2027.1.0 includes all five) | Planned |
| LaForge Suite (37 effects) | `laforge-suite` | Planned | Planned |
| RE:Vision (16 effects) | `revision` | Planned | Planned |
| Video Copilot: Optical Flares | `videocopilot-optical-flares` | Planned | Planned |
| Video Copilot: FX Console (also ScriptUI panel) | `videocopilot-fx-console` | Planned | Planned |
| Deep Glow 2 | `deep-glow-2` | Planned | Planned |
| twitch | `twitch` | Planned | Planned |
| Glitchify | `glitchify` | Planned | Planned |
| Crate's Godrays | `crates-godrays` | Planned | Planned |
| Pixel Sorter 3 | `pixel-sorter-3` | Planned | Planned |
| Animation Composer 4 | `animation-composer-4` | Planned | Planned |
| Flow 1.5.2 | `flow-1-5-2` | Planned | Planned |
| Topaz Video (with Frame Interpolation) | Topaz page, not Plugins | Supported (Topaz Video pack) | Later |

The Windows catalogue already had Maxon App 2027.1.1, Red Giant 2027.1.0 and
Cinema 4D 2027.1.1; Cinema 4D was not part of this selection and stays in the
catalogue. The macOS engine has Maxon App, Sapphire and Continuum.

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

For every planned package:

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
