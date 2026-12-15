#include-once
; GenP-Auto engine module: AGS dummy components.
; Moved 1:1 from the former monolith; behavior unchanged.

Func Deloader($sLoaded)
	Local $sDeloaded = ""
	For $i = 1 To StringLen($sLoaded)
		Local $iAscii = Asc(StringMid($sLoaded, $i, 1))
		Local $iShifted = $iAscii - 10
		If $iShifted < 32 Then
			$iShifted = 126 - (31 - $iShifted)
		EndIf
		$sDeloaded &= Chr($iShifted)
	Next
	Return $sDeloaded
EndFunc

Func ShowInfoPopup($sText)
	Local $aMainPos = WinGetPos($MyhGUI)
	If @error Then
		Local $iPopupX = -1
		Local $iPopupY = -1
	Else
		Local $iPopupX = $aMainPos[0] + ($aMainPos[2] - 300) / 2
		Local $iPopupY = $aMainPos[1] + ($aMainPos[3] - 100) / 2
	EndIf

	Local $hPopup = GUICreate("", 300, 100, $iPopupX, $iPopupY, BitOR($WS_POPUP, $WS_BORDER), $WS_EX_TOPMOST)
	Local $idEdit = GUICtrlCreateEdit($sText, 10, 10, 280, 80, BitOR($ES_READONLY, $ES_MULTILINE, $ES_AUTOVSCROLL), 0)
	GUICtrlSetBkColor($idEdit, 0xF0F0F0)
	GUISetState(@SW_SHOW, $hPopup)
	_GUICtrlEdit_SetSel($idEdit, -1, -1)
	While WinActive($hPopup)
		If GUIGetMsg() = $GUI_EVENT_CLOSE Then ExitLoop
	WEnd
	GUIDelete($hPopup)
EndFunc

Func RemoveAGS()
	If Not _RequireAdmin("remove AGS") Then Return
	GUICtrlSetState($idBtnRemoveAGS, $GUI_DISABLE)
	_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
	MemoWrite(@CRLF & "Removing AGS from this Computer" & @CRLF & "---" & @CRLF & "Please wait...")

	Local $aServices = ["AGMService", "AGSService"]
	Local $ProgramFilesX86 = EnvGet("ProgramFiles(x86)")
	Local $PublicDir = EnvGet("PUBLIC")
	Local $WinDir = @WindowsDir
	Local $LocalAppData = EnvGet("LOCALAPPDATA")
	Local $AcrobatDCAGS = _FindAcrobatDCAGS()
	Local $aPaths[10] = [ _
			$ProgramFilesX86 & "\Common Files\Adobe\Adobe Desktop Common\AdobeGenuineClient\AGSService.exe", _
			$ProgramFilesX86 & "\Common Files\Adobe\AdobeGCClient", _
			$ProgramFilesX86 & "\Common Files\Adobe\OOBE\PDApp\AdobeGCClient", _
			$PublicDir & "\Documents\AdobeGCData", _
			$WinDir & "\System32\Tasks\AdobeGCInvoker-1.0", _
			$WinDir & "\System32\Tasks_Migrated\AdobeGCInvoker-1.0", _
			$ProgramFilesX86 & "\Adobe\Adobe Creative Cloud\Utils\AdobeGenuineValidator.exe", _
			$WinDir & "\Temp\adobegc.log", _
			$LocalAppData & "\Temp\adobegc.log", _
			$AcrobatDCAGS _
			]

	Local $iServiceSuccess = 0
	For $sService In $aServices
		Local $iExistCode = RunWait("sc query " & $sService, "", @SW_HIDE)
		If $iExistCode = 1060 Then
			LogWrite(1, "Service not found: " & $sService)
			ContinueLoop
		ElseIf $iExistCode <> 0 Then
			LogWrite(1, "Error checking service " & $sService & " (exit code: " & $iExistCode & ")")
			ContinueLoop
		EndIf
		LogWrite(1, "Service found: " & $sService)

		Local $iStopPID = Run("sc stop " & $sService, "", @SW_HIDE, $STDERR_CHILD)
		Local $iTimeout = 10000
		Local $iWaitResult = ProcessWaitClose($iStopPID, $iTimeout)
		If $iWaitResult = 0 Then
			ProcessClose($iStopPID)
			LogWrite(1, "Warning: Failed to stop " & $sService & " - timed out after " & $iTimeout & "ms")
		Else
			Local $iStopCode = @error ? 1 : 0
			If $iStopCode = 0 Or StringInStr(StderrRead($iStopPID), "1052") Then
				LogWrite(1, "Service stopped: " & $sService)
			Else
				LogWrite(1, "Failed to stop service " & $sService & " (possible error)")
			EndIf
		EndIf

		Local $iDeletePID = Run("sc delete " & $sService, "", @SW_HIDE, $STDERR_CHILD)
		$iWaitResult = ProcessWaitClose($iDeletePID, $iTimeout)
		If $iWaitResult = 0 Then
			ProcessClose($iDeletePID)
			LogWrite(1, "Warning: Failed to delete " & $sService & " - timed out after " & $iTimeout & "ms")
		Else
			Local $iDeleteCode = @error ? 1 : 0
			If $iDeleteCode = 0 Then
				LogWrite(1, "Service deleted: " & $sService)
				$iServiceSuccess += 1
			Else
				LogWrite(1, "Failed to delete service " & $sService & " (possible error)")
			EndIf
		EndIf
	Next

	Local $iFileSuccess = 0
	For $sPath In $aPaths
		If $sPath = "" Then ContinueLoop
		If FileExists($sPath) Then
			If StringInStr(FileGetAttrib($sPath), "D") Then
				If DirRemove($sPath, 1) Then
					LogWrite(1, "Deleted directory: " & $sPath)
					$iFileSuccess += 1
				Else
					LogWrite(1, "Failed to delete directory: " & $sPath)
				EndIf
			Else
				If FileDelete($sPath) Then
					LogWrite(1, "Deleted file: " & $sPath)
					$iFileSuccess += 1
				Else
					LogWrite(1, "Failed to delete file: " & $sPath)
				EndIf
			EndIf
		Else
			LogWrite(1, "File or folder not found: " & $sPath)
		EndIf
	Next

	LogWrite(1, "Initialising localised background sandbox and credential vault purge...")

	Local $sAcroCefCache = @LocalAppDataDir & "\Adobe\AcroCef\Cache"
	If FileExists($sAcroCefCache) Then
		If DirRemove($sAcroCefCache, 1) Then
			LogWrite(1, "Purged localised Acrobat sandbox cache directory context: " & $sAcroCefCache)
		Else
			LogWrite(1, "Warning: Acrobat web sandbox files locked or currently in use.")
		EndIf
	EndIf

	Local $sOobeCache = @LocalAppDataDir & "\Adobe\OOBE"
	If FileExists($sOobeCache) Then
		If DirRemove($sOobeCache, 1) Then
			LogWrite(1, "Purged local workstation user space workspace markers: " & $sOobeCache)
		EndIf
	EndIf

	RunWait("ipconfig /flushdns", "", @SW_HIDE)
	LogWrite(1, "Local computer network resolution table flushed cleanly.")

	MemoWrite("AGS removal completed. Successfully processed " & $iServiceSuccess & " of " & UBound($aServices) & " services and " & $iFileSuccess & " of " & UBound($aPaths) & " files.")
	LogWrite(1, "AGS removal completed. Services: " & $iServiceSuccess & "/" & UBound($aServices) & ", Files: " & $iFileSuccess & "/" & UBound($aPaths) & @CRLF)
	ToggleLog(1)
	GUICtrlSetState($idBtnRemoveAGS, $GUI_ENABLE)
EndFunc

Func _FindAcrobatDCAGS()
	Local $aCandidateRoots[4]
	$aCandidateRoots[0] = $MyDefPath & "\Acrobat DC\Acrobat"

	Local $sInstallPath = RegRead("HKEY_LOCAL_MACHINE\SOFTWARE\Adobe\Adobe Acrobat\DC\InstallPath", "")
	If Not @error And $sInstallPath <> "" Then
		$aCandidateRoots[1] = StringRegExpReplace($sInstallPath, "\\$", "")
	EndIf

	Local $sAcroExe = RegRead("HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Acrobat.exe", "")
	If Not @error And $sAcroExe <> "" Then
		$aCandidateRoots[2] = StringRegExpReplace($sAcroExe, "\\[^\\]+$", "")
	EndIf

	$aCandidateRoots[3] = EnvGet("ProgramFiles") & "\Adobe\Acrobat DC\Acrobat"

	For $sRoot In $aCandidateRoots
		If $sRoot = "" Then ContinueLoop
		If FileExists($sRoot) Then Return $sRoot & "\GC\AGSService.exe"
	Next

	Return ""
EndFunc

Func InstallAGSDummy()
	If Not _RequireAdmin("install the AGS placeholder") Then Return
	Local $iFileSuccess = 0, $iRegSuccess = 0, $iConsentFileSuccess = 0, $iServiceSuccess = 0
	GUICtrlSetState($idBtnDummyAGS, $GUI_DISABLE)
	_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
	MemoWrite(@CRLF & "Installing AGS Redirection (Dummy Mode)..." & @CRLF & "---" & @CRLF & "Please wait...")

	Local $ProgramFiles = EnvGet("ProgramFiles")
	Local $AGSFolder = EnvGet("ProgramFiles(x86)") & "\Common Files\Adobe\AdobeGCClient"
	Local $AcrobatDCAGS = _FindAcrobatDCAGS()
	Local $DesktopAGS = EnvGet("ProgramFiles(x86)") & "\Common Files\Adobe\Adobe Desktop Common\AdobeGenuineClient\AGSService.exe"
	Local $aFiles = ["AdobeGCClient.exe", "AGMService.exe", "AGSService.exe"]
	Local $aServices = ["AGMService", "AGSService"]
	Local $NotepadPath = @WindowsDir & "\System32\notepad.exe"
	Local $PublicConsentDir = EnvGet("PUBLIC") & "\Documents\AdobeGCInfo"
	Local $PublicConsentFile = $PublicConsentDir & "\ConsentRecord"

	For $sFile In $aFiles
		If ProcessExists($sFile) Then
			ProcessClose($sFile)
			ProcessWaitClose($sFile, 2000)
			LogWrite(1, "Terminated process: " & $sFile)
		EndIf
	Next

	For $sService In $aServices
		If RunWait("sc config " & $sService & " start= disabled", "", @SW_HIDE) = 0 Then
			LogWrite(1, "Service disabled: " & $sService)
			$iServiceSuccess += 1
		EndIf
	Next

	If Not FileExists($AGSFolder) Then DirCreate($AGSFolder)
	For $sFile In $aFiles
		Local $Dest = $AGSFolder & "\" & $sFile
		Local $sDest_bak = $Dest & ".bak"
		If FileExists($Dest) And Not FileExists($sDest_bak) Then
			If FileCopy($Dest, $sDest_bak, 0) Then
				LogWrite(1, "Backed up: " & $Dest)
			Else
				LogWrite(1, "Backup FAILED - skipping: " & $Dest)
				ContinueLoop
			EndIf
		EndIf
		FileSetAttrib($Dest, "-RASH")
		If FileCopy($NotepadPath, $Dest, 9) Then
			LogWrite(1, "Dummy created at AdobeGCClient path: " & $Dest)
			$iFileSuccess += 1
		EndIf
	Next

	If $AcrobatDCAGS <> "" Then
		If ProcessExists("AGSService.exe") Then
			ProcessClose("AGSService.exe")
			ProcessWaitClose("AGSService.exe", 2000)
		EndIf
		Local $sAcroParent = StringRegExpReplace($AcrobatDCAGS, "\\[^\\]+$", "")
		If Not FileExists($sAcroParent) Then DirCreate($sAcroParent)
		Local $sAcroBak = $AcrobatDCAGS & ".bak"
		If FileExists($AcrobatDCAGS) And Not FileExists($sAcroBak) Then
			If FileCopy($AcrobatDCAGS, $sAcroBak, 0) Then
				LogWrite(1, "Backed up Acrobat DC AGS: " & $AcrobatDCAGS)
			Else
				LogWrite(1, "Backup FAILED for Acrobat DC AGS - skipping: " & $AcrobatDCAGS)
				$AcrobatDCAGS = ""
			EndIf
		EndIf
		FileSetAttrib($AcrobatDCAGS, "-RASH")
		If FileCopy($NotepadPath, $AcrobatDCAGS, 9) Then
			LogWrite(1, "Dummy created at Acrobat DC path: " & $AcrobatDCAGS)
			$iFileSuccess += 1
		Else
			LogWrite(1, "Failed to dummy Acrobat DC AGSService.exe at: " & $AcrobatDCAGS)
		EndIf
	Else
		LogWrite(1, "Acrobat DC not detected on this system - skipping its AGSService.exe.")
	EndIf

	If FileExists($DesktopAGS) Then
		Local $sDesktopBak = $DesktopAGS & ".bak"
		If Not FileExists($sDesktopBak) Then
			If Not FileCopy($DesktopAGS, $sDesktopBak, 0) Then
				LogWrite(1, "Backup FAILED for Desktop Common AGS - skipping: " & $DesktopAGS)
				$DesktopAGS = ""
			EndIf
		EndIf
		If $DesktopAGS <> "" Then
			FileSetAttrib($DesktopAGS, "-RASH")
			If FileCopy($NotepadPath, $DesktopAGS, 9) Then
				LogWrite(1, "Dummy created at Desktop Common path: " & $DesktopAGS)
				$iFileSuccess += 1
			Else
				LogWrite(1, "Failed to dummy Desktop Common AGSService.exe at: " & $DesktopAGS)
			EndIf
		EndIf
	EndIf

	Local $RegPath = "HKEY_LOCAL_MACHINE\SOFTWARE\Adobe\Adobe Genuine Service\Consent\Retail"
	Local $sMultiString = "UserType: GreenZone" & @LF & "Consent: Consented | DateAndTime: 1757294112 | DontAskAgain: Yes | ConsentedButtonText: OK | Retries: 0 | Pending: No"
	If RegWrite($RegPath, "ConsentInfo", "REG_MULTI_SZ", $sMultiString) Then
		LogWrite(1, "Registry patched to GreenZone")
		$iRegSuccess = 1
	EndIf

	If Not FileExists($PublicConsentDir) Then DirCreate($PublicConsentDir)
	FileSetAttrib($PublicConsentFile, "-RASH")
	Local $hFile = FileOpen($PublicConsentFile, 2)
	If $hFile <> -1 Then
		FileWriteLine($hFile, "UserType: GreenZone | Source: 1757294112-CCD")
		FileWriteLine($hFile, "Consent: Consented | DateAndTime: 1757294112 | DontAskAgain: Yes | ConsentedButtonText: OK | Retries: 0 | Pending: No")
		FileClose($hFile)
		LogWrite(1, "ConsentRecord file patched")
		$iConsentFileSuccess = 1
	EndIf

	LogWrite(1, "Initialising localised background sandbox and credential vault purge...")

	Local $sAcroCefCache = @LocalAppDataDir & "\Adobe\AcroCef\Cache"
	If FileExists($sAcroCefCache) Then
		If DirRemove($sAcroCefCache, 1) Then
			LogWrite(1, "Purged localised Acrobat sandbox cache directory context: " & $sAcroCefCache)
		Else
			LogWrite(1, "Warning: Acrobat web sandbox files locked or currently in use.")
		EndIf
	EndIf

	Local $sOobeCache = @LocalAppDataDir & "\Adobe\OOBE"
	If FileExists($sOobeCache) Then
		If DirRemove($sOobeCache, 1) Then
			LogWrite(1, "Purged local workstation user space workspace markers: " & $sOobeCache)
		EndIf
	EndIf

	RunWait("ipconfig /flushdns", "", @SW_HIDE)
	LogWrite(1, "Local computer network resolution table flushed cleanly.")

	MemoWrite("AGS Redirection completed. Services Disabled: " & $iServiceSuccess & ", Dummies: " & $iFileSuccess & ", Registry: " & ($iRegSuccess ? "OK" : "Failed") & ", Consent File: " & ($iConsentFileSuccess ? "OK" : "Failed"))
	LogWrite(1, "AGS Dummy Mode completed. Files: " & $iFileSuccess & ", Reg: " & $iRegSuccess & ", File: " & $iConsentFileSuccess & @CRLF)

	ToggleLog(1)
	GUICtrlSetState($idBtnDummyAGS, $GUI_ENABLE)
	GUICtrlSetState($idBtnRestoreAGS, $GUI_ENABLE)
EndFunc

Func RestoreAGSDummy()
	If Not _RequireAdmin("restore the AGS files") Then Return
	GUICtrlSetState($idBtnRestoreAGS, $GUI_DISABLE)
	GUICtrlSetState($idBtnDummyAGS, $GUI_DISABLE)
	_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
	MemoWrite(@CRLF & "Restore AGS - restoring original files from backup..." & @CRLF & "---" & @CRLF & "Please wait...")

	Local $AGSFolder = EnvGet("ProgramFiles(x86)") & "\Common Files\Adobe\AdobeGCClient"
	Local $AcrobatDCAGS = _FindAcrobatDCAGS()
	Local $DesktopAGS = EnvGet("ProgramFiles(x86)") & "\Common Files\Adobe\Adobe Desktop Common\AdobeGenuineClient\AGSService.exe"
	Local $aAGSFiles = ["AdobeGCClient.exe", "AGMService.exe", "AGSService.exe"]
	Local $aTargets
	For $sF In $aAGSFiles
		_ArrayAdd($aTargets, $AGSFolder & "\" & $sF)
	Next
	If $AcrobatDCAGS <> "" Then _ArrayAdd($aTargets, $AcrobatDCAGS)
	If FileExists($DesktopAGS) Then _ArrayAdd($aTargets, $DesktopAGS)

	Local $bAnyBak = False
	For $i = 0 To UBound($aTargets) - 1
		If FileExists($aTargets[$i] & ".bak") Then
			$bAnyBak = True
			ExitLoop
		EndIf
	Next
	If Not $bAnyBak Then
		MemoWrite(@CRLF & "Restore AGS: No backup files found." & @CRLF & @CRLF & _
				"No backup files (.bak) found for AGS components." & @CRLF & _
				"To restore original files, use the Creative Cloud App Uninstaller Tool to repair Creative Cloud Desktop.")
		LogWrite(1, "Restore AGS: No .bak files found. Use CC App Uninstaller Tool to repair Creative Cloud Desktop." & @CRLF)
		ToggleLog(1)
		GUICtrlSetState($idBtnRestoreAGS, $GUI_DISABLE)
		GUICtrlSetState($idBtnDummyAGS, $GUI_ENABLE)
		Return
	EndIf

	Local $aProcs = ["AdobeGCClient.exe", "AGMService.exe", "AGSService.exe"]
	For $sProc In $aProcs
		If ProcessExists($sProc) Then
			ProcessClose($sProc)
			ProcessWaitClose($sProc, 2000)
			LogWrite(1, "Terminated process: " & $sProc)
		EndIf
	Next

	Local $iRestored = 0, $iSkipped = 0, $iFailed = 0
	For $i = 0 To UBound($aTargets) - 1
		Local $sTarget = $aTargets[$i]
		Local $sBackup = $sTarget & ".bak"
		If Not FileExists($sBackup) Then
			LogWrite(1, "No backup found - skipping: " & $sTarget)
			$iSkipped += 1
			ContinueLoop
		EndIf
		_VerifyBackupAgainstLedger($sTarget, $sBackup)
		FileSetAttrib($sTarget, "-RASH")
		If FileCopy($sBackup, $sTarget, 9) Then
			FileDelete($sBackup)
			LogWrite(1, "Restored: " & $sTarget)
			$iRestored += 1
		Else
			LogWrite(1, "Restore FAILED: " & $sTarget)
			$iFailed += 1
		EndIf
	Next

	LogWrite(1, "Initialising localised background sandbox and credential vault purge...")
	Local $sAcroCefCache = @LocalAppDataDir & "\Adobe\AcroCef\Cache"
	If FileExists($sAcroCefCache) Then
		If DirRemove($sAcroCefCache, 1) Then
			LogWrite(1, "Purged localised Acrobat sandbox cache directory context: " & $sAcroCefCache)
		Else
			LogWrite(1, "Warning: Acrobat web sandbox files locked or currently in use.")
		EndIf
	EndIf

	Local $sOobeCache = @LocalAppDataDir & "\Adobe\OOBE"
	If FileExists($sOobeCache) Then
		If DirRemove($sOobeCache, 1) Then
			LogWrite(1, "Purged local workstation user space workspace markers: " & $sOobeCache)
		EndIf
	EndIf

	RunWait("ipconfig /flushdns", "", @SW_HIDE)
	LogWrite(1, "Local computer network resolution table flushed cleanly.")

	Local $sSummary = "Restore AGS completed.  Restored: " & $iRestored & _
			"  Skipped (no .bak): " & $iSkipped & "  Failed: " & $iFailed
	MemoWrite($sSummary)
	LogWrite(1, $sSummary & @CRLF)
	ToggleLog(1)
	GUICtrlSetState($idBtnRestoreAGS, $GUI_DISABLE)
	GUICtrlSetState($idBtnDummyAGS, $GUI_ENABLE)
EndFunc
