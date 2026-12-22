#!/usr/bin/env python3
"""Run the Adobe package-completion regression harness (issue #13).

The harness includes the real download-install module and runs the generated
complete_packages.ps1 against a local HTTP fixture of the Adobe CDN. It needs
the AutoIt interpreter (AutoIt3_x64.exe), Windows PowerShell and a free
localhost port. No Adobe download or live manifest request is made.
"""
from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HARNESS = ROOT / "analysis" / "test_package_completion.au3"
REPORT = ROOT / "work" / "ci-automation" / "tmp" / "package-completion-report.txt"
FIXTURE = ROOT / "work" / "ci-automation" / "tmp" / "package-completion-test"

CORE_CONDITION_WITH_LATE_EN_US = (
    "[installLanguage]==ar_AE||[installLanguage]==cs_CZ||[installLanguage]==da_DK||"
    "[installLanguage]==de_DE||[installLanguage]==el_GR||[installLanguage]==en_GB||"
    "[installLanguage]==en_AE||[installLanguage]==en_IL||[installLanguage]==es_ES||"
    "[installLanguage]==fi_FI||[installLanguage]==fr_FR||[installLanguage]==fr_MA||"
    "[installLanguage]==he_IL||[installLanguage]==hu_HU||[installLanguage]==it_IT||"
    "[installLanguage]==nb_NO||[installLanguage]==nl_NL||[installLanguage]==pl_PL||"
    "[installLanguage]==pt_BR||[installLanguage]==ro_RO||[installLanguage]==ru_RU||"
    "[installLanguage]==sv_SE||[installLanguage]==tr_TR||[installLanguage]==uk_UA||"
    "[installLanguage]==es_MX||[installLanguage]==en_US||[installLanguage]==fr_CA||"
    "[installLanguage]==en_CE||[installLanguage]==es_LA||[installLanguage]==fr_ME||"
    "[installLanguage]==pt_PT"
)

# name, size, condition, pre-existing content (None = missing)
PACKAGES = [
    ("lang-or-us-late.zip", 31, "[installLanguage]==ja_JP||[installLanguage]==en_US", None),
    ("lang-or-other.zip", 32, "[installLanguage]==de_DE||[installLanguage]==fr_FR", None),
    ("arch-64.zip", 33, "[OSProcessorFamily]==64-bit", None),
    ("arch-32.zip", 34, "[OSProcessorFamily]==32-bit", None),
    ("unconditional.zip", 35, "", None),
    ("lang-and-arch.zip", 40, "[installLanguage]==en_US&&[OSProcessorFamily]==64-bit", None),
    ("os-and-arch.zip", 41, "[OSProcessorFamily]==64-bit&&[OSVersion]>=10.0", None),
    ("existing-right.zip", 37, "[installLanguage]==en_US", b"KEEP" + b"Z" * 33),
    ("existing-wrong.zip", 38, "[installLanguage]==en_US", b"OLD"),
    (
        "core-eu-extra.zip",
        42,
        "[installLanguage]==ja_JP||[installLanguage]==ko_KR||[installLanguage]==zh_CN||"
        "[installLanguage]==zh_TW||[installLanguage]==en_US||[installLanguage]==fr_CA",
        None,
    ),
    ("core-ja-extra.zip", 43, CORE_CONDITION_WITH_LATE_EN_US, None),
]
PAYLOADS = {name: b"X" * size for name, size, _condition, _existing in PACKAGES}


class FixtureHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_GET(self) -> None:  # noqa: N802
        leaf = self.path.split("?", 1)[0].rsplit("/", 1)[-1]
        payload = PAYLOADS.get(leaf)
        if payload is None:
            self.send_response(404)
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        self.send_response(200)
        self.send_header("Content-Type", "application/zip")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def log_message(self, _format: str, *_args: object) -> None:
        return


class QuietServer(ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, _request: object, _client_address: object) -> None:
        # PowerShell closes pooled connections without a graceful FIN.
        return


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


def build_fixture() -> tuple[Path, Path]:
    if FIXTURE.exists():
        shutil.rmtree(FIXTURE)
    workspace = FIXTURE / "workspace"
    product = workspace / "products" / "CORE"
    product.mkdir(parents=True)
    ovd_dir = FIXTURE / "ovd-auto"
    ovd_dir.mkdir()
    packages = []
    for name, size, condition, existing in PACKAGES:
        path = product / name
        if existing is not None:
            path.write_bytes(existing)
        packages.append(
            {
                "Type": "core",
                "PackageName": name[:-4],
                "PackageVersion": "1.0",
                "DownloadSize": size,
                "Path": f"/AdobeProducts/CORE/unit/{name}",
                "Condition": condition,
            }
        )
    (product / "application.json").write_text(
        json.dumps({"SAPCode": "CORE", "Packages": {"Package": packages}}, indent=2),
        encoding="utf-8",
    )
    return workspace, ovd_dir


def main() -> int:
    interpreter = find_interpreter()
    if interpreter is None:
        print("AutoIt3_x64.exe not found (searched AUTOIT_DIR, tools/autoit/install and standard install folders).")
        print("FAILURES: 1")
        return 2

    REPORT.parent.mkdir(parents=True, exist_ok=True)
    if REPORT.exists():
        REPORT.unlink()
    workspace, ovd_dir = build_fixture()

    server = QuietServer(("127.0.0.1", 0), FixtureHandler)
    server_thread = threading.Thread(target=server.serve_forever, daemon=True)
    server_thread.start()
    try:
        port = server.server_address[1]
        cdn = f"http://127.0.0.1:{port}/"
        test_env = os.environ.copy()
        test_env["AUTOIT_DIR"] = str(interpreter.parent)
        command = [
            str(interpreter),
            "/ErrorStdOut",
            str(HARNESS),
            str(REPORT),
            str(workspace),
            str(ovd_dir),
            cdn,
        ]
        creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        try:
            proc = subprocess.run(
                command,
                cwd=str(ROOT / "analysis"),
                env=test_env,
                capture_output=True,
                text=True,
                timeout=240,
                creationflags=creationflags,
            )
        except subprocess.TimeoutExpired:
            print("The package-completion harness did not finish within 240 seconds.")
            print("FAILURES: 1")
            return 1
    finally:
        server.shutdown()
        server.server_close()
        server_thread.join(timeout=5)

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
