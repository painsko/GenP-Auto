# Documentation index

Entry point and handoff: [../HANDOFF.md](../HANDOFF.md).

| Document | Contents |
|---|---|
| [WORKSPACE_MAP.md](WORKSPACE_MAP.md) | What exists where, source provenance, large downloads, how to tell final release from scratch. |
| [BUILD.md](BUILD.md) | AutoIt toolchain, compile command, metadata/self-hash, validation, and every build/environment trap encountered. |
| [UI.md](UI.md) | UI redesign details, code map, preview/test workflow, screenshots. |
| [COMPATIBILITY.md](COMPATIBILITY.md) | Creative Cloud 6.11.0 vs 6.11.1, package extraction, pattern-match evidence, implemented 6.11.1 fallback and its limits. |
| [DOWNLOADER.md](DOWNLOADER.md) | The embedded Adobe app downloader, the new human-friendly automated download/install flow, migration rules and open limits. |
| [VERIFICATION.md](VERIFICATION.md) | Commands, outputs, test evidence and known unverified areas. |
| [SESSION_LOG.md](SESSION_LOG.md) | Chronological record of the work, discoveries and dead ends. |
| [RELEASE_NOTES_v4.2.2.2.md](RELEASE_NOTES_v4.2.2.2.md) | Current v4.2.2.2 beta hotfix release notes and verification scope. |
| [evidence/](evidence/) | Generated check outputs (pattern matrix, source/config check, binary hashes, self-hash check, OVD help). |

Current state (2026-12-15 follow-up session): release renamed **GenP-Auto**
(`GenP-Auto/GenP-Auto.exe`, `GenP-Auto-v4.2.2.2.zip`, repository
`https://github.com/leg1tfx/GenP-Auto`); the release folder contains the
runtime files (`GenP-Auto.exe`, `config.ini`, `Skull.ico`) plus a short user
README. The v4.2.2.2 beta hotfix repairs the real install chain: after the
embedded OVD download, GenP-Auto writes the missing `Application.json` files
and packages and stages Adobe's `Set-up.exe` + `packages` + `resources`,
reusing existing v4.2.2.1 downloads. A clean Windows Sandbox run verified the
full After Effects 27.0.1 chain: fresh 4.66 GiB download, application-data and
installer-set completion, silent install and automatic patch (`AfterFXLib.dll`
matched the expected patched hash; `.bak` matched the original). Five support
files with unverified exact builds remain unchanged; the optional sandbox AE
launch check showed a DynamicLink startup error dialog; see VERIFICATION.md.
The Downloads tab's friendly selection, expected-size progress, migration and
auto-patch flow remain; Creative Cloud 6.11.1 fallback is implemented at the
binary level, while live CC and real installs of the other apps remain open.
