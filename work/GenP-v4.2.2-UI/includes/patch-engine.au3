#include-once
; GenP-Auto engine module: scan/patch algorithms, UXP handling and runtime unpacking.
; Moved 1:1 from the former monolith; behavior unchanged.

Func RecursiveFileSearch($INSTARTDIR, $DEPTH, $FileCount)
	Local $RecursiveFileSearch_MaxDeep = 8
	If $DEPTH > $RecursiveFileSearch_MaxDeep Then Return


	Local $STARTDIR = $INSTARTDIR & "\"
	$FileSearchedCount += 1

	Local $HSEARCH = FileFindFirstFile($STARTDIR & "*.*")
	If @error Then Return

	Local $NEXT, $IPATH, $isDir

	While $fInterrupt = 0
		$NEXT = FileFindNextFile($HSEARCH)
		$FileSearchedCount += 1

		If @error Then ExitLoop
		$isDir = StringInStr(FileGetAttrib($STARTDIR & $NEXT), "D")

		If $isDir Then
			If StringInStr($NEXT, "(Prerelease)") Then ContinueLoop
			If StringRegExp($NEXT, "(?i)^com\.adobe\.ccx\.start-.*\.orig(?:\.[0-9]+)*$") Then ContinueLoop
			If StringLeft($NEXT, 16) = ".genp-ccx-stage-" Then ContinueLoop
			Local $targetDepth
			$targetDepth = RecursiveFileSearch($STARTDIR & $NEXT, $DEPTH + 1, $FileCount)
		Else
			$IPATH = $STARTDIR & $NEXT
			Local $FileNameCropped, $PathToCheck
			If (IsArray($TargetFileList)) Then
				For $FileTarget In $TargetFileList
					$PathToCheck = ""
					If StringInStr($FileTarget, "|") Then
						Local $aFT = StringSplit($FileTarget, "|", $STR_ENTIRESPLIT)
						$PathToCheck = $aFT[2]
						$FileTarget = $aFT[1]
					ElseIf StringInStr($FileTarget, "$") Then
						Local $aFT = StringSplit($FileTarget, "$", $STR_ENTIRESPLIT)
						$PathToCheck = $aFT[2]
						$FileTarget = $aFT[1]
					EndIf
					Local $sBasenameLC = StringLower(StringRegExpReplace($IPATH, "^.*\\", ""))
					If $sBasenameLC = StringLower($FileTarget) Then
						If Not StringInStr($IPATH, ".bak") And Not StringInStr(StringLower($IPATH), "wintrust") Then
							If (StringInStr($IPATH, "Adobe") Or StringInStr($IPATH, "Acrobat")) Or $bOnlyAFolders = 0 Then
								Local $bPathMatches = True
								If $PathToCheck <> "" Then
									If StringInStr($PathToCheck, "*") Then
										Local $sRegex = StringReplace($PathToCheck, "\", "\\")
										$sRegex = StringReplace($sRegex, ".", "\.")
										$sRegex = StringReplace($sRegex, "*", "[^\\]*")
										$bPathMatches = (StringRegExp($IPATH, "(?i)" & $sRegex) = 1)
									Else
										$bPathMatches = (StringInStr($IPATH, $PathToCheck) > 0)
									EndIf
								EndIf
								If $bPathMatches Then
									_StoreFileInMaster($IPATH)
								EndIf
							ElseIf StringInStr($IPATH, ".bak") Then
								_ArrayAdd($FilesToRestore, $IPATH)
							EndIf
						EndIf
					EndIf
				Next
			EndIf
		EndIf
	WEnd

	If 1 = Random(0, 10, 1) Then
		MemoWrite(@CRLF & "Searching in " & $FileCount & " files" & @TAB & @TAB & "Found : " & UBound($g_aAllFiles) & @CRLF & _
				"---" & @CRLF & _
				"Level: " & $DEPTH & " Time elapsed : " & Round(TimerDiff($timestamp) / 1000, 0) & " second(s)" & @TAB & @TAB & "Excluded because of *.bak: " & UBound($FilesToRestore) & @CRLF & _
				"---" & @CRLF & _
				$INSTARTDIR _
				)
		ProgressWrite($ProgressFileCountScale * $FileSearchedCount)
		_ShowStatusScreen("scanning", $INSTARTDIR)
		_SubProgressWrite(Mod($g_dotCounter * 5, 101))
	EndIf

	FileClose($HSEARCH)
EndFunc

Func _StoreFileInMaster($sPath)
	If StringInStr($sPath, "(Prerelease)") Then Return
	Local $sFileName = StringRegExpReplace($sPath, "^.*\\", "")
	Local $sFileNameLC = StringLower($sFileName)

	Local $sAuxFilesToSkip = "|dynamic-torqnative.dll|lec.dll|"
	If StringInStr($sAuxFilesToSkip, "|" & $sFileNameLC & "|") Then
		For $k = 0 To UBound($g_aAllFiles) - 1
			If $g_aAllFiles[$k][1] = $sFileName Then Return
		Next
	EndIf

	For $k = 0 To UBound($g_aAllFiles) - 1
		If $g_aAllFiles[$k][0] = $sPath Then Return
	Next

	Local $sPathLC = StringLower($sPath)

	Local $bIsACC = StringInStr($sPathLC, "\common files\adobe\") > 0

	Local $bIsBeta = (StringInStr($sPath, "(Beta)") > 0) Or (StringInStr($sPath, " Beta\") > 0) Or (StringInStr($sPathLC, "\adobe animate beta") > 0)

	Local $bReqGood1 = (StringInStr($g_sRequiresGood1Files, "|" & $sFileNameLC & "|") > 0)

	Local $bIsNGL = (StringRegExp($sFileNameLC, "^adobe_licensing_(wf|wf_helper|helper).*\.exe$") > 0) And (StringInStr($sPathLC, "\acrobat\") = 0) And (StringInStr($sPathLC, "acro") = 0)

	Local $iIdx = UBound($g_aAllFiles)
	ReDim $g_aAllFiles[$iIdx + 1][6]
	$g_aAllFiles[$iIdx][0] = $sPath
	$g_aAllFiles[$iIdx][1] = $sFileName
	$g_aAllFiles[$iIdx][2] = $bIsACC
	$g_aAllFiles[$iIdx][3] = $bIsBeta
	$g_aAllFiles[$iIdx][4] = $bReqGood1
	$g_aAllFiles[$iIdx][5] = $bIsNGL

	_ArrayAdd($FilesToPatch, $sPath)

	_BumpScanCounters($sPath)
EndFunc

Func _PickExtraAdobeDrives($sWinDrv, $sMyDrv)
	Local $aDrives = DriveGetDrive("FIXED")
	If @error Or $aDrives[0] = 0 Then Return ""

	Local $aShow[0]
	For $i = 1 To $aDrives[0]
		Local $sDrv = StringUpper(StringLeft($aDrives[$i], 2))
		If StringLower($sDrv) <> StringLower($sWinDrv) And StringLower($sDrv) <> StringLower($sMyDrv) Then
			ReDim $aShow[UBound($aShow) + 1]
			$aShow[UBound($aShow) - 1] = $sDrv
		EndIf
	Next

	If UBound($aShow) = 0 Then Return ""

	Local $iH = 60 + UBound($aShow) * 30 + 44
	Local $aMainPos2 = WinGetPos($MyhGUI)
	Local $iPickX = $aMainPos2[0] + ($aMainPos2[2] - 280) / 2
	Local $iPickY = $aMainPos2[1] + ($aMainPos2[3] - $iH)  / 2
	Local $hPick = GUICreate("Additional Drive Scan", 280, $iH, $iPickX, $iPickY, _
			BitOR($WS_POPUP, $WS_CAPTION, $WS_SYSMENU), $WS_EX_TOPMOST)
	GUICtrlCreateLabel("Scan for leftover Adobe .bak files on:", 10, 12, 260, 18)
	GUICtrlCreateLabel("(Drives already covered are excluded)", 10, 30, 260, 16)
	GUICtrlSetFont(-1, 8, 400, 2, "Segoe UI")

	Local $aChk[UBound($aShow)]
	For $i = 0 To UBound($aShow) - 1
		Local $sLabel = $aShow[$i]
		Local $sVol = DriveGetLabel($aShow[$i] & "\")
		If $sVol <> "" Then $sLabel &= "  (" & $sVol & ")"
		$aChk[$i] = GUICtrlCreateCheckbox($sLabel, 20, 55 + $i * 30, 240, 25, $BS_AUTOCHECKBOX)
	Next

	Local $idOK   = GUICtrlCreateButton("OK",   55, 55 + UBound($aShow) * 30 + 8, 75, 28)
	Local $idSkip = GUICtrlCreateButton("Skip", 150, 55 + UBound($aShow) * 30 + 8, 75, 28)
	GUISetState(@SW_DISABLE, $MyhGUI)
	GUISetState(@SW_SHOW, $hPick)

	Local $sResult = ""
	While True
		Local $iMsg = GUIGetMsg()
		If $iMsg = $idOK Or $iMsg = $GUI_EVENT_CLOSE Then
			For $i = 0 To UBound($aShow) - 1
				If BitAND(GUICtrlRead($aChk[$i]), $GUI_CHECKED) Then
					$sResult &= ($sResult = "" ? "" : ",") & StringLeft($aShow[$i], 1)
				EndIf
			Next
			ExitLoop
		EndIf
		If $iMsg = $idSkip Then ExitLoop
	WEnd
	GUISetState(@SW_ENABLE, $MyhGUI)
	GUIDelete($hPick)
	Return $sResult
EndFunc

Func _UXPPatchedState($sFilePath)
    Local $iPS28Neural = _Photoshop2800NeuralState($sFilePath)
    If $iPS28Neural <> -1 Then Return $iPS28Neural
    Local $iPS28Home = _Photoshop2800HomeState($sFilePath)
    If $iPS28Home <> -1 Then Return $iPS28Home
    Local $iPS281Home = _Photoshop281HomeState($sFilePath)
    If $iPS281Home <> -1 Then Return $iPS281Home
	Local $iPhotoshopHome = _Photoshop2711HomeState($sFilePath)
	If $iPhotoshopHome <> -1 Then Return $iPhotoshopHome
	Local $sFileName = StringLower(StringRegExpReplace($sFilePath, "^.*\\", ""))
	Local $bIsPremierePath = (StringInStr($sFilePath, "Premiere Pro") > 0)
	Local $bIsJs = StringRegExp($sFileName, "(?i)\.js$")
	Local $bIsJson = StringRegExp($sFileName, "(?i)\.json$")
	If Not ($bIsJs Or $bIsJson) Then Return -1
	If $sFileName = "manifest.json" Then Return -1
	If $bIsPremierePath And $bIsJs Then Return -1

	Local $hFile = FileOpen($sFilePath, 16)
	If $hFile = -1 Then Return -1
	Local $bData = FileRead($hFile)
	FileClose($hFile)
	If BinaryLen($bData) = 0 Then Return -1
	Local $sData = BinaryToString($bData, 1)

	If $bIsJson And $bIsPremierePath Then
		If StringInStr($sData, '"version": "99.') Then Return 1
		If StringRegExp($sData, '(?i)"version"\s*:\s*"\d+\.') Then Return 0
		Return -1
	EndIf

	If $bIsJs Then
		; A single changed marker does not establish that the other applicable rules ran.
		If StringInStr($sData, "RelationshipProfile") _
				Or StringRegExp($sData, "https://workflow(-stage)?\.licenses\.adobe\.com") _
				Or StringRegExp($sData, "invokeUpgradePlan\(\)\s*\{(?!\s*return;)") _
				Or StringRegExp($sData, "get (?:chicletData|teamTrialChicletData)\(\)\{(?!return null;)") _
				Or StringInStr($sData, 'ENTITLEMENT_STATUS:{TRIAL:"TRIAL",SUBSCRIPTION:"SUBSCRIPTION"') _
				Or StringInStr($sData, "setEntitlementStatus(t){e.entitlementStatus=t,") _
				Or StringRegExp($sData, "appEntitlementStatus:[^']*?'DENIED'") _
				Or StringInStr($sData, "return profile ? profile.appEntitlementStatus : ''") Then Return 0
		If StringInStr($sData, "XelationshipProfile") _
				Or StringInStr($sData, "https://0.0.0.0") _
				Or StringInStr($sData, "invokeUpgradePlan(){return;") _
				Or StringInStr($sData, "get chicletData(){return null;") _
				Or StringInStr($sData, "get teamTrialChicletData(){return null;") _
				Or StringInStr($sData, 'ENTITLEMENT_STATUS:{TRIAL:"SUBSCRIPTION"') _
				Or StringInStr($sData, 'setEntitlementStatus(t){e.entitlementStatus="SUBSCRIPTION",') _
				Or StringRegExp($sData, "appEntitlementStatus:[^']*?'SUBSCRIPTION'") _
				Or StringInStr($sData, "return profile ? 'SUBSCRIPTION' : ''") Then Return 1
		Return -1
	EndIf
	Return -1
EndFunc

Func _PatchStatusMD5($sPath)
	_Crypt_Startup()
	Local $bHash = _Crypt_HashFile($sPath, $CALG_MD5)
	Local $iError = @error
	_Crypt_Shutdown()
	If $iError Or BinaryLen($bHash) <> 16 Then Return ""
	Return StringLower(StringTrimLeft(String($bHash), 2))
EndFunc

; The base state is the file's verified hash/profile state. Startup blocks are
; applied on top of it by _ResolvePatchStatus so a helper file that the engine
; intentionally leaves alone is not reported as a pending patch.
Func _ResolvePatchStatusBase($sPath)
    Local $sUpdatedState = _UpdatedBuildStatus($sPath)
    If $sUpdatedState <> "" Then Return $sUpdatedState
    Local $sLR16State = _LightroomClassic160Status($sPath)
    If $sLR16State <> "" Then Return $sLR16State
    Local $sID22State = _InDesign2200Status($sPath)
    If $sID22State <> "" Then Return $sID22State
    Local $sPR27State = _Premiere2700Status($sPath)
    If $sPR27State <> "" Then Return $sPR27State
    Local $sAI31State = _Illustrator3100Status($sPath)
    If $sAI31State <> "" Then Return $sAI31State
    Local $sAEState = _AfterEffects2700Status($sPath)
    If $sAEState <> "" Then Return $sAEState
    Local $sPS28 = _Photoshop2800Status($sPath)
    If $sPS28 <> "" Then Return $sPS28
	Local $sAMEState = _MediaEncoder2700Status($sPath)
	If $sAMEState <> "" Then Return $sAMEState
	Local $sCCState = _CreativeCloudNativeStatus($sPath)
	If $sCCState <> "" Then Return $sCCState
	Local $sCurrent = _PatchStatusMD5($sPath)
	If $sCurrent = "" Then Return "Unknown"
	If _IsPhotoshop2711($sPath) And _VerifiedPatchFileHash($sPath) = "A51F01C930CB36495B10FD94D198EBF38948D391BE3DE16400F0882C5E6C20C0" Then Return "Unpatched"
	Local $iUXP = _UXPPatchedState($sPath)
	If $iUXP = -2 Then Return "Unknown"
	If $iUXP = 0 Then Return "Unpatched"
	Local $sPatched = StringLower(IniRead($patchStatesINI, "MD5_Patched", $sPath, ""))
	Local $sOriginal = StringLower(IniRead($patchStatesINI, "MD5_Original", $sPath, ""))
	If _IsPhotoshop2711($sPath) Or _IsPremiere2652($sPath) Or _IsInDesign216($sPath) Or _IsLightroomClassic156($sPath) Then
		Switch _VerifiedPatchFileHash($sPath)
			Case "87C04A197D3110A770DFB953A5A54393883E4D4C57F7468BA776FF86289951CC", _
					"B24E2B442A8E0350EDBC0C214D2FCAE2F68C7D9843AE399E5058D5B5A6786094", _
					"7DFEBE42EE578B81EE0E2D6995D7C6CD0784058CF39188BB8DCB926CD3E4CFFF", _
					"CC1C6D366E8C789A9B2B7E01D9B75007BE9EA3377ABA6EEBC3B96A24BE7F4AB3"
				Return "Unpatched"
			Case "98ECE2D1E8F93D3BF2BD813C9C411954E96CE3AB5C7805CC74C55EF801BB535B", _
					"CFB60B0438033BCED1DAC3040FD40AEB3FC9C8FA5B36023C7DC0037BDE3E5B63", _
					"A0DC11EA1F8F416BDF5A80A570EE4D1E3225423DA43ECE0C0418E901D77EA674", _
					"6158824E128DDD4ACD8778001529B8F571A874FD0A4C8AD4CB1BFDCC37C87A03"
				Return "Patched"
		EndSwitch
	EndIf
	If $sPatched <> "" And $sPatched <> $sOriginal And $sCurrent = $sPatched Then Return "Patched"
	If $iUXP = 1 Then Return "Patched"
	If $sOriginal <> "" And $sCurrent = $sOriginal Then Return "Unpatched"
	If FileExists($sPath & ".bak") Then
		Local $sBackup = _PatchStatusMD5($sPath & ".bak")
		If $sBackup = $sCurrent Then Return "Unpatched"
		If $sBackup <> "" Then Return "Modified"
	EndIf
	If $sPatched <> "" Or $sOriginal <> "" Then Return "Modified"
	Return "Unknown"
EndFunc

Func _ResolvePatchStatus($sPath)
    If Not FileExists($sPath) Then Return "Missing"
    Local $sBase = _ResolvePatchStatusBase($sPath)
    If $sBase = "Missing" Or $sBase = "Patched" Then Return $sBase
    Local $sBlock = _StartupPatchBlockReason($sPath)
    Local $sKind = _PatchBlockKind($sBlock)
    If $sKind = "not-required" Then Return "Not required"
    If $sKind = "support-skipped" Then Return "Skipped"
    If $sKind = "unsupported-build" Then Return "Unsupported"
    If ($sBase = "Unknown" Or $sBase = "Unpatched" Or $sBase = "Modified") And _PatchMarkerMatches($sPath) Then Return "Unverified"
    Return $sBase
EndFunc

Func _PatchStatusNeedsAttempt($sStatus)
    Return $sStatus = "Unpatched" Or $sStatus = "Modified" Or $sStatus = "Unknown"
EndFunc

Func _PatchStatusIsSettled($sStatus)
    Return $sStatus = "Patched" Or $sStatus = "Not required" Or $sStatus = "Skipped" Or $sStatus = "Unverified" Or $sStatus = "Unsupported"
EndFunc

; Files whose content-aware or byte-pattern patch found no applicable change
; are remembered against the current file hash and config. This keeps the
; dashboard from reporting the same unpatchable files as pending forever,
; while a file update or a patching-config change retries them automatically.
Func _PatchUnverifiedLoad()
    If $g_bPatchUnverifiedLoaded Then Return
    If Not IsObj($g_mPatchUnverified) Then $g_mPatchUnverified = ObjCreate("Scripting.Dictionary")
    $g_mPatchUnverified.CompareMode = 1
    $g_bPatchUnverifiedLoaded = True
    If Not FileExists($patchStatesINI) Then Return
    Local $mSections = _StateReadSections($patchStatesINI)
    If Not IsObj($mSections) Or Not $mSections.Exists("Unverified") Then Return
    Local $mSection = $mSections.Item("Unverified")
    For $sKey In $mSection.Keys()
        $g_mPatchUnverified.Item($sKey) = $mSection.Item($sKey)
    Next
EndFunc

Func _PatchConfigFingerprint()
    If $g_sPatchConfigFingerprint <> "" Then Return $g_sPatchConfigFingerprint
    If Not FileExists($sINIPath) Then Return ""
    Local $sText = FileRead($sINIPath)
    If @error Or $sText = "" Then Return ""
    Local $aLines = StringSplit(StringReplace($sText, @CR, ""), @LF, 2)
    Local $bSkip = False, $sKeep = ""
    For $sLine In $aLines
        Local $sTrim = StringStripWS($sLine, 3)
        If StringLeft($sTrim, 1) = "[" Then
            $bSkip = (StringRegExp($sTrim, "(?i)^\[info\]$") = 1)
            If $bSkip Then ContinueLoop
        EndIf
        If Not $bSkip Then $sKeep &= $sLine & @LF
    Next
    Local $bCryptStarted = False
    If Not $g_bCryptActive Then
        _Crypt_Startup()
        $bCryptStarted = True
    EndIf
    Local $bHash = _Crypt_HashData(StringToBinary($sKeep & @LF & "EngineVersion=" & $g_Version & @LF, 4), $CALG_SHA_256)
    If $bCryptStarted Then _Crypt_Shutdown()
    If BinaryLen($bHash) = 32 Then $g_sPatchConfigFingerprint = StringUpper(StringTrimLeft(String($bHash), 2))
    Return $g_sPatchConfigFingerprint
EndFunc

Func _PatchMarkerMatches($sPath, $sMD5 = "")
    _PatchUnverifiedLoad()
    If Not $g_mPatchUnverified.Exists($sPath) Then Return False
    Local $sFP = _PatchConfigFingerprint()
    If $sFP = "" Then Return False
    Local $aParts = StringSplit($g_mPatchUnverified.Item($sPath), "|", 2)
    If UBound($aParts) <> 2 Then Return False
    If StringUpper($aParts[1]) <> StringUpper($sFP) Then Return False
    If $sMD5 = "" Then $sMD5 = _PatchStatusMD5($sPath)
    Return $sMD5 <> "" And StringLower($aParts[0]) = StringLower($sMD5)
EndFunc

Func _PatchMarkerSet($sPath, $sMD5)
    _PatchUnverifiedLoad()
    Local $sFP = _PatchConfigFingerprint()
    If $sFP = "" Or $sMD5 = "" Then Return
    $g_mPatchUnverified.Item($sPath) = StringLower($sMD5) & "|" & $sFP
EndFunc

Func _PatchMarkerClear($sPath)
    _PatchUnverifiedLoad()
    If $g_mPatchUnverified.Exists($sPath) Then $g_mPatchUnverified.Remove($sPath)
EndFunc

Func _PatchMarkersSave()
    _PatchUnverifiedLoad()
    If Not FileExists($patchStatesINI) Then Return False
    Local $sFP = _PatchConfigFingerprint()
    Local $mSections = _StateReadSections($patchStatesINI)
    If Not IsObj($mSections) Then Return False
    Local $aKeys = $g_mPatchUnverified.Keys()
    For $sPath In $aKeys
        Local $aParts = StringSplit($g_mPatchUnverified.Item($sPath), "|", 2)
        If UBound($aParts) <> 2 Or $sFP = "" Or StringUpper($aParts[1]) <> StringUpper($sFP) Then $g_mPatchUnverified.Remove($sPath)
    Next
    If $g_mPatchUnverified.Count = 0 Then
        If $mSections.Exists("Unverified") Then $mSections.Remove("Unverified")
    Else
        $mSections.Item("Unverified") = $g_mPatchUnverified
    EndIf
    Return _StateCommitText($patchStatesINI, _StateSectionsText($mSections))
EndFunc

Func _VerifyListedFiles($bSilent = False)
	Local $iCount = _GUICtrlListView_GetItemCount($idListview)
	If $iCount = 0 Or Not $g_bSearchCompleted Then Return
	If Not $bSilent Then
		ToggleLog(0)
		MemoWrite(@CRLF & "Verifying " & $iCount & " file(s) against their current contents...")
	EndIf
	Local $mCounts = ObjCreate("Scripting.Dictionary")
	Local $aStatuses[10] = ["Patched", "Unpatched", "Modified", "Unknown", "Missing", "Not required", "Skipped", "Unverified", "Unsupported", "Other"]
	For $sStatus In $aStatuses
		$mCounts.Item($sStatus) = 0
	Next
	For $i = 0 To $iCount - 1
		Local $sPath = _GUICtrlListView_GetItemText($idListview, $i, 1)
		Local $sStatus = _ResolvePatchStatus($sPath)
		_GUICtrlListView_SetItemText($idListview, $i, $sStatus, 2)
		If $mCounts.Exists($sStatus) Then
			$mCounts.Item($sStatus) += 1
		Else
			$mCounts.Item("Other") += 1
		EndIf
		ProgressWrite(Round(($i + 1) / $iCount * 100))
	Next
	ProgressWrite(0)
	_SubProgressWrite(0)
	Local $sSummary = "Verify complete: "
	For $i = 0 To UBound($aStatuses) - 1
		If $i > 0 Then $sSummary &= ", "
		$sSummary &= $mCounts.Item($aStatuses[$i]) & " " & $aStatuses[$i]
	Next
	If Not $bSilent Then MemoWrite(@CRLF & $sSummary & ".")
	LogWrite(1, $sSummary & ".")
	If Not $bSilent Then ToggleLog(1)
EndFunc

Func _RefreshSearch()
	_ResetScanCounters()
	_ShowStatusScreen("scanning", $MyDefPath)
	MemoWrite(@CRLF & "Refresh: re-scanning " & $MyDefPath)

	$FilesToPatch = $FilesToPatchNull
	$FilesToRestore = $FilesToPatchNull
	ReDim $g_aAllFiles[0][6]
	$g_bSearchCompleted = False
	$g_mCheckedState.RemoveAll()

	$timestamp = TimerInit()

	Local $FileCount
	If $bFindACC = 1 Then
		Local $aACCDirs[2]
		$aACCDirs[0] = EnvGet('ProgramFiles(x86)') & "\Common Files\Adobe"
		$aACCDirs[1] = EnvGet('ProgramFiles') & "\Common Files\Adobe"
		For $sAppsPanelDir In $aACCDirs
			If Not FileExists($sAppsPanelDir) Then ContinueLoop
			Local $aSize = DirGetSize($sAppsPanelDir, $DIR_EXTENDED)
			If UBound($aSize) >= 2 Then
				$FileCount = $aSize[1]
				RecursiveFileSearch($sAppsPanelDir, 0, $FileCount)
				ProgressWrite(0)
			EndIf
		Next
	EndIf

	Local $aSize = DirGetSize($MyDefPath, $DIR_EXTENDED)
	If UBound($aSize) >= 2 Then
		$FileCount = $aSize[1]
		$ProgressFileCountScale = 100 / $FileCount
		$FileSearchedCount = 0
		ProgressWrite(0)
		RecursiveFileSearch($MyDefPath, 0, $FileCount)
		ProgressWrite(0)
	EndIf

	_ShowStatusScreen("complete", $MyDefPath)
	Sleep(3000)
	FillListViewWithFiles()

	_VerifyListedFiles(True)

	UpdateUIState()
EndFunc

Func MyGlobalPatternSearch($MyFileToParse)
	$aInHexArray = $aNullArray
	$aOutHexGlobalArray = $aNullArray
	ReDim $g_aHitPatternsThisFile[0]
	$g_bUxpHandledFile = False
	$g_sPatchAttemptOutcome = ""
	Local $sStartupBlock = _StartupPatchBlockReason($MyFileToParse)
	If $sStartupBlock <> "" Then
		LogWrite(1, $sStartupBlock)
		$g_sPatchAttemptOutcome = "blocked"
		Return
	EndIf
	_SubProgressWrite(0)
	$MyRegExpGlobalPatternSearchCount = 0
	$Count = 15
	Local $sProcessName = StringRegExpReplace($MyFileToParse, "^.*\\", "")
	Local $sFileName = $sProcessName
	If StringLower($sFileName) = "lightroom.exe" Then
		If StringInStr($MyFileToParse, "Lightroom Classic") Then
			$sFileName = "lightroom_classic.exe"
		ElseIf StringInStr($MyFileToParse, "Lightroom CC") Then
			$sFileName = "lightroom_cc.exe"
		EndIf
	EndIf

	Local $sLowerPathToVerify = StringLower($MyFileToParse)
	Local $sLowerBaseName = StringLower($sFileName)

	If StringInStr($sLowerPathToVerify, "adobe premiere pro") > 0 Then
		If $sLowerBaseName = "lec.dll" Or $sLowerBaseName = "dynamic-torqnative.dll" Or StringRight($sLowerBaseName, 3) = ".js" Or (StringRight($sLowerBaseName, 5) = ".json" And $sLowerBaseName <> "manifest.json") Then
			$g_bUxpHandledFile = True
			$g_sPatchAttemptOutcome = "no-pattern"
			Return
		EndIf
	Else
		If $sLowerBaseName = "manifest.json" Then
			$g_bUxpHandledFile = True
			$g_sPatchAttemptOutcome = "no-pattern"
			Return
		EndIf
	EndIf

	Local $sExt = StringRegExpReplace($sFileName, "^.*\.", "")
	Local $sLogSuffix = " - using Default/Custom Patterns"
	MemoWrite(@CRLF & $MyFileToParse & @CRLF & "---" & @CRLF & "Preparing to Analyze" & @CRLF & "---" & @CRLF & "*****")
	LogWrite(1, "Checking File: " & $sFileName & $sLogSuffix)
	If StringLower($sFileName) = "runtimeinstaller.dll" Then
		If Not _AutoUnpackIfRuntimeInstaller($MyFileToParse) Then
			MemoWrite(@CRLF & $MyFileToParse & @CRLF & "---" & @CRLF & "Auto-unpack failed, skipping file." & @CRLF)
			$g_sPatchAttemptOutcome = "error"
			Return
		EndIf
	EndIf
	If StringRegExp(StringLower($sExt), "^(js|json)$") Then
		Local $iUxpResult = _PatchAdobeUXPComponent($MyFileToParse)
		If $iUxpResult = 1 Then
			LogWrite(1, $MyFileToParse)
			LogWrite(1, "File patched by GenP " & $g_Version & " + config " & $ConfigVerVar)
			If $bEnableMD5 = 1 And $g_bCryptActive Then
				Local $sUxpMD5 = StringTrimLeft(String(_Crypt_HashFile($MyFileToParse, $CALG_MD5)), 2)
				LogWrite(1, "MD5 Checksum: " & $sUxpMD5 & @CRLF)
			EndIf
			$g_bUxpHandledFile = True
			$g_sPatchAttemptOutcome = "patched"
			Return
		ElseIf $iUxpResult = 2 Then
			LogWrite(1, $MyFileToParse)
			LogWrite(1, "File already patched by GenP" & @CRLF)
			$g_bUxpHandledFile = True
			$g_sPatchAttemptOutcome = "no-pattern"
			Return
		ElseIf $iUxpResult = -2 Then
			LogWrite(1, "No verified UXP correction applies to this file; no changes made: " & $MyFileToParse)
			$g_bUxpHandledFile = True
			$g_sPatchAttemptOutcome = "no-pattern"
			Return
		ElseIf $iUxpResult = -1 Then
			LogWrite(1, "UXP patch did not complete; generic patterns were not applied: " & $MyFileToParse)
			$g_bUxpHandledFile = True
			$g_sPatchAttemptOutcome = "error"
			Return
		EndIf
	EndIf
	If $sExt = "exe" Then
		_ProcessCloseEx("""" & $sProcessName & """")
	EndIf
	If $sFileName = "Adobe Desktop Service.exe" Then
		_ProcessCloseEx("""Creative Cloud.exe""")
		Sleep(100)
	EndIf
	If $sFileName = "AppsPanelBL.dll" Then
		_ProcessCloseEx("""Creative Cloud.exe""")
		_ProcessCloseEx("""Adobe Desktop Service.exe""")
		Sleep(100)
	EndIf
	If $sFileName = "AppsPanelIL.dll" Then
		_ProcessCloseEx("""Creative Cloud.exe""")
		_ProcessCloseEx("""Adobe Desktop Service.exe""")
		Sleep(100)
	EndIf
	; Creative Cloud also loads ContainerBL.dll, and the running client keeps
	; the file locked. Stop it before the write, as for the other CC libraries.
	If $sFileName = "ContainerBL.dll" Then
		_ProcessCloseEx("""Creative Cloud.exe""")
		_ProcessCloseEx("""Adobe Desktop Service.exe""")
		Sleep(100)
	EndIf
	If $sFileName = "HDPIM.dll" Then
		_ProcessCloseEx("""Creative Cloud.exe""")
		_ProcessCloseEx("""Adobe Desktop Service.exe""")
		Sleep(100)
	EndIf
	If StringInStr($sSpecialFiles, $sFileName) Then
		ExecuteSearchPatterns($sFileName, 0, $MyFileToParse)
	Else
		ExecuteSearchPatterns($sFileName, 1, $MyFileToParse)
	EndIf
	Sleep(100)
EndFunc

Func ExecuteSearchPatterns($FileName, $DefaultPatterns, $MyFileToParse)

	Local $aPatterns, $sPattern, $sData, $aArray, $sSearch, $sReplace, $iPatternLength
	Local $bCCOSBuildChecked = False, $bCCOSBuildSupported = False

	If $DefaultPatterns = 0 Then
		Local $sRelPathE = StringMid($MyFileToParse, StringLen($MyDefPath) + 2)
		Local $sPathKeyE = $FileName & "|" & $sRelPathE
		$aPatterns = IniReadArray($sINIPath, "CustomPatterns", $sPathKeyE, "")
		If $aPatterns[0] = "" Then
			Local $sPFRelE = StringRegExpReplace($MyFileToParse, "(?i)^[A-Z]:\\Program Files( \(x86\))?\\", "")
			If $sPFRelE <> $MyFileToParse Then
				$aPatterns = IniReadArray($sINIPath, "CustomPatterns", $FileName & "|" & $sPFRelE, "")
			EndIf
		EndIf
		If $aPatterns[0] = "" Then
			$aPatterns = IniReadArray($sINIPath, "CustomPatterns", $FileName, "")
		EndIf
	Else
		$aPatterns = IniReadArray($sINIPath, "DefaultPatterns", "Values", "")
	EndIf

	If _IsLightroomClassic160($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "lightroom_classic.exe|" & (FileGetVersion($MyFileToParse) = "16.0.1.1" ? "16.0.1.1" : "16.0.0.13"), "")
	If StringRegExp($MyFileToParse, "(?i)\\Adobe Lightroom CC\\lightroom\.exe$") And FileGetVersion($MyFileToParse) = "10.0.0.0" Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "lightroom_cc.exe|10.0.0.0", "")
	If _IsLightroomClassic156($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "lightroom_classic.exe|15.6.0.2", "")
	If _IsPhotoshop2800($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "photoshop.exe|28.0.0.20", "")
	If _IsPhotoshop2711($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "photoshop.exe|27.11.0.26", "")
	If _IsPremiere2652($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "adobe premiere pro.exe|26.5.2.5", "")
	If _IsMediaEncoder2700($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "adobe media encoder.exe|27.0.0.72", "")
	If _IsPremiere2700($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "adobe premiere pro.exe|27.0.0.88", "")
	If _IsIllustrator3100($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "illustrator.exe|31.0.0.84", "")
	If _IsAfterEffects2700($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "afterfxlib.dll|27.0.0.78", "")
	If _IsInDesign216($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "public.dll|21.6.0.57", "")
	If _IsInDesign2200($MyFileToParse) Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", "public.dll|22.0.0.104", "")
	Local $sCC6111Key = _CC6111PatternKey($MyFileToParse)
	If $sCC6111Key <> "" Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", $sCC6111Key, "")
	Local $aUpdatedProfile = _UpdatedBuildProfile($MyFileToParse)
	If $aUpdatedProfile[0] <> "" Then $aPatterns = IniReadArray($sINIPath, "CustomPatterns", $aUpdatedProfile[0], "")
	For $i = 0 To UBound($aPatterns) - 1
		$sPattern = StringStripWS($aPatterns[$i], 3)
		If StringLeft($sPattern, 5) = "AccOS" Or StringLeft($sPattern, 5) = "PimOS" Then
			If Not $bCCOSBuildChecked Then
				$bCCOSBuildSupported = _CCOSNativeBuildSupported($MyFileToParse)
				$bCCOSBuildChecked = True
			EndIf
			If Not $bCCOSBuildSupported Then ContinueLoop
		EndIf
		If $bEnableGood1 = 0 And StringLower($sPattern) = "good1" Then
			ContinueLoop
		EndIf
		$sData = IniRead($sINIPath, "Patches", $sPattern, "")
		If StringInStr($sData, "|") Then
			$aArray = StringSplit($sData, "|")
			If UBound($aArray) = 3 Then

				$sSearch = StringReplace($aArray[1], '"', '')
				$sReplace = StringReplace($aArray[2], '"', '')

				$iPatternLength = StringLen($sSearch)
				If $iPatternLength <> StringLen($sReplace) Or Mod($iPatternLength, 2) <> 0 Then
					MsgBox($MB_SYSTEMMODAL, "Error", "Pattern Error in config.ini:" & $sPattern & @CRLF & $sSearch & @CRLF & $sReplace)
					Exit
				EndIf

				MyRegExpGlobalPatternSearch($MyFileToParse, $sSearch, $sReplace, $sPattern)

			EndIf
		EndIf
	Next
EndFunc

Func _CCOSNativeBuildSupported($sFilePath)
	If Not StringRegExp($sFilePath, "(?i)\\(AppsPanelBL|HDPIM)\.dll$") Then Return False
	Local $aProfile = _CreativeCloudNativeProfile($sFilePath)
	Local $sOriginal = $sFilePath
	If FileExists($sFilePath & ".bak") Then $sOriginal &= ".bak"
	Local $sOriginalHash = _VerifiedPatchFileHash($sOriginal)
	; Use the same reviewed profile as _CreativeCloudNativeVerifyOutput so a
	; newly added CC build cannot pass verification while its OS-override
	; patterns are still filtered out here.
	If $aProfile[0] <> "" And $sOriginalHash = $aProfile[0] Then Return True
	LogWrite(1, "Skipping the CC OS override: this AppsPanel build is not supported.")
	Return False
EndFunc

Func MyRegExpGlobalPatternSearch($FileToParse, $PatternToSearch, $PatternToReplace, $PatternName)
	If Not StringRegExp($PatternToSearch, "(?i)^[0-9A-F?]+$") Or Not StringRegExp($PatternToReplace, "(?i)^[0-9A-F?]+$") Or _
			Mod(StringLen($PatternToSearch), 2) <> 0 Or StringLen($PatternToSearch) <> StringLen($PatternToReplace) Then
		LogWrite(1, "Invalid hex pattern rejected: " & $PatternName)
		Return
	EndIf
	Local $hFileOpen = FileOpen($FileToParse, $FO_READ + $FO_BINARY)
	If $hFileOpen = -1 Then
		LogWrite(1, "Could not open file for pattern search: " & $FileToParse)
		Return
	EndIf

	Local $sExtLower = StringLower(StringRegExpReplace($FileToParse, "^.*\.", ""))
	Local $bSkipPECheck = ($sExtLower = "js" Or $sExtLower = "json" Or $sExtLower = "rpln")

	If Not $bSkipPECheck Then
		FileSetPos($hFileOpen, 60, 0)

		$sz_type = FileRead($hFileOpen, 4)
		FileSetPos($hFileOpen, Number($sz_type) + 4, 0)

		$sz_type = FileRead($hFileOpen, 2)
	Else
		$sz_type = "0x0000"
	EndIf

	If $sz_type = "0x4C01" And StringInStr($FileToParse, "Acrobat", 2) > 0 Then

		MemoWrite(@CRLF & $FileToParse & @CRLF & "---" & @CRLF & "File is 32-bit. Aborting..." & @CRLF & "---")
		FileClose($hFileOpen)
		Sleep(100)
		$bFoundAcro32 = True

	ElseIf $sz_type = "0x64AA" Then
		MemoWrite(@CRLF & $FileToParse & @CRLF & "---" & @CRLF & "File is ARM. Aborting..." & @CRLF & "---")
		FileClose($hFileOpen)
		Sleep(100)
		$bFoundGenericARM = True

	Else

		FileSetPos($hFileOpen, 0, 0)

		Local $bFileRead = FileRead($hFileOpen)
		FileClose($hFileOpen)
		If BinaryLen($bFileRead) <> FileGetSize($FileToParse) Then
			LogWrite(1, "Incomplete pattern-search input: " & $FileToParse)
			Return
		EndIf
		Local $sHex = Hex($bFileRead), $sRegex = "(?i)" & StringReplace($PatternToSearch, "?", ".")
		Local $iFrom = 1, $iHits = 0
		While $iFrom <= StringLen($sHex)
			Local $aHit = StringRegExp($sHex, $sRegex, 2, $iFrom)
			If @error Then ExitLoop
			Local $iEnd = @extended, $sFullHit = $aHit[0]
			Local $iStart = $iEnd - StringLen($sFullHit)
			If Mod($iStart - 1, 2) <> 0 Then
				$iFrom = $iStart + 1
				ContinueLoop
			EndIf
			Local $sFinalReplace = ""
			For $j = 1 To StringLen($PatternToReplace)
				Local $sChar = StringMid($PatternToReplace, $j, 1)
				If $sChar = "?" Then $sChar = StringMid($sFullHit, $j, 1)
				$sFinalReplace &= $sChar
			Next
			_ArrayAdd($aOutHexGlobalArray, $sFullHit)
			_ArrayAdd($aOutHexGlobalArray, $sFinalReplace)
			MemoWrite(@CRLF & $FileToParse & @CRLF & "---" & @CRLF & $PatternName & @CRLF & "---" & @CRLF & $sFullHit & @CRLF & $sFinalReplace)
			$iHits += 1
			$iFrom = $iEnd
		WEnd
		If $iHits > 0 Then
			If _ArraySearch($g_aHitPatternsThisFile, $PatternName) = -1 Then _ArrayAdd($g_aHitPatternsThisFile, $PatternName)
		Else
			MemoWrite(@CRLF & $FileToParse & @CRLF & "---" & @CRLF & $PatternName & "---No")
		EndIf
		$MyRegExpGlobalPatternSearchCount += 1
		If $Count > 0 Then _SubProgressWrite(Round($MyRegExpGlobalPatternSearchCount / $Count * 50))
		Sleep(100)

	EndIf

EndFunc

; Resolve every replacement against the original bytes. Hex text positions are
; accepted only at byte boundaries, and duplicate matches cannot cascade.
Func _BuildByteAlignedPatch($bInput, ByRef $aPairs)
	If Mod(UBound($aPairs), 2) <> 0 Then Return SetError(1, 0, Binary(""))
	Local $sHex = Hex($bInput), $aWrites[0][2], $mPairs = ObjCreate("Scripting.Dictionary")
	For $i = 0 To UBound($aPairs) - 1 Step 2
		Local $sFind = StringUpper($aPairs[$i]), $sReplace = StringUpper($aPairs[$i + 1])
		If Not StringRegExp($sFind, "^[0-9A-F]+$") Or Not StringRegExp($sReplace, "^[0-9A-F]+$") Or _
				Mod(StringLen($sFind), 2) <> 0 Or StringLen($sFind) <> StringLen($sReplace) Then Return SetError(1, 0, Binary(""))
		If $sFind = $sReplace Then ContinueLoop
		Local $sPairKey = $sFind & "|" & $sReplace
		If $mPairs.Exists($sPairKey) Then ContinueLoop
		$mPairs.Item($sPairKey) = True
		Local $iFrom = 1
		While $iFrom <= StringLen($sHex)
			Local $iHit = StringInStr($sHex, $sFind, 1, 1, $iFrom)
			If $iHit = 0 Then ExitLoop
			$iFrom = $iHit + 1
			If Mod($iHit - 1, 2) <> 0 Then ContinueLoop
			Local $iRow = UBound($aWrites)
			ReDim $aWrites[$iRow + 1][2]
			$aWrites[$iRow][0] = $iHit
			$aWrites[$iRow][1] = $sReplace
			$iFrom = $iHit + StringLen($sFind)
		WEnd
	Next
	If UBound($aWrites) = 0 Then Return $bInput
	_ArraySort($aWrites, 0, 0, 0, 0)
	Local $sOutput = "", $iCursor = 1
	For $i = 0 To UBound($aWrites) - 1
		Local $iStart = $aWrites[$i][0], $sNew = $aWrites[$i][1]
		If $iStart < $iCursor Then
			Local $iOverlap = $iCursor - $iStart
			If $iOverlap > StringLen($sNew) Then $iOverlap = StringLen($sNew)
			If StringMid($sOutput, $iStart, $iOverlap) <> StringLeft($sNew, $iOverlap) Then Return SetError(2, 0, Binary(""))
			If $iOverlap < StringLen($sNew) Then
				$sOutput &= StringMid($sNew, $iOverlap + 1)
				$iCursor = $iStart + StringLen($sNew)
			EndIf
			ContinueLoop
		EndIf
		$sOutput &= StringMid($sHex, $iCursor, $iStart - $iCursor) & $sNew
		$iCursor = $iStart + StringLen($sNew)
	Next
	$sOutput &= StringMid($sHex, $iCursor)
	Return Binary("0x" & $sOutput)
EndFunc

Func MyGlobalPatternPatch($MyFileToPatch, $MyArrayToPatch)
	Local $sStartupBlock = _StartupPatchBlockReason($MyFileToPatch)
	If $sStartupBlock <> "" Then
		LogWrite(1, $sStartupBlock)
		$g_sPatchAttemptOutcome = "blocked"
		Return
	EndIf
	Local $aUpdatedWriterProfile = _UpdatedBuildProfile($MyFileToPatch)
	_SubProgressWrite(50)
	Local $iRows = UBound($MyArrayToPatch)
	If $iRows > 0 Then
		$g_sPatchAttemptOutcome = "error"
		If Mod($iRows, 2) <> 0 Then
			LogWrite(1, "Patch ABORTED - incomplete replacement pair.")
			Return
		EndIf
		MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $MyFileToPatch & @CRLF & "---" & @CRLF & "medication :)")
		Local $iPrePatchSize = FileGetSize($MyFileToPatch)
		Local $hFileOpen = FileOpen($MyFileToPatch, $FO_READ + $FO_BINARY)
		If $hFileOpen = -1 Then Return
		Local $sFileRead = FileRead($hFileOpen)
		FileClose($hFileOpen)
		If $iPrePatchSize <= 0 Or BinaryLen($sFileRead) <> $iPrePatchSize Then
			LogWrite(1, "Patch ABORTED - could not read the complete input file.")
			Return
		EndIf
		Local $bOriginalHash = _Crypt_HashData($sFileRead, $CALG_SHA_256)
		If BinaryLen($bOriginalHash) <> 32 Then Return

		Local $sMD5Orig = ""
		If $bEnableMD5 = 1 And $g_bCryptActive Then
			$sMD5Orig = StringTrimLeft(String(_Crypt_HashData($sFileRead, $CALG_MD5)), 2)
		EndIf

		Local $bPatchedData = _BuildByteAlignedPatch($sFileRead, $MyArrayToPatch)
		If @error Then
			LogWrite(1, "Patch ABORTED - invalid or overlapping byte replacements. File left unchanged.")
			Return
		EndIf
		If BinaryLen($bPatchedData) <> $iPrePatchSize Then
			LogWrite(1, "Patch ABORTED - replacement would change the file size.")
			Return
		EndIf
		Local $bExpectedHash = _Crypt_HashData($bPatchedData, $CALG_SHA_256)
		If BinaryLen($bExpectedHash) <> 32 Then Return
		If $bExpectedHash = $bOriginalHash Then
			$g_sPatchAttemptOutcome = "no-pattern"
			Return
		EndIf

		Local $sBak = $MyFileToPatch & ".bak"
		If _UpdatedBuildHasStaleBackup($MyFileToPatch, $aUpdatedWriterProfile) Then
			If Not _UpdatedBuildRefreshStaleBackup($MyFileToPatch, $aUpdatedWriterProfile) Then
				LogWrite(1, "Patch ABORTED - could not replace the stale exact-build backup; both files preserved.")
				Return
			EndIf
		EndIf
		If FileExists($sBak) Then
			If _Crypt_HashFile($sBak, $CALG_SHA_256) <> $bOriginalHash Then
				LogWrite(1, "Patch ABORTED - live file differs from preserved backup; both left unchanged.")
				Return
			EndIf
		Else
			If Not FileCopy($MyFileToPatch, $sBak) Then
				LogWrite(1, $MyFileToPatch)
				LogWrite(1, "Patch ABORTED - could not create .bak (file in use?). File left unpatched.")
				MemoWrite(@CRLF & "Patch ABORTED - backup could not be created" & @CRLF & "---" & @CRLF & $MyFileToPatch)
				Return
			EndIf
			FileSetTime($sBak, "", $FT_MODIFIED)
		EndIf

		If Not FileExists($sBak) Or _Crypt_HashFile($sBak, $CALG_SHA_256) <> $bOriginalHash Then
			LogWrite(1, $MyFileToPatch)
			LogWrite(1, "Patch ABORTED - backup missing or differs from the input. File left unpatched.")
			MemoWrite(@CRLF & "Patch ABORTED - backup missing" & @CRLF & "---" & @CRLF & $MyFileToPatch)
			Return
		EndIf

		Local $hFileOpen1 = FileOpen($MyFileToPatch, $FO_OVERWRITE + $FO_BINARY)
		If $hFileOpen1 = -1 Then
			LogWrite(1, "Patch ABORTED - could not open target for writing. Backup preserved.")
			Return
		EndIf
		Local $bWriteOK = FileWrite($hFileOpen1, $bPatchedData)
		FileClose($hFileOpen1)
		If Not $bWriteOK Or FileGetSize($MyFileToPatch) <> $iPrePatchSize Or _Crypt_HashFile($MyFileToPatch, $CALG_SHA_256) <> $bExpectedHash Then
			LogWrite(1, "Patch output did not match the intended bytes; restoring verified original.")
			If _Crypt_HashFile($sBak, $CALG_SHA_256) = $bOriginalHash Then
				If Not FileCopy($sBak, $MyFileToPatch, $FC_OVERWRITE) Then LogWrite(1, "Rollback failed; original remains preserved at: " & $sBak)
			Else
				LogWrite(1, "Rollback skipped because the backup changed; preserve it for review: " & $sBak)
			EndIf
			Return
		EndIf
		$g_sPatchAttemptOutcome = "error"
		If Not _UpdatedBuildVerifyOutput($MyFileToPatch, $aUpdatedWriterProfile) Then Return
		If Not _CreativeCloudNativeVerifyOutput($MyFileToPatch) Then Return
		If Not _Photoshop2711VerifyOutput($MyFileToPatch) Then Return
		If Not _Premiere2652VerifyOutput($MyFileToPatch) Then Return
		If Not _Photoshop2800VerifyOutput($MyFileToPatch) Then Return
		If Not _MediaEncoder2700VerifyOutput($MyFileToPatch) Then Return
		If Not _Premiere2700VerifyOutput($MyFileToPatch) Then Return
		If Not _Illustrator3100VerifyOutput($MyFileToPatch) Then Return
		If Not _AfterEffects2700VerifyOutput($MyFileToPatch) Then Return
		If Not _InDesign216VerifyOutput($MyFileToPatch) Then Return
		If Not _InDesign2200VerifyOutput($MyFileToPatch) Then Return
		If Not _LightroomClassic160VerifyOutput($MyFileToPatch) Then Return
		If Not _LightroomClassic156VerifyOutput($MyFileToPatch) Then Return
		_SubProgressWrite(100)
		Sleep(100)

		If UBound($g_aHitPatternsThisFile) > 0 Then
		EndIf
		LogWrite(1, "File patched by GenP " & $g_Version & " + config " & $ConfigVerVar)

		_GetSystemNativeProcessorArchitecture($MyFileToPatch)

		Local $sMD5Patched = ""
		If $bEnableMD5 = 1 And $g_bCryptActive Then
			$sMD5Patched = StringTrimLeft(String(_Crypt_HashFile($MyFileToPatch, $CALG_MD5)), 2)
			LogWrite(1, "MD5 Checksum: " & $sMD5Patched & @CRLF)
		EndIf

		_QueueStateWrite($MyFileToPatch, _GetAppGroupName($MyFileToPatch), $sMD5Orig, $sMD5Patched, "Patched")
		$g_sPatchAttemptOutcome = "patched"

	Else
		If Not $g_bUxpHandledFile Then
			MemoWrite(@CRLF & "No patterns were found" & @CRLF & "---" & @CRLF & "or" & @CRLF & "---" & @CRLF & "file is already patched.")
			Sleep(100)
			LogWrite(1, "No patterns were found or file already patched." & @CRLF)

		EndIf
		If $g_sPatchAttemptOutcome = "" Then $g_sPatchAttemptOutcome = "no-pattern"
	EndIf
EndFunc

Func _PatchLargeFileWithPatterns($sFilePath)
	Local $sStartupBlock = _StartupPatchBlockReason($sFilePath)
	If $sStartupBlock <> "" Then
		LogWrite(1, $sStartupBlock)
		Return 0
	EndIf
	Local $LFP_CHUNK = 50 * 1024 * 1024
	Local $LFP_OVERLAP = 256

	Local $sFileName = StringRegExpReplace($sFilePath, "^.*\\", "")

	Local $sLowerPathToVerify = StringLower($sFilePath)
	Local $sLowerBaseName = StringLower($sFileName)

	If StringInStr($sLowerPathToVerify, "adobe premiere pro") > 0 Then
		If $sLowerBaseName = "lec.dll" Or $sLowerBaseName = "dynamic-torqnative.dll" Or StringRight($sLowerBaseName, 3) = ".js" Or (StringRight($sLowerBaseName, 5) = ".json" And $sLowerBaseName <> "manifest.json") Then
			Return 0
		EndIf
	Else
		If $sLowerBaseName = "manifest.json" Then
			Return 0
		EndIf
	EndIf

	LogWrite(1, "Checking File: " & $sFileName & " - using Default/Custom Patterns")
	MemoWrite(@CRLF & $sFilePath & @CRLF & "---" & @CRLF & "Preparing to Analyze" & @CRLF & "---" & @CRLF & "*****")

	Local $sExtLC = StringLower(StringRegExpReplace($sFileName, "^.*\.", ""))
	If $sExtLC = "exe" Then _ProcessCloseEx('"' & $sFileName & '"')

	Local $aPatNames
	If StringInStr($sSpecialFiles, $sFileName) Then
		Local $sRelPath = StringMid($sFilePath, StringLen($MyDefPath) + 2)
		Local $sPathKey = $sFileName & "|" & $sRelPath
		$aPatNames = IniReadArray($sINIPath, "CustomPatterns", $sPathKey, "")
		If $aPatNames[0] = "" Then
			Local $sPFRel = StringRegExpReplace($sFilePath, "(?i)^[A-Z]:\\Program Files( \(x86\))?\\", "")
			If $sPFRel <> $sFilePath Then
				$aPatNames = IniReadArray($sINIPath, "CustomPatterns", $sFileName & "|" & $sPFRel, "")
			EndIf
		EndIf
		If $aPatNames[0] = "" Then
			$aPatNames = IniReadArray($sINIPath, "CustomPatterns", $sFileName, "")
		EndIf
	Else
		$aPatNames = IniReadArray($sINIPath, "DefaultPatterns", "Values", "")
	EndIf

	If _IsLightroomClassic160($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "lightroom_classic.exe|" & (FileGetVersion($sFilePath) = "16.0.1.1" ? "16.0.1.1" : "16.0.0.13"), "")
	If StringRegExp($sFilePath, "(?i)\\Adobe Lightroom CC\\lightroom\.exe$") And FileGetVersion($sFilePath) = "10.0.0.0" Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "lightroom_cc.exe|10.0.0.0", "")
	If _IsLightroomClassic156($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "lightroom_classic.exe|15.6.0.2", "")
	If _IsPhotoshop2800($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "photoshop.exe|28.0.0.20", "")
	If _IsPhotoshop2711($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "photoshop.exe|27.11.0.26", "")
	If _IsPremiere2652($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "adobe premiere pro.exe|26.5.2.5", "")
	If _IsMediaEncoder2700($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "adobe media encoder.exe|27.0.0.72", "")
	If _IsPremiere2700($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "adobe premiere pro.exe|27.0.0.88", "")
	If _IsIllustrator3100($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "illustrator.exe|31.0.0.84", "")
	If _IsAfterEffects2700($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "afterfxlib.dll|27.0.0.78", "")
	If _IsInDesign216($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "public.dll|21.6.0.57", "")
	If _IsInDesign2200($sFilePath) Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", "public.dll|22.0.0.104", "")
	Local $sCC6111Key = _CC6111PatternKey($sFilePath)
	If $sCC6111Key <> "" Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", $sCC6111Key, "")
	Local $aUpdatedProfile = _UpdatedBuildProfile($sFilePath)
	If $aUpdatedProfile[0] <> "" Then $aPatNames = IniReadArray($sINIPath, "CustomPatterns", $aUpdatedProfile[0], "")
	Local $aPats[0][3]
	Local $aRegex[0]
	For $i = 0 To UBound($aPatNames) - 1
		Local $sName = StringStripWS($aPatNames[$i], 3)
		If $sName = "" Then ContinueLoop
		If $bEnableGood1 = 0 And StringLower($sName) = "good1" Then ContinueLoop
		If (StringLeft($sName, 5) = "AccOS" Or StringLeft($sName, 5) = "PimOS") And Not _CCOSNativeBuildSupported($sFilePath) Then ContinueLoop
		Local $sData = IniRead($sINIPath, "Patches", $sName, "")
		If Not StringInStr($sData, "|") Then ContinueLoop
		Local $aSplit = StringSplit($sData, "|")
		If UBound($aSplit) <> 3 Then ContinueLoop
		Local $sSearch = StringReplace($aSplit[1], '"', '')
		Local $sReplace = StringReplace($aSplit[2], '"', '')
		If StringLen($sSearch) <> StringLen($sReplace) Or Mod(StringLen($sSearch), 2) <> 0 Then
			MsgBox($MB_SYSTEMMODAL, "Error", "Large-file pattern length mismatch: " & $sName & @CRLF & $sSearch & @CRLF & $sReplace)
			Return -1
		EndIf
		Local $iN = UBound($aPats)
		ReDim $aPats[$iN + 1][3]
		$aPats[$iN][0] = $sName
		$aPats[$iN][1] = $sSearch
		$aPats[$iN][2] = $sReplace
		Local $sRgx = $sSearch
		For $iLen = 256 To 2 Step -2
			$sRgx = StringReplace($sRgx, _StringRepeat("??", $iLen / 2), "(.{" & $iLen & "})")
		Next
		ReDim $aRegex[$iN + 1]
		$aRegex[$iN] = $sRgx
	Next

	If UBound($aPats) = 0 Then
		LogWrite(1, "No patterns resolved for this file - skipping.")
		Return 0
	EndIf

	If _UpdatedBuildHasStaleBackup($sFilePath, $aUpdatedProfile) Then
		If Not _UpdatedBuildRefreshStaleBackup($sFilePath, $aUpdatedProfile) Then
			LogWrite(1, "Exact build: could not replace the stale backup; file and backup preserved: " & $sFilePath)
			Return -1
		EndIf
	EndIf
	Local $sBak = $sFilePath & ".bak"
	If FileExists($sBak) Then
		Local $sLiveHash = _PatchStatusMD5($sFilePath)
		Local $sBackupHash = _PatchStatusMD5($sBak)
		If $sLiveHash = "" Or $sBackupHash = "" Then
			LogWrite(1, "Could not verify the live file and backup; both preserved.")
			Return -1
		EndIf
		If $sLiveHash <> $sBackupHash Then
			; Exact-build preflight already validates both identities for these profiles.
			If $aUpdatedProfile[0] <> "" Then Return 0
			If _IsLightroomClassic160($sFilePath) Or _IsInDesign2200($sFilePath) Or _IsIllustrator3100($sFilePath) Or _IsPremiere2700($sFilePath) Or _IsAfterEffects2700($sFilePath) Or _IsPhotoshop2800($sFilePath) Or _IsPhotoshop2711($sFilePath) Or _IsPremiere2652($sFilePath) Or _IsInDesign216($sFilePath) Or _IsLightroomClassic156($sFilePath) Or _IsMediaEncoder2700($sFilePath) Then Return 0
			If $sBackupHash = StringLower(IniRead($patchStatesINI, "MD5_Original", $sFilePath, "")) And _
					$sLiveHash = StringLower(IniRead($patchStatesINI, "MD5_Patched", $sFilePath, "")) Then Return 0
			LogWrite(1, "Live file differs from the preserved backup and is not a recognized output; both preserved.")
			Return -1
		EndIf
	Else
		If Not FileCopy($sFilePath, $sBak) Then
			LogWrite(1, "Failed to create .bak (file in use?).")
			Return -1
		EndIf
	EndIf

	Local $iFileSize = FileGetSize($sBak)
	If $iFileSize <= 0 Then
		LogWrite(1, ".bak has zero size - aborting.")
		Return -1
	EndIf

	Local $hSrc = FileOpen($sBak, $FO_READ + $FO_BINARY)
	If $hSrc = -1 Then
		LogWrite(1, "Failed to open .bak for scanning.")
		Return -1
	EndIf

	Local $aReps[0][2]
	Local $aHitCounts[UBound($aPats)]
	For $i = 0 To UBound($aHitCounts) - 1
		$aHitCounts[$i] = 0
	Next

	Local $iSrcPos = 0
	Local $iLastPct = -1

	While $iSrcPos < $iFileSize
		FileSetPos($hSrc, $iSrcPos, 0)
		Local $bChunk = FileRead($hSrc, $LFP_CHUNK + $LFP_OVERLAP)
		Local $iChunkBytes = BinaryLen($bChunk)
		If $iChunkBytes = 0 Then ExitLoop

		Local $sHex = Hex($bChunk)
		Local $bIsLastChunk = ($iSrcPos + $iChunkBytes >= $iFileSize)
		Local $iCutoff = $LFP_CHUNK
		If $bIsLastChunk Then $iCutoff = $iChunkBytes

		For $iP = 0 To UBound($aPats) - 1
			Local $sRgx = $aRegex[$iP]
			Local $sReplaceTpl = $aPats[$iP][2]
			Local $iCharOff = 1
			While 1
				Local $aMatch = StringRegExp($sHex, $sRgx, 2, $iCharOff)
				If @error Then ExitLoop
				Local $iMatchEnd = @extended
				Local $sFullHit = $aMatch[0]
				Local $iLenHit = StringLen($sFullHit)
				Local $iMatchStart = $iMatchEnd - $iLenHit
				Local $iByteOffsetInChunk = ($iMatchStart - 1) / 2
				If Mod($iMatchStart - 1, 2) <> 0 Then
					$iCharOff = $iMatchStart + 1
					ContinueLoop
				EndIf

				If $iByteOffsetInChunk >= $iCutoff Then
					$iCharOff = $iMatchEnd
					ContinueLoop
				EndIf

				Local $sFinalRep = $sReplaceTpl
				If StringInStr($sReplaceTpl, "?") Then
					$sFinalRep = ""
					For $j = 1 To StringLen($sReplaceTpl)
						Local $cR = StringMid($sReplaceTpl, $j, 1)
						If $cR = "?" Then
							$sFinalRep &= StringMid($sFullHit, $j, 1)
						Else
							$sFinalRep &= $cR
						EndIf
					Next
				EndIf
				If StringUpper($sFinalRep) = StringUpper($sFullHit) Then
					$iCharOff = $iMatchEnd
					ContinueLoop
				EndIf

				Local $iAbsOff = $iSrcPos + $iByteOffsetInChunk
				Local $iN = UBound($aReps)
				ReDim $aReps[$iN + 1][2]
				$aReps[$iN][0] = $iAbsOff
				$aReps[$iN][1] = Binary("0x" & $sFinalRep)
				$aHitCounts[$iP] += 1

				$iCharOff = $iMatchEnd
			WEnd
		Next

		If $bIsLastChunk Then ExitLoop
		$iSrcPos += $LFP_CHUNK

		Local $iPct = Int(($iSrcPos / $iFileSize) * 50)
		If $iPct <> $iLastPct Then
			_SubProgressWrite($iPct)
			$iLastPct = $iPct
		EndIf
	WEnd
	FileClose($hSrc)

	Local $iTotal = UBound($aReps)
	For $i = 0 To UBound($aPats) - 1
		If $aHitCounts[$i] > 0 Then
			MemoWrite(@CRLF & $aPats[$i][0] & " - " & $aHitCounts[$i] & " hit(s)")
		EndIf
	Next

	If $iTotal = 0 Then
		LogWrite(1, "No patterns were found or file already patched." & @CRLF)
		Return 0
	EndIf
	; Matches are discovered in pattern order, but the writer consumes file order.
	_ArraySort($aReps, 0, 0, 0, 0)
	Local $aMerged[0][2]
	For $i = 0 To $iTotal - 1
		Local $iStart = $aReps[$i][0], $bNew = $aReps[$i][1]
		Local $iLast = UBound($aMerged) - 1
		If $iLast >= 0 Then
			Local $iLastEnd = $aMerged[$iLast][0] + BinaryLen($aMerged[$iLast][1])
			If $iStart < $iLastEnd Then
				Local $iOverlap = $iLastEnd - $iStart
				If $iOverlap > BinaryLen($bNew) Then $iOverlap = BinaryLen($bNew)
				If BinaryMid($aMerged[$iLast][1], $iStart - $aMerged[$iLast][0] + 1, $iOverlap) <> BinaryMid($bNew, 1, $iOverlap) Then
					LogWrite(1, "Conflicting large-file replacements rejected; live file and backup preserved.")
					Return -1
				EndIf
				If $iOverlap < BinaryLen($bNew) Then $aMerged[$iLast][1] = $aMerged[$iLast][1] & BinaryMid($bNew, $iOverlap + 1)
				ContinueLoop
			EndIf
		EndIf
		ReDim $aMerged[$iLast + 2][2]
		$aMerged[$iLast + 1][0] = $iStart
		$aMerged[$iLast + 1][1] = $bNew
	Next
	$aReps = $aMerged
	$iTotal = UBound($aReps)

	$hSrc = FileOpen($sBak, $FO_READ + $FO_BINARY)
	Local $hDst = FileOpen($sFilePath, $FO_OVERWRITE + $FO_BINARY)
	If $hSrc = -1 Or $hDst = -1 Then
		If $hSrc <> -1 Then FileClose($hSrc)
		If $hDst <> -1 Then FileClose($hDst)
		LogWrite(1, "Failed to open files for write phase. Restoring from .bak.")
		FileCopy($sBak, $sFilePath, 1)
		Return -1
	EndIf

	Local $iWritePos = 0
	Local $iRepIdx = 0
	Local $bWriteFailed = False
	$iLastPct = -1

	While $iWritePos < $iFileSize
		Local $iThisRead = $LFP_CHUNK
		Local $iScan = $iRepIdx
		While $iScan < UBound($aReps) And $aReps[$iScan][0] < $iWritePos + $iThisRead
			Local $iRepEnd = $aReps[$iScan][0] + BinaryLen($aReps[$iScan][1])
			If $iRepEnd > $iWritePos + $iThisRead Then $iThisRead = $iRepEnd - $iWritePos
			$iScan += 1
		WEnd

		Local $bChunk = FileRead($hSrc, $iThisRead)
		Local $iActual = BinaryLen($bChunk)
		If $iActual = 0 Then ExitLoop

		While $iRepIdx < UBound($aReps) And $aReps[$iRepIdx][0] < $iWritePos + $iActual
			Local $iLocal = $aReps[$iRepIdx][0] - $iWritePos
			Local $bRep = $aReps[$iRepIdx][1]
			Local $iRepLen = BinaryLen($bRep)

			Local $bBefore = Binary("")
			If $iLocal > 0 Then $bBefore = BinaryMid($bChunk, 1, $iLocal)
			Local $bAfter = BinaryMid($bChunk, $iLocal + $iRepLen + 1)
			$bChunk = $bBefore & $bRep & $bAfter
			$iRepIdx += 1
		WEnd

		If Not FileWrite($hDst, $bChunk) Then
			$bWriteFailed = True
			ExitLoop
		EndIf
		$iWritePos += $iActual

		Local $iPct = 50 + Int(($iWritePos / $iFileSize) * 50)
		If $iPct <> $iLastPct Then
			_SubProgressWrite($iPct)
			$iLastPct = $iPct
		EndIf
	WEnd
	FileClose($hSrc)
	FileClose($hDst)
	If $bWriteFailed Or $iWritePos <> $iFileSize Or $iRepIdx <> $iTotal Or FileGetSize($sFilePath) <> $iFileSize Then
		LogWrite(1, "Large-file output is incomplete; restoring the preserved original.")
		If Not FileCopy($sBak, $sFilePath, $FC_OVERWRITE) Then LogWrite(1, "Rollback failed; original remains preserved at: " & $sBak)
		Return -1
	EndIf
	If Not _UpdatedBuildVerifyOutput($sFilePath, $aUpdatedProfile) Then Return -1
	If Not _CreativeCloudNativeVerifyOutput($sFilePath) Then Return -1
	If Not _Photoshop2711VerifyOutput($sFilePath) Then Return -1
	If Not _Premiere2652VerifyOutput($sFilePath) Then Return -1
	If Not _Photoshop2800VerifyOutput($sFilePath) Then Return -1
	If Not _MediaEncoder2700VerifyOutput($sFilePath) Then Return -1
	If Not _Premiere2700VerifyOutput($sFilePath) Then Return -1
	If Not _Illustrator3100VerifyOutput($sFilePath) Then Return -1
	If Not _AfterEffects2700VerifyOutput($sFilePath) Then Return -1
	If Not _InDesign216VerifyOutput($sFilePath) Then Return -1
	If Not _InDesign2200VerifyOutput($sFilePath) Then Return -1
	If Not _LightroomClassic160VerifyOutput($sFilePath) Then Return -1
	If Not _LightroomClassic156VerifyOutput($sFilePath) Then Return -1

	LogWrite(1, $sFilePath)
	Local $sHitNames = ""
	For $i = 0 To UBound($aPats) - 1
		If $aHitCounts[$i] > 0 Then
			If $sHitNames <> "" Then $sHitNames &= ", "
			$sHitNames &= $aPats[$i][0]
		EndIf
	Next
	If $sHitNames <> "" Then
	EndIf
	LogWrite(1, "File patched by GenP " & $g_Version & " + config " & $ConfigVerVar)

	Local $sMD5Orig = ""
	Local $sMD5Patched = ""
	If $bEnableMD5 = 1 And $g_bCryptActive Then
		$sMD5Orig = StringTrimLeft(String(_Crypt_HashFile($sBak, $CALG_MD5)), 2)
		$sMD5Patched = StringTrimLeft(String(_Crypt_HashFile($sFilePath, $CALG_MD5)), 2)
		LogWrite(1, "MD5 Checksum: " & $sMD5Patched & @CRLF)
	EndIf

	_QueueStateWrite($sFilePath, _GetAppGroupName($sFilePath), $sMD5Orig, $sMD5Patched, "Patched")
	Return $iTotal
EndFunc

; Return codes:
;   1 = patched, 2 = already patched, 3 = manifest.json restored from backup,
;   0 = no UXP change applied (the caller may try generic patterns),
;  -2 = no verified UXP input/correction applies, file untouched (no-pattern),
;  -1 = failure that may need attention (read, backup, write, rollback,
;       verification or profile/output mismatch).
Func _UxpDecodeBytes($bData, ByRef $iEncoding)
	; UXP scripts are UTF-8. Decoding with the Windows ANSI code page corrupts
	; non-ASCII bytes on systems whose ACP is not UTF-8 (for example CP936).
	; Keep a lossless ANSI fallback for non-UTF-8 legacy content.
	$iEncoding = $SB_UTF8
	Local $sData = BinaryToString($bData, $iEncoding)
	If StringToBinary($sData, $iEncoding) <> $bData Then
		$iEncoding = $SB_ANSI
		$sData = BinaryToString($bData, $iEncoding)
	EndIf
	Return $sData
EndFunc

Func _PatchAdobeUXPComponent($sFilePath)
	Local $bPhotoshopNeural = _IsPhotoshop2800Neural($sFilePath)
	Local $bCcxSharedHome = StringRegExp($sFilePath, "(?i)\\Common Files\\Adobe\\UXP\\extensions\\com\.adobe\.ccx\.start-10\.16\.4\\js\\6\.js$")
	Local $bCcxSixJs = StringRegExp($sFilePath, "(?i)\\com\.adobe\.ccx\.start\\js\\6\.js$")
	Local $bPanelJs = StringRegExp($sFilePath, "(?i)\\com\.adobe\.unifiedpanel\\js\\524\.js$")
	Local $sFileName = StringLower(StringRegExpReplace($sFilePath, "^.*\\", ""))
	Local $bIsPremierePath = (StringInStr($sFilePath, "Premiere Pro") > 0)
	If $sFileName = "manifest.json" Then
		If Not $bIsPremierePath Then
			Return _RestoreManifestJsonIfBackupExists($sFilePath)
		EndIf
	EndIf
	If $bIsPremierePath And StringRight($sFileName, 3) = ".js" Then Return 0
	Local $iInputSize = FileGetSize($sFilePath)
	Local $hFile = FileOpen($sFilePath, 16)
	If $hFile = -1 Then
		LogWrite(1, "UXP correction rejected - input file could not be opened (in use or access denied?): " & $sFileName)
		Return -1
	EndIf
	Local $bData = FileRead($hFile)
	FileClose($hFile)
	If $iInputSize <= 0 Or BinaryLen($bData) <> $iInputSize Then
		LogWrite(1, "UXP correction failed - input file was empty or could not be read completely: " & $sFileName)
		Return -1
	EndIf
	Local $bInputHash = _Crypt_HashData($bData, $CALG_SHA_256)
	If BinaryLen($bInputHash) <> 32 Then
		LogWrite(1, "UXP correction failed - input hash could not be calculated: " & $sFileName)
		Return -1
	EndIf
	If StringRegExp($sFilePath, "(?i)\\Required\\UXP\\com\.adobe\.nfp\.gallery\\js\\143\.js$") And Not $bPhotoshopNeural Then Return -2
	Local $aExactUxp = _UpdatedBuildProfile($sFilePath)
	If _UpdatedBuildHasStaleBackup($sFilePath, $aExactUxp) Then
		If Not _UpdatedBuildRefreshStaleBackup($sFilePath, $aExactUxp) Then
			LogWrite(1, "UXP correction rejected - could not replace the stale exact-build backup: " & $sFileName)
			Return -1
		EndIf
	EndIf
	Local $bIsJs = StringRegExp($sFileName, "(?i)\.js$")
	Local $bIsJson = StringRegExp($sFileName, "(?i)\.json$")
	Local $iTextEncoding = $SB_UTF8
	Local $sData = _UxpDecodeBytes($bData, $iTextEncoding)
	Local $bPhotoshopHome = _IsPhotoshop2711Home($sFilePath) Or _IsPhotoshop2800Home($sFilePath) Or _IsPhotoshop281Home($sFilePath)
	Local $bVerifiedPhotoshopUXP = $bPhotoshopHome Or $bPhotoshopNeural Or $bCcxSharedHome
    Local $sVerifiedOriginal = "ACFF2276F1983451471B6FFE137C34625F09948873E0D22B50B215E66FCB0878"
    Local $sVerifiedPatched = "3F5C7FFAE61EB66207FD8740F13C455B8A0EE52908B78F91C6F5E65D1BA7AA75"
    If $bCcxSharedHome Then
        $sVerifiedOriginal = "1CC5AE84EC4681732F0E3283270B3754AFD2D0C130D3E21C27EF09191CFE3F39"
        $sVerifiedPatched = "A978669DD712492CFB642311FE3E9D715E49473478072DD78F8776E9EE9CE347"
    ElseIf $bPhotoshopNeural Then
        $sVerifiedOriginal = "4CD882A288E4D5FF3961879F2485450CDD8324B3ABFBF1942272FEFB87864439"
        $sVerifiedPatched = "42315B649A91602FCBEA1D5A513657F24B3732552F1B45E4F4C0517E2A407399"
    ElseIf _IsPhotoshop2800Home($sFilePath) Then
        $sVerifiedOriginal = "FD1BC42CD5BB5A341E707B0BB1938651B69225A1CD0A04A8AE25B272664FD27B"
        $sVerifiedPatched = "BD0FDA11CD4E12C38BB302DAC66F918607212E64116163AF32237A62F84921B4"
    ElseIf _IsPhotoshop281Home($sFilePath) Then
        $sVerifiedOriginal = "9A2AABEBC486F9C783894D599E506CE216539A1F9A2B43958C4AB4259EF1E22E"
        $sVerifiedPatched = "D64FDEEE654F029F9050BA62E4D49FA278BFBFBCC81C640431AAC953CAD9425F"
	EndIf
	Local $iApplied = 0
	Local $iAlready = 0
	Local $iTotal = 0
	If $bVerifiedPhotoshopUXP Then
		Local $sVerifiedInputHash = StringUpper(StringTrimLeft(String($bInputHash), 2))
		If $sVerifiedInputHash = $sVerifiedPatched Then
			If Not FileExists($sFilePath & ".bak") Or _VerifiedPatchFileHash($sFilePath & ".bak") <> $sVerifiedOriginal Then
				LogWrite(1, "UXP correction rejected - patched input has no valid original backup: " & $sFileName)
				Return -1
			EndIf
			Return 2
		EndIf
		If $sVerifiedInputHash <> $sVerifiedOriginal Then Return -2
		If FileExists($sFilePath & ".bak") Then
			If _VerifiedPatchFileHash($sFilePath & ".bak") <> $sVerifiedOriginal Then
				LogWrite(1, "UXP correction rejected - original backup does not match the reviewed payload: " & $sFileName)
				Return -1
			EndIf
		EndIf
		If $bPhotoshopNeural Then
			; The model service accepts compatible metadata without the rejected encoded VM constraint.
			$sData = StringReplace($sData, '&version=${await bl.getVMVersion()}', '', 0, 1)
		Else
			Local $sHomeNeedle = 'e.AppLicenseMode=(null==t?void 0:t.AppLicenseMode)||""'
			$sData = StringReplace($sData, $sHomeNeedle, 'e.AppLicenseMode="PAID"', 0, 1)
		EndIf
		If @extended <> 1 Then
			LogWrite(1, "UXP correction failed - expected original pattern was not found: " & $sFileName)
			Return -1
		EndIf
		$iApplied = 1
		$iTotal = 1
	EndIf
	If $bIsJson And $bIsPremierePath Then
		$iTotal += 1
		Local $sBefore = $sData
		$sData = StringRegExpReplace($sData, '(?i)"version"\s*:\s*"(\d+)\.([^"]+)"', '"version": "99.$2"')
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, '"version": "99.') Then
			$iAlready += 1
		EndIf
	EndIf
	If $bIsJs And Not $bVerifiedPhotoshopUXP Then
		Local $sBefore
		If $bCcxSixJs Then
			$iTotal += 1
			$sBefore = $sData
			$sData = StringReplace($sData, 'e.AppLicenseMode=(null==t?void 0:t.AppLicenseMode)||""', 'e.AppLicenseMode="PAID"', 0, 1)
			If $sData <> $sBefore Then
				$iApplied += 1
			ElseIf StringInStr($sData, 'e.AppLicenseMode="PAID"') Then
				$iAlready += 1
			EndIf
		ElseIf $bPanelJs Then
			$iTotal += 1
			$sBefore = $sData
			$sData = StringReplace($sData, 'this.appLicenseMode=t.AppLicenseMode||""', 'this.appLicenseMode="PAID"', 0, 1)
			If $sData <> $sBefore Then
				$iApplied += 1
			ElseIf StringInStr($sData, 'this.appLicenseMode="PAID"') Then
				$iAlready += 1
			EndIf
		Else
		$iTotal += 1
		$sBefore = $sData
		$sData = StringReplace($sData, 'e.AppLicenseMode=(null==t?void 0:t.AppLicenseMode)||""', 'e.AppLicenseMode="PAID"', 0, 1)
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, 'e.AppLicenseMode="PAID"') Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringReplace($sData, "RelationshipProfile", "XelationshipProfile")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, "XelationshipProfile") Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringRegExpReplace($sData, "get chicletData\(\)\{(?!return null;)", "get chicletData(){return null;")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, "get chicletData(){return null;") Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringRegExpReplace($sData, "get teamTrialChicletData\(\)\{(?!return null;)", "get teamTrialChicletData(){return null;")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, "get teamTrialChicletData(){return null;") Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringRegExpReplace($sData, "invokeUpgradePlan\(\)\s*\{(?!\s*return;)", "invokeUpgradePlan(){return;")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, "invokeUpgradePlan(){return;") Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringRegExpReplace($sData, "https://workflow(-stage)?\.licenses\.adobe\.com", "https://0.0.0.0")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, "https://0.0.0.0") Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringReplace($sData, "ENTITLEMENT_STATUS:{TRIAL:""TRIAL"",SUBSCRIPTION:""SUBSCRIPTION""", "ENTITLEMENT_STATUS:{TRIAL:""SUBSCRIPTION"",SUBSCRIPTION:""SUBSCRIPTION""")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, "ENTITLEMENT_STATUS:{TRIAL:""SUBSCRIPTION""") Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringReplace($sData, "setEntitlementStatus(t){e.entitlementStatus=t,", "setEntitlementStatus(t){e.entitlementStatus=""SUBSCRIPTION"",")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, "setEntitlementStatus(t){e.entitlementStatus=""SUBSCRIPTION"",") Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringRegExpReplace($sData, "(appEntitlementStatus:[^']*?)'DENIED'", "$1'SUBSCRIPTION'")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringRegExp($sData, "appEntitlementStatus:[^']*?'SUBSCRIPTION'") Then
			$iAlready += 1
		EndIf
		$iTotal += 1
		$sBefore = $sData
		$sData = StringReplace($sData, "return profile ? profile.appEntitlementStatus : ''", "return profile ? 'SUBSCRIPTION' : ''")
		If $sData <> $sBefore Then
			$iApplied += 1
		ElseIf StringInStr($sData, "return profile ? 'SUBSCRIPTION' : ''") Then
			$iAlready += 1
		EndIf
		EndIf
	EndIf
	If $iTotal > 0 Then
		Local $iNotApplicable = $iTotal - $iApplied - $iAlready
	EndIf
	If $iApplied = 0 Then
		If $iAlready > 0 Then Return 2
		Return 0
	EndIf
	Local $bExpectedData = StringToBinary($sData, $iTextEncoding)
	Local $bExpectedHash = _Crypt_HashData($bExpectedData, $CALG_SHA_256)
	If BinaryLen($bExpectedHash) <> 32 Or $bExpectedHash = $bInputHash Then
		LogWrite(1, "UXP correction failed - computed UXP content was invalid or unchanged: " & $sFileName)
		Return -1
	EndIf
	Local $sExpectedHashHex = StringUpper(StringTrimLeft(String($bExpectedHash), 2))
	If $bVerifiedPhotoshopUXP And $sExpectedHashHex <> $sVerifiedPatched Then
		LogWrite(1, "UXP correction failed - computed UXP output did not match the verified Photoshop profile: " & $sFileName)
		Return -1
	EndIf
	If $aExactUxp[0] <> "" Then
		If $sExpectedHashHex <> $aExactUxp[2] Then
			LogWrite(1, "UXP exact-build output differs from the verified profile; file preserved: " & $sFileName & _
					" (expected " & StringLeft($aExactUxp[2], 12) & "..., got " & StringLeft($sExpectedHashHex, 12) & "...)")
			Return -1
		EndIf
	EndIf
	Local $sBak = $sFilePath & ".bak"
	Local $bBackupHash = $bInputHash
	If FileExists($sBak) Then
		$bBackupHash = _Crypt_HashFile($sBak, $CALG_SHA_256)
		If BinaryLen($bBackupHash) <> 32 Then
			LogWrite(1, "UXP correction failed - could not hash the preserved original backup: " & $sFileName)
			Return -1
		EndIf
		If $bBackupHash <> $bInputHash Then
			Local $sRecordedPatched = IniRead($patchStatesINI, "MD5_Patched", $sFilePath, "")
			Local $sRecordedOriginal = IniRead($patchStatesINI, "MD5_Original", $sFilePath, "")
			Local $sInputMD5 = StringTrimLeft(String(_Crypt_HashData($bData, $CALG_MD5)), 2)
			If _VerifyBackupAgainstLedger($sFilePath, $sBak) <> 1 Or StringLen($sInputMD5) <> 32 Or _
					$sRecordedPatched = "" Or $sRecordedPatched = $sRecordedOriginal Or $sInputMD5 <> $sRecordedPatched Then
				LogWrite(1, "UXP correction rejected - differing live file and preserved backup are not a recognized pair: " & $sFileName)
				Return -1
			EndIf
		EndIf
	Else
		If Not FileCopy($sFilePath, $sBak) Then
			LogWrite(1, "UXP correction rejected - could not create original backup: " & $sFileName)
			Return -1
		EndIf
	EndIf
	If _Crypt_HashFile($sBak, $CALG_SHA_256) <> $bBackupHash Or _Crypt_HashFile($sFilePath, $CALG_SHA_256) <> $bInputHash Then
		LogWrite(1, "UXP correction rejected - input or backup changed before writing: " & $sFileName)
		Return -1
	EndIf
	FileSetAttrib($sFilePath, "-RHS")
	Local $hWrite = FileOpen($sFilePath, 18)
	If $hWrite = -1 Then
		LogWrite(1, "UXP patch write failed (access denied?): " & $sFileName)
		Return -1
	EndIf
	Local $bWriteOK = FileWrite($hWrite, $bExpectedData)
	FileClose($hWrite)
	If Not $bWriteOK Or FileGetSize($sFilePath) <> BinaryLen($bExpectedData) Or _Crypt_HashFile($sFilePath, $CALG_SHA_256) <> $bExpectedHash Then
		LogWrite(1, "UXP output did not match the intended bytes; restoring verified original: " & $sFileName)
		If _Crypt_HashFile($sBak, $CALG_SHA_256) = $bBackupHash Then
			If Not FileCopy($sBak, $sFilePath, $FC_OVERWRITE) Or _Crypt_HashFile($sFilePath, $CALG_SHA_256) <> $bBackupHash Then _
					LogWrite(1, "UXP rollback failed; original remains preserved at: " & $sBak)
		Else
			LogWrite(1, "UXP rollback skipped because the backup changed; preserve it for review: " & $sBak)
		EndIf
		Return -1
	EndIf
	Local $sMD5Orig = "", $sMD5New = ""
	If $g_bCryptActive Then
		$sMD5Orig = StringTrimLeft(String(_Crypt_HashFile($sBak, $CALG_MD5)), 2)
		$sMD5New = StringTrimLeft(String(_Crypt_HashFile($sFilePath, $CALG_MD5)), 2)
	EndIf
	_QueueStateWrite($sFilePath, "", $sMD5Orig, $sMD5New, "Patched")
	Return 1
EndFunc

Func _AutoUnpackIfRuntimeInstaller($sFilePath)
	Local $bIsAE = StringRegExp($sFilePath, "(?i)\\Adobe After Effects [^\\]+\\")
	Local $bIsPPro = StringRegExp($sFilePath, "(?i)\\Adobe Premiere Pro [^\\]+\\")
	If Not ($bIsAE Or $bIsPPro) Then Return True

	Local $aRootMatch = StringRegExp($sFilePath, "(?i)^(.*?\\Adobe (?:After Effects|Premiere Pro)[^\\]*\\)", 1)
	If IsArray($aRootMatch) Then
		Local $sRoot = $aRootMatch[0]
		Local $sExe = ""
		If $bIsAE Then
			If FileExists($sRoot & "Support Files\AfterFX.exe") Then
				$sExe = $sRoot & "Support Files\AfterFX.exe"
			ElseIf FileExists($sRoot & "AfterFX.exe") Then
				$sExe = $sRoot & "AfterFX.exe"
			ElseIf FileExists($sRoot & "Support Files\AfterFX (Beta).exe") Then
				$sExe = $sRoot & "Support Files\AfterFX (Beta).exe"
			ElseIf FileExists($sRoot & "AfterFX (Beta).exe") Then
				$sExe = $sRoot & "AfterFX (Beta).exe"
			EndIf
		Else
			If FileExists($sRoot & "Adobe Premiere Pro.exe") Then
				$sExe = $sRoot & "Adobe Premiere Pro.exe"
			ElseIf FileExists($sRoot & "Adobe Premiere Pro (Beta).exe") Then
				$sExe = $sRoot & "Adobe Premiere Pro (Beta).exe"
			EndIf
		EndIf
		If $sExe <> "" Then
			Local $aVer = _GetAfterFXVersion($sExe)
			Local $sExeNameOnly = StringRegExpReplace($sExe, "^.*\\", "")
			LogWrite(1, "Auto-unpack version check: " & $sExeNameOnly & " = v" & $aVer[0] & "." & $aVer[1])

		Else
			LogWrite(1, "Auto-unpack version check: could not locate app exe in " & $sRoot & " - defaulting to unpack")
		EndIf
	EndIf

	If Not FileExists($sFilePath) Then
		Return False
	EndIf

	If Not IsUPXPacked($sFilePath) Then
		LogWrite(1, "Auto-unpack not required - file is already unpacked; moving on to patching")
		Return True
	EndIf

	Local $upxPath = @ScriptDir & "\upx.exe"
	If Not FileExists($upxPath) Then
		FileInstall("upx.exe", $upxPath, 1)
		If Not FileExists($upxPath) Then
			LogWrite(1, "Auto-unpack failed: upx.exe could not be extracted.")
			Return False
		EndIf
	EndIf

	If Not PatchUPXHeader($sFilePath) Then
		LogWrite(1, "Auto-unpack failed: UPX header patch step failed.")
		Return False
	EndIf

	Local $iResult = RunWait('"' & $upxPath & '" -d "' & $sFilePath & '"', "", @SW_HIDE)

	If $iResult = 0 Then
		If FileExists($sFilePath & ".bak") Then FileDelete($sFilePath & ".bak")
		LogWrite(1, "Auto-unpack succeeded - file unpacked; moving on to patching")
		Return True
	ElseIf $iResult = 2 Then
		If FileExists($sFilePath & ".bak") Then FileDelete($sFilePath & ".bak")
		LogWrite(1, "Auto-unpacked failed - file already unpacked; moving on to patching")
		Return True
	Else
		LogWrite(1, "Critical Error - UPX failed with code " & $iResult)
		If FileExists($sFilePath & ".bak") Then
			FileCopy($sFilePath & ".bak", $sFilePath, 1)
			FileDelete($sFilePath & ".bak")
		EndIf
		Return False
	EndIf
EndFunc

Func FindRuntimeInstallerFiles()
	If Not FileExists($MyDefPath) Or Not StringInStr(FileGetAttrib($MyDefPath), "D") Then
		_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
		MemoWrite("Error: Invalid Path: " & $MyDefPath)
		LogWrite(1, "Error: Invalid Path: " & $MyDefPath)
		Local $empty[0]
		ToggleLog(1)
		Return $empty
	EndIf

	Local $tRuntimePaths = IniReadSection($sINIPath, "RuntimeInstallers")
	Local $dllPaths[0]

	If @error Or $tRuntimePaths[0][0] = 0 Then
		_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
		Local $sWhy = _ConfigHealthProblem()
		If $sWhy = "" Then $sWhy = "The [RuntimeInstallers] section is missing or empty in config.ini."
		MemoWrite("Runtime installers: " & $sWhy)
		LogWrite(1, "Runtime installers: " & StringReplace($sWhy, @CRLF, " "))
		Local $empty[0]
		ToggleLog(1)
		Return $empty
	EndIf

	ReDim $dllPaths[$tRuntimePaths[0][0]]
	For $i = 1 To $tRuntimePaths[0][0]
		Local $relativePath = StringReplace($tRuntimePaths[$i][1], '"', "")
		If StringLeft($relativePath, 1) = "\" Then $relativePath = StringTrimLeft($relativePath, 1)
		$dllPaths[$i - 1] = StringRegExpReplace($MyDefPath & "\" & $relativePath, "\\\\+", "\\")
	Next

	Local $foundFiles[0]
	For $basePath In $dllPaths
		If StringStripWS($basePath, 3) = "" Then ContinueLoop
		Local $pathParts = StringSplit($basePath, "\", 1)
		Local $searchDir = ""
		For $i = 1 To $pathParts[0] - 1
			If StringInStr($pathParts[$i], "*") Then
				$searchDir = StringTrimRight($searchDir, 1)
				Local $searchPattern = StringReplace($pathParts[$i], "*", "*")
				Local $subPath = StringMid($basePath, StringInStr($basePath, $pathParts[$i]) + StringLen($pathParts[$i]))
				Local $HSEARCH = FileFindFirstFile($searchDir & "\" & $searchPattern)
				If $HSEARCH = -1 Then
					ContinueLoop
				EndIf
				While 1
					Local $folder = FileFindNextFile($HSEARCH)
					If @error Then ExitLoop
					Local $fullPath = $searchDir & "\" & $folder & $subPath
					$fullPath = StringRegExpReplace($fullPath, "\\\\+", "\\")
					If FileExists($fullPath) And StringStripWS($fullPath, 3) <> "" Then
						_ArrayAdd($foundFiles, $fullPath)
					EndIf
				WEnd
				FileClose($HSEARCH)
				ExitLoop
			Else
				$searchDir &= $pathParts[$i] & "\"
			EndIf
		Next

		If Not StringInStr($basePath, "*") Then
			If FileExists($basePath) And StringStripWS($basePath, 3) <> "" Then
				_ArrayAdd($foundFiles, $basePath)
			EndIf
		EndIf
	Next

	If UBound($foundFiles) > 0 Then
		$foundFiles = _ArrayUnique($foundFiles, 0, 0, 0, 0)
	EndIf

	Return $foundFiles
EndFunc

Func UnpackRuntimeInstallers()
	MemoWrite("Scanning for RuntimeInstaller.dll files...")
	Local $foundFiles = FindRuntimeInstallerFiles()

	If UBound($foundFiles) = 0 Then
		_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
		MemoWrite("No file(s) found at: " & $MyDefPath)
		LogWrite(1, "No file(s) found at: " & $MyDefPath)
		ToggleLog(1)
		Return
	EndIf

	Local $selectedFiles = RuntimeDllSelectionGUI($foundFiles, "Unpack")

	If Not IsArray($selectedFiles) Or UBound($selectedFiles) = 0 Then
		_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
		MemoWrite("No RuntimeInstaller.dll files selected to unpack.")
		LogWrite(1, "No files selected to unpack.")
		ToggleLog(1)
		Return
	EndIf

	Local $upxPath = @ScriptDir & "\upx.exe"
	If Not FileExists($upxPath) Then
		FileInstall("upx.exe", $upxPath, 1)
		If Not FileExists($upxPath) Then
			_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
			MemoWrite("Error: Failed to extract upx.exe to " & $upxPath)
			LogWrite(1, "Error: Failed to extract upx.exe.")
			ToggleLog(1)
			Return
		EndIf
	EndIf

	MemoWrite("Unpacking " & UBound($selectedFiles) & " file(s)...")
	LogWrite(1, "Unpacking " & UBound($selectedFiles) & " file(s):")
	Local $successCount = 0

	For $file In $selectedFiles
		$file = StringStripWS($file, 3)
		If $file = "" Or Not FileExists($file) Then
			MemoWrite("Skipping invalid or missing file: " & $file)
			LogWrite(1, "Skipping invalid or missing file: " & $file)
			ContinueLoop
		EndIf

		LogWrite(1, "Processing: " & $file)

		If Not IsUPXPacked($file) Then
			MemoWrite("Skipped: " & $file & " is not a UPX-packed file.")
			LogWrite(1, "Skipped: " & $file & " is not a UPX-packed file.")
			ContinueLoop
		EndIf

		If Not PatchUPXHeader($file) Then
			MemoWrite("Failed to patch UPX headers for: " & $file)
			LogWrite(1, "Failed to patch UPX headers for: " & $file)
			ContinueLoop
		EndIf

		Local $iResult = RunWait('"' & $upxPath & '" -d "' & $file & '"', "", @SW_HIDE)
		If $iResult = 0 Then
			MemoWrite("Successfully unpacked: " & $file)
			LogWrite(1, "Successfully unpacked: " & $file)
			$successCount += 1
			Local $sBackupPath = $file & ".bak"
			If FileExists($sBackupPath) Then
				FileDelete($sBackupPath)
			EndIf
		Else
			MemoWrite("Failed to unpack: " & $file & " (UPX error code: " & $iResult & ")")
			LogWrite(1, "Failed to unpack: " & $file & " (UPX error code: " & $iResult & ")")
			Local $sBackupPath = $file & ".bak"
			If FileExists($sBackupPath) Then
				FileCopy($sBackupPath, $file, 1)
				FileDelete($sBackupPath)
				MemoWrite("Restored original file from backup: " & $file)
				LogWrite(1, "Restored original file from backup: " & $file)
			EndIf
		EndIf
	Next

	If FileExists($upxPath) Then
		If FileDelete($upxPath) Then
			MemoWrite("Deleted upx.exe from " & $upxPath & ".")
		Else
			MemoWrite("Warning: Failed to delete upx.exe from " & $upxPath & ".")
			LogWrite(1, "Warning: Failed to delete upx.exe from " & $upxPath & ".")
		EndIf
	EndIf

	MemoWrite("Unpack completed. Successfully unpacked " & $successCount & " file(s).")
	LogWrite(1, "Unpack process completed.")

	If $successCount > 0 Then
		LogWrite(1, $successCount & " file(s) successfully unpacked and can now be patched.")
	EndIf

	ToggleLog(1)
EndFunc

Func IsUPXPacked($sFilePath)
	Local $hFile = FileOpen($sFilePath, 16)
	If $hFile = -1 Then
		LogWrite(1, "Error: Failed to open file for UPX check: " & $sFilePath)
		Return False
	EndIf

	Local $bData = FileRead($hFile)
	FileClose($hFile)
	If @error Then
		LogWrite(1, "Error: Failed to read file for UPX check: " & $sFilePath)
		Return False
	EndIf

	Local $sHexData = String($bData)
	If StringInStr($sHexData, "55505821") Or StringInStr($sHexData, "007465787400") Or StringInStr($sHexData, "746578743100") Then
		Return True
	EndIf

	Return False
EndFunc

Func PatchUPXHeader($sFilePath)
	Local Const $sUPX0 = "005550583000"
	Local Const $sUPX1 = "555058310000"

	Local $aCustomHeaders1 = ["007465787400"]
	Local $aCustomHeaders2 = ["746578743100"]

	Local $sBackupPath = $sFilePath & ".bak"
	If Not FileCopy($sFilePath, $sBackupPath, 1) Then
		MemoWrite("Error: Failed to create backup for: " & $sFilePath)
		LogWrite(1, "Error: Failed to create backup for: " & $sFilePath)
		Return False
	EndIf

	Local $hFile = FileOpen($sFilePath, 16)
	If $hFile = -1 Then
		MemoWrite("Error: Failed to open file for patching: " & $sFilePath)
		LogWrite(1, "Error: Failed to open file for patching: " & $sFilePath)
		Return False
	EndIf
	Local $bData = FileRead($hFile)
	FileClose($hFile)
	If @error Then
		MemoWrite("Error: Failed to read file for patching: " & $sFilePath)
		LogWrite(1, "Error: Failed to read file for patching: " & $sFilePath)
		Return False
	EndIf

	Local $sHexData = String($bData)
	Local $bModified = False

	For $sHeader In $aCustomHeaders1
		If StringInStr($sHexData, $sHeader) Then
			$sHexData = StringReplace($sHexData, $sHeader, $sUPX0)
			$bModified = True
			ExitLoop
		EndIf
	Next

	For $sHeader In $aCustomHeaders2
		If StringInStr($sHexData, $sHeader) Then
			$sHexData = StringReplace($sHexData, $sHeader, $sUPX1)
			$bModified = True
			ExitLoop
		EndIf
	Next

	If Not $bModified Then
		MemoWrite("No custom UPX headers found in: " & $sFilePath)
		FileDelete($sBackupPath)
		Return True
	EndIf

	Local $bModifiedData = Binary("0x" & StringMid($sHexData, 3))
	Local $hFileWrite = FileOpen($sFilePath, 18)
	If $hFileWrite = -1 Then
		MemoWrite("Error: Failed to open file for writing: " & $sFilePath)
		LogWrite(1, "Error: Failed to open file for writing: " & $sFilePath)
		FileCopy($sBackupPath, $sFilePath, 1)
		FileDelete($sBackupPath)
		Return False
	EndIf
	FileWrite($hFileWrite, $bModifiedData)
	FileClose($hFileWrite)
	If @error Then
		MemoWrite("Error: Failed to write patched data to: " & $sFilePath)
		LogWrite(1, "Error: Failed to write patched data to: " & $sFilePath)
		FileCopy($sBackupPath, $sFilePath, 1)
		FileDelete($sBackupPath)
		Return False
	EndIf

	MemoWrite("Successfully patched UPX headers in: " & $sFilePath)
	Return True
EndFunc

Func RuntimeDllSelectionGUI($foundFiles, $operation)
	If Not FileExists($MyDefPath) Or Not StringInStr(FileGetAttrib($MyDefPath), "D") Then
		_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
		MemoWrite("Error: Invalid Path: " & $MyDefPath)
		LogWrite(1, "Error: Invalid Path: " & $MyDefPath)
		ToggleLog(1)
		Return ""
	EndIf
	If UBound($foundFiles) = 0 Then
		_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
		MemoWrite("No RuntimeInstaller.dll files found to unpack.")
		LogWrite(1, "No RuntimeInstaller.dll files found to unpack.")
		ToggleLog(1)
		Return ""
	EndIf

	Local $aMainPos = WinGetPos($MyhGUI)
	Local $iPopupX = $aMainPos[0] + ($aMainPos[2] - 500) / 2
	Local $iPopupY = $aMainPos[1] + ($aMainPos[3] - 400) / 2
	Local $hGUI = GUICreate("Unpack RuntimeInstaller", 500, 400, $iPopupX, $iPopupY)
	Local $hSelectAll = GUICtrlCreateCheckbox("Select All", 10, 10)
	Local $hTreeView = GUICtrlCreateTreeView(10, 40, 480, 300, BitOR($TVS_CHECKBOXES, $TVS_HASBUTTONS, $TVS_HASLINES, $TVS_LINESATROOT))
	Local $hOkButton = GUICtrlCreateButton("OK", 200, 350, 100, 30)
	GUISetState(@SW_SHOW)

	Local $defPathClean = StringStripWS($MyDefPath, 3)
	If StringRight($defPathClean, 1) = "\" Then
		$defPathClean = StringTrimRight($defPathClean, 1)
	EndIf
	Local $defPathParts = StringSplit($defPathClean, "\", 1)
	Local $defPathDepth = $defPathParts[0]

	Local $appNodes = ObjCreate("Scripting.Dictionary")
	For $file In $foundFiles
		Local $fileClean = StringRegExpReplace($file, "\\\\+", "\\")
		Local $fileParts = StringSplit($fileClean, "\", 1)
		Local $appName = "Unknown"
		If $fileParts[0] >= $defPathDepth + 1 Then
			$appName = $fileParts[$defPathDepth + 1]
		Else
			LogWrite(1, "Warning: Short path used in config, using Unknown for: " & $fileClean)
		EndIf
		If Not $appNodes.Exists($appName) Then
			Local $hAppNode = GUICtrlCreateTreeViewItem($appName, $hTreeView)
			$appNodes($appName) = $hAppNode
			_GUICtrlTreeView_SetChecked($hTreeView, $hAppNode, False)
		EndIf
		Local $hItem = GUICtrlCreateTreeViewItem($fileClean, $appNodes($appName))
		_GUICtrlTreeView_SetChecked($hTreeView, $hItem, False)
	Next

	Global $prevStates = ObjCreate("Scripting.Dictionary")
	Global $ghTreeView = $hTreeView
	Local $hItem = _GUICtrlTreeView_GetFirstItem($hTreeView)
	While $hItem <> 0
		Local $itemText = _GUICtrlTreeView_GetText($hTreeView, $hItem)
		If _GUICtrlTreeView_GetChildCount($hTreeView, $hItem) > 0 Then
			$prevStates($itemText) = False
		EndIf
		$hItem = _GUICtrlTreeView_GetNext($hTreeView, $hItem)
	WEnd
	AdlibRegister("CheckParentCheckboxes", 100)

	Local $bPaused = False
	While 1
		Local $nMsg = GUIGetMsg()
		Switch $nMsg
			Case $GUI_EVENT_CLOSE
				AdlibUnRegister("CheckParentCheckboxes")
				GUIDelete($hGUI)
				MemoWrite("RuntimeInstaller unpacking cancelled.")
				LogWrite(1, "RuntimeInstaller unpacking cancelled.")
				Return ""
			Case $hSelectAll
				AdlibUnRegister("CheckParentCheckboxes")
				Local $checkedState = (GUICtrlRead($hSelectAll) = $GUI_CHECKED)
				Local $hItem = _GUICtrlTreeView_GetFirstItem($hTreeView)
				While $hItem <> 0
					_GUICtrlTreeView_SetChecked($hTreeView, $hItem, $checkedState)
					Local $itemText = _GUICtrlTreeView_GetText($hTreeView, $hItem)
					If _GUICtrlTreeView_GetChildCount($hTreeView, $hItem) > 0 Then
						$prevStates($itemText) = $checkedState
					EndIf
					$hItem = _GUICtrlTreeView_GetNext($hTreeView, $hItem)
				WEnd
				AdlibRegister("CheckParentCheckboxes", 100)
			Case $hOkButton
				AdlibUnRegister("CheckParentCheckboxes")
				Local $selectedFiles[0]
				Local $hItem = _GUICtrlTreeView_GetFirstItem($hTreeView)
				While $hItem <> 0
					Local $itemText = _GUICtrlTreeView_GetText($hTreeView, $hItem)
					Local $isChecked = _GUICtrlTreeView_GetChecked($hTreeView, $hItem)
					If $isChecked And StringInStr($itemText, "RuntimeInstaller.dll") Then
						_ArrayAdd($selectedFiles, $itemText)
					EndIf
					$hItem = _GUICtrlTreeView_GetNext($hTreeView, $hItem)
				WEnd
				GUIDelete($hGUI)
				If UBound($selectedFiles) = 0 Then
					_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
					MemoWrite("No RuntimeInstaller.dll files selected to unpack.")
					LogWrite(1, "No RuntimeInstaller.dll files selected to unpack.")
					ToggleLog(1)
					Return ""
				EndIf
				_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
				Return $selectedFiles
			Case $GUI_EVENT_PRIMARYDOWN
				Local $aCursor = GUIGetCursorInfo($hGUI)
				If IsArray($aCursor) And $aCursor[4] = $hTreeView Then
					If Not $bPaused Then
						AdlibUnRegister("CheckParentCheckboxes")
						$bPaused = True
					EndIf
				EndIf
			Case Else
				If $bPaused Then
					AdlibRegister("CheckParentCheckboxes", 100)
					$bPaused = False
				EndIf
		EndSwitch
	WEnd
EndFunc

Func _FinalisePatchRun()
	_RefreshLog()
	_ReloadAdobeNow()
	_SuppressCCTutorials()
	_LogBetaRunNotice()
	_LogLightroomCloudNotice()
	_RefreshLog()
EndFunc
