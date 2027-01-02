# Mac plugin plan: download, patch, verify in After Effects

Status: in progress, 2027-01-02, branch `mac/rust-port`.
Scope: every third-party After Effects plugin package selected for the Mac
(`Plugins/SELECTION.md`, 15 catalogue suites in
`mac/rust/crates/genp-cli/src/plugins.rs`). Topaz Video and Cinema 4D
standalone are separate tasks. Target host: After Effects 2027 27.0.1.10
(arm64) on this Mac; x86_64 is tracked per package.

The vendor installer is not run. The package is downloaded, verified,
expanded, and the payload files are copied into the AE plugin locations,
patched, ad-hoc re-signed and tested in a real AE render. "Installed" below
means payload copied into place, not vendor installer executed.

## 1. Current state (2027-01-02)

| Suite id | Kind | Mac state | Download pinned | Patch profile |
|---|---|---|---|---|
| `sapphire-2027` | big bundle, 236 `.plugin` + dylib | installed, patched arm64+x86_64; arm64 live AE render passed, x86_64 static copy check 2027-01-02 | yes, official DMG | arm64 + x86_64 patterns, live-tested |
| `continuum-2027` | big bundle, dylibs + BCCPlus | installed, patched arm64+x86_64; arm64 live AE render and vendor-signed restore passed, x86_64 static copy check 2027-01-02 | yes, official DMG | arm64 + x86_64 patterns, live-tested |
| `maxon-app-2027` | required helper app | supported, copy-level only; direct ZIP pinned, installer writes system paths (not run without admin) | yes, official zip | identity strings both slices, no live launch |
| `redgiant-2027` | bundle (Universe, VFX, Trapcode, Magic Bullet, Maxon Studio) | planned; direct DMG HEAD 200 (4.5 GB), Maxon App login + Red Giant Service gate | direct URL pinned (HEAD) | Red Giant Service not derived |
| `laforge-suite` | bundle, 37 effects | planned; ProductionCrate Portal login gate | unknown | unknown |
| `revision` | bundle, 16 effects | planned; official direct URLs 403/stub | gated | unknown |
| `videocopilot-optical-flares` | single plugin | planned; 1.3.5 payload x86_64/i386 only, no arm64 slice | zip pinned | not derivable (arm64 missing) |
| `videocopilot-fx-console` | free ScriptUI panel | planned; free zip pinned, native plugin loads in user MediaCore, panel JSX broken upstream | yes, official zip | none needed; panel issue open |
| `deep-glow-2` | single plugin | installed user-level, patched, arm64 live AE render passed 2027-01-02; x86_64 static copy check | yes, official trial zip 1.1.0 | arm64 + x86_64 patterns, live-tested |
| `twitch` | single plugin | planned; 2012 payload x86_64 only, no arm64 slice | zip pinned | not derivable (arm64 missing) |
| `glitchify` | single plugin | planned; paid Gumroad USD 35, no public trial | gated | unknown |
| `crates-godrays` | single plugin | planned; ProductionCrate Portal login manager only, no payload | manager DMG pinned | unknown |
| `pixel-sorter-3` | single plugin | installed, patched with vendor crash fix, arm64 live AE render passed 2027-01-02; x86_64 static copy check | yes, GitHub asset | arm64 + x86_64 patterns, live-tested |
| `animation-composer-4` | CEP panel + presets | planned; Mister Horse Product Manager only, no payload | manager DMG pinned | unknown |
| `flow-1-5-2` | CEP panel | planned; Cloudflare challenge + aescripts account/Manager | gated | unknown |

Unprivileged install note: After Effects 2027 also loads plugins from
`~/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore` without
admin. Deep Glow 2 was installed and tested there; Pixel Sorter 3 was
re-patched in its existing user-owned `/Library` bundle directory. Blocked
package details: `docs/mac/plugins/blocked-2027.md`.

Engine and UI gaps that block every package:

- `genp-engine -ui-plugins-download` always fails with
  `DOWNLOAD_UNAVAILABLE`; there is no download stage in Rust.
- `-ui-plugins-install` only patches an already-installed suite. There is no
  expand/copy stage for DMG, PKG or ZIP payloads.
- Writes into `/Library/Application Support/...` as root need an admin
  prompt or helper with rollback. AE in `/Applications` already uses the
  staging swap from the app profile work.
- Mac profiles match byte patterns only (ad-hoc re-sign changes the file
  hash). The x86_64 slice is uncovered for every plugin profile so far.

## 2. Definition of done per package

A package moves from `planned` to supported only when all are true:

1. Direct download URL is official, plain HTTPS, no login and no browser
   challenge, and returns HTTP 200 with the pinned size and SHA-256.
2. Package is downloaded, hash checked, and payload paths and original
   hashes are recorded in `docs/mac/plugins/<id>.md`.
3. Licence model is classified: free / script panel (no patch), local
   binary check (patchable), or external licensing service (blocked or
   needs a different approach).
4. Patch profile exists in `mac/profiles/macos/<id>.ini` with unique
   patterns for arm64 (x86_64 if derivable), applied on a copy and
   re-signed with strict `codesign --verify` green.
5. Live AE test: the effect loads and renders without watermark, licence
   dialog or crash. Restore returns the original files and they load again.
6. `plugins.rs` entry has no `planned`, has download and install metadata
   if the engine supports it, and the plugin tests, catalogue test and docs
   (`Plugins/SELECTION.md`, `docs/mac/STATUS.md`, `docs/VERIFICATION.md`,
   evidence file) are updated.

## 3. Pipeline for one package (repeat in this order)

Step 1: Download research (subagent, read-only web work).
Find the official macOS installer: product page, CDN URL, version, size,
SHA-256, installer type (DMG, PKG, ZIP, script panel). Prove the URL with a
HEAD/GET and save the result. If the vendor gates downloads behind a login
or a Cloudflare challenge, record the gate, try an official trial or public
CDN, and put the package in the fallback queue. Do not block the queue.

Step 2: Download and pin.
Download to `/tmp/genp-plugins/<id>/` (never into the repo), measure size
and SHA-256, record both in the package doc.

Step 3: Payload staging without the vendor installer.
Mount DMG read-only with `hdiutil attach -nobrowse -readonly`, expand PKG
with `pkgutil --expand-full`, or unzip. List payload files, install
locations and code signatures. Run a vendor installer only with explicit
operator approval (the Maxon App installer writes system paths and creates
a service user; see `docs/mac/plugins/maxon-redgiant.md`).

Step 4: Licence model triage.
Check whether the plugin is free or a script/CEP panel (no patch expected),
whether the licence check is in the plugin binary itself, or whether it
needs RLM, iLok, an online activation or a vendor service. Write the result
and candidate binaries into the package doc.

Step 5: Binary patch research on copies (subagent, scratch only).
Work on copies under `/tmp/genp-plugins/<id>/`. Find the licence decision
function in the arm64 slice (and x86_64 if present), derive a unique
slice-relative pattern of 16 to 40 bytes, and test the replace on the copy.
Write the profile in the Mac format (`mac/profiles/macos/<id>.ini`).
Never patch `/Applications` or `/Library` from a subagent.

Step 6: Engine and catalogue wiring.
Add or update the suite in `plugins.rs` (download URL, size, SHA-256,
install/extract recipe, profile id, hosts), extend `genp-core` profile
handling if a new target base is needed, and add fixture tests in
`mac/rust/crates/genp-cli/tests/plugins_cli.rs` plus the catalogue test.

Step 7: Install, patch, re-sign, verify on the real host.
Copy the payload into the AE plugin locations (backup originals first),
apply the profile with the engine, ad-hoc re-sign with
`--preserve-metadata=flags`, verify with `codesign --verify --deep --strict`.
Restore must bring back the original and stay launchable.

Step 8: Live AE test and close-out.
Quit AE, clear CEP/plugin caches if needed, start AE 2027, apply the effect
to a solid, render one frame, and check for watermark or licence dialog.
Run the restore roundtrip. Flip the suite to supported, update the docs and
record the evidence.

Effort per package: 0.5 to 1 day download research and triage, 0.5 to 2
days binary research, 0.5 day wiring and tests, 0.5 day live test. Single
effects: 1 to 3 days. Bundles: 3 to 8 days.

## 4. Engine work packages (do first, can run in parallel)

- E1 Download stage: implement `-ui-plugins-download` in `genp-cli` with
  HTTPS, resume, size and SHA-256 check, storage under the Mac app data
  folder. Remove `DOWNLOAD_UNAVAILABLE`.
- E2 Payload stage: implement `hdiutil`/`pkgutil`/unzip handling and copy
  the payload to the recorded destinations with backup and rollback; never
  run vendor installers by default.
- E3 Elevation: admin prompt or helper for writes under `/Library` with
  rollback. Reuse the AE bundle swap for app bundles.
- E4 Process guard: refuse patch and restore while After Effects or
  Premiere Pro is running.
- E5 Tests and UI: fixture tests for external targets, download metadata,
  planned flag transition, Plugins screen strings (en, zh-CN) if new text
  is added.

## 5. Sequential queue

One package at a time on the Mac. Research and binary analysis for the next
package can run in parallel with the live test of the current one.

Wave 0 (Sapphire and Continuum arm64+x86_64 done 2027-01-02; Maxon App open):
- `sapphire-2027`: payload install, patch both slices and live S_Glow render done; x86_64 copy-checked.
- `continuum-2027`: payload install, patch both slices, live BCC Blur/BCC+
  render and vendor-signed restore done; x86_64 copy-checked.
- `maxon-app-2027`: keep as prerequisite; direct ZIP pinned, Red Giant Service analysis open.

Wave 1, panels and free tools (blocked/gated 2027-01-02):
- `videocopilot-fx-console`: free zip pinned; native plugin loads in user
  MediaCore, panel JSX broken upstream, stays planned.
- `flow-1-5-2`: Cloudflare challenge + aescripts account/Manager gate.
- `animation-composer-4`: Product Manager only, no payload.

Wave 2, single effects (2 of 6 live 2027-01-02):
- `pixel-sorter-3`, `deep-glow-2`: profiles, suite entries and arm64 live AE
  renders done; x86_64 copy-checked.
- `crates-godrays`, `glitchify`, `twitch`, `videocopilot-optical-flares`:
  blocked (account, paid-only, or x86_64/i386-only payloads, no arm64).

Wave 3, bundles (blocked 2027-01-02):
- `laforge-suite`: ProductionCrate Portal login gate.
- `revision`: official direct URLs 403/stub.

Wave 4, Red Giant 2027 (5 to 10 days):
- Red Giant 2027.1.0 Mac DMG, Red Giant Service patch, OFX/AEX bundles,
  live AE test. This is the largest single item.

Wave 5, close-out (1 to 2 days):
- Topaz Video macOS as a separate Topaz task, final catalogue and UI pass,
  full workspace tests, docs and evidence.

Selection items outside the 15 catalogue suites (Saber, Signal, Pixel
Sorter 2, Omino, FXAA, AfterCodecs, BRAW Studio, PlumePack, MoPack,
PozyTool and others) stay out until the operator adds them to the
catalogue.

Total estimate: 20 to 35 working days sequential; research subagents can
cut the calendar time for Waves 1 to 3.

## 6. Subagent rules

- One download-research subagent per package (up to 6 running), read-only
  web and repo work, returns URL, version, size, SHA-256, installer type
  and gate status.
- One binary-research subagent per package, own scratch folder under
  `/tmp/genp-plugins/<id>/`, returns pattern candidates, offsets, hashes
  and a proposed profile. No shared file edits, no system path writes.
- The main agent integrates all shared files, runs the install, patch,
  re-sign and live AE tests one by one, and records the evidence.

## 7. Risks and decision points

- Gated downloads: vendor login, trial forms or Cloudflare gates move a
  package to the fallback queue (official trial, manual browser download,
  or link-out import per `docs/PLUGIN_DOWNLOADS.md`).
- External licensing: RLM, iLok, online activation or service checks may
  have no local binary patch. Mark blocked and report instead of guessing.
- Installer side effects: never run a vendor installer unattended on this
  host; extract payloads only.
- Signing: every patched Mach-O needs ad-hoc re-sign; keep
  `--preserve-metadata=flags`, never preserve requirements.
- Intel and x86_64: derive both slices where possible; otherwise mark the
  package arm64-only.
- Legal review stays open from `plans/mac-port-rust.md` section 6.
