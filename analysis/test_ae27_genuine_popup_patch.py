#!/usr/bin/env python3
"""Regression checks for the AE 27.0.1.10 Genuine-alert popup-scheduler patch.

The static checks always run. When the verified 27.0.1.10 jpeg_wrapper.dll is
present (or passed with --binary), the script also proves that the configured
pattern occurs exactly once at the recorded RVAs and produces the configured
patched SHA-256. Unknown binaries are left alone and reported as skipped.
"""
from __future__ import annotations

import argparse
import configparser
import hashlib
import os
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "work" / "GenP-v4.2.2-UI" / "config.ini"
STAGED_CONFIG = ROOT / "GenP-Auto" / "config.ini"
MAIN = ROOT / "work" / "GenP-v4.2.2-UI" / "GenP-v4.2.2.au3"

TARGET_VALUE = r"jpeg_wrapper.dll|Adobe After Effects 2027\Support Files\jpeg_wrapper.dll"
PROFILE_KEY = "jpeg_wrapper.dll|27.0.1.10"
PATTERN_NAME = "AE27GenuinePopupSchedulerOff"
SEARCH = "48894C24084883EC38FF1521"
REPLACE = "C3894C24084883EC38FF1521"
ORIGINAL_SHA256 = "EBF18435BB660807055C361F1D3D5F5465C07F6C0C90A6B4DCD801C9B32CFDDA"
PATCHED_SHA256 = "C38AA954910665C5D6ED8C5A16D490525B6D608200250C7364CF48A008F7C009"
PATCH_FILE_OFFSET = 0x5A5A30
PATCH_RVA = 0x5A6630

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


def rva_to_file_offset(data: bytes, rva: int) -> int:
    """Minimal PE32+ RVA mapping without an external dependency."""
    if data[:2] != b"MZ":
        raise ValueError("not an MZ image")
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe : pe + 4] != b"PE\0\0":
        raise ValueError("missing PE signature")
    coff = pe + 4
    nsects = struct.unpack_from("<H", data, coff + 2)[0]
    opt_size = struct.unpack_from("<H", data, coff + 16)[0]
    opt = coff + 20
    if struct.unpack_from("<H", data, opt)[0] != 0x20B:
        raise ValueError("not PE32+")
    sect = opt + opt_size
    for i in range(nsects):
        base = sect + i * 40
        vsize, va, raw_size, raw_ptr = struct.unpack_from("<IIII", data, base + 8)
        if va <= rva < va + max(vsize, raw_size):
            return rva - va + raw_ptr
    raise ValueError(f"RVA 0x{rva:x} is not mapped by a section")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--binary",
        default=os.environ.get(
            "AE27_JPEG_WRAPPER",
            r"C:\Program Files\Adobe\Adobe After Effects 2027\Support Files\jpeg_wrapper.dll",
        ),
        help="optional jpeg_wrapper.dll 27.0.1.10 to validate",
    )
    args = ap.parse_args()

    cfg_bytes = CONFIG.read_bytes()
    staged_bytes = STAGED_CONFIG.read_bytes()
    check(cfg_bytes == staged_bytes, "work and staged config.ini are byte-identical")
    check(not cfg_bytes.startswith(b"\xef\xbb\xbf"), "config.ini has no UTF-8 BOM")

    cp = parse_config(CONFIG)
    check(
        TARGET_VALUE in dict(cp.items("TargetFiles")).values(),
        "TargetFiles includes the AE 2027 jpeg_wrapper.dll path",
    )
    custom = dict(cp.items("CustomPatterns"))
    names = [v.strip().strip('"') for v in custom.get(PROFILE_KEY, "").split(",") if v.strip()]
    check(PROFILE_KEY in custom, "CustomPatterns has a version-gated AE 27.0.1.10 jpeg_wrapper key")
    check(names == [PATTERN_NAME], "the 27.0.1.10 profile selects only the popup-scheduler patch", repr(names))

    patches = dict(cp.items("Patches"))
    check(PATTERN_NAME in patches, "Patches defines the popup-scheduler pattern")
    pair = [v.strip().strip('"') for v in patches.get(PATTERN_NAME, "").split("|")]
    check(len(pair) == 2, "patch has search and replacement fields")
    search, replace = pair if len(pair) == 2 else ("", "")
    check(search.upper() == SEARCH, "search bytes are the unique 12-byte prefix at RVA 0x5a6630")
    check(replace.upper() == REPLACE, "replacement changes only the entry byte to C3 (ret)")
    check(len(search) == len(replace) == 24, "search and replacement have the same byte length")

    exact = cp.get("ExactBuilds", PROFILE_KEY, fallback="").strip()
    check(exact.upper() == f"{ORIGINAL_SHA256}|{PATCHED_SHA256}", "ExactBuilds carries the verified original and patched SHA-256")

    main_text = MAIN.read_text(encoding="utf-8-sig")
    for label, value in (
        ('["TargetFiles", 85]', "TargetFiles count is updated to 85"),
        ('["CustomPatterns", 113]', "CustomPatterns count is updated to 113"),
        ('["ExactBuilds", 38]', "ExactBuilds count is updated to 38"),
        ('["Patches", 248]', "Patches count is updated to 248"),
    ):
        check(label in main_text, value)

    binary = Path(args.binary)
    if not binary.is_file():
        print("binary: SKIP (verified AE 27.0.1.10 jpeg_wrapper.dll is not present)")
    else:
        data = binary.read_bytes()
        digest = hashlib.sha256(data).hexdigest().upper()
        if digest not in (ORIGINAL_SHA256, PATCHED_SHA256):
            print("binary: SKIP (not the verified 27.0.1.10 original or patched output)")
        else:
            try:
                offset = rva_to_file_offset(data, PATCH_RVA)
            except ValueError as exc:
                check(False, "binary maps RVA 0x5a6630", str(exc))
            else:
                check(offset == PATCH_FILE_OFFSET, "binary maps RVA 0x5a6630 to file offset 0x5a5a30", hex(offset))
                if digest == ORIGINAL_SHA256:
                    hits = data.count(bytes.fromhex(SEARCH))
                    check(hits == 1, "the configured search pattern occurs exactly once", f"hits={hits}")
                    candidate = data.replace(bytes.fromhex(SEARCH), bytes.fromhex(REPLACE), 1)
                    check(candidate[offset] == 0xC3, "the candidate entry byte becomes C3")
                    check(
                        hashlib.sha256(candidate).hexdigest().upper() == PATCHED_SHA256,
                        "applying the configured pattern reproduces the verified patched SHA-256",
                    )
                else:
                    check(data[offset] == 0xC3, "patched binary has the C3 entry byte")

    print(f"FAILURES: {failures}")
    print("RESULT: PASS" if failures == 0 else "RESULT: FAIL")
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
