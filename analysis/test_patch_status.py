#!/usr/bin/env python3
"""Run the patch-status AutoIt harness (issue #4/#5/#6 regression checks).

The AutoIt harness includes the real engine modules and checks the status
classification, unverified-file markers and no-pattern outcomes with synthetic
files. It needs the AutoIt interpreter (AutoIt3_x64.exe), not a compiled EXE.
"""
from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HARNESS = ROOT / "analysis" / "test_patch_status.au3"
REPORT = ROOT / "work" / "ci-automation" / "tmp" / "patch-status-report.txt"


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


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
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
            timeout=300,
            creationflags=creationflags,
        )
    except subprocess.TimeoutExpired:
        print("The AutoIt status harness did not finish within 300 seconds.")
        print("FAILURES: 1")
        return 1

    report = REPORT.read_text(encoding="utf-8-sig") if REPORT.exists() else ""
    if report.strip():
        print(report.strip())
    if proc.stdout.strip():
        print(proc.stdout.strip())
    if proc.stderr.strip():
        print(proc.stderr.strip())

    failures: int | None = None
    for line in report.splitlines():
        if line.startswith("FAILURES:") or line.startswith("FAILURES="):
            try:
                failures = int(line.replace("=", ":", 1).split(":", 1)[1])
            except ValueError:
                failures = None
    if proc.returncode == 0 and failures == 0:
        print("RESULT: PASS")
        return 0
    print(f"RESULT: FAIL (exit {proc.returncode}, failures {failures})")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
