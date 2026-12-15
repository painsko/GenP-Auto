"""Migration fixtures for Premiere Pro, Media Encoder, Audition, Illustrator,
InDesign and Lightroom Classic."""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXE = os.path.join(ROOT, "work", "GenP-clitest", "GenP-clitest.exe")
BASE = os.path.join(ROOT, "work", "mig-fixture-extra")
REPORT = os.path.join(ROOT, "work", "mig-extra-report.txt")
fails = []


def write(path, content="x"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(content.encode("utf-8") if isinstance(content, str) else content)


def check(cond, msg):
    print(("PASS " if cond else "FAIL ") + msg)
    if not cond:
        fails.append(msg)


def run_fixture(name, sap, old_root, new_root, old_ver, new_ver, files, expect_note=""):
    root = os.path.join(BASE, name)
    if os.path.isdir(root):
        shutil.rmtree(root)
    os.makedirs(root)
    for rel, content in files.items():
        write(os.path.join(root, rel), content)
    with open(os.path.join(root, "fixture.ini"), "w", encoding="ascii") as f:
        f.write(
            "[Fixture]\n"
            f"SAP={sap}\nOldRoot={old_root}\nNewRoot={new_root}\n"
            f"OldVersion={old_ver}\nNewVersion={new_ver}\nDryRun=0\n"
            "AppDataAdobe=appdata\\Adobe\nDocsAdobe=documents\\Adobe\n"
        )
    report = os.path.join(root, "report.txt")
    if os.path.exists(report):
        os.remove(report)
    proc = subprocess.run([EXE, "-migrationfixture", root, report],
                          capture_output=True, text=True, timeout=180)
    text = open(report, encoding="utf-8", errors="replace").read() if os.path.exists(report) else ""
    plan = []
    in_plan = False
    for line in text.splitlines():
        if line == "[Plan]":
            in_plan = True
            continue
        if line.startswith("[Result]"):
            break
        if in_plan and line.strip():
            plan.append(line.split("\t"))
    print(f"--- {name} exit={proc.returncode} rows={len(plan)}")
    print(text)
    check(proc.returncode == 0, f"{name}: fixture exit 0 (got {proc.returncode})")
    check("supported=1" in text, f"{name}: supported")
    if expect_note:
        check(expect_note in text, f"{name}: note present ({expect_note})")
    return root, plan, text


# Premiere Pro: Documents Profile-* + AppData Effect Presets file
old_root = r"programfiles\Adobe\Adobe Premiere Pro 2026"
new_root = r"programfiles\Adobe\Adobe Premiere Pro 2027"
files = {
    r"programfiles\Adobe\Adobe Premiere Pro 2026\Adobe Premiere Pro.exe": "exe",
    r"programfiles\Adobe\Adobe Premiere Pro 2027\Adobe Premiere Pro.exe": "exe",
    r"documents\Adobe\Premiere Pro\26.0\Profile-Pyno\Win\custom.kys": "keys",
    r"documents\Adobe\Premiere Pro\26.0\Profile-Pyno\Win\preset.prfpset": "preset",
    r"appdata\Adobe\Premiere Pro\26.0\Effect Presets and Custom Items.prfpset": "effect preset",
}
root, plan, text = run_fixture("ppro", "PPRO", old_root, new_root, "26.0.0.1", "27.0.1", files)
check(any("custom.kys" in r[2] and r[0] == "COPY" for r in plan), "PPRO: Profile keys COPY")
check(any("Effect Presets and Custom Items.prfpset" in r[2] and r[0] == "COPY" for r in plan), "PPRO: Effect Presets COPY")
check(os.path.exists(os.path.join(root, r"documents\Adobe\Premiere Pro\27.0\Profile-Pyno\Win\custom.kys")),
      "PPRO: profile migrated to new version")
check(os.path.exists(os.path.join(root, r"appdata\Adobe\Premiere Pro\27.0\Effect Presets and Custom Items.prfpset")),
      "PPRO: effect preset migrated")

# Media Encoder: Documents version folder
old_root = r"programfiles\Adobe\Adobe Media Encoder 2026"
new_root = r"programfiles\Adobe\Adobe Media Encoder 2027"
files = {
    r"documents\Adobe\Adobe Media Encoder\26.0\Presets\user.epr": "epr",
    r"documents\Adobe\Adobe Media Encoder\26.0\Presets\group\more.epr": "epr2",
}
root, plan, text = run_fixture("ame", "AME", old_root, new_root, "26.0.0.1", "27.0.1", files)
check(any("user.epr" in r[2] and r[0] == "COPY" for r in plan), "AME: preset COPY")
check(os.path.exists(os.path.join(root, r"documents\Adobe\Adobe Media Encoder\27.0\Presets\group\more.epr")),
      "AME: nested preset migrated")

# Audition: Support Files\Plug-ins + AppData version folder
old_root = r"programfiles\Adobe\Adobe Audition 2026"
new_root = r"programfiles\Adobe\Adobe Audition 2027"
files = {
    r"programfiles\Adobe\Adobe Audition 2026\Support Files\Plug-ins\vendor\effect.dll": "dll",
    r"appdata\Adobe\Audition\26.0\Presets\EssentialSound\user.xml": "es",
    r"appdata\Adobe\Audition\26.0\EffectPresets.xml": "effect presets",
}
root, plan, text = run_fixture("audt", "AUDT", old_root, new_root, "26.0.0.1", "27.0.1", files)
check(any("effect.dll" in r[2] and r[0] == "COPY" for r in plan), "AUDT: plugin COPY")
check(any("EffectPresets.xml" in r[2] and r[0] == "COPY" for r in plan), "AUDT: EffectPresets COPY")
check(os.path.exists(os.path.join(root, r"programfiles\Adobe\Adobe Audition 2027\Support Files\Plug-ins\vendor\effect.dll")),
      "AUDT: plugin migrated")
check(os.path.exists(os.path.join(root, r"appdata\Adobe\Audition\27.0\Presets\EssentialSound\user.xml")),
      "AUDT: preset migrated")

# Illustrator: Presets\<locale>\Scripts + exe in Support Files
old_root = r"programfiles\Adobe\Adobe Illustrator 2026"
new_root = r"programfiles\Adobe\Adobe Illustrator 2027"
files = {
    r"programfiles\Adobe\Adobe Illustrator 2026\Presets\en_US\Scripts\Custom.jsx": "jsx",
    r"programfiles\Adobe\Adobe Illustrator 2026\Presets\de_DE\Scripts\CustomDE.jsx": "jsxde",
}
root, plan, text = run_fixture("ilst", "ILST", old_root, new_root, "30.0.0.1", "31.0.1", files)
check(any("Custom.jsx" in r[2] and r[0] == "COPY" for r in plan), "ILST: locale script COPY")
check(any("CustomDE.jsx" in r[2] and r[0] == "COPY" for r in plan), "ILST: second locale COPY")
check(os.path.exists(os.path.join(root, r"programfiles\Adobe\Adobe Illustrator 2027\Presets\de_DE\Scripts\CustomDE.jsx")),
      "ILST: script migrated to matching locale")

# InDesign: app Scripts + AppData Version <major.minor>\<locale>\Scripts
old_root = r"programfiles\Adobe\Adobe InDesign 2026"
new_root = r"programfiles\Adobe\Adobe InDesign 2027"
files = {
    r"programfiles\Adobe\Adobe InDesign 2026\Scripts\Scripts Panel\app.jsx": "app script",
    r"appdata\Adobe\InDesign\Version 21.0\en_US\Scripts\Scripts Panel\user.jsx": "user script",
    r"appdata\Adobe\InDesign\Version 21.0\de_DE\Scripts\Scripts Panel\userDE.jsx": "user script de",
}
root, plan, text = run_fixture("idsn", "IDSN", old_root, new_root, "21.0.0.57", "22.0.0.1", files)
check(any("app.jsx" in r[2] and r[0] == "COPY" for r in plan), "IDSN: app script COPY")
check(any("user.jsx" in r[2] and r[0] == "COPY" for r in plan), "IDSN: user script COPY")
check(os.path.exists(os.path.join(root, r"appdata\Adobe\InDesign\Version 22.0\de_DE\Scripts\Scripts Panel\userDE.jsx")),
      "IDSN: user script migrated to matching locale")

# Lightroom Classic: shared user folders, no per-version migration
old_root = r"programfiles\Adobe\Adobe Lightroom Classic"
new_root = r"programfiles\Adobe\Adobe Lightroom Classic"
root, plan, text = run_fixture("ltrm", "LTRM", old_root, new_root, "15.0", "16.0", {},
                               expect_note="shared user folders")
check(len(plan) == 0, "LTRM: no file plan")

print("FAILURES:", len(fails))
sys.exit(1 if fails else 0)
