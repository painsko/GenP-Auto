#!/usr/bin/env python3
"""Regression checks for the Lightroom Classic 16.0.1.1 safe profile.

The static checks always run. When the decoded official Lightroom.exe from
AdobeLightroom-mul.zip (16.0.1.202611171809) is present, the script also
proves that all configured matches on the original produce the recorded
patched SHA-256. The v4.2.2.20 GenP 4.2.1 pattern copy made the live app close
immediately, so the v4.2.2.19 profile is restored and guarded here.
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
PROFILE_SOURCE = ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "patch-profiles.au3"
DEFAULT_BINARY = (
    ROOT / "work" / "issue-audit-20261227" / "ltrm1601-files" / "Lightroom.exe"
)

PROFILE_KEY = "lightroom_classic.exe|16.0.1.1"
ORIGINAL_SHA256 = "BF633604E036D259670511971F12F681D81A9DF6186D2C594005E88A05E905FB"
PATCHED_SHA256 = "43355F06CCA8B2D9AC69B0C1D99BF9A804777A3C89E49FC5CC1B9D2F3FFBFFB0"

PATTERN_PAIRS = [
    (
        "Banner",
        "72656C6174696F6E7368697050726F66696C65",
        "78656C6174696F6E7368697050726F66696C65",
        27,
    ),
    (
        "Banner2",
        "000000000000000072656C6174696F6E",
        "000000000000000078656C6174696F6E",
        8,
    ),
    (
        "CmpEax63",
        "8B????85C074??83F80674????83????007D",
        "C7????0300000083F8067400??83????00EB",
        1,
    ),
    (
        "LR160LicenseMode",
        "8987C000000048C787C4000000050000004533FF0FB685480100008887CC000000488B45704889",
        "8987C000000048C787C4000000040000004533FF0FB685480100008887CC000000488B45704889",
        1,
    ),
    (
        "LR161Status402",
        "FC856800488D0D5D0D25010F57C00F1100488908488D4810C70192010000E968040000660F6F05FDF52501488D55D8488D4DB8C745C8CC802E00F30F7F45B8E8",
        "FC856800488D0D5D0D25010F57C00F1100488908488D4810C70100000000E968040000660F6F05FDF52501488D55D8488D4DB8C745C8CC802E00F30F7F45B8E8",
        1,
    ),
    (
        "LR161Status403",
        "488D0D????????0F57C00F1100488908488D4810C70193010000E9CD030000",
        "488D0D????????0F57C00F1100488908488D4810C70100000000E9CD030000",
        1,
    ),
    (
        "LR161Status404",
        "BA846800488D0D1B0C25010F57C00F1100488908488D4810C70194010000E926030000660F6F050BF12501488D55D8488D4DB8C745C8D88D3FD9F30F7F45B866",
        "BA846800488D0D1B0C25010F57C00F1100488908488D4810C70100000000E926030000660F6F050BF12501488D55D8488D4DB8C745C8D88D3FD9F30F7F45B866",
        1,
    ),
]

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
    with path.open("r", encoding="utf-8-sig") as stream:
        cp.read_file(stream)
    return cp


def pattern_hits(hex_data: str, search: str) -> list[re.Match[str]]:
    regex = "".join("." if c == "?" else c for c in search.upper())
    return [m for m in re.finditer(regex, hex_data) if m.start() % 2 == 0]


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--binary",
        default=os.environ.get("LIGHTROOM_CLASSIC_1601_BINARY", str(DEFAULT_BINARY)),
        help="optional decoded official Lightroom Classic 16.0.1.1 executable",
    )
    args = parser.parse_args()

    cfg_bytes = CONFIG.read_bytes()
    staged_bytes = STAGED_CONFIG.read_bytes()
    check(cfg_bytes == staged_bytes, "work and staged config.ini are byte-identical")
    check(not cfg_bytes.startswith(b"\xef\xbb\xbf"), "config.ini has no UTF-8 BOM")
    cp = parse_config(CONFIG)

    custom = dict(cp.items("CustomPatterns"))
    check(PROFILE_KEY in custom, "CustomPatterns has a Lightroom Classic 16.0.1.1 key")
    configured_names = [
        item.strip().strip('"')
        for item in custom.get(PROFILE_KEY, "").split(",")
        if item.strip()
    ]
    expected_names = [name for name, _search, _replace, _hits in PATTERN_PAIRS]
    check(
        configured_names == expected_names,
        "Lightroom Classic 16.0.1.1 selects the seven reviewed patterns",
        repr(configured_names),
    )
    check(
        not any(
            token in name.lower()
            for name in configured_names
            for token in ("good1", "profileexpired", "validatelicense4", "gencmpeax1")
        ),
        "Lightroom Classic 16.0.1.1 does not select the crash-prone GenP legacy writes",
        repr(configured_names),
    )

    patches = dict(cp.items("Patches"))
    for name, search, replace, expected_hits in PATTERN_PAIRS:
        check(name in patches, f"Patches defines {name}")
        pair = [value.strip().strip('"') for value in patches.get(name, "").split("|")]
        check(len(pair) == 2, f"{name} has search and replacement fields", repr(pair))
        if len(pair) == 2:
            check(pair[0].upper() == search, f"{name} search bytes match the reviewed pattern")
            check(pair[1].upper() == replace, f"{name} replacement matches the reviewed patch")
        check(len(search) == len(replace), f"{name} keeps equal search and replacement length")
        check(expected_hits > 0, f"{name} records its expected hit count")

    source_text = PROFILE_SOURCE.read_text(encoding="utf-8-sig")
    check(
        source_text.count(PATCHED_SHA256) == 3,
        "block, status and verify-output handlers use the restored patched SHA-256",
        f"count={source_text.count(PATCHED_SHA256)}",
    )
    check(
        "F7220E93E5C150C5F1E795B1C177C2A668CA6505FA901CD55E669CCF07604CB8" not in source_text,
        "the crashing v4.2.2.20 Lightroom Classic output is not accepted",
    )

    main_text = MAIN.read_text(encoding="utf-8-sig")
    check('["CustomPatterns", 113]' in main_text, "CustomPatterns expected count is 113")
    check('["ExactBuilds", 38]' in main_text, "ExactBuilds expected count is 38")
    check('["Patches", 248]' in main_text, "Patches expected count is 248")

    support_doc = (ROOT / "docs" / "ADOBE_APP_BUILD_SUPPORT.md").read_text(encoding="utf-8")
    check(
        "| Lightroom Classic | Older only | 15.6.0.2, 16.0.0.13, 16.0.1.1 |" in support_doc,
        "support table still lists Lightroom Classic 16.0.1.1",
    )
    check(
        '"Lightroom Classic|16.0.1.1"' in (ROOT / "analysis" / "adobe_support_evidence.json").read_text(encoding="utf-8"),
        "evidence ledger has a Lightroom Classic 16.0.1.1 entry",
    )

    binary = Path(args.binary)
    if not binary.is_file():
        print("Lightroom.exe fixture: SKIP (official decoded file is not present)")
    else:
        data = binary.read_bytes()
        digest = hashlib.sha256(data).hexdigest().upper()
        if digest == ORIGINAL_SHA256:
            check(data[:2] == b"MZ", "Lightroom.exe fixture is a PE executable")
            original_hex = data.hex().upper()
            replacements: list[tuple[int, bytes, str]] = []
            for name, search, replace, expected_hits in PATTERN_PAIRS:
                hits = pattern_hits(original_hex, search)
                check(len(hits) == expected_hits, f"{name} matches the original {expected_hits} time(s)", f"hits={len(hits)}")
                for hit in hits:
                    position = hit.start() // 2
                    full = hit.group().upper()
                    resolved = "".join(full[i] if c == "?" else c for i, c in enumerate(replace))
                    replacements.append((position, bytes.fromhex(resolved), name))
            merged: list[tuple[int, bytes]] = []
            compatible = True
            for position, replacement, _name in sorted(replacements, key=lambda item: item[0]):
                if merged:
                    last_position, last_bytes = merged[-1]
                    last_end = last_position + len(last_bytes)
                    if position < last_end:
                        overlap = min(last_end - position, len(replacement))
                        if last_bytes[position - last_position : position - last_position + overlap] != replacement[:overlap]:
                            compatible = False
                            break
                        if len(replacement) > overlap:
                            merged[-1] = (last_position, last_bytes + replacement[overlap:])
                        continue
                merged.append((position, replacement))
            check(compatible, "overlapping configured matches agree on their shared bytes")
            check(len(merged) == 32, "40 raw matches merge into 32 file-order replacements", f"merged={len(merged)}")
            candidate = bytearray(data)
            for position, replacement in merged:
                candidate[position : position + len(replacement)] = replacement
            actual = hashlib.sha256(candidate).hexdigest().upper()
            check(
                actual == PATCHED_SHA256,
                "configured Lightroom.exe matches reproduce the restored patched SHA-256",
                actual,
            )
        elif digest == PATCHED_SHA256:
            print("Lightroom.exe fixture: already carries the restored patched SHA-256")
        else:
            print(f"Lightroom.exe fixture: SKIP (hash {digest} is not the verified original or output)")

    print(f"FAILURES: {failures}")
    print("RESULT: PASS" if failures == 0 else "RESULT: FAIL")
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
