#include-once
; GenP-Auto engine module: configuration, options persistence and patch-state ledger.
; Moved 1:1 from the former monolith; behavior unchanged.

Func _ConfigSectionCount($sSection)
	; IniReadSection truncates sections above 32 KiB.
	Local $sText = FileRead($sINIPath)
	If @error Then Return 0
	Local $aLines = StringSplit(StringStripCR($sText), @LF, 2)
	Local $bActive = False, $iCount = 0
	For $sLine In $aLines
		$sLine = StringStripWS($sLine, 3)
		If $sLine = "" Or StringLeft($sLine, 1) = ";" Then ContinueLoop
		If StringLeft($sLine, 1) = "[" Then
			Local $iEnd = StringInStr($sLine, "]")
			$bActive = $iEnd > 1 And StringLower(StringStripWS(StringMid($sLine, 2, $iEnd - 2), 3)) = StringLower($sSection)
			ContinueLoop
		EndIf
		If $bActive And StringInStr($sLine, "=") > 1 Then $iCount += 1
	Next
	Return $iCount
EndFunc

Func _DefaultPatternsCount()
	Local $sVals = StringReplace(IniRead($sINIPath, "DefaultPatterns", "Values", ""), '"', "")
	$sVals = StringStripWS($sVals, 3)
	If $sVals = "" Then Return 0
	Local $a = StringSplit($sVals, ",")
	Return $a[0]
EndFunc

Func _ConfigHealthProblem()
	If Not FileExists($sINIPath) Then
		Return "The required config.ini file is missing from the tool folder." & @CRLF & _
				"GenP must be run from its original self-contained folder (config.ini alongside the exe)."
	EndIf
	Local $sCfgVer = StringStripWS(StringReplace(IniRead($sINIPath, "Info", "ConfigVer", ""), '"', ""), 3)
	If $sCfgVer = "" Then
		Return "config.ini is present but its [Info] ConfigVer entry is missing or unreadable." & @CRLF & _
				"The file may be corrupted or from an incompatible build."
	EndIf
	If $sCfgVer <> $g_Version Then
		Return "Tool version and config.ini version mismatch." & @CRLF & _
				"Tool (exe): " & $g_Version & "    config.ini: " & $sCfgVer & @CRLF & _
				"Use the config.ini that shipped with this exact build."
	EndIf
	Return ""
EndFunc

Func _ConfigCountProblems()
	Local $sMsg = ""
	For $i = 0 To UBound($g_aExpectedCounts) - 1
		Local $sSec = $g_aExpectedCounts[$i][0]
		Local $iExpected = Number($g_aExpectedCounts[$i][1])
		Local $iActual
		If $sSec = "DefaultPatterns" Then
			$iActual = _DefaultPatternsCount()
		Else
			$iActual = _ConfigSectionCount($sSec)
		EndIf
		If $iActual <> $iExpected Then
			$sMsg &= "  [" & $sSec & "]  expected " & $iExpected & ", found " & $iActual & @CRLF
		EndIf
	Next
	Return $sMsg
EndFunc

Func _CheckPatchStatesVersion()
	If Not FileExists($patchStatesINI) Then
		Return
	EndIf

	Local $sPriorVersion = IniRead($patchStatesINI, "Info", "GenPVersion", "")

	If $sPriorVersion = "" Then
		$sPriorVersion = "Unknown (pre-4.0.2)"
	EndIf

	Local $iCurrent = _VersionToNumber($g_Version)
	Local $iPrior = _VersionToNumber($sPriorVersion)

	If $iPrior < $iCurrent Then
		Local $iResult = MsgBox(BitOR($MB_YESNO, $MB_ICONWARNING, $MB_SYSTEMMODAL), _
				"Version Upgrade Required", _
				"Your patch_states.ini is incompatible" & @CRLF & _
				"Current GenP " & $g_Version & " / Config " & $ConfigVerVar & @CRLF & _
				"For proper operation, you MUST:" & @CRLF & _
				"1. Delete patch_states.ini" & @CRLF & _
				"2. Rerun GenP to create a fresh baseline" & @CRLF & @CRLF & _
				"Continuing without this step may cause black screens." & @CRLF & @CRLF & _
				"Delete patch_states.ini now and exit? (Recommended)")

		If $iResult = $IDYES Then
			If FileDelete($patchStatesINI) Then
				IniWrite($sINIPath, "Options", "CreatedNew",        "0")
				IniWrite($sINIPath, "Options", "CreatedNewDate",    "")
				IniWrite($sINIPath, "Options", "ReconcileUsed",     "0")
				IniWrite($sINIPath, "Options", "ReconcileUsedDate", "")
				MsgBox($MB_OK, "Cleanup Complete", _
						"patch_states.ini has been deleted." & @CRLF & @CRLF & _
						"Close and run it again to create fresh baseline.")
				Exit
			Else
				MsgBox($MB_ICONERROR, "Error", "Could not delete patch_states.ini. Check file permissions.")
			EndIf
		Else
			MsgBox($MB_ICONWARNING, "Proceeding at Own Risk", _
					"If you experience issues, delete patch_states.ini and rerun.")
		EndIf
	EndIf
EndFunc

Func _VersionToNumber($sVersion)
	If Not StringRegExp($sVersion, "^\d+\.\d+(?:\.\d+){1,2}$") Then Return 0
	Local $aParts = StringSplit($sVersion, ".")
	If @error Or UBound($aParts) < 4 Then Return 0

	Local $iMajor = Number($aParts[1])
	Local $iMinor = Number($aParts[2])
	Local $iPatch = 0, $iRevision = 0
	If UBound($aParts) >= 4 Then $iPatch = Number($aParts[3])
	If UBound($aParts) >= 5 Then $iRevision = Number($aParts[4])

	Return ($iMajor * 1000000000) + ($iMinor * 1000000) + ($iPatch * 1000) + $iRevision
EndFunc

Func _SnapshotOptions()
	If Not IsObj($g_mOptionsSnapshot) Then $g_mOptionsSnapshot = ObjCreate("Scripting.Dictionary")
	$g_mOptionsSnapshot.RemoveAll()
	$g_mOptionsSnapshot.Item("FindACC") = _IsChecked($idFindACC)
	$g_mOptionsSnapshot.Item("EnableMD5") = 1
	$g_mOptionsSnapshot.Item("OnlyDefaultFolders") = _IsChecked($idOnlyAFolders)
	$g_mOptionsSnapshot.Item("EnableGood1") = _IsChecked($idEnableGood1)
	$g_mOptionsSnapshot.Item("ShowBetaApps") = _IsChecked($idShowBetaApps)
	$g_mOptionsSnapshot.Item("ResetOnSave") = _IsChecked($idResetOnSave)
	$g_mOptionsSnapshot.Item("ClearLicCaches") = _IsChecked($idClearLicCaches)
	$g_mOptionsSnapshot.Item("EnableNGLFirewall") = _IsChecked($idEnableNGLFirewall)
	$g_mOptionsSnapshot.Item("ShowLaunchBar") = _IsChecked($idShowLaunchBar)
	$g_mOptionsSnapshot.Item("OlderVerDl") = _IsChecked($idOlderVerDl)
	$g_mOptionsSnapshot.Item("FinalCleanCheck") = _IsChecked($idFinalCleanCheck)
	$g_mOptionsSnapshot.Item("DeleteSourcesAfterInstall") = _IsChecked($idDlDeleteSourcesAfterInstall)
	$g_mOptionsSnapshot.Item("ReconcileStates") = _IsChecked($idReconcileStates)
	$g_mOptionsSnapshot.Item("CreateStates") = _IsChecked($idCreateStates)
	$g_mOptionsSnapshot.Item("UseCustomDefault") = _IsChecked($idUseCustomDefault)
	$g_mOptionsSnapshot.Item("PendingCustomPath") = GUICtrlRead($idBtnSetCustomPath)
	$g_mOptionsSnapshot.Item("HostsURL") = StringStripWS(GUICtrlRead($idCustomDomainListInput), 3)
	$g_mOptionsSnapshot.Item("TriggerCapture") = _IsChecked($idTriggerCaptureLaunch)
	$g_bOptionsDirty = False
	If $idBtnSaveOptions > 0 Then GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)
	If $idOptionsReminder > 0 Then GUICtrlSetState($idOptionsReminder, $GUI_HIDE)
EndFunc

Func CheckOptionsChanged()
	If Not IsObj($g_mOptionsSnapshot) Then Return
	Local $bChanged = False
	If _IsChecked($idFindACC) <> $g_mOptionsSnapshot.Item("FindACC") Then $bChanged = True
	If _IsChecked($idOnlyAFolders) <> $g_mOptionsSnapshot.Item("OnlyDefaultFolders") Then $bChanged = True
	If _IsChecked($idEnableGood1) <> $g_mOptionsSnapshot.Item("EnableGood1") Then $bChanged = True
	If _IsChecked($idShowBetaApps) <> $g_mOptionsSnapshot.Item("ShowBetaApps") Then $bChanged = True
	If _IsChecked($idResetOnSave) <> $g_mOptionsSnapshot.Item("ResetOnSave") Then $bChanged = True
	If _IsChecked($idClearLicCaches) <> $g_mOptionsSnapshot.Item("ClearLicCaches") Then $bChanged = True
	If _IsChecked($idEnableNGLFirewall) <> $g_mOptionsSnapshot.Item("EnableNGLFirewall") Then $bChanged = True
	If _IsChecked($idShowLaunchBar) <> $g_mOptionsSnapshot.Item("ShowLaunchBar") Then $bChanged = True
	If _IsChecked($idOlderVerDl) <> $g_mOptionsSnapshot.Item("OlderVerDl") Then $bChanged = True
	If _IsChecked($idFinalCleanCheck) <> $g_mOptionsSnapshot.Item("FinalCleanCheck") Then $bChanged = True
	If _IsChecked($idDlDeleteSourcesAfterInstall) <> $g_mOptionsSnapshot.Item("DeleteSourcesAfterInstall") Then $bChanged = True
	If _IsChecked($idReconcileStates) <> $g_mOptionsSnapshot.Item("ReconcileStates") Then $bChanged = True
	If _IsChecked($idCreateStates) <> $g_mOptionsSnapshot.Item("CreateStates") Then $bChanged = True
	If _IsChecked($idUseCustomDefault) <> $g_mOptionsSnapshot.Item("UseCustomDefault") Then $bChanged = True
	If GUICtrlRead($idBtnSetCustomPath) <> $g_mOptionsSnapshot.Item("PendingCustomPath") Then $bChanged = True
	If StringStripWS(GUICtrlRead($idCustomDomainListInput), 3) <> $g_mOptionsSnapshot.Item("HostsURL") Then $bChanged = True
	If _IsChecked($idTriggerCaptureLaunch) <> $g_mOptionsSnapshot.Item("TriggerCapture") Then $bChanged = True

	$g_bOptionsDirty = $bChanged
	If $idBtnSaveOptions > 0 Then GUICtrlSetState($idBtnSaveOptions, $bChanged ? $GUI_ENABLE : $GUI_DISABLE)
	If $idOptionsReminder > 0 Then GUICtrlSetState($idOptionsReminder, $bChanged ? $GUI_SHOW : $GUI_HIDE)
EndFunc

Func RestoreFile($MyFileToDelete)
	If FileExists($MyFileToDelete & ".bak") Then
		If _VerifyBackupAgainstLedger($MyFileToDelete, $MyFileToDelete & ".bak") = 0 Then
			LogWrite(1, $MyFileToDelete)
			LogWrite(1, "Restore rejected - backup differs from the recorded original; both files preserved.")
			MemoWrite(@CRLF & "Restore rejected - backup differs from the recorded original" & @CRLF & "---" & @CRLF & $MyFileToDelete)
			Return -1
		EndIf
		Local $sFileName = StringRegExpReplace($MyFileToDelete, "^.*\\", "")
		If StringLower($sFileName) = "appspanelbl.dll" Or StringLower($sFileName) = "adobe desktop service.exe" Then
			_ProcessCloseEx("""Creative Cloud.exe""")
			_ProcessCloseEx("""Adobe Desktop Service.exe""")
			Sleep(100)
		EndIf
		If Not FileMove($MyFileToDelete & ".bak", $MyFileToDelete, $FC_OVERWRITE) Then
			LogWrite(1, $MyFileToDelete)
			LogWrite(1, "Restore FAILED - could not move .bak over target (file in use?). Backup preserved.")
			MemoWrite(@CRLF & "Restore FAILED - backup preserved" & @CRLF & "---" & @CRLF & $MyFileToDelete)
			Return -1
		EndIf
		Sleep(100)
		MemoWrite(@CRLF & "File restored" & @CRLF & "---" & @CRLF & $MyFileToDelete)
		LogWrite(1, $MyFileToDelete)
		LogWrite(1, "File restored.")

		Local $sMD5 = ""
		If $bEnableMD5 = 1 And $g_bCryptActive Then
			$sMD5 = StringTrimLeft(String(_Crypt_HashFile($MyFileToDelete, $CALG_MD5)), 2)
		EndIf
		_QueueStateWrite($MyFileToDelete, _GetAppGroupName($MyFileToDelete), $sMD5, "", "Unpatched")
		Return True
	Else
		Sleep(100)
		MemoWrite(@CRLF & "No backup file found" & @CRLF & "---" & @CRLF & $MyFileToDelete)
		LogWrite(1, $MyFileToDelete)
		LogWrite(1, "No backup file found.")
		Return False
	EndIf
EndFunc

Func _QueueStateWrite($sPath, $sApp, $sMD5Orig, $sMD5Patched, $sStatus)
	Local $iIdx = UBound($g_aStateQueue)
	ReDim $g_aStateQueue[$iIdx + 1][5]
	$g_aStateQueue[$iIdx][0] = $sPath
	$g_aStateQueue[$iIdx][1] = $sApp
	$g_aStateQueue[$iIdx][2] = $sMD5Orig
	$g_aStateQueue[$iIdx][3] = $sMD5Patched
	$g_aStateQueue[$iIdx][4] = $sStatus

	If $sApp <> "" And $sStatus = "Patched" Then
		If Not $g_mAppPrimaryExe.Exists($sApp) Then
			If StringRight(StringLower($sPath), 4) = ".exe" Then
				$g_mAppPrimaryExe.Item($sApp) = $sPath
			EndIf
		Else
			If StringRight(StringLower($sPath), 4) = ".exe" Then
				Local $sCurrentExe = StringLower(StringRegExpReplace($g_mAppPrimaryExe.Item($sApp), "^.*\\", ""))
				Local $sNewExe = StringLower(StringRegExpReplace($sPath, "^.*\\", ""))
				If StringInStr(StringLower($sApp), StringTrimRight($sNewExe, 4)) And _
						Not StringInStr(StringLower($sApp), StringTrimRight($sCurrentExe, 4)) Then
					$g_mAppPrimaryExe.Item($sApp) = $sPath
				EndIf
			EndIf
		EndIf

		If Not $g_mWinTrustQueue.Exists($sApp) Then
			Local $sFolder = StringRegExpReplace($sPath, "\\[^\\]+$", "")
			If FileExists($sFolder & "\wintrust.dll") Then
				$g_mWinTrustQueue.Item($sApp) = "1"
			Else
				$g_mWinTrustQueue.Item($sApp) = "0"
			EndIf
		ElseIf $g_mWinTrustQueue.Item($sApp) = "0" Then
			Local $sFolder = StringRegExpReplace($sPath, "\\[^\\]+$", "")
			If FileExists($sFolder & "\wintrust.dll") Then
				$g_mWinTrustQueue.Item($sApp) = "1"
			EndIf
		EndIf
	EndIf
EndFunc

Func _VerifyBackupAgainstLedger($sLivePath, $sBakPath)
	If Not $g_bCryptActive Then Return -1
	If Not FileExists($sBakPath) Then Return -1
	Local $sRecordedMD5 = IniRead($patchStatesINI, "MD5_Original", $sLivePath, "")
	If $sRecordedMD5 = "" Then Return -1
	Local $sBakMD5 = StringTrimLeft(String(_Crypt_HashFile($sBakPath, $CALG_MD5)), 2)
	If $sBakMD5 = $sRecordedMD5 Then Return 1
	LogWrite(1, ".bak MD5 mismatch vs ledger for: " & $sLivePath)
	LogWrite(1, "    recorded original MD5: " & $sRecordedMD5)
	LogWrite(1, "    actual   .bak     MD5: " & $sBakMD5)
	If $bEnableMD5 = 1 And $g_bCryptActive Then
		LogWrite(1, "MD5 Checksum: " & $sBakMD5 & @CRLF)
	EndIf
	Return 0
EndFunc

Func _RestoreManifestJsonIfBackupExists($sFilePath)
	Local $sBak = $sFilePath & ".bak"
	If Not FileExists($sBak) Then Return 0

	Local $sFileName = StringRegExpReplace($sFilePath, "^.*\\", "")

	If _VerifyBackupAgainstLedger($sFilePath, $sBak) = 0 Then
		LogWrite(1, "manifest.json restore rejected: backup differs from the recorded original; both files preserved: " & $sFilePath)
		Return -1
	EndIf

	Local $sBackupHash = _VerifiedPatchFileHash($sBak)
	If Not StringRegExp($sBackupHash, "^[0-9A-F]{64}$") Then Return -1
	Local $sTemp = $sFilePath & ".restore." & @AutoItPID & "." & StringReplace(String(TimerInit()), ".", "")
	If Not FileCopy($sBak, $sTemp) Then Return -1
	If _VerifiedPatchFileHash($sTemp) <> $sBackupHash Then
		FileDelete($sTemp)
		LogWrite(1, "manifest.json restore failed: staged copy differs from backup; live and backup preserved: " & $sFilePath)
		Return -1
	EndIf
	Local $aMove = DllCall("kernel32.dll", "bool", "MoveFileExW", "wstr", $sTemp, "wstr", $sFilePath, "dword", 9)
	Local $bMoved = Not @error And IsArray($aMove)
	If $bMoved Then $bMoved = $aMove[0] <> 0
	If Not $bMoved Then
		FileDelete($sTemp)
		LogWrite(1, "manifest.json restore FAILED (file in use?): " & $sFilePath)
		Return -1
	EndIf
	If _VerifiedPatchFileHash($sFilePath) <> $sBackupHash Then
		LogWrite(1, "manifest.json restore verification failed; original backup preserved: " & $sBak)
		Return -1
	EndIf

	Local $sMD5 = ""
	If $g_bCryptActive Then
		$sMD5 = StringTrimLeft(String(_Crypt_HashFile($sFilePath, $CALG_MD5)), 2)
	EndIf
	_QueueStateWrite($sFilePath, "", $sMD5, "", "Unpatched")
	LogWrite(1, "manifest.json restored: " & $sFileName)
	Return 3
EndFunc

Func _RecordDevOverrideStateToLedger()
	Local $sRegKey = "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options"
	Local $iRegVal = RegRead($sRegKey, "DevOverrideEnable")
	Local $sLedgerVal = (Not @error And $iRegVal = 1) ? "1" : "0"
	IniWrite($patchStatesINI, "Info", "DevOverrideEnable", $sLedgerVal)
EndFunc

Func _TidyConfigSpacing($sPath)
	If Not FileExists($sPath) Then Return
	Local $sRaw = FileRead($sPath)
	If @error Then Return
	Local $aLines = StringSplit(StringReplace($sRaw, @CR, ""), @LF)

	Local $sResult = "", $sKeep = "", $sComm = ""
	For $i = 1 To $aLines[0]
		Local $sL = StringStripWS($aLines[$i], 2)
		If $sL = "" Then ContinueLoop
		If StringLeft($sL, 1) = "[" And StringInStr($sL, "]") > 0 Then
			$sResult &= $sKeep & $sComm
			$sKeep = $sL & @LF
			$sComm = ""
		ElseIf StringLeft($sL, 1) = ";" Then
			$sComm &= $sL & @LF
		Else
			$sKeep &= $sL & @LF
		EndIf
	Next
	$sResult &= $sKeep & $sComm

	Local $aR = StringSplit(StringStripWS($sResult, 2), @LF)
	Local $sOut = "", $bAny = False
	For $i = 1 To $aR[0]
		Local $sL = $aR[$i]
		If $sL = "" Then ContinueLoop
		If StringLeft($sL, 1) = "[" And $bAny Then $sOut &= @CRLF
		$sOut &= $sL & @CRLF
		$bAny = True
	Next

	Local $hF = FileOpen($sPath, $FO_OVERWRITE)
	If $hF <> -1 Then
		FileWrite($hF, $sOut)
		FileClose($hF)
	EndIf
EndFunc

Func _FlushStateQueue()
	Local $iN = UBound($g_aStateQueue)
	If $iN = 0 And $g_mAppPrimaryExe.Count = 0 And $g_mWinTrustQueue.Count = 0 Then Return True
	Local $mSections = _StateReadSections($patchStatesINI)
	If Not IsObj($mSections) Then
		LogWrite(1, "Patch state save failed: existing ledger cannot be read. Queued records retained: " & $patchStatesINI)
		Return SetError(1, 0, False)
	EndIf

	Local $aSecStatus = _StateSectionPairs($mSections, "Patch_Status")
	Local $aSecOrig = _StateSectionPairs($mSections, "MD5_Original")
	Local $aSecPatch = _StateSectionPairs($mSections, "MD5_Patched")
	Local $aSecAppFiles = _StateSectionPairs($mSections, "App_File")
	Local $aSecAppVer = _StateSectionPairs($mSections, "App_Version")
	Local $aSecWinTrust = _StateSectionPairs($mSections, "WinTrust_Local")

	Local $mStatus = ObjCreate("Scripting.Dictionary")
	Local $mOrig = ObjCreate("Scripting.Dictionary")
	Local $mPatch = ObjCreate("Scripting.Dictionary")
	Local $mAppFiles = ObjCreate("Scripting.Dictionary")
	Local $mAppVer = ObjCreate("Scripting.Dictionary")
	Local $mWT = ObjCreate("Scripting.Dictionary")
	$mStatus.CompareMode = 1
	$mOrig.CompareMode = 1
	$mPatch.CompareMode = 1
	$mAppFiles.CompareMode = 1
	$mAppVer.CompareMode = 1
	$mWT.CompareMode = 1

	If IsArray($aSecStatus) Then
		For $k = 1 To $aSecStatus[0][0]
			$mStatus.Item($aSecStatus[$k][0]) = $aSecStatus[$k][1]
		Next
	EndIf
	If IsArray($aSecOrig) Then
		For $k = 1 To $aSecOrig[0][0]
			$mOrig.Item($aSecOrig[$k][0]) = $aSecOrig[$k][1]
		Next
	EndIf
	If IsArray($aSecPatch) Then
		For $k = 1 To $aSecPatch[0][0]
			$mPatch.Item($aSecPatch[$k][0]) = $aSecPatch[$k][1]
		Next
	EndIf
	If IsArray($aSecAppFiles) Then
		For $k = 1 To $aSecAppFiles[0][0]
			Local $sKey = $aSecAppFiles[$k][0]
			Local $sVal = $aSecAppFiles[$k][1]
			If StringInStr($sKey, "\") Or StringRegExp($sKey, "^[A-Za-z]:") Then
				If Not $mAppFiles.Exists($sVal) Then
					$mAppFiles.Item($sVal) = $sKey
				ElseIf Not StringInStr(";" & $mAppFiles.Item($sVal) & ";", ";" & $sKey & ";") Then
					$mAppFiles.Item($sVal) = $mAppFiles.Item($sVal) & ";" & $sKey
				EndIf
			Else
				If Not $mAppFiles.Exists($sKey) Then
					$mAppFiles.Item($sKey) = $sVal
				Else
					Local $sExisting = $mAppFiles.Item($sKey)
					Local $aNewPaths = StringSplit($sVal, ";", 2)
					For $sP In $aNewPaths
						If $sP = "" Then ContinueLoop
						If Not StringInStr(";" & $sExisting & ";", ";" & $sP & ";") Then
							$sExisting = $sExisting & ";" & $sP
						EndIf
					Next
					$mAppFiles.Item($sKey) = $sExisting
				EndIf
			EndIf
		Next
	EndIf
	If IsArray($aSecAppVer) Then
		For $k = 1 To $aSecAppVer[0][0]
			$mAppVer.Item($aSecAppVer[$k][0]) = $aSecAppVer[$k][1]
		Next
	EndIf
	If IsArray($aSecWinTrust) Then
		For $k = 1 To $aSecWinTrust[0][0]
			$mWT.Item($aSecWinTrust[$k][0]) = $aSecWinTrust[$k][1]
		Next
	EndIf

	For $i = 0 To $iN - 1
		Local $sPath = $g_aStateQueue[$i][0]
		Local $sApp = $g_aStateQueue[$i][1]
		$mStatus.Item($sPath) = $g_aStateQueue[$i][4]
		If $g_aStateQueue[$i][2] <> "" Then $mOrig.Item($sPath) = $g_aStateQueue[$i][2]
		If $g_aStateQueue[$i][3] <> "" Then $mPatch.Item($sPath) = $g_aStateQueue[$i][3]
		If $sApp <> "" Then
			If Not $mAppFiles.Exists($sApp) Then
				$mAppFiles.Item($sApp) = $sPath
			ElseIf Not StringInStr(";" & $mAppFiles.Item($sApp) & ";", ";" & $sPath & ";") Then
				$mAppFiles.Item($sApp) = $mAppFiles.Item($sApp) & ";" & $sPath
			EndIf
		EndIf
	Next

	For $sApp In $mAppFiles.Keys()
		Local $sExe = ""

		Local $sFirstFile = $mAppFiles.Item($sApp)
		Local $iSepIdx = StringInStr($sFirstFile, ";")
		If $iSepIdx > 0 Then $sFirstFile = StringLeft($sFirstFile, $iSepIdx - 1)
		Local $sAppRoot = StringRegExpReplace($sFirstFile, "(?i)^(.+\\Adobe\\[^\\]+\\).*$", "$1")
		If $sAppRoot = $sFirstFile Then $sAppRoot = ""

		If $sAppRoot <> "" Then
			$sExe = _FindLauncherExe($sAppRoot, $sApp)
		EndIf

		If $sExe = "" Or Not FileExists($sExe) Then
			If $g_mAppPrimaryExe.Exists($sApp) Then
				$sExe = $g_mAppPrimaryExe.Item($sApp)
			EndIf
		EndIf

		If $sExe = "" Or Not FileExists($sExe) Then ContinueLoop

		Local $sVer = FileGetVersion($sExe)
		If @error Or $sVer = "" Then
			$sVer = FileGetVersion($sExe, $FV_PRODUCTVERSION)
		EndIf
		If $sVer = "" Then $sVer = "unknown"
		$mAppVer.Item($sApp) = "v" & $sVer
	Next

	For $sApp In $g_mWinTrustQueue.Keys()
		$mWT.Item($sApp) = $g_mWinTrustQueue.Item($sApp)
	Next

	If Not _CommitStateMaps($mSections, $mStatus, $mOrig, $mPatch, $mAppFiles, $mAppVer, $mWT) Then
		LogWrite(1, "Patch state save FAILED; queued records retained for retry: " & $patchStatesINI)
		MemoWrite(@CRLF & "Could not save patch_states.ini. Check free space, permissions, and file locks, then retry before closing GenP. Patch backups were preserved.")
		Return SetError(2, 0, False)
	EndIf

	ReDim $g_aStateQueue[0][5]
	$g_mAppPrimaryExe.RemoveAll()
	$g_mWinTrustQueue.RemoveAll()
	$g_mAppVersionQueue.RemoveAll()
	Return True
EndFunc

Func _ReconcilePatchStates()
	Local $aResult[4] = [0, 0, 0, 0]

	If Not FileExists($patchStatesINI) Then
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Reconcile", "No patch_states.ini present - nothing to reconcile.")
		Return $aResult
	EndIf

	Local $hStateProbe = FileOpen($patchStatesINI, 1)
	If $hStateProbe = -1 Then
		LogWrite(1, "Reconcile aborted - patch_states.ini is not writable: " & $patchStatesINI)
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Cannot Reconcile", _
				"patch_states.ini cannot be written:" & @CRLF & @CRLF & $patchStatesINI & @CRLF & @CRLF & _
				"It may be read-only or open in another program. Fix that and try again." & @CRLF & _
				"No changes were made.")
		Return $aResult
	EndIf
	FileClose($hStateProbe)

	_LockOptionsUIForScan()

	ToggleLog(0)
	MemoWrite(@CRLF & "Reconciling patch_states.ini against current install...")
	LogWrite(1, "Reconcile: scanning " & $MyDefPath)

	Local $mSections = _StateReadSections($patchStatesINI)
	If Not IsObj($mSections) Then
		LogWrite(1, "Reconcile aborted: ledger could not be read: " & $patchStatesINI)
		_UnlockOptionsUIAfterScan()
		Return $aResult
	EndIf
	Local $aOrigSec = _StateSectionPairs($mSections, "MD5_Original")
	Local $aPatchSec = _StateSectionPairs($mSections, "MD5_Patched")
	Local $aStatSec = _StateSectionPairs($mSections, "Patch_Status")
	Local $mOrig = ObjCreate("Scripting.Dictionary")
	Local $mPatch = ObjCreate("Scripting.Dictionary")
	Local $mStatus = ObjCreate("Scripting.Dictionary")
	$mOrig.CompareMode = 1
	$mPatch.CompareMode = 1
	$mStatus.CompareMode = 1
	If IsArray($aOrigSec) Then
		For $k = 1 To $aOrigSec[0][0]
			$mOrig.Item($aOrigSec[$k][0]) = $aOrigSec[$k][1]
		Next
	EndIf
	If IsArray($aPatchSec) Then
		For $k = 1 To $aPatchSec[0][0]
			$mPatch.Item($aPatchSec[$k][0]) = $aPatchSec[$k][1]
		Next
	EndIf
	If IsArray($aStatSec) Then
		For $k = 1 To $aStatSec[0][0]
			$mStatus.Item($aStatSec[$k][0]) = $aStatSec[$k][1]
		Next
	EndIf
	$aResult[3] = $mStatus.Count

	Local $mIniSeen = ObjCreate("Scripting.Dictionary")
	$mIniSeen.CompareMode = 1

	_ResetScanCounters()
	$g_aAllFiles = $aNullArray
	ReDim $g_aAllFiles[0][6]
	$FileSearchedCount = 0
	If $bFindACC = 1 Then
		Local $aACCDirs[2]
		$aACCDirs[0] = EnvGet('ProgramFiles(x86)') & "\Common Files\Adobe"
		$aACCDirs[1] = EnvGet('ProgramFiles') & "\Common Files\Adobe"
		For $sAccDir In $aACCDirs
			If FileExists($sAccDir) Then RecursiveFileSearch($sAccDir, 0, 0)
		Next
	EndIf
	RecursiveFileSearch($MyDefPath, 0, 0)

	Local $iTotal = UBound($g_aAllFiles, 1)
	If $iTotal = 0 Then
		LogWrite(1, "Reconcile: no eligible files found in " & $MyDefPath & ".")
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Reconcile", "No eligible files found in " & $MyDefPath & "." & @CRLF & "Reconcile aborted.")
		_UnlockOptionsUIAfterScan()
		Return $aResult
	EndIf

	LogWrite(1, "Reconcile: " & $iTotal & " file(s) found on disk; " & $aResult[3] & " entries in ini.")

	Local $bWeStartedCrypt = False
	If Not $g_bCryptActive Then
		_Crypt_Startup()
		$g_bCryptActive = True
		$bWeStartedCrypt = True
	EndIf

	Local $mRemovePaths = ObjCreate("Scripting.Dictionary")
	Local $mStatusChanges = ObjCreate("Scripting.Dictionary")
	Local $mNewEntries = ObjCreate("Scripting.Dictionary")
	$mRemovePaths.CompareMode = 1
	$mStatusChanges.CompareMode = 1
	$mNewEntries.CompareMode = 1

	For $i = 0 To $iTotal - 1
		Local $sPath = $g_aAllFiles[$i][0]
		If Not FileExists($sPath) Then ContinueLoop

		If Mod($i, 10) = 0 Then
			ProgressWrite(Round(($i + 1) / $iTotal * 100))
			_ShowStatusScreen("patching", "Reconciling: " & StringRegExpReplace($sPath, "^.*\\", ""))
		EndIf

		Local $sCurMD5 = StringLower(StringTrimLeft(String(_Crypt_HashFile($sPath, $CALG_MD5)), 2))
		If $sCurMD5 = "" Then ContinueLoop

		If $mStatus.Exists($sPath) Then
			$mIniSeen.Item($sPath) = 1
			Local $sStat = $mStatus.Item($sPath)
			Local $sP = $mPatch.Exists($sPath) ? StringLower($mPatch.Item($sPath)) : ""
			Local $sO = $mOrig.Exists($sPath) ? StringLower($mOrig.Item($sPath)) : ""

			If $sStat = "Patched" Then
				If $sP <> "" And $sCurMD5 = $sP Then
					$aResult[2] += 1
				ElseIf $sO <> "" And $sCurMD5 = $sO Then
					$mStatusChanges.Item($sPath) = "Unpatched"
					$aResult[1] += 1
					LogWrite(1, "drift Patched->Unpatched - " & $sPath)
				Else
					$mRemovePaths.Item($sPath) = 1
					$aResult[1] += 1
					LogWrite(1, "external modification - " & $sPath)
				EndIf
			Else
				If $sO <> "" And $sCurMD5 = $sO Then
					$aResult[2] += 1
				ElseIf $sP <> "" And $sCurMD5 = $sP Then
					$mStatusChanges.Item($sPath) = "Patched"
					$aResult[1] += 1
					LogWrite(1, "drift Unpatched->Patched - " & $sPath)
				Else
					$mRemovePaths.Item($sPath) = 1
					$aResult[1] += 1
					LogWrite(1, "external modification - " & $sPath)
				EndIf
			EndIf
		Else
			$mNewEntries.Item($sPath) = $sCurMD5
		EndIf
	Next

	For $sIndexedPath In $mStatus.Keys()
		If Not $mIniSeen.Exists($sIndexedPath) Then
			$mRemovePaths.Item($sIndexedPath) = 1
			$aResult[0] += 1
			LogWrite(1, "Missing - " & $sIndexedPath)
		EndIf
	Next

	If $bWeStartedCrypt Then
		_Crypt_Shutdown()
		$g_bCryptActive = False
	EndIf

	Local $iNew = $mNewEntries.Count
	For $sPath In $mRemovePaths.Keys()
		If $mStatus.Exists($sPath) Then $mStatus.Remove($sPath)
		If $mOrig.Exists($sPath) Then $mOrig.Remove($sPath)
		If $mPatch.Exists($sPath) Then $mPatch.Remove($sPath)
	Next
	For $sPath In $mStatusChanges.Keys()
		$mStatus.Item($sPath) = $mStatusChanges.Item($sPath)
	Next
	For $sPath In $mNewEntries.Keys()
		$mStatus.Item($sPath) = "Unpatched"
		$mOrig.Item($sPath) = $mNewEntries.Item($sPath)
	Next
	Local $mAppFiles = _StateSectionMap($mSections, "App_File")
	For $sApp In $mAppFiles.Keys()
		If StringInStr($sApp, "\") Or StringRegExp($sApp, "^[A-Za-z]:") Then
			If $mRemovePaths.Exists($sApp) Then $mAppFiles.Remove($sApp)
			ContinueLoop
		EndIf
		Local $aPaths = StringSplit($mAppFiles.Item($sApp), ";", 2), $sKeptPaths = ""
		For $sPath In $aPaths
			If $sPath = "" Or $mRemovePaths.Exists($sPath) Then ContinueLoop
			If $sKeptPaths <> "" Then $sKeptPaths &= ";"
			$sKeptPaths &= $sPath
		Next
		If $sKeptPaths = "" Then
			$mAppFiles.Remove($sApp)
		Else
			$mAppFiles.Item($sApp) = $sKeptPaths
		EndIf
	Next
	Local $sSetupTS = @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC
	Local $mInfo = _StateSectionMap($mSections, "Info")
	$mInfo.Item("ReconcileUsed") = "1"
	$mInfo.Item("ReconcileUsedDate") = $sSetupTS
	$mInfo.Item("CreatedNew") = "0"
	$mInfo.Item("CreatedNewDate") = ""
	If Not _CommitStateMaps($mSections, $mStatus, $mOrig, $mPatch, $mAppFiles, _StateSectionMap($mSections, "App_Version"), _StateSectionMap($mSections, "WinTrust_Local")) Then
		LogWrite(1, "Reconcile save failed; original ledger preserved: " & $patchStatesINI)
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Cannot Save Reconcile", "The updated patch_states.ini could not be saved. The previous ledger was preserved. Check free space, permissions, and file locks, then retry.")
		ProgressWrite(0)
		_UnlockOptionsUIAfterScan()
		Return $aResult
	EndIf

	ProgressWrite(0)
	_ShowStatusScreen("complete", $MyDefPath)
	Sleep(1500)
	$g_bStatusScreenReady = False

	Local $sSummary = "Reconcile complete." & @CRLF & @CRLF & _
			"Files scanned on disk:    " & $iTotal & @CRLF & _
			"Entries in ini:           " & $aResult[3] & @CRLF & _
			"Confirmed accurate:       " & $aResult[2] & @CRLF & _
			"Drift corrected:          " & $aResult[1] & @CRLF & _
			"Missing (removed):        " & $aResult[0] & @CRLF & _
			"New files added:          " & $iNew & @CRLF & @CRLF & _
			"Please review the Main tab to confirm the results match your" & @CRLF & _
			"expectations. If anything looks off, use Patch or Restore as" & @CRLF & _
			"needed to bring the install back into the state you want."
	IniWrite($sINIPath, "Options", "ReconcileUsed",    "1")
	IniWrite($sINIPath, "Options", "ReconcileUsedDate", $sSetupTS)
	IniWrite($sINIPath, "Options", "CreatedNew",       "0")
	IniWrite($sINIPath, "Options", "CreatedNewDate",   "")

	LogWrite(1, "Reconcile complete: " & $aResult[2] & " accurate, " & $aResult[1] & " drift, " & $aResult[0] & " missing, " & $iNew & " new.")
	MemoWrite(@CRLF & $sSummary)
	MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Reconcile Complete", $sSummary)

	If $idOptionsReminder > 0 Then
		GUICtrlSetData($idOptionsReminder, "Changes will not take effect until saved")
		GUICtrlSetState($idOptionsReminder, $GUI_HIDE)
	EndIf
	If $idBtnSaveOptions > 0 Then GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)

	$g_bSearchCompleted = True
	$fFilesListed = 1
	GUICtrlSetState($idListview, $GUI_ENABLE)
	FillListViewWithFiles()
	_VerifyListedFiles(True)
	Local $iKeptR = _ApplyModifiedFilter()

	_GUICtrlTab_SetCurFocus($hTab, 0)
	$g_bIsPatching = False
	_RestorePostOpUI()

	If $iKeptR = 0 Then
		$g_bInModifiedMode = False
		$fFilesListed = 0
		$g_bSearchCompleted = False
		ReDim $g_aAllFiles[0][6]
		$g_mCheckedState.RemoveAll()
		FillListViewWithInfo()
		UpdateUIState()
		MemoWrite(@CRLF & "Reconcile: no files needed any action - everything confirmed accurate.")
	Else
		UpdateUIState()
		MemoWrite(@CRLF & $iKeptR & " file(s) flagged after Reconcile. Review the listview, then click Patch (or Restore) as appropriate.")
	EndIf

	Return $aResult
EndFunc

Func _CreateInitialPatchStates()
	If FileExists($patchStatesINI) Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Cannot Create", "patch_states.ini already exists. Use Reconcile instead.")
		Return
	EndIf
	Local $sStateProblem = _StateWritableProblem($patchStatesINI)
	If $sStateProblem <> "" Then
		LogWrite(1, "Create new patch_states.ini aborted: " & $sStateProblem)
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Cannot Create Patch States", $sStateProblem & @CRLF & @CRLF & "Extract GenP into a writable folder, then retry. No application files were changed.")
		Return
	EndIf

	LogWrite(1, "Create new patch_states.ini: stopping all Adobe processes before restore...")
	Local $iSurvived = _StopAllAdobeProcesses()
	If $iSurvived > 0 Then
		Local $aStillUp = ProcessList()
		Local $sSurvivorList = ""
		For $j = 1 To $aStillUp[0][0]
			If _IsAdobeProcess(StringLower($aStillUp[$j][0])) Then $sSurvivorList &= "  - " & $aStillUp[$j][0] & @CRLF
		Next
		LogWrite(1, "Create new patch_states.ini: " & $iSurvived & " Adobe process(es) could not be stopped.")
		MsgBox(BitOR($MB_OK, $MB_ICONWARNING, $MB_SYSTEMMODAL), "Processes Still Running", _
				$iSurvived & " Adobe process(es) could not be stopped:" & @CRLF & @CRLF & _
				$sSurvivorList & @CRLF & _
				"Continuing -- any locked files will be skipped and reported back.")
	EndIf

	_LockOptionsUIForScan()
	ToggleLog(0)
	MemoWrite(@CRLF & "Building initial patch_states.ini - scanning files...")
	LogWrite(1, "Create new patch_states.ini: scanning " & $MyDefPath)

	_ResetScanCounters()
	$g_aAllFiles = $aNullArray
	ReDim $g_aAllFiles[0][6]
	$FileSearchedCount = 0
	If $bFindACC = 1 Then
		Local $aACCDirs[2]
		$aACCDirs[0] = EnvGet('ProgramFiles(x86)') & "\Common Files\Adobe"
		$aACCDirs[1] = EnvGet('ProgramFiles') & "\Common Files\Adobe"
		For $sAccDir In $aACCDirs
			If FileExists($sAccDir) Then RecursiveFileSearch($sAccDir, 0, 0)
		Next
	EndIf
	RecursiveFileSearch($MyDefPath, 0, 0)

	If UBound($g_aAllFiles, 1) = 0 Then
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Create New", "No eligible files found in " & $MyDefPath & "." & @CRLF & "patch_states.ini was not created.")
		LogWrite(1, "Create new patch_states.ini: aborted - no eligible files in " & $MyDefPath & ".")
		_UnlockOptionsUIAfterScan()
		Return
	EndIf

	Local $iTotal = UBound($g_aAllFiles, 1)
	LogWrite(1, "Create new patch_states.ini: found " & $iTotal & " eligible file(s).")

	MemoWrite(@CRLF & "Phase 1 of 2: restoring patched files to originals (" & $iTotal & " found)...")
	LogWrite(1, "Create new patch_states.ini: beginning restore phase...")
	Local $iRestored = 0, $iRestoreFailed = 0, $iRestoreStale = 0

	Local $bWeStartedCrypt = False
	If Not $g_bCryptActive Then
		_Crypt_Startup()
		$g_bCryptActive = True
		$bWeStartedCrypt = True
	EndIf

	For $i = 0 To $iTotal - 1
		Local $sPath = $g_aAllFiles[$i][0]
		Local $sBakR = $sPath & ".bak"
		If Not FileExists($sBakR) Then ContinueLoop

		Local $sFileNameR = StringLower(StringRegExpReplace($sPath, "^.*\\", ""))
		If $sFileNameR = "appspanelbl.dll" Or $sFileNameR = "adobe desktop service.exe" Then
			_ProcessCloseEx("""Creative Cloud.exe""")
			_ProcessCloseEx("""Adobe Desktop Service.exe""")
			Sleep(100)
		EndIf

		Local $sStaleWhy = ""
		Local $sExtLC = StringLower(StringRegExpReplace($sPath, "^.*\.", ""))
		If FileExists($sPath) And $sExtLC <> "js" And $sExtLC <> "json" Then
			Local $sVerBak = FileGetVersion($sBakR)
			If @error Or $sVerBak = "" Then $sVerBak = FileGetVersion($sBakR, $FV_PRODUCTVERSION)
			Local $sVerLive = FileGetVersion($sPath)
			If @error Or $sVerLive = "" Then $sVerLive = FileGetVersion($sPath, $FV_PRODUCTVERSION)
			If $sVerBak <> "" And $sVerLive <> "" And $sVerBak <> $sVerLive Then
				$sStaleWhy = "version " & $sVerBak & " -> " & $sVerLive
			EndIf

			If $sStaleWhy = "" And FileGetSize($sBakR) <> FileGetSize($sPath) Then
				$sStaleWhy = "size mismatch"
			EndIf

			If $sStaleWhy = "" Then
				Local $sRecOrig  = IniRead($patchStatesINI, "MD5_Original", $sPath, "")
				Local $sRecPatch = IniRead($patchStatesINI, "MD5_Patched",  $sPath, "")
				If $sRecOrig <> "" Or $sRecPatch <> "" Then
					Local $sLiveNow = StringLower(StringTrimLeft(String(_Crypt_HashFile($sPath, $CALG_MD5)), 2))
					If $sLiveNow <> "" And $sLiveNow <> $sRecOrig And $sLiveNow <> $sRecPatch Then
						$sStaleWhy = "MD5 matches neither recorded original nor patched"
					EndIf
				EndIf
			EndIf
		EndIf

		If $sStaleWhy <> "" Then
			FileDelete($sBakR)
			$iRestoreStale += 1
			LogWrite(1, "Restore skipped - stale .bak from a previous app version (" & $sStaleWhy & "), removed: " & $sPath)
			ContinueLoop
		EndIf
		If FileMove($sBakR, $sPath, $FC_OVERWRITE) Then
			$iRestored += 1
		Else
			$iRestoreFailed += 1
			LogWrite(1, "Restore failed (file in use?): " & $sPath)
		EndIf

		If Mod($i, 10) = 0 Then
			ProgressWrite(Round(($i + 1) / $iTotal * 50))
		EndIf
	Next

	LogWrite(1, "Restore phase: " & $iRestored & " restored, " & $iRestoreStale & " stale skipped, " & $iRestoreFailed & " failed.")
	MemoWrite("Restore complete: " & $iRestored & " file(s) returned to original state.")

	Local $mStatus   = ObjCreate("Scripting.Dictionary")
	Local $mOrig     = ObjCreate("Scripting.Dictionary")
	Local $mPatched  = ObjCreate("Scripting.Dictionary")
	Local $mAppFiles = ObjCreate("Scripting.Dictionary")
	Local $mAppVer   = ObjCreate("Scripting.Dictionary")
	Local $mWT       = ObjCreate("Scripting.Dictionary")
	Local $mPrimaryExe = ObjCreate("Scripting.Dictionary")

	Local $iModifiedCount = 0, $iUnpatchedCount = 0, $iUnknownCount = 0
	MemoWrite(@CRLF & "Phase 2 of 2: hashing " & $iTotal & " file(s)...")
	ProgressWrite(50)
	_SubProgressWrite(0)

	For $i = 0 To $iTotal - 1
		Local $sPath = $g_aAllFiles[$i][0]
		If Not FileExists($sPath) Then ContinueLoop

		Local $sApp = _GetAppGroupName($sPath)
		Local $sFileName = StringRegExpReplace($sPath, "^.*\\", "")

		If $mAppFiles.Exists($sApp) Then
			$mAppFiles.Item($sApp) = $mAppFiles.Item($sApp) & ";" & $sPath
		Else
			$mAppFiles.Item($sApp) = $sPath
		EndIf

		If StringRight($sFileName, 4) = ".exe" Then
			If Not $mPrimaryExe.Exists($sApp) Then
				$mPrimaryExe.Item($sApp) = $sPath
			Else
				If StringInStr($sFileName, StringLeft($sApp, 6)) Then
					$mPrimaryExe.Item($sApp) = $sPath
				EndIf
			EndIf
		EndIf

		Local $sBakPath = $sPath & ".bak"

		If FileExists($sBakPath) Then
			Local $sOrigMD5 = StringLower(StringTrimLeft(String(_Crypt_HashFile($sBakPath, $CALG_MD5)), 2))
			Local $sLiveMD5 = StringLower(StringTrimLeft(String(_Crypt_HashFile($sPath,    $CALG_MD5)), 2))
			If Not StringRegExp($sOrigMD5, "^[0-9a-f]{32}$") Or Not StringRegExp($sLiveMD5, "^[0-9a-f]{32}$") Then
				$mStatus.Item($sPath) = "Unknown"
				If StringRegExp($sOrigMD5, "^[0-9a-f]{32}$") Then $mOrig.Item($sPath) = $sOrigMD5
				$iUnknownCount += 1
				LogWrite(1, "Initial state hash failed; file remains Unknown: " & $sPath)
			ElseIf $sOrigMD5 = $sLiveMD5 Then
				$mStatus.Item($sPath) = "Unpatched"
				$mOrig.Item($sPath)   = $sOrigMD5
				$iUnpatchedCount += 1
			Else
				; A remaining backup proves a restore did not finish, not that
				; the live bytes are a verified patch output.
				$mStatus.Item($sPath)  = "Modified"
				$mOrig.Item($sPath)    = $sOrigMD5
				$iModifiedCount += 1
				LogWrite(1, "Initial state retains original backup; live output is unverified: " & $sPath)
			EndIf
		Else
			Local $sLiveMD5 = StringLower(StringTrimLeft(String(_Crypt_HashFile($sPath, $CALG_MD5)), 2))
			If StringRegExp($sLiveMD5, "^[0-9a-f]{32}$") Then
				$mStatus.Item($sPath) = "Unpatched"
				$mOrig.Item($sPath)   = $sLiveMD5
				$iUnpatchedCount += 1
			Else
				$mStatus.Item($sPath) = "Unknown"
				$iUnknownCount += 1
				LogWrite(1, "Initial state hash failed; file remains Unknown: " & $sPath)
			EndIf
			$sLiveMD5 = ""
		EndIf

		If Mod($i, 10) = 0 Then
			ProgressWrite(50 + Round(($i + 1) / $iTotal * 50))
			_ShowStatusScreen("patching", "Hashing: " & $sFileName)
		EndIf
	Next

	For $sApp In $mAppFiles.Keys()
		Local $sExe = ""

		Local $sFirstFile = $mAppFiles.Item($sApp)
		Local $iSepIdx = StringInStr($sFirstFile, ";")
		If $iSepIdx > 0 Then $sFirstFile = StringLeft($sFirstFile, $iSepIdx - 1)
		Local $sAppRootForExe = StringRegExpReplace($sFirstFile, "(?i)^(.+\\Adobe\\[^\\]+\\).*$", "$1")
		If $sAppRootForExe <> $sFirstFile And FileExists($sAppRootForExe) Then
			$sExe = _FindLauncherExe($sAppRootForExe, $sApp)
		EndIf

		If $sExe = "" Or Not FileExists($sExe) Then
			If $mPrimaryExe.Exists($sApp) Then
				$sExe = $mPrimaryExe.Item($sApp)
			EndIf
		EndIf

		If $sExe <> "" And FileExists($sExe) Then
			Local $sVer = FileGetVersion($sExe)
			If @error Or $sVer = "" Then $sVer = FileGetVersion($sExe, $FV_PRODUCTVERSION)
			If $sVer = "" Then $sVer = "unknown"
			$mAppVer.Item($sApp) = "v" & $sVer
		Else
			$mAppVer.Item($sApp) = "vunknown"
		EndIf
	Next

	For $sApp In $mAppFiles.Keys()
		Local $sFirstFile = $mAppFiles.Item($sApp)
		Local $iSepIdx = StringInStr($sFirstFile, ";")
		If $iSepIdx > 0 Then $sFirstFile = StringLeft($sFirstFile, $iSepIdx - 1)
		Local $sAppRoot = StringRegExpReplace($sFirstFile, "(?i)^(.+\\Adobe\\[^\\]+\\).*$", "$1")
		If $sAppRoot <> $sFirstFile And FileExists($sAppRoot) Then
			$mWT.Item($sApp) = _HasWinTrustDll($sAppRoot) ? "1" : "0"
		Else
			$mWT.Item($sApp) = "0"
		EndIf
	Next

	If $bWeStartedCrypt Then
		_Crypt_Shutdown()
		$g_bCryptActive = False
	EndIf

	Local $sSetupTS = @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC
	Local $mSections = _StateReadSections("")
	Local $mInfo = _StateSectionMap($mSections, "Info")
	$mInfo.Item("Created") = _NowCalc()
	$mInfo.Item("Origin") = "create-new"
	$mInfo.Item("CreatedNew") = "1"
	$mInfo.Item("CreatedNewDate") = $sSetupTS
	$mInfo.Item("ReconcileUsed") = "0"
	$mInfo.Item("ReconcileUsedDate") = ""
	If Not _CommitStateMaps($mSections, $mStatus, $mOrig, $mPatched, $mAppFiles, $mAppVer, $mWT, True) Then
		LogWrite(1, "Create new patch_states.ini failed while saving. Auto-patch cancelled: " & $patchStatesINI)
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Cannot Save Patch States", "patch_states.ini could not be saved. Check free space, permissions, and file locks, then retry. Auto-patching was cancelled.")
		ProgressWrite(0)
		_SubProgressWrite(0)
		_UnlockOptionsUIAfterScan()
		Return
	EndIf
	IniWrite($sINIPath, "Options", "CreatedNew",       "1")
	IniWrite($sINIPath, "Options", "CreatedNewDate",   $sSetupTS)
	IniWrite($sINIPath, "Options", "ReconcileUsed",    "0")
	IniWrite($sINIPath, "Options", "ReconcileUsedDate", "")

	RegWrite("HKEY_LOCAL_MACHINE\SOFTWARE\Wow6432Node\Adobe\Licensing\UserSpecificLicensing", "Enabled", "REG_SZ", "0")

	ProgressWrite(0)
	_SubProgressWrite(0)
	If $g_idOptionsProgress > 0 Then
		GUICtrlSendMsg($g_idOptionsProgress, 0x040A, 0, 0)
		GUICtrlSetState($g_idOptionsProgress, $GUI_HIDE)
	EndIf
	_ShowStatusScreen("complete", $MyDefPath)
	Sleep(1500)
	$g_bStatusScreenReady = False

	Local $sSummary = "patch_states.ini built - auto-patch starting." & @CRLF & @CRLF & _
			"App groups:        " & $mAppFiles.Count & @CRLF & _
			"Files found:       " & $iTotal & @CRLF & _
			"Restored:          " & $iRestored & @CRLF & _
			($iRestoreFailed > 0 ? "Restore failed:    " & $iRestoreFailed & " (unverified files remain Modified or Unknown)" & @CRLF : "") & _
			($iUnknownCount > 0 ? "Hash failed:       " & $iUnknownCount & " (Unknown)" & @CRLF : "") & _
			@CRLF & "Switching to Main tab - auto-patch begins shortly."

	LogWrite(1, "Create new patch_states.ini complete: " & $iTotal & " indexed (" & $iModifiedCount & " modified, " & $iUnpatchedCount & " unpatched, " & $iUnknownCount & " unknown).")
	MemoWrite(@CRLF & $sSummary)
	_MonoInfoBox("patch_states.ini created", $sSummary, 15)

	If $idOptionsReminder > 0 Then
		GUICtrlSetData($idOptionsReminder, "Changes will not take effect until saved")
		GUICtrlSetState($idOptionsReminder, $GUI_HIDE)
	EndIf
	If $idBtnSaveOptions > 0 Then GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)

	$g_bSearchCompleted = True
	$fFilesListed = 1
	GUICtrlSetState($idListview, $GUI_ENABLE)
	FillListViewWithFiles()
	_SyncWinTrustFromDisk()
	_VerifyListedFiles(True)
	Local $iKept = _ApplyModifiedFilter()

	_GUICtrlTab_SetCurFocus($hTab, 0)

	If $iKept = 0 Then
		$g_bIsPatching = False
		_ShowEmptyModifiedNotice()
		_RestorePostOpUI()
		UpdateUIState()
	Else
		UpdateUIState()
		MemoWrite(@CRLF & $iKept & " file(s) ready - auto-patching to finalise the install...")
		$g_bAutoPatchPending = True
	EndIf
EndFunc

Func _MaintainInisAlphebeticalWithSpacing($sINIPath)
	If Not FileExists($sINIPath) Then Return False
	Local $mSections = _StateReadSections($sINIPath)
	If Not IsObj($mSections) Then Return SetError(1, 0, False)
	Return _StateCommitText($sINIPath, _StateSectionsText($mSections))
EndFunc

Func _WriteSectionFromMap($sSection, $mMap)
	Local $mSections = _StateReadSections($patchStatesINI)
	If Not IsObj($mSections) Then Return SetError(1, 0, False)
	$mSections.Item($sSection) = $mMap
	Return _StateCommitText($patchStatesINI, _StateSectionsText($mSections))
EndFunc

; Windows profile section APIs have a fixed buffer. A full text parse prevents
; a large installation's ledger from being truncated during a save or sort.
Func _StateReadSections($sPath)
	Local $mSections = ObjCreate("Scripting.Dictionary")
	$mSections.CompareMode = 1
	If $sPath = "" Or Not FileExists($sPath) Then Return $mSections
	Local $sText = FileRead($sPath)
	If @error Then Return SetError(1, 0, 0)
	Local $aLines = StringSplit(StringReplace($sText, @CR, ""), @LF, 2)
	Local $mSection = 0
	For $sLine In $aLines
		Local $sTrimmed = StringStripWS($sLine, 3)
		If $sTrimmed = "" Or StringLeft($sTrimmed, 1) = ";" Then ContinueLoop
		If StringLeft($sTrimmed, 1) = "[" Then
			Local $iEnd = StringInStr($sTrimmed, "]")
			If $iEnd > 2 Then $mSection = _StateSectionMap($mSections, StringMid($sTrimmed, 2, $iEnd - 2))
			ContinueLoop
		EndIf
		If Not IsObj($mSection) Then ContinueLoop
		Local $iEquals = StringInStr($sLine, "=")
		If $iEquals < 2 Then ContinueLoop
		Local $sKey = StringStripWS(StringLeft($sLine, $iEquals - 1), 3)
		Local $sValue = StringStripWS(StringMid($sLine, $iEquals + 1), 3)
		If StringLen($sValue) >= 2 And StringLeft($sValue, 1) = '"' And StringRight($sValue, 1) = '"' Then $sValue = StringTrimRight(StringTrimLeft($sValue, 1), 1)
		If Not $mSection.Exists($sKey) Then $mSection.Item($sKey) = $sValue
	Next
	Return $mSections
EndFunc

Func _StateSectionMap($mSections, $sSection)
	If $mSections.Exists($sSection) Then Return $mSections.Item($sSection)
	Local $mSection = ObjCreate("Scripting.Dictionary")
	$mSection.CompareMode = 1
	$mSections.Item($sSection) = $mSection
	Return $mSection
EndFunc

Func _StateSectionPairs($mSections, $sSection)
	Local $mSection = _StateSectionMap($mSections, $sSection)
	Local $aPairs[$mSection.Count + 1][2], $i = 1
	$aPairs[0][0] = $mSection.Count
	For $sKey In $mSection.Keys()
		$aPairs[$i][0] = $sKey
		$aPairs[$i][1] = $mSection.Item($sKey)
		$i += 1
	Next
	Return $aPairs
EndFunc

Func _StateSectionsText($mSections)
	Local $aOrder[7] = ["App_Version", "App_File", "Patch_Status", "MD5_Original", "MD5_Patched", "WinTrust_Local", "Info"]
	Local $aFinal = $aOrder, $mKnown = ObjCreate("Scripting.Dictionary")
	$mKnown.CompareMode = 1
	For $sSection In $aOrder
		$mKnown.Item($sSection) = 1
	Next
	For $sSection In $mSections.Keys()
		If Not $mKnown.Exists($sSection) Then _ArrayAdd($aFinal, $sSection)
	Next
	Local $sOut = ""
	For $sSection In $aFinal
		If Not $mSections.Exists($sSection) Then ContinueLoop
		Local $mSection = $mSections.Item($sSection)
		If $mSection.Count = 0 Then ContinueLoop
		Local $aKeys = $mSection.Keys()
		_ArraySort($aKeys)
		If $sOut <> "" Then $sOut &= @CRLF
		$sOut &= "[" & $sSection & "]" & @CRLF
		For $sKey In $aKeys
			$sOut &= $sKey & "=" & $mSection.Item($sKey) & @CRLF
		Next
	Next
	Return $sOut
EndFunc

Func _StateWritableProblem($sPath)
	If FileExists($sPath) And StringInStr(FileGetAttrib($sPath), "R") Then Return "The state ledger is read-only: " & $sPath
	Local $sTemp = $sPath & ".tmp." & @AutoItPID & "." & StringReplace(String(TimerInit()), ".", "")
	Local $hFile = FileOpen($sTemp, BitOR($FO_OVERWRITE, $FO_UTF16_LE))
	If $hFile = -1 Then Return "Cannot write a state ledger in: " & StringRegExpReplace($sPath, "\\[^\\]+$", "")
	FileClose($hFile)
	FileDelete($sTemp)
	Return ""
EndFunc

Func _StateCommitText($sPath, $sText, $bCreateOnly = False)
	If $bCreateOnly And FileExists($sPath) Then Return SetError(1, 0, False)
	If FileExists($sPath) And StringInStr(FileGetAttrib($sPath), "R") Then Return SetError(2, 0, False)
	Local $sTemp = $sPath & ".tmp." & @AutoItPID & "." & StringReplace(String(TimerInit()), ".", "")
	Local $hFile = FileOpen($sTemp, BitOR($FO_OVERWRITE, $FO_UTF16_LE))
	If $hFile = -1 Then Return SetError(3, 0, False)
	Local $bWritten = FileWrite($hFile, $sText)
	Local $bFlushed = FileFlush($hFile)
	FileClose($hFile)
	Local $sReadBack = FileRead($sTemp), $iReadError = @error
	If Not $bWritten Or Not $bFlushed Or $iReadError Or StringCompare($sReadBack, $sText, 1) <> 0 Then
		FileDelete($sTemp)
		Return SetError(4, 0, False)
	EndIf
	; Same-directory rename keeps the previous file intact until the complete
	; UTF-16 snapshot is ready, and supports Windows' Unicode profile APIs.
	Local $iFlags = 8
	If Not $bCreateOnly Then $iFlags = BitOR($iFlags, 1)
	Local $aMove = DllCall("kernel32.dll", "bool", "MoveFileExW", "wstr", $sTemp, "wstr", $sPath, "dword", $iFlags)
	If @error Or Not IsArray($aMove) Then
		FileDelete($sTemp)
		Return SetError(5, 0, False)
	EndIf
	If Not $aMove[0] Then
		FileDelete($sTemp)
		Return SetError(6, 0, False)
	EndIf
	Return True
EndFunc

Func _CommitStateMaps($mSections, $mStatus, $mOrig, $mPatch, $mAppFiles, $mAppVer, $mWT, $bCreateOnly = False)
	$mSections.Item("Patch_Status") = $mStatus
	$mSections.Item("MD5_Original") = $mOrig
	$mSections.Item("MD5_Patched") = $mPatch
	$mSections.Item("App_File") = $mAppFiles
	$mSections.Item("App_Version") = $mAppVer
	$mSections.Item("WinTrust_Local") = $mWT
	Local $mInfo = _StateSectionMap($mSections, "Info")
	$mInfo.Item("GenPVersion") = $g_Version
	$mInfo.Item("ConfigVersion") = $ConfigVerVar
	$mInfo.Item("LastRun") = @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC
	Local $iOverride = RegRead("HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options", "DevOverrideEnable")
	$mInfo.Item("DevOverrideEnable") = (Not @error And $iOverride = 1) ? "1" : "0"
	Return _StateCommitText($patchStatesINI, _StateSectionsText($mSections), $bCreateOnly)
EndFunc

Func _CleanOrphanBaks(ByRef $aRestoredPaths)
	Local $iRemoved = 0
	If UBound($aRestoredPaths) > 0 Then
		Local $mDirs = ObjCreate("Scripting.Dictionary")
		For $i = 0 To UBound($aRestoredPaths) - 1
			Local $sPath = $aRestoredPaths[$i]
			Local $iSlash = StringInStr($sPath, "\", 0, -1)
			If $iSlash > 0 Then
				Local $sDir = StringLeft($sPath, $iSlash - 1)
				If Not $mDirs.Exists($sDir) Then $mDirs.Item($sDir) = 1
			EndIf
		Next

		For $sDir In $mDirs.Keys
			Local $hFind = FileFindFirstFile($sDir & "\*.bak")
			If $hFind = -1 Then ContinueLoop
			While 1
				Local $sName = FileFindNextFile($hFind)
				If @error Then ExitLoop
				Local $sBak = $sDir & "\" & $sName
				If StringInStr(FileGetAttrib($sBak), "D") Then ContinueLoop

				Local $sSibling = StringTrimRight($sBak, 4)
				If FileExists($sSibling) Then ContinueLoop

				If FileDelete($sBak) Then
					$iRemoved += 1
					LogWrite(1, "Removed orphaned backup (no sibling file present): " & $sBak)
				EndIf
			WEnd
			FileClose($hFind)
		Next
	EndIf

	Local $iKept = 0
	Local $aKeptNames[0]
	Local $iCount = _GUICtrlListView_GetItemCount($g_idListview)
	For $i = 0 To $iCount - 1
		Local $sStatus = _GUICtrlListView_GetItemText($g_idListview, $i, 2)
		If $sStatus <> "Patched" Then ContinueLoop
		Local $sPath = _GUICtrlListView_GetItemText($g_idListview, $i, 1)
		If $sPath = "" Then ContinueLoop
		Local $sName = StringLower(StringRegExpReplace($sPath, "^.*\\", ""))
		If $sName = "manifest.json" Then ContinueLoop
		Local $sBak = $sPath & ".bak"
		If Not FileExists($sBak) Then ContinueLoop
		$iKept += 1
		ReDim $aKeptNames[$iKept]
		$aKeptNames[$iKept - 1] = $sBak
	Next

	If $iRemoved > 0 Then
		LogWrite(1, "Cleaned " & $iRemoved & " orphaned .bak file(s) from restored folder(s).")
	EndIf
	If $iKept > 0 Then
		LogWrite(1, "Preserved " & $iKept & " .bak file(s) for files still patched:")
		MemoWrite(@CRLF & "Preserved " & $iKept & " backup(s) for files still in use:")
		For $i = 0 To UBound($aKeptNames) - 1
			LogWrite(1, "  - " & $aKeptNames[$i])
			MemoWrite("  - " & $aKeptNames[$i])
		Next
	EndIf
	Return $iRemoved
EndFunc

Func IniReadArray($FileName, $section, $key, $default)
	Local $sINI = IniRead($FileName, $section, $key, $default)
	$sINI = StringReplace($sINI, '"', '')
	StringReplace($sINI, ",", ",")
	Local $aSize = @extended
	Local $aReturn[$aSize + 1]
	Local $aSplit = StringSplit($sINI, ",")
	For $i = 0 To $aSize
		$aReturn[$i] = $aSplit[$i + 1]
	Next
	Return $aReturn
EndFunc

Func ReplaceToArray($sParam)
	Local $sString = StringReplace($sParam, '"', '')
	StringReplace($sString, ",", ",")
	Local $aSize = @extended
	Local $aReturn[$aSize + 1]
	Local $aSplit = StringSplit($sString, ",")
	For $i = 0 To $aSize
		$aReturn[$i] = $aSplit[$i + 1]
	Next
	Return $aReturn
EndFunc

Func _IsChecked($idControlID)
	Return BitAND(GUICtrlRead($idControlID), $GUI_CHECKED) = $GUI_CHECKED
EndFunc

Func SaveOptionsToConfig()
	If Not _FlushStateQueue() Then
		MsgBox($MB_ICONERROR, "Patch History Not Saved", "Save Options stopped because patch_states.ini could not be saved." & @CRLF & _
				"Queued records are retained. Correct the folder permissions, free space, or file lock, then retry.")
		Return
	EndIf
	If _IsChecked($idResetOnSave) Then
		Local $iConfirm = MsgBox(BitOR($MB_YESNO, $MB_ICONEXCLAMATION), _
				"Reset Patch States?", _
				"Delete patch_states.ini? All recorded patch/restore history" & @CRLF & _
				"(MD5 hashes, Patched/Unpatched flags, app versions) will be lost." & @CRLF & @CRLF & _
				"Your actual patched files on disk are NOT affected - only GenP's" & @CRLF & _
				"internal record of what it has patched.")
		If $iConfirm = $IDYES Then
			If FileExists($patchStatesINI) Then
				Local $sBackupPath = $patchStatesINI & ".before-reset-" & _
						@YEAR & "-" & @MON & "-" & @MDAY & "_" & @HOUR & @MIN & @SEC & ".bak"
				If FileCopy($patchStatesINI, $sBackupPath, 1) Then
					LogWrite(1, "Reset Patch States: backup created at " & $sBackupPath)
				Else
					LogWrite(1, "Reset Patch States: WARNING - backup copy failed; deleting anyway as user requested.")
				EndIf
				If FileDelete($patchStatesINI) Then
					IniWrite($sINIPath, "Options", "CreatedNew",        "0")
					IniWrite($sINIPath, "Options", "CreatedNewDate",    "")
					IniWrite($sINIPath, "Options", "ReconcileUsed",     "0")
					IniWrite($sINIPath, "Options", "ReconcileUsedDate", "")
					$g_sToolbarApps = ""
					_RefreshAppsToolbar()
					MemoWrite(@CRLF & "patch_states.ini deleted at user request (backup: " & $sBackupPath & ").")
					LogWrite(1, "Reset Patch States: deleted " & $patchStatesINI)
				Else
					MemoWrite(@CRLF & "Error: could not delete patch_states.ini (file in use?).")
					LogWrite(1, "Reset Patch States FAILED: " & $patchStatesINI)
				EndIf
			Else
				LogWrite(1, "Reset Patch States: no patch_states.ini present, nothing to delete.")
			EndIf
		EndIf
		GUICtrlSetState($idResetOnSave, $GUI_UNCHECKED)
	EndIf

	If _IsChecked($idFinalCleanCheck) Then
		_RunFinalCleanCheck()
		GUICtrlSetState($idFinalCleanCheck, $GUI_UNCHECKED)
	EndIf

	If _IsChecked($idCreateStates) Then
		If FileExists($patchStatesINI) Then
			MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Cannot create new patch_states.ini", _
					"A patch_states.ini already exists at:" & @CRLF & $patchStatesINI & @CRLF & @CRLF & _
					"Use 'Reconcile imported patch_states.ini' instead, which validates" & @CRLF & _
					"the existing file against your current install.")
		Else
			_CreateInitialPatchStates()
		EndIf
		GUICtrlSetState($idCreateStates, $GUI_UNCHECKED)
	EndIf

	If _IsChecked($idReconcileStates) Then
		_ReconcilePatchStates()
		GUICtrlSetState($idReconcileStates, $GUI_UNCHECKED)
	EndIf

	IniWrite($sINIPath, "Options", "FindACC", _IsChecked($idFindACC) ? "1" : "0")
	IniDelete($sINIPath, "Options", "EnableMD5")
	IniWrite($sINIPath, "Options", "OnlyDefaultFolders", _IsChecked($idOnlyAFolders) ? "1" : "0")
	IniWrite($sINIPath, "Options", "ShowBetaApps", _IsChecked($idShowBetaApps) ? "1" : "0")
	IniWrite($sINIPath, "Options", "EnableGood1", _IsChecked($idEnableGood1) ? "1" : "0")
	IniWrite($sINIPath, "Options", "ClearLicenseCaches", _IsChecked($idClearLicCaches) ? "1" : "0")
	IniWrite($sINIPath, "Options", "DeleteSourcesAfterInstall", _IsChecked($idDlDeleteSourcesAfterInstall) ? "1" : "0")
	Local $bNGLDisplayChanged = ($bEnableNGLFirewall <> (_IsChecked($idEnableNGLFirewall) ? 1 : 0))
	$bEnableNGLFirewall = _IsChecked($idEnableNGLFirewall) ? 1 : 0
	IniWrite($sINIPath, "Options", "NGLFirewall", $bEnableNGLFirewall ? "1" : "0")
	$bShowLaunchBar = _IsChecked($idShowLaunchBar) ? 1 : 0
	IniWrite($sINIPath, "Options", "ShowLaunchBar", $bShowLaunchBar ? "1" : "0")
	If $bShowLaunchBar Then
		If Not FileExists($patchStatesINI) Then
			MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION, $MB_SYSTEMMODAL), "Launch Toolbar", _
					"No patch_states.ini found." & @CRLF & @CRLF & _
					"The toolbar will not be shown until one is created." & @CRLF & _
					"Use 'Create new patch_states.ini' in the First Run Options.")
			$bShowLaunchBar = 0
			IniWrite($sINIPath, "Options", "ShowLaunchBar", "0")
			GUICtrlSetState($idShowLaunchBar, $GUI_UNCHECKED)
		ElseIf Not _PatchStatesSetupDone() Then
			MsgBox(BitOR($MB_OK, $MB_ICONWARNING, $MB_SYSTEMMODAL), "Launch Toolbar", _
					"patch_states.ini exists but setup has not been verified." & @CRLF & @CRLF & _
					"The toolbar requires that one of the following was completed:" & @CRLF & @CRLF & _
					"  - Create new patch_states.ini, or" & @CRLF & _
					"  - Reconcile imported patch_states.ini" & @CRLF & @CRLF & _
					"Run the appropriate option in First Run Options and save again.")
			$bShowLaunchBar = 0
			IniWrite($sINIPath, "Options", "ShowLaunchBar", "0")
			GUICtrlSetState($idShowLaunchBar, $GUI_UNCHECKED)
		EndIf
	EndIf
	_RefreshAppsToolbar()

	If $bNGLDisplayChanged And $g_idListview <> 0 Then _ApplyVisibilityFilter()
	IniWrite($sINIPath, "Options", "UseCustomDefault", _IsChecked($idUseCustomDefault) ? "1" : "0")
	Local $sTypedPath = StringStripWS(GUICtrlRead($idBtnSetCustomPath), 3)
	Local $sDefaultPath = @ProgramFilesDir & "\Adobe"
	If _IsChecked($idUseCustomDefault) Then
		If $sTypedPath <> "" And FileExists($sTypedPath) And StringInStr(FileGetAttrib($sTypedPath), "D") Then
			IniWrite($sINIPath, "Custom_Default", "Path", $sTypedPath)
			$g_sCustomDefaultPath = $sTypedPath
			$g_sPendingCustomPath = $sTypedPath
		Else
			MsgBox($MB_OK, "No custom path set", _
					"'Use custom default search path' is ticked but the path is empty or invalid." & @CRLF & @CRLF & _
					"At next launch the tool will revert to " & $sDefaultPath & "." & @CRLF & _
					"Set a valid folder and save again to enable the custom path.")
			$g_sCustomDefaultPath = ""
			$g_sPendingCustomPath = ""
			IniDelete($sINIPath, "Custom_Default", "Path")
			IniDelete($sINIPath, "Custom_Default")
		EndIf
	Else
		$g_sPendingCustomPath = ""
		$g_sCustomDefaultPath = ""
		IniDelete($sINIPath, "Custom_Default", "Path")
		IniDelete($sINIPath, "Custom_Default")
		GUICtrlSetData($idBtnSetCustomPath, $sDefaultPath)
	EndIf

	Local $sOldDefPath = $MyDefPath
	If _IsChecked($idUseCustomDefault) And $g_sCustomDefaultPath <> "" _
			And FileExists($g_sCustomDefaultPath) And StringInStr(FileGetAttrib($g_sCustomDefaultPath), "D") Then
		$MyDefPath = StringRegExpReplace($g_sCustomDefaultPath, "\\+", "\\")
	Else
		$MyDefPath = StringRegExpReplace(@ProgramFilesDir & "\Adobe", "\\+", "\\")
	EndIf
	If $MyDefPath <> $sOldDefPath Then
		$g_bSearchCompleted = False
		If $g_idListview <> 0 Then FillListViewWithInfo()
		MemoWrite(@CRLF & "Search path updated to:" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "Press the Search button to scan the new location.")
		LogWrite(1, "Search path changed (immediate apply): " & $MyDefPath)
	EndIf

	Local $sNewDomainListURL = StringStripWS(GUICtrlRead($idCustomDomainListInput), 1)
	If $sNewDomainListURL = "" Then
		$sNewDomainListURL = $sDefaultDomainListURL
		GUICtrlSetData($idCustomDomainListInput, $sNewDomainListURL)
		MsgBox(0, "Empty URL", "The custom domain list URL cannot be empty. Default URL set.")
	EndIf

	If $sNewDomainListURL <> $sCurrentDomainListURL Then
		IniWrite($sINIPath, "Options", "CustomDomainListURL", $sNewDomainListURL)
		$sCurrentDomainListURL = $sNewDomainListURL
	EndIf

	If $bUseCustomWinTrust = 1 And $g_sWinTrustPath <> "" And $g_sWinTrustPath <> @ProgramFilesDir & "\Adobe" Then
		IniWrite($sINIPath, "Custom_WinTrust", "Path", $g_sWinTrustPath)
	EndIf
	IniDelete($sINIPath, "Options", "WinTrustPath")
	_TidyConfigSpacing($sINIPath)
	_SnapshotOptions()

	MemoWrite(@CRLF & "Options saved to config.ini.")
	LogWrite(1, "Options saved.")
EndFunc
