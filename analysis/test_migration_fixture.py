"""Build a synthetic After Effects migration fixture, run the compiled GenP
fixture CLI, and verify copy / backup / skip logic without an Adobe install.
"""
import os
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXE = os.path.join(ROOT, "work", "GenP-clitest", "GenP-clitest.exe")
FIXTURE = os.path.join(ROOT, "work", "mig-fixture")
DRY_FIXTURE = os.path.join(ROOT, "work", "mig-fixture-dry")
REPORT = os.path.join(ROOT, "work", "mig-report.txt")
DRY_REPORT = os.path.join(ROOT, "work", "mig-report-dry.txt")

OLD_ROOT = r"programfiles\Adobe\Adobe After Effects 2026"
NEW_ROOT = r"programfiles\Adobe\Adobe After Effects 2027"
OLD_VER = "26.3.0.32"
NEW_VER = "27.0.1.10"
BASE = int(time.time()) - 86400


def write(path, content="x", mtime=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(content.encode("utf-8") if isinstance(content, str) else content)
    if mtime is not None:
        os.utime(path, (mtime, mtime))


def build(root, dry):
    if os.path.isdir(root):
        shutil.rmtree(root)
    old = os.path.join(root, OLD_ROOT)
    new = os.path.join(root, NEW_ROOT)
    old_plugins = os.path.join(old, "Support Files", "Plug-ins")
    new_plugins = os.path.join(new, "Support Files", "Plug-ins")
    old_scripts = os.path.join(old, "Support Files", "Scripts", "ScriptUI Panels")
    new_scripts = os.path.join(new, "Support Files", "Scripts", "ScriptUI Panels")
    old_startup = os.path.join(old, "Support Files", "Scripts", "Startup")
    old_shutdown = os.path.join(old, "Support Files", "Scripts", "Shutdown")
    old_presets = os.path.join(old, "Support Files", "Presets")

    # third-party plugins in the old install
    write(os.path.join(old_plugins, "VideoCopilot", "Element.aex"), "third-party")
    write(os.path.join(old_plugins, "RootPlugin.aex"), "root plugin")
    write(os.path.join(old_plugins, "SourceNewer.aex"), "new plugin content", BASE + 400)
    write(os.path.join(old_plugins, "DestNewer.aex"), "old plugin content", BASE + 100)
    write(os.path.join(old_plugins, "SameFile.aex"), "same content")
    # built-in entries that must be skipped
    write(os.path.join(old_plugins, "Effects", "BuiltinEffect.aex"), "builtin")
    write(os.path.join(old_plugins, "(AdobePSL)", "extensions", "extension.8BX"), "builtin")
    write(os.path.join(old_plugins, "Cineware by Maxon", "Cineware.aex"), "builtin")
    write(os.path.join(old_plugins, "Extensions", "BuiltinExt.aex"), "builtin")
    write(os.path.join(old_plugins, "Format", "BuiltinFormat.aex"), "builtin")
    write(os.path.join(old_plugins, "Keyframe", "BuiltinKeyframe.aex"), "builtin")
    # third-party and built-in scripts in the old install
    write(os.path.join(old_scripts, "FX Console.jsx"), "third-party script")
    write(os.path.join(old_scripts, "VR Comp Editor.jsx"), "builtin script")
    write(os.path.join(old_scripts, "Create Nulls From Paths.jsx"), "builtin script")
    # third-party startup/shutdown scripts and effect-installer presets
    write(os.path.join(old_startup, "ThirdPartyTool.jsx"), "third-party startup")
    write(os.path.join(old_startup, "commandLineRenderer.jsx"), "builtin startup")
    write(os.path.join(old_shutdown, "ThirdPartyShutdown.jsx"), "third-party shutdown")
    write(os.path.join(old_shutdown, "About the Shutdown folder.txt"), "builtin shutdown")
    write(os.path.join(old_presets, "Red Giant Mir 3", "ThirdParty.ffx"), "third-party preset")
    write(os.path.join(old_presets, "Backgrounds", "Builtin.ffx"), "builtin preset")

    # existing files in the new install
    write(os.path.join(new_plugins, "DestNewer.aex"), "newer dest content", BASE + 500)
    write(os.path.join(new_plugins, "SameFile.aex"), "same content", BASE + 500)
    write(os.path.join(new_plugins, "SourceNewer.aex"), "older dest content", BASE + 100)
    write(os.path.join(new_plugins, "Effects", "NewBuiltin.aex"), "new builtin")

    # user scripts and presets in AppData (old 26.3 -> new 27.0)
    old_app = os.path.join(root, "appdata", "Adobe", "After Effects", "26.3")
    new_app = os.path.join(root, "appdata", "Adobe", "After Effects", "27.0")
    write(os.path.join(old_app, "Scripts", "ScriptUI Panels", "ThirdParty.jsx"), "script")
    write(os.path.join(old_app, "Presets", "Pyno", "Preset.ffx"), "preset")
    # user presets in Documents (2026 -> 2027)
    old_docs = os.path.join(root, "documents", "Adobe", "After Effects 2026")
    new_docs = os.path.join(root, "documents", "Adobe", "After Effects 2027")
    write(os.path.join(old_docs, "User Presets", "Pyno", "UserPreset.ffx"), "doc preset", BASE + 100)
    write(os.path.join(new_docs, "User Presets", "Pyno", "UserPreset.ffx"), "existing doc preset", BASE + 500)

    with open(os.path.join(root, "fixture.ini"), "w", encoding="ascii") as f:
        f.write(
            "[Fixture]\n"
            f"SAP=AEFT\n"
            f"OldRoot={OLD_ROOT}\n"
            f"NewRoot={NEW_ROOT}\n"
            f"OldVersion={OLD_VER}\n"
            f"NewVersion={NEW_VER}\n"
            f"DryRun={1 if dry else 0}\n"
            "AppDataAdobe=appdata\\Adobe\n"
            "DocsAdobe=documents\\Adobe\n"
        )


def run(root, report):
    if os.path.exists(report):
        os.remove(report)
    proc = subprocess.run(
        [EXE, "-migrationfixture", root, report],
        capture_output=True, text=True, timeout=180,
    )
    print("exit", proc.returncode, "stderr", proc.stderr[:500])
    text = open(report, encoding="utf-8", errors="replace").read() if os.path.exists(report) else ""
    return proc.returncode, text


def plan_rows(text):
    rows = []
    in_plan = False
    for line in text.splitlines():
        if line == "[Plan]":
            in_plan = True
            continue
        if line.startswith("[Result]"):
            break
        if in_plan and line.strip():
            rows.append(line.split("\t"))
    return rows


def result_map(text):
    out = {}
    in_res = False
    for line in text.splitlines():
        if line == "[Result]":
            in_res = True
            continue
        if in_res and "=" in line:
            k, v = line.split("=", 1)
            out[k] = int(v)
    return out


fails = []


def check(cond, msg):
    print(("PASS " if cond else "FAIL ") + msg)
    if not cond:
        fails.append(msg)


build(FIXTURE, False)
rc, text = run(FIXTURE, REPORT)
print(text)
rows = plan_rows(text)
res = result_map(text)
check(rc == 0, f"fixture exit code 0 (got {rc})")
check("supported=1" in text, "AE fixture is supported")
copy_srcs = {r[2] for r in rows if r[0] == "COPY"}
backup_srcs = {r[2] for r in rows if r[0] == "BACKUP_COPY"}
skip_newer_srcs = {r[2] for r in rows if r[0] == "SKIP_NEWER"}
skip_builtin = {r[2] for r in rows if r[0] == "SKIP_BUILTIN"}
old_plugins = os.path.join(FIXTURE, OLD_ROOT, "Support Files", "Plug-ins")
old_scripts = os.path.join(FIXTURE, OLD_ROOT, "Support Files", "Scripts", "ScriptUI Panels")
check(os.path.join(old_plugins, "VideoCopilot", "Element.aex") in copy_srcs, "third-party plugin folder is a COPY")
check(os.path.join(old_plugins, "RootPlugin.aex") in copy_srcs, "root third-party plugin is a COPY")
check(os.path.join(old_plugins, "SourceNewer.aex") in backup_srcs, "newer source is BACKUP_COPY")
check(os.path.join(old_plugins, "DestNewer.aex") in skip_newer_srcs, "older source vs newer dest is SKIP_NEWER")
check(os.path.join(old_plugins, "SameFile.aex") not in copy_srcs and os.path.join(old_plugins, "SameFile.aex") not in backup_srcs, "identical file is neither copied nor backed up")
check(any("\\Effects" in s for s in skip_builtin), "built-in Effects folder is skipped")
check(any("(AdobePSL)" in s for s in skip_builtin), "built-in (AdobePSL) folder is skipped")
check(os.path.join(old_scripts, "FX Console.jsx") in copy_srcs, "third-party ScriptUI panel is a COPY")
check(os.path.join(old_scripts, "VR Comp Editor.jsx") in skip_builtin, "built-in ScriptUI panel is skipped")
old_startup = os.path.join(FIXTURE, OLD_ROOT, "Support Files", "Scripts", "Startup")
old_shutdown = os.path.join(FIXTURE, OLD_ROOT, "Support Files", "Scripts", "Shutdown")
old_presets = os.path.join(FIXTURE, OLD_ROOT, "Support Files", "Presets")
check(os.path.join(old_startup, "ThirdPartyTool.jsx") in copy_srcs, "third-party Startup script is a COPY")
check(os.path.join(old_startup, "commandLineRenderer.jsx") in skip_builtin, "built-in Startup script is skipped")
check(os.path.join(old_shutdown, "ThirdPartyShutdown.jsx") in copy_srcs, "third-party Shutdown script is a COPY")
check(os.path.join(old_shutdown, "About the Shutdown folder.txt") in skip_builtin, "built-in Shutdown file is skipped")
check(os.path.join(old_presets, "Red Giant Mir 3", "ThirdParty.ffx") in copy_srcs, "third-party preset folder is a COPY")
check(os.path.join(old_presets, "Backgrounds") in skip_builtin, "built-in preset folder is skipped")
check(os.path.join(FIXTURE, "documents", "Adobe", "After Effects 2026", "User Presets", "Pyno", "UserPreset.ffx") in skip_newer_srcs, "preset does not overwrite newer destination")
check(any("ThirdParty.jsx" in s for s in copy_srcs), "AppData user script is a COPY")
check(any("Preset.ffx" in s for s in copy_srcs), "AppData preset is a COPY")

new_plugins = os.path.join(FIXTURE, NEW_ROOT, "Support Files", "Plug-ins")
check(open(os.path.join(new_plugins, "VideoCopilot", "Element.aex")).read() == "third-party", "plugin copied to new version")
check(open(os.path.join(new_plugins, "DestNewer.aex")).read() == "newer dest content", "newer destination kept")
check(open(os.path.join(new_plugins, "SourceNewer.aex")).read() == "new plugin content", "newer source replaces older destination")
check(not os.path.exists(os.path.join(new_plugins, "Effects", "BuiltinEffect.aex")), "built-in plugin not copied")
check(not os.path.exists(os.path.join(new_plugins, "(AdobePSL)")), "built-in folder not copied")
check(not os.path.exists(os.path.join(FIXTURE, NEW_ROOT, "Support Files", "Scripts", "ScriptUI Panels", "VR Comp Editor.jsx")), "built-in script not copied")
check(os.path.exists(os.path.join(FIXTURE, NEW_ROOT, "Support Files", "Scripts", "ScriptUI Panels", "FX Console.jsx")), "third-party script copied")
check(os.path.exists(os.path.join(FIXTURE, NEW_ROOT, "Support Files", "Scripts", "Startup", "ThirdPartyTool.jsx")), "third-party Startup script copied")
check(os.path.exists(os.path.join(FIXTURE, NEW_ROOT, "Support Files", "Scripts", "Shutdown", "ThirdPartyShutdown.jsx")), "third-party Shutdown script copied")
check(os.path.exists(os.path.join(FIXTURE, NEW_ROOT, "Support Files", "Presets", "Red Giant Mir 3", "ThirdParty.ffx")), "third-party preset copied")
check(not os.path.exists(os.path.join(FIXTURE, NEW_ROOT, "Support Files", "Presets", "Backgrounds", "Builtin.ffx")), "built-in preset not copied")
backups = [f for f in os.listdir(new_plugins) if f.startswith("SourceNewer.aex.genp-backup-")]
check(len(backups) == 1, f"exactly one backup created for replaced file (found {backups})")
if backups:
    check(open(os.path.join(new_plugins, backups[0])).read() == "older dest content", "backup contains the replaced file")
check(os.path.exists(os.path.join(FIXTURE, "appdata", "Adobe", "After Effects", "27.0", "Scripts", "ScriptUI Panels", "ThirdParty.jsx")), "user script migrated to new version")
check(os.path.exists(os.path.join(FIXTURE, "documents", "Adobe", "After Effects 2027", "User Presets", "Pyno", "UserPreset.ffx")), "new user preset folder created")
check(os.path.exists(os.path.join(FIXTURE, "migration.log")), "migration log written")
check(res.get("errors", -1) == 0, "no migration errors")
print("result", res)

# Dry run on a fresh fixture
build(DRY_FIXTURE, True)
rc2, text2 = run(DRY_FIXTURE, DRY_REPORT)
print(text2)
res2 = result_map(text2)
check(rc2 == 0, "dry-run fixture exit code 0")
check(res2.get("copied", -1) == 0 and res2.get("backups", -1) == 0, "dry-run performs no copies or backups")
check(res2.get("wouldCopy", 0) > 0, "dry-run reports files that would be copied")
dry_new_plugins = os.path.join(DRY_FIXTURE, NEW_ROOT, "Support Files", "Plug-ins")
check(not os.path.exists(os.path.join(dry_new_plugins, "VideoCopilot", "Element.aex")), "dry-run leaves new install untouched")
check(not any(f.startswith("SourceNewer.aex.genp-backup-") for f in os.listdir(dry_new_plugins)), "dry-run creates no backup")

print("FAILURES:", len(fails))
sys.exit(1 if fails else 0)
