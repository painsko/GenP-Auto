"""Package the GenP-Auto runtime files as a root-level ZIP and validate it."""
import os
import zipfile

ROOT = r"F:\Projekte\Apps\AfterEffectsTry"
FOLDER = os.path.join(ROOT, "GenP-Auto")
OUT = os.path.join(ROOT, "GenP-Auto-v4.2.2.zip")
# Everything a basic user needs to run the tool. Docs, checksums and screenshots
# stay in the repository (docs/, work/screenshots/), not in the release.
RUNTIME_FILES = ("GenP-Auto.exe", "config.ini", "Skull.ico")

entries = []
for rel in RUNTIME_FILES:
    full = os.path.join(FOLDER, rel)
    if not os.path.isfile(full):
        raise SystemExit(f"missing release file: {rel}")
    entries.append((full, rel))

entries.sort(key=lambda x: x[1])
with zipfile.ZipFile(OUT, "w", compression=zipfile.ZIP_DEFLATED) as z:
    for full, rel in entries:
        z.write(full, rel)

bad = zipfile.ZipFile(OUT).testzip()
print("zip", OUT)
print("entries", len(entries), "testzip", bad)
for _, rel in entries:
    print(" ", rel)
if bad:
    raise SystemExit(1)
