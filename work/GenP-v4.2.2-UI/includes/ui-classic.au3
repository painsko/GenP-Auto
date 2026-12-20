#include-once
; GenP-Auto engine module: classic tabbed window, UI helpers and list views.
; Moved 1:1 from the former monolith; behavior unchanged.

Func _SetState($aIds, $iState)
	For $i = 0 To UBound($aIds) - 1
		GUICtrlSetState($aIds[$i], $iState)
	Next
EndFunc

Func _UiApplyWindowChrome($hWnd)
	If Not IsHWnd($hWnd) Then Return
	Local $tValue = DllStructCreate("dword")
	DllStructSetData($tValue, 1, 2) ; DWMWCP_ROUND
	DllCall("dwmapi.dll", "long", "DwmSetWindowAttribute", "hwnd", $hWnd, "dword", 33, "ptr", DllStructGetPtr($tValue), "dword", 4)
	DllStructSetData($tValue, 1, 1)
	Local $aRet = DllCall("dwmapi.dll", "long", "DwmSetWindowAttribute", "hwnd", $hWnd, "dword", 20, "ptr", DllStructGetPtr($tValue), "dword", 4)
	If @error Or Not IsArray($aRet) Or $aRet[0] <> 0 Then
		DllCall("dwmapi.dll", "long", "DwmSetWindowAttribute", "hwnd", $hWnd, "dword", 19, "ptr", DllStructGetPtr($tValue), "dword", 4)
	EndIf
EndFunc

Func _UiSetText($id, $iColor, $iBg, $iSize = 9, $iWeight = 400, $iStyle = 0, $sFont = "Segoe UI")
	GUICtrlSetFont($id, $iSize, $iWeight, $iStyle, $sFont)
	GUICtrlSetColor($id, $iColor)
	If $iBg = $GUI_BKCOLOR_TRANSPARENT Then
		GUICtrlSetBkColor($id, $GUI_BKCOLOR_TRANSPARENT)
	Else
		GUICtrlSetBkColor($id, $iBg)
	EndIf
EndFunc

; AutoIt creates labels with SS_NOTIFY, and labels created before a control sit
; above it in Z-order. Decorative labels that cover a control therefore swallow
; its mouse clicks. Clear SS_NOTIFY on all decorative labels after the GUI is
; built, then restore it on the deliberately clickable labels.
Func _UiMakeStaticLabelsClickThrough($hTargetGui, $aKeepNotify = 0)
	If Not IsHWnd($hTargetGui) Then Return
	Local $aChildren = _WinAPI_EnumChildWindows($hTargetGui, False)
	If Not IsArray($aChildren) Then Return
	For $i = 1 To $aChildren[0][0]
		If $aChildren[$i][1] <> "Static" Then ContinueLoop
		Local $hChild = $aChildren[$i][0]
		Local $iStyle = _WinAPI_GetWindowLong($hChild, $GWL_STYLE)
		If @error Then ContinueLoop
		If BitAND($iStyle, $SS_NOTIFY) Then
			_WinAPI_SetWindowLong($hChild, $GWL_STYLE, BitAND($iStyle, BitNOT($SS_NOTIFY)))
		EndIf
	Next
	If IsArray($aKeepNotify) Then
		For $i = 0 To UBound($aKeepNotify) - 1
			Local $hLink = GUICtrlGetHandle($aKeepNotify[$i])
			If Not IsHWnd($hLink) Then ContinueLoop
			Local $iStyle = _WinAPI_GetWindowLong($hLink, $GWL_STYLE)
			If @error Then ContinueLoop
			_WinAPI_SetWindowLong($hLink, $GWL_STYLE, BitOR($iStyle, $SS_NOTIFY))
		Next
	EndIf
EndFunc

Func _UiFixStaticHitTesting()
	Local $aClickable[3] = [$g_idHyperlinkMain, $g_idRepositoryLink, $g_idUpdateLink]
	_UiMakeStaticLabelsClickThrough($MyhGUI, $aClickable)
EndFunc

; Optional classic-window start tab: GenP-Auto.exe -tab hosts
Func _ApplyStartupTab()
	If $CmdLine[0] < 2 Then Return
	If StringLower($CmdLine[1]) <> "-tab" Then Return
	Local $sTab = StringLower(StringStripWS($CmdLine[2], 3))
	Local $iIndex = -1
	Switch $sTab
		Case "main", "patch"
			$iIndex = 0
		Case "downloads", "install"
			$iIndex = $g_iDownloadsTabIndex
		Case "options"
			$iIndex = 2
		Case "wintrust"
			$iIndex = 3
		Case "hosts"
			$iIndex = 4
		Case "proxy"
			$iIndex = 5
		Case "firewall"
			$iIndex = 6
		Case "ags"
			$iIndex = 7
		Case "log"
			$iIndex = $g_iLogTabIndex
	EndSwitch
	If $iIndex >= 0 Then _GUICtrlTab_SetCurFocus($hTab, $iIndex)
EndFunc

; Load the Tauri UI's combined activity log into the classic Log tab:
; GenP-Auto.exe -tab log -uilog <path>
Func _UiApplyExternalLog()
	If $CmdLine[0] < 2 Then Return
	Local $sLogFile = ""
	For $i = 1 To $CmdLine[0] - 1
		If StringLower(StringStripWS($CmdLine[$i], 3)) = "-uilog" Then
			$sLogFile = StringStripWS($CmdLine[$i + 1], 3)
			ExitLoop
		EndIf
	Next
	If $sLogFile = "" Or Not FileExists($sLogFile) Then Return
	Local $hLog = FileOpen($sLogFile, BitOR($FO_READ, $FO_UTF8_NOBOM))
	If $hLog = -1 Then Return
	Local $sLogText = FileRead($hLog)
	Local $iLogReadError = @error
	FileClose($hLog)
	If $iLogReadError Or $sLogText = "" Then Return
	$sLogText = StringReplace($sLogText, @CRLF, @LF)
	$sLogText = StringReplace($sLogText, @CR, @LF)
	$sLogText = StringReplace($sLogText, @LF, @CRLF)
	Local $sHeader = "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & _
			"GenP-Auto Version: " & $g_Version & @CRLF & "Config Version: " & $ConfigVerVar & @CRLF & @CRLF
	GUICtrlSetData($idLog, $sHeader & $sLogText)
	ToggleLog(1)
EndFunc

Func _UiSetEmbeddedWindowIcon($hWnd)
	If @Compiled And IsHWnd($hWnd) Then GUISetIcon(@AutoItExe, 0, $hWnd)
EndFunc

Func _UiStyleProgress($id, $iColor)
	_WinAPI_SetWindowTheme(GUICtrlGetHandle($id), "", "")
	GUICtrlSetBkColor($id, $g_cUiProgressBack)
	GUICtrlSetColor($id, $iColor)
EndFunc

Func _UiCardBase($iX, $iY, $iW, $iH)
	Local $id = GUICtrlCreateLabel("", $iX, $iY, $iW, $iH)
	GUICtrlSetBkColor($id, $g_cUiCard)
	Return $id
EndFunc

Func _UiCardTitle($sTitle, $iX, $iY, $iW = 588)
	Local $id = GUICtrlCreateLabel($sTitle, $iX, $iY, $iW, 22)
	_UiSetText($id, $g_cUiText, $g_cUiCard, 10, 700)
	Return $id
EndFunc

Func _UiToolCard($sTitle, $sDesc, $iY = 118, $iH = 170, $iDescH = 84)
	Local $hCard = GUICtrlCreateLabel("", 20, $iY, 620, $iH)
	GUICtrlSetBkColor($hCard, $g_cUiCard)
	Local $hTitle = GUICtrlCreateLabel($sTitle, 36, $iY + 12, 588, 24)
	_UiSetText($hTitle, $g_cUiText, $g_cUiCard, 12, 700)
	Local $hLine = GUICtrlCreateLabel("", 36, $iY + 40, 40, 3)
	GUICtrlSetBkColor($hLine, $g_cUiAccent)
	Local $hDesc = GUICtrlCreateLabel($sDesc, 36, $iY + 52, 588, $iDescH)
	_UiSetText($hDesc, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	Return $hTitle
EndFunc

Func _UiButton($sText, $iX, $iY, $iW = 190, $iH = 38, $iWeight = 400)
	Local $id = GUICtrlCreateButton($sText, $iX, $iY, $iW, $iH)
	GUICtrlSetFont($id, 9, $iWeight, 0, "Segoe UI")
	Return $id
EndFunc

Func _UiCheckbox($sText, $iX, $iY, $iW, $iH = 22, $iBg = 0xFFFFFF)
	Local $id = GUICtrlCreateCheckbox($sText, $iX, $iY, $iW, $iH, BitOR($BS_AUTOCHECKBOX, $BS_LEFT))
	GUICtrlSetFont($id, 9, 400, 0, "Segoe UI")
	GUICtrlSetBkColor($id, $iBg)
	Return $id
EndFunc

Func _LaunchAdobeDownloader()
	Local Const $sConTitle = "Adobe Older Versions Downloader"
	If WinExists($sConTitle) Then
		WinActivate($sConTitle)
		Return True
	EndIf
	DirRemove($g_sOVD_DIR, 1)
	DirCreate($g_sOVD_DIR)
	FileInstall("resources\mitmproxy\main.exe", $g_sOVD_EXE, 1)
	If Not FileExists($g_sOVD_EXE) Then
		MemoWrite(@CRLF & "Error: could not extract the Adobe app downloader (main.exe).")
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "GenP", "The Adobe app downloader could not be extracted." & @CRLF & "Check that GenP is in a writable folder and try again.")
		Return False
	EndIf
	Local $sOvdDest = @ScriptDir & "\Adobe Downloads"
	EnvSet("GENP_DOWNLOADS_DIR", $sOvdDest)
	MemoWrite(@CRLF & "Launching Adobe app downloader (main.exe).")
	MemoWrite("Downloads will be saved to: " & $sOvdDest)
	Local $iPID = Run('cmd.exe /k "title ' & $sConTitle & ' & color 0F & mode con cols=100 & .\main.exe"', $g_sOVD_DIR, @SW_SHOW)
	If $iPID = 0 Then
		MemoWrite("Error: could not open console for main.exe (code " & @error & ").")
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "GenP", "Could not start the app downloader console (code " & @error & ").")
		Return False
	EndIf
	Local $hCon = WinWait($sConTitle, "", 2)
	If $hCon Then _UiSetEmbeddedWindowIcon($hCon)
	Return True
EndFunc

Func _OpenAdobeDownloadsFolder()
	Local $sDir = @ScriptDir & "\Adobe Downloads"
	If Not FileExists($sDir) Then DirCreate($sDir)
	If FileExists($sDir) Then ShellExecute($sDir)
EndFunc

; Open a web link in the user's browser. The release EXE requests elevation via
; #RequireAdmin. ShellExecute() from an elevated process starts the browser
; elevated as well; Chromium browsers (Brave/Chrome) can fail with
; STATUS_BREAKPOINT in that mode. Launch the URL through a short-lived
; medium-integrity shell process instead, so the browser behaves as if the
; link was clicked on the desktop.
Func _OpenExternalUrl($sUrl)
	If $sUrl = "" Then Return False
	Local $sSafeUrl = StringReplace($sUrl, '"', '""')
	Local $sCommand = '"' & @ComSpec & '" /d /c start "" "' & $sSafeUrl & '"'
	If IsAdmin() Then
		If _RunInShellToken($sCommand, $CREATE_NO_WINDOW) Then Return True
	Else
		If Run($sCommand, @ScriptDir, @SW_HIDE) Then Return True
	EndIf
	ShellExecute($sUrl)
	Return True
EndFunc

; Run a command with the token of the desktop shell (normally the medium
; integrity explorer.exe), not with GenP's elevated token.
Func _RunInShellToken($sCommandLine, $iCreationFlags = 0)
	Local $hShellWindow = _WinAPI_GetShellWindow()
	Local $iShellPid = 0
	If $hShellWindow Then _WinAPI_GetWindowThreadProcessId($hShellWindow, $iShellPid)
	If Not $iShellPid Then $iShellPid = ProcessExists("explorer.exe")
	If Not $iShellPid Then Return 0

	Local $hShellProcess = _WinAPI_OpenProcess($PROCESS_ALL_ACCESS, 0, $iShellPid)
	If Not $hShellProcess Then Return 0
	Local $hShellToken = _Security__OpenProcessToken($hShellProcess, $TOKEN_ALL_ACCESS)
	_WinAPI_CloseHandle($hShellProcess)
	If Not $hShellToken Then Return 0

	Local $hPrimaryToken = _Security__DuplicateTokenEx($hShellToken, $TOKEN_ALL_ACCESS, $SECURITYIMPERSONATION, $TOKENPRIMARY)
	_WinAPI_CloseHandle($hShellToken)
	If Not $hPrimaryToken Then Return 0

	Local $tStartupInfo = DllStructCreate($tagSTARTUPINFO)
	DllStructSetData($tStartupInfo, "Size", DllStructGetSize($tStartupInfo))
	Local $tProcessInfo = DllStructCreate($tagPROCESS_INFORMATION)
	Local $bCreated = _Security__CreateProcessWithToken($hPrimaryToken, 0, $sCommandLine, $iCreationFlags, @ScriptDir, $tStartupInfo, $tProcessInfo)
	_WinAPI_CloseHandle($hPrimaryToken)

	Local $iPid = 0
	If $bCreated Then $iPid = DllStructGetData($tProcessInfo, "ProcessID")
	Local $hProc = DllStructGetData($tProcessInfo, "hProcess")
	Local $hThread = DllStructGetData($tProcessInfo, "hThread")
	If $hProc Then _WinAPI_CloseHandle($hProc)
	If $hThread Then _WinAPI_CloseHandle($hThread)
	Return $iPid
EndFunc

Func MainGui()
	Local Const $iWinW = 660
	Local Const $iWinH = 720
	Local Const $iHeaderH = 80
	Local Const $iToolCardY = 118
	Local Const $iToolCardH = 170
	Local Const $iToolBtnY = 308

	$MyhGUI = GUICreate($g_AppWndTitle, $iWinW, $iWinH, -1, -1, BitOR($WS_MINIMIZEBOX, $GUI_SS_DEFAULT_GUI))
	_MsgBoxCenterInit()
	GUISetBkColor($g_cUiBackground, $MyhGUI)
	GUISetFont(9, 400, 0, "Segoe UI", $MyhGUI)
	_UiSetEmbeddedWindowIcon($MyhGUI)
	_UiApplyWindowChrome($MyhGUI)

	; Header band
	Local $hUiHeaderBg = GUICtrlCreateLabel("", 0, 0, $iWinW, $iHeaderH)
	GUICtrlSetBkColor($hUiHeaderBg, $g_cUiHeader)
	Local $hUiLogo = GUICtrlCreateLabel("G", 20, 16, 48, 48, BitOR($SS_CENTER, $SS_CENTERIMAGE))
	GUICtrlSetBkColor($hUiLogo, $g_cUiAccent)
	GUICtrlSetFont($hUiLogo, 24, 700, 0, "Segoe UI")
	GUICtrlSetColor($hUiLogo, 0xFFFFFF)
	Local $hUiTitle = GUICtrlCreateLabel("GenP-Auto", 78, 9, 150, 36)
	_UiSetText($hUiTitle, 0xFFFFFF, $g_cUiHeader, 16, 700)
	Local $hUiVersion = GUICtrlCreateLabel("v" & $g_Version, 196, 22, 100, 20)
	_UiSetText($hUiVersion, $g_cUiAccent, $g_cUiHeader, 10, 700)
	Local $hUiSub = GUICtrlCreateLabel("Adobe download, install, migrate && patch", 80, 46, 360, 18)
	_UiSetText($hUiSub, $g_cUiHeaderMuted, $g_cUiHeader, 9, 400)

	$g_idHyperlinkMain = GUICtrlCreateLabel("Wiki && Guides", $iWinW - 186, 4, 166, 18, BitOR($SS_RIGHT, $SS_NOTIFY))
	_UiSetText($g_idHyperlinkMain, $g_cUiHeaderLink, $g_cUiHeader, 9, 400, 4)
	GUICtrlSetTip($g_idHyperlinkMain, "Opens the GenP Wiki and guides in your browser.")
	GUICtrlSetCursor($g_idHyperlinkMain, 0)
	$g_idRepositoryLink = GUICtrlCreateLabel("Source / issues", $iWinW - 186, 22, 166, 18, BitOR($SS_RIGHT, $SS_NOTIFY))
	_UiSetText($g_idRepositoryLink, $g_cUiHeaderLink, $g_cUiHeader, 9, 400, 4)
	GUICtrlSetTip($g_idRepositoryLink, "Includes tested fixes. Click to report issues with this unofficial version.")
	GUICtrlSetCursor($g_idRepositoryLink, 0)
	$g_idUpdateLink = GUICtrlCreateLabel("Check updates", $iWinW - 186, 40, 166, 18, BitOR($SS_RIGHT, $SS_NOTIFY))
	_UiSetText($g_idUpdateLink, $g_cUiHeaderLink, $g_cUiHeader, 9, 400, 4)
	GUICtrlSetTip($g_idUpdateLink, "Check GitHub for a newer GenP-Auto release.")
	GUICtrlSetCursor($g_idUpdateLink, 0)
	Local $hUiHeaderLine = GUICtrlCreateLabel("", 0, $iHeaderH - 2, $iWinW, 2)
	GUICtrlSetBkColor($hUiHeaderLine, $g_cUiAccent)

	$g_idHyperlinkOptions = $g_idHyperlinkMain
	$g_idHyperlinkWT = $g_idHyperlinkMain
	$g_idHyperlinkHosts = $g_idHyperlinkMain
	$g_idHyperlinkProxy = $g_idHyperlinkMain
	$g_idHyperlinkFW = $g_idHyperlinkMain
	$g_idHyperlinkAGS = $g_idHyperlinkMain
	$g_idHyperlinkPopup = $g_idHyperlinkMain
	$g_idHyperlinkLog = $g_idHyperlinkMain

	$hTab = GUICtrlCreateTab(0, $iHeaderH, $iWinW, $iWinH - $iHeaderH, $TCS_FIXEDWIDTH)
	GUICtrlSetFont($hTab, 9, 600, 0, "Segoe UI")
	_SendMessage(GUICtrlGetHandle($hTab), 0x1329, 0, 72)

	$hMainTab = GUICtrlCreateTabItem("Main")
	Local $hUiMainTitle = GUICtrlCreateLabel("Installed Adobe apps and files", 20, 118, 420, 22)
	_UiSetText($hUiMainTitle, $g_cUiText, $g_cUiBackground, 11, 700)
	Local $hUiMainHint = GUICtrlCreateLabel("Select the files to patch. Press Search to scan the search path.", 20, 139, 620, 18)
	_UiSetText($hUiMainHint, $g_cUiTextMuted, $g_cUiBackground, 9, 400)
	$idListview = GUICtrlCreateListView("", 20, 160, 620, 350, BitOR($LVS_REPORT, $LVS_SHOWSELALWAYS))
	GUICtrlSetBkColor($idListview, $g_cUiCard)
	GUICtrlSetResizing(-1, $GUI_DOCKAUTO)
	$g_idListview = GUICtrlGetHandle($idListview)
	Local $idFileMenu = GUICtrlCreateContextMenu($idListview)
	$g_idCopyFilePath = GUICtrlCreateMenuItem("Copy file path", $idFileMenu)
	$g_idCopyDirectory = GUICtrlCreateMenuItem("Copy containing folder", $idFileMenu)
	_GUICtrlListView_SetExtendedListViewStyle($g_idListview, BitOR($LVS_EX_CHECKBOXES, $LVS_EX_FULLROWSELECT, $LVS_EX_GRIDLINES, $LVS_EX_DOUBLEBUFFER))
	_GUICtrlListView_SetItemCount($idListview, UBound($FilesToPatch))
	_GUICtrlListView_AddColumn($idListview, "", 22)
	_GUICtrlListView_AddColumn($idListview, "  App File", 476, 2)
	_GUICtrlListView_AddColumn($idListview, "Status", 105, 2)
	_GUICtrlListView_EnableGroupView($idListview)
	_GUICtrlListView_InsertGroup($idListview, -1, 1, "", 1)
	_GUICtrlListView_SetGroupInfo($idListview, 1, "", 1, $LVGS_COLLAPSIBLE)
	FillListViewWithInfo()

	$idBtnUncheckAll = _UiButton("Uncheck All", 20, 522, 116, 28, 400)
	GUICtrlSetState($idBtnUncheckAll, $GUI_DISABLE)
	GUICtrlSetResizing($idBtnUncheckAll, $GUI_DOCKAUTO)
	$idBtnCheckAll = _UiButton("Check All", 146, 522, 116, 28, 400)
	GUICtrlSetState($idBtnCheckAll, $GUI_DISABLE)
	GUICtrlSetResizing($idBtnCheckAll, $GUI_DOCKAUTO)
	$idBtnCheckUnpatched = _UiButton("Unpatched", 272, 522, 116, 28, 400)
	GUICtrlSetState($idBtnCheckUnpatched, $GUI_DISABLE)
	GUICtrlSetResizing($idBtnCheckUnpatched, $GUI_DOCKAUTO)
	$idBtnCheckPatched = _UiButton("Patched", 398, 522, 116, 28, 400)
	GUICtrlSetState($idBtnCheckPatched, $GUI_DISABLE)
	GUICtrlSetResizing($idBtnCheckPatched, $GUI_DOCKAUTO)
	$idBtnRefresh = _UiButton("Refresh", 524, 522, 116, 28, 400)
	GUICtrlSetState($idBtnRefresh, $GUI_DISABLE)
	GUICtrlSetResizing($idBtnRefresh, $GUI_DOCKAUTO)

	$idBtnCollapseAll = GUICtrlCreateDummy()
	$idBtnExpandAll = GUICtrlCreateDummy()

	$idProgressBar = GUICtrlCreateProgress(20, 560, 620, 18, $PBS_SMOOTH)
	_UiStyleProgress($idProgressBar, $g_cUiAccent)
	GUICtrlSetResizing($idProgressBar, $GUI_DOCKVCENTER)
	$idSubProgress = GUICtrlCreateProgress(20, 584, 620, 5, $PBS_SMOOTH)
	_UiStyleProgress($idSubProgress, $g_cUiHeaderLink)
	GUICtrlSetResizing($idSubProgress, $GUI_DOCKVCENTER)

	$idButtonCustomFolder = _UiButton(" Path", 20, 602, 116, 38, 700)
	GUICtrlSetTip($idButtonCustomFolder, "Change the folder to search for Adobe products.")
	GUICtrlSetImage($idButtonCustomFolder, "imageres.dll", -4, 0)
	GUICtrlSetResizing($idButtonCustomFolder, $GUI_DOCKAUTO)
	$idButtonSearch = _UiButton(" Search", 146, 602, 116, 38, 700)
	GUICtrlSetTip($idButtonSearch, "Scan the selected folder for Adobe files.")
	GUICtrlSetImage($idButtonSearch, "imageres.dll", -8, 0)
	GUICtrlSetResizing($idButtonSearch, $GUI_DOCKAUTO)
	$idButtonStop = _UiButton(" Stop", 146, 602, 116, 38, 700)
	GUICtrlSetState($idButtonStop, $GUI_HIDE)
	GUICtrlSetImage($idButtonStop, "imageres.dll", -8, 0)
	GUICtrlSetResizing($idButtonStop, $GUI_DOCKAUTO)
	$idBtnCure = _UiButton(" Patch", 272, 602, 116, 38, 700)
	GUICtrlSetTip($idBtnCure, "Apply patches to all selected files.")
	GUICtrlSetState($idBtnCure, $GUI_DISABLE)
	GUICtrlSetImage($idBtnCure, "imageres.dll", -102, 0)
	GUICtrlSetResizing($idBtnCure, $GUI_DOCKAUTO)
	$idBtnModified = _UiButton(" Modified", 398, 602, 116, 38, 700)
	GUICtrlSetTip($idBtnModified, "Show files that have been modified.")
	GUICtrlSetImage($idBtnModified, "imageres.dll", -25, 0)
	GUICtrlSetResizing($idBtnModified, $GUI_DOCKAUTO)
	$idBtnRestore = _UiButton(" Restore", 524, 602, 116, 38, 700)
	GUICtrlSetTip($idBtnRestore, "Restore the selected files from their backups.")
	GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
	GUICtrlSetImage($idBtnRestore, "imageres.dll", -113, 0)
	GUICtrlSetResizing($idBtnRestore, $GUI_DOCKAUTO)

	$idBtnDeselectAll = GUICtrlCreateDummy()
	GUICtrlCreateTabItem("")
	Local $hDownloadsTab = GUICtrlCreateTabItem("Downloads")
	_UiCardBase(20, 118, 620, 160)
	_UiCardTitle("Download and install Adobe apps", 36, 130, 588)
	Local $hUiDlDesc = GUICtrlCreateLabel("Choose an app, version and language. GenP-Auto downloads, installs, migrates and patches automatically. If installation fails, use 'Run installer manually' below.", 36, 154, 588, 34)
	_UiSetText($hUiDlDesc, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	Local $hUiDlAppLbl = GUICtrlCreateLabel("App", 36, 200, 34, 18)
	_UiSetText($hUiDlAppLbl, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	$idDlAppCombo = GUICtrlCreateCombo("", 76, 194, 180, 260, $CBS_DROPDOWNLIST)
	GUICtrlSetFont($idDlAppCombo, 9, 400, 0, "Segoe UI")
	GUICtrlSetData($idDlAppCombo, _ArrayToString($g_aDlAppNames, "|"), $g_aDlAppNames[0])
	GUICtrlSetTip($idDlAppCombo, "Choose the Adobe app to download.")
	Local $hUiDlVerLbl = GUICtrlCreateLabel("Version", 268, 200, 50, 18)
	_UiSetText($hUiDlVerLbl, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	$idDlVersionCombo = GUICtrlCreateCombo("", 322, 194, 130, 260, $CBS_DROPDOWNLIST)
	GUICtrlSetFont($idDlVersionCombo, 9, 400, 0, "Segoe UI")
	GUICtrlSetData($idDlVersionCombo, "Latest available", "Latest available")
	GUICtrlSetTip($idDlVersionCombo, "Choose the version to download. The list comes from Adobe's live product manifest.")
	Local $hUiDlLangLbl = GUICtrlCreateLabel("Language", 464, 200, 60, 18)
	_UiSetText($hUiDlLangLbl, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	Local $iDefLang = _DlFindIndex($g_aDlLangCodes, _DlDefaultLanguageCode())
	If $iDefLang < 0 Then $iDefLang = 0
	$idDlLangCombo = GUICtrlCreateCombo("", 528, 194, 108, 240, $CBS_DROPDOWNLIST)
	GUICtrlSetFont($idDlLangCombo, 9, 400, 0, "Segoe UI")
	GUICtrlSetData($idDlLangCombo, _ArrayToString($g_aDlLangNames, "|"), $g_aDlLangNames[$iDefLang])
	GUICtrlSetTip($idDlLangCombo, "Choose the installer language. Builds without it fall back to English (US).")
	$idDlStatus = GUICtrlCreateLabel("Select an app. Versions load from Adobe's live product manifest when needed.", 36, 226, 588, 40)
	_UiSetText($idDlStatus, $g_cUiTextMuted, $g_cUiCard, 9, 400)

	$idBtnDlInstall = _UiButton("Download && install", 20, 290, 160, 36, 700)
	GUICtrlSetTip($idBtnDlInstall, "Download the chosen app, install it into C:\Program Files\Adobe, migrate plugins and presets, then patch it automatically.")
	$idBtnDlDownload = _UiButton("Download only", 192, 290, 120, 36, 500)
	GUICtrlSetTip($idBtnDlDownload, "Download the installer set without running the Adobe installer.")
	$idBtnDlRefresh = _UiButton("Refresh list", 324, 290, 100, 36, 400)
	GUICtrlSetTip($idBtnDlRefresh, "Reload apps and versions from Adobe's live manifest.")
	$idBtnOpenDownloadsFolder = _UiButton("Open folder", 436, 290, 96, 36, 400)
	GUICtrlSetTip($idBtnOpenDownloadsFolder, "Open the Adobe Downloads folder next to GenP-Auto.")
	$idBtnOpenDownloader = _UiButton("Console", 544, 290, 96, 36, 400)
	GUICtrlSetTip($idBtnOpenDownloader, "Advanced: open the interactive downloader console.")

	_UiCardBase(20, 342, 620, 184)
	_UiCardTitle("Plugins, presets and migration", 36, 354, 588)
	Local $hUiDlHelp1 = GUICtrlCreateLabel("Apps install into C:\Program Files\Adobe using Adobe's own installer." & @CRLF & "Plugins, presets and scripts are migrated; the new app is patched automatically.", 36, 378, 588, 38)
	_UiSetText($hUiDlHelp1, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	Local $hUiDlHelp2 = GUICtrlCreateLabel("Migration covers After Effects, Photoshop, Premiere Pro, Media Encoder, Audition, Illustrator and InDesign." & @CRLF & "No duplicates: files are matched by path. Existing files stay unless the incoming file is newer." & @CRLF & "Replaced files are backed up first.", 36, 420, 588, 50)
	_UiSetText($hUiDlHelp2, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	$idDlLastResult = GUICtrlCreateLabel("No download or migration has been run in this session.", 36, 472, 588, 44)
	_UiSetText($idDlLastResult, $g_cUiTextMuted, $g_cUiCard, 9, 400)

	$idBtnDlMigrate = _UiButton("Migrate plugins && presets", 20, 540, 220, 36, 500)
	GUICtrlSetTip($idBtnDlMigrate, "Copy third-party plugins and user presets from older installed versions to the newest version.")
	$idBtnDlMigrateLog = _UiButton("Open migration log", 252, 540, 150, 36, 400)
	GUICtrlSetTip($idBtnDlMigrateLog, "Open the log of every copied, backed-up and skipped file.")
	$idBtnDlCleanup = _UiButton("Clean up downloads", 414, 540, 226, 36, 400)
	GUICtrlSetTip($idBtnDlCleanup, "Show how much space Adobe Downloads uses and remove downloaded installer sources. The installer framework cache is kept.")

	_UiCardBase(20, 586, 620, 92)
	Local $hUiDlManualTitle = GUICtrlCreateLabel("Automatic install failed? Run the installer yourself", 36, 596, 588, 22)
	_UiSetText($hUiDlManualTitle, $g_cUiLink, $g_cUiCard, 10, 700)
	Local $hUiDlManualInfo = GUICtrlCreateLabel("Close all Adobe apps first, then open the installer folder and run Set-up.exe as administrator. After installation, use Search and Patch on the Main tab.", 36, 620, 400, 50)
	_UiSetText($hUiDlManualInfo, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	$idBtnDlManual = _UiButton("Run installer manually", 452, 620, 152, 34, 600)
	GUICtrlSetTip($idBtnDlManual, "Start Adobe's Set-up.exe from the newest downloaded installer set in its normal window. Close all Adobe apps first.")
	GUICtrlCreateTabItem("")

	$hOptionsTab = GUICtrlCreateTabItem("Options")
	_UiCardBase(20, 118, 620, 82)
	_UiCardTitle("First run", 32, 126, 300)
	$idCreateStates = _UiCheckbox("Create and populate new patch_states.ini (using location set by Path only)", 32, 148, 590, 22)
	GUICtrlSetState($idCreateStates, $GUI_UNCHECKED)
	$idReconcileStates = _UiCheckbox("Reconcile imported patch_states.ini against current files (using location set by Path only)", 32, 172, 590, 22)
	GUICtrlSetState($idReconcileStates, $GUI_UNCHECKED)

	_UiCardBase(20, 206, 620, 86)
	_UiCardTitle("Scan options", 32, 214, 300)
	$idFindACC = _UiCheckbox("Always search for ACC", 32, 236, 282, 22)
	If $bFindACC = 1 Then GUICtrlSetState($idFindACC, $GUI_CHECKED)
	$idEnableMD5 = GUICtrlCreateDummy()
	$idOnlyAFolders = _UiCheckbox("Search in default named folders only", 32, 260, 282, 22)
	If $bOnlyAFolders = 1 Then GUICtrlSetState($idOnlyAFolders, $GUI_CHECKED)
	$idUseCustomDefault = _UiCheckbox("Use custom default search path:", 326, 236, 286, 22)
	If $bUseCustomDefault = 1 Then GUICtrlSetState($idUseCustomDefault, $GUI_CHECKED)
	Local $sInitialCustom = ($g_sPendingCustomPath <> "") ? $g_sPendingCustomPath : (@ProgramFilesDir & "\Adobe")
	$idBtnSetCustomPath = GUICtrlCreateLabel($sInitialCustom, 346, 260, 270, 20, $SS_LEFT)
	_UiSetText($idBtnSetCustomPath, $g_cUiTextMuted, $g_cUiCard, 9, 400)

	_UiCardBase(20, 298, 620, 126)
	_UiCardTitle("Patch options", 32, 306, 300)
	$idShowBetaApps = _UiCheckbox("Show Beta apps", 32, 326, 282, 22)
	If $bShowBetaApps = 1 Then GUICtrlSetState($idShowBetaApps, $GUI_CHECKED)
	$idEnableGood1 = _UiCheckbox("Enable Good1 patch", 32, 350, 282, 22)
	If $bEnableGood1 = 1 Then GUICtrlSetState($idEnableGood1, $GUI_CHECKED)
	$idClearLicCaches = _UiCheckbox("Clear license caches after patching", 32, 374, 282, 22)
	If $bClearLicCaches = 1 Then GUICtrlSetState($idClearLicCaches, $GUI_CHECKED)
	$idShowLaunchBar = _UiCheckbox("Show app launch toolbar", 326, 326, 286, 22)
	If $bShowLaunchBar = 1 Then GUICtrlSetState($idShowLaunchBar, $GUI_CHECKED)
	$idOlderVerDl = _UiCheckbox("Open app downloader on save", 326, 350, 286, 22)
	GUICtrlSetTip($idOlderVerDl, "Launch the Adobe app downloader when Save Options is pressed. New apps and older versions are available.")
	GUICtrlSetState($idOlderVerDl, $GUI_UNCHECKED)
	$idEnableNGLFirewall = _UiCheckbox("Enable NGL Firewall rule", 326, 374, 286, 22)
	If $bEnableNGLFirewall = 1 Then GUICtrlSetState($idEnableNGLFirewall, $GUI_CHECKED)

	_UiCardBase(20, 430, 620, 88)
	_UiCardTitle("Hosts options", 32, 438, 300)
	$idCustomDomainListLabel = GUICtrlCreateLabel("Hosts list URL:", 32, 463, 90, 20)
	_UiSetText($idCustomDomainListLabel, $g_cUiText, $g_cUiCard, 9, 400)
	$idCustomDomainListInput = GUICtrlCreateInput($sCurrentDomainListURL, 124, 458, 504, 24, BitOR($ES_LEFT, $ES_WANTRETURN, $ES_AUTOHSCROLL))
	GUICtrlSetFont($idCustomDomainListInput, 9, 400, 0, "Segoe UI")
	GUICtrlSetLimit($idCustomDomainListInput, 255)
	Global $idTriggerCaptureLaunch = _UiCheckbox("Trigger one-off capture and launch on save", 32, 484, 590, 22)
	GUICtrlSetState($idTriggerCaptureLaunch, $GUI_UNCHECKED)

	_UiCardBase(20, 524, 620, 84)
	_UiCardTitle("Clean options", 32, 532, 300)
	$idResetOnSave = _UiCheckbox("Reset patch_states.ini", 32, 556, 196, 22)
	GUICtrlSetState($idResetOnSave, $GUI_UNCHECKED)
	$idFinalCleanCheck = _UiCheckbox("Final Adobe Clean Check", 236, 556, 196, 22)
	GUICtrlSetState($idFinalCleanCheck, $GUI_UNCHECKED)
	$idFullAdobeClean = _UiButton("Full Adobe Clean...", 446, 550, 182, 34, 400)
	GUICtrlSetTip($idFullAdobeClean, "Permanently remove Adobe products and leftovers. Use BCUninstaller first; manual removal is okay too.")
	$idDlDeleteSourcesAfterInstall = _UiCheckbox("Delete installer sources after a successful install", 32, 580, 400, 22)
	If Number(IniRead($sINIPath, "Options", "DeleteSourcesAfterInstall", "0")) = 1 Then GUICtrlSetState($idDlDeleteSourcesAfterInstall, $GUI_CHECKED)
	GUICtrlSetTip($idDlDeleteSourcesAfterInstall, "Remove the downloaded Adobe app packages after a successful install. The installer framework cache is kept. Off by default.")

	$idOptionsReminder = GUICtrlCreateLabel("Changes will not take effect until saved", 20, 612, 620, 18, $SS_CENTER)
	_UiSetText($idOptionsReminder, $g_cUiError, $g_cUiBackground, 9, 400)
	GUICtrlSetState($idOptionsReminder, $GUI_HIDE)
	$g_idOptionsProgress = GUICtrlCreateProgress(20, 634, 620, 5, $PBS_MARQUEE)
	_UiStyleProgress($g_idOptionsProgress, $g_cUiAccent)
	GUICtrlSetState($g_idOptionsProgress, $GUI_HIDE)
	$idBtnSaveOptions = _UiButton("Save Options", 268, 648, 124, 36, 600)
	GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)
	GUICtrlSetResizing($idBtnSaveOptions, $GUI_DOCKAUTO)
	$g_idLightroomGuard = _UiButton("Enable Lightroom guard", 32, 648, 200, 36, 400)
	GUICtrlSetTip($g_idLightroomGuard, "Dismiss the matching Lightroom service popup 12082. Watches while GenP is open; it does not repair Adobe connectivity.")
	GUICtrlSetResizing($g_idLightroomGuard, $GUI_DOCKAUTO)
	Local $idGuardMenu = GUICtrlCreateContextMenu($g_idLightroomGuard)
	$g_idLightroomGuardLog = GUICtrlCreateMenuItem("Open guard log", $idGuardMenu)
	$g_idLightroomGuardStatus = GUICtrlCreateLabel("Guard: off", 400, 657, 228, 20, $SS_LEFT)
	_UiSetText($g_idLightroomGuardStatus, $g_cUiTextMuted, $g_cUiBackground, 9, 400)
	GUICtrlSetResizing($g_idLightroomGuardStatus, $GUI_DOCKAUTO)
	_RefreshLightroomGuard(True)
	GUICtrlCreateTabItem("")

	Local $hWinTrustTab = GUICtrlCreateTabItem("WinTrust")
	$sWinTrustText = "WINTRUST"
	$idLabelWinTrust = _UiToolCard("WinTrust", "Trust applications that use DLL redirection to reduce popups." & @CRLF & "GenP manages the required registry entries automatically; you can trust or untrust apps at any time." & @CRLF & "Credit to Team V.R.", $iToolCardY, $iToolCardH, 64)
	$idLabelTrustPath = GUICtrlCreateLabel("Path: " & $g_sWinTrustPath, 36, $iToolCardY + 128, 588, 18)
	_UiSetText($idLabelTrustPath, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	$idBtnToggleWinTrust = _UiButton("Toggle WinTrust", 20, $iToolBtnY, 190, 38, 600)
	$idBtnDevOverride = _UiButton("Toggle Reg Key", 235, $iToolBtnY, 190, 38, 600)
	$idBtnSetTrustPath = _UiButton("Set Trust Path", 450, $iToolBtnY, 190, 38, 600)
	$idBtnWintrustInfo = GUICtrlCreateDummy()
	$idBtnRuntimeInfo = GUICtrlCreateDummy()
	$idLabelRuntimeInstaller = GUICtrlCreateDummy()
	$idBtnToggleRuntimeInstaller = GUICtrlCreateDummy()
	GUICtrlCreateTabItem("")

	Local $hHostsTab = GUICtrlCreateTabItem("Hosts")
	$sEditHostsText = "HOSTS"
	$idLabelEditHosts = _UiToolCard("Hosts file", "Manage the Windows hosts file to block domains that trigger popups." & @CRLF & "Update from the list URL, edit manually, restore a backup, or schedule automatic updates.", $iToolCardY, $iToolCardH)
	$idBtnUpdateHosts = _UiButton("Update hosts", 20, $iToolBtnY, 190, 38, 600)
	$idBtnEditHosts = _UiButton("Edit hosts", 235, $iToolBtnY, 190, 38, 600)
	$idBtnCleanHosts = _UiButton("Clean hosts", 450, $iToolBtnY, 190, 38, 600)
	GUICtrlSetState($idBtnCleanHosts, $GUI_DISABLE)
	$idBtnRestoreHosts = _UiButton("Restore hosts", 20, $iToolBtnY + 46, 190, 38, 600)
	GUICtrlSetState($idBtnRestoreHosts, $GUI_DISABLE)
	$idBtnAutoUpdateHosts = _UiButton("Schedule updates", 235, $iToolBtnY + 46, 190, 38, 600)
	$idBtnHostsInfo = GUICtrlCreateDummy()
	GUICtrlCreateTabItem("")

	Local $hProxyTab = GUICtrlCreateTabItem("Proxy")
	_UiToolCard("Traffic proxy", "Manage mitmproxy to intercept and neutralise Adobe heartbeat traffic." & @CRLF & "Setup installs mitmproxy and trusts the certificate. Targeting selects Global or specific apps." & @CRLF & "Credit to MP7909.", $iToolCardY, $iToolCardH, 64)
	$g_idLblProxyStatus = GUICtrlCreateLabel("Status: (refreshing...)", 36, $iToolCardY + 128, 588, 18, $SS_LEFT)
	_UiSetText($g_idLblProxyStatus, $g_cUiTextMuted, $g_cUiCard, 9, 700)
	$idBtnProxySetup = _UiButton("Setup", 20, $iToolBtnY, 190, 38, 600)
	$idBtnProxyTargeting = _UiButton("Targeting", 235, $iToolBtnY, 190, 38, 600)
	GUICtrlSetState($idBtnProxyTargeting, $GUI_DISABLE)
	$idBtnProxyStartStop = _UiButton("Start / Stop Proxy", 450, $iToolBtnY, 190, 38, 600)
	GUICtrlSetState($idBtnProxyStartStop, $GUI_DISABLE)
	$idBtnProxyOpenLog = _UiButton("Open Log", 20, $iToolBtnY + 46, 190, 38, 600)
	GUICtrlSetState($idBtnProxyOpenLog, $GUI_DISABLE)
	$idBtnProxyRemove = _UiButton("Remove", 235, $iToolBtnY + 46, 190, 38, 600)
	GUICtrlSetState($idBtnProxyRemove, $GUI_DISABLE)
	GUICtrlCreateTabItem("")

	Local $hFirewallTab = GUICtrlCreateTabItem("Firewall")
	$sCleanFirewallText = "FIREWALL"
	$idLabelCleanFirewall = _UiToolCard("Firewall rules", "Create Windows Defender Firewall rules that block outbound access for selected apps." & @CRLF & "Add, toggle, or remove rules. Some application features may not work when blocked." & @CRLF & "Third-party firewalls need to be configured manually.", $iToolCardY, $iToolCardH)
	$idBtnCreateFW = _UiButton("Add Rules", 20, $iToolBtnY, 190, 38, 600)
	$idBtnToggleFW = _UiButton("Toggle Rules", 235, $iToolBtnY, 190, 38, 600)
	GUICtrlSetState($idBtnToggleFW, $GUI_DISABLE)
	$idBtnRemoveFW = _UiButton("Remove Rules", 450, $iToolBtnY, 190, 38, 600)
	GUICtrlSetState($idBtnRemoveFW, $GUI_DISABLE)
	$idBtnOpenWF = _UiButton("Open Windows Firewall", 20, $iToolBtnY + 46, 190, 38, 600)
	$idBtnFirewallInfo = GUICtrlCreateDummy()
	GUICtrlCreateTabItem("")

	$hPopupTab = GUICtrlCreateTabItem("AGS")
	$sRemoveAGSText = "GENUINE SERVICES"
	$idLabelRemoveAGS = _UiToolCard("Adobe Genuine Service", "Remove or dummy the Adobe Genuine Service components to stop 'Genuine Service Alert' popups." & @CRLF & "Restore AGS removes the dummy files and restores the originals.", $iToolCardY, $iToolCardH)
	$idBtnRemoveAGS = _UiButton("Remove AGS", 20, $iToolBtnY, 190, 38, 600)
	$idBtnDummyAGS = _UiButton("Dummy AGS", 235, $iToolBtnY, 190, 38, 600)
	$idBtnRestoreAGS = _UiButton("Restore AGS", 450, $iToolBtnY, 190, 38, 600)
	GUICtrlSetState($idBtnRestoreAGS, $GUI_DISABLE)
	$idBtnAGSInfo = GUICtrlCreateDummy()
	GUICtrlCreateTabItem("")


	$hLogTab = GUICtrlCreateTabItem("Log")
	Local $hUiLogTitle = GUICtrlCreateLabel("Activity log", 20, 118, 420, 22)
	_UiSetText($hUiLogTitle, $g_cUiText, $g_cUiBackground, 11, 700)
	Local $hUiLogHint = GUICtrlCreateLabel("Copy the log or open Diagnostics to create a troubleshooting report.", 20, 139, 620, 18)
	_UiSetText($hUiLogHint, $g_cUiTextMuted, $g_cUiBackground, 9, 400)
	$idMemo = GUICtrlCreateEdit("", 20, 160, 620, 456, BitOR($ES_READONLY, $ES_CENTER, $WS_DISABLED))
	GUICtrlSetFont($idMemo, 9, 400, 0, "Consolas")
	GUICtrlSetBkColor($idMemo, $g_cUiCard)
	GUICtrlSetResizing($idMemo, $GUI_DOCKVCENTER)
	GUICtrlSetLimit($idMemo, 0x7FFFFFFF)
	$idLog = GUICtrlCreateEdit("", 20, 160, 620, 456, BitOR($WS_VSCROLL, $ES_AUTOVSCROLL, $ES_READONLY))
	GUICtrlSetFont($idLog, 9, 400, 0, "Consolas")
	GUICtrlSetBkColor($idLog, $g_cUiCard)
	GUICtrlSetResizing($idLog, $GUI_DOCKVCENTER)
	GUICtrlSetLimit($idLog, 0x7FFFFFFF)
	GUICtrlSetState($idLog, $GUI_HIDE)
	GUICtrlSetData($idLog, "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP-Auto Version: " & $g_Version & @CRLF & "Config Version: " & $ConfigVerVar & @CRLF)
	$idBtnCopyLog = _UiButton("Copy", 192, 630, 124, 36, 600)
	GUICtrlSetImage($idBtnCopyLog, "imageres.dll", -77, 0)
	$g_idDiagnostics = _UiButton("Diagnostics", 332, 630, 136, 36, 600)
	GUICtrlSetTip($g_idDiagnostics, "Preview, copy, or save a diagnostic report for a bug report.")
	GUICtrlCreateTabItem("")

	MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "Waiting for user action.")

	If Not $g_bUiHeadless Then GUISetState(@SW_SHOW)
	Global $g_aOptCtrls[16] = [ _
			$idFindACC, $idOnlyAFolders, $idShowBetaApps, $idEnableGood1, _
			$idShowLaunchBar, $idEnableNGLFirewall, $idOlderVerDl, $idResetOnSave, $idClearLicCaches, $idTriggerCaptureLaunch, _
			$idReconcileStates, $idCreateStates, $idUseCustomDefault, _
			$idBtnSetCustomPath, $idCustomDomainListInput, $idFinalCleanCheck]
	Global $g_aToolCtrls[22] = [ _
			$idBtnUpdateHosts, $idBtnCleanHosts, $idBtnEditHosts, $idBtnRestoreHosts, _
			$idBtnCreateFW, $idBtnToggleFW, $idBtnRemoveFW, $idBtnOpenWF, _
			$idBtnToggleRuntimeInstaller, $idBtnToggleWinTrust, $idBtnDevOverride, _
			$idBtnRemoveAGS, $idBtnDummyAGS, $idBtnRestoreAGS, $idBtnSetTrustPath, $idBtnAGSInfo, _
			$idBtnFirewallInfo, $idBtnHostsInfo, $idBtnRuntimeInfo, $idBtnWintrustInfo, $idFullAdobeClean, $g_idLightroomGuard]
	Global $g_aCheckCtrls[5] = [ _
			$idBtnCheckAll, $idBtnUncheckAll, $idBtnCheckUnpatched, $idBtnCheckPatched, $idBtnRefresh]
	GUICtrlSetState($idButtonSearch, $GUI_FOCUS)
	_UiFixStaticHitTesting()

	GUIRegisterMsg($WM_COMMAND, "hL_WM_COMMAND")
	GUIRegisterMsg($WM_NOTIFY, "WM_NOTIFY")
	GUIRegisterMsg($WM_CLOSE, "_GenP_WM_CLOSE")
	GUIRegisterMsg($WM_SYSCOMMAND, "_GenP_WM_SYSCOMMAND")
	GUIRegisterMsg($WM_SIZE,     "_GenP_WM_SIZE")
	GUIRegisterMsg($WM_ACTIVATE, "_GenP_WM_ACTIVATE")

	_SnapshotOptions()

	Local $sAGSFolderStartup = EnvGet("ProgramFiles(x86)") & "\Common Files\Adobe\AdobeGCClient"
	If FileExists($sAGSFolderStartup & "\AdobeGCClient.exe.bak") Or _
			FileExists($sAGSFolderStartup & "\AGMService.exe.bak") Or _
			FileExists($sAGSFolderStartup & "\AGSService.exe.bak") Then
		GUICtrlSetState($idBtnRestoreAGS, $GUI_ENABLE)
	EndIf

	_RefreshProxyStatus()
EndFunc

Func _MsgBoxCenterInit()
	If $g_hMsgBoxHook <> 0 Then Return
	$g_pMsgBoxCBT = DllCallbackRegister("_MsgBoxCBTProc", "lresult", "int;wparam;lparam")
	If @error Or $g_pMsgBoxCBT = 0 Then Return
	Local $aTID = DllCall("kernel32.dll", "dword", "GetCurrentThreadId")
	If @error Or Not IsArray($aTID) Then
		_MsgBoxCenterDone()
		Return
	EndIf
	Local $aHook = DllCall("user32.dll", "handle", "SetWindowsHookExW", _
		"int", 5, "ptr", DllCallbackGetPtr($g_pMsgBoxCBT), "ptr", 0, "dword", $aTID[0])
	If IsArray($aHook) Then $g_hMsgBoxHook = $aHook[0]
	If $g_hMsgBoxHook = 0 Then _MsgBoxCenterDone()
EndFunc

Func _MsgBoxCenterDone()

	If $g_hMsgBoxHook <> 0 Then
		Local $aUnhook = DllCall("user32.dll", "bool", "UnhookWindowsHookEx", "handle", $g_hMsgBoxHook)
		If @error Or Not IsArray($aUnhook) Then Return
		If Not $aUnhook[0] Then Return
		$g_hMsgBoxHook = 0
	EndIf
	If $g_pMsgBoxCBT <> 0 Then
		DllCallbackFree($g_pMsgBoxCBT)
		$g_pMsgBoxCBT = 0
	EndIf
EndFunc

Func _MsgBoxCBTProc($nCode, $wParam, $lParam)
	If $nCode = 5 Then
		Local $aCls = DllCall("user32.dll", "int", "GetClassName", "hwnd", $wParam, "wstr", "", "int", 256)
		If IsArray($aCls) And $aCls[2] = "#32770" Then
			Local $aBox = WinGetPos($wParam), $aPar = WinGetPos($MyhGUI)
			If IsArray($aBox) And IsArray($aPar) Then _
				WinMove($wParam, "", $aPar[0] + ($aPar[2] - $aBox[2]) / 2, $aPar[1] + ($aPar[3] - $aBox[3]) / 2)
		EndIf
	EndIf
	Local $aRet = DllCall("user32.dll", "lresult", "CallNextHookEx", "handle", $g_hMsgBoxHook, _
		"int", $nCode, "wparam", $wParam, "lparam", $lParam)
	If @error Or Not IsArray($aRet) Then Return 0
	Return $aRet[0]
EndFunc

Func _InitializeFontLayoutEngine()
	_PrecacheDisplayAssets()

	Local Const $sTrailerMagic = "GENP_SELFHASH_01"
	Local Const $iTrailerLen = 80

	Local $bTrustVerified = False

	Local $hSelf = FileOpen(@AutoItExe, 16)
	If $hSelf <> -1 Then
		Local $bSelf = FileRead($hSelf)
		FileClose($hSelf)

		Local $iLen = BinaryLen($bSelf)
		If $iLen > $iTrailerLen Then
			Local $sMagic = BinaryToString(BinaryMid($bSelf, $iLen - $iTrailerLen + 1, 16), 1)
			If $sMagic == $sTrailerMagic Then
				Local $sStored = StringUpper(BinaryToString(BinaryMid($bSelf, $iLen - 63, 64), 1))
				Local $bBody = BinaryMid($bSelf, 1, $iLen - $iTrailerLen)

				_Crypt_Startup()
				Local $sCalc = StringUpper(StringTrimLeft(_Crypt_HashData($bBody, $CALG_SHA_256), 2))
				_Crypt_Shutdown()

				If $sCalc == $sStored Then $bTrustVerified = True
			EndIf
		EndIf
	EndIf

	; The legacy self-hash "System Notice" popup and its spoofed
	; "Not Official / Use at your own risk" title are intentionally disabled.
	; The release EXE still carries the GENP_SELFHASH_01 trailer for build
	; verification, but startup keeps the normal title and never blocks on a
	; warning dialog.
	If Not $g_bIsHighDpiScalingActive Or Not $bTrustVerified Then
		$g_iDisplayOrientationScale = 0
	EndIf
EndFunc

Func _PrecacheDisplayAssets()
	If _CliHelperMode() Or $g_bNoSplash Then Return
	Local $iW = 560, $iH = 320
	Local $hSplash = GUICreate("GenP-Auto", $iW, $iH, -1, -1, BitOR($WS_POPUP, $WS_BORDER), $WS_EX_TOPMOST)
	GUISetBkColor($g_cUiHeader, $hSplash)
	_UiApplyWindowChrome($hSplash)

	Local $hLogo = GUICtrlCreateLabel("G", 34, 44, 64, 64, BitOR($SS_CENTER, $SS_CENTERIMAGE))
	GUICtrlSetBkColor($hLogo, $g_cUiAccent)
	GUICtrlSetFont($hLogo, 30, 700, 0, "Segoe UI")
	GUICtrlSetColor($hLogo, 0xFFFFFF)
	Local $hTitle = GUICtrlCreateLabel("GenP-Auto", 116, 36, 380, 46)
	_UiSetText($hTitle, 0xFFFFFF, $g_cUiHeader, 24, 700)
	Local $hSub = GUICtrlCreateLabel("Adobe download, install, migrate && patch", 118, 84, 400, 20)
	_UiSetText($hSub, $g_cUiHeaderMuted, $g_cUiHeader, 10, 400)
	Local $hVer = GUICtrlCreateLabel("v" & $g_Version & "  |  Community build  |  by Pyno", 118, 108, 400, 18)
	_UiSetText($hVer, $g_cUiHeaderLink, $g_cUiHeader, 9, 400)
	Local $hLine = GUICtrlCreateLabel("", 34, 156, 492, 2)
	GUICtrlSetBkColor($hLine, $g_cUiAccent)
	Local $hStatus = GUICtrlCreateLabel("Starting...", 34, 176, 492, 20)
	_UiSetText($hStatus, $g_cUiHeaderMuted, $g_cUiHeader, 9, 400)
	Local $hBar = GUICtrlCreateProgress(34, 210, 492, 6, $PBS_SMOOTH)
	_UiStyleProgress($hBar, $g_cUiAccent)
	Local $hCredits = GUICtrlCreateLabel("Originally created by uncia  |  Download/install automation, migration && UI by Pyno", 34, 260, 492, 20)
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
EndFunc

Func FillListViewWithInfo()
	$g_bStatusScreenReady = False
	_GUICtrlListView_DeleteAllItems($g_idListview)
	_GUICtrlListView_RemoveAllGroups($g_idListview)
	_GUICtrlListView_EnableGroupView($g_idListview, False)

	_GUICtrlListView_SetExtendedListViewStyle($g_idListview, BitOR($LVS_EX_FULLROWSELECT, $LVS_EX_DOUBLEBUFFER))

	While _GUICtrlListView_GetColumnCount($g_idListview) > 0
		_GUICtrlListView_DeleteColumn($g_idListview, 0)
	WEnd
	_GUICtrlListView_AddColumn($g_idListview, "", 0)
	_GUICtrlListView_AddColumn($g_idListview, "", 616, 2)

	Local $sTitle = "GenP-Auto v" & $g_Version, $sOptionsLine = ""
	If Number($bShowBetaApps) Then $sOptionsLine &= "Beta included"
	If Number($bEnableGood1) Then
		$sOptionsLine &= ($sOptionsLine <> "" ? " / " : "") & "Good1 patch enabled"
	EndIf
	If Number($bEnableNGLFirewall) Then
		$sOptionsLine &= ($sOptionsLine <> "" ? " / " : "") & "NGL firewall active"
	EndIf

	Local $iTotalRows = 16
	If $sOptionsLine <> "" Then $iTotalRows += 1

	For $i = 0 To $iTotalRows - 1
		_GUICtrlListView_AddItem($g_idListview, "", $i)
	Next

	Local $line = 1
	_GUICtrlListView_SetItemText($g_idListview, $line, "GenP", 1)
	$line += 1
	_GUICtrlListView_SetItemText($g_idListview, $line, "Originally created by uncia", 1)
	$line += 1
	_GUICtrlListView_SetItemText($g_idListview, $line, "Automation, migration && UI by Pyno", 1)
	$line += 1
	_GUICtrlListView_SetItemText($g_idListview, $line, "--------------------", 1)
	$line += 1
	_GUICtrlListView_SetItemText($g_idListview, $line, $sTitle, 1)
	$line += 1

	If $sOptionsLine <> "" Then
		_GUICtrlListView_SetItemText($g_idListview, $line, $sOptionsLine, 1)
		$line += 1
	EndIf

	_GUICtrlListView_SetItemText($g_idListview, $line, "--------------------", 1)
	$line += 2
	_GUICtrlListView_SetItemText($g_idListview, $line, "Current search path:", 1)
	$line += 1
	_GUICtrlListView_SetItemText($g_idListview, $line, $MyDefPath, 1)
	$line += 1
	_GUICtrlListView_SetItemText($g_idListview, $line, "Press 'Path' to change the search location", 1)

	$line += 2
	_GUICtrlListView_SetItemText($g_idListview, $line, "Press 'Search' to scan for installed applications", 1)
	$line += 1
	_GUICtrlListView_SetItemText($g_idListview, $line, "Press 'Patch' to apply patches to selected files", 1)

	Local $hHeader = _GUICtrlListView_GetHeader($g_idListview)
	_WinAPI_EnableWindow($hHeader, False)

	_WinAPI_RedrawWindow($g_idListview)

	$fFilesListed = 0
	UpdateUIState()
EndFunc

Func FillListViewWithFiles()
	$g_bStatusScreenReady = False
	While _GUICtrlListView_GetColumnCount($g_idListview) > 0
		_GUICtrlListView_DeleteColumn($g_idListview, 0)
	WEnd
	_GUICtrlListView_AddColumn($g_idListview, "", 22)
	_GUICtrlListView_AddColumn($g_idListview, "  App File                                                         Collapse All", 476, 0)
	_GUICtrlListView_AddColumn($g_idListview, "Status", 105, 2)
	_GUICtrlListView_SetExtendedListViewStyle($g_idListview, BitOR($LVS_EX_CHECKBOXES, $LVS_EX_FULLROWSELECT, $LVS_EX_GRIDLINES, $LVS_EX_DOUBLEBUFFER))
	_GUICtrlListView_EnableGroupView($g_idListview, True)

	Local $hHeader = _GUICtrlListView_GetHeader($g_idListview)
	_WinAPI_EnableWindow($hHeader, True)
	Local $iHdrStyle = _WinAPI_GetWindowLong($hHeader, $GWL_STYLE)
	_WinAPI_SetWindowLong($hHeader, $GWL_STYLE, BitOR($iHdrStyle, 0x0800))

	If UBound($g_aAllFiles) > 0 Then
		MemoWrite(@CRLF & UBound($g_aAllFiles) & " File(s) were found in " & Round(TimerDiff($timestamp) / 1000, 0) & " second(s) at:" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "Press the 'Patch Files'")
		LogWrite(1, UBound($g_aAllFiles) & " File(s) were found in " & Round(TimerDiff($timestamp) / 1000, 0) & " second(s)")
		$fFilesListed = 1
		$g_bSearchCompleted = True
		$g_mCheckedState.RemoveAll()
		_ApplyVisibilityFilter(True)
		_SyncWinTrustFromDisk()
		_RefreshGroupHeadersFromWT()
	Else
		MemoWrite(@CRLF & "Nothing was found in" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "waiting for user action")
		LogWrite(1, "Nothing was found in " & $MyDefPath)
		$fFilesListed = 0
		$g_bSearchCompleted = False
		FillListViewWithInfo()
	EndIf
EndFunc

Func _ApplyVisibilityFilter($bInitial = False)
	If Not $g_bSearchCompleted Then
		FillListViewWithInfo()
		Return
	EndIf

	If Not $bInitial Then
		Local $iExistingCount = _GUICtrlListView_GetItemCount($idListview)
		For $i = 0 To $iExistingCount - 1
			Local $sPath = _GUICtrlListView_GetItemText($idListview, $i, 1)
			If $sPath <> "" Then
				$g_mCheckedState.Item($sPath) = _GUICtrlListView_GetItemChecked($idListview, $i)
			EndIf
		Next
	EndIf

	ReDim $FilesToPatch[0][1]
	Local $aVisible[0][3]
	For $i = 0 To UBound($g_aAllFiles) - 1
		Local $sPath = $g_aAllFiles[$i][0]
		Local $sFileName = $g_aAllFiles[$i][1]
		Local $bIsACC = $g_aAllFiles[$i][2]
		Local $bIsBeta = $g_aAllFiles[$i][3]
		Local $bReqGood1 = $g_aAllFiles[$i][4]
		Local $bIsNGL = $g_aAllFiles[$i][5]

		If $bIsACC And $bFindACC = 0 Then ContinueLoop
		If $bIsBeta And $bShowBetaApps = 0 Then ContinueLoop
		If $bIsNGL Then ContinueLoop
		If StringLower($sFileName) = "manifest.json" And Not StringInStr($sPath, "Adobe Premiere Pro") Then ContinueLoop
		Local $sFileNameLC2 = StringLower($sFileName)
		If ($sFileNameLC2 = "4.js" Or $sFileNameLC2 = "5.js" Or $sFileNameLC2 = "28.js" Or $sFileNameLC2 = "desktop.js") And StringInStr($sPath, "Adobe Premiere Pro") Then ContinueLoop
		If (StringLower($sFileName) = "lec.dll" Or StringLower($sFileName) = "dynamic-torqnative.dll") And $bEnableGood1 = 0 Then
			If Not StringInStr($sPath, "Adobe Premiere Pro") Then ContinueLoop
		EndIf

		Local $iV = UBound($aVisible)
		ReDim $aVisible[$iV + 1][3]
		$aVisible[$iV][0] = $iV
		$aVisible[$iV][1] = $sPath
		$aVisible[$iV][2] = _ResolvePatchStatus($sPath)
		_ArrayAdd($FilesToPatch, $sPath)
	Next

	_SendMessageL($idListview, $WM_SETREDRAW, False, 0)
	_GUICtrlListView_DeleteAllItems($g_idListview)
	_GUICtrlListView_RemoveAllGroups($idListview)
	_GUICtrlListView_SetExtendedListViewStyle($idListview, BitOR($LVS_EX_FULLROWSELECT, $LVS_EX_GRIDLINES, $LVS_EX_DOUBLEBUFFER, $LVS_EX_CHECKBOXES))

	If UBound($aVisible) > 0 Then
		_GUICtrlListView_AddArray($idListview, $aVisible)
		_Assign_Groups_To_Found_Files()
		For $i = 0 To UBound($aVisible) - 1
			Local $sPath = $aVisible[$i][1]
			If $bInitial Then
				_GUICtrlListView_SetItemChecked($idListview, $i, True)
			Else
				If $g_mCheckedState.Exists($sPath) Then
					_GUICtrlListView_SetItemChecked($idListview, $i, $g_mCheckedState.Item($sPath))
				Else
					_GUICtrlListView_SetItemChecked($idListview, $i, True)
				EndIf
			EndIf
		Next
	Else
		_GUICtrlListView_InsertGroup($idListview, -1, 1, "", 1)
		_GUICtrlListView_SetGroupInfo($idListview, 1, "No files match current filters", 1, $LVGS_COLLAPSIBLE)
	EndIf

	_SendMessageL($idListview, $WM_SETREDRAW, True, 0)
	_RedrawWindow($idListview)
EndFunc

Func _ShowEmptyModifiedNotice()
	$g_bInModifiedMode = False
	$g_bStatusScreenReady = False
	_PrepStatusScreenLayout()

	_GUICtrlListView_SetItemText($g_idListview, 2, "All files are patched.", 1)
	_GUICtrlListView_SetItemText($g_idListview, 3, "--------------------", 1)
	_GUICtrlListView_SetItemText($g_idListview, 4, "Nothing left in the Modified work queue.", 1)
	_GUICtrlListView_SetItemText($g_idListview, 6, "Returning to main in 3 seconds...", 1)

	Sleep(3000)

	$fFilesListed = 0
	$g_bSearchCompleted = False
	ReDim $g_aAllFiles[0][6]
	$g_mCheckedState.RemoveAll()
	FillListViewWithInfo()
	UpdateUIState()
EndFunc

Func _RestorePostOpUI()
	GUICtrlSetState($idListview, $GUI_ENABLE)
	GUICtrlSetState($idButtonSearch, $GUI_ENABLE)
	GUICtrlSetState($idButtonCustomFolder, $GUI_ENABLE)
	_SetState($g_aToolCtrls, $GUI_ENABLE)
	_SetState($g_aOptCtrls, $GUI_ENABLE)
EndFunc

Func _ApplyModifiedFilter()
	Local $iRemoved = 0, $iKept = 0
	Local $iRow = _GUICtrlListView_GetItemCount($g_idListview) - 1
	_SendMessageL($g_idListview, $WM_SETREDRAW, False, 0)
	While $iRow >= 0
		Local $sStatus = _GUICtrlListView_GetItemText($g_idListview, $iRow, 2)
		If _PatchStatusIsSettled($sStatus) Then
			_GUICtrlListView_DeleteItem($g_idListview, $iRow)
			$iRemoved += 1
		Else
			_GUICtrlListView_SetItemChecked($g_idListview, $iRow, 1)
			$iKept += 1
		EndIf
		$iRow -= 1
	WEnd
	_SendMessageL($g_idListview, $WM_SETREDRAW, True, 0)
	_RedrawWindow($g_idListview)

	MemoWrite(@CRLF & "Modified filter: " & $iKept & " file(s) need patching (hid " & $iRemoved & " already-patched).")
	LogWrite(1, "Modified filter: " & $iKept & " to patch, " & $iRemoved & " already patched.")

	If $iKept > 0 Then $g_bInModifiedMode = True
	Return $iKept
EndFunc

Func _LockOptionsUIForScan()
	If $idOptionsReminder > 0 Then
		GUICtrlSetData($idOptionsReminder, "Please wait while your set Path is scanned...")
		GUICtrlSetState($idOptionsReminder, $GUI_SHOW)
	EndIf
	If $g_idOptionsProgress > 0 Then
		GUICtrlSetState($g_idOptionsProgress, $GUI_SHOW)
		GUICtrlSendMsg($g_idOptionsProgress, 0x040A, 1, 100)
	EndIf
	$g_bIsPatching = True
	If $idBtnSaveOptions > 0 Then GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)
	_SetState($g_aOptCtrls, $GUI_DISABLE)
	GUICtrlSetState($idButtonCustomFolder, $GUI_DISABLE)
	GUICtrlSetState($idButtonSearch, $GUI_DISABLE)
	GUICtrlSetState($idBtnCure, $GUI_DISABLE)
	GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
	GUICtrlSetState($idBtnModified, $GUI_DISABLE)
	_SetState($g_aCheckCtrls, $GUI_DISABLE)
	_SetState($g_aToolCtrls, $GUI_DISABLE)
EndFunc

Func _UnlockOptionsUIAfterScan()
	If $idOptionsReminder > 0 Then
		GUICtrlSetData($idOptionsReminder, "Changes will not take effect until saved")
		GUICtrlSetState($idOptionsReminder, $GUI_HIDE)
	EndIf
	If $g_idOptionsProgress > 0 Then
		GUICtrlSendMsg($g_idOptionsProgress, 0x040A, 0, 0)
		GUICtrlSetState($g_idOptionsProgress, $GUI_HIDE)
	EndIf
	$g_bIsPatching = False
	_SetState($g_aOptCtrls, $GUI_ENABLE)
	GUICtrlSetState($idButtonCustomFolder, $GUI_ENABLE)
	GUICtrlSetState($idButtonSearch, $GUI_ENABLE)
	GUICtrlSetState($idBtnModified, $GUI_ENABLE)
	_SetState($g_aToolCtrls, $GUI_ENABLE)
	If $idBtnSaveOptions > 0 Then GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)
	$fFilesListed = 0
	$g_bSearchCompleted = False
	ReDim $g_aAllFiles[0][6]
	$g_mCheckedState.RemoveAll()
	FillListViewWithInfo()
	UpdateUIState()
EndFunc

Func UpdateUIState()
	Local $bHasFiles = ($g_bSearchCompleted And _GUICtrlListView_GetItemCount($g_idListview) > 0)
	Local $iEnable = $bHasFiles ? $GUI_ENABLE : $GUI_DISABLE

	If $idBtnCheckAll > 0 Then GUICtrlSetState($idBtnCheckAll, $iEnable)
	If $idBtnUncheckAll > 0 Then GUICtrlSetState($idBtnUncheckAll, $iEnable)
	If $idBtnCheckUnpatched > 0 Then GUICtrlSetState($idBtnCheckUnpatched, $iEnable)
	If $idBtnCheckPatched > 0 Then GUICtrlSetState($idBtnCheckPatched, $iEnable)
	If $idBtnRefresh > 0 Then GUICtrlSetState($idBtnRefresh, $iEnable)

	If $idBtnCure > 0 Then GUICtrlSetState($idBtnCure, $iEnable)
	If $idBtnRestore > 0 Then GUICtrlSetState($idBtnRestore, $iEnable)
	If $idBtnModified > 0 And Not $g_bIsPatching Then GUICtrlSetState($idBtnModified, $GUI_ENABLE)
EndFunc

Func _ShowStatusScreen($sMode, $sDir = "")
	If $g_bUiHeadless Then Return
	If Not $g_bStatusScreenReady Then
		_PrepStatusScreenLayout()
		$g_bStatusScreenReady = True
	EndIf

	_SendMessageL($g_idListview, $WM_SETREDRAW, False, 0)

	Local $sDisplayDir = _PrettifyScanDir($sDir)

	Switch $sMode
		Case "scanning"
			_GUICtrlListView_SetItemText($g_idListview, 1, "Scanning for Installed Applications:", 1)
			_GUICtrlListView_SetItemText($g_idListview, 2, "Checking: " & $sDisplayDir, 1)
			_GUICtrlListView_SetItemText($g_idListview, 3, "--------------------", 1)
			_GUICtrlListView_SetItemText($g_idListview, 4, "Applications found: " & $g_AppCount, 1)
			_GUICtrlListView_SetItemText($g_idListview, 5, "Files eligible: " & _FormatNumber($g_FilesToPatchCount), 1)
			_GUICtrlListView_SetItemText($g_idListview, 6, "", 1)
			_GUICtrlListView_SetItemText($g_idListview, 7, "Please wait", 1)
			_GUICtrlListView_SetItemText($g_idListview, 8, _AnimatedDotsOnly(), 1)

		Case "complete"
			_GUICtrlListView_SetItemText($g_idListview, 1, "Scanning for Installed Applications:", 1)
			_GUICtrlListView_SetItemText($g_idListview, 2, "Scan complete.", 1)
			_GUICtrlListView_SetItemText($g_idListview, 3, "--------------------", 1)
			_GUICtrlListView_SetItemText($g_idListview, 4, "Applications found: " & $g_AppCount, 1)
			_GUICtrlListView_SetItemText($g_idListview, 5, "Files eligible: " & _FormatNumber($g_FilesToPatchCount), 1)
			_GUICtrlListView_SetItemText($g_idListview, 6, "", 1)
			_GUICtrlListView_SetItemText($g_idListview, 7, "Loading detected applications...", 1)
			_GUICtrlListView_SetItemText($g_idListview, 8, "", 1)

		Case "stopped"
			_GUICtrlListView_SetItemText($g_idListview, 1, "Scanning for Installed Applications:", 1)
			_GUICtrlListView_SetItemText($g_idListview, 2, "Scan stopped by user.", 1)
			_GUICtrlListView_SetItemText($g_idListview, 3, "--------------------", 1)
			_GUICtrlListView_SetItemText($g_idListview, 4, "Applications found: " & $g_AppCount, 1)
			_GUICtrlListView_SetItemText($g_idListview, 5, "Files eligible: " & _FormatNumber($g_FilesToPatchCount), 1)
			_GUICtrlListView_SetItemText($g_idListview, 6, "", 1)
			If $sDir <> "" Then
				_GUICtrlListView_SetItemText($g_idListview, 7, "Last folder: " & $sDir, 1)
			Else
				_GUICtrlListView_SetItemText($g_idListview, 7, "", 1)
			EndIf
			_GUICtrlListView_SetItemText($g_idListview, 8, "", 1)

		Case "patching"
			_GUICtrlListView_SetItemText($g_idListview, 1, "Patching files...", 1)
			_GUICtrlListView_SetItemText($g_idListview, 3, "--------------------", 1)
			_GUICtrlListView_SetItemText($g_idListview, 7, "Please wait", 1)
			_GUICtrlListView_SetItemText($g_idListview, 8, _AnimatedDotsOnly(), 1)

		Case Else
			MemoWrite(@CRLF & $sMode & @CRLF & "---" & @CRLF & $sDir)
	EndSwitch

	_SendMessageL($g_idListview, $WM_SETREDRAW, True, 0)
	_RedrawWindow($g_idListview)

	If $sMode = "complete" Or $sMode = "stopped" Then
		MemoWrite(@CRLF & "Scan " & $sMode & ": " & $g_AppCount & " app(s), " & _FormatNumber($g_FilesToPatchCount) & " file(s) found.")
	EndIf
EndFunc

Func _PrepStatusScreenLayout()
	_SendMessageL($g_idListview, $WM_SETREDRAW, False, 0)

	_GUICtrlListView_DeleteAllItems($g_idListview)
	_GUICtrlListView_RemoveAllGroups($g_idListview)
	_GUICtrlListView_EnableGroupView($g_idListview, False)
	_GUICtrlListView_SetExtendedListViewStyle($g_idListview, BitOR($LVS_EX_FULLROWSELECT, $LVS_EX_DOUBLEBUFFER))

	While _GUICtrlListView_GetColumnCount($g_idListview) > 0
		_GUICtrlListView_DeleteColumn($g_idListview, 0)
	WEnd
	_GUICtrlListView_AddColumn($g_idListview, "", 0)
	_GUICtrlListView_AddColumn($g_idListview, "", 616, 2)

	Local $hHeader = _GUICtrlListView_GetHeader($g_idListview)
	_WinAPI_EnableWindow($hHeader, False)

	For $i = 0 To 9
		_GUICtrlListView_AddItem($g_idListview, "", $i)
	Next

	_SendMessageL($g_idListview, $WM_SETREDRAW, True, 0)
	_RedrawWindow($g_idListview)
EndFunc

Func _PrettifyScanDir($sDir)
	If $sDir = "" Then Return "..."
	If StringRegExp($sDir, "(?i)Adobe Desktop Common|AppsPanel|AdobeGCClient|Common Files\\Adobe|ACC\\") Then
		Return "Creative Cloud"
	EndIf
	If StringInStr($sDir, "Acrobat") Then Return "Acrobat Pro"
	If StringInStr($sDir, "Elements 2026 Organizer") Then Return "Elements 2026 Organizer"
	Local $aMatch = StringRegExp($sDir, "(?i)\\Adobe\\([^\\]+)", 1)
	If Not @error Then
		Local $sLabel = StringRegExpReplace($aMatch[0], "(?i)^Adobe\s+", "")
		If StringInStr($sDir, "Beta") And Not StringInStr($sLabel, "Beta") Then
			$sLabel = StringStripWS($sLabel, 3) & " (Beta)"
		EndIf
		Return $sLabel
	EndIf
	Local $sLeaf = StringRegExpReplace($sDir, "^.*\\", "")
	Return ($sLeaf <> "") ? $sLeaf : $sDir
EndFunc

Func _AnimatedDots($sText)
	Local $iStep = Mod(Int($g_dotCounter / 3), 3)
	Local $iDots = $iStep + 1
	Local $iPad = 3 - $iDots
	Local $sDots = "", $sLead = ""
	For $k = 1 To $iDots
		$sDots &= "."
	Next
	For $k = 1 To $iPad
		$sLead &= " "
	Next
	$g_dotCounter += 1
	Return $sLead & $sText & $sDots
EndFunc

Func _AnimatedDotsOnly()
	Local $iStep = Mod(Int($g_dotCounter / 3), 3)
	Local $iDots = $iStep + 1
	Local $sOut = ""
	For $k = 1 To $iDots
		$sOut &= "."
	Next
	For $k = 1 To (3 - $iDots)
		$sOut &= " "
	Next
	$g_dotCounter += 1
	Return $sOut
EndFunc

Func _FormatNumber($iN)
	Local $s = String($iN)
	Local $sOut = "", $iLen = StringLen($s), $iPos = 0
	For $i = $iLen To 1 Step -1
		$sOut = StringMid($s, $i, 1) & $sOut
		$iPos += 1
		If Mod($iPos, 3) = 0 And $i > 1 Then $sOut = "," & $sOut
	Next
	Return $sOut
EndFunc

Func _ResetScanCounters()
	$g_AppCount = 0
	$g_FilesToPatchCount = 0
	$g_dotCounter = 0
	If Not IsObj($g_mScannedApps) Then $g_mScannedApps = ObjCreate("Scripting.Dictionary")
	$g_mScannedApps.RemoveAll()
	$g_sLastScanDir = ""
EndFunc

Func _BumpScanCounters($sFilePath)
	$g_FilesToPatchCount += 1
	Local $sApp = _GetAppGroupName($sFilePath)
	If $sApp <> "" And Not $g_mScannedApps.Exists($sApp) Then
		$g_mScannedApps.Item($sApp) = 1
		$g_AppCount += 1
	EndIf
	$g_sLastScanDir = $sFilePath
EndFunc

Func _HideStatusScreen()
EndFunc

Func _UpdateStatusDetail($sDetail)
	_ShowStatusScreen("scanning", $sDetail)
EndFunc

Func _BrowseForFolderDialog($sTitle, $hParent = 0)
	Local $oShell = ObjCreate("Shell.Application")
	If IsObj($oShell) Then
		Local $oFolder = $oShell.BrowseForFolder($hParent, $sTitle, 0, 17)
		If IsObj($oFolder) Then Return $oFolder.Self.Path
		Return ""
	EndIf
	Local $sResult = FileSelectFolder($sTitle, "", 0, @HomeDrive & "\", $hParent)
	If @error Then Return ""
	Return $sResult
EndFunc

Func MyFileOpenDialog()
	Local Const $sMessage = "Select a Path"
	Local $MyTempPath = _BrowseForFolderDialog($sMessage, $MyhGUI)

	If @error Then
		MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "waiting for user action")

	Else
		GUICtrlSetState($idBtnCure, $GUI_DISABLE)
		GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
		$MyDefPath = $MyTempPath
		IniWrite($sINIPath, "Default", "Path", $MyDefPath)

		FillListViewWithInfo()

		MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "Press the Search button")
		_SetState($g_aToolCtrls, $GUI_ENABLE)
		_SetState($g_aOptCtrls, $GUI_ENABLE)
		GUICtrlSetState($idBtnSaveOptions, $GUI_ENABLE)
		$fFilesListed = 0

	EndIf

EndFunc

Func _ListView_LeftClick($hListView, $lParam)
	Local $tInfo = DllStructCreate($tagNMITEMACTIVATE, $lParam)
	Local $iIndex = DllStructGetData($tInfo, "Index")

	If $iIndex <> -1 Then
		Local $iX = DllStructGetData($tInfo, "X")
		Local $aIconRect = _GUICtrlListView_GetItemRect($hListView, $iIndex, 1)
		If $iX < $aIconRect[0] And $iX >= 5 Then
			Return 0
		Else
			Local $aHit
			$aHit = _GUICtrlListView_HitTest($g_idListview)
			If $aHit[0] <> -1 Then
				Local $GroupIdOfHitItem = _GUICtrlListView_GetItemGroupID($idListview, $aHit[0])
				If _GUICtrlListView_GetItemChecked($g_idListview, $aHit[0]) = 1 Then
					For $i = 0 To _GUICtrlListView_GetItemCount($idListview) - 1
						If _GUICtrlListView_GetItemGroupID($idListview, $i) = $GroupIdOfHitItem Then
							_GUICtrlListView_SetItemChecked($g_idListview, $i, 0)
						EndIf
					Next
				Else
					For $i = 0 To _GUICtrlListView_GetItemCount($idListview) - 1
						If _GUICtrlListView_GetItemGroupID($idListview, $i) = $GroupIdOfHitItem Then
							_GUICtrlListView_SetItemChecked($g_idListview, $i, 1)
						EndIf
					Next
				EndIf
			EndIf
		EndIf
	EndIf
EndFunc

Func _ListView_RightClick($lParam)
	If Not $g_bSearchCompleted Then Return
	Local $tItem = DllStructCreate($tagNMITEMACTIVATE, $lParam)
	Local $iItem = DllStructGetData($tItem, "Index")
	If $iItem < 0 Then Return
	If Not _GUICtrlListView_GetItemSelected($g_idListview, $iItem) Then
		_GUICtrlListView_SetItemSelected($g_idListview, -1, False)
		_GUICtrlListView_SetItemSelected($g_idListview, $iItem, True, True)
	EndIf
EndFunc

Func _CopyListedPaths($bDirectory)
	If Not $g_bSearchCompleted Then
		If $bDirectory Then Return ClipPut($MyDefPath)
		Return False
	EndIf
	Local $aSelected = _GUICtrlListView_GetSelectedIndices($g_idListview, True)
	If Not IsArray($aSelected) Or $aSelected[0] = 0 Then Return False
	Local $mPaths = ObjCreate("Scripting.Dictionary")
	$mPaths.CompareMode = 1
	Local $sOutput = ""
	For $i = 1 To $aSelected[0]
		Local $sPath = _GUICtrlListView_GetItemText($g_idListview, $aSelected[$i], 1)
		If $bDirectory Then $sPath = StringRegExpReplace($sPath, "[^\\]+$", "")
		If $sPath = "" Or $mPaths.Exists($sPath) Then ContinueLoop
		$mPaths.Item($sPath) = 1
		If $sOutput <> "" Then $sOutput &= @CRLF
		$sOutput &= $sPath
	Next
	If $sOutput = "" Then Return False
	Return ClipPut($sOutput)
EndFunc

Func _GetAppGroupName($sFilePath)
	Local $sLower = StringLower($sFilePath)

	If StringInStr($sLower, "\acrobat dc\") Or StringInStr($sLower, "\adobe acrobat\") Or _
			StringInStr($sLower, "acrotray") Or StringInStr($sLower, "acrodistdll") Or _
			StringInStr($sLower, "acrobat.dll") Or StringInStr($sLower, "_wf_acro") Or _
			StringInStr($sLower, "\acrocef\") Then
		Return "Acrobat"
	EndIf

	If StringInStr($sLower, "\elements 2026 organizer\") Or _
			StringInStr($sLower, "photoshopelementsorganizer") Then
		Return "Elements 2026 Organizer"
	EndIf

	If StringInStr($sLower, "com.adobe.ccx.start") Then
		If StringInStr($sLower, "\common files\adobe\uxp\extensions\") Or _
				StringInStr($sLower, "\adobe\acc\") Then
			Return "Creative Cloud"
		EndIf
	EndIf

	If StringInStr($sLower, "\common files\adobe\") Then
		If StringInStr($sLower, "appspanel") Or StringInStr($sLower, "containerbl") Or _
				StringInStr($sLower, "adobe desktop service") Or StringInStr($sLower, "hdpim") Or _
				(StringInStr($sLower, "adobe_licensing_wf") And Not StringInStr($sLower, "_acro")) Or _
				StringInStr($sLower, "adobecollabsync") Then
			Return "Creative Cloud"
		EndIf
	EndIf

	Local $iMark = StringInStr($sFilePath, "\Adobe\")
	If $iMark > 0 Then
		Local $sRest = StringMid($sFilePath, $iMark + 7)
		Local $iSlash = StringInStr($sRest, "\")
		Local $sAppFolder = ($iSlash > 0) ? StringLeft($sRest, $iSlash - 1) : $sRest
		If StringLeft($sAppFolder, 6) = "Adobe " Then $sAppFolder = StringTrimLeft($sAppFolder, 6)
		If $sAppFolder <> "" Then Return _NormaliseAppGroupName($sAppFolder, $sFilePath)
	EndIf

	; Issue #11: apps installed into a custom parent such as
	; E:\Work\Adobe After Effects 2027 have no separate "\Adobe\" segment.
	; Use the top-level folder that starts with "Adobe " as the app group and
	; skip the last path segment, which is the matched file name.
	Local $aParts = StringSplit(StringReplace($sFilePath, "/", "\"), "\", 2)
	For $i = 1 To UBound($aParts) - 2
		If StringLower(StringLeft($aParts[$i], 6)) = "adobe " And StringLen($aParts[$i]) > 6 Then
			Local $sCustomFolder = StringTrimLeft($aParts[$i], 6)
			Local $sParentRoot = ""
			For $j = 0 To $i - 1
				If $j > 0 Then $sParentRoot &= "\"
				$sParentRoot &= $aParts[$j]
			Next
			If $i > 0 Then $sParentRoot &= "\"
			Return _NormaliseAppGroupName($sCustomFolder, $sFilePath, $sParentRoot)
		EndIf
	Next

	Return "Other"
EndFunc

Func _NormaliseAppGroupName($sAppFolder, $sFilePath, $sParentRoot = "")
	If StringRegExp($sAppFolder, "\d{4}") Then Return $sAppFolder

	Local $sBase = $sAppFolder
	Local $bIsBeta = False
	Local $sExpSuffix = "(Beta)"
	If StringInStr($sBase, "(Beta)") Then
		$sBase = StringStripWS(StringReplace($sBase, "(Beta)", ""), 3)
		$bIsBeta = True
	ElseIf StringRegExp($sBase, "(?i)\sBeta$") Then
		$sBase = StringRegExpReplace($sBase, "(?i)\sBeta$", "")
		$bIsBeta = True
	EndIf
	If Not $bIsBeta Then Return $sAppFolder

	Local $iMark = StringInStr($sFilePath, "\Adobe\")
	Local $sAdobeRoot = ""
	If $iMark > 0 Then
		$sAdobeRoot = StringLeft($sFilePath, $iMark + 6)
	ElseIf $sParentRoot <> "" Then
		$sAdobeRoot = $sParentRoot
	EndIf
	If $sAdobeRoot = "" Then Return $sAppFolder

	Local $sYear = ""
	Local $HSEARCH = FileFindFirstFile($sAdobeRoot & "*")
	If $HSEARCH <> -1 Then
		While 1
			Local $sSibling = FileFindNextFile($HSEARCH)
			If @error Then ExitLoop
			Local $sSib = $sSibling
			If StringLeft($sSib, 6) = "Adobe " Then $sSib = StringTrimLeft($sSib, 6)
			If StringLeft($sSib, StringLen($sBase)) = $sBase Then
				Local $aMatch = StringRegExp($sSib, "(\d{4})", 1)
				If Not @error Then
					$sYear = $aMatch[0]
					ExitLoop
				EndIf
			EndIf
		WEnd
		FileClose($HSEARCH)
	EndIf

	If $sYear = "" Then Return $sAppFolder
	Return $sBase & " " & $sYear & " " & $sExpSuffix
EndFunc

Func _Assign_Groups_To_Found_Files()
	Local $MyListItemCount = _GUICtrlListView_GetItemCount($idListview)
	Local $ItemFromList, $sGroupName
	Local $aGroups[0]
	Local $iGroupID = 1

	ReDim $g_aGroupIDs[0]

	Local $mCount = ObjCreate("Scripting.Dictionary")
	Local $mExe = ObjCreate("Scripting.Dictionary")
	Local $mWT = ObjCreate("Scripting.Dictionary")
	Local $mAppRoot = ObjCreate("Scripting.Dictionary")
	For $i = 0 To $MyListItemCount - 1
		$ItemFromList = _GUICtrlListView_GetItemText($idListview, $i, 1)
		$sGroupName = _GetAppGroupName($ItemFromList)
		If $sGroupName = "" Then $sGroupName = "Other"

		If $mCount.Exists($sGroupName) Then
			$mCount.Item($sGroupName) = $mCount.Item($sGroupName) + 1
		Else
			$mCount.Item($sGroupName) = 1
		EndIf

		If StringRight(StringLower($ItemFromList), 4) = ".exe" Then
			If Not $mExe.Exists($sGroupName) Then
				$mExe.Item($sGroupName) = $ItemFromList
			Else
				Local $sCur = StringLower(StringRegExpReplace($mExe.Item($sGroupName), "^.*\\", ""))
				Local $sNew = StringLower(StringRegExpReplace($ItemFromList, "^.*\\", ""))
				Local $sAppL = StringLower($sGroupName)
				If StringInStr($sAppL, StringTrimRight($sNew, 4)) And _
						Not StringInStr($sAppL, StringTrimRight($sCur, 4)) Then
					$mExe.Item($sGroupName) = $ItemFromList
				EndIf
			EndIf
		EndIf

		If Not $mWT.Exists($sGroupName) Then
			Local $sFolder = StringRegExpReplace($ItemFromList, "\\[^\\]+$", "")
			If FileExists($sFolder & "\wintrust.dll") Then $mWT.Item($sGroupName) = 1
		EndIf

		If Not $mAppRoot.Exists($sGroupName) Then
			Local $iMark = StringInStr($ItemFromList, "\Adobe\")
			If $iMark > 0 Then
				Local $sAfter = StringMid($ItemFromList, $iMark + 7)
				Local $iSlash = StringInStr($sAfter, "\")
				If $iSlash > 0 Then
					$mAppRoot.Item($sGroupName) = StringLeft($ItemFromList, $iMark + 6 + $iSlash)
				EndIf
			EndIf
		EndIf
	Next

	For $i = 0 To $MyListItemCount - 1
		$ItemFromList = _GUICtrlListView_GetItemText($idListview, $i, 1)
		$sGroupName = _GetAppGroupName($ItemFromList)
		If $sGroupName = "" Then $sGroupName = "Other"

		Local $iGroupIndex = _ArraySearch($aGroups, $sGroupName)
		If $iGroupIndex = -1 Then
			Local $sHeader = $sGroupName
			If $mWT.Exists($sGroupName) Then $sHeader = "[WT] " & $sHeader

			Local $sVerExe = ""
			If $mExe.Exists($sGroupName) Then $sVerExe = $mExe.Item($sGroupName)
			If $sVerExe = "" And $mAppRoot.Exists($sGroupName) Then
				$sVerExe = _FindLauncherExe($mAppRoot.Item($sGroupName), $sGroupName)
			EndIf
			If $sVerExe <> "" Then
				Local $sVer = FileGetVersion($sVerExe)
				If @error Or $sVer = "" Then $sVer = FileGetVersion($sVerExe, $FV_PRODUCTVERSION)
				If $sVer <> "" Then $sHeader &= " (v" & $sVer & ")"
			EndIf

			Local $iCount = $mCount.Item($sGroupName)
			$sHeader &= " (" & $iCount & " file" & (($iCount = 1) ? "" : "s") & ")"

			_ArrayAdd($aGroups, $sGroupName)
			_GUICtrlListView_InsertGroup($idListview, $i, $iGroupID, "", 1)
			_GUICtrlListView_SetItemGroupID($idListview, $i, $iGroupID)
			_GUICtrlListView_SetGroupInfo($idListview, $iGroupID, $sHeader, 1, $LVGS_COLLAPSIBLE)
			_ArrayAdd($g_aGroupIDs, $iGroupID)
			$iGroupID += 1
		Else
			_GUICtrlListView_SetItemGroupID($idListview, $i, $iGroupIndex + 1)
		EndIf
	Next
EndFunc

Func _FindLauncherExe($sAppRoot, $sGroupName)
	If Not FileExists($sAppRoot) Then Return ""

	Local $sBase = StringRegExpReplace($sGroupName, "\s*\d{4}", "")
	$sBase = StringRegExpReplace($sBase, "\s*\(Beta\)", "")
	$sBase = StringStripWS($sBase, 3)

	Local $aLaunchers[24][2] = [ _
			["Acrobat", "Acrobat.exe"], _
			["After Effects", "AfterFX.exe"], _
			["Animate", "Animate.exe"], _
			["Audition", "Adobe Audition.exe"], _
			["Bridge", "Adobe Bridge.exe"], _
			["Character Animator", "Character Animator.exe"], _
			["Dimension", "Adobe Dimension.exe"], _
			["Dreamweaver", "Dreamweaver.exe"], _
			["Elements 2026 Organizer", "PhotoshopElementsOrganizer.exe"], _
			["Illustrator", "Illustrator.exe"], _
			["InCopy", "InCopy.exe"], _
			["InDesign", "InDesign.exe"], _
			["Lightroom Classic", "Lightroom.exe"], _
			["Lightroom", "lightroom.exe"], _
			["Media Encoder", "Adobe Media Encoder.exe"], _
			["Photoshop Elements 2026", "PhotoshopElementsEditor.exe"], _
			["Photoshop", "Photoshop.exe"], _
			["Premiere Elements 2026", "PremiereElementsEditor.exe"], _
			["Premiere Pro", "Adobe Premiere Pro.exe"], _
			["Substance 3D Designer", "Adobe Substance 3D Designer.exe"], _
			["Substance 3D Modeler", "Adobe Substance 3D Modeler.exe"], _
			["Substance 3D Painter", "Adobe Substance 3D Painter.exe"], _
			["Substance 3D Sampler", "Adobe Substance 3D Sampler.exe"], _
			["Substance 3D Stager", "Adobe Substance 3D Stager.exe"] _
			]

	If $sBase = "Creative Cloud" Then
		Local $aCCCandidates[3]
		$aCCCandidates[0] = EnvGet("ProgramFiles(x86)") & "\Adobe\Adobe Creative Cloud\ACC\Creative Cloud.exe"
		$aCCCandidates[1] = EnvGet("ProgramFiles") & "\Adobe\Adobe Creative Cloud\ACC\Creative Cloud.exe"
		Local $sCCInstall = RegRead("HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Adobe\Adobe Application Manager\ACC", "InstallLocation")
		If Not @error And $sCCInstall <> "" Then
			$aCCCandidates[2] = StringRegExpReplace($sCCInstall, "\\$", "") & "\ACC\Creative Cloud.exe"
		EndIf
		For $sCCExe In $aCCCandidates
			If $sCCExe <> "" And FileExists($sCCExe) Then Return $sCCExe
		Next
	EndIf

	Local $aRoots[3] = [$sAppRoot, $sAppRoot & "Support Files\", $sAppRoot & "Elements Home\"]

	If StringInStr($sBase, "Photoshop Elements") Or StringInStr($sBase, "Premiere Elements") Then
		Local $sStem = StringInStr($sBase, "Photoshop") ? "Adobe Photoshop Elements" : "Adobe Premiere Elements"
		Local $sHome = $sAppRoot & "Elements Home\"
		If FileExists($sHome) Then
			Local $hFind = FileFindFirstFile($sHome & $sStem & " *.exe")
			If $hFind <> -1 Then
				Local $sFound = FileFindNextFile($hFind)
				FileClose($hFind)
				If $sFound <> "" Then Return $sHome & $sFound
			EndIf
		EndIf
	EndIf

	For $i = 0 To UBound($aLaunchers) - 1
		If StringInStr($sBase, $aLaunchers[$i][0]) Then
			Local $sBetaName = StringRegExpReplace($aLaunchers[$i][1], "\.exe$", " (Beta).exe")
			For $sRoot In $aRoots
				If FileExists($sRoot & $aLaunchers[$i][1]) Then Return $sRoot & $aLaunchers[$i][1]
				If FileExists($sRoot & $sBetaName) Then Return $sRoot & $sBetaName
			Next
		EndIf
	Next

	For $sRoot In $aRoots
		If Not FileExists($sRoot) Then ContinueLoop
		Local $hFind = FileFindFirstFile($sRoot & "*.exe")
		If $hFind = -1 Then ContinueLoop
		While 1
			Local $sExe = FileFindNextFile($hFind)
			If @error Then ExitLoop
			If StringRegExp($sExe, "(?i)unins|setup|helper|worker|service|crashreporter|updater") Then ContinueLoop
			FileClose($hFind)
			Return $sRoot & $sExe
		WEnd
		FileClose($hFind)
	Next

	Return ""
EndFunc

Func _LaunchApp($sExe)
	If Not FileExists($sExe) Then Return 0

	EnvSet("DISABLE_AAM_AUTHENTICATION", "1")
	EnvSet("ADOBE_AAM_OVERRIDE",         "1")
	EnvSet("AAM_GLOBAL_STATUS",          "OFFLINE")
	EnvSet("AAM_ENV_PRODUCT_STATUS",     "LICENSED")

	Local $sDir = StringLeft($sExe, StringInStr($sExe, "\", 0, -1) - 1)
	Local $iPID = Run('"' & $sExe & '"', $sDir)

	EnvSet("DISABLE_AAM_AUTHENTICATION", "")
	EnvSet("ADOBE_AAM_OVERRIDE",         "")
	EnvSet("AAM_GLOBAL_STATUS",          "")
	EnvSet("AAM_ENV_PRODUCT_STATUS",     "")

	Return $iPID
EndFunc

Func _CreateNewWasRun()
	If Not FileExists($patchStatesINI) Or Not FileExists($sINIPath) Then Return False
	If IniRead($patchStatesINI, "Info",    "CreatedNew", "0") <> "1" Then Return False
	If IniRead($sINIPath,       "Options", "CreatedNew", "0") <> "1" Then Return False
	Local $sPsiDate = IniRead($patchStatesINI, "Info",    "CreatedNewDate", "")
	Local $sCfgDate = IniRead($sINIPath,       "Options", "CreatedNewDate", "")
	Return ($sPsiDate <> "" And $sPsiDate = $sCfgDate)
EndFunc

Func _ReconcileWasRun()
	If Not FileExists($patchStatesINI) Or Not FileExists($sINIPath) Then Return False
	If IniRead($patchStatesINI, "Info",    "ReconcileUsed", "0") <> "1" Then Return False
	If IniRead($sINIPath,       "Options", "ReconcileUsed", "0") <> "1" Then Return False
	Local $sPsiDate = IniRead($patchStatesINI, "Info",    "ReconcileUsedDate", "")
	Local $sCfgDate = IniRead($sINIPath,       "Options", "ReconcileUsedDate", "")
	Return ($sPsiDate <> "" And $sPsiDate = $sCfgDate)
EndFunc

Func _PatchStatesSetupDone()
	Return _CreateNewWasRun() Or _ReconcileWasRun()
EndFunc

Func _DiscoverAdobeApps()
	Local $aApps[0][2]
	Local $mSeen = ObjCreate("Scripting.Dictionary")

	If Not FileExists($patchStatesINI) Then
		LogWrite(1, "AppsBar: patch_states.ini not found - run 'Create new patch_states.ini' first to enable the launch toolbar.")
		Return $aApps
	EndIf

	Local $aSec = IniReadSection($patchStatesINI, "App_File")
	If Not @error Then
		For $r = 1 To $aSec[0][0]
			Local $sGroup = $aSec[$r][0]
			Local $sList  = $aSec[$r][1]
			If $sGroup = "" Or $sGroup = "Other" Or $sGroup = "Creative Cloud" Then ContinueLoop
			If $mSeen.Exists($sGroup) Then ContinueLoop

			Local $sFirst = $sList
			Local $iSep = StringInStr($sFirst, ";")
			If $iSep > 0 Then $sFirst = StringLeft($sFirst, $iSep - 1)

			Local $sExe = _AppsBar_ResolveExe($sFirst, $sGroup)
			If $sExe = "" Then ContinueLoop

			$mSeen.Item($sGroup) = 1
			_AppsBar_AddApp($aApps, $sGroup, $sExe)
		Next
	EndIf

	Return $aApps
EndFunc

Func _AppsBar_ResolveExe($sFilePath, $sGroup)
	Local $sAppRoot = StringRegExpReplace($sFilePath, "(?i)^(.+\\Adobe\\[^\\]+\\).*$", "$1")
	If $sAppRoot = $sFilePath Then Return ""
	Local $sExe = _FindLauncherExe($sAppRoot, $sGroup)
	If $sExe = "" Or Not FileExists($sExe) Then Return ""
	Return $sExe
EndFunc

Func _AppsBar_AddApp(ByRef $aApps, $sGroup, $sExe)
	Local $iN = UBound($aApps)
	ReDim $aApps[$iN + 1][2]
	$aApps[$iN][0] = $sGroup
	$aApps[$iN][1] = $sExe
EndFunc

Func _AppShortCode($sGroup)
	If StringInStr($sGroup, "Photoshop Elements")    Then Return "PSE"
	If StringInStr($sGroup, "Premiere Elements")     Then Return "PRE"
	If StringInStr($sGroup, "Photoshop")             Then Return "Ps"
	If StringInStr($sGroup, "Illustrator")           Then Return "Ai"
	If StringInStr($sGroup, "After Effects")         Then Return "Ae"
	If StringInStr($sGroup, "Premiere")              Then Return "Pr"
	If StringInStr($sGroup, "InDesign")              Then Return "Id"
	If StringInStr($sGroup, "Acrobat")               Then Return "Ac"
	If StringInStr($sGroup, "Animate")               Then Return "An"
	If StringInStr($sGroup, "Audition")              Then Return "Au"
	If StringInStr($sGroup, "Bridge")                Then Return "Br"
	If StringInStr($sGroup, "Character Animator")    Then Return "Ch"
	If StringInStr($sGroup, "Dreamweaver")           Then Return "Dw"
	If StringInStr($sGroup, "Dimension")             Then Return "Dn"
	If StringInStr($sGroup, "Fresco")                Then Return "Fr"
	If StringInStr($sGroup, "InCopy")                Then Return "Ic"
	If StringInStr($sGroup, "Lightroom Classic")     Then Return "Lrc"
	If StringInStr($sGroup, "Lightroom")             Then Return "Lr"
	If StringInStr($sGroup, "Media Encoder")         Then Return "Me"
	If StringInStr($sGroup, "Prelude")               Then Return "Pl"
	If StringInStr($sGroup, "Rush")                  Then Return "Ru"
	If StringInStr($sGroup, "Substance 3D Painter")  Then Return "Sb"
	If StringInStr($sGroup, "Substance 3D Designer") Then Return "Sd"
	If StringInStr($sGroup, "Substance 3D Sampler")  Then Return "Ss"
	If StringInStr($sGroup, "Substance 3D Stager")   Then Return "St"
	If StringInStr($sGroup, "Substance 3D Modeler")  Then Return "Mo"
	If StringInStr($sGroup, "XD")                    Then Return "Xd"
	Local $a = StringSplit(StringStripWS($sGroup, 3), " ", 1)
	If $a[0] >= 2 Then Return StringLeft($a[1], 1) & StringLeft($a[2], 1)
	Return StringLeft($sGroup, 2)
EndFunc

Func _BuildAppsToolbar()
	If $g_hAppsBar <> 0 Then
		Local $aBarPos = WinGetPos($g_hAppsBar)
		If IsArray($aBarPos) Then
			$g_iAppsBarX = $aBarPos[0]
			$g_iAppsBarY = $aBarPos[1]
		EndIf
		GUIDelete($g_hAppsBar)
		$g_hAppsBar = 0
	EndIf
	ReDim $g_aAppsBarBtns[0][2]
	$g_bAppsBarBuilt    = False
	$g_idAppsBarMinBtn    = -1
	$g_idAppsBarConfigBtn = -1
	If Not $bShowLaunchBar Then Return
	If Not FileExists($patchStatesINI) Then Return

	Local $aAllApps  = _DiscoverAdobeApps()
	Local $aApps[0][2]
	If $g_sToolbarApps <> "" Then
		Local $iAllCount = UBound($aAllApps)
		For $i = 0 To $iAllCount - 1
			If StringInStr("|" & $g_sToolbarApps & "|", "|" & $aAllApps[$i][0] & "|") Then
				_AppsBar_AddApp($aApps, $aAllApps[$i][0], $aAllApps[$i][1])
			EndIf
		Next
	EndIf
	Local $iCount = UBound($aApps)

	Local $iPad = 8, $iBtnW = 48, $iBtnH = 44, $iGap = 4, $iCols = 4, $iHdr = 22
	Local $iMinBtnH = 20
	Local $iW = $iPad * 2 + $iCols * ($iBtnW + $iGap) - $iGap
	Local $iContentW = $iW - $iPad * 2
	Local $iBtnFW = Int(($iContentW - $iGap) / 2)

	Local $iX = 100, $iY = 100
	If $g_iAppsBarX >= 0 And $g_iAppsBarY >= 0 Then
		$iX = $g_iAppsBarX
		$iY = $g_iAppsBarY
	Else
		Local $aMain = WinGetPos($MyhGUI)
		If IsArray($aMain) Then
			$iX = $aMain[0] + $aMain[2] + 8
			$iY = $aMain[1]
		EndIf
	EndIf

	If $iCount = 0 Then
		Local $iBlankH = 34
		Local $iH = $iPad * 2 + $iHdr + $iBlankH + $iGap + $iMinBtnH

		$g_hAppsBar = GUICreate("GenP v" & $g_Version & " Toolbar", $iW, $iH, $iX, $iY, _
				BitOR($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $MyhGUI)
		_UiSetEmbeddedWindowIcon($g_hAppsBar)
		GUICtrlCreateLabel("App Launch Toolbar", $iPad, $iPad, $iW - $iPad * 2, 16)
		GUICtrlSetFont(-1, 7, 600, 0, "Segoe UI")

		Local $sHint
		If $g_sToolbarApps = "" Then
			$sHint = "No apps selected. Click Configure" & @CRLF & "to choose up to 10 apps."
		Else
			$sHint = "No configured apps found. Click" & @CRLF & "Configure to update your selection."
		EndIf
		GUICtrlCreateLabel($sHint, $iPad, $iPad + $iHdr, $iW - $iPad * 2, $iBlankH)
		GUICtrlSetFont(-1, 7, 400, 0, "Segoe UI")

		Local $iFooterY = $iPad + $iHdr + $iBlankH + $iGap
		$g_idAppsBarMinBtn    = GUICtrlCreateButton("Minimise GenP", $iPad, $iFooterY, $iBtnFW, $iMinBtnH)
		GUICtrlSetFont($g_idAppsBarMinBtn, 7, 400, 0, "Segoe UI")
		$g_idAppsBarConfigBtn = GUICtrlCreateButton("Configure", $iPad + $iBtnFW + $iGap, $iFooterY, $iContentW - $iBtnFW - $iGap, $iMinBtnH)
		GUICtrlSetFont($g_idAppsBarConfigBtn, 7, 400, 0, "Segoe UI")

		GUISetState(@SW_SHOWNOACTIVATE, $g_hAppsBar)
		$g_bAppsBarBuilt = True
		LogWrite(1, "AppsBar: blank state   " & ($g_sToolbarApps = "" ? "not yet configured." : "configured apps not found."))
		Return
	EndIf

	Local $iRows = Int(($iCount + $iCols - 1) / $iCols)
	Local $iH = $iPad * 2 + $iHdr + $iRows * ($iBtnH + $iGap) + $iGap + $iMinBtnH

	$g_hAppsBar = GUICreate("GenP v" & $g_Version & " Toolbar", $iW, $iH, $iX, $iY, _
			BitOR($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $MyhGUI)
	_UiSetEmbeddedWindowIcon($g_hAppsBar)
	GUICtrlCreateLabel("Open app (CC checks bypassed):", $iPad, $iPad, $iW - $iPad * 2, 16)
	GUICtrlSetFont(-1, 7, 600, 0, "Segoe UI")

	Local $iRow = 0, $iCol = 0
	For $i = 0 To $iCount - 1
		Local $iXpos = $iPad + $iCol * ($iBtnW + $iGap)
		Local $iYpos = $iPad + $iHdr + $iRow * ($iBtnH + $iGap)
		Local $idBtn = GUICtrlCreateButton(_AppShortCode($aApps[$i][0]), $iXpos, $iYpos, $iBtnW, $iBtnH)
		GUICtrlSetFont($idBtn, 10, 800, 0, "Segoe UI")
		GUICtrlSetImage($idBtn, $aApps[$i][1], 0, 1)
		Local $iN = UBound($g_aAppsBarBtns)
		ReDim $g_aAppsBarBtns[$iN + 1][2]
		$g_aAppsBarBtns[$iN][0] = $idBtn
		$g_aAppsBarBtns[$iN][1] = $aApps[$i][1]
		$iCol += 1
		If $iCol >= $iCols Then
			$iCol = 0
			$iRow += 1
		EndIf
	Next

	Local $iFooterY = $iPad + $iHdr + $iRows * ($iBtnH + $iGap) + $iGap
	$g_idAppsBarMinBtn    = GUICtrlCreateButton("Minimise GenP", $iPad, $iFooterY, $iBtnFW, $iMinBtnH)
	GUICtrlSetFont($g_idAppsBarMinBtn, 7, 400, 0, "Segoe UI")
	$g_idAppsBarConfigBtn = GUICtrlCreateButton("Configure", $iPad + $iBtnFW + $iGap, $iFooterY, $iContentW - $iBtnFW - $iGap, $iMinBtnH)
	GUICtrlSetFont($g_idAppsBarConfigBtn, 7, 400, 0, "Segoe UI")

	GUISetState(@SW_SHOWNOACTIVATE, $g_hAppsBar)
	$g_bAppsBarBuilt = True
	LogWrite(1, "AppsBar: " & $iCount & " app button(s) built.")
EndFunc

Func _RefreshAppsToolbar()
	_BuildAppsToolbar()
EndFunc

Func _ShowAppsToolbar()
	If $g_hAppsBar = 0 Then
		_BuildAppsToolbar()
	Else
		GUISetState(@SW_SHOWNOACTIVATE, $g_hAppsBar)
	EndIf
EndFunc

Func _AppsBar_Dispatch($idMsg)
	If $idMsg = 0 Then Return False

	If $idMsg = $GUI_EVENT_CLOSE And $g_hAppsBar <> 0 And WinActive($g_hAppsBar) Then
		GUISetState(@SW_HIDE, $g_hAppsBar)
		Return True
	EndIf

	If $idMsg = $g_idAppsBarMinBtn Then
		GUISetState(@SW_MINIMIZE, $MyhGUI)
		If $g_hAppsBar <> 0 Then GUISetState(@SW_SHOWNOACTIVATE, $g_hAppsBar)
		Return True
	EndIf

	If $idMsg = $g_idAppsBarConfigBtn Then
		_ShowToolbarConfigDialog()
		Return True
	EndIf

	For $i = 0 To UBound($g_aAppsBarBtns) - 1
		If $idMsg = $g_aAppsBarBtns[$i][0] Then
			Local $sExe = $g_aAppsBarBtns[$i][1]
			If FileExists($sExe) Then
				_LaunchApp($sExe)
				MemoWrite(@CRLF & "Launched: " & StringRegExpReplace($sExe, "^.*\\", ""))
				LogWrite(1, "AppsBar: launched -> " & $sExe)
			Else
				MemoWrite(@CRLF & "App exe not found (rescan may help): " & $sExe)
				LogWrite(1, "AppsBar: exe missing -> " & $sExe)
			EndIf
			Return True
		EndIf
	Next
	Return False
EndFunc

Func _ShowToolbarConfigDialog()
	Local $aAllApps = _DiscoverAdobeApps()
	Local $iAllCount = UBound($aAllApps)

	If $iAllCount = 0 Then
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION, $MB_SYSTEMMODAL), "Configure Toolbar", _
				"No patched apps found in patch_states.ini." & @CRLF & @CRLF & _
				"Patch some apps first, then configure the toolbar.")
		Return
	EndIf

	_ArraySort($aAllApps, 0, 0, 0, 0, True)

	Local $iDW = 256, $iListH = 220
	Local $iDH = 48 + $iListH + 10 + 26 + 10

	Local $hDlg = GUICreate("Configure Toolbar", $iDW, $iDH, -1, -1, _
			BitOR($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $MyhGUI)
	_UiSetEmbeddedWindowIcon($hDlg)

	GUICtrlCreateLabel("Select up to 10 apps to show on the toolbar:", 10, 10, $iDW - 20, 30)
	GUICtrlSetFont(-1, 7, 600, 0, "Segoe UI")

	Local $idLV = GUICtrlCreateListView("", 10, 44, $iDW - 20, $iListH, _
			BitOR($LVS_REPORT, $LVS_NOCOLUMNHEADER, $LVS_SHOWSELALWAYS))
	Local $hLV = GUICtrlGetHandle($idLV)
	_GUICtrlListView_SetExtendedListViewStyle($hLV, BitOR($LVS_EX_CHECKBOXES, $LVS_EX_FULLROWSELECT))
	_GUICtrlListView_AddColumn($hLV, "", $iDW - 42)

	For $i = 0 To $iAllCount - 1
		_GUICtrlListView_AddItem($hLV, $aAllApps[$i][0])
		If StringInStr("|" & $g_sToolbarApps & "|", "|" & $aAllApps[$i][0] & "|") Then
			_GUICtrlListView_SetItemChecked($hLV, $i, True)
		EndIf
	Next

	Local $iBtnY = 44 + $iListH + 10
	Local $iBW = Int(($iDW - 30) / 2)
	Local $idOK     = GUICtrlCreateButton("OK",     10,         $iBtnY, $iBW, 26)
	Local $idCancel = GUICtrlCreateButton("Cancel", 20 + $iBW,  $iBtnY, $iBW, 26)

	GUISetState(@SW_SHOW, $hDlg)

	While True
		Local $aDlgMsg = GUIGetMsg(1)
		Local $iDlgMsg = $aDlgMsg[0]

		If ($iDlgMsg = $GUI_EVENT_CLOSE And $aDlgMsg[1] = $hDlg) Or $iDlgMsg = $idCancel Then
			ExitLoop
		EndIf

		If $iDlgMsg = $idOK Then
			Local $aCheckedNames[0]
			For $i = 0 To $iAllCount - 1
				If _GUICtrlListView_GetItemChecked($hLV, $i) Then
					Local $n = UBound($aCheckedNames)
					ReDim $aCheckedNames[$n + 1]
					$aCheckedNames[$n] = $aAllApps[$i][0]
				EndIf
			Next
			Local $iChecked = UBound($aCheckedNames)

			If $iChecked = 0 Then
				MsgBox(BitOR($MB_OK, $MB_ICONWARNING, $MB_SYSTEMMODAL), "Configure Toolbar", _
						"Please select at least one app, or click Cancel to close without changes.")
				ContinueLoop
			EndIf

			If $iChecked > 10 Then
				MsgBox(BitOR($MB_OK, $MB_ICONWARNING, $MB_SYSTEMMODAL), "Configure Toolbar", _
						"You have selected " & $iChecked & " apps. Maximum is 10." & @CRLF & @CRLF & _
						"Please deselect " & ($iChecked - 10) & " app(s) and try again.")
				ContinueLoop
			EndIf

			$g_sToolbarApps = _ArrayToString($aCheckedNames, "|")
			IniWrite($patchStatesINI, "Info", "ToolbarApps", $g_sToolbarApps)
			GUIDelete($hDlg)
			_RefreshAppsToolbar()
			Return
		EndIf
	WEnd

	GUIDelete($hDlg)
EndFunc

Func _RefreshGroupHeadersFromWT()
	Local $iCount = _GUICtrlListView_GetGroupCount($idListview)
	If $iCount <= 0 Then Return
	For $iIdx = 0 To UBound($g_aGroupIDs) - 1
		Local $iGid = $g_aGroupIDs[$iIdx]
		Local $aInfo = _GUICtrlListView_GetGroupInfo($idListview, $iGid)
		If Not IsArray($aInfo) Then ContinueLoop
		Local $sHeader = $aInfo[0]
		If $sHeader = "" Then ContinueLoop

		Local $sStripped = StringRegExpReplace($sHeader, "^\[WT\]\s*", "")

		Local $sAppName = StringRegExpReplace($sStripped, "\s*\(v[^)]+\).*$", "")
		$sAppName = StringRegExpReplace($sAppName, "\s*\(\d+\s+file[s]?\)$", "")

		Local $sNewHeader = $sStripped
		If IsObj($g_mWinTrustQueue) And $g_mWinTrustQueue.Exists($sAppName) Then
			If $g_mWinTrustQueue.Item($sAppName) = "1" Then $sNewHeader = "[WT] " & $sStripped
		EndIf

		If $sNewHeader <> $sHeader Then
			_GUICtrlListView_SetGroupInfo($idListview, $iGid, $sNewHeader, $aInfo[1], $LVGS_COLLAPSIBLE)
		EndIf
	Next
EndFunc

Func _UpdateCollapseHeader()
	Local $sLabel = ($MyLVGroupIsExpanded = 1) ? "Collapse All" : "Expand All"
	_GUICtrlListView_SetColumn($idListview, 1, "  App File                                                         " & $sLabel)
EndFunc

Func _Collapse_All_Click()
	Local $aInfo, $aCount = _GUICtrlListView_GetGroupCount($idListview)
	If $aCount > 0 Then
		If $MyLVGroupIsExpanded = 1 Then
			_SendMessageL($idListview, $WM_SETREDRAW, False, 0)

			For $i = 0 To UBound($g_aGroupIDs) - 1
				$aInfo = _GUICtrlListView_GetGroupInfo($idListview, $g_aGroupIDs[$i])
				If IsArray($aInfo) Then
					_GUICtrlListView_SetGroupInfo($idListview, $g_aGroupIDs[$i], $aInfo[0], $aInfo[1], $LVGS_COLLAPSED)
				EndIf
			Next
			_SendMessageL($idListview, $WM_SETREDRAW, True, 0)
			_RedrawWindow($idListview)
		Else
			_Expand_All_Click()
		EndIf
		$MyLVGroupIsExpanded = Not $MyLVGroupIsExpanded
		_UpdateCollapseHeader()
	EndIf
EndFunc

Func _Expand_All_Click()
	Local $aInfo, $aCount = _GUICtrlListView_GetGroupCount($idListview)
	If $aCount > 0 Then
		_SendMessageL($idListview, $WM_SETREDRAW, False, 0)

		For $i = 0 To UBound($g_aGroupIDs) - 1
			$aInfo = _GUICtrlListView_GetGroupInfo($idListview, $g_aGroupIDs[$i])
			If IsArray($aInfo) Then
				_GUICtrlListView_SetGroupInfo($idListview, $g_aGroupIDs[$i], $aInfo[0], $aInfo[1], $LVGS_NORMAL)
				_GUICtrlListView_SetGroupInfo($idListview, $g_aGroupIDs[$i], $aInfo[0], $aInfo[1], $LVGS_COLLAPSIBLE)
			EndIf
		Next
		_SendMessageL($idListview, $WM_SETREDRAW, True, 0)
		_RedrawWindow($idListview)
	EndIf
EndFunc

Func _SendMessageL($hWnd, $Msg, $wParam, $lParam)
	Return DllCall("user32.dll", "LRESULT", "SendMessageW", "HWND", GUICtrlGetHandle($hWnd), "UINT", $Msg, "WPARAM", $wParam, "LPARAM", $lParam)[0]
EndFunc

Func _RedrawWindow($hWnd)
	DllCall("user32.dll", "bool", "RedrawWindow", "hwnd", GUICtrlGetHandle($hWnd), "ptr", 0, "ptr", 0, "uint", 0x0100)
EndFunc

Func WM_COMMAND($hWnd, $Msg, $wParam, $lParam)
	If BitAND($wParam, 0x0000FFFF) = $idButtonStop Then $fInterrupt = 1
	Return $GUI_RUNDEFMSG
EndFunc

Func WM_NOTIFY($hWnd, $iMsg, $wParam, $lParam)
	#forceref $hWnd, $iMsg, $wParam, $lParam
	Local $tNMHDR = DllStructCreate($tagNMHDR, $lParam)
	Local $hWndFrom = HWnd(DllStructGetData($tNMHDR, "hWndFrom"))
	Local $iCode = DllStructGetData($tNMHDR, "Code")

	If $g_bIsPatching And $hWndFrom = GUICtrlGetHandle($hTab) Then
		If $iCode = -402 Then
			Local $iTarget = _GUICtrlTab_GetCurFocus($hTab)
			If $iTarget <> 0 And $iTarget <> $g_iLogTabIndex And $iTarget <> $g_iDownloadsTabIndex Then
				Return 1
			EndIf
		ElseIf $iCode = -551 Then
			Local $iNow = _GUICtrlTab_GetCurFocus($hTab)
			If $iNow <> 0 And $iNow <> $g_iLogTabIndex And $iNow <> $g_iDownloadsTabIndex Then
				_GUICtrlTab_SetCurFocus($hTab, 0)
				MemoWrite(@CRLF & "Tab switching is locked during patch/restore. Returning to Main.")
			EndIf
		EndIf
	EndIf

	If $g_bPendingInfoReset And Not $g_bIsPatching And $hWndFrom = GUICtrlGetHandle($hTab) Then
		If $iCode = -551 Then
			Local $iDest = _GUICtrlTab_GetCurFocus($hTab)
			If $iDest <> 0 Then
				$g_bPendingInfoReset = False
				$fFilesListed = 0
				$g_bSearchCompleted = False
				ReDim $g_aAllFiles[0][6]
				$g_mCheckedState.RemoveAll()
				FillListViewWithInfo()
				UpdateUIState()
			EndIf
		EndIf
	EndIf

	Switch $hWndFrom
		Case $g_idListview
			Switch $iCode
				Case $LVN_COLUMNCLICK
					_Collapse_All_Click()
				Case $NM_CLICK
					_ListView_LeftClick($g_idListview, $lParam)
				Case $NM_RCLICK
					_ListView_RightClick($lParam)
			EndSwitch
	EndSwitch
	Return $GUI_RUNDEFMSG
EndFunc

Func hL_WM_COMMAND($hWnd, $iMsg, $wParam, $lParam)
	Local $iIDFrom = BitAND($wParam, 0xFFFF)
	Local $iCode = BitShift($wParam, 16)

	If $iCode = $CBN_SELCHANGE And $idDlAppCombo > 0 And $iIDFrom = $idDlAppCombo Then
		_DlOnAppSelectionChanged()
		Return $GUI_RUNDEFMSG
	EndIf

	If $iCode = $STN_CLICKED Then
		If $iIDFrom = $g_idRepositoryLink Then
			_OpenExternalUrl($g_sRepositoryURL)
			Return $GUI_RUNDEFMSG
		EndIf
		If $iIDFrom = $g_idUpdateLink Then
			_UpdateLinkClicked()
			Return $GUI_RUNDEFMSG
		EndIf
		If $iIDFrom = $g_idHyperlinkMain Or $iIDFrom = $g_idHyperlinkLog Or $iIDFrom = $g_idHyperlinkOptions _
				Or $iIDFrom = $g_idHyperlinkPopup Or $iIDFrom = $g_idHyperlinkFW _
				Or $iIDFrom = $g_idHyperlinkHosts Or $iIDFrom = $g_idHyperlinkWT _
				Or $iIDFrom = $g_idHyperlinkAGS Or $iIDFrom = $g_idHyperlinkProxy Then
			Local $sUrl = Deloader($g_aSignature)
			If TimerDiff($g_iHyperlinkClickTime) > 500 Then
				_OpenExternalUrl($sUrl)
				$g_iHyperlinkClickTime = TimerInit()
			EndIf
			Return $GUI_RUNDEFMSG
		EndIf
	EndIf

	If $g_bMitmLogWindowExists And $hWnd = $g_hMitmLogWin Then
		If $iIDFrom = $g_idBtnLogClose Then
			GUISetState(@SW_HIDE, $g_hMitmLogWin)
			Return $GUI_RUNDEFMSG

		ElseIf $iIDFrom = $g_idBtnLogClear Then
			_GUICtrlRichEdit_SetText($g_hMitmRichEdit, "")
			_AppendToLogWindow("# Log cleared." & @CRLF & @CRLF)
			Return $GUI_RUNDEFMSG

		ElseIf $iIDFrom = $g_idBtnLogAddToHosts Then
			Local $sLogText = _GUICtrlRichEdit_GetText($g_hMitmRichEdit)
			If StringStripWS($sLogText, 3) = "" Then
				MsgBox(16, "Error", "The proxy activity log is empty.")
				Return $GUI_RUNDEFMSG
			EndIf

			Local $aDomainMatch = StringRegExp($sLogText, '(?i)([A-Za-z0-9_.-]+\.adobestats\.io)', 1)
			If @error Then
				MsgBox(48, "Warning", "No active Adobe telemetry domains found in current log data.")
				Return $GUI_RUNDEFMSG
			EndIf
			Local $sTargetDomain = StringLower($aDomainMatch[0])

			If _IsMitmproxyRunning() Then
				_StopMitmproxy()
				_DisableWindowsProxy()
				_AppendToLogWindow("# Proxy engine deactivated to release hosts lock." & @CRLF)
			EndIf

			If _SilentHostsInjector($sTargetDomain) Then
				MsgBox(64, "Success", "Adobe Endpoint Block updated successfully (manual)!" & @CRLF & @CRLF & _
						"Block Rule Entries:" & @CRLF & _
						"0.0.0.0 ic.adobe.io" & @CRLF & _
						"0.0.0.0 " & $sTargetDomain & @CRLF & @CRLF & _
						"The rule has been saved to your hosts file and local DNS cache flushed.")
			Else
				MsgBox(16, "Error", "Could not write to the hosts file." & @CRLF & @CRLF & "Ensure the application is running as Administrator.")
			EndIf

			_RefreshProxyStatus()
			Return $GUI_RUNDEFMSG
		EndIf
	EndIf

	Return WM_COMMAND($hWnd, $iMsg, $wParam, $lParam)
EndFunc

Func _Exit()
	Exit
EndFunc

Func _GenP_WM_SYSCOMMAND($hWnd, $iMsg, $wParam, $lParam)
	; AutoIt handles SC_CLOSE directly, even when raw WM_CLOSE is suppressed.
	If BitAND($wParam, 0xFFF0) = 0xF060 Then Return _GenP_WM_CLOSE($hWnd, $iMsg, $wParam, $lParam)
	Return $GUI_RUNDEFMSG
EndFunc

Func _GenP_WM_CLOSE($hWnd, $iMsg, $wParam, $lParam)
	If $g_bMitmLogWindowExists And $hWnd = $g_hMitmLogWin Then
		GUISetState(@SW_HIDE, $g_hMitmLogWin)
		Return 0
	EndIf
	If $hWnd <> $MyhGUI Then Return $GUI_RUNDEFMSG
	If FileExists($g_sOVD_EXE) Then FileDelete($g_sOVD_EXE)
	If FileExists($g_sOVD_DIR) Then DirRemove($g_sOVD_DIR, 1)
	If $g_hAppsBar <> 0 Then
		Local $aBarPos = WinGetPos($g_hAppsBar)
		If IsArray($aBarPos) Then
			IniWrite($sINIPath, "Options", "LaunchBarX", $aBarPos[0])
			IniWrite($sINIPath, "Options", "LaunchBarY", $aBarPos[1])
		EndIf
	EndIf
	Return $GUI_RUNDEFMSG
EndFunc

Func _GenP_WM_SIZE($hWnd, $iMsg, $wParam, $lParam)
	If $hWnd = $MyhGUI And $wParam = 0 Then
		_RefreshLog()
	EndIf
	If $hWnd = $MyhGUI And $wParam = 1 Then
		If $g_hAppsBar <> 0 Then GUISetState(@SW_SHOWNOACTIVATE, $g_hAppsBar)
	EndIf
	If $g_bMitmLogWindowExists And $hWnd = $g_hMitmLogWin Then
		Local $iNewW = BitAND($lParam, 0xFFFF)
		Local $iNewH = BitShift($lParam, 16)
		If $iNewW > 40 And $iNewH > 60 Then
			WinMove($g_hMitmRichEdit, "", 10, 46, $iNewW - 20, $iNewH - 60)
		EndIf
	EndIf
	Return $GUI_RUNDEFMSG
EndFunc

Func _GenP_WM_ACTIVATE($hWnd, $iMsg, $wParam, $lParam)
	#forceref $iMsg, $lParam
	If $hWnd = $MyhGUI And BitAND($wParam, 0xFFFF) > 0 Then
		_WinAPI_RedrawWindow($hWnd, 0, 0, BitOR(0x0001, 0x0004, 0x0100, 0x0400))
	EndIf
	Return $GUI_RUNDEFMSG
EndFunc
