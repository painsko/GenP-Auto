"""Apply the CC 6.11.1 generic fallback patterns exactly like GenP does and report hashes.

The fallback mirrors the official GenP v4.2.1 config (Acc2/Acc3) that the GenP wiki
lists as supporting Creative Cloud 6.11.1.1.9.  Used to derive the SHA-256 original
and patched hashes for the 6.11.1 profiles in the AutoIt source.
"""
import configparser
import hashlib
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P421 = os.path.join(ROOT, "analysis", "autoit", "config.ini")
CC6111 = os.path.join(ROOT, "analysis", "cc6111", "extracted")
OUT = os.path.join(ROOT, "analysis", "cc6111", "patched_generic")

TARGETS = {
    "packages_ACC_AppsPanel_AppsPanel__AppsPanelBL.dll": ["Acc2"],
    "packages_ACC_ACCC_ACCC__ContainerBL.dll": ["Acc3"],
    "packages_ACC_HDCore_HDCore__HDPIM.dll": ["Acc3"],
    "packages_ADC_HDBox_HDBox__HDPIM.dll": ["Acc3"],
}


def load_patches(path):
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    cp.read(path, encoding="utf-8-sig")
    return dict(cp.items("Patches"))


def parse(pat):
    return pat.strip().strip('"')


def apply_pair(data, pat):
    """Byte-accurate emulation: wildcard nibbles in replace copy the hit hex."""
    search, replace = [parse(x) for x in pat.split("|", 1)]
    assert len(search) == len(replace) and len(search) % 2 == 0
    rx = b"".join(
        b"." if search[i:i + 2] == "??" else re.escape(bytes([int(search[i:i + 2], 16)]))
        for i in range(0, len(search), 2)
    )
    out = bytearray(data)
    hits = 0
    for m in re.finditer(rx, data):
        hit = m.group(0).hex().upper()
        final = "".join(hit[i] if c == "?" else c for i, c in enumerate(replace.upper()))
        out[m.start():m.end()] = bytes.fromhex(final)
        hits += 1
    return bytes(out), hits


patches = load_patches(P421)
os.makedirs(OUT, exist_ok=True)
for name, pnames in TARGETS.items():
    src = os.path.join(CC6111, name)
    data = open(src, "rb").read()
    cur = data
    for pn in pnames:
        cur, hits = apply_pair(cur, patches[pn])
        print(f"{name}: {pn} hits={hits}")
    print(f"  size={len(cur)}")
    print(f"  orig  sha256={hashlib.sha256(data).hexdigest().upper()}")
    print(f"  patch sha256={hashlib.sha256(cur).hexdigest().upper()}")
    open(os.path.join(OUT, name), "wb").write(cur)
    # Also confirm search patterns do not match the patched output again (no cascade).
    for pn in pnames:
        again, hits2 = apply_pair(cur, patches[pn])
        print(f"  {pn} re-match on output: {hits2}")
