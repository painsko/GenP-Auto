"""Package the GenP-Auto release folder as a root-level ZIP and validate it."""
import os
import zipfile

ROOT = r"F:\Projekte\Apps\AfterEffectsTry"
FOLDER = os.path.join(ROOT, "GenP-Auto")
OUT = os.path.join(ROOT, "GenP-Auto-v4.2.2.zip")
SKIP_DIRS = {"Adobe Downloads"}

entries = []
for base, dirs, files in os.walk(FOLDER):
    dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
    for name in files:
        full = os.path.join(base, name)
        rel = os.path.relpath(full, FOLDER).replace("\\", "/")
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
