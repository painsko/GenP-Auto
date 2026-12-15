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
| [RELEASE_NOTES_v4.2.2.3.md](RELEASE_NOTES_v4.2.2.3.md) | Current v4.2.2.3 beta release notes. |
| [evidence/](evidence/) | Generated check outputs (pattern matrix, source/config check, binary hashes, self-hash check, OVD help). |

Current state (2026-12-15 follow-up session): **GenP-Auto v4.2.2.3 beta** is
published (`GenP-Auto/GenP-Auto.exe`, `GenP-Auto-v4.2.2.3.zip`; the
repository is `https://github.com/leg1tfx/GenP-Auto`). It keeps the v4.2.2.2
install-chain repair and adds two UX changes: after a successful install the
task dialog closes itself and the automatic patch runs without a manual tab
switch, then returns to the Downloads tab; the Downloads tab is now the second
tab. A normal-desktop run of v4.2.2.2 with After Effects 27.0.1 verified the
full chain through a working AE start (see VERIFICATION.md section 13).
Creative Cloud 6.11.1 fallback is implemented at the binary level, while live
CC and real installs of the other apps remain open.
