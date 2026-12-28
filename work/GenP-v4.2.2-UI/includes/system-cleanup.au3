#include-once
; GenP-Auto engine module: Adobe process handling, caches, cleanup, Lightroom/CCX/update-service helpers.
; Moved 1:1 from the former monolith; behavior unchanged.

Func _CcxExtDir()
	Return EnvGet("CommonProgramFiles") & "\Adobe\UXP\extensions"
EndFunc

Func _CcxFolderVer($sName)
	Local $a = StringRegExp($sName, "^com\.adobe\.ccx\.start-([0-9]+(?:\.[0-9]+)*)$", 1)
	If @error Then Return ""
	Return $a[0]
EndFunc

Func _CcxVerCmp($sA, $sB)
	Local $aA = StringSplit($sA, ".", $STR_NOCOUNT)
	Local $aB = StringSplit($sB, ".", $STR_NOCOUNT)
	Local $iMax = (UBound($aA) > UBound($aB)) ? UBound($aA) : UBound($aB)
	For $i = 0 To $iMax - 1
		Local $nA = ($i < UBound($aA)) ? Number($aA[$i]) : 0
		Local $nB = ($i < UBound($aB)) ? Number($aB[$i]) : 0
		If $nA > $nB Then Return 1
		If $nA < $nB Then Return -1
	Next
	Return 0
EndFunc

Func _CcxRestoreFolderBaks($sFolder)
	Local $aBaks = _FileListToArrayRec($sFolder, "*.bak", $FLTAR_FILES, $FLTAR_RECUR, $FLTAR_NOSORT, $FLTAR_FULLPATH)
	If Not IsArray($aBaks) Then Return True
	Local $bOK = True
	For $i = 1 To $aBaks[0]
		Local $sOrig = StringTrimRight($aBaks[$i], 4)
		Local $sTemp = $sOrig & ".genp-restore-" & _CcxNonce()
		Local $sHash = _CcxFileHash($aBaks[$i])
		If $sHash = "" Or Not FileCopy($aBaks[$i], $sTemp, 0) Then
			FileDelete($sTemp)
			LogWrite(1, "CCX Start restore: could not stage backup; preserved " & $aBaks[$i])
			$bOK = False
			ContinueLoop
		EndIf
		If _CcxFileHash($sTemp) <> $sHash Or Not _CcxReplaceFile($sTemp, $sOrig) Then
			FileDelete($sTemp)
			LogWrite(1, "CCX Start restore: backup copy failed; preserved " & $aBaks[$i])
			$bOK = False
			ContinueLoop
		EndIf
		If _CcxFileHash($sOrig) = $sHash Then
			If Not FileDelete($aBaks[$i]) Then $bOK = False
		Else
			LogWrite(1, "CCX Start restore: output verification failed; preserved " & $aBaks[$i])
			$bOK = False
		EndIf
	Next
	Return $bOK
EndFunc

Func _EnsureCcxStartPinned()
	Local $sExt = _CcxExtDir()
	If Not FileExists($sExt) Then Return True
	Local $sKG = IniRead($sINIPath, "Options", "CcxKnownGood", "10.8.1")
	If $sKG <> "10.8.1" Then
		LogWrite(1, "CCX Start: no embedded package for configured version " & $sKG & "; no changes made.")
		Return False
	EndIf
	Local $sPinned = $sExt & "\com.adobe.ccx.start-" & $sKG
	Local $sStage = "", $sPrepared = ""
	If Not _CcxFolderReady($sPinned, $sKG, True) Then
		$sStage = _CcxStagePath($sExt)
		If Not DirCreate($sStage) Or Not _CcxExtractKnownGood($sStage, $sKG) Then
			LogWrite(1, "CCX Start: known-good package staging failed; active extensions and backups preserved.")
			If $sStage <> "" Then _CcxRemoveStage($sStage, $sExt)
			Return False
		EndIf
		$sPrepared = $sStage & "\com.adobe.ccx.start-" & $sKG
		If Not _CcxFolderReady($sPrepared, $sKG, True) Then
			LogWrite(1, "CCX Start: extracted package is incomplete; active extensions and backups preserved.")
			_CcxRemoveStage($sStage, $sExt)
			Return False
		EndIf
		If Not IniWrite($sPrepared & "\.genp-ccx-pin.ini", "Pin", "Generated", "1") Or Not IniWrite($sPrepared & "\.genp-ccx-pin.ini", "Pin", "KnownGood", $sKG) Then
			_CcxRemoveStage($sStage, $sExt)
			Return False
		EndIf
	EndIf
	Local $aMoves[0][2], $aDirs = _FileListToArray($sExt, "com.adobe.ccx.start-*", 2)
	If IsArray($aDirs) Then
		For $i = 1 To $aDirs[0]
			Local $sVer = _CcxFolderVer($aDirs[$i])
			If $sVer = "" Then ContinueLoop
			If _CcxVerCmp($sVer, $sKG) <= 0 And Not ($sPrepared <> "" And $sVer = $sKG) Then ContinueLoop
			Local $sSrc = $sExt & "\" & $aDirs[$i], $sDst = _CcxBackupPath($sExt & "\" & $aDirs[$i])
			If Not _CcxMoveDir($sSrc, $sDst) Then
				LogWrite(1, "CCX Start: extension move failed; rolling back: " & $sSrc)
				_CcxRollbackMoves($aMoves)
				If $sStage <> "" Then _CcxRemoveStage($sStage, $sExt)
				Return False
			EndIf
			_CcxJournalMove($aMoves, $sSrc, $sDst)
		Next
	EndIf
	If $sPrepared <> "" And Not _CcxMoveDir($sPrepared, $sPinned) Then
		LogWrite(1, "CCX Start: package activation failed; rolling back extension moves.")
		_CcxRollbackMoves($aMoves)
		_CcxRemoveStage($sStage, $sExt)
		Return False
	EndIf
	If $sStage <> "" Then _CcxRemoveStage($sStage, $sExt)
	LogWrite(1, "CCX Start: validated " & $sKG & " active; " & UBound($aMoves) & " original extension(s) preserved.")
	Return True
EndFunc

Func _RestoreCcxStart()
	Local $sExt = _CcxExtDir()
	If Not FileExists($sExt) Then Return True
	Local $sKG = IniRead($sINIPath, "Options", "CcxKnownGood", "10.8.1")
	If Not StringRegExp($sKG, "^[0-9]+(?:\.[0-9]+)*$") Then Return False
	Local $sPinned = $sExt & "\com.adobe.ccx.start-" & $sKG
	Local $bOwnedPin = IniRead($sPinned & "\.genp-ccx-pin.ini", "Pin", "Generated", "") = "1" And IniRead($sPinned & "\.genp-ccx-pin.ini", "Pin", "KnownGood", "") = $sKG
	Local $aOrig = _FileListToArray($sExt, "com.adobe.ccx.start-*.orig*", 2)
	Local $aPlan[0][2], $mDest = ObjCreate("Scripting.Dictionary")
	$mDest.CompareMode = 1
	If IsArray($aOrig) Then
		_ArraySort($aOrig, 1, 1)
		For $i = 1 To $aOrig[0]
			Local $sName = _CcxOriginalName($aOrig[$i])
			If $sName = "" Then ContinueLoop
			Local $sSrc = $sExt & "\" & $aOrig[$i], $sDst = $sExt & "\" & $sName
			If Not _CcxFolderReady($sSrc, _CcxFolderVer($sName)) Then
				LogWrite(1, "CCX Start restore: invalid original preserved for inspection: " & $sSrc)
				ContinueLoop
			EndIf
			If $mDest.Exists($sDst) Or (FileExists($sDst) And Not ($bOwnedPin And $sDst = $sPinned)) Then
				LogWrite(1, "CCX Start restore: active destination exists; backup preserved: " & $sSrc)
				ContinueLoop
			EndIf
			$mDest.Item($sDst) = 1
			_CcxJournalMove($aPlan, $sSrc, $sDst)
		Next
	EndIf
	If UBound($aPlan) = 0 Then
		LogWrite(1, "CCX Start restore: no usable restoration counterpart; current extension preserved.")
		Return True
	EndIf
	Local $sStage = "", $sSavedPin = ""
	If $bOwnedPin And FileExists($sPinned) Then
		$sStage = _CcxStagePath($sExt)
		$sSavedPin = $sStage & "\pinned"
		If Not DirCreate($sStage) Or Not _CcxMoveDir($sPinned, $sSavedPin) Then
			If $sStage <> "" Then _CcxRemoveStage($sStage, $sExt)
			LogWrite(1, "CCX Start restore: pinned extension is in use; nothing restored.")
			Return False
		EndIf
	EndIf
	Local $aMoves[0][2]
	For $i = 0 To UBound($aPlan) - 1
		If Not _CcxMoveDir($aPlan[$i][0], $aPlan[$i][1]) Then
			Local $bRolledBack = _CcxRollbackMoves($aMoves)
			If $sSavedPin <> "" Then
				If Not _CcxMoveDir($sSavedPin, $sPinned) Then $bRolledBack = False
			EndIf
			If $bRolledBack And $sStage <> "" Then _CcxRemoveStage($sStage, $sExt)
			LogWrite(1, "CCX Start restore: move failed; originals and pinned files preserved. Rollback complete: " & $bRolledBack)
			Return False
		EndIf
		_CcxJournalMove($aMoves, $aPlan[$i][0], $aPlan[$i][1])
	Next
	Local $bOK = True
	For $i = 0 To UBound($aMoves) - 1
		If Not _CcxRestoreFolderBaks($aMoves[$i][1]) Then $bOK = False
	Next
	If $sStage <> "" And Not _CcxRemoveStage($sStage, $sExt) Then $bOK = False
	LogWrite(1, "CCX Start restore: " & UBound($aMoves) & " original extension(s) restored; backup files retained on any copy failure.")
	Return $bOK
EndFunc

Func _CcxNonce()
	Return @YEAR & @MON & @MDAY & @HOUR & @MIN & @SEC & "." & @MSEC & "." & @AutoItPID & "." & StringReplace(String(TimerInit()), ".", "")
EndFunc

Func _CcxStagePath($sExt)
	Local $sStage
	Do
		$sStage = $sExt & "\.genp-ccx-stage-" & @AutoItPID & "." & Hex(Random(0, 0x7FFFFFFF, 1), 8)
	Until Not FileExists($sStage)
	Return $sStage
EndFunc

Func _CcxFileHash($sPath)
	Local $vHash = _Crypt_HashFile($sPath, $CALG_SHA_256)
	If @error Or BinaryLen($vHash) <> 32 Then Return ""
	Return String($vHash)
EndFunc

Func _CcxReplaceFile($sSource, $sDestination)
	Local $aMove = DllCall("kernel32.dll", "bool", "MoveFileExW", "wstr", $sSource, "wstr", $sDestination, "dword", 9)
	If @error Or Not IsArray($aMove) Then Return False
	Return $aMove[0] <> 0
EndFunc

Func _CcxMoveDir($sSource, $sDestination)
	If FileExists($sDestination) Then Return False
	Return DirMove($sSource, $sDestination, 0) <> 0
EndFunc

Func _CcxJournalMove(ByRef $aMoves, $sSource, $sDestination)
	Local $i = UBound($aMoves)
	ReDim $aMoves[$i + 1][2]
	$aMoves[$i][0] = $sSource
	$aMoves[$i][1] = $sDestination
EndFunc

Func _CcxRollbackMoves(ByRef $aMoves)
	Local $bOK = True
	For $i = UBound($aMoves) - 1 To 0 Step -1
		If Not _CcxMoveDir($aMoves[$i][1], $aMoves[$i][0]) Then
			LogWrite(1, "CCX Start: rollback could not restore " & $aMoves[$i][0] & "; preserved at " & $aMoves[$i][1])
			$bOK = False
		EndIf
	Next
	Return $bOK
EndFunc

Func _CcxBackupPath($sSource)
	If Not FileExists($sSource & ".orig") Then Return $sSource & ".orig"
	Local $sBackup
	Do
		$sBackup = $sSource & ".orig." & _CcxNonce()
	Until Not FileExists($sBackup)
	Return $sBackup
EndFunc

Func _CcxOriginalName($sName)
	Local $aMatch = StringRegExp($sName, "^(com\.adobe\.ccx\.start-[0-9]+(?:\.[0-9]+)*)\.orig(?:\.[0-9]+)*$", 1)
	If @error Or Not IsArray($aMatch) Then Return ""
	Return $aMatch[0]
EndFunc

Func _CcxFolderReady($sFolder, $sVersion, $bKnownGood = False)
	If Not StringRegExp($sVersion, "^[0-9]+(?:\.[0-9]+)*$") Then Return False
	Local $sManifest = FileRead($sFolder & "\manifest.json")
	If @error Or Not StringRegExp($sManifest, '"id"\s*:\s*"com\.adobe\.ccx\.start"') Then Return False
	If Not StringRegExp($sManifest, '"version"\s*:\s*"' & StringReplace($sVersion, ".", "\.") & '(?:\.[0-9]+)*"') Then Return False
	Local $aMain = StringRegExp($sManifest, '"main"\s*:\s*"([^"\\:]+)"', 1)
	If @error Or Not IsArray($aMain) Then Return False
	If StringInStr($aMain[0], "..") Or StringLeft($aMain[0], 1) = "/" Or FileGetSize($sFolder & "\" & $aMain[0]) <= 0 Then Return False
	If $bKnownGood Then
		Local $aRequired[5] = ["index.html", "css\styles.css", "css\app.css", "js\0.bundle.js", "js\4.js"]
		For $sRequired In $aRequired
			If FileGetSize($sFolder & "\" & $sRequired) <= 0 Then Return False
		Next
	EndIf
	Return True
EndFunc

Func _CcxRemoveStage($sStage, $sExt)
	Local $sResolved = _PathFull($sStage), $sRoot = StringRegExpReplace(_PathFull($sExt), "\\+$", "")
	If StringLeft(StringLower($sResolved), StringLen($sRoot) + 17) <> StringLower($sRoot & "\.genp-ccx-stage-") Then Return False
	If Not FileExists($sResolved) Then Return True
	Return DirRemove($sResolved, 1) <> 0
EndFunc

Func _CcxExtractKnownGood($sStage, $sVersion)
	If $sVersion <> "10.8.1" Then Return False
	Local $sZip = $sStage & "\ccx-start.zip"
	If Not FileInstall("resources\ccx-start-10.8.1.zip", $sZip, 0) Then Return False
	Local $sScript = $sStage & "\extract.ps1"
	Local $sPS = "$ErrorActionPreference='Stop'" & @CRLF & _
			"try { Expand-Archive -LiteralPath '" & StringReplace($sZip, "'", "''") & "' -DestinationPath '" & StringReplace($sStage, "'", "''") & "' -Force; exit 0 } catch { exit 1 }" & @CRLF
	Local $hFile = FileOpen($sScript, BitOR($FO_OVERWRITE, $FO_UTF8))
	If $hFile = -1 Then Return False
	Local $bWritten = FileWrite($hFile, $sPS)
	FileClose($hFile)
	If Not $bWritten Then Return False
	Local $sPowerShell = @SystemDir & "\WindowsPowerShell\v1.0\powershell.exe"
	Local $iPID = Run('"' & $sPowerShell & '" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' & $sScript & '"', "", @SW_HIDE)
	If @error Or $iPID = 0 Then Return False
	Local $aHandle = DllCall("kernel32.dll", "handle", "OpenProcess", "dword", 0x101000, "bool", False, "dword", $iPID)
	If @error Or Not IsArray($aHandle) Then
		ProcessClose($iPID)
		Return False
	EndIf
	If Not $aHandle[0] Then
		ProcessClose($iPID)
		Return False
	EndIf
	Local $aWait = DllCall("kernel32.dll", "dword", "WaitForSingleObject", "handle", $aHandle[0], "dword", 120000)
	Local $bExited = Not @error And IsArray($aWait)
	If $bExited Then $bExited = $aWait[0] = 0
	Local $aExit = DllCall("kernel32.dll", "bool", "GetExitCodeProcess", "handle", $aHandle[0], "dword*", 0)
	Local $bExitRead = Not @error And IsArray($aExit)
	DllCall("kernel32.dll", "bool", "CloseHandle", "handle", $aHandle[0])
	If Not $bExited Or Not $bExitRead Then
		ProcessClose($iPID)
		ProcessWaitClose($iPID, 5)
		LogWrite(1, "CCX Start: extraction timed out or its exit status was unavailable; activation cancelled.")
		Return False
	EndIf
	If Not $aExit[0] Or $aExit[2] <> 0 Then Return False
	Return _CcxFolderReady($sStage & "\com.adobe.ccx.start-" & $sVersion, $sVersion, True)
EndFunc

Func _LightroomGuardActive()
	Local $aSession = DllCall("kernel32.dll", "bool", "ProcessIdToSessionId", "dword", @AutoItPID, "dword*", 0)
	If @error Or Not IsArray($aSession) Then Return False
	If Not $aSession[0] Then Return False
	Local $aMutex = DllCall("kernel32.dll", "handle", "OpenMutexW", "dword", 0x00100000, "bool", False, "wstr", "Local\LightroomServiceDialogGuard-" & $aSession[2])
	If @error Or Not IsArray($aMutex) Then Return False
	If $aMutex[0] = 0 Then Return False
	DllCall("kernel32.dll", "bool", "CloseHandle", "handle", $aMutex[0])
	Return True
EndFunc

Func _RefreshLightroomGuard($bForce = False)
	If Not $g_idLightroomGuard Or $g_bIsPatching Then Return
	If Not $bForce And TimerDiff($g_tLightroomGuardPoll) < 500 Then Return
	$g_tLightroomGuardPoll = TimerInit()
	Local $bActive = _LightroomGuardActive()
	If $g_sLightroomGuardPending <> "" Then
		Local $bComplete = ($g_sLightroomGuardPending = "starting" And $bActive) Or ($g_sLightroomGuardPending = "stopping" And Not $bActive)
		If Not $bComplete And TimerDiff($g_tLightroomGuardPending) < 10000 Then Return
		If Not $bComplete Then MemoWrite(@CRLF & "Lightroom guard could not finish " & $g_sLightroomGuardPending & ". Check guard.log and Windows .NET Framework 4.x.")
		$g_sLightroomGuardPending = ""
	EndIf
	GUICtrlSetData($g_idLightroomGuard, $bActive ? "Stop Lightroom guard" : "Enable Lightroom guard")
	GUICtrlSetData($g_idLightroomGuardStatus, $bActive ? "Guard: watching" : "Guard: off")
	GUICtrlSetState($g_idLightroomGuard, $GUI_ENABLE)
EndFunc

Func _LightroomGuardIsClassic($sPath)
	If Not FileExists($sPath) Or StringLower(StringRegExpReplace($sPath, "^.*\\", "")) <> "lightroom.exe" Then Return False
	Return FileGetVersion($sPath, "ProductName") = "Adobe Lightroom Classic"
EndFunc

Func _LightroomGuardFindExe()
	Local $sRemembered = IniRead($sINIPath, "Options", "LightroomGuardPath", "")
	If _LightroomGuardIsClassic($sRemembered) Then Return $sRemembered
	Local $aRunning = ProcessList("Lightroom.exe")
	For $i = 1 To $aRunning[0][0]
		Local $sRunningPath = _WinAPI_GetProcessFileName($aRunning[$i][1])
		If _LightroomGuardIsClassic($sRunningPath) Then Return $sRunningPath
	Next
	Local $aCandidates[4] = [@ProgramFilesDir & "\Adobe\Adobe Lightroom Classic\Lightroom.exe", _
			RegRead("HKLM64\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Lightroom.exe", ""), _
			RegRead("HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Lightroom.exe", ""), _
			RegRead("HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Lightroom.exe", "")]
	For $sCandidate In $aCandidates
		If _LightroomGuardIsClassic($sCandidate) Then Return $sCandidate
	Next
	Local $sSelected = FileOpenDialog("Select Lightroom Classic", @ProgramFilesDir & "\Adobe", "Lightroom Classic (Lightroom.exe)", 3, "Lightroom.exe", $MyhGUI)
	If @error Then Return ""
	If _LightroomGuardIsClassic($sSelected) Then Return $sSelected
	MsgBox($MB_ICONERROR, "Lightroom dialog guard", "Select the installed Lightroom Classic executable.")
	Return ""
EndFunc

Func _DeployLightroomGuard()
	If EnvGet("LOCALAPPDATA") = "" Then Return SetError(1, 0, "")
	If Not DirCreate($g_sLightroomGuardDir) Then Return SetError(2, 0, "")
	Local $sManifest = $g_sLightroomGuardDir & "\bundle.ini"
	If Not FileInstall("resources\lightroom\guard.ini", $sManifest, 1) Then Return SetError(3, 0, "")
	Local $sHash = IniRead($sManifest, "Guard", "SHA256", "")
	If Not StringRegExp($sHash, "^[0-9a-f]{64}$") Then Return SetError(4, 0, "")
	Local $sDir = $g_sLightroomGuardDir & "\" & StringLeft($sHash, 16)
	Local $sExe = $sDir & "\LightroomServiceGuard.exe"
	If FileExists($sExe) And _DiagnosticSHA256($sExe) = $sHash Then Return $sExe
	If Not DirCreate($sDir) Then Return SetError(5, 0, "")
	If Not FileInstall("resources\lightroom\LightroomServiceGuard.exe", $sExe, 1) Then Return SetError(6, 0, "")
	If _DiagnosticSHA256($sExe) <> $sHash Then Return SetError(7, 0, "")
	Return $sExe
EndFunc

Func _ToggleLightroomGuard()
	If $g_sLightroomGuardPending <> "" Then Return
	If _LightroomGuardActive() Then
		Local $hStop = FileOpen($g_sLightroomGuardDir & "\stop.request", 2)
		If $hStop = -1 Then
			MsgBox($MB_ICONERROR, "Lightroom dialog guard", "Could not write the guard stop request.")
			Return
		EndIf
		Local $bWritten = FileWrite($hStop, "Stop requested by GenP " & @AutoItPID)
		Local $bClosed = FileClose($hStop)
		If Not $bWritten Or Not $bClosed Then Return
		$g_sLightroomGuardPending = "stopping"
		MemoWrite(@CRLF & "Stopping Lightroom dialog guard.")
	Else
		Local $sLightroom = _LightroomGuardFindExe()
		If $sLightroom = "" Then Return
		Local $sGuard = _DeployLightroomGuard()
		If @error Or $sGuard = "" Then
			MsgBox($MB_ICONERROR, "Lightroom dialog guard", "Could not extract and verify the bundled dialog guard. Check folder permissions and rebuild if necessary.")
			Return
		EndIf
		Local $sStopFile = $g_sLightroomGuardDir & "\stop.request"
		If FileExists($sStopFile) And Not FileDelete($sStopFile) Then Return
		Local $sCommand = '"' & $sGuard & '" --watch "' & $sLightroom & '" "' & $g_sLightroomGuardDir & '\guard.log" "' & $sStopFile & '" ' & @AutoItPID
		If Not Run($sCommand, $g_sLightroomGuardDir, @SW_HIDE) Then
			MsgBox($MB_ICONERROR, "Lightroom dialog guard", "The bundled dialog guard could not start.")
			Return
		EndIf
		IniWrite($sINIPath, "Options", "LightroomGuardPath", $sLightroom)
		$g_sLightroomGuardPending = "starting"
		MemoWrite(@CRLF & "Starting Lightroom service-popup watcher (12082).")
	EndIf
	$g_tLightroomGuardPending = TimerInit()
	GUICtrlSetData($g_idLightroomGuardStatus, $g_sLightroomGuardPending = "starting" ? "Guard: starting..." : "Guard: stopping...")
	GUICtrlSetState($g_idLightroomGuard, $GUI_DISABLE)
EndFunc

Func _RunFullAdobeClean()
	Local $sWorkerDir = @TempDir & "\GenP-AdobeClean-" & @AutoItPID & "-" & @MSEC
	If Not DirCreate($sWorkerDir) Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Full Adobe Clean", "Could not create the cleanup working folder.")
		Return
	EndIf
	Local $sWorker = $sWorkerDir & "\FullAdobeClean.ps1"
	FileInstall("resources\FullAdobeClean.ps1", $sWorker, 1)
	If Not FileExists($sWorker) Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Full Adobe Clean", "Could not extract the cleanup tool.")
		DirRemove($sWorkerDir, 1)
		Return
	EndIf
	GUISetState(@SW_DISABLE, $MyhGUI)
	Local $sPowerShell = @WindowsDir & "\System32\WindowsPowerShell\v1.0\powershell.exe"
	Local $iResult = RunWait('"' & $sPowerShell & '" -NoProfile -STA -ExecutionPolicy Bypass -File "' & $sWorker & '" -CallerPath "' & @AutoItExe & '"', $sWorkerDir, @SW_HIDE)
	Local $iLaunchError = @error
	GUISetState(@SW_ENABLE, $MyhGUI)
	WinActivate($MyhGUI)
	If $iLaunchError Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Full Adobe Clean", "Could not launch Windows PowerShell. No cleanup was started.")
	Else
		LogWrite(1, "Full Adobe Clean returned " & $iResult & " (0 = verified complete, 1 = failed/partial, 2 = cancelled).")
		If $iResult <> 2 Then
			_GUICtrlListView_DeleteAllItems($idListview)
			$g_bSearchCompleted = False
			$fFilesListed = 0
			ReDim $g_aAllFiles[0][6]
			$g_mCheckedState.RemoveAll()
			GUICtrlSetState($idBtnCure, $GUI_DISABLE)
			GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
			MemoWrite(@CRLF & "Full Adobe Clean finished. Review its result. Restart Windows before reinstalling; search again afterward.")
		EndIf
	EndIf
	DirRemove($sWorkerDir, 1)
EndFunc

Func _RunFinalCleanCheck()
	Local $sReport = ""

	Local $sWinDrive   = StringUpper(StringLeft(@WindowsDir, 2))
	Local $sMyDefDrive = StringUpper(StringLeft($MyDefPath, 2))
	Local $sExtraDrives = _PickExtraAdobeDrives($sWinDrive, $sMyDefDrive)

	Local $aFCCPos = WinGetPos($MyhGUI)
	Local $iFCCW = 380, $iFCCH = 76
	Local $hFCCStatus = GUICreate("Final Adobe Clean Check", $iFCCW, $iFCCH, _
			$aFCCPos[0] + ($aFCCPos[2] - $iFCCW) / 2, _
			$aFCCPos[1] + ($aFCCPos[3] - $iFCCH) / 2, _
			BitOR($WS_POPUP, $WS_CAPTION), $WS_EX_TOPMOST)
	Local $idStepLabel = GUICtrlCreateLabel("Starting...", 10, 12, $iFCCW - 20, 20)
	Local $idStepBar   = GUICtrlCreateProgress(10, 42, $iFCCW - 20, 16)
	GUISetState(@SW_DISABLE, $MyhGUI)
	GUISetState(@SW_SHOW, $hFCCStatus)

	GUICtrlSetData($idStepLabel, "Removing windows defender firewall rules...")
	GUICtrlSetData($idStepBar, 10)
	If CheckThirdPartyFirewall() Then
		$sReport &= "Firewall rules:   Third-party firewall active - remove Adobe rules manually." & @CRLF
		MsgBox(BitOR($MB_OK, $MB_ICONEXCLAMATION), "Final Adobe Clean Check  -  Firewall", _
				"A third-party firewall is active on this system." & @CRLF & @CRLF & _
				"GenP cannot automatically check or remove Adobe firewall rules." & @CRLF & @CRLF & _
				"Please open your firewall software, remove any Adobe outbound rules" & @CRLF & _
				"manually, then click OK to continue.")
	ElseIf _WinFirewallServiceReady() Then
		Local $sFWPS = 'powershell.exe -NoProfile -Command "' & _
			"$r = 0; " & _
			"Get-NetFirewallRule -Direction Outbound -ErrorAction SilentlyContinue | " & _
			"Where-Object { $_.DisplayName -like 'Adobe-Block*' -or $_.Group -eq 'GenP NGL Firewall' } | " & _
			"ForEach-Object { Remove-NetFirewallRule -Name $_.Name -ErrorAction SilentlyContinue; $r++ }; " & _
			"Write-Output $r"""
		Local $iPIDFW = Run(@ComSpec & " /c " & $sFWPS, "", @SW_HIDE, $STDOUT_CHILD)
		ProcessWaitClose($iPIDFW, 15000)
		Local $iFWRemoved = Int(StringStripWS(StdoutRead($iPIDFW), 3))
		If $iFWRemoved > 0 Then
			$sReport &= "Firewall rules:   " & $iFWRemoved & " GenP rule(s) removed." & @CRLF
			MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Firewall", _
					"Firewall rules: " & $iFWRemoved & " GenP Adobe rule(s) removed." & @CRLF & @CRLF & _
					"Click OK to continue.")
		Else
			$sReport &= "Firewall rules:   None found." & @CRLF
			MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Firewall", _
					"Firewall rules: none found  -  all clear." & @CRLF & @CRLF & _
					"Click OK to continue.")
		EndIf
	Else
		$sReport &= "Firewall rules:   Windows Firewall service unavailable - skipped." & @CRLF
	EndIf

	GUICtrlSetData($idStepLabel, "Checking proxy and mitmproxy...")
	GUICtrlSetData($idStepBar, 20)
	Local $bMitmInstalled = _IsMitmproxyInstalled()
	If $bMitmInstalled Then
		_RemoveMitmproxy()
		$sReport &= "Proxy/mitmproxy:  Stopped, certificate removed, files deleted." & @CRLF
	ElseIf _IsWindowsProxyOn() Then
		_DisableWindowsProxy()
		RunWait(@ComSpec & " /c netsh winhttp reset proxy", "", @SW_HIDE)
		$sReport &= "Proxy:            Windows proxy disabled." & @CRLF
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Proxy", _
				"Proxy: Windows system proxy has been disabled." & @CRLF & @CRLF & _
				"Click OK to continue.")
	Else
		$sReport &= "Proxy/mitmproxy:  Not configured." & @CRLF
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Proxy", _
				"Proxy / mitmproxy: not configured  -  all clear." & @CRLF & @CRLF & _
				"Click OK to continue.")
	EndIf

	GUICtrlSetData($idStepLabel, "Removing scheduled tasks and log files...")
	GUICtrlSetData($idStepBar, 33)
	Local $sTaskReport = ""
	If _IsHostsAutoUpdateInstalled() Then
		_RemoveHostsAutoUpdate(True)
		$sTaskReport &= "UpdateHostsFile task removed"
	EndIf
	If _IsGudeCleanupInstalled() Then
		_RemoveGudeCleanup()
		$sTaskReport &= ($sTaskReport <> "" ? ", " : "") & "Gude Log Cleanup task removed"
	EndIf
	If FileExists($g_sHAU_LOG_TARGET) Then FileDelete($g_sHAU_LOG_TARGET)
	If FileExists($g_sGUDE_LOG_TARGET) Then FileDelete($g_sGUDE_LOG_TARGET)
	$sReport &= "Scheduled tasks:  " & ($sTaskReport <> "" ? $sTaskReport & "." : "No GenP tasks found.") & @CRLF
	MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Scheduled Tasks", _
			"Scheduled tasks:" & @CRLF & @CRLF & _
			($sTaskReport <> "" ? $sTaskReport & "." : "No GenP tasks found  -  all clear.") & @CRLF & @CRLF & _
			"Click OK to continue.")

	GUICtrlSetData($idStepLabel, "Cleaning hosts file...")
	GUICtrlSetData($idStepBar, 46)
	Local $sHostsPath = @WindowsDir & "\System32\drivers\etc\hosts"
	Local $sHMarker   = "# START - Adobe Blocklist"
	FileSetAttrib($sHostsPath, "-R")
	Local $sHostsContent = FileRead($sHostsPath)
	Local $sHostsMsg = ""
	If Not @error And StringInStr($sHostsContent, $sHMarker) Then
		$sHostsContent = StringRegExpReplace($sHostsContent, "(?s)# START - Adobe Blocklist.*?# END - Adobe Blocklist", "")
		Local $hHF = FileOpen($sHostsPath, 2)
		FileWrite($hHF, $sHostsContent)
		FileClose($hHF)
		$sHostsMsg = "GenP blocklist entries removed."
	Else
		$sHostsMsg = "No GenP entries found."
	EndIf
	$sHostsContent = FileRead($sHostsPath)
	Local $aHLines = StringSplit($sHostsContent, @LF, 1)
	Local $bHasAdobeLines = False
	For $iHL = 1 To $aHLines[0]
		Local $sHL = StringStripWS($aHLines[$iHL], 3)
		If $sHL = "" Or StringLeft($sHL, 1) = "#" Then ContinueLoop
		If StringInStr(StringLower($sHL), "adobe") Then
			$bHasAdobeLines = True
			ExitLoop
		EndIf
	Next
	Local $sEtcDir = @WindowsDir & "\System32\drivers\etc\"
	If $bHasAdobeLines Then
		Local $sHostsPlain = $sEtcDir & "hosts.plain"
		If FileExists($sHostsPlain) Then
			$sHostsMsg &= "  Additional Adobe entries found  -  please replace manually (see below)."
			MsgBox(BitOR($MB_OK, $MB_ICONEXCLAMATION), "Final Adobe Clean Check  -  Hosts File", _
					"Adobe entries were still found in your hosts file." & @CRLF & @CRLF & _
					"Your original backup (hosts.plain) exists. Please replace your" & @CRLF & _
					"hosts file with either:" & @CRLF & @CRLF & _
					"  1) Your backup file at:" & @CRLF & _
					"     C:\Windows\System32\drivers\etc\hosts.plain" & @CRLF & @CRLF & _
					"  2) A clean default containing only:" & @CRLF & _
					"     127.0.0.1 localhost" & @CRLF & _
					"     ::1 localhost" & @CRLF & @CRLF & _
					"Then click OK to continue.")
		Else
			Local $hHF2 = FileOpen($sHostsPath, 2)
			FileWrite($hHF2, "127.0.0.1 localhost" & @CRLF & "::1 localhost" & @CRLF)
			FileClose($hHF2)
			$sHostsMsg &= "  Additional Adobe entries found  -  replaced with clean default."
			MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Hosts File", _
					"Adobe entries were found in your hosts file." & @CRLF & @CRLF & _
					"Your hosts file has been replaced with a clean default." & @CRLF & @CRLF & _
					"Click OK to confirm and continue.")
		EndIf
	Else
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Hosts File", _
				"Hosts file is clean." & @CRLF & @CRLF & _
				$sHostsMsg & @CRLF & @CRLF & _
				"Click OK to continue.")
		If FileExists($sEtcDir & "hosts.plain") Then
			MsgBox(BitOR($MB_OK, $MB_ICONEXCLAMATION), "Final Adobe Clean Check  -  Hosts File", _
					"A hosts.plain backup was found from GenP's UpdateHosts feature." & @CRLF & @CRLF & _
					"Your hosts file looks clean, but this backup still exists. Please either:" & @CRLF & @CRLF & _
					"  1) Restore from it if you want your original hosts file back" & @CRLF & _
					"  2) Or delete it if your current hosts file is already correct" & @CRLF & @CRLF & _
					"Location: " & $sEtcDir & "hosts.plain" & @CRLF & @CRLF & _
					"Click OK once done.")
		EndIf
	EndIf
	Local $sEtcBaks = ""
	Local $hEtcBak = FileFindFirstFile($sEtcDir & "*.bak")
	If $hEtcBak <> -1 Then
		While True
			Local $sEtcBakName = FileFindNextFile($hEtcBak)
			If @error Then ExitLoop
			$sEtcBaks &= "  - " & $sEtcDir & $sEtcBakName & @CRLF
		WEnd
		FileClose($hEtcBak)
	EndIf
	If $sEtcBaks <> "" Then
		$sReport &= "Hosts .bak files: Stray backup(s) found (remove manually):" & @CRLF & $sEtcBaks
		MsgBox(BitOR($MB_OK, $MB_ICONEXCLAMATION), "Final Adobe Clean Check  -  Hosts Backups", _
				"Stray backup file(s) found in your hosts directory." & @CRLF & @CRLF & _
				"Please delete these manually, then click OK to continue:" & @CRLF & @CRLF & _
				$sEtcBaks)
	EndIf
	FileSetAttrib($sHostsPath, "+R")
	$sReport &= "Hosts file:       " & $sHostsMsg & @CRLF

	GUICtrlSetData($idStepLabel, "Removing leftover .bak files...")
	GUICtrlSetData($idStepBar, 58)
	Local $iBakTotal = _FinalCheck_RemoveBaks($MyDefPath)
	Local $sBakStd64 = EnvGet("ProgramFiles")       & "\Adobe"
	Local $sBakStd32 = EnvGet("ProgramFiles(x86)") & "\Adobe"
	If FileExists($sBakStd64) And StringLower($sBakStd64) <> StringLower($MyDefPath) Then $iBakTotal += _FinalCheck_RemoveBaks($sBakStd64)
	If FileExists($sBakStd32) And StringLower($sBakStd32) <> StringLower($MyDefPath) Then $iBakTotal += _FinalCheck_RemoveBaks($sBakStd32)
	Local $sACC32 = EnvGet("ProgramFiles(x86)") & "\Common Files\Adobe"
	Local $sACC64 = EnvGet("ProgramFiles")      & "\Common Files\Adobe"
	If FileExists($sACC32) Then $iBakTotal += _FinalCheck_RemoveBaks($sACC32)
	If FileExists($sACC64) Then $iBakTotal += _FinalCheck_RemoveBaks($sACC64)
	If $sMyDefDrive <> $sWinDrive Then
		Local $sMyPF64  = $sMyDefDrive & "\Program Files\Adobe"
		Local $sMyPF32  = $sMyDefDrive & "\Program Files (x86)\Adobe"
		Local $sMyACC64 = $sMyDefDrive & "\Program Files\Common Files\Adobe"
		Local $sMyACC32 = $sMyDefDrive & "\Program Files (x86)\Common Files\Adobe"
		If FileExists($sMyPF64)  And StringLower($sMyPF64)  <> StringLower($MyDefPath) Then $iBakTotal += _FinalCheck_RemoveBaks($sMyPF64)
		If FileExists($sMyPF32)  And StringLower($sMyPF32)  <> StringLower($MyDefPath) Then $iBakTotal += _FinalCheck_RemoveBaks($sMyPF32)
		If FileExists($sMyACC64) Then $iBakTotal += _FinalCheck_RemoveBaks($sMyACC64)
		If FileExists($sMyACC32) Then $iBakTotal += _FinalCheck_RemoveBaks($sMyACC32)
	EndIf
	If $sExtraDrives <> "" Then
		Local $aDriveList = StringSplit(StringReplace(StringReplace($sExtraDrives, " ", ""), ":", ""), ",", 1)
		For $k = 1 To $aDriveList[0]
			Local $sDL = StringUpper(StringLeft(StringStripWS($aDriveList[$k], 3), 1))
			If $sDL = "" Or $sDL = StringLeft($sWinDrive, 1) Or $sDL = StringLeft($sMyDefDrive, 1) Then ContinueLoop
			Local $sExPF64  = $sDL & ":\Program Files\Adobe"
			Local $sExPF32  = $sDL & ":\Program Files (x86)\Adobe"
			Local $sExACC64 = $sDL & ":\Program Files\Common Files\Adobe"
			Local $sExACC32 = $sDL & ":\Program Files (x86)\Common Files\Adobe"
			If FileExists($sExPF64)  Then $iBakTotal += _FinalCheck_RemoveBaks($sExPF64)
			If FileExists($sExPF32)  Then $iBakTotal += _FinalCheck_RemoveBaks($sExPF32)
			If FileExists($sExACC64) Then $iBakTotal += _FinalCheck_RemoveBaks($sExACC64)
			If FileExists($sExACC32) Then $iBakTotal += _FinalCheck_RemoveBaks($sExACC32)
		Next
	EndIf
	$sReport &= ".bak files:       " & $iBakTotal & " backup file(s) deleted." & @CRLF
	MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Backup Files", _
			".bak backup files: " & ($iBakTotal > 0 ? $iBakTotal & " file(s) removed." : "None found  -  all clear.") & @CRLF & @CRLF & _
			"Click OK to continue.")

	GUICtrlSetData($idStepLabel, "Checking remaining adobe folders...")
	GUICtrlSetData($idStepBar, 68)
	Local $sRemaining = ""
	Local $hDF = FileFindFirstFile($MyDefPath & "\*")
	If $hDF <> -1 Then
		While True
			Local $sDFEntry = FileFindNextFile($hDF)
			If @error Then ExitLoop
			If StringInStr(FileGetAttrib($MyDefPath & "\" & $sDFEntry), "D") Then
				$sRemaining &= "  - " & $sDFEntry & @CRLF
			EndIf
		WEnd
		FileClose($hDF)
	EndIf
	If $sRemaining <> "" Then
		$sReport &= "Adobe folders:    Still present (uninstall via CC or Control Panel):" & @CRLF & $sRemaining
		MsgBox(BitOR($MB_OK, $MB_ICONEXCLAMATION), "Final Adobe Clean Check  -  Adobe Folders", _
				"The following Adobe installation folders are still present." & @CRLF & _
				"Please uninstall via Creative Cloud or Control Panel, or delete manually." & @CRLF & _
				"Click OK once cleared to continue:" & @CRLF & @CRLF & _
				$sRemaining)
	Else
		$sReport &= "Adobe folders:    None found in set path." & @CRLF
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Adobe Folders", _
				"Adobe installation folders: all clear." & @CRLF & @CRLF & _
				"Click OK to continue.")
	EndIf

	GUICtrlSetData($idStepLabel, "Checking AppData and Temp for Adobe folders...")
	GUICtrlSetData($idStepBar, 78)
	Local $sUserFolders = ""
	Local $sAppData   = EnvGet("APPDATA")
	Local $sLocalApp  = EnvGet("LOCALAPPDATA")
	Local $sTempDir   = EnvGet("TEMP")
	If $sAppData  = "" Then $sAppData  = @AppDataDir
	If $sLocalApp = "" Then $sLocalApp = @LocalAppDataDir
	If $sTempDir  = "" Then $sTempDir  = @TempDir
	If FileExists($sAppData  & "\Adobe") Then $sUserFolders &= "  - %AppData%\Adobe" & @CRLF
	If FileExists($sLocalApp & "\Adobe") Then $sUserFolders &= "  - %LocalAppData%\Adobe" & @CRLF
	If FileExists($sTempDir  & "\Adobe") Then $sUserFolders &= "  - %Temp%\Adobe" & @CRLF
	If $sUserFolders <> "" Then
		$sReport &= "AppData folders:  Still present (clear manually):" & @CRLF & $sUserFolders
		MsgBox(BitOR($MB_OK, $MB_ICONEXCLAMATION), "Final Adobe Clean Check  -  AppData Folders", _
				"The following Adobe folders were found in user directories." & @CRLF & _
				"Please delete these manually, then click OK to continue:" & @CRLF & @CRLF & _
				$sUserFolders)
	Else
		$sReport &= "AppData folders:  No Adobe folders found." & @CRLF
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  AppData Folders", _
				"AppData and Temp Adobe folders: all clear." & @CRLF & @CRLF & _
				"Click OK to continue.")
	EndIf

	GUICtrlSetData($idStepLabel, "Restoring wintrust registry keys...")
	GUICtrlSetData($idStepBar, 87)
	Local $iIFEO    = RegRead($g_sWT_IFEO, "DevOverrideEnable")
	Local $iIFEOErr  = @error
	Local $iSxS     = RegRead($g_sWT_SxS, "DevOverrideEnable")
	Local $iSxSErr   = @error
	Local $iWT64    = RegRead($g_sWT_WT64, "EnableCertPaddingCheck")
	Local $iWT64Err  = @error
	Local $iWT32    = RegRead($g_sWT_WT32, "EnableCertPaddingCheck")
	Local $iWT32Err  = @error
	Local $bWTNeedsRestore = ($iIFEOErr = 0 And $iIFEO = 1) _
			Or ($iSxSErr = 0 And $iSxS = 1) _
			Or ($iWT64Err = 0 And $iWT64 = 0) _
			Or ($iWT32Err = 0 And $iWT32 = 0)
	If $bWTNeedsRestore Then
		Local $iWTFixed = 0
		RegWrite($g_sWT_IFEO, "DevOverrideEnable", "REG_DWORD", 0)
		If @error = 0 Then $iWTFixed += 1
		RegWrite($g_sWT_SxS, "DevOverrideEnable", "REG_DWORD", 0)
		If @error = 0 Then $iWTFixed += 1
		RegWrite($g_sWT_WT64, "EnableCertPaddingCheck", "REG_DWORD", 1)
		If @error = 0 Then $iWTFixed += 1
		RegWrite($g_sWT_WT32, "EnableCertPaddingCheck", "REG_DWORD", 1)
		If @error = 0 Then $iWTFixed += 1
		Local $sWTMsg = ""
		If $iWTFixed = 4 Then
			$sWTMsg = "Fully restored (DevOverride cleared, CertPadding re-enabled)."
		Else
			$sWTMsg = "Could not be restored - disable your antivirus and run Final Adobe Clean Check again."
		EndIf
		$sReport &= "WinTrust keys:    " & $sWTMsg & @CRLF
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  WinTrust", _
				"WinTrust registry keys:" & @CRLF & @CRLF & _
				$sWTMsg & @CRLF & @CRLF & _
				"Click OK to confirm and continue.")
	Else
		$sReport &= "WinTrust keys:    Already at secure defaults." & @CRLF
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  WinTrust", _
				"WinTrust registry keys: already at secure defaults." & @CRLF & @CRLF & _
				"Click OK to continue.")
	EndIf

	GUICtrlSetData($idStepLabel, "Checking registry for Adobe entries...")
	GUICtrlSetData($idStepBar, 96)
	Local $sRegKeys = ""
	RegEnumKey("HKLM\SOFTWARE\Adobe", 1)
	If @error <> 1 Then $sRegKeys &= "  - HKLM\SOFTWARE\Adobe" & @CRLF
	RegEnumKey("HKLM\SOFTWARE\WOW6432Node\Adobe", 1)
	If @error <> 1 Then $sRegKeys &= "  - HKLM\SOFTWARE\WOW6432Node\Adobe" & @CRLF
	RegEnumKey("HKCU\SOFTWARE\Adobe", 1)
	If @error <> 1 Then $sRegKeys &= "  - HKCU\SOFTWARE\Adobe" & @CRLF
	If $sRegKeys <> "" Then
		$sReport &= "Registry:         Adobe entries still present (clear via Registry Editor):" & @CRLF & $sRegKeys
		MsgBox(BitOR($MB_OK, $MB_ICONEXCLAMATION), "Final Adobe Clean Check  -  Registry", _
				"Adobe entries were found in the registry." & @CRLF & _
				"Please open Registry Editor (regedit), remove the following keys," & @CRLF & _
				"then click OK to continue:" & @CRLF & @CRLF & _
				$sRegKeys)
	Else
		$sReport &= "Registry:         No Adobe entries found." & @CRLF
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check  -  Registry", _
				"Registry: no Adobe entries found  -  all clear." & @CRLF & @CRLF & _
				"Click OK to continue.")
	EndIf

	GUICtrlSetData($idStepLabel, "Restoring CCX Start home to Adobe defaults...")
	_RestoreCcxStart()
	$sReport &= "CCX Start home:   restored to Adobe defaults (pinned copy removed, .orig cleared)." & @CRLF

	GUICtrlSetData($idStepLabel, "Wiping Adobe license caches (full reset)...")
	_WipeAdobeLicenseCaches()
	$sReport &= "License caches:   wiped (SLStore / SLCache / NGL / caps / OOBE - full reset)." & @CRLF

	GUICtrlSetData($idStepLabel, "Complete.")
	GUICtrlSetData($idStepBar, 100)
	Sleep(400)
	GUISetState(@SW_ENABLE, $MyhGUI)
	GUIDelete($hFCCStatus)
	LogWrite(1, "Final Clean Check completed.")
	MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Final Adobe Clean Check", $sReport)
	If $bWTNeedsRestore Then ShowRebootPopup()
EndFunc

Func _FinalCheck_RemoveBaks($sRoot)
	If Not FileExists($sRoot) Then Return 0
	Local $iCount = 0
	Local $hF = FileFindFirstFile($sRoot & "\*.bak")
	If $hF <> -1 Then
		While True
			Local $sBakName = FileFindNextFile($hF)
			If @error Then ExitLoop
			If Not StringInStr(FileGetAttrib($sRoot & "\" & $sBakName), "D") Then
				If FileDelete($sRoot & "\" & $sBakName) Then $iCount += 1
			EndIf
		WEnd
		FileClose($hF)
	EndIf
	Local $hD = FileFindFirstFile($sRoot & "\*")
	If $hD <> -1 Then
		While True
			Local $sDName = FileFindNextFile($hD)
			If @error Then ExitLoop
			Local $sDPath = $sRoot & "\" & $sDName
			If StringInStr(FileGetAttrib($sDPath), "D") Then
				$iCount += _FinalCheck_RemoveBaks($sDPath)
			EndIf
		WEnd
		FileClose($hD)
	EndIf
	Return $iCount
EndFunc

Func _ProcessCloseEx($sName)
	Local $iPID = Run("TASKKILL /F /T /IM " & $sName, @TempDir, @SW_HIDE)
	ProcessWaitClose($iPID)
EndFunc

Func _IsAdobeProcess($sNameLC, $iPID = 0)
	; Never classify GenP-Auto itself as an Adobe process. When GenP-Auto is
	; started from a folder whose path contains "\Adobe\" (for example a
	; custom Adobe install root), the path check would otherwise include its
	; own PID, and "Yes" at the process prompt would stop GenP-Auto itself.
	If $iPID > 0 And $iPID = @AutoItPID Then Return False
	If StringInStr($sNameLC, "genp") > 0 Then Return False
	If StringInStr($sNameLC, "adobe") _
			Or StringInStr($sNameLC, "creative cloud") _
			Or StringInStr($sNameLC, "ccxprocess") _
			Or StringInStr($sNameLC, "coresync") _
			Or StringInStr($sNameLC, "armsvc") _
			Or StringInStr($sNameLC, "rdrcef") _
			Or StringInStr($sNameLC, "acrocef") _
			Or StringInStr($sNameLC, "acrobroker") _
			Or StringInStr($sNameLC, "acrobat") _
			Or StringInStr($sNameLC, "acrord32") _
			Or StringInStr($sNameLC, "acrotray") _
			Or StringInStr($sNameLC, "aasiapp") Then
		Return True
	EndIf

	If $iPID > 0 Then
		Local $sPath = StringLower(_WinAPI_GetProcessFileName($iPID))
		If $sPath <> "" Then
			If $sPath = StringLower(@AutoItExe) Then Return False
			If StringInStr($sPath, "\adobe\") Or StringInStr($sPath, "\common files\adobe") Then
				Return True
			EndIf
		EndIf
	EndIf
	Return False
EndFunc

Func _StopAllAdobeProcesses()
	Local $aServices[12] = [ _
			"AGSService", "AGMService", "AdobeARMservice", "AdobeUpdateService", _
			"Adobe LM Service", "CCXProcess", "AdobeIPCBroker", "armsvc", "AASIapp", _
			"AdobeGenuineUpdater", "AdobeLicensingService", "ACCUpdateService" _
			]
	LogWrite(1, "Stopping Adobe services so they don't respawn processes...")
	For $i = 0 To UBound($aServices) - 1
		Run(@ComSpec & ' /c sc stop "' & $aServices[$i] & '" >nul 2>&1', "", @SW_HIDE)
	Next
	Local $aProcs = ProcessList()
	Local $iClosed = 0
	For $i = 1 To $aProcs[0][0]
		If _IsAdobeProcess(StringLower($aProcs[$i][0]), $aProcs[$i][1]) Then
			ProcessClose($aProcs[$i][1])
			$iClosed += 1
		EndIf
	Next
	LogWrite(1, "Sending graceful close command to " & $iClosed & " Adobe-related process(es).")
	Sleep(1500)
	$aProcs = ProcessList()
	Local $iForced = 0
	For $i = 1 To $aProcs[0][0]
		If _IsAdobeProcess(StringLower($aProcs[$i][0]), $aProcs[$i][1]) Then
			RunWait(@ComSpec & ' /c taskkill /F /T /PID ' & $aProcs[$i][1] & ' >nul 2>&1', "", @SW_HIDE)
			$iForced += 1
		EndIf
	Next
	If $iForced > 0 Then LogWrite(1, "Sending force-kill command to " & $iForced & " stubborn process(es).")
	Sleep(500)
	$aProcs = ProcessList()
	Local $iStillRunning = 0
	For $i = 1 To $aProcs[0][0]
		If _IsAdobeProcess(StringLower($aProcs[$i][0]), $aProcs[$i][1]) Then
			$iStillRunning += 1
		EndIf
	Next
	Return $iStillRunning
EndFunc

Func _PromptStopAdobeProcessesForOp($sOpName)
	Local $aProcs = ProcessList()
	Local $iAdobeCount = 0
	For $i = 1 To $aProcs[0][0]
		If _IsAdobeProcess(StringLower($aProcs[$i][0]), $aProcs[$i][1]) Then $iAdobeCount += 1
	Next
	If $iAdobeCount = 0 Then Return 1
	Local $iAns = MsgBox(BitOR($MB_YESNOCANCEL, $MB_ICONWARNING, $MB_SYSTEMMODAL), _
			"Adobe Processes Detected", _
			$iAdobeCount & " Adobe-related process(es) are running." & @CRLF & @CRLF & _
			"Open Adobe apps, running processes or services can lock" & @CRLF & _
			"files and stop them being " & $sOpName & "." & @CRLF & @CRLF & _
			"Yes: GenP will automatically stop all running Adobe processes" & @CRLF & _
			"          and services, and then continue." & @CRLF & _
			"No: Continue anyway (any files in use will be automatically" & @CRLF & _
			"          skipped and reported back to you)." & @CRLF & _
			"Cancel: Abort, and nothing will be changed.")
	If $iAns = $IDCANCEL Then
		LogWrite(1, "Operation cancelled by user at Adobe-process prompt (" & $iAdobeCount & " process(es) detected).")
		Return 0
	EndIf
	If $iAns = $IDYES Then
		LogWrite(1, "User chose auto-kill before " & $sOpName & " - stopping all Adobe processes and services...")
		Local $iSurvived = _StopAllAdobeProcesses()
		If $iSurvived = 0 Then
			LogWrite(1, "All Adobe processes stopped successfully. Proceeding.")
		Else
			LogWrite(1, $iSurvived & " Adobe process(es) survived shutdown - some files may remain locked.")
			MsgBox(BitOR($MB_OK, $MB_ICONWARNING), "Some processes survived", _
					$iSurvived & " Adobe process(es) could not be stopped." & @CRLF & @CRLF & _
					"Continuing - any locked files will be skipped and reported.")
		EndIf
	Else
		LogWrite(1, "User chose to continue " & $sOpName & " without stopping Adobe processes (in-use files will be skipped).")
	EndIf
	Return 1
EndFunc

Func _WipeAdobeLicenseCaches()
	If _PromptStopAdobeProcessesForOp("wiped") = 0 Then
		LogWrite(1, "Cache wipe aborted by user at Adobe-process prompt.")
		Return -1
	EndIf

	Local $sProgramData = EnvGet("ProgramData")
	If $sProgramData = "" Then $sProgramData = @HomeDrive & "\ProgramData"
	Local $sCommonFiles = EnvGet("CommonProgramFiles")
	If $sCommonFiles = "" Then $sCommonFiles = @ProgramFilesDir & "\Common Files"

	Local $aPaths[21]
	$aPaths[0] = @LocalAppDataDir & "\Adobe\OOBE"
	$aPaths[1] = @LocalAppDataDir & "\Adobe\IdentityCC"
	$aPaths[2] = @LocalAppDataDir & "\Adobe\licflags"
	$aPaths[3] = @LocalAppDataDir & "\Adobe\webview2"
	$aPaths[4] = @AppDataDir & "\Adobe\NGL"
	$aPaths[5] = @AppDataDir & "\Adobe\OOBE"
	$aPaths[6] = @AppDataDir & "\Adobe\CCX Welcome"
	$aPaths[7] = @LocalAppDataDir & "\Adobe\.adobelicnotificationV2"
	$aPaths[8] = @LocalAppDataDir & "\Adobe\.adobefeatureflagnotification"
	$aPaths[9] = @LocalAppDataDir & "\Adobe\.adobestatusnotification"
	$aPaths[10] = @LocalAppDataDir & "\Adobe\UXP"
	$aPaths[11] = @LocalAppDataDir & "\Adobe\CEP\cache"
	$aPaths[12] = @AppDataDir & "\Adobe\UXP\PluginsStorage"
	$aPaths[13] = $sCommonFiles & "\Adobe\SLCache"
	$aPaths[14] = $sProgramData & "\Adobe\SLStore"
	$aPaths[15] = $sProgramData & "\Adobe\IdentityNGL"
	$aPaths[16] = @LocalAppDataDir & "\Temp\NGL"
	$aPaths[17] = @LocalAppDataDir & "\Adobe\AcroCef\Cache"
	$aPaths[18] = @LocalAppDataDir & "\Microsoft\WebView2\EBWebView\Adobe"
	$aPaths[19] = @CommonFilesDir & "\Adobe\Workflow\ResourcePacks"
	$aPaths[20] = (EnvGet("CommonProgramFiles(x86)") <> "" ? EnvGet("CommonProgramFiles(x86)") : @HomeDrive & "\Program Files (x86)\Common Files") & "\Adobe\caps"

	LogWrite(1, "Wiping Adobe license caches (full reset)...")
	MemoWrite(@CRLF & "Wiping Adobe license caches:")
	Local $iWiped = 0, $iFailed = 0
	For $i = 0 To UBound($aPaths) - 1
		Local $sPath = $aPaths[$i]
		If Not FileExists($sPath) Then
			ContinueLoop
		EndIf

		Local $iResultStatus = 0
		If StringInStr(FileGetAttrib($sPath), "D") Then
			If DirRemove($sPath, 1) Then $iResultStatus = 1
		Else
			If FileDelete($sPath) Then $iResultStatus = 1
		EndIf

		If $iResultStatus = 1 Then
			$iWiped += 1
		Else
			LogWrite(1, "Failed to wipe (file in use? close Adobe apps first): " & $sPath)
			MemoWrite("Failed: " & $sPath & " (in use?)")
			$iFailed += 1
		EndIf
	Next

	LogWrite(1, "Scanning for localised Adobe application WebView sandbox environments...")
	Local $aAdobeTokens = _BuildAdobeWebViewTokens()
	Local $HSEARCH = FileFindFirstFile(@LocalAppDataDir & "\*")
	If $HSEARCH <> -1 Then
		While 1
			Local $sFolder = FileFindNextFile($HSEARCH)
			If @error Then ExitLoop

			Local $sCurrentDir = @LocalAppDataDir & "\" & $sFolder
			If Not StringInStr(FileGetAttrib($sCurrentDir), "D") Then ContinueLoop

			Local $bIsAdobe = False
			For $sTok In $aAdobeTokens
				If StringInStr($sFolder, $sTok) Then
					$bIsAdobe = True
					ExitLoop
				EndIf
			Next
			If Not $bIsAdobe Then ContinueLoop

			Local $sTargetWebView = $sCurrentDir & "\EBWebView"
			If FileExists($sTargetWebView) Then
				If DirRemove($sTargetWebView, 1) Then
					$iWiped += 1
				Else
					LogWrite(1, "Failed to wipe App WebView (locked): " & $sTargetWebView)
					MemoWrite("Failed: " & $sFolder & " WebView cache")
					$iFailed += 1
				EndIf
			EndIf
		WEnd
		FileClose($HSEARCH)
	EndIf

	LogWrite(1, "Clearing residual Adobe identifiers from Windows Credential Manager...")
	RunWait(@ComSpec & ' /c cmdkey /delete:Adobe_Enterprise_User_Identity', "", @SW_HIDE)
	RunWait(@ComSpec & ' /c cmdkey /delete:Adobe_User_Identity', "", @SW_HIDE)
	RunWait(@ComSpec & ' /c cmdkey /delete:Adobe_Licensing_Storage', "", @SW_HIDE)
	RunWait("ipconfig /flushdns", "", @SW_HIDE)
	MemoWrite("Cleared: Windows Credential Vault Adobe tokens.")

	If $iFailed > 0 Then
		LogWrite(1, "Cache wipe finished: " & $iWiped & " removed, " & $iFailed & " still locked.")
		Local $iLocked = MsgBox(BitOR($MB_YESNO, $MB_ICONWARNING, $MB_DEFBUTTON2), "Some Caches Still Locked", _
				$iWiped & " item(s) removed, but " & $iFailed & " still in use" & @CRLF & _
				"and could not be cleared (see the Log)." & @CRLF & @CRLF & _
				"For a clean reset, close all Adobe apps and" & @CRLF & _
				"Creative Cloud, then run the process again." & @CRLF & @CRLF & _
				"Stop now so you can close them?" & @CRLF & @CRLF & _
				"Yes = stop (nothing patched yet)." & @CRLF & _
				"No = continue anyway (locked items left as-is).")
		If $iLocked = $IDYES Then
			LogWrite(1, "Create new patch_states.ini: stopped at user request to close Adobe apps and retry.")
			Return -1
		EndIf
		LogWrite(1, "Continuing despite " & $iFailed & " locked cache item(s) (user confirmed).")
	Else
		LogWrite(1, "Cache wipe finished cleanly: " & $iWiped & " item(s) removed, none locked.")
	EndIf

	Return $iWiped
EndFunc

Func _CleanOOBEDirectorySafely($sOOBEPath)
	Local $HSEARCH = FileFindFirstFile($sOOBEPath & "\*")
	If $HSEARCH = -1 Then Return True
	Local $bAllCleared = True

	While 1
		Local $sFile = FileFindNextFile($HSEARCH)
		If @error Then ExitLoop

		If StringInStr($sFile, "AppDefs") Or StringInStr($sFile, "OOBE.db") Or StringInStr($sFile, "ServiceConfig") _
				Or $sFile = "opm.db" Or $sFile = "com.adobe.accc.apps" _
				Or StringInStr($sFile, ".prefs") Then
			ContinueLoop
		EndIf

		Local $sFullPath = $sOOBEPath & "\" & $sFile
		If StringInStr(FileGetAttrib($sFullPath), "D") Then
			If Not DirRemove($sFullPath, 1) Then $bAllCleared = False
		Else
			If Not FileDelete($sFullPath) Then $bAllCleared = False
		EndIf
	WEnd
	FileClose($HSEARCH)
	Return $bAllCleared
EndFunc

Func _ClearLicenseCachesLight()
	Local $aLight[7]
	$aLight[0] = @LocalAppDataDir & "\Adobe\OOBE"
	$aLight[1] = @AppDataDir & "\Adobe\OOBE"
	$aLight[2] = @AppDataDir & "\Adobe\NGL"
	$aLight[3] = @LocalAppDataDir & "\Adobe\.adobelicnotificationV2"
	$aLight[4] = @LocalAppDataDir & "\Adobe\.adobefeatureflagnotification"
	$aLight[5] = @LocalAppDataDir & "\Adobe\.adobestatusnotification"
	$aLight[6] = @LocalAppDataDir & "\Temp\NGL"

	LogWrite(1, "Light license-cache clear (per-user only) after patch...")
	Local $iWiped = 0, $iFailed = 0, $iFiltered = 0
	For $i = 0 To UBound($aLight) - 1
		Local $sPath = $aLight[$i]
		If Not FileExists($sPath) Then
			ContinueLoop
		EndIf

		Local $iResultStatus = 0
		If StringInStr(FileGetAttrib($sPath), "D") Then
			If StringInStr($sPath, "\Adobe\OOBE") Then
				If _CleanOOBEDirectorySafely($sPath) Then
					$iResultStatus = 2
				EndIf
			Else
				If DirRemove($sPath, 1) Then $iResultStatus = 1
			EndIf
		Else
			If FileDelete($sPath) Then $iResultStatus = 1
		EndIf

		If $iResultStatus = 1 Then
			$iWiped += 1
		ElseIf $iResultStatus = 2 Then
			$iFiltered += 1
		Else
			$iFailed += 1
		EndIf
	Next

	LogWrite(1, "Light license-cache clear done: " & $iWiped & " cleared, " & $iFiltered & " preserved, " & $iFailed & " skipped/locked.")
	MemoWrite("Light license-cache clear done: " & $iWiped & " cleared, " & $iFiltered & " preserved, " & $iFailed & " skipped/locked.")
	Return $iWiped
EndFunc

Func _BuildAdobeWebViewTokens()
	Local $aBase[26] = [ _
			"Adobe", "Photoshop", "Lightroom", "Illustrator", "InDesign", "Premiere", _
			"AfterEffects", "After Effects", "Animate", "Audition", "Bridge", "Acrobat", _
			"Substance", "Dreamweaver", "Character Animator", "CharacterAnimator", _
			"Dimension", "Media Encoder", "MediaEncoder", "Firefly", "Fresco", "Distiller", _
			"Creative Cloud", "CreativeCloud", "CCX", "Elements"]

	Local $mTok = ObjCreate("Scripting.Dictionary")
	For $sB In $aBase
		If Not $mTok.Exists(StringLower($sB)) Then $mTok.Item(StringLower($sB)) = 1
	Next

	Local $sDeny = "|public|registration|objectmodel|containerbl|appspanelbl|hdpim|" & _
			"nglplugin|runtimeinstaller|sweetpeasupport|dvaappsupport|afterfxlib|" & _
			"acrotray|acrodistdll|acrocef|euclid|dynamic|adobecollabsync|application|" & _
			"jpeg|auui|objectmodel|"

	Local $aSec = IniReadSection($sINIPath, "CustomPatterns")
	If IsArray($aSec) Then
		For $k = 1 To $aSec[0][0]
			Local $sName = StringLower($aSec[$k][0])
			Local $iDot = StringInStr($sName, ".")
			If $iDot > 0 Then $sName = StringLeft($sName, $iDot - 1)
			$sName = StringRegExpReplace($sName, "\(beta\)", "")
			$sName = StringStripWS($sName, 3)
			If StringLeft($sName, 6) = "adobe " Then $sName = StringTrimLeft($sName, 6)
			Local $aM = StringRegExp($sName, "^([a-z]+)", 1)
			If @error Then ContinueLoop
			Local $sTok = $aM[0]
			If StringLen($sTok) < 5 Then ContinueLoop
			If StringInStr($sDeny, "|" & $sTok & "|") Then ContinueLoop
			If Not $mTok.Exists($sTok) Then $mTok.Item($sTok) = 1
		Next
	EndIf

	Local $aOut[$mTok.Count]
	Local $j = 0
	For $sKey In $mTok.Keys
		$aOut[$j] = $sKey
		$j += 1
	Next
	Return $aOut
EndFunc

Func _TargetFolderReady($sPath)
	If $sPath = "" Or Not FileExists($sPath) Or Not StringInStr(FileGetAttrib($sPath), "D") Then
		Return "The Adobe target folder could not be found:" & @CRLF & @CRLF & $sPath & @CRLF & @CRLF & _
				"If it is on an external or secondary drive, make sure that the" & @CRLF & _
				"drive is connected, then try again. No changes were made."
	EndIf
	Local $sProbe = $sPath & "\.genp_write_test.tmp"
	Local $hProbe = FileOpen($sProbe, 2)
	If $hProbe = -1 Then
		Return "GenP cannot write to the Adobe target folder:" & @CRLF & @CRLF & $sPath & @CRLF & @CRLF & _
				"Try running GenP as administrator. No changes were made."
	EndIf
	FileClose($hProbe)
	FileDelete($sProbe)
	Return ""
EndFunc

Func _RequireAdmin($sAction)
	If $g_bUiHeadless Then
		If IsAdmin() Then Return True
		LogWrite(1, "Action requires administrator rights: " & $sAction)
		Return False
	EndIf
	If IsAdmin() Then Return True
	LogWrite(1, "Action requires administrator rights: " & $sAction)
	MemoWrite(@CRLF & "Administrator rights required to " & $sAction & " - action cancelled.")
	MsgBox(BitOR($MB_OK, $MB_ICONWARNING), "Administrator Rights Required", _
			"GenP needs to run as administrator to " & $sAction & "." & @CRLF & @CRLF & _
			"Close GenP, right-click it and choose 'Run as administrator'," & @CRLF & _
			"then try again. Nothing was changed.")
	Return False
EndFunc

Func _MonoInfoBox($sTitle, $sBody, $iAutoSecs = 0)
	Local $iW = 470, $iH = 240
	Local $aP = WinGetPos($MyhGUI), $iX, $iY
	If IsArray($aP) And $aP[0] > -30000 And $aP[1] > -30000 Then
		$iX = $aP[0] + ($aP[2] - $iW) / 2
		$iY = $aP[1] + ($aP[3] - $iH) / 2
	Else
		$iX = (@DesktopWidth - $iW) / 2
		$iY = (@DesktopHeight - $iH) / 2
	EndIf
	Local $hGUI = GUICreate($sTitle, $iW, $iH, $iX, $iY, BitOR($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST)
	Local $idLbl = GUICtrlCreateLabel($sBody, 16, 14, $iW - 32, $iH - 62)
	GUICtrlSetFont($idLbl, 10, 400, 0, "Consolas")
	Local $sOkText = ($iAutoSecs > 0 ? "OK  (" & $iAutoSecs & ")" : "OK")
	Local $idOk = GUICtrlCreateButton($sOkText, ($iW - 110) / 2, $iH - 40, 110, 28)
	GUISetState(@SW_SHOW, $hGUI)
	Local $iStart = TimerInit(), $iLast = -1
	While 1
		If $iAutoSecs > 0 Then
			Local $iLeft = $iAutoSecs - Int(TimerDiff($iStart) / 1000)
			If $iLeft <> $iLast Then
				$iLast = $iLeft
				If $iLeft <= 0 Then ExitLoop
				GUICtrlSetData($idOk, "OK  (" & $iLeft & ")")
			EndIf
		EndIf
		Switch GUIGetMsg()
			Case $idOk, $GUI_EVENT_CLOSE
				ExitLoop
		EndSwitch
		Sleep(20)
	WEnd
	GUIDelete($hGUI)
EndFunc

Func _ReloadAdobeNow()
	LogWrite(1, @CRLF & "Reloading Adobe - stopping the Adobe process/service tree so patched files reload...")
	Local $iSurvived = _StopAllAdobeProcesses()
	If $iSurvived = 0 Then
		LogWrite(1, "Adobe reloaded cleanly. Patched files will load next time Creative Cloud is opened.")
	Else
		LogWrite(1, $iSurvived & " Adobe process(es) survived - if the Install/Open state misbehaves, a full restart will clear it.")
	EndIf

	_RestartAdobeUpdateService("AdobeUpdateService")
EndFunc

Func _RestartAdobeUpdateService($sServiceName = "AdobeUpdateService")
	Local $sSvcKey = "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\" & $sServiceName
	Local $sImagePath = RegRead($sSvcKey, "ImagePath")
	If @error Then
		LogWrite(1, $sServiceName & " is not registered; not starting it.")
		Return
	EndIf

	Local $iStartType = RegRead($sSvcKey, "Start")
	If @error Then $iStartType = -1 ; unreadable start type: let sc.exe decide
	If Number($iStartType) = 4 Then
		LogWrite(1, $sServiceName & " is disabled; not starting it.")
		Return
	EndIf

	Local $sExe = _ServiceImagePathToExe($sImagePath)
	If $sExe = "" Then
		LogWrite(1, $sServiceName & " has no usable executable path; not starting it.")
		Return
	EndIf
	If Not FileExists($sExe) Then
		LogWrite(1, $sServiceName & " executable is missing (" & $sExe & "); not starting it.")
		Return
	EndIf

	; State values: 1 stopped, 2 start pending, 3 stop pending, 4 running,
	; 5 continue pending, 6 pause pending, 7 paused, -1 query unreadable.
	Local $iState = _ServiceQueryState($sServiceName)
	If $iState = 2 Or $iState = 3 Or $iState = 5 Or $iState = 6 Then
		; _StopAllAdobeProcesses() may have issued "sc stop" a moment ago.
		Local $tStateWait = TimerInit()
		While ($iState = 2 Or $iState = 3 Or $iState = 5 Or $iState = 6) And TimerDiff($tStateWait) < 3000
			Sleep(250)
			$iState = _ServiceQueryState($sServiceName)
		WEnd
	EndIf
	Switch $iState
		Case 4
			LogWrite(1, $sServiceName & " is already running; not starting it again.")
			Return
		Case 7
			LogWrite(1, $sServiceName & " is paused; not starting it again.")
			Return
		Case 2, 5
			LogWrite(1, $sServiceName & " is still starting; not starting it again.")
			Return
		Case 3, 6
			LogWrite(1, $sServiceName & " is still shutting down; not starting it now.")
			Return
	EndSwitch

	Local $iResult = RunWait('"' & @SystemDir & '\sc.exe" start "' & $sServiceName & '"', "", @SW_HIDE)
	Switch $iResult
		Case 0
			LogWrite(1, "Creative Cloud installer service is available again.")
		Case 1056
			LogWrite(1, $sServiceName & " is already running; no restart needed.")
		Case 1058
			LogWrite(1, $sServiceName & " is disabled; not started.")
		Case 1060
			LogWrite(1, $sServiceName & " is not registered; not started.")
		Case 2, 3
			LogWrite(1, $sServiceName & " executable is missing; not started.")
		Case 5
			LogWrite(1, $sServiceName & " could not be started: access denied. Run as administrator.")
		Case 1053
			LogWrite(1, $sServiceName & " did not respond to the start request in time; Creative Cloud installs may remain waiting.")
		Case Else
			LogWrite(1, "Could not restart " & $sServiceName & " (exit " & $iResult & "). Creative Cloud installs may remain waiting.")
	EndSwitch
EndFunc

; Resolve a service ImagePath registry value to the executable path: strip
; surrounding quotes and any command-line arguments after the executable.
Func _ServiceImagePathToExe($sImagePath)
	Local $sPath = StringStripWS(String($sImagePath), 3)
	If $sPath = "" Then Return ""
	; Service ImagePath values may use %SystemRoot% etc. (for example EventLog:
	; "%SystemRoot%\System32\svchost.exe -k LocalServiceNetworkRestricted -p").
	Local $aExpand = DllCall("kernel32.dll", "dword", "ExpandEnvironmentStringsW", "wstr", $sPath, "wstr", "", "dword", 4096)
	If Not @error And IsArray($aExpand) And $aExpand[0] > 0 And $aExpand[0] <= 4096 And $aExpand[2] <> "" Then $sPath = $aExpand[2]
	If StringLeft($sPath, 1) = '"' Then
		Local $iEnd = StringInStr($sPath, '"', 0, 2)
		If $iEnd > 1 Then Return StringMid($sPath, 2, $iEnd - 2)
		Return ""
	EndIf
	Local $iExe = StringInStr(StringLower($sPath), ".exe")
	If $iExe > 0 Then Return StringLeft($sPath, $iExe + 3)
	Local $aTokens = StringSplit($sPath, " ", 2)
	If IsArray($aTokens) And UBound($aTokens) > 0 Then Return $aTokens[0]
	Return $sPath
EndFunc

; Query the current SCM state of a service via "sc.exe query".
; Returns the numeric SERVICE_STATE value (1..7) or -1 when it cannot be read.
Func _ServiceQueryState($sServiceName)
	Local $iPid = Run('"' & @SystemDir & '\sc.exe" query "' & $sServiceName & '"', "", @SW_HIDE, $STDOUT_CHILD)
	If $iPid = 0 Then Return -1
	Local $sOutput = ""
	While ProcessExists($iPid)
		$sOutput &= StdoutRead($iPid)
		Sleep(20)
	WEnd
	$sOutput &= StdoutRead($iPid)
	Local $aState = StringRegExp($sOutput, '(?i)\bSTATE\s*:\s*(\d+)', 1)
	If IsArray($aState) Then Return Int($aState[0])
	Return -1
EndFunc

Func _SuppressCCTutorials()
	Local $sOOBE = @LocalAppDataDir & "\Adobe\OOBE"
	If Not FileExists($sOOBE) Then Return
	Local $aFiles = _FileListToArray($sOOBE, "*.prefs", 1)
	If Not IsArray($aFiles) Then Return
	Local $iChanged = 0
	For $i = 1 To $aFiles[0]
		Local $sPath = $sOOBE & "\" & $aFiles[$i]
		Local $sContent = FileRead($sPath)
		If @error Or Not StringInStr($sContent, 'statusLight">0<') Then ContinueLoop
		Local $sNew = StringReplace($sContent, 'statusLight">0<', 'statusLight">1<')
		If $sNew <> $sContent Then
			Local $hF = FileOpen($sPath, 2)
			If $hF <> -1 Then
				FileWrite($hF, $sNew)
				FileClose($hF)
				$iChanged += 1
			EndIf
		EndIf
	Next
	If $iChanged > 0 Then LogWrite(1, "CC onboarding: marked tutorials as seen in " & $iChanged & " prefs file(s).")
EndFunc
