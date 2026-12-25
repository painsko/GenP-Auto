#include-once
; GenP-Auto engine module: UI CLI modes, popup action CLI and status JSON.
; Moved 1:1 from the former monolith; behavior unchanged.

Func _UiJsonEscape($sText)
	Local $s = String($sText)
	$s = StringReplace($s, "\", "\\")
	$s = StringReplace($s, '"', '\"')
	$s = StringReplace($s, @CR, "\r")
	$s = StringReplace($s, @LF, "\n")
	$s = StringReplace($s, @TAB, "\t")
	Return $s
EndFunc

Func _UiAppendLog($sText)
	If $g_sUiLogFile = "" Then Return
	If $sText = "" Then Return
	Local $h = FileOpen($g_sUiLogFile, BitOR($FO_APPEND, $FO_UTF8_NOBOM))
	If $h = -1 Then Return
	FileWrite($h, "[" & @HOUR & ":" & @MIN & ":" & @SEC & "] " & $sText & @CRLF)
	FileClose($h)
EndFunc

Func _UiWriteStatus()
	If Not $g_bUiHeadless Or $g_sUiStatusFile = "" Then Return
	Local $sJson = '{"done":' & ($g_bUiLastFinishDone ? "true" : "false") & _
			',"ok":' & ($g_bUiLastFinishOk ? "true" : "false") & _
			',"phase":"' & _UiJsonEscape($g_sUiPhase) & '"' & _
			',"message":"' & _UiJsonEscape($g_sUiMessage) & '"' & _
			',"detail":"' & _UiJsonEscape($g_sUiDetail) & '"}'
	Local $h = FileOpen($g_sUiStatusFile, $FO_OVERWRITE + $FO_BINARY)
	If $h = -1 Then Return
	FileWrite($h, StringToBinary($sJson, 4))
	FileClose($h)
	Local $sKey = $g_sUiPhase & "|" & $g_sUiMessage
	If $sKey <> $g_sUiLogLast Then
		$g_sUiLogLast = $sKey
		_UiAppendLog($g_sUiPhase & ": " & $g_sUiMessage)
	EndIf
EndFunc

Func _CliHelperMode()
	If $CmdLine[0] < 1 Then Return False
	Local $sMode = StringLower($CmdLine[1])
	Return $sMode = "-manifestparse" Or $sMode = "-manifestfetch" Or $sMode = "-migrationfixture" _
			Or $sMode = "-dlplanbytes" Or $sMode = "-dlfindws" Or $sMode = "-updatecheck" _
			Or $sMode = "-ui-scan" Or $sMode = "-ui-patch" Or $sMode = "-ui-install" _
			Or $sMode = "-ui-popup" Or $sMode = "-ui-topaz-status" Or $sMode = "-ui-topaz-patch" _
			Or $sMode = "-ui-topaz-restore" Or $sMode = "-ui-topaz-install" _
			Or $sMode = "-ui-topaz-download-install" Or $sMode = "-ui-topaz-download-model" _
			Or $sMode = "-ui-plugins-list" Or $sMode = "-ui-plugins-download" _
			Or $sMode = "-ui-plugins-install" Or $sMode = "-ui-plugins-patch" _
			Or $sMode = "-ui-plugins-restore"
EndFunc

Func _CliRunHelper()
	Local $sMode = StringLower($CmdLine[1])
	Switch $sMode
		Case "-manifestparse"
			If $CmdLine[0] >= 3 Then Exit(_ManifestParseFile($CmdLine[2], $CmdLine[3]))
		Case "-manifestfetch"
			If $CmdLine[0] >= 2 Then Exit(_ManifestFetchToTsv($CmdLine[2]))
		Case "-migrationfixture"
			If $CmdLine[0] >= 3 Then Exit(_MigrationFixtureCli($CmdLine[2], $CmdLine[3]))
		Case "-dlplanbytes"
			If $CmdLine[0] >= 4 Then Exit(_DlPlanBytesCli($CmdLine[2], $CmdLine[3], $CmdLine[4]))
		Case "-dlfindws"
			If $CmdLine[0] >= 5 Then Exit(_DlFindWorkspaceCli($CmdLine[2], $CmdLine[3], $CmdLine[4], $CmdLine[5]))
		Case "-updatecheck"
			If $CmdLine[0] >= 2 Then
				Local $sUpdateUrl = ""
				If $CmdLine[0] >= 3 Then $sUpdateUrl = $CmdLine[3]
				Exit(_UpdateCheckFetchCli($CmdLine[2], $sUpdateUrl))
			EndIf
		Case "-ui-scan"
			If $CmdLine[0] >= 2 Then Exit(_UiCliScan($CmdLine[2]))
		Case "-ui-patch"
			If $CmdLine[0] >= 2 Then Exit(_UiCliPatch($CmdLine[2]))
		Case "-ui-install"
			If $CmdLine[0] >= 5 Then
				Local $sUiInstallDir = ""
				If $CmdLine[0] >= 6 Then $sUiInstallDir = $CmdLine[6]
				Exit(_UiCliInstall($CmdLine[2], $CmdLine[3], $CmdLine[4], $CmdLine[5], $sUiInstallDir))
			EndIf
		Case "-ui-popup"
			If $CmdLine[0] >= 3 Then
				Local $sPopupArgs = ""
				If $CmdLine[0] >= 4 Then $sPopupArgs = $CmdLine[4]
				Exit(_UiPopupCliRun($CmdLine[2], $CmdLine[3], $sPopupArgs))
			EndIf
		Case "-ui-topaz-status"
			If $CmdLine[0] >= 2 Then Exit(_TopazCliStatus($CmdLine[2]))
		Case "-ui-topaz-patch"
			If $CmdLine[0] >= 3 Then Exit(_TopazCliPatch($CmdLine[2], $CmdLine[3]))
		Case "-ui-topaz-restore"
			If $CmdLine[0] >= 3 Then Exit(_TopazCliRestore($CmdLine[2], $CmdLine[3]))
		Case "-ui-topaz-install"
			If $CmdLine[0] >= 4 Then Exit(_TopazCliInstall($CmdLine[2], $CmdLine[3], $CmdLine[4]))
		Case "-ui-topaz-download-install"
			If $CmdLine[0] >= 4 Then Exit(_TopazCliDownloadInstall($CmdLine[2], $CmdLine[3], $CmdLine[4]))
		Case "-ui-topaz-download-model"
			If $CmdLine[0] >= 4 Then Exit(_TopazCliDownloadModel($CmdLine[2], $CmdLine[3], $CmdLine[4]))
		Case "-ui-plugins-list"
			If $CmdLine[0] >= 2 Then Exit(_PluginsCliStatus($CmdLine[2]))
		Case "-ui-plugins-download"
			If $CmdLine[0] >= 3 Then Exit(_PluginsCliDownload($CmdLine[2], $CmdLine[3]))
		Case "-ui-plugins-install"
			If $CmdLine[0] >= 3 Then
				Local $sPluginsInstaller = ""
				If $CmdLine[0] >= 4 Then $sPluginsInstaller = $CmdLine[4]
				Exit(_PluginsCliInstall($CmdLine[2], $CmdLine[3], $sPluginsInstaller))
			EndIf
		Case "-ui-plugins-patch"
			If $CmdLine[0] >= 3 Then Exit(_PluginsCliPatch($CmdLine[2], $CmdLine[3]))
		Case "-ui-plugins-restore"
			If $CmdLine[0] >= 3 Then Exit(_PluginsCliRestore($CmdLine[2], $CmdLine[3]))
	EndSwitch
	Exit 2
EndFunc

Func _UiWriteFile($sPath, $sText)
	Local $h = FileOpen($sPath, $FO_OVERWRITE + $FO_BINARY)
	If $h = -1 Then Return False
	FileWrite($h, StringToBinary($sText, 4))
	FileClose($h)
	Return True
EndFunc

Func _UiTallyStatus(ByRef $aCounts, $sStatus)
	; 0 total, 1 patched, 2 needed, 3 unknown, 4 unverified,
	; 5 skipped, 6 not_required, 7 unsupported, 8 other
	$aCounts[0] += 1
	Switch $sStatus
		Case "Patched"
			$aCounts[1] += 1
		Case "Unpatched", "Modified"
			$aCounts[2] += 1
		Case "Unknown"
			$aCounts[3] += 1
		Case "Unverified"
			$aCounts[4] += 1
		Case "Skipped"
			$aCounts[5] += 1
		Case "Not required"
			$aCounts[6] += 1
		Case "Unsupported"
			$aCounts[7] += 1
		Case Else
			$aCounts[8] += 1
	EndSwitch
EndFunc

Func _UiCountFiles($aFiles)
	Local $aCounts[9] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
	For $i = 0 To UBound($aFiles) - 1
		_UiTallyStatus($aCounts, $aFiles[$i][2])
	Next
	Return $aCounts
EndFunc

Func _UiBuildResultJson($sKind, $aFiles, $aRoots, $aCounts, $iChanged, $bOk, $sMessage)
	Local $s = '{"kind":"' & _UiJsonEscape($sKind) & '","done":true,"ok":' & ($bOk ? "true" : "false") & _
			',"phase":"DONE","message":"' & _UiJsonEscape($sMessage) & '","changed":' & $iChanged & ',"roots":['
	For $i = 0 To UBound($aRoots) - 1
		If $i > 0 Then $s &= ","
		$s &= '"' & _UiJsonEscape($aRoots[$i]) & '"'
	Next
	$s &= '],"files":['
	For $i = 0 To UBound($aFiles) - 1
		If $i > 0 Then $s &= ","
		$s &= '{"path":"' & _UiJsonEscape($aFiles[$i][0]) & '","app":"' & _UiJsonEscape($aFiles[$i][1]) & _
				'","status":"' & _UiJsonEscape($aFiles[$i][2]) & '"}'
	Next
	$s &= '],"counts":{"total":' & $aCounts[0] & ',"patched":' & $aCounts[1] & ',"needed":' & $aCounts[2] & _
			',"unknown":' & $aCounts[3] & ',"unverified":' & $aCounts[4] & ',"skipped":' & $aCounts[5] & _
			',"not_required":' & $aCounts[6] & ',"unsupported":' & $aCounts[7] & ',"other":' & $aCounts[8] & '}}'
	Return $s
EndFunc

; Shared headless scan/patch used by the Ui bridge and by the headless
; install flow. It uses exactly the same pattern engine as the UI patch action.
Func _UiScanAndPatch($sNewRoot, $bDoPatch, $sOutFile = "", $aFilterApps = 0)
	$g_bIsPatching = True
	$g_sUiPhase = "SCAN"
	$g_sUiMessage = "Scanning all installed Adobe apps..."
	$g_sUiDetail = "Looking for patchable Adobe files..."
	_UiWriteStatus()
	Local $aRoots = _DlAutoPatchScanRoots($sNewRoot)
	$fInterrupt = 0
	$g_bFirstFileLogGap = True
	$FilesToPatch = $FilesToPatchNull
	$FilesToRestore = $FilesToPatchNull
	ReDim $g_aAllFiles[0][6]
	$g_bSearchCompleted = False
	$g_mCheckedState.RemoveAll()
	_ResetScanCounters()
	For $iRoot = 0 To UBound($aRoots) - 1
		RecursiveFileSearch($aRoots[$iRoot], 0, 1)
	Next
	Local $aFiles[0][3]
	For $i = 0 To UBound($g_aAllFiles) - 1
		Local $sPath = $g_aAllFiles[$i][0]
		Local $sApp = _GetAppGroupName($sPath)
		If Not _UiAppFilterMatch($sApp, $aFilterApps) Then ContinueLoop
		Local $sStatus = _ResolvePatchStatus($sPath)
		Local $iRow = UBound($aFiles)
		ReDim $aFiles[$iRow + 1][3]
		$aFiles[$iRow][0] = $sPath
		$aFiles[$iRow][1] = $sApp
		$aFiles[$iRow][2] = $sStatus
	Next
	Local $aCounts = _UiCountFiles($aFiles)
	Local $iPatchedThisRun = 0
	If $bDoPatch And ($aCounts[2] + $aCounts[3]) > 0 Then
		$g_sUiPhase = "PATCH"
		$g_sUiMessage = "Patching " & ($aCounts[2] + $aCounts[3]) & " file(s)..."
		$g_sUiDetail = "Applying verified patches..."
		_UiWriteStatus()
		Local $bStartedCrypto = False
		If $bEnableMD5 = 1 And Not $g_bCryptActive Then
			_Crypt_Startup()
			$g_bCryptActive = True
			$bStartedCrypto = True
		EndIf
		Local $bMarkersTouched = False
		For $i = 0 To UBound($aFiles) - 1
			If Not _PatchStatusNeedsAttempt($aFiles[$i][2]) Then ContinueLoop
			Local $sPath = $aFiles[$i][0]
			Local $sBlock = _StartupPatchBlockReason($sPath)
			If $sBlock <> "" Then
				$g_sUiDetail = $sBlock
				_UiAppendLog("SKIPPED: " & $sPath & " - " & $sBlock)
				_UiWriteStatus()
				ContinueLoop
			EndIf
			$g_sUiDetail = "Patching " & _MigrateBaseName($sPath) & " (" & ($i + 1) & "/" & UBound($aFiles) & ")"
			_UiAppendLog("PATCHING: " & $sPath)
			_UiWriteStatus()
			$g_sPatchAttemptOutcome = ""
			If FileGetSize($sPath) > 200 * 1024 * 1024 Then
				Local $iLargeResult = _PatchLargeFileWithPatterns($sPath)
				If $iLargeResult > 0 Then
					$g_sPatchAttemptOutcome = "patched"
				ElseIf $iLargeResult = 0 Then
					$g_sPatchAttemptOutcome = "no-pattern"
				Else
					$g_sPatchAttemptOutcome = "error"
				EndIf
			Else
				MyGlobalPatternSearch($sPath)
				MyGlobalPatternPatch($sPath, $aOutHexGlobalArray)
			EndIf
			If $g_sPatchAttemptOutcome = "patched" Then
				_PatchMarkerClear($sPath)
				$bMarkersTouched = True
			ElseIf $g_sPatchAttemptOutcome = "no-pattern" Then
				Local $sMD5 = _PatchStatusMD5($sPath)
				If $sMD5 <> "" Then
					_PatchMarkerSet($sPath, $sMD5)
					$bMarkersTouched = True
				EndIf
			EndIf
		Next
		_FlushStateQueue()
		If $bMarkersTouched And FileExists($patchStatesINI) Then
			If Not _PatchMarkersSave() Then
				_UiAppendLog("WARN: Could not save the unverified-file list; these files will be checked again next time.")
			EndIf
		EndIf
		If $bClearLicCaches = 1 Then _ClearLicenseCachesLight()
		If $bStartedCrypto And $g_bCryptActive Then
			_Crypt_Shutdown()
			$g_bCryptActive = False
		EndIf
		; Re-check every file after the patch run.
		For $i = 0 To UBound($aFiles) - 1
			Local $sStatus2 = _ResolvePatchStatus($aFiles[$i][0])
			If $aFiles[$i][2] <> "Patched" And $sStatus2 = "Patched" Then $iPatchedThisRun += 1
			$aFiles[$i][2] = $sStatus2
		Next
		$aCounts = _UiCountFiles($aFiles)
	EndIf
	$g_bIsPatching = False
	Local $iPending = $aCounts[2] + $aCounts[3]
	Local $iNoVerifiedPatch = $aCounts[4] + $aCounts[5] + $aCounts[7]
	Local $bOk = ($iPending = 0)
	Local $sMessage
	If $aCounts[0] = 0 Then
		$sMessage = "No patchable Adobe files were found."
	ElseIf $bDoPatch And $iPatchedThisRun > 0 Then
		If $aCounts[2] > 0 Then
			$sMessage = "Patched " & $iPatchedThisRun & " file(s), but " & $aCounts[2] & " file(s) still need patching."
		ElseIf $aCounts[3] > 0 Then
			$sMessage = "Patched " & $iPatchedThisRun & " file(s); " & $aCounts[3] & " file(s) still need verification."
		ElseIf $iNoVerifiedPatch > 0 Then
			$sMessage = "Patched " & $iPatchedThisRun & " file(s); " & $iNoVerifiedPatch & " file(s) have no verified patch for this build."
		Else
			$sMessage = "Done. " & $iPatchedThisRun & " file(s) patched; no further verified patches are needed."
		EndIf
	ElseIf $bDoPatch And $aCounts[2] > 0 Then
		$sMessage = "Patch finished; no files were changed and " & $aCounts[2] & " file(s) still need patching."
	ElseIf $bDoPatch And $aCounts[3] > 0 Then
		$sMessage = "Patch finished; no files were changed and " & $aCounts[3] & " file(s) could not be verified."
	ElseIf $bDoPatch And $iNoVerifiedPatch > 0 Then
		$sMessage = "No files were changed; " & $iNoVerifiedPatch & " file(s) have no verified patch for this build."
	ElseIf $bDoPatch Then
		$sMessage = "Patch finished; no files were changed."
	ElseIf $aCounts[2] > 0 Then
		$sMessage = $aCounts[2] & " file(s) need patching."
	ElseIf $aCounts[3] > 0 Then
		$sMessage = $aCounts[3] & " file(s) are not verified yet."
	ElseIf $aCounts[1] > 0 And $iNoVerifiedPatch > 0 Then
		$sMessage = "Done. " & $aCounts[1] & " file(s) are patched; " & $iNoVerifiedPatch & " file(s) have no verified patch for this build."
	ElseIf $aCounts[1] > 0 Then
		$sMessage = "Done. All " & $aCounts[1] & " found file(s) are already patched."
	ElseIf $iNoVerifiedPatch > 0 Then
		$sMessage = "No verified patch is available for this build; " & $iNoVerifiedPatch & " file(s) were left unchanged."
	Else
		$sMessage = "No verified patches are needed for the found files."
	EndIf
	$g_sUiPatchSummary = $sMessage
	$g_bUiPatchOk = $bOk
	$g_sUiPhase = "DONE"
	$g_sUiMessage = $sMessage
	$g_sUiDetail = $sMessage
	_UiAppendLog("RESULT: " & $sMessage)
	For $i = 0 To UBound($aFiles) - 1
		Local $sFinalStatus = $aFiles[$i][2]
		_UiAppendLog("[" & $sFinalStatus & "] " & $aFiles[$i][0])
		If $sFinalStatus = "Skipped" Or $sFinalStatus = "Unsupported" Then
			Local $sFinalBlock = _StartupPatchBlockReason($aFiles[$i][0])
			If $sFinalBlock <> "" Then _UiAppendLog("SKIPPED: " & $aFiles[$i][0] & " - " & $sFinalBlock)
		ElseIf $sFinalStatus = "Unverified" Then
			_UiAppendLog("SKIPPED: " & $aFiles[$i][0] & " - No verified patch for this build.")
		EndIf
	Next
	If $sOutFile <> "" Then
		_UiWriteFile($sOutFile, _UiBuildResultJson($bDoPatch ? "patch" : "scan", $aFiles, $aRoots, $aCounts, $iPatchedThisRun, $bOk, $sMessage))
	Else
		_UiWriteStatus()
	EndIf
	Return $bOk
EndFunc

Func _UiAppFilterMatch($sApp, $aFilterApps)
	If Not IsArray($aFilterApps) Then Return True
	If UBound($aFilterApps) = 0 Then Return True
	For $i = 0 To UBound($aFilterApps) - 1
		If $sApp = $aFilterApps[$i] Then Return True
	Next
	Return False
EndFunc

Func _UiStartLog($sOutFile, $sKind)
	$g_sUiLogFile = $sOutFile & ".log"
	$g_sUiLogLast = ""
	FileDelete($g_sUiLogFile)
	FileDelete(_DlDetailLogPath())
	_UiAppendLog("=== " & $sKind & " ===")
EndFunc

Func _UiCliScan($sOutFile)
	$g_bUiHeadless = True
	$g_sUiStatusFile = $sOutFile
	$g_bUiLastFinishDone = False
	$g_bUiLastFinishOk = False
	_UiStartLog($sOutFile, "scan")
	Local $bOk = _UiScanAndPatch("", False, $sOutFile)
	If $bOk Then Return 0
	Return 2
EndFunc

Func _UiCliPatch($sOutFile)
	$g_bUiHeadless = True
	$g_sUiStatusFile = $sOutFile
	$g_bUiLastFinishDone = False
	$g_bUiLastFinishOk = False
	_UiStartLog($sOutFile, "patch")
	Local $aFilterApps[0]
	If $CmdLine[0] >= 3 Then
		ReDim $aFilterApps[$CmdLine[0] - 2]
		For $i = 3 To $CmdLine[0]
			$aFilterApps[$i - 3] = $CmdLine[$i]
		Next
	EndIf
	Local $bOk = _UiScanAndPatch("", True, $sOutFile, $aFilterApps)
	If $bOk Then Return 0
	Return 2
EndFunc

Func _UiCliInstall($sSap, $sVersion, $sLang, $sOutFile, $sInstallDir = "")
	$g_bUiHeadless = True
	$g_sUiStatusFile = $sOutFile
	$g_bUiLastFinishDone = False
	$g_bUiLastFinishOk = False
	_UiStartLog($sOutFile, "install")
	$g_sUiInstallSap = StringUpper(StringStripWS($sSap, 3))
	$g_sUiInstallVersion = StringStripWS($sVersion, 3)
	$g_sUiInstallLang = StringStripWS($sLang, 3)
	$g_sUiInstallDir = StringStripWS(String($sInstallDir), 3)
	$g_sUiPhase = "PREPARE"
	$g_sUiMessage = "Preparing installation..."
	$g_sUiDetail = "Preparing installation..."
	_UiWriteStatus()
	_DlStartFlow(True)
	If Not $g_bUiLastFinishDone Then
		$g_bUiLastFinishDone = True
		$g_bUiLastFinishOk = False
		$g_sUiPhase = "STOPPED"
		$g_sUiMessage = "The installation flow ended unexpectedly. See the log for details."
		$g_sUiDetail = $g_sUiMessage
		_UiWriteStatus()
	EndIf
	If $g_bUiLastFinishOk Then Return 0
	Return 2
EndFunc

Func _UiPopupActionKnown($sAction)
	Switch $sAction
		Case "hosts-update", "hosts-clean", "hosts-restore", _
				"hosts-edit", "hosts-schedule-setup", "hosts-schedule-remove", "hosts-schedule-run", "hosts-set-url", _
				"wintrust-on", "wintrust-off", _
				"wintrust-reg-on", "wintrust-reg-off", "wintrust-trust-selected", "wintrust-untrust-selected", "wintrust-set-path", _
				"proxy-setup", "proxy-start", "proxy-stop", "proxy-remove", _
				"proxy-set-targeting", _
				"firewall-create", "firewall-enable", "firewall-disable", "firewall-remove", _
				"firewall-open", _
				"ags-remove", "ags-dummy", "ags-restore"
			Return True
	EndSwitch
	Return False
EndFunc

Func _UiPopupActionNeedsAdmin($sAction)
	Return $sAction <> "status" And $sAction <> "catalog"
EndFunc

Func _UiPopupWriteResult($sOutFile, $sAction, $bOk, $sMessage, $sDetail, $sStatusJson = "", $sCatalogJson = "")
	Local $sJson = '{"done":true,"ok":' & ($bOk ? "true" : "false") & _
			',"action":"' & _UiJsonEscape($sAction) & '"' & _
			',"message":"' & _UiJsonEscape($sMessage) & '"' & _
			',"detail":"' & _UiJsonEscape($sDetail) & '"'
	If $sStatusJson <> "" Then $sJson &= ',"status":' & $sStatusJson
	If $sCatalogJson <> "" Then $sJson &= ',"catalog":' & $sCatalogJson
	$sJson &= '}'
	Local $h = FileOpen($sOutFile, $FO_OVERWRITE + $FO_BINARY)
	If $h = -1 Then Return False
	FileWrite($h, StringToBinary($sJson, 4))
	FileClose($h)
	Return True
EndFunc

Func _UiReadArgLines($sArgsFile)
	Local $aLines[0]
	If $sArgsFile = "" Or Not FileExists($sArgsFile) Then Return $aLines
	Local $sText = FileRead($sArgsFile)
	If @error Then Return $aLines
	Local $aRaw = StringSplit(StringReplace($sText, @CR, ""), @LF, 2)
	For $i = 0 To UBound($aRaw) - 1
		Local $sLine = StringStripWS($aRaw[$i], 3)
		If $sLine <> "" Then _ArrayAdd($aLines, $sLine)
	Next
	Return $aLines
EndFunc

Func _UiArgAt($aArgs, $iIndex, $sDefault = "")
	If Not IsArray($aArgs) Then Return $sDefault
	If $iIndex < 0 Or $iIndex >= UBound($aArgs) Then Return $sDefault
	Return $aArgs[$iIndex]
EndFunc

Func _UiJsonStringArray($aItems)
	If Not IsArray($aItems) Then Return "[]"
	Local $sJson = "[", $bFirst = True
	For $v In $aItems
		Local $sValue = StringStripWS(String($v), 3)
		If $sValue = "" Then ContinueLoop
		If Not $bFirst Then $sJson &= ","
		$sJson &= '"' & _UiJsonEscape($sValue) & '"'
		$bFirst = False
	Next
	Return $sJson & "]"
EndFunc

Func _UiJsonBool($bValue)
	If $bValue Then Return "true"
	Return "false"
EndFunc

Func _UiHostsPath()
	Return @WindowsDir & "\System32\drivers\etc\hosts"
EndFunc

Func _UiHostsBlockCount()
	Local $sPath = _UiHostsPath()
	If Not FileExists($sPath) Then Return 0
	Local $sText = FileRead($sPath)
	If @error Then Return 0
	Local $sStart = "# START - Adobe Blocklist"
	Local $sEnd = "# END - Adobe Blocklist"
	Local $iStart = StringInStr($sText, $sStart)
	Local $iEnd = StringInStr($sText, $sEnd)
	If $iStart = 0 Or $iEnd = 0 Or $iEnd <= $iStart Then Return 0
	Local $sBlock = StringMid($sText, $iStart + StringLen($sStart), $iEnd - $iStart - StringLen($sStart))
	Local $aLines = StringSplit(StringReplace($sBlock, @CR, ""), @LF, 2)
	Local $iCount = 0
	For $sLine In $aLines
		$sLine = StringStripWS($sLine, 3)
		If $sLine = "" Or StringLeft($sLine, 1) = "#" Then ContinueLoop
		$iCount += 1
	Next
	Return $iCount
EndFunc

Func _UiWinTrustEnabled()
	Local $iIFEO = RegRead($g_sWT_IFEO, "DevOverrideEnable")
	Local $bIFEO = Not @error
	Local $iSxS = RegRead($g_sWT_SxS, "DevOverrideEnable")
	Local $bSxS = Not @error
	Local $iWT64 = RegRead($g_sWT_WT64, "EnableCertPaddingCheck")
	Local $bWT64 = Not @error
	Local $iWT32 = RegRead($g_sWT_WT32, "EnableCertPaddingCheck")
	Local $bWT32 = Not @error
	Return ($bIFEO And $bSxS And $bWT64 And $bWT32 _
			And $iIFEO = 1 And $iSxS = 1 And $iWT64 = 0 And $iWT32 = 0)
EndFunc

Func _UiDevOverrideKeyState()
	Local $aState[4] = [False, False, False, False]
	Local $v = RegRead($g_sWT_IFEO, "DevOverrideEnable")
	If Not @error And $v = 1 Then $aState[0] = True
	$v = RegRead($g_sWT_SxS, "DevOverrideEnable")
	If Not @error And $v = 1 Then $aState[1] = True
	$v = RegRead($g_sWT_WT64, "EnableCertPaddingCheck")
	If Not @error And $v = 0 Then $aState[2] = True
	$v = RegRead($g_sWT_WT32, "EnableCertPaddingCheck")
	If Not @error And $v = 0 Then $aState[3] = True
	Return $aState
EndFunc

Func _UiAgsStatus()
	Local $iServices = 0
	Local $aServices = ["AGMService", "AGSService"]
	For $sService In $aServices
		If RunWait("sc query " & $sService, "", @SW_HIDE) = 0 Then $iServices += 1
	Next
	Local $sFolder = EnvGet("ProgramFiles(x86)") & "\Common Files\Adobe\AdobeGCClient"
	Local $sNotepad = @WindowsDir & "\System32\notepad.exe"
	Local $iNotepadSize = 0
	If FileExists($sNotepad) Then $iNotepadSize = FileGetSize($sNotepad)
	Local $iFiles = 0
	Local $bDummy = False
	Local $aAgsFiles = ["AdobeGCClient.exe", "AGMService.exe", "AGSService.exe"]
	For $sFile In $aAgsFiles
		Local $sPath = $sFolder & "\" & $sFile
		If FileExists($sPath) Then
			$iFiles += 1
			If $iNotepadSize > 0 And FileGetSize($sPath) = $iNotepadSize Then $bDummy = True
		EndIf
		If FileExists($sPath & ".bak") Then $bDummy = True
	Next
	Local $aResult[4]
	$aResult[0] = $iServices
	$aResult[1] = $iFiles
	$aResult[2] = $bDummy
	$aResult[3] = ($iServices > 0 Or $iFiles > 0)
	Return $aResult
EndFunc

Func _UiFirewallRuleCounts()
	Local $aResult[2] = [-1, -1]
	Local $sCmd = 'powershell.exe -NoProfile -Command "$r = @(Get-NetFirewallRule -Direction Outbound -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like ''Adobe-Block*'' }); Write-Output (''RULES='' + $r.Count); Write-Output (''ENABLED='' + @($r | Where-Object { $_.Enabled -eq ''True'' }).Count)"'
	Local $iPID = Run($sCmd, "", @SW_HIDE, $STDOUT_CHILD + $STDERR_CHILD)
	If $iPID = 0 Then Return $aResult
	Local $iWait = ProcessWaitClose($iPID, 10000)
	If $iWait = 0 Then ProcessClose($iPID)
	Local $sOut = StdoutRead($iPID)
	Local $aRules = StringRegExp($sOut, "RULES=(\d+)", 1)
	If IsArray($aRules) Then $aResult[0] = Number($aRules[0])
	Local $aEnabled = StringRegExp($sOut, "ENABLED=(\d+)", 1)
	If IsArray($aEnabled) Then $aResult[1] = Number($aEnabled[0])
	Return $aResult
EndFunc

Func _UiPopupStatusJson()
	Local $iHostsCount = _UiHostsBlockCount()
	Local $iSchedule = _GetHostsAutoUpdateMethod()
	Local $sSchedule = "none"
	If $iSchedule = $g_iHAU_METHOD_BASIC Then
		$sSchedule = "basic"
	ElseIf $iSchedule = $g_iHAU_METHOD_ADVANCED Then
		$sSchedule = "advanced"
	EndIf
	Local $sHosts = '{"active":' & _UiJsonBool($iHostsCount > 0) & _
			',"entries":' & $iHostsCount & _
			',"backup":' & _UiJsonBool(FileExists(_UiHostsPath() & ".bak")) & _
			',"schedule":"' & $sSchedule & '"' & _
			',"listUrl":"' & _UiJsonEscape($sCurrentDomainListURL) & '"}'
	Local $bWtEnabled = _UiWinTrustEnabled()
	Local $aUntrusted = FindUntrustedEXEs()
	Local $aTrusted = FindTrustEXEs()
	Local $iUntrusted = IsArray($aUntrusted) ? UBound($aUntrusted) : 0
	Local $iTrusted = IsArray($aTrusted) ? UBound($aTrusted) : 0
	Local $aDevKeys = _UiDevOverrideKeyState()
	Local $sDev = '{"ifeo":' & _UiJsonBool($aDevKeys[0]) & _
			',"sxs":' & _UiJsonBool($aDevKeys[1]) & _
			',"wt64":' & _UiJsonBool($aDevKeys[2]) & _
			',"wt32":' & _UiJsonBool($aDevKeys[3]) & '}'
	Local $sWintrust = '{"enabled":' & _UiJsonBool($bWtEnabled) & _
			',"trusted":' & $iTrusted & ',"untrusted":' & $iUntrusted & _
			',"path":"' & _UiJsonEscape($g_sWinTrustPath) & '"' & _
			',"dev":' & $sDev & '}'
	Local $bInstalled = _IsMitmproxyInstalled()
	Local $bRunning = _IsMitmproxyRunning()
	Local $bWindowsProxy = _IsWindowsProxyOn()
	Local $bCertTrusted = _IsMitmproxyCertTrusted()
	Local $sProxyMode = IniRead($sINIPath, "Options", "ProxyMode", "Global")
	Local $sProxyApps = IniRead($sINIPath, "Options", "ProxyApps", "Global")
	Local $sProxy = '{"installed":' & _UiJsonBool($bInstalled) & _
			',"running":' & _UiJsonBool($bRunning) & _
			',"windowsProxy":' & _UiJsonBool($bWindowsProxy) & _
			',"certTrusted":' & _UiJsonBool($bCertTrusted) & _
			',"mode":"' & _UiJsonEscape($sProxyMode) & '"' & _
			',"apps":"' & _UiJsonEscape($sProxyApps) & '"}'
	Local $aFirewall = _UiFirewallRuleCounts()
	Local $sFirewall = '{"rules":' & $aFirewall[0] & ',"enabled":' & $aFirewall[1] & '}'
	Local $aAgs = _UiAgsStatus()
	Local $sAgs = '{"services":' & $aAgs[0] & ',"files":' & $aAgs[1] & _
			',"dummy":' & _UiJsonBool($aAgs[2]) & _
			',"present":' & _UiJsonBool($aAgs[3]) & '}'
	Return '{"hosts":' & $sHosts & ',"wintrust":' & $sWintrust & _
			',"proxy":' & $sProxy & ',"firewall":' & $sFirewall & _
			',"ags":' & $sAgs & '}'
EndFunc

Func _UiProxyAvailableAppNames()
	Local $aNames[0]
	Local $aApps = _DiscoverAdobeApps()
	If UBound($aApps) = 0 Then $aApps = _ProxyScanPathApps()
	For $i = 0 To UBound($aApps) - 1
		Local $sName = StringStripWS(String($aApps[$i][0]), 3)
		If $sName <> "" Then _ArrayAdd($aNames, $sName)
	Next
	Return $aNames
EndFunc

Func _UiPopupCatalogJson()
	Local $aUntrusted = FindUntrustedEXEs()
	Local $aTrusted = FindTrustEXEs()
	Local $aFirewallApps = FindApps()
	Local $aProxyApps = _UiProxyAvailableAppNames()
	Local $sWintrust = '{"path":"' & _UiJsonEscape($g_sWinTrustPath) & '"' & _
			',"untrustedApps":' & _UiJsonStringArray($aUntrusted) & _
			',"trustedApps":' & _UiJsonStringArray($aTrusted) & '}'
	Local $sFirewall = '{"apps":' & _UiJsonStringArray($aFirewallApps) & '}'
	Local $sProxy = '{"availableApps":' & _UiJsonStringArray($aProxyApps) & '}'
	Return '{"wintrust":' & $sWintrust & ',"firewall":' & $sFirewall & ',"proxy":' & $sProxy & '}'
EndFunc

Func _UiPopupLogTail()
	If $g_sUiLogFile = "" Or Not FileExists($g_sUiLogFile) Then Return ""
	Local $sText = FileRead($g_sUiLogFile)
	If @error Then Return ""
	If StringLen($sText) > 3000 Then $sText = StringRight($sText, 3000)
	Return $sText
EndFunc

Func _UiProxySetupError($iErr)
	Switch $iErr
		Case 1
			Return "Administrator rights required to set up mitmproxy."
		Case 2
			Return "Could not deploy mitmdump.exe."
		Case 3
			Return "Could not deploy the rewrite script."
		Case 4
			Return "mitmdump did not generate its certificate in time."
		Case 5
			Return "The mitmproxy certificate could not be trusted."
		Case Else
			Return "mitmproxy setup failed."
	EndSwitch
EndFunc

Func _UiProxyStartError($iErr)
	Switch $iErr
		Case 1
			Return "mitmproxy is not installed. Set it up first."
		Case 2, 3
			Return "mitmdump did not start cleanly."
		Case 4
			Return "No free proxy port (8080-8089) is available."
		Case Else
			Return "The proxy could not be started."
	EndSwitch
EndFunc

Func _UiPopupCliRun($sAction, $sOutFile, $sArgsFile = "")
	Local $sAct = StringLower(StringStripWS($sAction, 3))
	$g_bUiHeadless = True
	$g_sUiLogFile = $sOutFile & ".log"
	$g_sUiLogLast = ""
	$g_sUiStatusFile = ""
	FileDelete($g_sUiLogFile)
	If $sAct = "status" Then
		_UiPopupWriteResult($sOutFile, $sAct, True, "Status loaded.", "", _UiPopupStatusJson())
		Return 0
	EndIf
	If $sAct = "catalog" Then
		_UiPopupWriteResult($sOutFile, $sAct, True, "Catalog loaded.", "", "", _UiPopupCatalogJson())
		Return 0
	EndIf
	If Not _UiPopupActionKnown($sAct) Then
		_UiPopupWriteResult($sOutFile, $sAct, False, "Unknown pop-up action.", "", "")
		Return 2
	EndIf
	If _UiPopupActionNeedsAdmin($sAct) And Not IsAdmin() Then
		_UiPopupWriteResult($sOutFile, $sAct, False, _
				"Administrator rights required. Restart GenP-Auto as administrator or approve the elevation prompt.", "", "")
		Return 2
	EndIf

	Local $aArgs = _UiReadArgLines($sArgsFile)
	If $sAct = "firewall-create" And $sArgsFile <> "" Then
		If UBound($aArgs) = 0 Then
			_UiPopupWriteResult($sOutFile, $sAct, False, "Select at least one app to block.", "", "")
			Return 2
		EndIf
		$g_aUiFirewallSelection = $aArgs
	EndIf
	If ($sAct = "wintrust-trust-selected" Or $sAct = "wintrust-untrust-selected") Then
		If UBound($aArgs) = 0 Then
			_UiPopupWriteResult($sOutFile, $sAct, False, "Select at least one app first.", "", "")
			Return 2
		EndIf
		$g_aUiTrustSelection = $aArgs
	EndIf

	MainGui()

	Local $bOk = False, $sMessage = "", $sDetail = ""
	Switch $sAct
		Case "hosts-update"
			UpdateHostsFile()
			Local $iHostsAfter = _UiHostsBlockCount()
			$bOk = ($iHostsAfter > 0)
			_StartAeGenuineGuard()
			$sMessage = $bOk ? "Hosts blocklist updated (" & $iHostsAfter & " entries)." : "The hosts file was not updated. Check the network connection."
		Case "hosts-clean"
			Local $iHostsBeforeClean = _UiHostsBlockCount()
			If $iHostsBeforeClean = 0 Then
				$bOk = True
				$sMessage = "The hosts file has no Adobe blocklist."
			Else
				RemoveHostsEntries()
				$bOk = (_UiHostsBlockCount() = 0)
				$sMessage = $bOk ? "Adobe blocklist removed from the hosts file." : "Could not remove the Adobe blocklist from the hosts file."
			EndIf
		Case "hosts-restore"
			Local $sHostsBackup = _UiHostsPath() & ".bak"
			If Not FileExists($sHostsBackup) Then
				$sMessage = "No hosts backup was found."
			Else
				RestoreHosts()
				$bOk = Not FileExists($sHostsBackup)
				$sMessage = $bOk ? "Hosts file restored from the backup." : "Could not restore the hosts file from the backup."
			EndIf
		Case "hosts-edit"
			If Not FileExists(_UiHostsPath()) Then
				$sMessage = "The Windows hosts file was not found."
			Else
				EditHosts()
				$bOk = True
				$sMessage = "Hosts file editing finished."
			EndIf
		Case "hosts-schedule-setup"
			Local $sScheduleMethod = StringLower(StringStripWS(_UiArgAt($aArgs, 0, "basic"), 3))
			Local $iScheduleMethod = 0
			If $sScheduleMethod = "basic" Then
				$iScheduleMethod = $g_iHAU_METHOD_BASIC
			ElseIf $sScheduleMethod = "advanced" Then
				$iScheduleMethod = $g_iHAU_METHOD_ADVANCED
			EndIf
			If $iScheduleMethod = 0 Then
				$sMessage = "Unknown hosts schedule method."
			Else
				Local $bScheduleSetup = _SetupHostsAutoUpdate($iScheduleMethod, "00:00")
				Local $iScheduleErr = @error
				$bOk = $bScheduleSetup
				If $bOk Then
					$sMessage = ($iScheduleMethod = $g_iHAU_METHOD_ADVANCED) ? "Hosts schedule installed (every 3 hours)." : "Hosts schedule installed (daily at 00:00)."
					If StringInStr(@ScriptFullPath, "\Users\") Or StringInStr(@ScriptFullPath, "\Desktop\") Or StringInStr(@ScriptFullPath, "\Documents\") Or StringInStr(@ScriptFullPath, "\Downloads\") Then
						$sMessage &= " The engine is in a user folder; if the SYSTEM task cannot reach it, move the engine to a folder such as C:\GenP."
					EndIf
				Else
					Switch $iScheduleErr
						Case 1
							$sMessage = "Administrator rights are required to install the schedule."
						Case 2
							$sMessage = "The schedule was not installed because the engine is in a user-specific folder such as Downloads. Move it first."
						Case 3
							$sMessage = "The scheduled task could not be created."
						Case 4
							$sMessage = "The schedule helper script could not be deployed."
						Case 5
							$sMessage = "The scheduled task was created but is not visible to Task Scheduler."
						Case Else
							$sMessage = "The hosts schedule could not be installed."
					EndSwitch
				EndIf
			EndIf
		Case "hosts-schedule-remove"
			Local $bScheduleRemoved = _RemoveHostsAutoUpdate(True)
			$bOk = $bScheduleRemoved
			$sMessage = $bOk ? "Hosts schedule removed." : "The hosts schedule could not be removed."
		Case "hosts-schedule-run"
			If Not _IsHostsAutoUpdateInstalled() Then
				$sMessage = "No hosts schedule is installed."
			Else
				$bOk = _RunHostsAutoUpdateNow()
				$sMessage = $bOk ? "The scheduled hosts update was started." : "The scheduled hosts update could not be started."
			EndIf
		Case "hosts-set-url"
			Local $sHostsUrl = StringStripWS(_UiArgAt($aArgs, 0, ""), 3)
			If $sHostsUrl = "" Or StringLen($sHostsUrl) > 255 Or Not StringRegExp($sHostsUrl, "(?i)^https?://") Or StringRegExp($sHostsUrl, "\s") Then
				$sMessage = "Enter a valid http:// or https:// list URL (up to 255 characters)."
			Else
				IniWrite($sINIPath, "Options", "CustomDomainListURL", $sHostsUrl)
				$sCurrentDomainListURL = $sHostsUrl
				$bOk = True
				$sMessage = "Hosts list URL saved."
			EndIf
		Case "wintrust-on"
			AddDevOverride()
			TrustEXEs()
			$bOk = _UiWinTrustEnabled()
			Local $aTrustedAfter = FindTrustEXEs()
			Local $aUntrustedAfter = FindUntrustedEXEs()
			Local $iTrustedAfter = IsArray($aTrustedAfter) ? UBound($aTrustedAfter) : 0
			Local $iUntrustedAfter = IsArray($aUntrustedAfter) ? UBound($aUntrustedAfter) : 0
			$sMessage = $bOk ? "WinTrust enabled. Trusted apps: " & $iTrustedAfter & "; not trusted: " & $iUntrustedAfter & "." : "WinTrust could not be enabled."
		Case "wintrust-off"
			UntrustEXEs()
			RemoveDevOverride()
			$bOk = Not _UiWinTrustEnabled()
			$sMessage = $bOk ? "WinTrust disabled and trusted app files removed." : "WinTrust could not be disabled completely."
		Case "wintrust-reg-on"
			$bOk = AddDevOverride()
			$sMessage = $bOk ? "WinTrust registry keys enabled. A restart may be required." : "WinTrust registry keys could not be enabled."
		Case "wintrust-reg-off"
			$bOk = RemoveDevOverride()
			$sMessage = $bOk ? "WinTrust registry keys restored. A restart may be required." : "WinTrust registry keys could not be restored."
		Case "wintrust-trust-selected"
			TrustEXEs()
			Local $iTrustOk = 0, $iTrustSkipped = 0, $sTrustSkipReason = ""
			For $sTrustApp In $aArgs
				Local $sTrustDir = StringLeft($sTrustApp, StringInStr($sTrustApp, "\", 0, -1) - 1)
				Local $sTrustName = StringMid($sTrustApp, StringInStr($sTrustApp, "\", 0, -1) + 1)
				If $sTrustDir <> "" And FileExists($sTrustDir & "\" & $sTrustName & ".local\wintrust.dll") Then
					$iTrustOk += 1
				Else
					Local $sTrustReason = _WinTrustSkipReason($sTrustApp)
					If $sTrustReason <> "" Then
						$iTrustSkipped += 1
						If $sTrustSkipReason = "" Then $sTrustSkipReason = $sTrustReason
					EndIf
				EndIf
			Next
			$bOk = ($iTrustOk = UBound($aArgs))
			$sMessage = "Trusted " & $iTrustOk & " of " & UBound($aArgs) & " selected app(s)."
			If $iTrustSkipped > 0 Then $sMessage &= " Skipped " & $iTrustSkipped & ": " & $sTrustSkipReason
		Case "wintrust-untrust-selected"
			UntrustEXEs()
			Local $iUntrustOk = 0
			For $sUntrustApp In $aArgs
				Local $sUntrustDir = StringLeft($sUntrustApp, StringInStr($sUntrustApp, "\", 0, -1) - 1)
				Local $sUntrustName = StringMid($sUntrustApp, StringInStr($sUntrustApp, "\", 0, -1) + 1)
				If $sUntrustDir <> "" And Not FileExists($sUntrustDir & "\" & $sUntrustName & ".local\wintrust.dll") Then $iUntrustOk += 1
			Next
			$bOk = ($iUntrustOk = UBound($aArgs))
			$sMessage = "Untrusted " & $iUntrustOk & " of " & UBound($aArgs) & " selected app(s)."
		Case "wintrust-set-path"
			Local $sTrustPath = StringStripWS(_UiArgAt($aArgs, 0, ""), 3)
			If $sTrustPath = "" Or Not FileExists($sTrustPath) Or Not StringInStr(FileGetAttrib($sTrustPath), "D") Then
				$sMessage = "The selected WinTrust path is not a valid folder."
			Else
				$g_sWinTrustPath = $sTrustPath
				$g_sCustomWinTrustPath = $sTrustPath
				$bUseCustomWinTrust = 1
				IniWrite($sINIPath, "Custom_WinTrust", "Path", $sTrustPath)
				IniWrite($sINIPath, "Options", "UseCustomWinTrust", "1")
				IniDelete($sINIPath, "Options", "WinTrustPath")
				$bOk = True
				$sMessage = "WinTrust path set to: " & $sTrustPath
			EndIf
		Case "proxy-setup"
			Local $bSetup = _SetupMitmproxy()
			Local $iSetupErr = @error
			$bOk = $bSetup
			$sMessage = $bOk ? "mitmproxy installed and its certificate trusted." : _UiProxySetupError($iSetupErr)
		Case "proxy-start"
			If Not _IsMitmproxyInstalled() Then
				$sMessage = "mitmproxy is not set up yet."
			Else
				Local $bStart = _StartMitmproxy()
				Local $iStartErr = @error
				If $bStart Then _EnableWindowsProxy()
				$bOk = ($bStart And _IsMitmproxyRunning() And _IsWindowsProxyOn())
				$sMessage = $bOk ? "Proxy started and the Windows proxy is enabled." : _UiProxyStartError($iStartErr)
			EndIf
		Case "proxy-stop"
			_DisableWindowsProxy()
			_StopMitmproxy()
			$bOk = (Not _IsMitmproxyRunning()) And (Not _IsWindowsProxyOn())
			$sMessage = $bOk ? "Proxy stopped and the Windows proxy is disabled." : "The proxy could not be stopped completely."
		Case "proxy-remove"
			_RemoveMitmproxy()
			$bOk = Not _IsMitmproxyInstalled()
			$sMessage = $bOk ? "mitmproxy and its certificate were removed." : "mitmproxy could not be removed completely."
		Case "proxy-set-targeting"
			Local $sProxyModeArg = StringStripWS(_UiArgAt($aArgs, 0, "Global"), 3)
			Local $sProxyAppsArg = StringStripWS(_UiArgAt($aArgs, 1, ""), 3)
			Local $bProxyOk = False, $sProxyMsg = ""
			If StringLower($sProxyModeArg) = "global" Then
				IniWrite($sINIPath, "Options", "ProxyMode", "Global")
				IniWrite($sINIPath, "Options", "ProxyApps", "Global")
				$bProxyOk = True
				$sProxyMsg = "Proxy targeting saved: Global (all Adobe traffic)."
			ElseIf StringLower($sProxyModeArg) = "target" Then
				If $sProxyAppsArg = "" Then
					$sProxyMsg = "Select between 1 and 4 apps for targeted proxy mode."
				Else
					Local $aAvailableApps = _UiProxyAvailableAppNames()
					Local $aChosenApps = StringSplit($sProxyAppsArg, ",", 2)
					Local $aValidApps[0]
					Local $sProxyErr = ""
					For $sChosen In $aChosenApps
						Local $sChosenNorm = StringStripWS(String($sChosen), 3)
						If $sChosenNorm = "" Then ContinueLoop
						Local $bFound = False
						For $sAvailable In $aAvailableApps
							If StringLower(StringStripWS(String($sAvailable), 3)) = StringLower($sChosenNorm) Then
								$sChosenNorm = StringStripWS(String($sAvailable), 3)
								$bFound = True
								ExitLoop
							EndIf
						Next
						If Not $bFound Then
							$sProxyErr = "App not found: " & $sChosenNorm
							ExitLoop
						EndIf
						If UBound($aValidApps) >= 4 Then
							$sProxyErr = "Targeted mode allows at most 4 apps."
							ExitLoop
						EndIf
						_ArrayAdd($aValidApps, $sChosenNorm)
					Next
					If $sProxyErr <> "" Then
						$sProxyMsg = $sProxyErr
					ElseIf UBound($aValidApps) = 0 Then
						$sProxyMsg = "Select between 1 and 4 apps for targeted proxy mode."
					Else
						Local $sTargetedList = _ArrayToString($aValidApps, ", ")
						IniWrite($sINIPath, "Options", "ProxyMode", "Target")
						IniWrite($sINIPath, "Options", "ProxyApps", $sTargetedList)
						$bProxyOk = True
						$sProxyMsg = "Proxy targeting saved: " & $sTargetedList & ". Restart the proxy to apply it."
					EndIf
				EndIf
			Else
				$sProxyMsg = "Unknown proxy mode."
			EndIf
			$bOk = $bProxyOk
			$sMessage = $sProxyMsg
		Case "firewall-create"
			CreateFirewallRules()
			Local $aFirewallAfter = _UiFirewallRuleCounts()
			$bOk = ($aFirewallAfter[0] > 0)
			$sMessage = $bOk ? "Adobe block rules are in place (" & $aFirewallAfter[0] & " rules)." : "No firewall rules could be created. Check the engine log."
		Case "firewall-enable"
			EnableAllFWRules()
			Local $aFirewallEnable = _UiFirewallRuleCounts()
			$bOk = ($aFirewallEnable[0] > 0 And $aFirewallEnable[1] = $aFirewallEnable[0])
			If $aFirewallEnable[0] <= 0 Then
				$sMessage = "No Adobe block rules were found."
			ElseIf $bOk Then
				$sMessage = "All " & $aFirewallEnable[0] & " Adobe block rules are enabled."
			Else
				$sMessage = "Enabled " & $aFirewallEnable[1] & " of " & $aFirewallEnable[0] & " Adobe block rules."
			EndIf
		Case "firewall-disable"
			DisableAllFWRules()
			Local $aFirewallDisable = _UiFirewallRuleCounts()
			$bOk = ($aFirewallDisable[0] > 0 And $aFirewallDisable[1] = 0)
			If $aFirewallDisable[0] <= 0 Then
				$sMessage = "No Adobe block rules were found."
			ElseIf $bOk Then
				$sMessage = "All " & $aFirewallDisable[0] & " Adobe block rules are disabled."
			Else
				$sMessage = $aFirewallDisable[1] & " of " & $aFirewallDisable[0] & " Adobe block rules are still enabled."
			EndIf
		Case "firewall-remove"
			RemoveFirewallRules()
			Local $aFirewallRemove = _UiFirewallRuleCounts()
			$bOk = ($aFirewallRemove[0] = 0)
			$sMessage = $bOk ? "All Adobe block rules were removed." : $aFirewallRemove[0] & " Adobe block rules are still present."
		Case "firewall-open"
			OpenWF()
			$bOk = True
			$sMessage = "Windows Firewall opened."
		Case "ags-remove"
			Local $aAgsBefore = _UiAgsStatus()
			RemoveAGS()
			Local $aAgsAfter = _UiAgsStatus()
			$bOk = (Not $aAgsAfter[0] And Not $aAgsAfter[1])
			If $bOk And ($aAgsBefore[0] + $aAgsBefore[1]) = 0 Then
				$sMessage = "No Adobe Genuine Service components were found."
			ElseIf $bOk Then
				$sMessage = "Adobe Genuine Service components removed."
			Else
				$sMessage = "Removed part of the Adobe Genuine Service; some components remain."
			EndIf
		Case "ags-dummy"
			InstallAGSDummy()
			Local $aAgsDummy = _UiAgsStatus()
			$bOk = $aAgsDummy[2]
			$sMessage = $bOk ? "AGS dummy mode installed. Some Adobe apps may need a restart." : "AGS dummy mode could not be installed."
		Case "ags-restore"
			Local $aAgsRestoreBefore = _UiAgsStatus()
			If Not $aAgsRestoreBefore[2] Then
				$sMessage = "AGS dummy mode is not active."
			Else
				RestoreAGSDummy()
				Local $aAgsRestoreAfter = _UiAgsStatus()
				$bOk = (Not $aAgsRestoreAfter[2])
				$sMessage = $bOk ? "AGS files restored." : "AGS files could not be restored completely."
			EndIf
	EndSwitch
	If Not $bOk Then $sDetail = _UiPopupLogTail()
	_UiPopupWriteResult($sOutFile, $sAct, $bOk, $sMessage, $sDetail, "")
	Return $bOk ? 0 : 2
EndFunc
