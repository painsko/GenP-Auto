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
| [evidence/](evidence/) | Generated check outputs (pattern matrix, source/config check, binary hashes, self-hash check, OVD help). |

Current state (2026-12-14 follow-up session): release renamed **GenP-Auto**
(`GenP-Auto/GenP-Auto.exe`, `GenP-Auto-v4.2.2.zip`, repository
`https://github.com/leg1tfx/GenP-Auto`); the release folder contains the
runtime files (`GenP-Auto.exe`, `config.ini`, `Skull.ico`) plus a short user
README, and the archive is rebuilt on demand with the same files; Creative
Cloud 6.11.1 fallback
implemented and verified at the binary level; the Downloads tab offers friendly
app/version/language selection, hidden download with expected-size progress,
silent install into `C:\Program Files\Adobe`, plugin/preset migration for After
Effects, Photoshop, Premiere Pro, Media Encoder, Audition, Illustrator and
InDesign, and automatic patching after install. A real After Effects 27.0.1
download (~4.66 GiB) completed; a full automated install/migrate/patch run and
a live CC 6.11.1 shell test remain unverified; see VERIFICATION.md.
