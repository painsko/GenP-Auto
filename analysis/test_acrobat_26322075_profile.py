#!/usr/bin/env python3
"""Regression checks for the Acrobat 26.3.22075.0 and NGL 1.17.0.4 profiles.

The static checks always run. When the official Acrobat 26.3.22075.0 files
from the admin-extracted WWMUI/MSI/MSP image are present
(work/issue16-acrobat/fixtures or --fixture), the script also proves that the
configured patterns hit with the recorded counts and reproduce all six exact
patched SHA-256 values.
"""
from __future__ import annotations

import argparse
import configparser
import hashlib
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "work" / "GenP-v4.2.2-UI" / "config.ini"
STAGED_CONFIG = ROOT / "GenP-Auto" / "config.ini"
MAIN = ROOT / "work" / "GenP-v4.2.2-UI" / "GenP-v4.2.2.au3"
SUPPORT_DOC = ROOT / "docs" / "ADOBE_APP_BUILD_SUPPORT.md"
LEDGER = ROOT / "analysis" / "adobe_support_evidence.json"
DEFAULT_FIXTURE = ROOT / "work" / "issue16-acrobat" / "fixtures"

# name -> version, original SHA-256, patched SHA-256, absolute pattern hit counts.
PROFILES = {
    "acrobat.dll": (
        "26.3.22075.0",
        "00C26EB347EC88AC1A63CFBC849D21E89A70D55B5304693ECF604A718C398821",
        "EE5D7A003EC70801A1512B71E014C6A8244CD92A5F59E81C8AF707A9A4991CD7",
        {"Acrobat3": 1, "Acrobat6": 0, "Acrobat7": 0, "Good1": 1},
    ),
    "acrodistdll.dll": (
        "26.3.22075.0",
        "05CBBF5590B3471B3E8110285A35F3C00E846C51DA08CA41A517BC3D6E6AE45C",
        "62571D81E51E6C56E2FEBAD7DBA828AF3274B2A9BA0034BBFE031153381318B5",
        {"Acrodist4": 1, "AcroNew": 1, "AcroNew2": 0},
    ),
    "acrotray.exe": (
        "26.3.22075.0",
        "793938CC42CCA05B2901E08E8169BAB494777A639298B3856559240036153B12",
        "FE327E8564B4C40D918641CE112881329BB34B8BF226642BB26001A7F5B2479E",
        {"AcroNew": 1, "AcroNew2": 0},
    ),
    "adobecollabsync.exe": (
        "26.3.22075.0",
        "2BA4820902047B602C5A8E59E6679BE98C23B6589B1B78DF582664A89646EB8F",
        "CB459A6B8338EEB28A354B22B4061977B85F12294B0E91A8C7DC1D9A7C9D316E",
        {"Banner2": 1, "Profile2": 1, "ValidateLicense2": 1},
    ),
    "adobe_licensing_wf_acro.exe": (
        "1.17.0.4",
        "F260AC3B6793C46E1EFDF7AD3D7149D277BD78EA68D45900A9E7992F1D52B3DE",
        "D294910112182274EBEBE93734128F13CAB6E7AFA369FFEB51D92D777E2F9624",
        {"Acro_WF_A": 0, "Acro_WF_B": 0, "Acro_WF_B2": 1},
    ),
    "adobe_licensing_wf_helper_acro.exe": (
        "1.17.0.4",
        "5726953D7CC625EBC2678598F77E15CFDE41E4A8D5E34EEE83A3191C673F4D33",
        "76119067DAE50121392208ADCEA45A600CB6CAB35C938AC6E70CB627960333C5",
        {"Acro_Helper": 0, "Acro_Helper2": 1},
    ),
}
FIXTURE_REL = {
    "acrobat.dll": "Acrobat.dll",
    "acrodistdll.dll": "acrodistdll.dll",
    "acrotray.exe": "acrotray.exe",
    "adobecollabsync.exe": "AdobeCollabSync.exe",
    "adobe_licensing_wf_acro.exe": r"NGL\cefWorkflow\adobe_licensing_wf_acro.exe",
    "adobe_licensing_wf_helper_acro.exe": r"NGL\cefWorkflow\adobe_licensing_wf_helper_acro.exe",
}

failures = 0


def check(condition: bool, label: str, detail: str = "") -> None:
    global failures
    if condition:
        print(f"PASS: {label}")
    else:
        failures += 1
        print(f"FAIL: {label}" + (f" ({detail})" if detail else ""))


def parse_config(path: Path) -> configparser.ConfigParser:
    cp = configparser.ConfigParser(interpolation=None, strict=True)
    cp.optionxform = str
    with path.open("r", encoding="utf-8-sig") as f:
        cp.read_file(f)
    return cp


def names(value: str) -> list[str]:
    return [part.strip().strip('"') for part in value.split(",") if part.strip()]


def pair(value: str) -> tuple[str, str]:
    left, right = value.split("|")[:2]
    return left.strip('"'), right.strip('"')


def pattern_hits(hex_data: str, search: str) -> list[re.Match[str]]:
    regex = "".join("." if c == "?" else c for c in search.upper())
    return [m for m in re.finditer(regex, hex_data) if m.start() % 2 == 0]


def apply_configured(data: bytes, cp: configparser.ConfigParser, key: str):
    names_for_key = names(cp["CustomPatterns"].get(key, ""))
    enable_good1 = cp["Options"].get("EnableGood1", "1").strip() == "1"
    out = bytearray(data)
    for pattern in names_for_key:
        if pattern == "Good1" and not enable_good1:
            continue
        search, replace = pair(cp["Patches"][pattern])
        hits = pattern_hits(bytes(out).hex().upper(), search.upper())
        expected = PROFILES[key.split("|", 1)[0]][3][pattern]
        check(
            len(hits) == expected,
            f"{key}: {pattern} hits {expected}",
            f"hits={len(hits)}",
        )
        for hit in reversed(hits):
            position = hit.start() // 2
            full = hit.group().upper()
            resolved = "".join(full[i] if c == "?" else c for i, c in enumerate(replace))
            out[position:position + len(replace) // 2] = bytes.fromhex(resolved)
    return bytes(out)


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--fixture",
        default=os.environ.get("ACROBAT_26322075_FIXTURE", str(DEFAULT_FIXTURE)),
        help="optional directory with the six official 26.3.22075.0 files",
    )
    args = ap.parse_args()

    work = CONFIG.read_bytes()
    staged = STAGED_CONFIG.read_bytes()
    check(work == staged, "work and staged config.ini are byte-identical")
    check(not work.startswith(b"\xef\xbb\xbf"), "config.ini has no UTF-8 BOM")
    cp = parse_config(CONFIG)
    check(len(cp["CustomPatterns"]) == 107, "CustomPatterns count is 107", str(len(cp["CustomPatterns"])))
    check(len(cp["ExactBuilds"]) == 32, "ExactBuilds count is 32", str(len(cp["ExactBuilds"])))

    for name, (version, original, patched, _hits) in PROFILES.items():
        key = f"{name}|{version}"
        value = cp["ExactBuilds"].get(key, "")
        check(value.upper() == f"{original}|{patched}", f"ExactBuilds carries the verified pair for {key}", value[:80])
        check(
            names(cp["CustomPatterns"].get(key, "")) == names(cp["CustomPatterns"].get(name, "")),
            f"CustomPatterns for {key} mirrors the generic pattern list",
        )
        check(
            names(cp["CustomPatterns"].get(key, "")) == list(_hits),
            f"CustomPatterns for {key} is the reviewed pattern list",
            cp["CustomPatterns"].get(key, ""),
        )

    main_text = MAIN.read_text(encoding="utf-8-sig")
    check('["CustomPatterns", 107]' in main_text, "engine expects 107 CustomPatterns")
    check('["ExactBuilds", 32]' in main_text, "engine expects 32 ExactBuilds")

    support = SUPPORT_DOC.read_text(encoding="utf-8")
    check(
        "| Acrobat | Current | 26.3.22210.0, 26.3.22075.0, 1.17.0.7, 1.17.0.4 |" in support,
        "support table lists both Acrobat builds and NGL helper versions",
    )
    import json

    ledger = json.loads(LEDGER.read_text(encoding="utf-8"))
    for key in ("Acrobat|26.3.22075.0", "Acrobat|1.17.0.4"):
        entry = ledger["entries"].get(key, {})
        check(entry.get("level") == "fixture", f"ledger has a fixture entry for {key}")
        check(bool(entry.get("references")), f"ledger references evidence for {key}")

    fixture = Path(args.fixture)
    missing = [rel for rel in FIXTURE_REL.values() if not (fixture / rel).is_file()]
    if missing:
        print(f"fixture: SKIP ({len(missing)} of 6 official 26.3.22075.0 files not present)")
    else:
        for name, (version, original, patched, _hits) in PROFILES.items():
            key = f"{name}|{version}"
            data = (fixture / FIXTURE_REL[name]).read_bytes()
            check(hashlib.sha256(data).hexdigest().upper() == original, f"{key} fixture is the official original")
            out = apply_configured(data, cp, key)
            check(
                hashlib.sha256(out).hexdigest().upper() == patched,
                f"{key} configured patterns reproduce the patched SHA-256",
            )

    print(f"FAILURES: {failures}")
    print("RESULT: " + ("PASS" if failures == 0 else "FAIL"))
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
