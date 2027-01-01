#!/usr/bin/env bash
# Check the macOS toolchain and run the Rust workspace tests.
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This script must run on macOS." >&2
  exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Xcode Command Line Tools are missing. Run: xcode-select --install" >&2
  exit 1
fi

if ! command -v cargo >/dev/null 2>&1; then
  echo "Rust is missing. Install rustup from https://rustup.rs and open a new shell." >&2
  exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root/rust"
cargo test --workspace
echo "Rust engine scaffold builds. Next: Phase 0 in plans/mac-port-rust.md."
