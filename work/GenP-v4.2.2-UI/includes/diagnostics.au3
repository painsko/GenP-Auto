#include-once
; GenP-Auto engine module: logging, progress, diagnostics report and clipboard.
; Moved 1:1 from the former monolith; behavior unchanged.

Func MemoWrite($sMessage)
	If $g_bUiHeadless Then Return
	GUICtrlSetData($idMemo, $sMessage)
EndFunc

Func _PathIsBeta($sPath)
	Local $sPathLC = StringLower($sPath)
	Return (StringInStr($sPath, "(Beta)") > 0) Or (StringInStr($sPath, " Beta\") > 0) Or (StringInStr($sPathLC, "\adobe animate beta") > 0)
EndFunc

Func _PathIsLightroomCloud($sPath)
	Local $sPathLC = StringLower($sPath)
	If StringInStr($sPathLC, "lightroom classic") > 0 Then Return False
	Local $sName = StringLower(StringRegExpReplace($sPath, "^.*\\", ""))
	If $sName <> "lightroom.exe" Then Return False
	Return (StringInStr($sPathLC, "lightroom cc") > 0) Or (StringInStr($sPathLC, "\adobe lightroom\") > 0)
EndFunc

Func _LogBetaRunNotice()
	If Not $g_bBetaPatchedThisRun Then Return
	LogWrite(1, @CRLF & "======================" & @CRLF & _
			"BETA BUILDS INSTALLED" & @CRLF & _
			"======================" & @CRLF & @CRLF & _
			"Beta builds are experimental and can break at any time after updates or server-side changes." & @CRLF & @CRLF & _
			"No help, support, or community assistance will be provided for unstable experimental builds.")
	$g_bBetaPatchedThisRun = False
EndFunc

Func _LogLightroomCloudNotice()
	If Not $g_bLightroomCloudThisRun Then Return
	LogWrite(1, @CRLF & "========================" & @CRLF & _
			"LIGHTROOM CC INSTALLED" & @CRLF & _
			"========================" & @CRLF & @CRLF & _
			"The cloud-based Lightroom relies on Adobe's servers, so patched installs are often unreliable, some features may not work, and in some cases the app may not run at all." & @CRLF & @CRLF & _
			"GenP only patches locally, not on Adobe's servers, so this version may stop working without warning." & @CRLF & @CRLF & _
			"Recommended: use Lightroom Classic, a fully desktop-based app that is stable, predictable, and fully compatible.")
	$g_bLightroomCloudThisRun = False
EndFunc

Func LogWrite($bTS, $sMessage)
	If $g_bUiHeadless Then
		_UiAppendLog($sMessage)
		Return
	EndIf
	GUICtrlSetDataEx($idLog, $sMessage, $bTS)
EndFunc

Func ToggleLog($bShow)
	If $g_bUiHeadless Then Return
	If $bShow = 1 Then
		GUICtrlSetState($idMemo, $GUI_HIDE)
		GUICtrlSetState($idLog, $GUI_SHOW)
		_RefreshLog()
	Else
		GUICtrlSetState($idLog, $GUI_HIDE)
		GUICtrlSetState($idMemo, $GUI_SHOW)
	EndIf
EndFunc

Func _RefreshLog()
	If $idLog = 0 Then Return
	Local $h = GUICtrlGetHandle($idLog)
	If $h = 0 Then Return
	_SendMessageL($h, 0x000B, False, 0)
	_SendMessageL($h, 0x000B, True, 0)
	Sleep(20)
	_WinAPI_RedrawWindow($MyhGUI, 0, 0, BitOR(0x0001, 0x0004, 0x0100, 0x0400))
EndFunc

Func _DiagnosticRedact($sText, $sProfile = @UserProfileDir, $sUser = @UserName, $sComputer = @ComputerName)
	If $sProfile <> "" Then $sText = StringReplace($sText, $sProfile, "%USERPROFILE%", 0, 0)
	; Also cover another user's profile mentioned in an error or search result.
	$sText = StringRegExpReplace($sText, '(?i)([A-Z]:[\\/]Users[\\/])[^\\/\r\n\t"<>|]+', '$1<user>')
	If $sUser <> "" Then $sText = StringRegExpReplace($sText, '(?i)(?<![\w.-])\Q' & $sUser & '\E(?![\w.-])', '<user>')
	If $sComputer <> "" Then $sText = StringRegExpReplace($sText, '(?i)(?<![\w.-])\Q' & $sComputer & '\E(?![\w.-])', '<computer>')
	Return $sText
EndFunc

Func _DiagnosticSHA256($sPath)
	_Crypt_Startup()
	Local $bHash = _Crypt_HashFile($sPath, $CALG_SHA_256)
	Local $iError = @error
	_Crypt_Shutdown()
	If $iError Or BinaryLen($bHash) <> 32 Then Return "Unavailable"
	Return StringLower(StringTrimLeft(String($bHash), 2))
EndFunc

Func _BuildDiagnosticReport(ByRef $aRows, $bSearchCompleted)
	Local $sHealth = _ConfigHealthProblem(), $sCounts = _ConfigCountProblems()
	Local $sConfigStatus = "OK"
	If $sHealth <> "" Then $sConfigStatus = $sHealth
	If $sCounts <> "" Then $sConfigStatus &= @CRLF & $sCounts
	Local $sExecutableHash = "Unavailable (running from source)"
	If @Compiled Then $sExecutableHash = _DiagnosticSHA256(@AutoItExe)
	Local $bProxyEnabled = (RegRead("HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings", "ProxyEnable") = 1)
	Local $bProxyRunning = (ProcessExists("mitmdump.exe") > 0)
	Local $sReport = "GenP-Auto diagnostic report" & @CRLF & "Report format: 1" & @CRLF & _
			"Created (local time): " & _NowCalc() & @CRLF & _
			"Unofficial version - community maintained, automated by Pyno" & @CRLF & _
			"GenP-Auto version: " & $g_Version & @CRLF & _
			"Executable SHA256: " & $sExecutableHash & @CRLF & _
			"Windows: " & @OSVersion & " " & @OSArch & " (build " & @OSBuild & ")" & @CRLF & _
			"AutoIt: " & @AutoItVersion & " | 64-bit process: " & @AutoItX64 & " | Elevated: " & IsAdmin() & @CRLF & @CRLF & _
			"[Configuration]" & @CRLF & _
			"Config version: " & IniRead($sINIPath, "Info", "ConfigVer", "Missing") & @CRLF & _
			"Config SHA256: " & _DiagnosticSHA256($sINIPath) & @CRLF & _
			"Config health: " & $sConfigStatus & @CRLF & _
			"State ledger present: " & FileExists($patchStatesINI) & @CRLF & _
			"State ledger version: " & IniRead($patchStatesINI, "Info", "GenPVersion", "Not recorded") & @CRLF & _
			"Search folder: " & $MyDefPath & @CRLF & @CRLF & _
			"[Connection settings]" & @CRLF & _
			"Windows manual proxy enabled: " & $bProxyEnabled & @CRLF & _
			"mitmdump process running: " & $bProxyRunning & @CRLF & @CRLF & _
			"[Current results]" & @CRLF & _
			"Search completed: " & $bSearchCompleted & @CRLF & _
			"Visible file results: " & UBound($aRows) & @CRLF & _
			"Snapshot of displayed results; no new scan or compatibility test was performed." & @CRLF
	Local $aStatuses[10] = ["Patched", "Unpatched", "Modified", "Unknown", "Missing", "Not required", "Skipped", "Unverified", "Unsupported", "Other"]
	Local $aCounts[10] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], $sRows = ""
	For $i = 0 To UBound($aRows) - 1
		Local $iStatus = 9
		For $j = 0 To 8
			If $aRows[$i][1] = $aStatuses[$j] Then
				$iStatus = $j
				ExitLoop
			EndIf
		Next
		$aCounts[$iStatus] += 1
		If $i < 500 Then $sRows &= $aRows[$i][1] & " | " & $aRows[$i][0] & _
				" | version: " & $aRows[$i][2] & " | backup present: " & $aRows[$i][3] & @CRLF
	Next
	For $i = 0 To 9
		$sReport &= $aStatuses[$i] & ": " & $aCounts[$i] & @CRLF
	Next
	$sReport &= @CRLF & "[Findings and next steps]" & @CRLF
	If $sHealth <> "" Or $sCounts <> "" Then $sReport &= "- Replace config.ini with the configuration shipped with this GenP build." & @CRLF
	If Not $bSearchCompleted Then $sReport &= "- Run Search to include application file results." & @CRLF
	If $bSearchCompleted And UBound($aRows) = 0 Then $sReport &= "- No files are displayed. Check the search folder and visibility options." & @CRLF
	If $aCounts[2] + $aCounts[3] + $aCounts[4] + $aCounts[8] + $aCounts[9] > 0 Then _
			$sReport &= "- Review Modified, Unknown, Missing, unsupported and other unrecognized results. Refresh after resolving file or installation changes." & @CRLF
	If $aCounts[6] + $aCounts[7] > 0 Then _
			$sReport &= "- Skipped and unverified files have no verified patch for the current build; they are left unchanged until the app or the patch configuration changes." & @CRLF
	If $bProxyEnabled And Not $bProxyRunning Then _
			$sReport &= "- The Windows manual proxy is enabled without a mitmdump process. If connectivity fails, check whether another proxy is intended." & @CRLF
	$sReport &= "- File status and backup presence do not establish application compatibility or backup validity." & @CRLF & _
			"- Include reproduction steps and the affected application version when reporting a problem." & @CRLF & @CRLF & _
			"[File details]" & @CRLF & $sRows
	If UBound($aRows) > 500 Then $sReport &= "Details limited to the first 500 visible files; counts above include all visible files." & @CRLF
	Return _DiagnosticRedact($sReport)
EndFunc

Func _DiagnosticLogSection($sLog, $bInclude)
	If Not $bInclude Then Return @CRLF & "[Activity log]" & @CRLF & "Not included." & @CRLF
	Local $sSection = @CRLF & "[Activity log]" & @CRLF
	If StringLen($sLog) > 65536 Then $sSection &= "Only the last 65536 characters are included." & @CRLF
	If $sLog = "" Then Return $sSection & "No activity recorded." & @CRLF
	Return $sSection & _DiagnosticRedact(StringRight($sLog, 65536)) & @CRLF
EndFunc

Func _SaveDiagnosticReport($sPath, $sReport)
	$sPath = _PathFull($sPath)
	Local $sDir = StringLeft($sPath, StringInStr($sPath, "\", 0, -1))
	Local $sTemporary = _TempFile($sDir, "~GenP-report-", ".tmp")
	If @error Or $sTemporary = "" Then Return SetError(1, 0, False)
	Local $hFile = FileOpen($sTemporary, BitOR($FO_OVERWRITE, $FO_UTF8))
	If $hFile = -1 Then Return SetError(1, 0, False)
	Local $bWritten = FileWrite($hFile, $sReport)
	FileClose($hFile)
	If Not $bWritten Then
		FileDelete($sTemporary)
		Return SetError(2, 0, False)
	EndIf
	If Not FileMove($sTemporary, $sPath, $FC_OVERWRITE) Then
		FileDelete($sTemporary)
		Return SetError(3, 0, False)
	EndIf
	Return True
EndFunc

Func _ShowDiagnostics()
	If $g_bIsPatching Then Return
	Local $iCount = 0
	If $g_bSearchCompleted And $fFilesListed Then $iCount = _GUICtrlListView_GetItemCount($g_idListview)
	Local $aRows[$iCount][4]
	For $i = 0 To $iCount - 1
		$aRows[$i][0] = _GUICtrlListView_GetItemText($g_idListview, $i, 1)
		$aRows[$i][1] = _GUICtrlListView_GetItemText($g_idListview, $i, 2)
		If $i < 500 Then
			Local $sVersion = FileGetVersion($aRows[$i][0])
			If @error Or $sVersion = "" Then $sVersion = "Unavailable"
			$aRows[$i][2] = $sVersion
			$aRows[$i][3] = FileExists($aRows[$i][0] & ".bak")
		EndIf
	Next
	Local $sBase = _BuildDiagnosticReport($aRows, $g_bSearchCompleted)
	Local $sLog = GUICtrlRead($idLog)
	Local $sReport = $sBase & _DiagnosticLogSection($sLog, False)
	Local $hDialog = GUICreate("GenP-Auto Diagnostics", 760, 610, -1, -1, BitOR($WS_CAPTION, $WS_SYSMENU), -1, $MyhGUI)
	GUICtrlCreateLabel("Review before sharing. Recognized profile paths and personal names are hidden.", 16, 14, 728, 20)
	Local $idIncludeLog = GUICtrlCreateCheckbox("Include recent activity log", 16, 42, 280, 24)
	Local $idPreview = GUICtrlCreateEdit($sReport, 16, 76, 728, 446, BitOR($ES_READONLY, $ES_MULTILINE, $ES_AUTOVSCROLL, $WS_VSCROLL, $WS_HSCROLL))
	GUICtrlSetLimit($idPreview, 2000000)
	GUICtrlSetFont($idPreview, 9, 400, 0, "Consolas")
	Local $idStatus = GUICtrlCreateLabel("Nothing is uploaded. Copy or save the report to share it yourself.", 16, 534, 728, 20)
	Local $idCopy = GUICtrlCreateButton("Copy report", 334, 566, 128, 30)
	Local $idSave = GUICtrlCreateButton("Save report...", 474, 566, 128, 30)
	Local $idClose = GUICtrlCreateButton("Close", 614, 566, 130, 30)
	GUISetState(@SW_DISABLE, $MyhGUI)
	GUISetState(@SW_SHOW, $hDialog)
	While 1
		Local $aMessage = GUIGetMsg(1)
		If ($aMessage[0] = $GUI_EVENT_CLOSE And $aMessage[1] = $hDialog) Or $aMessage[0] = $idClose Then ExitLoop
		Switch $aMessage[0]
			Case $idIncludeLog
				$sReport = $sBase & _DiagnosticLogSection($sLog, _IsChecked($idIncludeLog))
				GUICtrlSetData($idPreview, $sReport)
				GUICtrlSetData($idStatus, "Preview updated. Review the report before sharing.")
			Case $idCopy
				If ClipPut($sReport) Then
					GUICtrlSetData($idStatus, "Report copied to the clipboard.")
				Else
					GUICtrlSetData($idStatus, "Could not access the clipboard. Try Save report instead.")
				EndIf
			Case $idSave
				Local $sPath = FileSaveDialog("Save diagnostic report", @MyDocumentsDir, "Text files (*.txt)", _
						BitOR($FD_PATHMUSTEXIST, $FD_PROMPTOVERWRITE), "GenP-diagnostics-" & @YEAR & @MON & @MDAY & ".txt", $hDialog)
				If @error Then ContinueLoop
				If _SaveDiagnosticReport($sPath, $sReport) Then
					GUICtrlSetData($idStatus, "Report saved.")
				Else
					GUICtrlSetData($idStatus, "Could not save the report. Choose another writable folder or filename.")
				EndIf
		EndSwitch
		Sleep(10)
	WEnd
	GUISetState(@SW_ENABLE, $MyhGUI)
	GUIDelete($hDialog)
	GUISwitch($MyhGUI)
	WinActivate($MyhGUI)
EndFunc

Func SendToClipBoard()
	If BitAND(GUICtrlGetState($idMemo), $GUI_HIDE) = $GUI_HIDE Then
		ClipPut(GUICtrlRead($idLog))
	Else
		ClipPut(GUICtrlRead($idMemo))
	EndIf
EndFunc

Func GUICtrlSetDataEx($hWnd, $sText, $bTS)
	If Not IsHWnd($hWnd) Then $hWnd = GUICtrlGetHandle($hWnd)
	Local $iLength = DllCall("user32.dll", "lresult", "SendMessageW", "hwnd", $hWnd, "uint", 0x000E, "wparam", 0, "lparam", 0)
	DllCall("user32.dll", "lresult", "SendMessageW", "hwnd", $hWnd, "uint", 0xB1, "wparam", $iLength[0], "lparam", $iLength[0])
	If $bTS = 1 Then
		Local $iData = @CRLF & $sText
	Else
		Local $iData = $sText
	EndIf
	DllCall("user32.dll", "lresult", "SendMessageW", "hwnd", $hWnd, "uint", 0xC2, "wparam", True, "wstr", $iData)
EndFunc

Func ProgressWrite($msg_Progress)
	If $g_bUiHeadless Then Return
	GUICtrlSetData($idProgressBar, $msg_Progress)
EndFunc

Func _SubProgressWrite($iPct)
	If $g_bUiHeadless Then Return
	If $idSubProgress > 0 Then GUICtrlSetData($idSubProgress, $iPct)
EndFunc
