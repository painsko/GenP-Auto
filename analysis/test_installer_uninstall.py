#!/usr/bin/env python3
"""Contract and Inno Setup integration checks for the bundled uninstaller.

The static contract always runs. When ISCC.exe is available, a small throwaway
installer is compiled from the production UninstallCleanup.iss include to test
silent install, default uninstall (keeps extra data), /PURGEDATA, and the
unrelated-file safety guard.
"""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import time
import uuid
import winreg
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
INSTALLER_DIR = ROOT / "installer"
ISS_PATH = INSTALLER_DIR / "GenP-Auto.iss"
CLEANUP_PATH = INSTALLER_DIR / "UninstallCleanup.iss"
TAURI_CONFIG = ROOT / "ui" / "src-tauri" / "tauri.conf.json"
WORK_ROOT = ROOT / "work" / "installer-uninstall-test"


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def static_checks() -> list[str]:
    failures: list[str] = []

    def check(condition: bool, message: str) -> None:
        if not condition:
            failures.append(message)
        else:
            print("STATIC OK: " + message)

    iss = read(ISS_PATH)
    cleanup = read(CLEANUP_PATH)
    identifier = json.loads(read(TAURI_CONFIG))["identifier"]

    check("Uninstallable=yes" in iss, "installer enables Inno Setup's uninstaller")
    check(
        "CreateUninstallRegKey=yes" in iss,
        "installer registers the uninstaller in Windows Apps & Features",
    )
    check(
        "UninstallDisplayName={#AppName} {#AppVersion}" in iss,
        "uninstaller has an explicit display name",
    )
    check(
        "UninstallDisplayIcon={app}\\{#AppExeName}" in iss,
        "uninstaller has a display icon",
    )
    code_pos = iss.find("[Code]")
    include_pos = iss.find('#include "UninstallCleanup.iss"')
    check(
        code_pos >= 0 and include_pos > code_pos,
        "uninstaller cleanup include is loaded from [Code]",
    )
    check(
        '#include "MergeSettings.iss"' in iss,
        "installer still includes the settings merge code",
    )
    check(
        "{cm:UninstallProgram,{#AppName}}" in iss
        and "{uninstallexe}" in iss,
        "Start Menu uninstall entry still points at {uninstallexe}",
    )
    check(
        "de.UninstallPurgePrompt=" in iss
        and "en.UninstallPurgePrompt=" in iss,
        "cleanup prompt exists in German and English",
    )
    check(
        "Wählen Sie Nein" in iss and "Choose No" in iss,
        "both prompts explain that No keeps additional files",
    )

    check(
        "function InitializeUninstall: Boolean;" in cleanup,
        "InitializeUninstall hook is defined",
    )
    check(
        "CurUninstallStepChanged(CurUninstallStep: TUninstallStep)" in cleanup
        and "usPostUninstall" in cleanup,
        "cleanup runs in the uninstaller post-uninstall step",
    )
    check(
        "SuppressibleMsgBox(" in cleanup
        and re.search(r"(?<!Suppressible)MsgBox\(", cleanup) is None,
        "uninstaller prompt is suppressible in silent uninstall",
    )
    check(
        "MB_DEFBUTTON2" in cleanup and "IDNO" in cleanup,
        "interactive cleanup defaults to keeping extra files",
    )
    check(
        "GenPUninstallIsSilent" in cleanup
        and "'/SILENT'" in cleanup
        and "'/VERYSILENT'" in cleanup,
        "silent uninstall skips the cleanup prompt without calling Setup-only WizardSilent",
    )
    check(
        re.search(r"WizardSilent\s*\(", cleanup) is None,
        "uninstaller code does not call WizardSilent (unsupported during uninstall)",
    )
    check(
        "'/PURGEDATA'" in cleanup
        and "ParamCount" in cleanup
        and "ParamStr(" in cleanup,
        "silent uninstall can request cleanup with /PURGEDATA",
    )
    check(
        "ExpandConstant('{app}')" in cleanup,
        "cleanup resolves the actual installation directory at uninstall time",
    )
    check(
        f"\\{identifier}" in cleanup,
        f"cleanup targets the current Tauri cache identifier ({identifier})",
    )
    check(
        "com.leg1tfx.genpauto.clara" in cleanup,
        "cleanup also removes the legacy renamed-UI cache",
    )
    for rel_dir in (
        r"\Adobe Downloads",
        r"\Topaz\downloads",
        r"\Topaz\backups",
        r"\Topaz\logs",
        r"\Topaz\.genp-model-cache",
    ):
        check(
            "AppDir + '" + rel_dir + "'" in cleanup,
            "cleanup covers generated folder " + rel_dir.replace("\\", "/"),
        )
    for rel_file in (
        r"\Topaz\topaz_state.ini",
        r"\config.ini.bak",
        r"\migration_log.txt",
        r"\patch_states.ini*",
        r"\GenP_UpdateCheck_*.txt",
    ):
        check(
            "AppDir + '" + rel_file + "'" in cleanup,
            "cleanup covers generated file " + rel_file.replace("\\", "/"),
        )
    check(
        "DelTree(AppDir + '\\*'" not in cleanup
        and "DelTree(AppDir, True" not in cleanup,
        "cleanup never recursively deletes the whole install directory",
    )
    return failures


def find_iscc() -> Path | None:
    candidates: list[Path] = []
    env_value = os.environ.get("INNO_SETUP", "").strip()
    if env_value:
        candidates.append(Path(env_value))
    candidates += [
        ROOT / "tools" / "InnoSetup7" / "ISCC.exe",
        ROOT / "tools" / "InnoSetup6" / "ISCC.exe",
        Path(r"C:\Program Files\Inno Setup 7\ISCC.exe"),
        Path(r"C:\Program Files (x86)\Inno Setup 7\ISCC.exe"),
        Path(r"C:\Program Files\Inno Setup 6\ISCC.exe"),
        Path(r"C:\Program Files (x86)\Inno Setup 6\ISCC.exe"),
    ]
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    found = shutil.which("ISCC.exe")
    return Path(found) if found else None


def registry_path(app_id: str) -> str:
    return (
        r"Software\Microsoft\Windows\CurrentVersion\Uninstall"
        "\\"
        + app_id
        + "_is1"
    )


def registry_exists(app_id: str) -> bool:
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, registry_path(app_id)):
            return True
    except FileNotFoundError:
        return False


def delete_registry_key(app_id: str) -> None:
    try:
        winreg.DeleteKey(winreg.HKEY_CURRENT_USER, registry_path(app_id))
    except FileNotFoundError:
        pass


def remove_tree(path: Path) -> None:
    if path.exists():
        shutil.rmtree(path)


def run_checked(
    command: list[str],
    env: dict[str, str],
    log_path: Path | None = None,
    timeout: int = 120,
) -> subprocess.CompletedProcess:
    print("RUN: " + " ".join(command))
    result = subprocess.run(
        command,
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        errors="replace",
        timeout=timeout,
    )
    if result.stdout:
        print(result.stdout.rstrip())
    if result.returncode != 0:
        detail = f"exit code {result.returncode}"
        if log_path and log_path.is_file():
            detail += "; log tail: " + log_path.read_text(
                encoding="utf-8", errors="replace"
            )[-1200:]
        raise AssertionError(detail)
    return result


def wait_for(predicate, timeout: float = 20.0) -> bool:
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if predicate():
            return True
        time.sleep(0.2)
    return predicate()


def write_runtime_data(
    app_dir: Path, cache_root: Path, identifier: str, extra: bool = False
) -> list[Path]:
    files = [
        app_dir / "Adobe Downloads" / "sample.bin",
        app_dir / "Topaz" / "downloads" / "sample.bin",
        app_dir / "Topaz" / "backups" / "sample.bin",
        app_dir / "Topaz" / "logs" / "sample.log",
        app_dir / "Topaz" / ".genp-model-cache" / "sample.part",
        app_dir / "Topaz" / "topaz_state.ini",
        app_dir / "patch_states.ini",
        app_dir / "patch_states.ini.before-reset-2026-01-01_000000.bak",
        app_dir / "GenP_UpdateCheck_123.txt",
        app_dir / "config.ini.bak",
        app_dir / "migration_log.txt",
        cache_root / identifier / "scan.json",
        cache_root / identifier / "nested" / "state.json",
        cache_root / (identifier + ".clara") / "scan.json",
    ]
    for path in files:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("test data\n", encoding="utf-8")
    if extra:
        keep = app_dir / "keep-me.txt"
        keep.write_text("unrelated\n", encoding="utf-8")
        files.append(keep)
    return files


def integration_test(iscc: Path) -> list[str]:
    failures: list[str] = []
    identifier = json.loads(read(TAURI_CONFIG))["identifier"]
    run_root = WORK_ROOT / ("run-" + uuid.uuid4().hex[:10])
    dist = run_root / "dist"
    payload_dir = run_root / "payload"
    temp_dir = run_root / "tmp"
    for path in (dist, payload_dir, temp_dir):
        path.mkdir(parents=True, exist_ok=True)
    (payload_dir / "payload.txt").write_text("fixture payload\n", encoding="utf-8")
    shutil.copy2(CLEANUP_PATH, payload_dir / "UninstallCleanup.iss")

    app_id = "GenPAutoUninstallTest-" + uuid.uuid4().hex
    cache_root = run_root / "cache-root"
    fixture = payload_dir / "fixture.iss"
    fixture.write_text(
        "\n".join(
            [
                "[Setup]",
                f"AppId={app_id}",
                "AppName=GenP-Auto Uninstall Test",
                "AppVersion=1.0.0-test",
                "AppVerName=GenP-Auto Uninstall Test",
                r"DefaultDirName={localappdata}\Programs\GenP-Auto-Uninstall-Test",
                "DisableProgramGroupPage=yes",
                "Uninstallable=yes",
                # Registry writes are not available in the agent/filesystem
                # sandbox. Inno still creates unins000.exe without the
                # Add/Remove Programs key; the real installer registers it.
                "CreateUninstallRegKey=no",
                "PrivilegesRequired=lowest",
                "ArchitecturesAllowed=x64compatible",
                "ArchitecturesInstallIn64BitMode=x64compatible",
                "MinVersion=10.0",
                "OutputDir=" + str(dist),
                "OutputBaseFilename=GenP-Auto-Uninstall-Test",
                "Compression=none",
                "SolidCompression=no",
                "CreateAppDir=yes",
                "UsePreviousAppDir=no",
                "UsePreviousGroup=no",
                "UsePreviousTasks=no",
                "",
                "[Files]",
                r'Source: "payload.txt"; DestDir: "{app}"; Flags: ignoreversion',
                "",
                "[Languages]",
                'Name: "en"; MessagesFile: "compiler:Default.isl"',
                'Name: "de"; MessagesFile: "compiler:Languages\\German.isl"',
                "",
                "[CustomMessages]",
                "de.UninstallPurgePrompt=Test: Zusatzdaten entfernen? Wählen Sie Nein, um sie zu behalten.",
                "en.UninstallPurgePrompt=Test: Remove extra data? Choose No to keep it.",
                "",
                "[Code]",
                r'#define UninstallCacheBase "{app}\..\cache-root"',
                '#include "UninstallCleanup.iss"',
                "",
            ]
        ),
        encoding="utf-8",
    )
    env = os.environ.copy()
    env["TEMP"] = str(temp_dir)
    env["TMP"] = str(temp_dir)
    # Some child tools read LOCALAPPDATA; Inno's {localappdata} itself is
    # redirected in the fixture through UninstallCacheBase.
    env["LOCALAPPDATA"] = str(run_root / "localappdata")
    env["APPDATA"] = str(run_root / "appdata")

    setup = dist / "GenP-Auto-Uninstall-Test.exe"
    current_app_dir: Path | None = None
    try:
        run_checked([str(iscc), str(fixture)], env, timeout=120)
        if not setup.is_file():
            raise AssertionError("ISCC did not produce " + str(setup))

        def install_case(name: str) -> Path:
            nonlocal current_app_dir
            app_dir = run_root / ("install-" + name)
            remove_tree(app_dir)
            remove_tree(cache_root)
            delete_registry_key(app_id)
            install_log = run_root / ("install-" + name + ".log")
            run_checked(
                [
                    str(setup),
                    "/VERYSILENT",
                    "/SUPPRESSMSGBOXES",
                    "/NORESTART",
                    "/NOICONS",
                    "/LANG=en",
                    "/DIR=" + str(app_dir),
                    "/LOG=" + str(install_log),
                ],
                env,
                install_log,
            )
            assert (app_dir / "payload.txt").is_file(), "installed payload missing"
            assert (app_dir / "unins000.exe").is_file(), "uninstaller missing"
            current_app_dir = app_dir
            return app_dir

        def uninstall_case(app_dir: Path, purge: bool, name: str) -> None:
            uninstaller = app_dir / "unins000.exe"
            args = [
                str(uninstaller),
                "/VERYSILENT",
                "/SUPPRESSMSGBOXES",
                "/NORESTART",
                "/LOG=" + str(run_root / ("uninstall-" + name + ".log")),
            ]
            if purge:
                args.append("/PURGEDATA")
            run_checked(args, env, timeout=120)
            removed = wait_for(
                lambda: not (app_dir / "payload.txt").exists()
                and not (app_dir / "unins000.exe").exists(),
                25.0,
            )
            assert removed, "silent uninstall did not finish removing files"

        # 1. Default silent uninstall keeps generated downloads/logs/state/cache.
        app_dir = install_case("default")
        kept = write_runtime_data(app_dir, cache_root, identifier)
        uninstall_case(app_dir, False, "default")
        assert not (app_dir / "payload.txt").exists()
        assert all(p.exists() for p in kept), "default uninstall deleted extra data"
        assert (cache_root / identifier / "scan.json").exists()
        print("INTEGRATION OK: default uninstall keeps extra data and cache")
        remove_tree(app_dir)
        remove_tree(cache_root)

        # 2. /PURGEDATA removes generated data, cache and the now-empty app dir.
        app_dir = install_case("purge")
        purged = write_runtime_data(app_dir, cache_root, identifier)
        uninstall_case(app_dir, True, "purge")
        remaining = [str(p) for p in purged if p.exists()]
        assert not remaining, "purge left extra data: " + ", ".join(remaining)
        assert not (cache_root / identifier).exists(), "purge left current cache"
        assert not (cache_root / (identifier + ".clara")).exists(), "purge left legacy cache"
        assert not app_dir.exists(), "purge left the empty app directory"
        print("INTEGRATION OK: /PURGEDATA removes generated data, cache and empty app dir")

        # 3. A custom install folder with unrelated user files is not deleted.
        app_dir = install_case("safe")
        safe_files = write_runtime_data(app_dir, cache_root, identifier, extra=True)
        keep = app_dir / "keep-me.txt"
        generated = [p for p in safe_files if p != keep]
        uninstall_case(app_dir, True, "safe")
        remaining = [str(p) for p in generated if p.exists()]
        assert not remaining, "purge left generated data: " + ", ".join(remaining)
        assert keep.is_file(), "purge deleted an unrelated file in the custom folder"
        assert app_dir.is_dir(), "purge removed the custom folder despite unrelated data"
        print("INTEGRATION OK: unrelated files in a custom folder survive purge")
        remove_tree(app_dir)
        remove_tree(cache_root)

        # The install folder and registry key are cleaned by uninstall; remove
        # only this run's scratch directory and any leftover key as a fallback.
        remove_tree(run_root)
        delete_registry_key(app_id)
    except Exception as exc:  # noqa: BLE001 - report a normal test failure
        failures.append(f"integration: {exc}")
        # Preserve logs on failure for diagnosis, but clean the real OS state.
        try:
            delete_registry_key(app_id)
            if current_app_dir and (current_app_dir / "unins000.exe").is_file():
                subprocess.run(
                    [
                        str(current_app_dir / "unins000.exe"),
                        "/VERYSILENT",
                        "/SUPPRESSMSGBOXES",
                        "/NORESTART",
                    ],
                    env=env,
                    timeout=120,
                )
            remove_tree(cache_root)
        except Exception:
            pass
    return failures


def main() -> int:
    print("== Installer uninstaller checks ==")
    failures = static_checks()
    iscc = find_iscc()
    if failures:
        print("INTEGRATION: SKIP (static contract failed)")
    elif not iscc:
        print("INTEGRATION: SKIP (ISCC.exe not found)")
    else:
        print("ISCC: " + str(iscc))
        failures.extend(integration_test(iscc))
    if failures:
        for failure in failures:
            print("FAIL: " + failure)
        print("RESULT: FAIL")
        return 1
    print("RESULT: PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
