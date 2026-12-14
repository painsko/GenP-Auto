import configparser, re, os, sys, hashlib, glob

def load(cfg):
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    cp.read(cfg, encoding="utf-8-sig")
    return dict(cp.items("CustomPatterns")), dict(cp.items("Patches"))

def regex_for(pat_hex):
    pat_hex = pat_hex.strip().upper()
    out = []
    for i in range(0, len(pat_hex), 2):
        h = pat_hex[i:i + 2]
        out.append(b"." if h == "??" else re.escape(bytes([int(h, 16)])))
    return re.compile(b"".join(out), re.DOTALL)

def count(data, pat_hex):
    return sum(1 for _ in regex_for(pat_hex).finditer(data))

def report(cfg_path, ext_dir, label):
    custom, patches = load(cfg_path)
    print(f"\n############ {label} :: {os.path.basename(cfg_path)}")
    for p in sorted(glob.glob(os.path.join(ext_dir, "*"))):
        name = os.path.basename(p)
        target = name.split("__", 1)[1].lower()
        if target not in custom:
            continue
        patterns = [x.strip().strip('"') for x in custom[target].split(",") if x.strip().strip('"')]
        data = open(p, "rb").read()
        print(f"\n  FILE {name} ({len(data)} bytes)")
        for pname in patterns:
            if pname not in patches:
                print(f"    {pname}: MISSING")
                continue
            s, r = [x.strip().strip('"') for x in patches[pname].split("|", 1)]
            sc = count(data, s)
            rc = count(data, r) if "?" not in r else -1
            flag = ""
            if sc == 0 and rc != 1:
                flag = "  <-- no match"
            print(f"    {pname}: search={sc} replace={rc}{flag}")

configs = {
    "4.2.1": r"analysis/autoit/config.ini",
    "4.2.2": r"analysis/reference/genp-4.2.2-release/v4.2.2/GenP/config.ini",
}
if __name__ == "__main__":
    for label, ext in [("CC 6.11.0.478.6", r"analysis/cc6110/extracted"), ("CC 6.11.1", r"analysis/cc6111/extracted")]:
        for ver, cfg in configs.items():
            report(cfg, ext, label + " GenP " + ver)
