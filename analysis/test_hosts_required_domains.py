#!/usr/bin/env python3
"""Run the required-hosts AutoIt harness and verify both hosts update paths."""
from __future__ import annotations

import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HARNESS = ROOT / "analysis" / "test_hosts_required_domains.au3"
HOSTS_MODULE = ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "popup-hosts.au3"
MAIN = ROOT / "work" / "GenP-v4.2.2-UI" / "GenP-v4.2.2.au3"
FALLBACK = ROOT / "work" / "GenP-v4.2.2-UI" / "resources" / "UpdateHostsFile.ps1"
DOMAINS_MODULE = ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "hosts-domains.au3"
GUARD_MODULE = ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "ae-genuine-guard.au3"
GUARD_SCRIPT = ROOT / "work" / "GenP-v4.2.2-UI" / "resources" / "AeGenuineGuard.ps1"
UI_CLI = ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "ui-cli.au3"
REQUIRED_DOMAINS = ("genuine.adobe.com", "prod.adobegenuine.com")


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
    failures = 0
    interpreter = find_interpreter()
    if interpreter is None:
        print("AutoIt3_x64.exe not found.")
        failures += 1
    else:
        try:
            proc = subprocess.run(
                [str(interpreter), "/ErrorStdOut", str(HARNESS)],
                cwd=str(ROOT / "analysis"),
                capture_output=True,
                text=True,
                timeout=120,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            print(proc.stdout.strip())
            if proc.stderr.strip():
                print(proc.stderr.strip())
            if proc.returncode != 0 or "FAILURES: 0" not in proc.stdout:
                failures += 1
        except subprocess.TimeoutExpired:
            print("The hosts AutoIt harness timed out.")
            failures += 1

    main_text = MAIN.read_text(encoding="utf-8-sig")
    hosts_text = HOSTS_MODULE.read_text(encoding="utf-8-sig")
    fallback_text = FALLBACK.read_text(encoding="utf-8-sig")
    domains_text = DOMAINS_MODULE.read_text(encoding="utf-8-sig")
    guard_module_text = GUARD_MODULE.read_text(encoding="utf-8-sig")
    guard_script_text = GUARD_SCRIPT.read_text(encoding="utf-8-sig")
    ui_cli_text = UI_CLI.read_text(encoding="utf-8-sig")
    if '#include "includes\\hosts-domains.au3"' not in main_text:
        print("FAIL: main source does not include the hosts-domains module.")
        failures += 1
    if "$sDomainList = _HostsApplyRequiredDomains($sDomainList)" not in hosts_text:
        print("FAIL: classic hosts update does not apply required domains.")
        failures += 1
    if 'ipconfig /flushdns' not in hosts_text:
        print("FAIL: classic hosts update does not flush the DNS cache.")
        failures += 1
    if not re.search(r'0\.0\.0\.0\s+\$requiredDomain', fallback_text):
        print("FAIL: scheduled hosts fallback does not add required domains.")
        failures += 1
    if 'ipconfig /flushdns' not in fallback_text:
        print("FAIL: scheduled hosts fallback does not flush the DNS cache.")
        failures += 1
    for domain in REQUIRED_DOMAINS:
        if domain not in domains_text or domain not in fallback_text:
            print(f"FAIL: required host {domain} is missing from a hosts writer.")
            failures += 1
    if "#include \"includes\\ae-genuine-guard.au3\"" not in main_text:
        print("FAIL: main source does not include the AE Genuine alert guard.")
        failures += 1
    if "_StartAeGenuineGuard()" not in ui_cli_text:
        print("FAIL: hosts-update action does not start the AE Genuine alert guard.")
        failures += 1
    if 'FileInstall("resources\\AeGenuineGuard.ps1"' not in guard_module_text:
        print("FAIL: AE Genuine alert guard script is not embedded by the engine.")
        failures += 1
    if "DesktopApp" not in guard_script_text or "Adobe Genuine Service Alert" not in guard_script_text:
        print("FAIL: AE Genuine alert guard does not target the known WebView host.")
        failures += 1

    print(f"FAILURES: {failures}")
    print("RESULT: PASS" if failures == 0 else "RESULT: FAIL")
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
