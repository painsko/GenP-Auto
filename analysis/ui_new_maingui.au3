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
	Local $sIconPath = @ScriptDir & "\Skull.ico"
	If FileExists($sIconPath) Then
		Local $hCon = WinWait($sConTitle, "", 2)
		If $hCon Then
			Local $aIcon = DllCall("user32.dll", "handle", "LoadImageW", "handle", 0, "wstr", $sIconPath, "uint", 1, "int", 0, "int", 0, "uint", 0x10)
			If Not @error And IsArray($aIcon) And $aIcon[0] Then
				DllCall("user32.dll", "lresult", "SendMessageW", "hwnd", $hCon, "uint", 0x80, "wparam", 1, "lparam", $aIcon[0])
				DllCall("user32.dll", "lresult", "SendMessageW", "hwnd", $hCon, "uint", 0x80, "wparam", 0, "lparam", $aIcon[0])
			EndIf
		EndIf
	EndIf
	Return True
EndFunc

Func _OpenAdobeDownloadsFolder()
	Local $sDir = @ScriptDir & "\Adobe Downloads"
	If Not FileExists($sDir) Then DirCreate($sDir)
	If FileExists($sDir) Then ShellExecute($sDir)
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
	If FileExists(@ScriptDir & "\Skull.ico") Then GUISetIcon(@ScriptDir & "\Skull.ico", 0, $MyhGUI)
	_UiApplyWindowChrome($MyhGUI)

	; Header band
	Local $hUiHeaderBg = GUICtrlCreateLabel("", 0, 0, $iWinW, $iHeaderH)
	GUICtrlSetBkColor($hUiHeaderBg, $g_cUiHeader)
	Local $hUiLogo = GUICtrlCreateLabel("G", 20, 16, 48, 48, BitOR($SS_CENTER, $SS_CENTERIMAGE))
	GUICtrlSetBkColor($hUiLogo, $g_cUiAccent)
	GUICtrlSetFont($hUiLogo, 24, 700, 0, "Segoe UI")
	GUICtrlSetColor($hUiLogo, 0xFFFFFF)
	Local $hUiTitle = GUICtrlCreateLabel("GenP", 78, 9, 110, 36)
	_UiSetText($hUiTitle, 0xFFFFFF, $g_cUiHeader, 20, 700)
	Local $hUiVersion = GUICtrlCreateLabel("v" & $g_Version, 170, 22, 100, 20)
	_UiSetText($hUiVersion, $g_cUiAccent, $g_cUiHeader, 10, 700)
	Local $hUiSub = GUICtrlCreateLabel("Adobe Creative Cloud patcher", 80, 46, 330, 18)
	_UiSetText($hUiSub, $g_cUiHeaderMuted, $g_cUiHeader, 9, 400)

	$g_idHyperlinkMain = GUICtrlCreateLabel("Wiki && Guides", $iWinW - 186, 10, 166, 18, BitOR($SS_RIGHT, $SS_NOTIFY))
	_UiSetText($g_idHyperlinkMain, $g_cUiHeaderLink, $g_cUiHeader, 9, 400)
	GUICtrlSetCursor($g_idHyperlinkMain, 0)
	$g_idStoatLink = GUICtrlCreateLabel("Stoat updates", $iWinW - 186, 30, 166, 18, BitOR($SS_RIGHT, $SS_NOTIFY))
	_UiSetText($g_idStoatLink, $g_cUiHeaderLink, $g_cUiHeader, 9, 400)
	GUICtrlSetTip($g_idStoatLink, $g_sStoatURL)
	GUICtrlSetCursor($g_idStoatLink, 0)
	$g_idRepositoryLink = GUICtrlCreateLabel("Source / issues", $iWinW - 186, 50, 166, 18, BitOR($SS_RIGHT, $SS_NOTIFY))
	_UiSetText($g_idRepositoryLink, $g_cUiHeaderLink, $g_cUiHeader, 9, 400)
	GUICtrlSetTip($g_idRepositoryLink, "Includes tested fixes. Click to report issues with this unofficial version.")
	GUICtrlSetCursor($g_idRepositoryLink, 0)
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
	_SendMessage(GUICtrlGetHandle($hTab), 0x1329, 0, 74)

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

	$idOptionsReminder = GUICtrlCreateLabel("Changes will not take effect until saved", 20, 612, 620, 18, $SS_CENTER)
	_UiSetText($idOptionsReminder, $g_cUiError, $g_cUiBackground, 9, 400)
	GUICtrlSetState($idOptionsReminder, $GUI_HIDE)
	$g_idOptionsProgress = GUICtrlCreateProgress(20, 634, 620, 5, $PBS_MARQUEE)
	_UiStyleProgress($g_idOptionsProgress, $g_cUiAccent)
	GUICtrlSetState($g_idOptionsProgress, $GUI_HIDE)
	$idBtnSaveOptions = _UiButton("Save Options", 268, 648, 124, 36, 600)
	GUICtrlSetImage($idBtnSaveOptions, "imageres.dll", 5358, 0)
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

	Local $hDownloadsTab = GUICtrlCreateTabItem("Downloads")
	_UiToolCard("Download Adobe apps", "Open the interactive Adobe downloader. It reads Adobe's live product manifest, so new releases are listed as soon as Adobe publishes them." & @CRLF & "Choose a product code such as PHSP, AEFT, PPRO, AME, or ILST, then enter a version number.", $iToolCardY, $iToolCardH)
	$idBtnOpenDownloader = _UiButton("Open app downloader", 20, $iToolBtnY, 210, 38, 700)
	GUICtrlSetTip($idBtnOpenDownloader, "Launch the Adobe app downloader console. New apps and older versions can be downloaded.")
	$idBtnOpenDownloadsFolder = _UiButton("Open downloads folder", 245, $iToolBtnY, 210, 38, 600)
	GUICtrlSetTip($idBtnOpenDownloadsFolder, "Open the Adobe Downloads folder next to GenP.")
	_UiCardBase(20, 366, 620, 170)
	_UiCardTitle("How it works", 36, 378, 588)
	Local $hUiDlHelp1 = GUICtrlCreateLabel("The downloader opens in its own console window and uses Adobe's live product manifest." & @CRLF & "It supports current and previous app versions, including the new 2027 releases.", 36, 410, 588, 38)
	_UiSetText($hUiDlHelp1, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	Local $hUiDlHelp2 = GUICtrlCreateLabel("Examples: Photoshop 28.0.1, After Effects 27.0.1, Premiere Pro 27.0.1," & @CRLF & "Media Encoder 27.0.1, Illustrator 31.0.1.", 36, 456, 588, 38)
	_UiSetText($hUiDlHelp2, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	Local $hUiDlHelp3 = GUICtrlCreateLabel("Downloads are saved to: " & @ScriptDir & "\Adobe Downloads" & @CRLF & "Installing a downloaded app requires administrator rights.", 36, 500, 588, 38)
	_UiSetText($hUiDlHelp3, $g_cUiTextMuted, $g_cUiCard, 9, 400)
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
	GUICtrlSetData($idLog, "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP Version: " & $g_Version & @CRLF & "Config Version: " & $ConfigVerVar & @CRLF)
	$idBtnCopyLog = _UiButton("Copy", 192, 630, 124, 36, 600)
	GUICtrlSetImage($idBtnCopyLog, "imageres.dll", -77, 0)
	$g_idDiagnostics = _UiButton("Diagnostics", 332, 630, 136, 36, 600)
	GUICtrlSetTip($g_idDiagnostics, "Preview, copy, or save a diagnostic report for a bug report.")
	GUICtrlCreateTabItem("")

	MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "Waiting for user action.")

	GUISetState(@SW_SHOW)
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
