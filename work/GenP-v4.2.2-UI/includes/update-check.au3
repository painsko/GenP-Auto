#include-once
; GenP-Auto engine module: GitHub update check (engine + UI notice).
; Moved 1:1 from the former monolith; behavior unchanged.

Func _UpdateCheckHttpGet($sUrl, ByRef $sErr)
	$sErr = ""
	Local $oHttp = ObjCreate("WinHttp.WinHttpRequest.5.1")
	If Not IsObj($oHttp) Then
		$sErr = "WinHTTP is not available on this system."
		Return ""
	EndIf
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oHttp.SetTimeouts(5000, 5000, 8000, 15000)
	$oHttp.Open("GET", $sUrl, False)
	$oHttp.SetRequestHeader("User-Agent", "GenP-Auto/" & $g_Version)
	$oHttp.SetRequestHeader("Accept", "application/vnd.github+json")
	$oHttp.SetRequestHeader("Accept-Encoding", "identity")
	$oHttp.Send()
	If $g_bComError Then
		$sErr = "Could not connect to GitHub."
		Return ""
	EndIf
	If $oHttp.Status <> 200 Then
		$sErr = "GitHub returned HTTP " & $oHttp.Status & "."
		Return ""
	EndIf
	Return $oHttp.ResponseText
EndFunc

Func _UpdateCheckFetchCli($sOutFile, $sUrl = "")
	If $sUrl = "" Then $sUrl = $g_sUpdateCheckApiUrl
	Local $sErr = ""
	Local $sText = _UpdateCheckHttpGet($sUrl, $sErr)
	Local $sTag = "", $sReleaseUrl = ""
	If $sText <> "" Then
		Local $aTag = StringRegExp($sText, '"tag_name"\s*:\s*"([^"]+)"', 1)
		Local $aUrl = StringRegExp($sText, '"html_url"\s*:\s*"([^"]+)"', 1)
		If IsArray($aTag) And IsArray($aUrl) Then
			$sTag = StringStripWS($aTag[0], 3)
			$sReleaseUrl = StringStripWS($aUrl[0], 3)
		EndIf
		If $sTag = "" Or $sReleaseUrl = "" Then $sErr = "GitHub response did not contain a release tag and URL."
	EndIf
	If $sErr = "" And ($sTag = "" Or $sReleaseUrl = "") Then $sErr = "Update check failed."
	Local $sPart = $sOutFile & ".part"
	FileDelete($sPart)
	Local $h = FileOpen($sPart, $FO_OVERWRITE)
	If $h = -1 Then Return 2
	If $sTag <> "" And $sReleaseUrl <> "" Then
		FileWrite($h, "status=ok" & @CRLF & "tag=" & $sTag & @CRLF & "url=" & $sReleaseUrl & @CRLF)
		FileClose($h)
		If Not FileMove($sPart, $sOutFile, 1) Then
			FileDelete($sPart)
			Return 2
		EndIf
		Return 0
	EndIf
	FileWrite($h, "status=error" & @CRLF & "error=" & StringReplace(StringReplace($sErr, @CR, " "), @LF, " ") & @CRLF)
	FileClose($h)
	If Not FileMove($sPart, $sOutFile, 1) Then
		FileDelete($sPart)
		Return 2
	EndIf
	Return 1
EndFunc

Func _UpdateCheckParse($sFile, ByRef $sTag, ByRef $sUrl, ByRef $sErr)
	$sTag = ""
	$sUrl = ""
	$sErr = ""
	If Not FileExists($sFile) Then
		$sErr = "No update check result was written."
		Return False
	EndIf
	Local $sText = FileRead($sFile)
	If StringInStr($sText, "status=ok") = 0 Then
		Local $aErr = StringRegExp($sText, "(?m)^error=(.*)$", 1)
		If IsArray($aErr) Then $sErr = StringStripWS($aErr[0], 3)
		If $sErr = "" Then $sErr = "Update check failed."
		Return False
	EndIf
	Local $aTag = StringRegExp($sText, "(?m)^tag=(.*)$", 1)
	Local $aUrl = StringRegExp($sText, "(?m)^url=(.*)$", 1)
	If Not IsArray($aTag) Or Not IsArray($aUrl) Then
		$sErr = "The update check result was incomplete."
		Return False
	EndIf
	$sTag = StringStripWS($aTag[0], 3)
	$sUrl = StringStripWS($aUrl[0], 3)
	If $sTag = "" Or $sUrl = "" Then
		$sErr = "The update check result was incomplete."
		Return False
	EndIf
	Return True
EndFunc

Func _VersionParts($sVersion)
	Local $aResult[0]
	Local $s = StringRegExpReplace(StringStripWS(String($sVersion), 3), "(?i)^v", "")
	$s = StringRegExpReplace($s, "[-+].*$", "")
	If $s = "" Then Return $aResult
	Local $aParts = StringSplit($s, ".")
	If @error Or Not IsArray($aParts) Then Return $aResult
	Local $aEmpty[0]
	For $i = 1 To UBound($aParts) - 1
		If Not StringRegExp($aParts[$i], "^\d+$") Then
			Return $aEmpty
		EndIf
		_ArrayAdd($aResult, Number($aParts[$i]))
	Next
	Return $aResult
EndFunc

Func _IsVersionNewer($sCandidate, $sCurrent)
	Local $aCand = _VersionParts($sCandidate)
	Local $aCur = _VersionParts($sCurrent)
	If UBound($aCand) = 0 Or UBound($aCur) = 0 Then Return False
	Local $iCount = UBound($aCand)
	If UBound($aCur) > $iCount Then $iCount = UBound($aCur)
	For $i = 0 To $iCount - 1
		Local $iCand = 0, $iCur = 0
		If $i < UBound($aCand) Then $iCand = $aCand[$i]
		If $i < UBound($aCur) Then $iCur = $aCur[$i]
		If $iCand > $iCur Then Return True
		If $iCand < $iCur Then Return False
	Next
	Return False
EndFunc

Func _ShowUpdateNoticeIfNeeded()
	If Number(IniRead($sINIPath, "Options", "HideUpdateNotice", "0")) = 1 Then Return
	If $g_bUpdateNoticeShown Then Return
	$g_bUpdateNoticeShown = True

	Local $sMsg = "To keep things running smoothly, please check the" & @CRLF & _
			"GenP Wiki Compatibility List before installing any updates." & @CRLF & @CRLF & _
			"Adobe updates often, which can silently break a working patch." & @CRLF & _
			"A quick look at the guides first saves you a headache later on" & @CRLF & _
			"and helps to keep you on a stable, working version." & @CRLF & @CRLF & _
			"If an update does break your setup, don't be discouraged," & @CRLF & _
			"it just means Adobe changed the rules again. Check the" & @CRLF & _
			"Wiki to see exactly what's affected."

	Local $iNoticeW = 520, $iNoticeH = 450
	Local $aMainPos = WinGetPos($MyhGUI)
	Local $iNoticeX = -1, $iNoticeY = -1
	If IsArray($aMainPos) Then
		$iNoticeX = $aMainPos[0] + Int(($aMainPos[2] - $iNoticeW) / 2)
		$iNoticeY = $aMainPos[1] + Int(($aMainPos[3] - $iNoticeH) / 2)
	EndIf
	Local $hNotice = GUICreate($g_AppWndTitle & " - Update notice", $iNoticeW, $iNoticeH, $iNoticeX, $iNoticeY, BitOR($WS_CAPTION, $WS_SYSMENU), $WS_EX_TOPMOST, $MyhGUI)
	GUISetBkColor($g_cUiBackground, $hNotice)
	_UiApplyWindowChrome($hNotice)

	Local $hNoticeBand = GUICtrlCreateLabel("", 0, 0, $iNoticeW, 70)
	GUICtrlSetBkColor($hNoticeBand, $g_cUiHeader)
	Local $hNoticeLogo = GUICtrlCreateLabel("G", 20, 11, 48, 48, BitOR($SS_CENTER, $SS_CENTERIMAGE))
	GUICtrlSetBkColor($hNoticeLogo, $g_cUiAccent)
	GUICtrlSetFont($hNoticeLogo, 24, 700, 0, "Segoe UI")
	GUICtrlSetColor($hNoticeLogo, 0xFFFFFF)
	Local $hNoticeTitle = GUICtrlCreateLabel("GenP", 78, 4, 110, 36)
	_UiSetText($hNoticeTitle, 0xFFFFFF, $g_cUiHeader, 20, 700)
	Local $hNoticeVersion = GUICtrlCreateLabel("v" & $g_Version, 170, 17, 100, 20)
	_UiSetText($hNoticeVersion, $g_cUiAccent, $g_cUiHeader, 10, 700)
	Local $hNoticeSub = GUICtrlCreateLabel("Adobe Creative Cloud patcher", 80, 42, 330, 18)
	_UiSetText($hNoticeSub, $g_cUiHeaderMuted, $g_cUiHeader, 9, 400)
	Local $hNoticeLine = GUICtrlCreateLabel("", 0, 68, $iNoticeW, 2)
	GUICtrlSetBkColor($hNoticeLine, $g_cUiAccent)

	_UiCardBase(20, 82, 480, 306)
	_UiCardTitle("Before You Update", 36, 94, 448)
	Local $idLbl = GUICtrlCreateLabel($sMsg, 36, 124, 448, 176, $SS_CENTER)
	_UiSetText($idLbl, $g_cUiText, $g_cUiCard, 9, 400)
	Local $idUnofficial = GUICtrlCreateLabel("This is an unofficial, community-maintained version." & @CRLF & _
			"It includes tested fixes; compatibility depends on the application version.", 36, 306, 448, 38, $SS_CENTER)
	_UiSetText($idUnofficial, $g_cUiTextMuted, $g_cUiCard, 9, 400)
	Local $idRepository = GUICtrlCreateLabel("Report issues with this unofficial version", 36, 350, 448, 22, BitOR($SS_CENTER, $SS_NOTIFY))
	_UiSetText($idRepository, $g_cUiLink, $g_cUiCard, 9, 400, 4)
	GUICtrlSetCursor($idRepository, 0)

	Local $idOk = _UiButton("OK", 130, 404, 96, 36, 600)
	Local $idHide = _UiButton("Don't show again", 236, 404, 156, 36, 400)
	Local $aNoticeClickable[1] = [$idRepository]
	_UiMakeStaticLabelsClickThrough($hNotice, $aNoticeClickable)

	GUISetState(@SW_DISABLE, $MyhGUI)
	GUISetState(@SW_SHOW, $hNotice)
	WinActivate($hNotice)
	GUICtrlSetState($idOk, $GUI_FOCUS)

	While 1
		Switch GUIGetMsg()
			Case $idRepository
				_OpenExternalUrl($g_sRepositoryURL)
			Case $idHide
				IniWrite($sINIPath, "Options", "HideUpdateNotice", "1")
				ExitLoop
			Case $idOk, $GUI_EVENT_CLOSE
				ExitLoop
		EndSwitch
		Sleep(10)
	WEnd

	GUISetState(@SW_ENABLE, $MyhGUI)
	GUIDelete($hNotice)
	GUISwitch($MyhGUI)
EndFunc

Func _UpdateCheckShowAvailable($sTag, $sUrl)
	$g_bUpdateAvailable = True
	$g_sUpdateAvailableTag = $sTag
	$g_sUpdateAvailableUrl = $sUrl
	If $g_idUpdateLink > 0 Then
		GUICtrlSetData($g_idUpdateLink, "Update available: " & $sTag)
		GUICtrlSetColor($g_idUpdateLink, $g_cUiAccent)
		GUICtrlSetTip($g_idUpdateLink, "GenP-Auto " & $sTag & " is available. Click to open the release page.")
	EndIf
EndFunc

Func _UpdateCheckResetLink()
	If $g_idUpdateLink = 0 Then Return
	If $g_bUpdateAvailable Then
		GUICtrlSetData($g_idUpdateLink, "Update available: " & $g_sUpdateAvailableTag)
	Else
		GUICtrlSetData($g_idUpdateLink, "Check updates")
	EndIf
EndFunc

Func _UpdateCheckStartAuto()
	If $g_bUpdateCheckRunning Then Return
	If Number(IniRead($sINIPath, "Options", "CheckForUpdates", "1")) <> 1 Then Return
	Local $aStale = _FileListToArray(@ScriptDir, "GenP_UpdateCheck_*.txt", 1)
	If IsArray($aStale) Then
		For $i = 1 To $aStale[0]
			FileDelete(@ScriptDir & "\" & $aStale[$i])
		Next
	EndIf
	FileDelete($g_sUpdateCheckOutFile)
	Run('"' & @AutoItExe & '" -updatecheck "' & $g_sUpdateCheckOutFile & '"', @TempDir, @SW_HIDE)
	$g_bUpdateCheckRunning = True
	$g_tUpdateCheckStart = TimerInit()
EndFunc

Func _UpdateCheckPoll()
	If Not $g_bUpdateCheckRunning Then Return
	If Not FileExists($g_sUpdateCheckOutFile) Then
		If TimerDiff($g_tUpdateCheckStart) > 30000 Then
			$g_bUpdateCheckRunning = False
			FileDelete($g_sUpdateCheckOutFile)
		EndIf
		Return
	EndIf
	Local $sTag = "", $sUrl = "", $sErr = ""
	Local $bOk = _UpdateCheckParse($g_sUpdateCheckOutFile, $sTag, $sUrl, $sErr)
	FileDelete($g_sUpdateCheckOutFile)
	$g_bUpdateCheckRunning = False
	If Not $bOk Then Return
	If _IsVersionNewer($sTag, $g_Version) Then
		_UpdateCheckShowAvailable($sTag, $sUrl)
		LogWrite(1, "GenP-Auto update available: v" & $g_Version & " -> " & $sTag)
	EndIf
EndFunc

Func _UpdateCheckManual()
	If $g_bUpdateManualBusy Then Return
	$g_bUpdateManualBusy = True
	Local $sOut = @ScriptDir & "\GenP_UpdateCheck_" & @AutoItPID & "_manual.txt"
	FileDelete($sOut)
	If $g_idUpdateLink > 0 Then GUICtrlSetData($g_idUpdateLink, "Checking for updates...")
	Run('"' & @AutoItExe & '" -updatecheck "' & $sOut & '"', @TempDir, @SW_HIDE)
	Local $tStart = TimerInit()
	While TimerDiff($tStart) < 25000 And Not FileExists($sOut)
		Sleep(50)
	WEnd
	Local $sTag = "", $sUrl = "", $sErr = ""
	Local $bOk = _UpdateCheckParse($sOut, $sTag, $sUrl, $sErr)
	FileDelete($sOut)
	$g_bUpdateManualBusy = False
	If Not $bOk Then
		_UpdateCheckResetLink()
		MsgBox(BitOR($MB_OK, $MB_ICONWARNING), "Update check failed", "Could not check for updates." & @CRLF & @CRLF & $sErr)
		Return
	EndIf
	If _IsVersionNewer($sTag, $g_Version) Then
		_UpdateCheckShowAvailable($sTag, $sUrl)
		Local $iOpen = MsgBox(BitOR($MB_YESNO, $MB_ICONINFORMATION), "Update available", _
				"GenP-Auto " & $sTag & " is available." & @CRLF & "You are running v" & $g_Version & "." & @CRLF & @CRLF & _
				"Open the release page?")
		If $iOpen = $IDYES Then _OpenExternalUrl($sUrl)
		Return
	EndIf
	_UpdateCheckResetLink()
	MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Up to date", "You are using the latest GenP-Auto release (v" & $g_Version & ").")
EndFunc

Func _UpdateLinkClicked()
	If $g_bUpdateAvailable And $g_sUpdateAvailableUrl <> "" Then
		_OpenExternalUrl($g_sUpdateAvailableUrl)
		Return
	EndIf
	_UpdateCheckManual()
EndFunc
