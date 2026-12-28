#!/usr/bin/env python3
"""Run the Adobe process-classification regression harness (issue #31).

The AutoIt interpreter, its include folder and the test executables are copied
into a fixture folder named "adobe". Running from there reproduces the
self-kill path: GenP-Auto must not see its own process as an Adobe process,
but a real application under an Adobe-named folder must still be detected.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HARNESS = ROOT / "analysis" / "test_adobe_process_safety.au3"
REPORT = ROOT / "work" / "ci-automation" / "tmp" / "adobe-process-safety-report.txt"
FIXTURE = ROOT / "work" / "ci-automation" / "tmp" / "adobe-process-safety"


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

    include_dir = interpreter.parent / "Include"
    if not include_dir.is_dir():
        print(f"AutoIt include folder not found next to {interpreter}.")
        print("FAILURES: 1")
        return 2

    system_root = Path(os.environ.get("SystemRoot", r"C:\Windows"))
    ping = system_root / "System32" / "ping.exe"
    if not ping.is_file():
        print(f"ping.exe not found at {ping}.")
        print("FAILURES: 1")
        return 2

    REPORT.parent.mkdir(parents=True, exist_ok=True)
    if REPORT.exists():
        REPORT.unlink()
    if FIXTURE.exists():
        shutil.rmtree(FIXTURE)
    adobe_dir = FIXTURE / "adobe"
    adobe_dir.mkdir(parents=True)

    fixture_interpreter = adobe_dir / "AutoIt3_x64.exe"
    shutil.copy2(interpreter, fixture_interpreter)
    shutil.copytree(include_dir, adobe_dir / "Include")
    shutil.copy2(ping, adobe_dir / "FakeAdobeApp.exe")
    shutil.copy2(ping, adobe_dir / "GenP-Auto-engine.exe")
    shutil.copy2(ping, FIXTURE / "FakeApp.exe")

    test_env = os.environ.copy()
    test_env["AUTOIT_DIR"] = str(interpreter.parent)
    command = [str(fixture_interpreter), "/ErrorStdOut", str(HARNESS), str(REPORT), str(FIXTURE)]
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
        print("The Adobe process safety harness did not finish within 90 seconds.")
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
