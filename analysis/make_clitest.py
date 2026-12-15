import os
import re
import shutil

SRC_DIR = r"work/GenP-v4.2.2-UI"
SRC = os.path.join(SRC_DIR, "GenP-v4.2.2.au3")
OUT = r"work/GenP-clitest"
if os.path.isdir(OUT):
    shutil.rmtree(OUT)
os.makedirs(OUT)

src = open(SRC, encoding="utf-8-sig").read()
src = re.sub(r"(?m)^#RequireAdmin\s*\r?\n", "", src, count=1)
src = src.replace(
    "If _Singleton($g_AppWndTitle, 1) = 0 Then",
    'If _Singleton($g_AppWndTitle & "-CLITEST", 1) = 0 Then',
    1,
)
src = src.replace(
    "\nMainGui()\n",
    '\nMainGui()\nAdlibRegister("_PreviewSelectDownloadsTab", 700)\n',
    1,
)
src += '''

Func _PreviewSelectDownloadsTab()
	AdlibUnRegister("_PreviewSelectDownloadsTab")
	If $CmdLine[0] >= 1 And StringLower($CmdLine[1]) = "-tab" Then Return
	Local $hTabCtl = GUICtrlGetHandle($hTab)
	_GUICtrlTab_ClickTab($hTabCtl, 1)
EndFunc
'''
open(os.path.join(OUT, "GenP-clitest.au3"), "w", encoding="utf-8-sig", newline="").write(src)
shutil.copyfile(
    os.path.join(SRC_DIR, "GenP-adobeApps.au3"),
    os.path.join(OUT, "GenP-adobeApps.au3"),
)

for name in ("config.ini", "Skull.ico", "upx.exe", "wintrust.dll"):
    shutil.copyfile(os.path.join(SRC_DIR, name), os.path.join(OUT, name))

res_src = os.path.join(SRC_DIR, "resources")
res_dst = os.path.join(OUT, "resources")
shutil.copytree(res_src, res_dst, ignore=shutil.ignore_patterns("mitmdump.exe"))
os.link(r"analysis/autoit/mitmdump.exe", os.path.join(res_dst, "mitmproxy", "mitmdump.exe"))
print("clitest created", OUT)
