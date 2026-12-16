#!/usr/bin/env python3
"""Run the Topaz patch/model AutoIt harness.

The harness includes the real engine's Topaz module and exercises catalogue
loading, pack matching, apply/verify/backup/restore and rejection paths with a
synthetic install tree. It also downloads a small ZIP from a local HTTP fixture
to verify HEAD validation, resumable curl transfer, tar extraction, detection
and the model-registration hook. It needs the AutoIt interpreter
(AutoIt3_x64.exe).
"""
from __future__ import annotations

import os
import shutil
import subprocess
import threading
import zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HARNESS = ROOT / "analysis" / "test_topaz_patch.au3"
REPORT = ROOT / "work" / "ci-automation" / "tmp" / "topaz-report.txt"
FIXTURE_DIR = ROOT / "work" / "ci-automation" / "tmp" / "topaz-download-fixture"


class FixtureHandler(BaseHTTPRequestHandler):
    """Tiny ZIP server with ETag, size and Range support for the model tests."""

    payload = b""
    etag = '"test-etag"'
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):  # keep the check output readable
        pass

    def _send_headers(self, code, length, content_range=None):
        self.send_response(code)
        self.send_header("Content-Type", "application/zip")
        self.send_header("Content-Length", str(length))
        self.send_header("ETag", self.etag)
        self.send_header("Accept-Ranges", "bytes")
        if content_range:
            self.send_header("Content-Range", content_range)
        self.end_headers()

    def _path(self):
        return self.path.split("?", 1)[0]

    def do_HEAD(self):
        if self._path() not in ("/unit.zip", "/unit-resume.zip"):
            self.send_error(404)
            return
        self._send_headers(200, len(self.payload))

    def do_GET(self):
        path = self._path()
        if path not in ("/unit.zip", "/unit-resume.zip"):
            self.send_error(404)
            return

        total = len(self.payload)
        range_header = self.headers.get("Range", "")
        if path == "/unit-resume.zip" and not range_header:
            # The resume case must really continue an existing .part file.
            self.send_error(400, "Range required")
            return

        if not range_header:
            self._send_headers(200, total)
            self.wfile.write(self.payload)
            return

        try:
            spec = range_header.split("=", 1)[1].split(",", 1)[0].strip()
            start_text, end_text = spec.split("-", 1)
            start = int(start_text) if start_text else 0
            end = int(end_text) if end_text else total - 1
        except (IndexError, ValueError):
            self.send_error(416)
            return
        if start < 0 or end < start or start >= total:
            self.send_error(416)
            return
        end = min(end, total - 1)
        chunk = self.payload[start:end + 1]
        self._send_headers(206, len(chunk), f"bytes {start}-{end}/{total}")
        self.wfile.write(chunk)


def build_fixture() -> tuple[Path, bytes]:
    shutil.rmtree(FIXTURE_DIR, ignore_errors=True)
    FIXTURE_DIR.mkdir(parents=True, exist_ok=True)
    fixture = FIXTURE_DIR / "unit.zip"
    with zipfile.ZipFile(fixture, "w", zipfile.ZIP_STORED) as archive:
        archive.writestr("unit/blob.a", b"alpha")
        archive.writestr("unit/blob.b", b"beta")
    return fixture, fixture.read_bytes()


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
    interpreter = find_interpreter()
    if interpreter is None:
        print("AutoIt3_x64.exe not found (searched AUTOIT_DIR, tools/autoit/install and standard install folders).")
        print("FAILURES: 1")
        return 2

    REPORT.parent.mkdir(parents=True, exist_ok=True)
    if REPORT.exists():
        REPORT.unlink()

    fixture, payload = build_fixture()
    handler = type("TestFixtureHandler", (FixtureHandler,), {"payload": payload})
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    server.daemon_threads = True
    server_thread = threading.Thread(target=server.serve_forever, daemon=True)
    server_thread.start()

    try:
        port = server.server_address[1]
        test_env = os.environ.copy()
        test_env.update(
            {
                "GENP_TOPAZ_TEST_URL": f"http://127.0.0.1:{port}/unit.zip",
                "GENP_TOPAZ_TEST_RESUME_URL": f"http://127.0.0.1:{port}/unit-resume.zip",
                "GENP_TOPAZ_TEST_ETAG": FixtureHandler.etag,
                "GENP_TOPAZ_TEST_SIZE": str(len(payload)),
                "GENP_TOPAZ_TEST_FIXTURE": str(fixture),
            }
        )

        command = [str(interpreter), "/ErrorStdOut", str(HARNESS), str(REPORT)]
        creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        try:
            proc = subprocess.run(
                command,
                cwd=str(ROOT / "analysis"),
                env=test_env,
                capture_output=True,
                text=True,
                timeout=300,
                creationflags=creationflags,
            )
        except subprocess.TimeoutExpired:
            print("The Topaz harness did not finish within 300 seconds.")
            print("FAILURES: 1")
            return 1
    finally:
        server.shutdown()
        server.server_close()
        server_thread.join(timeout=5)
        shutil.rmtree(FIXTURE_DIR, ignore_errors=True)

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
