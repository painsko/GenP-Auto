#!/usr/bin/env python3
"""Run the direct Acrobat download regression harness (issues #29 and #30).

The harness includes the real download-install module and uses a local HTTP
fixture for the product manifest and installer asset. It needs the AutoIt
interpreter (AutoIt3_x64.exe), Windows PowerShell and a free localhost port.
No Adobe download or live manifest request is made.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HARNESS = ROOT / "analysis" / "test_acrobat_direct_download.au3"
REPORT = ROOT / "work" / "ci-automation" / "tmp" / "acrobat-direct-report.txt"
FIXTURE = ROOT / "work" / "ci-automation" / "tmp" / "acrobat-direct-test"
RANGE_LOG = FIXTURE / "range.log"

ASSET_NAME = "Acrobat_DC_Web_x64_WWMUI.exe"
ASSET_SIZE = 2_500_000
ASSET_PAYLOAD = b"MZ" + bytes(range(256)) * ((ASSET_SIZE - 2) // 256) + b"X" * ((ASSET_SIZE - 2) % 256)

PRODUCT_MANIFEST = """<?xml version="1.0" encoding="UTF-8"?>
<response>
  <channels>
    <channel name="ccm">
      <cdn><secure>https://ccmdls.adobe.com</secure></cdn>
      <products>
        <product id="APRO" version="26.1">
          <displayName>Acrobat</displayName>
          <platforms>
            <platform id="win32">
              <languageSet><urls><manifestURL>/apro-win32.xml</manifestURL></urls></languageSet>
            </platform>
            <platform id="win64">
              <languageSet><urls><manifestURL>/apro-win64.xml</manifestURL></urls></languageSet>
            </platform>
          </platforms>
        </product>
        <product id="KCCC" version="6.11.1">
          <displayName>Creative Cloud</displayName>
          <platforms>
            <platform id="win64">
              <languageSet><urls><manifestURL>/kccc.xml</manifestURL></urls></languageSet>
            </platform>
          </platforms>
        </product>
        <product id="PHSP" version="28.0.1">
          <displayName>Photoshop</displayName>
          <platforms>
            <platform id="win64">
              <languageSet buildGuid="11111111-2222-3333-4444-555555555555">
                <urls><manifestURL>/phsp.xml</manifestURL></urls>
              </languageSet>
            </platform>
          </platforms>
        </product>
      </products>
    </channel>
  </channels>
</response>
"""

APRO_MANIFEST = f"""<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <version>1.0</version>
  <asset_list>
    <asset>
      <asset_size>111</asset_size>
      <asset_path>https://cdn.example.invalid/AdobeProducts/APRO/assets/AcrobatUpd11012.msp</asset_path>
      <asset_type>MSP</asset_type>
    </asset>
    <asset>
      <asset_size>{ASSET_SIZE}</asset_size>
      <asset_path>https://cdn.example.invalid/AdobeProducts/APRO/Acrobat_x64/mul/{ASSET_NAME}</asset_path>
      <asset_type>EXE</asset_type>
      <is_primary>true</is_primary>
    </asset>
  </asset_list>
</manifest>
"""


def apro_live_manifest(asset_url: str) -> str:
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <version>1.0</version>
  <asset_list>
    <asset>
      <asset_size>111</asset_size>
      <asset_path>https://cdn.example.invalid/AdobeProducts/APRO/assets/AcrobatUpd11012.msp</asset_path>
      <asset_type>MSP</asset_type>
    </asset>
    <asset>
      <asset_size>{ASSET_SIZE}</asset_size>
      <asset_path>{asset_url}</asset_path>
      <asset_type>EXE</asset_type>
      <is_primary>true</is_primary>
    </asset>
  </asset_list>
</manifest>
"""


BAD_MANIFEST = """<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <version>1.0</version>
  <asset_list>
    <asset>
      <asset_size>100</asset_size>
      <asset_path>https://cdn.example.invalid/creative-cloud.zip</asset_path>
      <asset_type>ZIP</asset_type>
    </asset>
  </asset_list>
</manifest>
"""


class FixtureHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_GET(self) -> None:  # noqa: N802
        path = self.path.split("?", 1)[0]
        if path == "/product_manifest.xml":
            payload = PRODUCT_MANIFEST.encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/xml")
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(payload)
            return
        if path == "/assets/" + ASSET_NAME:
            range_header = self.headers.get("Range", "")
            start = 0
            partial = False
            if range_header.lower().startswith("bytes="):
                first = range_header[len("bytes="):].split("-", 1)[0]
                if first.isdigit():
                    start = int(first)
                    partial = True
            if start < 0 or start >= len(ASSET_PAYLOAD):
                self.send_response(416)
                self.send_header("Content-Length", "0")
                self.end_headers()
                return
            payload = ASSET_PAYLOAD[start:]
            self.send_response(206 if partial else 200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", str(len(payload)))
            if partial:
                self.send_header(
                    "Content-Range",
                    f"bytes {start}-{len(ASSET_PAYLOAD) - 1}/{len(ASSET_PAYLOAD)}",
                )
                try:
                    with RANGE_LOG.open("a", encoding="utf-8") as fh:
                        fh.write(f"range {range_header}\n")
                except OSError:
                    pass
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(payload)
            return
        if path == "/apro-win64.xml":
            asset_url = f"http://127.0.0.1:{self.server.server_address[1]}/assets/{ASSET_NAME}"
            payload = apro_live_manifest(asset_url).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/xml")
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(payload)
            return
        self.send_response(404)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def log_message(self, _format: str, *_args: object) -> None:
        return


class QuietServer(ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, _request: object, _client_address: object) -> None:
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


def build_fixture() -> None:
    if FIXTURE.exists():
        shutil.rmtree(FIXTURE)
    FIXTURE.mkdir(parents=True)
    (FIXTURE / "product_manifest.xml").write_text(PRODUCT_MANIFEST, encoding="utf-8")
    (FIXTURE / "apro-manifest.xml").write_text(APRO_MANIFEST, encoding="utf-8")
    (FIXTURE / "bad-manifest.xml").write_text(BAD_MANIFEST, encoding="utf-8")


def main() -> int:
    interpreter = find_interpreter()
    if interpreter is None:
        print("AutoIt3_x64.exe not found (searched AUTOIT_DIR, tools/autoit/install and standard install folders).")
        print("FAILURES: 1")
        return 2
    if shutil.which("powershell.exe") is None and not Path(r"C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe").is_file():
        print("Windows PowerShell was not found.")
        print("FAILURES: 1")
        return 2

    REPORT.parent.mkdir(parents=True, exist_ok=True)
    if REPORT.exists():
        REPORT.unlink()
    build_fixture()

    server = QuietServer(("127.0.0.1", 0), FixtureHandler)
    server_thread = threading.Thread(target=server.serve_forever, daemon=True)
    server_thread.start()
    try:
        port = server.server_address[1]
        base = f"http://127.0.0.1:{port}"
        test_env = os.environ.copy()
        test_env["AUTOIT_DIR"] = str(interpreter.parent)
        command = [
            str(interpreter),
            "/ErrorStdOut",
            str(HARNESS),
            str(REPORT),
            str(FIXTURE),
            base,
            str(RANGE_LOG),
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
            print("The direct Acrobat download harness did not finish within 240 seconds.")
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
