#!/usr/bin/env python3
"""Regression checks for the Photoshop 2026 27.2.0.15 exact-build profile.

The static checks always run. When the decoded official 27.2.0.15 executable
is present (work/issue17/ps272-original or --binary), the script also proves
that the reviewed GenP 3.8.0 Photoshop 27.2 pattern set, not the legacy
generic photoshop.exe list, produces the recorded patched SHA-256.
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
    ROOT
    / "work"
    / "issue17"
    / "ps272-original"
    / "Photoshop-27.2.0.15.original.exe"
)

PROFILE_KEY = "photoshop.exe|27.2.0.15"
ORIGINAL_SHA256 = "FF9B96A5EAFF0F161F71A372F145C4E3C4FAC63DABC2C5767F0F0DCC7B253EA5"
PATCHED_SHA256 = "471BCA7C072E8EDF280EAB4BA58147ED43F7826AB5D0C19E145169A6338020D2"
OLD_GENERIC_OUTPUT_SHA256 = "ED343A987B4662C20CF0609A8AFBD061FB72B99A95235DC3569A96B90E2AC00A"

# Pattern order and bytes from the GenP CGP v3.8.0 config, the release that
# fixed the Photoshop 27.2+ crash. This differs from the legacy generic
# photoshop.exe list in two places: the generalized ProfileExpired8A form and
# no ProfileStateOverride1-3 entries.
PATTERN_PAIRS = [
    (
        "Banner2",
        "000000000000000072656C6174696F6E",
        "000000000000000078656C6174696F6E",
        1,
    ),
    (
        "CmpEax63",
        "8B????85C074??83F80674????83????007D",
        "C7????0300000083F8067400??83????00EB",
        1,
    ),
    (
        "Profile1",
        "00007504488D4850",
        "00007500488D4850",
        1,
    ),
    (
        "photoshop-27.2.0.15-ProfileExpired7C",
        "E8????????????75??B918000000E8????????48????????????4885C00F84????0000",
        "E8????????????6690B918000000E8????????48????????????4885C0660F1F440000",
        3,
    ),
    (
        "photoshop-27.2.0.15-ProfileExpired8A",
        "00C740??01000000??????????????4889??C7??109201",
        "00C740??01000000??????????????4889??C7??100000",
        1,
    ),
    (
        "RunningVulture4",
        "90C7442448BE020000",
        "90C7442448BD020000",
        2,
    ),
    (
        "ValidateLicense2",
        "83F8040F95C281C293010000",
        "83F8040F95C2BA0000000090",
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
    with path.open("r", encoding="utf-8-sig") as f:
        cp.read_file(f)
    return cp


def pattern_hits(hex_data: str, search: str) -> list[re.Match[str]]:
    regex = "".join("." if c == "?" else c for c in search.upper())
    return [m for m in re.finditer(regex, hex_data) if m.start() % 2 == 0]


def apply_configured_patterns(
    data: bytes, pairs: list[tuple[str, str, str, int]]
) -> bytes:
    out = bytearray(data)
    for name, search, replace, expected_hits in pairs:
        hits = pattern_hits(bytes(out).hex().upper(), search.upper())
        check(
            len(hits) == expected_hits,
            f"{name} occurs exactly {expected_hits} time(s) in the original binary",
            f"hits={len(hits)}",
        )
        for hit in reversed(hits):
            position = hit.start() // 2
            full = hit.group().upper()
            resolved = "".join(full[i] if c == "?" else c for i, c in enumerate(replace))
            out[position : position + len(replace) // 2] = bytes.fromhex(resolved)
    return bytes(out)


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--binary",
        default=os.environ.get("PHOTOSHOP_272_BINARY", str(DEFAULT_BINARY)),
        help="optional decoded official Photoshop 27.2.0.15 executable to validate",
    )
    args = ap.parse_args()

    cfg_bytes = CONFIG.read_bytes()
    staged_bytes = STAGED_CONFIG.read_bytes()
    check(cfg_bytes == staged_bytes, "work and staged config.ini are byte-identical")
    check(not cfg_bytes.startswith(b"\xef\xbb\xbf"), "config.ini has no UTF-8 BOM")

    cp = parse_config(CONFIG)
    exact = cp.get("ExactBuilds", PROFILE_KEY, fallback="").strip()
    check(
        exact.upper() == f"{ORIGINAL_SHA256}|{PATCHED_SHA256}",
        "ExactBuilds carries the verified 27.2.0.15 original and patched SHA-256",
        exact,
    )

    custom = dict(cp.items("CustomPatterns"))
    check(PROFILE_KEY in custom, "CustomPatterns has a version-gated Photoshop 27.2.0.15 key")
    names = [v.strip().strip('"') for v in custom.get(PROFILE_KEY, "").split(",") if v.strip()]
    expected_names = [name for name, _, _, _ in PATTERN_PAIRS]
    check(names == expected_names, "the 27.2.0.15 profile selects the seven reviewed patterns", repr(names))

    patches = dict(cp.items("Patches"))
    for name, search, replace, _ in PATTERN_PAIRS:
        check(name in patches, f"Patches defines {name}")
        pair = [v.strip().strip('"') for v in patches.get(name, "").split("|")]
        check(len(pair) == 2, f"{name} has search and replacement fields", repr(pair))
        if len(pair) == 2:
            check(pair[0].upper() == search.upper(), f"{name} search bytes match the reviewed 27.2.0.15 pattern")
            check(pair[1].upper() == replace.upper(), f"{name} replacement matches the reviewed 27.2.0.15 patch")
        check(len(search) == len(replace), f"{name} keeps equal search and replacement length")

    main_text = MAIN.read_text(encoding="utf-8-sig")
    check('["CustomPatterns", 101]' in main_text, "CustomPatterns expected count is 101")
    check('["ExactBuilds", 26]' in main_text, "ExactBuilds expected count is 26")
    check('["Patches", 249]' in main_text, "Patches expected count is 249")

    source_text = PROFILE_SOURCE.read_text(encoding="utf-8-sig")
    check(
        'Number($aMinor[0]) >= 2 And $sVersion <> "27.11.0.26"' in source_text,
        "unverified Photoshop 2026 builds from 27.2 onward are blocked",
    )
    check(
        "only 27.2.0.15 and 27.11.0.26 have verified Photoshop 2026 profiles." in source_text,
        "the block message names the two verified Photoshop 2026 profiles",
    )
    check(
        OLD_GENERIC_OUTPUT_SHA256 != PATCHED_SHA256,
        "legacy generic Photoshop output is distinct from the verified 27.2.0.15 output",
    )

    support_doc = (ROOT / "docs" / "ADOBE_APP_BUILD_SUPPORT.md").read_text(encoding="utf-8")
    check(
        "| Photoshop | Current | 28.1.0.12, 28.0.1.8, 27.2.0.15 |" in support_doc,
        "support table lists the Photoshop 27.2.0.15 exact profile",
    )
    check(
        '"Photoshop|27.2.0.15"' in (ROOT / "analysis" / "adobe_support_evidence.json").read_text(encoding="utf-8"),
        "evidence ledger has a Photoshop 27.2.0.15 entry",
    )

    binary = Path(args.binary)
    if not binary.is_file():
        print("binary: SKIP (verified Photoshop 27.2.0.15 fixture is not present)")
    else:
        data = binary.read_bytes()
        digest = hashlib.sha256(data).hexdigest().upper()
        if digest == ORIGINAL_SHA256:
            check(data[:2] == b"MZ", "fixture is a PE executable")
            candidate = apply_configured_patterns(data, PATTERN_PAIRS)
            check(
                hashlib.sha256(candidate).hexdigest().upper() == PATCHED_SHA256,
                "applying the configured patterns reproduces the verified patched SHA-256",
                hashlib.sha256(candidate).hexdigest().upper(),
            )
            legacy = apply_configured_patterns(
                data,
                [
                    ("Banner2", PATTERN_PAIRS[0][1], PATTERN_PAIRS[0][2], 1),
                    ("CmpEax63", PATTERN_PAIRS[1][1], PATTERN_PAIRS[1][2], 1),
                    ("Profile1", PATTERN_PAIRS[2][1], PATTERN_PAIRS[2][2], 1),
                    (
                        "legacy ProfileExpired9",
                        "E8????????????75??B918000000E8????????48????????????4885C00F84????0000",
                        "E8????????????6690B918000000E8????????48????????????4885C0660F1F440000",
                        3,
                    ),
                    (
                        "legacy ProfileStateOverride1",
                        "C7411092010000488D4110488906488B5E0848894E08E9",
                        "C7411000000000488D4110488906488B5E0848894E08E9",
                        1,
                    ),
                    (
                        "legacy ProfileStateOverride2",
                        "C7411093010000488D4110488906488B5E0848894E08E9",
                        "C7411000000000488D4110488906488B5E0848894E08E9",
                        1,
                    ),
                    (
                        "legacy ProfileStateOverride3",
                        "C7411094010000488D4110488906488B5E0848894E08E9",
                        "C7411000000000488D4110488906488B5E0848894E08E9",
                        1,
                    ),
                    ("RunningVulture4", PATTERN_PAIRS[5][1], PATTERN_PAIRS[5][2], 2),
                    ("ValidateLicense2", PATTERN_PAIRS[6][1], PATTERN_PAIRS[6][2], 1),
                ],
            )
            check(
                hashlib.sha256(legacy).hexdigest().upper() == OLD_GENERIC_OUTPUT_SHA256,
                "the legacy generic pattern list reproduces the old output hash",
                hashlib.sha256(legacy).hexdigest().upper(),
            )
        elif digest == PATCHED_SHA256:
            print("binary: already carries the verified patched SHA-256")
        else:
            print(f"binary: SKIP (hash {digest} is not the verified original or patched output)")

    print(f"FAILURES: {failures}")
    print("RESULT: PASS" if failures == 0 else "RESULT: FAIL")
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
