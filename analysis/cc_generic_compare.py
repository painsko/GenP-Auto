"""Compare generic 4.2.1 CC patterns and 6.11.0-specific 4.2.2 patterns on both CC packages."""
import configparser
import glob
import os
import re


def load(cfg):
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    cp.read(cfg, encoding="utf-8-sig")
    return dict(cp.items("Patches"))


def rx(p):
    p = p.strip().upper()
    out = b""
    for i in range(0, len(p), 2):
        h = p[i:i + 2]
        out += b"." if h == "??" else re.escape(bytes([int(h, 16)]))
    return re.compile(out, re.DOTALL)


p421 = load("analysis/autoit/config.ini")
p422 = load("work/GenP-v4.2.2-UI/config.ini")


def show(cfg, pat, path):
    s = cfg[pat].split("|")[0].strip().strip('"')
    data = open(path, "rb").read()
    ms = list(rx(s).finditer(data))
    print(f"  {pat}: matches={len(ms)} offsets={[hex(m.start()) for m in ms[:12]]}")
    for m in ms[:4]:
        a = max(0, m.start() - 24)
        b = min(len(data), m.end() + 24)
        print("     ctx:", data[a:b].hex(" "))


for ver, ext in [("6110", "analysis/cc6110/extracted"), ("6111", "analysis/cc6111/extracted")]:
    print("####", ver)
    for fn, pats in [
        ("appspanelbl.dll", ["Acc1", "Acc2", "Acc2Entitlement", "Acc2EntitlementWide"]),
        ("containerbl.dll", ["Acc3", "Acc3Container"]),
        ("hdpim.dll", ["Acc3", "Acc3HDPIM", "PimCore1", "PimOSRange611"]),
    ]:
        for p in sorted(glob.glob(ext + "/*" + fn)):
            print(os.path.basename(p))
            for pat in pats:
                cfg = p422 if pat in p422 else p421
                if pat in cfg:
                    show(cfg, pat, p)
    for p in sorted(glob.glob(ext + "/*Adobe Desktop Service.exe")):
        print(os.path.basename(p))
        show(p421, "AccAds", p)
