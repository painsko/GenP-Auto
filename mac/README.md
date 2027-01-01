# Mac and Rust port workspace

This folder isolates the macOS port and the Rust engine on branch
`mac/rust-port`. The Windows AutoIt engine under `work/GenP-v4.2.2-UI/`, the
Tauri host and the Windows release inputs stay untouched.

Plan, evidence, estimates and go/no-go criteria:
[../plans/mac-port-rust.md](../plans/mac-port-rust.md).

## Start on the Mac

```sh
git clone https://github.com/painsko/GenP-Auto.git
cd GenP-Auto
git switch mac/rust-port
```

Requires macOS, Xcode Command Line Tools (`xcode-select --install`) and Rust
stable from <https://rustup.rs>. Then run:

```sh
mac/scripts/bootstrap-macos.sh
```

or directly:

```sh
cd mac/rust
cargo test --workspace
cargo run -p genp-cli -- --help
```

## Layout

| Path | Purpose |
|---|---|
| `rust/Cargo.toml` | Workspace for the Rust engine. |
| `rust/crates/genp-core/` | Platform-neutral domain logic. Starts with the portable INI reader used by the host. |
| `rust/crates/genp-platform/` | OS boundary. Starts with application and cache directories. |
| `rust/crates/genp-cli/` | Binary `genp-engine`. Stub for the AutoIt engine's `-ui-*` flags and JSON result contract. |
| `scripts/bootstrap-macos.sh` | Checks Xcode Command Line Tools and Cargo, then runs the workspace tests. |

Planned next crates: `genp-platform-macos` for ad-hoc codesign and Mach-O
work, and `genp-platform-windows` for the later Windows engine migration.

## Rules

- Windows `config.ini` and its 113/38/248 profile counts stay untouched. Mac
  profiles go into separate platform-scoped files.
- Keep the `-ui-*` command line and JSON result files the Tauri host expects.
- Start with Phase 0 of the plan: patch one Mac Adobe app, ad-hoc re-sign it
  and launch it. Do not build the downloader before that gate passes.
- The scaffold has no external crates. Add a dependency only when a phase
  needs it.
- Never commit build output, downloaded installers or signing identities.
