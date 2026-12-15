import os, re, shutil

SRC = r"work/GenP-v4.2.2-UI/GenP-v4.2.2.au3"
OUT = r"work/GenP-fulltest"
if os.path.isdir(OUT):
    shutil.rmtree(OUT)
os.makedirs(OUT)

src = open(SRC, encoding="utf-8-sig").read()
src = re.sub(r"(?m)^#RequireAdmin\s*\r?\n", "", src, count=1)
open(os.path.join(OUT, "GenP-fulltest.au3"), "w", encoding="utf-8-sig", newline="").write(src)
shutil.copytree(
    r"work/GenP-v4.2.2-UI/includes",
    os.path.join(OUT, "includes"),
)

shutil.copyfile(r"work/GenP-v4.2.2-UI/config.ini", os.path.join(OUT, "config.ini"))
shutil.copyfile(r"work/GenP-v4.2.2-UI/Skull.ico", os.path.join(OUT, "Skull.ico"))
shutil.copyfile(r"work/GenP-v4.2.2-UI/upx.exe", os.path.join(OUT, "upx.exe"))
shutil.copyfile(r"work/GenP-v4.2.2-UI/wintrust.dll", os.path.join(OUT, "wintrust.dll"))

res_src = r"work/GenP-v4.2.2-UI/resources"
res_dst = os.path.join(OUT, "resources")
shutil.copytree(res_src, res_dst, ignore=shutil.ignore_patterns("mitmdump.exe"))
os.link(
    r"work/GenP-v4.2.2-UI/resources/mitmproxy/mitmdump.exe",
    os.path.join(res_dst, "mitmproxy", "mitmdump.exe"),
)
print("fulltest created", OUT)
