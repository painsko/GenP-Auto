import os, re, shutil

SRC = r"work/GenP-v4.2.2-UI/GenP-v4.2.2.au3"
OUTDIR = r"work/GenP-preview"
os.makedirs(OUTDIR, exist_ok=True)
t = open(SRC, encoding="utf-8-sig").read()
t = re.sub(r"(?m)^#RequireAdmin\s*\r?\n", "", t, count=1)
t = t.replace("FileInstall(", "_PreviewFileInstall(")
t += (
    "\r\nFunc _PreviewFileInstall($sSource, $sDest, $iFlag = 0)\r\n"
    "\tReturn 0\r\n"
    "EndFunc\r\n"
)
open(os.path.join(OUTDIR, "GenP-preview.au3"), "w", encoding="utf-8-sig", newline="").write(t)
inc_src = r"work/GenP-v4.2.2-UI/includes"
inc_dst = os.path.join(OUTDIR, "includes")
os.makedirs(inc_dst, exist_ok=True)
for name in sorted(os.listdir(inc_src)):
    if not name.endswith(".au3"):
        continue
    inc = open(os.path.join(inc_src, name), encoding="utf-8-sig").read()
    inc = inc.replace("FileInstall(", "_PreviewFileInstall(")
    open(os.path.join(inc_dst, name), "w", encoding="utf-8-sig", newline="").write(inc)
cfg = open(r"work/GenP-v4.2.2-UI/config.ini", encoding="utf-8").read()
cfg = re.sub(r"(?m)^HideUpdateNotice=.*$", "HideUpdateNotice=1", cfg)
open(os.path.join(OUTDIR, "config.ini"), "w", encoding="utf-8", newline="").write(cfg)
shutil.copyfile(r"work/GenP-v4.2.2-UI/Skull.ico", os.path.join(OUTDIR, "Skull.ico"))
print("preview source bytes", os.path.getsize(os.path.join(OUTDIR, "GenP-preview.au3")))
print("preview stub:", [l for l in t.splitlines() if l.startswith("Func _PreviewFileInstall")])
