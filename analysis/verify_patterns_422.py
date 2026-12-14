import configparser, re, os, hashlib

CFG = r"analysis/reference/genp-4.2.2-release/v4.2.2/GenP/config.ini"
EXT = r"analysis/cc6111/extracted"
cp = configparser.ConfigParser(interpolation=None)
cp.optionxform = str
cp.read(CFG, encoding="utf-8-sig")
patches = dict(cp.items("Patches"))
custom = dict(cp.items("CustomPatterns"))

def regex_for(pat_hex):
    pat_hex = pat_hex.strip().upper()
    parts = []
    for i in range(0, len(pat_hex), 2):
        h = pat_hex[i:i+2]
        parts.append(b"." if h == "??" else re.escape(bytes([int(h, 16)])))
    return re.compile(b"".join(parts), re.DOTALL)

def find(data, pat_hex):
    return [m.span() for m in regex_for(pat_hex).finditer(data)]

targets = {
    "appspanelbl.dll": ["packages_ACC_AppsPanel_AppsPanel__AppsPanelBL.dll"],
    "containerbl.dll": ["packages_ACC_ACCC_ACCC__ContainerBL.dll"],
    "hdpim.dll": ["packages_ACC_HDCore_HDCore__HDPIM.dll", "packages_ADC_HDBox_HDBox__HDPIM.dll"],
    "adobe desktop service.exe": ["packages_ADC_ADS_ADS__Adobe Desktop Service.exe"],
}
for cfg_name, names in targets.items():
    if cfg_name not in custom:
        print(f"\n=== {cfg_name}: (not in 4.2.2 custom patterns)")
        continue
    pat_names = [p.strip().strip('"') for p in custom[cfg_name].split(",") if p.strip().strip('"')]
    print(f"\n=== {cfg_name} -> {pat_names}")
    for fn in names:
        data = open(os.path.join(EXT, fn), "rb").read()
        print(f"  FILE {fn} size={len(data)} md5={hashlib.md5(data).hexdigest()}")
        for pname in pat_names:
            if pname not in patches:
                print(f"    {pname}: MISSING PATCH DEFINITION")
                continue
            search, replace = [x.strip().strip('"') for x in patches[pname].split("|", 1)]
            sc = find(data, search)
            rc = find(data, replace) if "?" not in replace else []
            print(f"    {pname}: search_matches={len(sc)} replace_matches={len(rc)}")
