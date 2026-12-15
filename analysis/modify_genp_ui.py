import re, shutil, io, sys, difflib

SRC = r"work/GenP-v4.2.2-UI/GenP-v4.2.2.au3"
UI_BLOCK = r"analysis/ui_new_maingui.au3"
BACKUP = r"work/GenP-v4.2.2-UI/GenP-v4.2.2.orig.au3"

raw = open(SRC, "rb").read()
bom = raw.startswith(b"\xef\xbb\xbf")
text = raw.decode("utf-8-sig")
crlf = "\r\n" in text
text = text.replace("\r\n", "\n")
shutil.copyfile(SRC, BACKUP)

new_block = open(UI_BLOCK, encoding="utf-8").read().replace("\r\n", "\n").rstrip("\n")

# 1. UI colour constants and new downloader control IDs
marker = 'Global Const $g_sRepositoryURL = "https://github.com/painsko/GenP-Auto"'
assert text.count(marker) == 1
colors = r'''
Global Const $g_cUiBackground = 0xFBF8F6
Global Const $g_cUiCard = 0xFFFFFF
Global Const $g_cUiHeader = 0x271811
Global Const $g_cUiHeaderMuted = 0xAFA39C
Global Const $g_cUiHeaderLink = 0xFDC593
Global Const $g_cUiText = 0x271811
Global Const $g_cUiTextMuted = 0x80726B
Global Const $g_cUiAccent = 0xF6823B
Global Const $g_cUiProgressBack = 0xF0E8E2
Global Const $g_cUiError = 0x2828C6
Global $idBtnOpenDownloader = -1, $idBtnOpenDownloadsFolder = -1'''
text = text.replace(marker, marker + colors, 1)

# 2. Log tab moves from index 7 to 8 because Downloads is inserted before it
old = 'Global Const $g_iLogTabIndex = 7'
assert old in text
text = text.replace(old, 'Global Const $g_iLogTabIndex = 8 ; Log is the last tab; Downloads is tab 7', 1)

# 3. Replace MainGui and add the UI helper functions in front of it
m = re.search(r'(?s)^Func MainGui\(\).*?^EndFunc', text, re.M)
assert m, "MainGui not found"
text = text[:m.start()] + new_block + text[m.end():]

# 4. Update list column widths for the wider window
text = text.replace('_GUICtrlListView_AddColumn($g_idListview, "", 571, 2)',
                    '_GUICtrlListView_AddColumn($g_idListview, "", 616, 2)')
text = text.replace('_GUICtrlListView_AddColumn($g_idListview, "", 20)',
                    '_GUICtrlListView_AddColumn($g_idListview, "", 22)')
text = re.sub(r'_GUICtrlListView_AddColumn\(\$g_idListview, "  App File(.*?)Collapse All", 445, 0\)',
              lambda mm: '_GUICtrlListView_AddColumn($g_idListview, "  App File' + mm.group(1) + 'Collapse All", 476, 0)',
              text)
text = text.replace('_GUICtrlListView_AddColumn($g_idListview, "Status", 85, 2)',
                    '_GUICtrlListView_AddColumn($g_idListview, "Status", 105, 2)')

# 5. Refactor Save Options downloader launch into helper
lines = text.split("\n")
start = None
for i, line in enumerate(lines):
    if line == "\t\t\tIf $bLaunchOlderVerDl Then":
        start = i
        break
assert start is not None, "downloader launch block not found"
depth = 0
end = None
for j in range(start, len(lines)):
    stripped = lines[j].lstrip("\t")
    if re.match(r'^If\b', stripped):
        depth += 1
    elif re.match(r'^EndIf\b', stripped):
        depth -= 1
    if depth == 0:
        end = j
        break
assert end is not None, "downloader launch block end not found"
replacement = [
    "\t\t\tIf $bLaunchOlderVerDl Then",
    "\t\t\t\tGUICtrlSetState($idOlderVerDl, $GUI_UNCHECKED)",
    "\t\t\t\t_SnapshotOptions()",
    "\t\t\t\t_LaunchAdobeDownloader()",
    "\t\t\tEndIf",
]
lines[start:end + 1] = replacement
text = "\n".join(lines)

# 6. Add event handling for the Downloads tab buttons
needle = "\t\tCase $idMsg = $idBtnSaveOptions\n"
assert text.count(needle) == 1
new_cases = (
    "\t\tCase $idMsg = $idBtnOpenDownloader\n"
    "\t\t\t_LaunchAdobeDownloader()\n\n"
    "\t\tCase $idMsg = $idBtnOpenDownloadsFolder\n"
    "\t\t\t_OpenAdobeDownloadsFolder()\n\n"
)
text = text.replace(needle, new_cases + needle, 1)

# 7. Replace the legacy 5-second white splash with the new compact splash
splash = r'''Func _PrecacheDisplayAssets()
	Local $iW = 560, $iH = 320
	Local $hSplash = GUICreate("GenP", $iW, $iH, -1, -1, BitOR($WS_POPUP, $WS_BORDER), $WS_EX_TOPMOST)
	GUISetBkColor($g_cUiHeader, $hSplash)
	_UiApplyWindowChrome($hSplash)

	Local $hLogo = GUICtrlCreateLabel("G", 34, 44, 64, 64, BitOR($SS_CENTER, $SS_CENTERIMAGE))
	GUICtrlSetBkColor($hLogo, $g_cUiAccent)
	GUICtrlSetFont($hLogo, 30, 700, 0, "Segoe UI")
	GUICtrlSetColor($hLogo, 0xFFFFFF)
	Local $hTitle = GUICtrlCreateLabel("GenP", 116, 36, 300, 46)
	_UiSetText($hTitle, 0xFFFFFF, $g_cUiHeader, 26, 700)
	Local $hSub = GUICtrlCreateLabel("Adobe Creative Cloud patcher", 118, 84, 380, 20)
	_UiSetText($hSub, $g_cUiHeaderMuted, $g_cUiHeader, 10, 400)
	Local $hVer = GUICtrlCreateLabel("v" & $g_Version & "  |  Community build", 118, 108, 380, 18)
	_UiSetText($hVer, $g_cUiHeaderLink, $g_cUiHeader, 9, 400)
	Local $hLine = GUICtrlCreateLabel("", 34, 156, 492, 2)
	GUICtrlSetBkColor($hLine, $g_cUiAccent)
	Local $hStatus = GUICtrlCreateLabel("Starting...", 34, 176, 492, 20)
	_UiSetText($hStatus, $g_cUiHeaderMuted, $g_cUiHeader, 9, 400)
	Local $hBar = GUICtrlCreateProgress(34, 210, 492, 6, $PBS_SMOOTH)
	_UiStyleProgress($hBar, $g_cUiAccent)
	Local $hCredits = GUICtrlCreateLabel("Originally created by uncia  |  Community maintained", 34, 260, 492, 20)
	_UiSetText($hCredits, $g_cUiHeaderMuted, $g_cUiHeader, 9, 400)

	GUISetState(@SW_SHOW, $hSplash)
	If _WinAPI_IsWindow($hSplash) Then
		$g_bIsHighDpiScalingActive = True
	EndIf
	Local $iStartTime = TimerInit()
	Local $iDuration = 1500
	While 1
		Local $iElapsed = TimerDiff($iStartTime)
		If $iElapsed >= $iDuration Then ExitLoop
		GUICtrlSetData($hBar, Int(($iElapsed / $iDuration) * 100))
		Sleep(10)
	WEnd
	GUIDelete($hSplash)
EndFunc'''
m2 = re.search(r'(?s)^Func _PrecacheDisplayAssets\(\).*?^EndFunc', text, re.M)
assert m2, "splash function not found"
text = text[:m2.start()] + splash + text[m2.end():]

# write back, preserving original line endings and BOM
out = text.replace("\n", "\r\n") if crlf else text
data = out.encode("utf-8")
if bom:
    data = b"\xef\xbb\xbf" + data
open(SRC, "wb").write(data)
print("modified", SRC, "bom", bom, "crlf", crlf, "bytes", len(data))
print("counts: 571->616", text.count('_GUICtrlListView_AddColumn($g_idListview, "", 616, 2)'),
      "571 left", text.count('_GUICtrlListView_AddColumn($g_idListview, "", 571, 2)'))
