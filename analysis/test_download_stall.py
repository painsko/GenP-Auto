#!/usr/bin/env python3
"""Run the stalled hidden download regression harness (issue #12).

The harness includes the real download-install module and runs local
PowerShell children through _DlRunHiddenCapture. It needs the AutoIt
interpreter (AutoIt3_x64.exe), Windows PowerShell and no network access.
"""
from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HARNESS = ROOT / "analysis" / "test_download_stall.au3"
REPORT = ROOT / "work" / "ci-automation" / "tmp" / "download-stall-report.txt"
FIXTURE = ROOT / "work" / "ci-automation" / "tmp" / "download-stall-test"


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
            Path(r"C:\ProgramData\GenP-AutoIt-Test\AutoIt3_x64.exe"),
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
    interpreter = find_interpreter()
    if interpreter is None:
        print("AutoIt3_x64.exe not found (searched AUTOIT_DIR, tools/autoit/install and standard install folders).")
        print("FAILURES: 1")
        return 2

    REPORT.parent.mkdir(parents=True, exist_ok=True)
    if REPORT.exists():
        REPORT.unlink()
    if FIXTURE.exists():
        shutil.rmtree(FIXTURE)
    FIXTURE.mkdir(parents=True)

    test_env = os.environ.copy()
    test_env["AUTOIT_DIR"] = str(interpreter.parent)
    command = [str(interpreter), "/ErrorStdOut", str(HARNESS), str(REPORT), str(FIXTURE)]
    creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
    try:
        proc = subprocess.run(
            command,
            cwd=str(ROOT / "analysis"),
            env=test_env,
            capture_output=True,
            text=True,
            timeout=90,
            creationflags=creationflags,
        )
    except subprocess.TimeoutExpired:
        print("The download-stall harness did not finish within 90 seconds.")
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
        if line.startswith("FAILURES:"):
            try:
                failures = int(line.split(":", 1)[1])
            except ValueError:
                failures = None
    if proc.returncode == 0 and failures == 0:
        print("RESULT: PASS")
        return 0
    print(f"RESULT: FAIL (exit {proc.returncode}, failures {failures})")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
