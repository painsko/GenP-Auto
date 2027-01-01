# Mac Port and Rust Unification Plan

Status: draft for decision, 2027-01-01. Phase 0 result: arm64 gate passed on
After Effects 2027 27.0.1.10 (see docs/mac/PHASE-0.md).
Scope: macOS port of GenP-Auto and a single Rust engine shared with Windows.
Assumption: one experienced Rust developer full-time, familiar with macOS
internals; ranges are person-days excluding legal review and Adobe app
acquisition.

## 1. Verdict

- A Mac port is feasible for scan, patch, backup/restore, config, state and
  plugin/preset migration. It is not a build of the existing engine. AutoIt
  runs on Windows only, so the engine has to be reimplemented for macOS.
- The Tauri 2 shell and web UI carry over. The Rust host is small and mostly
  reusable. Windows-only screens (WinTrust, Hosts, Firewall, Proxy, AGS, the
  classic AutoIt window) need macOS equivalents or must be hidden.
- The existing patch profiles are Windows PE data (113 CustomPatterns,
  38 ExactBuilds, 248 Patches). They cannot be reused for Mach-O builds. Every
  Mac app/version needs new reverse engineering of its licence checks.
- Rust is the right target for unification. Build one `genp-engine` crate with
  platform modules and keep the existing `-ui-*` JSON contract. That lets the
  Tauri host stay almost unchanged while the engine underneath is swapped.
- Do not start with a full rewrite. Run a 1 to 2 week Mac feasibility spike
  first (patch Photoshop on Apple Silicon, re-sign, launch). It is a hard
  go/no-go gate.

### Estimate summary

| Outcome | One developer | Two developers |
|---|---|---|
| Mac feasibility spike (one app, patch + re-sign + launch) | 5 to 10 days | not useful to parallelize |
| Mac patch-only MVP (3 to 4 apps, no downloader) | 8 to 12 weeks | 6 to 8 weeks |
| Mac feature parity incl. helpers, Topaz, plug-ins | 5 to 8 months | 3 to 5 months |
| Unified Rust engine, Windows parity first | 6 to 10 months | 4 to 6 months |
| Full unified Windows + macOS product | 10 to 16 months | 6 to 10 months |

The Mac research part is the least predictable. Adobe release cadence and
binary changes dominate the schedule, not line count. All ranges are planning
estimates, not commitments, and exclude ongoing profile maintenance after
release.

## 2. Evidence from the current codebase

Measured on 2027-01-01:

| Layer | Size | Portability to macOS |
|---|---|---|
| AutoIt engine (`work/GenP-v4.2.2-UI/`, 20 modules) | ~20,300 lines, 2,610 KB | Not portable. Rewrite only. |
| Tauri host (`ui/src-tauri/src/`) | ~1,430 lines Rust | Mostly reusable, needs platform split and engine swap. |
| Web UI (`ui/web/`) | ~11,000 lines JS/CSS/HTML | Reusable. Hide or adapt Windows-only screens. |
| Patch profiles (`config.ini`, `patch-profiles.au3`) | 64 KB config + 987 lines | Data format reusable. All entries are Windows-specific. |
| Verification (`analysis/`) | Python fixtures and tests | Reusable as behavior spec for the Rust rewrite. |

Engine module sizes (lines): download-install 2,577, ui-classic 2,002,
patch-engine 1,932, plugins 1,745, topaz 1,745, entrypoint 1,384,
config-state 1,349, system-cleanup 1,310, ui-cli 1,004, patch-profiles 987,
popup-wintrust 795, popup-hosts 772, popup-firewall 756, migration 612,
popup-proxy 411, popup-ags 375, update-check 283, diagnostics 256, plus small
helpers.

Windows coupling found in the engine: 161 WinAPI/registry/process/shell
call sites across all modules. Examples: `RegRead`/`RegWrite` for Adobe and
autostart state, `WinVerifyTrust` and Image File Execution Options for
WinTrust, `schtasks` and `sc.exe` for services and tasks, `certutil`, `netsh`,
`ipconfig`, `cmdkey`, `taskkill`, `MoveFileExW`, `ProcessList`, and direct
`DllCall` into `user32`, `kernel32`, `dwmapi`, `wininet`. Patching targets
are Windows PE files and UXP JavaScript. None of that exists as-is on macOS.

## 3. What a Mac port requires per capability

| Capability | Windows today | macOS requirement | Risk |
|---|---|---|---|
| Scan/status | PE version info, hashes, profile lookup | Mach-O slices, bundle Info.plist versions, hashes | Low |
| Patching | AOB/byte patterns on PE, UXP JS | New patterns per app and architecture; UXP JS likely reusable | High, research-bound |
| Re-signing | Not needed | Ad-hoc `codesign` after every patch, preserve entitlements, re-verify | High |
| Backup/restore | `.bak` next to files | Same, plus signature state | Low |
| Config/state | `config.ini`, `patch_states.ini` | Reuse; add platform-scoped Mac profiles | Low |
| Migration | Presets/plug-ins under `%APPDATA%` | Different paths (`~/Library/Application Support`, `~/Library/Preferences`) | Medium |
| Elevation | `requireAdministrator` manifest | Privileged helper or `osascript` admin prompt; no UAC equivalent | Medium |
| Distribution | Inno Setup, ZIP, unsigned | Developer ID, hardened runtime, notarization, DMG, universal binary | Medium |
| Adobe downloads/installs | OVD, manifest, silent installer | Different Mac installers/payloads; OVD is Windows-only | High, defer |
| Topaz | Installer, registry, models | Mac installers and paths differ; patch points unknown | Medium/High |
| Maxon/Red Giant/Boris | Installer, service patch, registry | Mac services/plug-ins likely different; unknown | Medium/High |
| Hosts/proxy/firewall/WinTrust | Windows APIs and tools | `/etc/hosts`, `networksetup`/`scutil`, `pf`; WinTrust has no equivalent | Medium, mostly optional |
| Update check | GitHub releases | Reuse | Low |

macOS-specific facts that shape the plan:

- Modified Adobe binaries fail their original code signature. They must be
  ad-hoc re-signed (or otherwise re-signed) before they launch, and hardened
  runtime/entitlements may need care. This is a mandatory engine stage, not an
  afterthought. See the code-signing note for [Tauri macOS
  distribution](https://v2.tauri.app/distribute/sign/macos/).
- Apple Silicon requires signed code; universal builds contain arm64 and
  x86_64 slices that can differ. Profile research must cover both.
- Direct distribution needs Developer ID signing and notarization; unsigned
  builds are blocked by Gatekeeper. App Store distribution is not an option
  for a tool that modifies other apps.
- The wider Mac ecosystem uses other tools for this job (for example Zii or
  Cmacked), and GenP is documented as Windows-only. That confirms feasibility
  of Mac patching in general, not reuse of these profiles.

## 4. Target architecture for Rust unification

Created on branch `mac/rust-port` in `mac/rust/` so the Windows tree stays
untouched. It can become the shared `engine/` once Windows migrates.

```
mac/rust/
  crates/genp-core/        domain: config, state, INI, profiles, scan, patch, backup, migration
  crates/genp-platform/    OS boundary: paths, privileges, codesign, process, system
  crates/genp-cli/         binary genp-engine implementing the existing -ui-* contract
  (planned) crates/genp-platform-windows/  WinAPI, registry, services, PE
  (planned) crates/genp-platform-macos/    codesign, Mach-O, LaunchServices, /etc/hosts
ui/src-tauri/              Tauri commands, thin engine invocation
```

Rules:

1. The engine keeps the current `-ui-*` flags and JSON result files. The host
   contract stays stable, so UI work continues in parallel.
2. On macOS the Tauri app can call the engine as a sidecar first and link it
   in-process later. Do not couple domain logic to Tauri.
3. Keep `config.ini` and `patch_states.ini` readable on Windows. Put Mac
   profiles in separate platform-scoped files (for example
   `profiles/macos/`) so the asserted Windows counts (113/38/248) do not
   change and Mac research cannot break Windows tests.
4. Use existing Python/AutoIt fixtures and recorded outputs as the spec.
   Port behavior, not syntax. Add Rust golden tests per migrated operation.
5. During migration keep AutoIt as the Windows default behind a feature flag;
   switch each capability only after parity tests pass.

Suggested crates: `goblin` or `object` for PE/Mach-O, `sha2`, `serde`,
`reqwest`, `plist`, `windows` for WinAPI, `security-framework` and
`core-foundation` for signing/privileges, `tar`/`zip` for archives.

## 5. Phased roadmap

### Phase 0: Mac feasibility spike (5 to 10 days)

Goal: prove one patched Mac app launches.

- Pick Photoshop 2027 (or the current stable) on Apple Silicon and Intel.
- Inspect the bundle, locate the licence check, derive one pattern set.
- Patch a copy, ad-hoc re-sign, preserve entitlements, launch with SIP on.
- Document pitfalls: helpers, frameworks, UXP files, signature invalidation.
- Exit: repeatable script patches, signs and launches one app on both
  architectures. Otherwise stop and record a no-go.

### Phase 1: Rust core and Mac host skeleton (10 to 15 days)

- Create the workspace, `genp-core`, platform traits, Mac platform module.
- Port config, state, logging and profile loading.
- Build Tauri for macOS (universal), point engine discovery at the Rust
  engine, hide Windows-only screens.
- Exit: app builds, starts, reads config, returns empty scan.

### Phase 2: Mach-O scan, patch, backup, re-sign (15 to 25 days)

- Mach-O section and slice scanning, pattern matching, UXP JS patching.
- Backup/restore, hash ledger, idempotence, status classification.
- Codesign adapter, verification, failure recovery.
- Exit: fixture tests pass; repeated patch is a no-op.

### Phase 3: Profiles for the first apps (10 to 20 days)

- Photoshop, Illustrator, Premiere Pro, maybe After Effects, current builds.
- Exact-build and generic profiles, per architecture.
- Exit: 3 to 4 apps verified live on both architectures.

### Phase 4: Migration and parity of remaining cross-platform features
(10 to 15 days)

- Plug-in and preset migration to `~/Library` paths.
- Options, logs, diagnostics, update check.
- Exit: parity tests for migrated screens.

### Phase 5: Packaging and distribution (5 to 10 days)

- DMG, universal binary, Developer ID, hardened runtime, notarization,
  stapling, Tauri updater.
- Exit: fresh Mac installs, opens and updates without Gatekeeper warnings.

Phase 0 to 5 yields the Mac patch-only MVP at 8 to 12 weeks for one
developer. This is the milestone worth approving now.

### Phase 6: Optional macOS system helpers (15 to 25 days)

- `/etc/hosts` blocklists via a privileged helper, network proxy settings,
  process restart and cleanup. Firewall/WinTrust have no direct equivalent.
- Exit: each helper has restore and verification.

### Phase 7: Adobe downloads and installs on macOS (20 to 40 days, high risk)

- Investigate Mac package formats and scripts; the OVD path is Windows-only.
- Likely outcome: keep Mac at "install via Creative Cloud, then patch".
- Exit (if pursued): one app downloaded and installed silently, verified.

### Phase 8: Topaz and plug-ins on macOS (20 to 40 days per family)

- Investigate Mac installers, paths, services and patch points.
- Exit: per family, install/restore/patch verified live.

### Phase 9: Move Windows engine to Rust (6 to 10 months)

- Migrate capability by capability: config/state, scan/patch, migration,
  downloads, Topaz, plug-ins, system helpers, diagnostics.
- Keep AutoIt default until Rust passes the same fixtures and live checks.
- Exit: Rust engine on Windows passes the full fast suite and release checks.

### Phase 10: Remove the AutoIt path (5 to 10 days plus soak time)

- Delete the fallback, update docs, installer, CI and checksums.
- Exit: one engine codebase for both platforms.

Parallelism: Phase 0 and 1 can overlap with 2 developers (Mac host and core
port). Phase 9 can run in parallel with Phases 6 to 8. At most 2 developers
give useful speedup; patch-profile research does not parallelize well beyond
one profile engineer per app.

## 6. Go/No-Go criteria for Phase 0

Proceed only if all are true:

1. One Mac Adobe app can be patched, re-signed and launched on Apple Silicon
   with SIP enabled, repeatably from a script.
2. The change is contained to a small, identifiable pattern set that can be
   re-derived when Adobe ships a new build.
3. Intel works or a clear fallback is defined.
4. Backup and restore returns the original app to a launchable state.
5. Legal review approves distribution of the tool.

## 7. Risks and mitigations

- Patch research fails or is unstable: Phase 0 gate; budget profile work as
  an ongoing cost, not one-time.
- Signature/hardened runtime breakage: dedicated codesign stage, entitlement
  preservation, live test matrix on both architectures and two macOS versions.
- Gatekeeper blocks users: Developer ID and notarization from day one of
  external beta.
- Elevation: use a small privileged helper with explicit user consent.
- Scope creep: keep downloads/installer, Topaz and plug-ins out of the MVP;
  gate them on separate spikes.
- Dual-engine drift: the Rust CLI contract and shared fixtures are the
  guardrail; only start the Windows migration with a full parity budget.
- Legal exposure: patching and distributing such a tool violates Adobe terms
  and may raise circumvention concerns. Reuse of profile data across
  platforms is not a legal shield.

## 8. Recommendation

1. Approve Phase 0 only (5 to 10 days) as a time-boxed spike.
2. In parallel, decide on Rust unification in principle and start the
   workspace plus CLI contract in Phase 1.
3. Do not budget a line-by-line AutoIt port and do not promise Mac downloads,
   Topaz or plug-ins before their own spikes.
4. Treat the Mac MVP (8 to 12 weeks) and the unified Rust engine (10 to 16
   months total for one developer) as separate decisions with separate gates.
