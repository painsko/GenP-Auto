"""Verify Creative Cloud source/config support.

Checks:
  * legacy 4.9.0.515 / 4.3.0.256 package pattern mapping (the "6.11.1
    fallback" that was actually built from the legacy KCCC package)
  * expected generic pattern hit counts on the legacy package binaries
  * patched SHA-256 equals the profile hash hardcoded in the AutoIt source
  * 6.11.0 profile hashes and specific patterns remain intact
  * real CC 6.11.1.1.9 profiles (ContainerBL/HDPIM 6.11.1.6, AppsPanelBL
    6.11.0.479) are present in the source, and - when the extracted 6.11.1.1.9
    binaries are available under work/cc6111-live/esd6111-binaries - the
    generic pattern lists produce the expected original/patched hashes
"""
import configparser
import hashlib
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "work", "GenP-v4.2.2-UI")
SRC = os.path.join(SRC_DIR, "GenP-v4.2.2.au3")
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
REAL6111 = {
    "packages_ADC_AppsPanel_AppsPanel__AppsPanelBL.dll": (
        "appspanelbl.dll",
        "4C1158F488EF264D37311C18C1A99AB3C006507A58E42AA616B8EEC59AF23178",
        "6924F19E5C9EBEA3CC0851D53AE518D3B61CA244D76503ADD83AB5004BF26473",
        10,
    ),
    "packages_ADC_ADS_ADS__ContainerBL.dll": (
        "containerbl.dll",
        "4B3199CE0FC4E765EF84E546A6A4D7C4190282C8D94A6C742FD8A862C75C1E2A",
        "82F69E58BDF0F5E72BC83096072016CCFF3D3C7EE22B7CA437B6C1D409477289",
        2,
    ),
    "packages_ADC_HDBox_HDBox__HDPIM.dll": (
        "hdpim.dll",
        "FE782426C5D675513933E249A63CE9103F864A0A7FF424005BF7522A2BE9544C",
        "1B65AB2C7E8F98C8A08559F0FC546BADE84E454C79179F83047654C435994F00",
        3,
    ),
}
REAL6111_DIR = os.path.join(ROOT, "work", "cc6111-live", "esd6111-binaries")

cp = configparser.ConfigParser(interpolation=None)
cp.optionxform = str
cp.read(CFG, encoding="utf-8")
patches = dict(cp.items("Patches"))
custom = dict(cp.items("CustomPatterns"))
# The engine was split into includes (2026-12-15); profile code lives in
# includes/patch-profiles.au3. Check against the complete engine source.
src_parts = [open(SRC, encoding="utf-8-sig").read()]
includes_dir = os.path.join(SRC_DIR, "includes")
if os.path.isdir(includes_dir):
    for name in sorted(os.listdir(includes_dir)):
        if name.endswith(".au3"):
            src_parts.append(open(os.path.join(includes_dir, name), encoding="utf-8-sig").read())
src = "\n".join(src_parts)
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


print("== legacy 4.9.0.515 / 4.3.0.256 fallback package ==")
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

print("== real CC 6.11.1.1.9 (ContainerBL/HDPIM 6.11.1.6) ==")
for fname, (key, orig_exp, patched_exp, exp_hits) in REAL6111.items():
    check(orig_exp in src and patched_exp in src, f"{fname}: original and patched hashes present in source")
    if os.path.isfile(os.path.join(REAL6111_DIR, fname)):
        data = open(os.path.join(REAL6111_DIR, fname), "rb").read()
        names = [x.strip().strip('"') for x in custom[key].split(",") if x.strip().strip('"')]
        out, hits = apply_patterns(data, names)
        check(hits == exp_hits, f"{fname}: {key} patterns hit={hits} (expected {exp_hits})")
        check(hashlib.sha256(data).hexdigest().upper() == orig_exp, f"{fname}: original hash matches 6.11.1.1.9 binary")
        check(hashlib.sha256(out).hexdigest().upper() == patched_exp, f"{fname}: patched hash matches profile")
    else:
        print(f"INFO {fname}: extracted 6.11.1.1.9 binary not present (source hashes checked only)")
check('ElseIf $sVersion = "6.11.1.6" Then' in src, "6.11.1.6 profile branch present in source")
gate_match = re.search(
    r"Func _CCOSNativeBuildSupported\(\$sFilePath\)(.*?)\nEndFunc",
    src,
    re.S,
)
gate_src = gate_match.group(1) if gate_match else ""
check(gate_match is not None, "CC OS-override gate is present")
check(
    "Local $aProfile = _CreativeCloudNativeProfile($sFilePath)" in gate_src,
    "CC OS-override gate uses _CreativeCloudNativeProfile",
)
check(
    "$aProfile[0]" in gate_src and "$sOriginalHash = $aProfile[0]" in gate_src,
    "CC OS-override gate accepts the profile's own original hash",
)
check(
    "4C1158F488EF264D37311C18C1A99AB3C006507A58E42AA616B8EEC59AF23178" not in gate_src,
    "CC OS-override gate has no stale hardcoded build allowlist",
)

print("RESULT:", "PASS" if not fail else "FAIL")
sys.exit(0 if not fail else 2)
