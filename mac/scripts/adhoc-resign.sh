#!/usr/bin/env bash
# Ad-hoc re-sign a macOS app bundle after patching, preserving entitlements.
# Signs nested code first (deepest path first), then the bundle itself.
# Refuses to touch /Applications in place; work on a copy.
#
# Usage: adhoc-resign.sh <App.app> [--clear-quarantine]
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "adhoc-resign.sh: must run on macOS." >&2
  exit 1
fi

if [[ $# -lt 1 ]]; then
  echo "Usage: adhoc-resign.sh <App.app> [--clear-quarantine]" >&2
  exit 1
fi

app="$1"
shift
clear_quarantine=0
for arg in "$@"; do
  case "$arg" in
    --clear-quarantine) clear_quarantine=1 ;;
    *) echo "adhoc-resign.sh: unknown option: $arg" >&2; exit 1 ;;
  esac
done

if [[ ! -d "$app" || "$app" != *.app ]]; then
  echo "adhoc-resign.sh: expected an existing .app bundle: $app" >&2
  exit 1
fi

case "$app" in
  /Applications/*)
    echo "adhoc-resign.sh: refusing to modify $app in place. Work on a copy." >&2
    exit 1
    ;;
esac

work="$(mktemp -d "${TMPDIR:-/tmp}/genp-resign.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# Extract existing entitlements of one code item to a file; prints the path on
# success and nothing when the item has none.
extract_entitlements() {
  local item="$1" out="$2"
  if codesign -d --entitlements :- "$item" > "$out" 2>/dev/null && grep -q '<dict' "$out"; then
    printf '%s' "$out"
  else
    rm -f "$out"
  fi
}

# 1. Collect nested Mach-O code, deepest paths first so inner code signs before
#    outer code. The bundle directory itself is signed last.
find "$app" -type f -print0 2>/dev/null |
  while IFS= read -r -d '' f; do
    desc="$(file -b -- "$f" 2>/dev/null || true)"
    case "$desc" in
      *Mach-O*) printf '%s\n' "$f" ;;
    esac
  done > "$work/macho.txt"

awk '{ print length($0) "\t" $0 }' "$work/macho.txt" | sort -rn | cut -f2- > "$work/macho-sorted.txt"

resigned=0
sign_failed=0
while IFS= read -r item; do
  [[ -z "$item" ]] && continue
  # Skip executables inside the bundle root that are not code (scripts).
  ent="$(extract_entitlements "$item" "$work/ent-$resigned.plist" || true)"
  if [[ -n "$ent" ]]; then
    codesign --force --sign - --timestamp=none --entitlements "$ent" "$item" 2>>"$work/sign.err" || { sign_failed=1; break; }
  else
    codesign --force --sign - --timestamp=none "$item" 2>>"$work/sign.err" || { sign_failed=1; break; }
  fi
  resigned=$((resigned + 1))
done < "$work/macho-sorted.txt"

# 2. The bundle itself, with its original entitlements.
bundle_ent="$(extract_entitlements "$app" "$work/ent-bundle.plist" || true)"
if [[ $sign_failed -eq 0 ]]; then
  if [[ -n "$bundle_ent" ]]; then
    codesign --force --sign - --timestamp=none --entitlements "$bundle_ent" "$app" 2>>"$work/sign.err" || sign_failed=1
  else
    codesign --force --sign - --timestamp=none "$app" 2>>"$work/sign.err" || sign_failed=1
  fi
fi

# 2b. Fallback: if the bundle seal was already broken (for example a patch
#     added a new file), codesign refuses to sign nested items one by one.
#     Sign the whole bundle deep instead. This still verifies strictly below.
if [[ $sign_failed -ne 0 ]]; then
  echo "adhoc-resign.sh: per-item signing failed, retrying with --deep" >&2
  deep_args=(--force --deep --sign - --timestamp=none --preserve-metadata=flags)
  [[ -n "$bundle_ent" ]] && deep_args+=(--entitlements "$bundle_ent")
  if ! codesign "${deep_args[@]}" "$app" 2>>"$work/sign.err"; then
    echo "adhoc-resign.sh: failed to sign bundle $app" >&2
    cat "$work/sign.err" >&2
    exit 1
  fi
  resigned="deep"
fi

# 3. Verify the whole bundle strictly. If per-item signing left a broken
#    nested seal, retry with a deep sign and verify again.
verify_bundle() {
  codesign --verify --deep --strict --verbose=2 "$app" 2>"$work/verify.err"
}
if ! verify_bundle; then
  if [[ "$resigned" == "deep" ]]; then
    echo "adhoc-resign.sh: verification failed for $app" >&2
    cat "$work/verify.err" >&2
    exit 1
  fi
  echo "adhoc-resign.sh: per-item result did not verify, retrying with --deep" >&2
  deep_args=(--force --deep --sign - --timestamp=none --preserve-metadata=flags)
  [[ -n "$bundle_ent" ]] && deep_args+=(--entitlements "$bundle_ent")
  if ! codesign "${deep_args[@]}" "$app" 2>>"$work/sign.err" || ! verify_bundle; then
    echo "adhoc-resign.sh: verification failed for $app" >&2
    cat "$work/verify.err" >&2
    exit 1
  fi
  resigned="deep"
fi

# 4. Optional: drop quarantine attributes that can block a copied bundle.
if [[ $clear_quarantine -eq 1 ]]; then
  xattr -cr "$app" 2>/dev/null || true
fi

echo "adhoc-resign.sh: resigned $resigned nested Mach-O files and the bundle: $app"
codesign -dv --verbose=2 "$app" 2>&1 | grep -E 'Identifier|Signature|TeamIdentifier' || true
