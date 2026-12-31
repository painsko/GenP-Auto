#!/usr/bin/env python3
"""Regression checks for the install-data failure path (issue #32).

The engine's include block sits after the top-level UI/CLI dispatch. Globals
declared only at the top of download-install.au3 were therefore not
initialized when the CLI helper reported an install-data preparation error,
which raised "Variable used without being declared" instead of the real error.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "work" / "GenP-v4.2.2-UI"
MAIN = SOURCE / "GenP-v4.2.2.au3"
DOWNLOAD_INSTALL = SOURCE / "includes" / "download-install.au3"
FIXTURE = ROOT / "work" / "ci-automation" / "tmp" / "install-prep-error-test"

failures = 0


def check(condition: bool, label: str, detail: str = "") -> None:
    global failures
    if condition:
        print(f"PASS: {label}")
    else:
        failures += 1
        print(f"FAIL: {label}" + (f" ({detail})" if detail else ""))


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
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")

    main_text = MAIN.read_text(encoding="utf-8-sig")
    dispatch = main_text.find('If _CliHelperMode() Then _CliRunHelper()')
    check(dispatch >= 0, "main script has the CLI helper dispatch")
    for name in (
        "$g_sDlLastInstallError",
        "$g_sDlDirectManifestBase",
        "$g_sDlDirectProductUrl",
    ):
        declaration = main_text.find(f"Global {name} ")
        check(
            declaration >= 0 and declaration < dispatch,
            f"main script initializes {name} before the CLI/UI dispatch",
            f"declaration={declaration} dispatch={dispatch}",
        )
    module_text = DOWNLOAD_INSTALL.read_text(encoding="utf-8-sig")
    for name in (
        "$g_sDlLastInstallError",
        "$g_sDlDirectManifestBase",
        "$g_sDlDirectProductUrl",
    ):
        check(
            f"Global {name} " not in module_text,
            f"download-install.au3 does not rely on a late {name} declaration",
        )

    interpreter = find_interpreter()
    if interpreter is None:
        print("AutoIt3_x64.exe not found (searched AUTOIT_DIR, tools/autoit/install and standard install folders).")
        print(f"FAILURES: {failures + 1}")
        print("RESULT: FAIL")
        return 2

    if FIXTURE.exists():
        shutil.rmtree(FIXTURE)
    FIXTURE.mkdir(parents=True)
    shutil.copytree(SOURCE / "includes", FIXTURE / "includes")
    shutil.copy2(MAIN, FIXTURE / "GenP-v4.2.2.au3")
    for extra in ("config.ini", "Skull.ico", "upx.exe", "wintrust.dll"):
        source = SOURCE / extra
        if source.is_file():
            shutil.copy2(source, FIXTURE / extra)

    fixture_main = FIXTURE / "GenP-v4.2.2.au3"
    text = fixture_main.read_text(encoding="utf-8-sig")
    text = text.replace("#RequireAdmin\r\n", "", 1).replace("#RequireAdmin\n", "", 1)
    hook = (
        'If $CmdLine[0] >= 3 And StringLower($CmdLine[1]) = "-test-install-prep-error" Then\r\n'
        "\tLocal $bTestCancelled = False\r\n"
        "\t$g_bUiHeadless = True\r\n"
        "\t$g_sUiLogFile = \"\"\r\n"
        "\tLocal $bTestOk = _DlEnsureApplicationData($CmdLine[2], $bTestCancelled)\r\n"
        '\tLocal $hTest = FileOpen($CmdLine[3], 2)\r\n'
        '\tFileWrite($hTest, "ok=" & $bTestOk & @CRLF & "error=" & _DlInstallPrepErrorText() & @CRLF & '
        '"base=" & $g_sDlDirectManifestBase & @CRLF & "product=" & $g_sDlDirectProductUrl & @CRLF)\r\n'
        "\tFileClose($hTest)\r\n"
        "\tExit(0)\r\n"
        "EndIf\r\n"
    )
    marker = "If _CliHelperMode() Then _CliRunHelper()"
    assert marker in text
    text = text.replace(marker, hook + marker, 1)
    fixture_main.write_text(text, encoding="utf-8-sig", newline="")

    fixture_cli = FIXTURE / "includes" / "ui-cli.au3"
    cli_text = fixture_cli.read_text(encoding="utf-8-sig")
    cli_marker = 'Or $sMode = "-ui-plugins-restore"'
    if cli_marker in cli_text:
        cli_text = cli_text.replace(
            cli_marker,
            cli_marker + ' Or $sMode = "-test-install-prep-error"',
            1,
        )
        fixture_cli.write_text(cli_text, encoding="utf-8-sig", newline="")

    workspace = FIXTURE / "workspace"
    (workspace / "products").mkdir(parents=True)
    output = FIXTURE / "result.txt"
    command = [
        str(interpreter),
        "/ErrorStdOut",
        str(fixture_main),
        "-test-install-prep-error",
        str(workspace),
        str(output),
    ]
    creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
    try:
        proc = subprocess.run(
            command,
            cwd=str(FIXTURE),
            capture_output=True,
            text=True,
            timeout=60,
            creationflags=creationflags,
        )
    except subprocess.TimeoutExpired:
        check(False, "install-data failure hook finishes", "timeout after 60 seconds")
        print(f"FAILURES: {failures}")
        print("RESULT: FAIL")
        return 1

    combined = (proc.stdout or "") + "\n" + (proc.stderr or "")
    check(
        "Variable used without being declared" not in combined,
        "install-data failure does not raise an AutoIt declaration error",
        combined.strip()[:500],
    )
    check(proc.returncode == 0, "install-data failure hook exits cleanly", f"exit={proc.returncode}")
    check(output.is_file(), "install-data failure hook writes its result")
    result = output.read_text(encoding="utf-8-sig") if output.is_file() else ""
    check("ok=False" in result, "missing driver.xml reports a failed preparation", result.strip())
    check(
        "has no products\\driver.xml" in result,
        "missing driver.xml reports the specific preparation error",
        result.strip(),
    )
    check(
        "base=https://ccmdls.adobe.com" in result,
        "Acrobat direct manifest base is initialized before the dispatch",
        result.strip(),
    )
    check(
        "product=https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v6/products/all" in result,
        "Acrobat direct product URL is initialized before the dispatch",
        result.strip(),
    )

    print(f"FAILURES: {failures}")
    print("RESULT: " + ("PASS" if failures == 0 else "FAIL"))
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
