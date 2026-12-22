"""Package the GenP-Auto runtime files as a root-level ZIP and validate it."""
import hashlib
import os
import re
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDER = os.path.join(ROOT, "GenP-Auto")
SRC = os.path.join(ROOT, "work", "GenP-v4.2.2-UI", "GenP-v4.2.2.au3")
src_text = open(SRC, encoding="utf-8-sig").read()
version_match = re.search(r'Global \$g_Version\s*=\s*"([^"]+)"', src_text)
if not version_match:
    raise SystemExit("could not read g_Version from source")
VERSION = version_match.group(1)
OUT = os.path.join(ROOT, f"GenP-Auto-v{VERSION}.zip")
# Everything a basic user needs: the new default UI, the AutoIt engine,
# its runtime config and a short user-facing README. Dev docs, checksums and
# screenshots stay in the repository.
RUNTIME_FILES = ("GenP-Auto.exe", "GenP-Auto-engine.exe", "config.ini", "README.md")

entries = []
for rel in RUNTIME_FILES:
    full = os.path.join(FOLDER, rel)
    if not os.path.isfile(full):
        raise SystemExit(f"missing release file: {rel}")
    entries.append((full, rel))

def add_topaz_files() -> None:
    base = os.path.join(FOLDER, "Topaz")
    if not os.path.isdir(base):
        return
    skip_dirs = {"downloads", "backups", "logs"}
    skip_files = {"topaz_state.ini"}
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames[:] = sorted(name for name in dirnames if name not in skip_dirs)
        for name in sorted(filenames):
            if name in skip_files:
                continue
            full = os.path.join(dirpath, name)
            rel = os.path.relpath(full, FOLDER).replace(os.sep, "/")
            entries.append((full, rel))


add_topaz_files()


def add_plugins_files() -> None:
    base = os.path.join(FOLDER, "Plugins")
    if not os.path.isdir(base):
        return
    # Only tracked catalogue inputs ship; downloads, backups and state stay local.
    for name in ("catalog.ini", "README.md"):
        full = os.path.join(base, name)
        if os.path.isfile(full):
            entries.append((full, f"Plugins/{name}"))


add_plugins_files()

entries.sort(key=lambda x: x[1])
with zipfile.ZipFile(OUT, "w", compression=zipfile.ZIP_DEFLATED) as z:
    for full, rel in entries:
        z.write(full, rel)

bad = zipfile.ZipFile(OUT).testzip()
print("zip", OUT)
data = open(OUT, "rb").read()
print("size", len(data))
print("sha256", hashlib.sha256(data).hexdigest().upper())
print("entries", len(entries), "testzip", bad)
for _, rel in entries:
    print(" ", rel)
if bad:
    raise SystemExit(1)
