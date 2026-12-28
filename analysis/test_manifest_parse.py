"""Verify the compiled GenP manifest helper parses the saved Adobe v6 manifest."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXE = os.path.join(ROOT, "work", "GenP-clitest", "GenP-clitest.exe")
MANIFEST = os.path.join(ROOT, "analysis", "_downloads", "manifest_v6.xml")
OUT = os.path.join(ROOT, "work", "GenP-clitest", "manifest-parse-test.tsv")

if not os.path.isfile(EXE):
    print("FAIL: build the CLI test exe first: python analysis/make_clitest.py, then build_compile.ps1")
    sys.exit(2)
if os.path.exists(OUT):
    os.remove(OUT)

proc = subprocess.run([EXE, "-manifestparse", MANIFEST, OUT], capture_output=True, text=True, timeout=180)
print("exit", proc.returncode)
if proc.returncode != 0 or not os.path.isfile(OUT):
    err = OUT + ".error"
    if os.path.isfile(err):
        print("error:", open(err, encoding="utf-8", errors="replace").read())
    sys.exit(1)

lines = [l for l in open(OUT, encoding="utf-8", errors="replace").read().splitlines() if l.strip()]
apps = {}
for line in lines:
    parts = line.split("\t")
    if len(parts) >= 3:
        apps[parts[0]] = (parts[1], parts[2].split(","))
print("apps", len(apps))
fails = []


def check(cond, msg):
    print(("PASS " if cond else "FAIL ") + msg)
    if not cond:
        fails.append(msg)


check(apps.get("PHSP", ("", []))[0] == "Photoshop", "PHSP display name is Photoshop")
check("28.0.1" in apps.get("PHSP", ("", []))[1], "PHSP includes 28.0.1")
check("27.11.2" in apps.get("PHSP", ("", []))[1], "PHSP includes 27.11.2")
check("27.0.1" in apps.get("AEFT", ("", []))[1], "AEFT includes 27.0.1")
check("27.0.1" in apps.get("PPRO", ("", []))[1], "PPRO includes 27.0.1")
check("27.0.1" in apps.get("AME", ("", []))[1], "AME includes 27.0.1")
check("31.0.1" in apps.get("ILST", ("", []))[1], "ILST includes 31.0.1")
check("APRO" in apps and "26.1" in apps["APRO"][1], "APRO includes 26.1 for the direct installer")
check("KCCC" not in apps, "KCCC is not offered by the downloader")


def version_key(v):
    out = []
    for part in v.split("."):
        out.append(int(part) if part.isdigit() else 0)
    return tuple(out)


for sap in ("PHSP", "AEFT", "PPRO", "AME", "ILST", "IDSN"):
    versions = apps.get(sap, ("", []))[1]
    ok = versions == sorted(versions, key=version_key, reverse=True)
    check(ok, f"{sap} versions are sorted newest first")

print("FAILURES:", len(fails))
sys.exit(1 if fails else 0)
