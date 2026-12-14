import configparser, re, os, sys, hashlib

CFG = r"analysis/autoit/config.ini"
EXT = r"analysis/cc6111/extracted"

cp = configparser.ConfigParser(interpolation=None)
cp.optionxform = str
cp.read(CFG, encoding="utf-8-sig")
patches = dict(cp.items("Patches"))
custom = dict(cp.items("CustomPatterns"))

def hex_to_wildbyte_regex(pat_hex):
    pat_hex = pat_hex.strip().upper()
    if len(pat_hex) % 2:
        raise ValueError("odd length pattern")
    parts = []
    for i in range(0, len(pat_hex), 2):
        h = pat_hex[i:i+2]
        if h == "??":
            parts.append(b".")
        else:
            parts.append(re.escape(bytes([int(h, 16)])))
    return re.compile(b"".join(parts), re.DOTALL)

def find_matches(data, pat_hex):
    rx = hex_to_wildbyte_regex(pat_hex)
    return [m.span() for m in rx.finditer(data)]

def apply_pattern(data, pat_hex, rep_hex):
    """Apply one pattern; replacement ? keeps original byte. Returns new bytes, count."""
    pat_hex = pat_hex.strip().upper()
    rep_hex = rep_hex.strip().upper()
    if len(pat_hex) != len(rep_hex):
        return data, 0
    rx = hex_to_wildbyte_regex(pat_hex)
    positions = [m.span() for m in rx.finditer(data)]
    if not positions:
        return data, 0
    out = bytearray(data)
    n = len(pat_hex) // 2
    ph = [pat_hex[i:i+2] for i in range(0, len(pat_hex), 2)]
    rh = [rep_hex[i:i+2] for i in range(0, len(rep_hex), 2)]
    for (s, e) in positions:
        for j in range(n):
            if rh[j] == "??":
                continue
            out[s + j] = int(rh[j], 16)
    return bytes(out), len(positions)

targets = {
    "adobe desktop service.exe": [f"{EXT}/packages_ADC_ADS_ADS__Adobe Desktop Service.exe"],
    "containerbl.dll": [f"{EXT}/packages_ACC_ACCC_ACCC__ContainerBL.dll"],
    "appspanelbl.dll": [f"{EXT}/packages_ACC_AppsPanel_AppsPanel__AppsPanelBL.dll"],
    "hdpim.dll": [f"{EXT}/packages_ACC_HDCore_HDCore__HDPIM.dll", f"{EXT}/packages_ADC_HDBox_HDBox__HDPIM.dll"],
}

all_ok = True
for cfg_name, files in targets.items():
    pat_names = [p.strip().strip('"') for p in custom[cfg_name].split(",") if p.strip().strip('"')]
    print(f"\n=== {cfg_name} -> {pat_names}")
    for file in files:
        data = open(file, "rb").read()
        print(f"  FILE {os.path.basename(file)} size={len(data)} md5={hashlib.md5(data).hexdigest()}")
        for pname in pat_names:
            if pname not in patches:
                print(f"    {pname}: MISSING PATCH DEFINITION")
                all_ok = False
                continue
            search, replace = [x.strip().strip('"') for x in patches[pname].split("|", 1)]
            cnt = len(find_matches(data, search))
            cnt_rep = len(find_matches(data, replace)) if "?" not in replace else None
            print(f"    {pname}: search_matches={cnt}" + (f" replace_matches={cnt_rep}" if cnt_rep is not None else ""))
            if cnt == 0 and (cnt_rep in (0, None)):
                all_ok = False
                print("      -> NO MATCH (compatibility problem)")
            if cnt and len(search) // 2 != len(replace) // 2:
                print("      -> WARNING length mismatch")
print("\nOVERALL:", "ALL PATTERNS FOUND" if all_ok else "SOME PATTERNS DID NOT MATCH")
