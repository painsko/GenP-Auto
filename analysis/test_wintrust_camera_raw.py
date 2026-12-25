#!/usr/bin/env python3
"""Regression checks for the WinTrust / Camera Raw 19.1 loader conflict (#21).

Static source checks confirm the guard is wired into the real WinTrust flow.
The AutoIt interpreter runs pure helper checks; no registry, trusted file or
live Adobe application is changed.
"""
from __future__ import annotations

import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HARNESS = ROOT / "analysis" / "test_wintrust_camera_raw.au3"
MODULE = ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "popup-wintrust.au3"
REPORT = ROOT / "work" / "ci-automation" / "tmp" / "wintrust-camera-raw-report.txt"


def find_interpreter() -> Path | None:
    candidates: list[Path] = []
    autoit_dir = os.environ.get("AUTOIT_DIR", "")
    if autoit_dir:
        base = Path(autoit_dir)
        candidates.extend([base / "AutoIt3_x64.exe", base / "install" / "AutoIt3_x64.exe"])
    candidates.extend(
        [
            ROOT / "tools" / "autoit" / "install" / "AutoIt3_x64.exe",
            ROOT / "tools" / "autoit" / "AutoIt3_x64.exe",
        ]
    )
    for env_name, suffix in (
        ("ProgramFiles", r"AutoIt3\AutoIt3_x64.exe"),
        ("ProgramFiles(x86)", r"AutoIt3\AutoIt3_x64.exe"),
    ):
        base = os.environ.get(env_name, "")
        if base:
            candidates.append(Path(base) / suffix)
    local = os.environ.get("LOCALAPPDATA", "")
    if local:
        candidates.append(Path(local) / "Programs" / "AutoIt3" / "AutoIt3_x64.exe")
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    return None


def static_checks() -> list[str]:
    failures: list[str] = []
    text = MODULE.read_text(encoding="utf-8-sig")
    if "Func _WinTrustSkipReason(" not in text:
        failures.append("popup-wintrust.au3: _WinTrustSkipReason helper is missing")
    if "Func _WinTrustCameraRawVersion(" not in text:
        failures.append("popup-wintrust.au3: _WinTrustCameraRawVersion helper is missing")
    if "Common Files\\Adobe\\Plug-Ins\\CC\\File Formats\\Camera Raw.8bi" not in text:
        failures.append("popup-wintrust.au3: shared Camera Raw.8bi path is missing")
    match = re.search(r"Func TrustEXEs\(\).*?^EndFunc", text, re.M | re.S)
    if not match:
        failures.append("popup-wintrust.au3: TrustEXEs function not found")
    elif "_WinTrustSkipReason($app)" not in match.group(0):
        failures.append("popup-wintrust.au3: TrustEXEs does not call _WinTrustSkipReason($app)")
    cli = (ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "ui-cli.au3").read_text(encoding="utf-8-sig")
    cli_match = re.search(r'Case "wintrust-trust-selected".*?(?=\n\t\tCase ")', cli, re.S)
    if not cli_match or "_WinTrustSkipReason($sTrustApp)" not in cli_match.group(0):
        failures.append("ui-cli.au3: selected WinTrust action does not expose the guard reason")
    return failures


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")

    failures = static_checks()
    for failure in failures:
        print("FAIL | " + failure)
    if failures:
        print("RESULT: FAIL")
        return 1

    interpreter = find_interpreter()
    if interpreter is None:
        print("AutoIt3_x64.exe not found (searched AUTOIT_DIR, tools/autoit/install and standard install folders).")
        print("FAILURES: 1")
        return 2

    REPORT.parent.mkdir(parents=True, exist_ok=True)
    if REPORT.exists():
        REPORT.unlink()
    command = [str(interpreter), "/ErrorStdOut", str(HARNESS), str(REPORT)]
    creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
    try:
        proc = subprocess.run(
            command,
            cwd=str(ROOT / "analysis"),
            capture_output=True,
            text=True,
            timeout=120,
            creationflags=creationflags,
        )
    except subprocess.TimeoutExpired:
        print("The WinTrust Camera Raw harness did not finish within 120 seconds.")
        print("FAILURES: 1")
        return 1

    if proc.stdout.strip():
        print(proc.stdout.strip())
    if proc.stderr.strip():
        print(proc.stderr.strip())

    failures = None
    for line in proc.stdout.splitlines():
        if line.startswith("FAILURES:"):
            try:
                failures = int(line.split(":", 1)[1].strip())
            except ValueError:
                failures = None
    if proc.returncode == 0 and failures == 0:
        print("RESULT: PASS")
        return 0
    print(f"RESULT: FAIL (exit {proc.returncode}, failures {failures})")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
