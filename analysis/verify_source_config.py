import configparser, re, sys, os

SRC = r"work/GenP-v4.2.2-UI/GenP-v4.2.2.au3"
CFG = r"work/GenP-v4.2.2-UI/config.ini"

src = open(SRC, encoding="utf-8-sig").read()
cp = configparser.ConfigParser(interpolation=None)
cp.optionxform = str
cp.read(CFG, encoding="utf-8")

m = re.search(r"Global \$g_aExpectedCounts\[(\d+)\]\[2\] = \[\s*(.*?)\]\s*(?=\r?\n)", src, re.S)
if not m:
    print("FAIL: expected-count block not found")
    sys.exit(1)
expected = {k: int(v) for k, v in re.findall(r'\["([^"]+)",\s*(\d+)\]', m.group(2))}
print("source g_Version:", re.search(r'Global \$g_Version = "([^"]+)"', src).group(1))
print("config ConfigVer:", cp.get("Info", "ConfigVer"))
print("expected counts:", expected)

fail = False
for sec, exp in expected.items():
    if sec == "DefaultPatterns":
        vals = cp.get("DefaultPatterns", "Values").replace('"', "")
        actual = len([x for x in vals.split(",") if x.strip()])
    else:
        actual = len(dict(cp.items(sec))) if cp.has_section(sec) else -1
    ok = actual == exp
    print(f"  {sec}: expected={exp} actual={actual} {'OK' if ok else 'MISMATCH'}")
    fail |= not ok

patches = dict(cp.items("Patches"))
custom = dict(cp.items("CustomPatterns"))
missing = []
for fname, val in custom.items():
    for name in [x.strip().strip('"') for x in val.split(",") if x.strip().strip('"')]:
        # "@..." entries mark files handled by a built-in content-aware
        # handler (for example @uxp for UXP scripts); they deliberately have
        # no [Patches] byte pattern.
        if name.startswith("@"):
            continue
        if name not in patches:
            missing.append((fname, name))
print("custom-pattern references missing from [Patches]:", missing)
fail |= bool(missing)

print("Version target (has 2027):", [v for k, v in cp.items("TargetFiles") if "2027" in v])
if not any("2027" in v for v in dict(cp.items("TargetFiles")).values()):
    fail = True

if m and re.search(r'Global \$g_Version = "([^"]+)"', src).group(1) != cp.get("Info", "ConfigVer").strip('"'):
    fail = True

print("RESULT:", "PASS" if not fail else "FAIL")
sys.exit(0 if not fail else 2)
