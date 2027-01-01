#!/usr/bin/env bash
# Inspect a macOS app bundle for the GenP-Auto Mac port.
# Read-only. Prints a short summary and writes the full report to a file.
#
# Usage: inspect-app.sh <App.app> [report-path]
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "inspect-app.sh: must run on macOS." >&2
  exit 1
fi

if [[ $# -lt 1 ]]; then
  echo "Usage: inspect-app.sh <App.app> [report-path]" >&2
  exit 1
fi

app="$1"
report="${2:-${TMPDIR:-/tmp}/genp-inspect-$(basename "$app" .app).txt}"

if [[ ! -d "$app" ]]; then
  echo "inspect-app.sh: not a directory: $app" >&2
  exit 1
fi
if [[ "$app" != *.app ]]; then
  echo "inspect-app.sh: expected a .app bundle: $app" >&2
  exit 1
fi

plist="$app/Contents/Info.plist"
if [[ ! -f "$plist" ]]; then
  echo "inspect-app.sh: missing Contents/Info.plist in $app" >&2
  exit 1
fi

mkdir -p "$(dirname "$report")"
: > "$report"

{
  echo "# GenP-Auto Mac inspect report"
  echo "date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "host: $(uname -srm)"
  echo "bundle: $app"
  echo
  echo "## Info.plist"
  echo "bundle_id: $(plutil -extract CFBundleIdentifier raw -o - "$plist" 2>/dev/null || echo unknown)"
  echo "version: $(plutil -extract CFBundleShortVersionString raw -o - "$plist" 2>/dev/null || echo unknown)"
  echo "build: $(plutil -extract CFBundleVersion raw -o - "$plist" 2>/dev/null || echo unknown)"
  echo "executable: $(plutil -extract CFBundleExecutable raw -o - "$plist" 2>/dev/null || echo unknown)"
  echo
  echo "## Bundle signature"
  codesign -dv --verbose=4 "$app" 2>&1 || true
  echo
  echo "## Entitlements"
  codesign -d --entitlements :- "$app" 2>/dev/null || echo "(none or unreadable)"
  echo
  echo "## Mach-O files"
} >> "$report"

# Collect Mach-O files once. `file -b` is reliable for both thin and fat binaries.
macho_list="$(mktemp "${TMPDIR:-/tmp}/genp-macho.XXXXXX")"
paths_list="$(mktemp "${TMPDIR:-/tmp}/genp-paths.XXXXXX")"
trap 'rm -f "$macho_list" "$paths_list"' EXIT
find "$app" -type f -print0 2>/dev/null > "$paths_list"
: > "$macho_list"
while IFS= read -r -d '' f; do
  desc="$(file -b -- "$f" 2>/dev/null || true)"
  case "$desc" in
    *Mach-O*) printf '%s\t%s\n' "$f" "$desc" >> "$macho_list" ;;
  esac
done < "$paths_list"

macho_count="$(wc -l < "$macho_list" | tr -d ' ')"
echo "macho_count: $macho_count" >> "$report"
while IFS=$'\t' read -r f desc; do
  archs="$(lipo -archs "$f" 2>/dev/null || echo '?')"
  echo "  $f | archs: $archs | $desc" >> "$report"
done < "$macho_list"

{
  echo
  echo "## UXP / JavaScript files"
} >> "$report"
js_list="$(mktemp "${TMPDIR:-/tmp}/genp-js.XXXXXX")"
find "$app" -type f \( -name '*.js' -o -name '*.uxp' \) 2>/dev/null > "$js_list" || true
js_count="$(wc -l < "$js_list" | tr -d ' ')"
echo "js_count: $js_count" >> "$report"
sed 's/^/  /' "$js_list" >> "$report"
rm -f "$js_list"

echo "inspect-app.sh: $app"
echo "  bundle_id: $(plutil -extract CFBundleIdentifier raw -o - "$plist" 2>/dev/null || echo unknown)"
echo "  version:   $(plutil -extract CFBundleShortVersionString raw -o - "$plist" 2>/dev/null || echo unknown)"
echo "  mach-o files: $macho_count"
echo "  js files:     $js_count"
echo "  report: $report"
