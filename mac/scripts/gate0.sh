#!/usr/bin/env bash
# Phase 0 feasibility gate driver for the GenP-Auto Mac port.
# Copies one app bundle into a work directory, inspects it, optionally runs a
# patch command on the copy, ad-hoc re-signs it, verifies the signature,
# launches it, and writes a JSON gate report.
#
# Usage: gate0.sh <App.app> [--work-dir <dir>] [--patch-command "<cmd>"]
#                 [--timeout <seconds>] [--clear-quarantine]
# The patch command receives GENP_APP_PATH (the copied bundle) in its env.
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "gate0.sh: must run on macOS." >&2
  exit 1
fi

if [[ $# -lt 1 ]]; then
  echo "Usage: gate0.sh <App.app> [--work-dir <dir>] [--patch-command \"<cmd>\"] [--timeout <seconds>] [--clear-quarantine]" >&2
  exit 1
fi

src_app="$1"
shift
work_dir=""
patch_cmd=""
timeout_s=30
clear_quarantine=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --work-dir) work_dir="$2"; shift 2 ;;
    --patch-command) patch_cmd="$2"; shift 2 ;;
    --timeout) timeout_s="$2"; shift 2 ;;
    --clear-quarantine) clear_quarantine=1; shift ;;
    *) echo "gate0.sh: unknown option: $1" >&2; exit 1 ;;
  esac
done

if [[ ! -d "$src_app" || "$src_app" != *.app ]]; then
  echo "gate0.sh: expected an existing .app bundle: $src_app" >&2
  exit 1
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [[ -z "$work_dir" ]]; then
  work_dir="$repo_root/work/mac-gate0/run-$(date +%Y%m%d-%H%M%S)"
fi
mkdir -p "$work_dir"

name="$(basename "$src_app")"
copy="$work_dir/$name"
report_json="$work_dir/gate0-report.json"

if [[ -e "$copy" ]]; then
  echo "gate0.sh: copy already exists: $copy" >&2
  exit 1
fi

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

echo "gate0.sh: copy $src_app -> $copy"
ditto "$src_app" "$copy"
copy_real="$(cd "$work_dir" && pwd -P)/$name"

# 1. Inspect the copy.
inspect_report="$work_dir/inspect.txt"
bash "$repo_root/mac/scripts/inspect-app.sh" "$copy" "$inspect_report"

# 2. Optional patch step. Without --patch-command the gate records it as skipped.
patch_status="skipped"
if [[ -n "$patch_cmd" ]]; then
  echo "gate0.sh: run patch command"
  if GENP_APP_PATH="$copy" bash -c "$patch_cmd" > "$work_dir/patch.log" 2>&1; then
    patch_status="ok"
  else
    patch_status="failed"
  fi
fi

# 3. Ad-hoc re-sign, preserving entitlements.
resign_status="failed"
resign_args=("$copy")
[[ $clear_quarantine -eq 1 ]] && resign_args+=(--clear-quarantine)
if bash "$repo_root/mac/scripts/adhoc-resign.sh" "${resign_args[@]}" > "$work_dir/resign.log" 2>&1; then
  resign_status="ok"
fi

# 4. Verify the signature independently.
verify_ok=false
if codesign --verify --deep --strict "$copy" > "$work_dir/verify.log" 2>&1; then
  verify_ok=true
fi

# 5. Launch the copy and check that it stays alive for the timeout window.
launch_ok=false
pid=""
if [[ "$verify_ok" == true ]]; then
  exe_name="$(plutil -extract CFBundleExecutable raw -o - "$copy/Contents/Info.plist" 2>/dev/null || true)"
  open -n "$copy" > "$work_dir/launch.log" 2>&1 || true
  deadline=$(( $(date +%s) + timeout_s ))
  while [[ $(date +%s) -lt $deadline ]]; do
    if [[ -n "$exe_name" ]]; then
      pid="$(pgrep -f "$copy_real/Contents/MacOS/$exe_name" | head -n 1 || true)"
    fi
    [[ -n "$pid" ]] && break
    sleep 1
  done
  if [[ -n "$pid" ]]; then
    # Keep it running for a short grace period, then check it is still alive.
    sleep 3
    if kill -0 "$pid" 2>/dev/null; then
      launch_ok=true
    fi
    kill "$pid" 2>/dev/null || true
  fi
fi

status="blocked"
if [[ "$patch_status" == "skipped" ]]; then
  status="inspect-only"
elif [[ "$patch_status" == "ok" && "$resign_status" == "ok" && "$verify_ok" == true && "$launch_ok" == true ]]; then
  status="pass"
else
  status="fail"
fi

cat > "$report_json" <<EOF
{
  "date": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "host": "$(uname -srm)",
  "app": "$(json_escape "$src_app")",
  "copy": "$(json_escape "$copy")",
  "inspect_report": "$(json_escape "$inspect_report")",
  "patch": "$patch_status",
  "resign": "$resign_status",
  "verified": $verify_ok,
  "launched": $launch_ok,
  "pid": "$pid",
  "status": "$status"
}
EOF

echo "gate0.sh: status=$status patch=$patch_status resign=$resign_status verified=$verify_ok launched=$launch_ok"
echo "gate0.sh: report $report_json"
