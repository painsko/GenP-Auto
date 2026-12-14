"""Verify Creative Cloud 6.11.1 (component 4.9.0.515) support in release source/config.

Checks:
  * config pattern mapping for the 4.9.0.515 / 4.3.0.256 fallback keys
  * expected generic pattern hit counts on the pristine 6.11.1 package binaries
  * patched SHA-256 equals the profile hash hardcoded in the AutoIt source
  * 6.11.0 profile hashes and specific patterns remain intact
"""
import configparser
import hashlib
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "work", "GenP-v4.2.2-UI", "GenP-v4.2.2.au3")
CFG = os.path.join(ROOT, "work", "GenP-v4.2.2-UI", "config.ini")
EX6110 = os.path.join(ROOT, "analysis", "cc6110", "extracted")
EX6111 = os.path.join(ROOT, "analysis", "cc6111", "extracted")

CC6111 = {
    "packages_ACC_AppsPanel_AppsPanel__AppsPanelBL.dll": ("appspanelbl.dll|4.9.0.515", "Acc2", 8),
    "packages_ACC_ACCC_ACCC__ContainerBL.dll": ("containerbl.dll|4.9.0.515", "Acc3", 1),
    "packages_ACC_HDCore_HDCore__HDPIM.dll": ("hdpim.dll|4.3.0.256", "Acc3", 1),
    "packages_ADC_HDBox_HDBox__HDPIM.dll": ("hdpim.dll|4.9.0.515", "Acc3", 1),
}
CC6110 = {
    "packages_ADC_AppsPanel_AppsPanel__AppsPanelBL.dll": [("Acc1", 1), ("Acc2Entitlement", 2), ("Acc2EntitlementWide", 1)],
    "packages_ADC_ADS_ADS__ContainerBL.dll": [("Acc3Container", 1), ("AccAppsPanelValidation611", 1)],
    "packages_ADC_HDBox_HDBox__HDPIM.dll": [("Acc3HDPIM", 1), ("PimCore1", 1), ("PimOSRange611", 1)],
}

cp = configparser.ConfigParser(interpolation=None)
cp.optionxform = str
cp.read(CFG, encoding="utf-8")
patches = dict(cp.items("Patches"))
custom = dict(cp.items("CustomPatterns"))
src = open(SRC, encoding="utf-8-sig").read()
fail = False


def check(cond, msg):
    global fail
    print(("OK   " if cond else "FAIL ") + msg)
    if not cond:
        fail = True


def apply_patterns(data, names):
    out = bytearray(data)
    hits_total = 0
    for name in names:
        search, replace = [x.strip().strip('"') for x in patches[name].split("|", 1)]
        check(len(search) == len(replace), f"{name}: search/replace length match")
        rx = b"".join(
            b"." if search[i:i + 2] == "??" else re.escape(bytes([int(search[i:i + 2], 16)]))
            for i in range(0, len(search), 2)
        )
        for m in re.finditer(rx, data):
            hit = m.group(0).hex().upper()
            final = "".join(hit[i] if c == "?" else c for i, c in enumerate(replace.upper()))
            out[m.start():m.end()] = bytes.fromhex(final)
            hits_total += 1
    return bytes(out), hits_total


print("== CC 6.11.1 fallback ==")
for fname, (key, pat, exp_hits) in CC6111.items():
    check(key in custom, f"CustomPatterns has key {key}")
    check(custom.get(key) == f'"{pat}"', f"{key} -> {pat}")
    check(pat in patches, f"[Patches] has {pat}")
    data = open(os.path.join(EX6111, fname), "rb").read()
    out, hits = apply_patterns(data, [pat])
    check(hits == exp_hits, f"{fname}: {pat} hits={hits} (expected {exp_hits})")
    patched_hash = hashlib.sha256(out).hexdigest().upper()
    orig_hash = hashlib.sha256(data).hexdigest().upper()
    check(patched_hash in src, f"{fname}: patched hash {patched_hash} present in source")
    check(orig_hash in src, f"{fname}: original hash {orig_hash} present in source")

print("== CC 6.11.0 regression ==")
for fname, names in CC6110.items():
    data = open(os.path.join(EX6110, fname), "rb").read()
    for name, expected in names:
        search = patches[name].split("|", 1)[0].strip().strip('"')
        rx = b"".join(
            b"." if search[i:i + 2] == "??" else re.escape(bytes([int(search[i:i + 2], 16)]))
            for i in range(0, len(search), 2)
        )
        hits = len(list(re.finditer(rx, data)))
        check(hits == expected, f"{fname}: {name} matches {hits} (expected {expected})")
for h in [
    "4C1158F488EF264D37311C18C1A99AB3C006507A58E42AA616B8EEC59AF23178",
    "6924F19E5C9EBEA3CC0851D53AE518D3B61CA244D76503ADD83AB5004BF26473",
    "F522B6A6F43FEDA19351269E82C50B9EE5068198275DEC663260EAAED1CC4AA8",
    "B37E168453386F28B144E0C5984A52F75A699F2D3D1FD8869BBFEF001C0486AB",
]:
    check(h in src, f"6.11.0 profile hash preserved: {h[:12]}...")

print("== source dispatch ==")
check("Func _CC6111PatternKey($sFilePath)" in src, "_CC6111PatternKey helper present")
check(src.count("_CC6111PatternKey(") >= 3, "helper is referenced from both pattern-selection paths")
check('"appspanelbl.dll|4.9.0.515"' in src and '"hdpim.dll|" & $sVersion' in src, "version keys resolved in source")

print("RESULT:", "PASS" if not fail else "FAIL")
sys.exit(0 if not fail else 2)
