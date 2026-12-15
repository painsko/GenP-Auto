#include-once
; GenP-Auto engine module: plugin/preset migration rules, planning and execution.
; Moved 1:1 from the former monolith; behavior unchanged.

Func _MigrateAppInfo($sSAP)
	Local $a[4]
	Switch StringUpper($sSAP)
		Case "AEFT"
			$a[0] = "After Effects"
			$a[1] = "Adobe After Effects "
			$a[2] = "Support Files\AfterFX.exe"
			$a[3] = 2000
			Return $a
		Case "PHSP"
			$a[0] = "Photoshop"
			$a[1] = "Adobe Photoshop "
			$a[2] = "Photoshop.exe"
			$a[3] = 1999
			Return $a
		Case "PPRO"
			$a[0] = "Premiere Pro"
			$a[1] = "Adobe Premiere Pro "
			$a[2] = "Adobe Premiere Pro.exe"
			$a[3] = 2000
			Return $a
		Case "AME"
			$a[0] = "Media Encoder"
			$a[1] = "Adobe Media Encoder "
			$a[2] = "Adobe Media Encoder.exe"
			$a[3] = 2000
			Return $a
		Case "AUDT"
			$a[0] = "Audition"
			$a[1] = "Adobe Audition "
			$a[2] = "Adobe Audition.exe"
			$a[3] = 2000
			Return $a
		Case "ILST"
			$a[0] = "Illustrator"
			$a[1] = "Adobe Illustrator "
			$a[2] = "Support Files\Contents\Windows\Illustrator.exe"
			$a[3] = 1996
			Return $a
		Case "IDSN"
			$a[0] = "InDesign"
			$a[1] = "Adobe InDesign "
			$a[2] = "InDesign.exe"
			$a[3] = 2005
			Return $a
		Case "LTRM"
			$a[0] = "Lightroom Classic"
			$a[1] = "Adobe Lightroom Classic"
			$a[2] = "Lightroom.exe"
			$a[3] = 0
			Return $a
	EndSwitch
	Local $aEmpty[0]
	Return $aEmpty
EndFunc

Func _MigrateMajor($sVersion)
	Local $a = StringSplit($sVersion, ".")
	If $a[0] < 1 Then Return 0
	Return Number($a[1])
EndFunc

Func _MigrateMajorMinor($sVersion)
	Local $a = StringSplit($sVersion, ".")
	If $a[0] < 1 Then Return "0.0"
	If $a[0] < 2 Then Return Number($a[1]) & ".0"
	Return Number($a[1]) & "." & Number($a[2])
EndFunc

Func _MigrateBaseName($sPath)
	Local $iPos = StringInStr($sPath, "\", 0, -1)
	If $iPos = 0 Then Return $sPath
	Return StringMid($sPath, $iPos + 1)
EndFunc

Func _MigrateDirOf($sPath)
	Local $iPos = StringInStr($sPath, "\", 0, -1)
	If $iPos <= 1 Then Return ""
	Return StringLeft($sPath, $iPos - 1)
EndFunc

Func _MigrateMakeDir($sDir)
	If $sDir = "" Or FileExists($sDir) Then Return True
	Local $sClean = StringReplace($sDir, "/", "\")
	Local $aParts = StringSplit($sClean, "\", 2)
	If UBound($aParts) = 0 Then Return False
	Local $sCur = ""
	For $i = 0 To UBound($aParts) - 1
		If $i = 0 Then
			$sCur = $aParts[0]
			If StringLen($sCur) = 2 And StringRight($sCur, 1) = ":" Then $sCur &= "\"
		Else
			$sCur &= "\" & $aParts[$i]
		EndIf
		If Not FileExists($sCur) Then
			If Not DirCreate($sCur) Then Return False
		EndIf
	Next
	Return FileExists($sDir)
EndFunc

Func _MigratePipeHas($sPipe, $sName)
	If $sPipe = "" Or $sName = "" Then Return False
	Return StringInStr(StringLower($sPipe), "|" & StringLower($sName) & "|") > 0
EndFunc

Func _MigrateSameContent($sA, $sB)
	If Not FileExists($sA) Or Not FileExists($sB) Then Return False
	If FileGetSize($sA) <> FileGetSize($sB) Then Return False
	Local $sAHash = _DiagnosticSHA256($sA)
	Local $sBHash = _DiagnosticSHA256($sB)
	If $sAHash = "" Or $sBHash = "" Or $sAHash = "Unavailable" Or $sBHash = "Unavailable" Then Return False
	Return $sAHash = $sBHash
EndFunc

Func _MigratePlanAdd(ByRef $aPlan, $sAction, $sSource, $sDest, $sCategory, $sDetail, $iSize = 0)
	Local $iRow = UBound($aPlan)
	ReDim $aPlan[$iRow + 1][6]
	$aPlan[$iRow][0] = $sAction
	$aPlan[$iRow][1] = $sSource
	$aPlan[$iRow][2] = $sDest
	$aPlan[$iRow][3] = $sCategory
	$aPlan[$iRow][4] = $sDetail
	$aPlan[$iRow][5] = $iSize
EndFunc

Func _MigratePlanFile(ByRef $aPlan, $sSrc, $sDst, $sCategory)
	If Not FileExists($sSrc) Then Return
	Local $iSize = FileGetSize($sSrc)
	Local $sKey = StringLower($sDst)
	If IsObj($g_mMigratePlannedDest) And $g_mMigratePlannedDest.Exists($sKey) Then
		_MigratePlanAdd($aPlan, "SKIP_NEWER", $sSrc, $sDst, $sCategory, "destination is provided by a newer version", $iSize)
		Return
	EndIf
	If Not FileExists($sDst) Then
		_MigratePlanAdd($aPlan, "COPY", $sSrc, $sDst, $sCategory, "new", $iSize)
		If IsObj($g_mMigratePlannedDest) Then $g_mMigratePlannedDest.Item($sKey) = $sSrc
		Return
	EndIf
	If FileGetSize($sDst) = $iSize And _MigrateSameContent($sSrc, $sDst) Then
		_MigratePlanAdd($aPlan, "SKIP_IDENTICAL", $sSrc, $sDst, $sCategory, "identical", $iSize)
		Return
	EndIf
	Local $sSrcTime = FileGetTime($sSrc, 0, 1)
	Local $sDstTime = FileGetTime($sDst, 0, 1)
	If Number($sDstTime) >= Number($sSrcTime) Then
		_MigratePlanAdd($aPlan, "SKIP_NEWER", $sSrc, $sDst, $sCategory, "destination is same age or newer", $iSize)
	Else
		_MigratePlanAdd($aPlan, "BACKUP_COPY", $sSrc, $sDst, $sCategory, "source is newer; existing file will be backed up", $iSize)
		If IsObj($g_mMigratePlannedDest) Then $g_mMigratePlannedDest.Item($sKey) = $sSrc
	EndIf
EndFunc

Func _MigrateAddTree(ByRef $aPlan, $sSourceRoot, $sDestRoot, $sCategory, $sSkipTopPipe, $sSkipNamesPipe)
	If Not FileExists($sSourceRoot) Then Return
	Local $sSourceClean = StringRegExpReplace($sSourceRoot, "\\+$", "")
	Local $sDestClean = StringRegExpReplace($sDestRoot, "\\+$", "")
	Local $aTop = _FileListToArray($sSourceClean, "*", 0)
	If Not @error Then
		For $i = 1 To $aTop[0]
			If _MigratePipeHas($sSkipTopPipe, $aTop[$i]) Then
				_MigratePlanAdd($aPlan, "SKIP_BUILTIN", $sSourceClean & "\" & $aTop[$i], $sDestClean & "\" & $aTop[$i], $sCategory, "built-in entry (not migrated)")
			EndIf
		Next
	EndIf
	Local $aFiles = _FileListToArrayRec($sSourceClean, "*", $FLTAR_FILES, $FLTAR_RECUR, $FLTAR_NOSORT, $FLTAR_RELPATH)
	If @error Then Return
	For $i = 1 To $aFiles[0]
		Local $sRel = $aFiles[$i]
		Local $aParts = StringSplit($sRel, "\", 2)
		Local $sTop = ""
		If UBound($aParts) > 0 Then $sTop = $aParts[0]
		If _MigratePipeHas($sSkipTopPipe, $sTop) Then ContinueLoop
		Local $sBase = _MigrateBaseName($sRel)
		If _MigratePipeHas($sSkipNamesPipe, $sBase) Then
			_MigratePlanAdd($aPlan, "SKIP_BUILTIN", $sSourceClean & "\" & $sRel, $sDestClean & "\" & $sRel, $sCategory, "built-in file (not migrated)")
			ContinueLoop
		EndIf
		If StringInStr(StringLower($sBase), ".genp-backup-") > 0 Then
			_MigratePlanAdd($aPlan, "SKIP_BUILTIN", $sSourceClean & "\" & $sRel, $sDestClean & "\" & $sRel, $sCategory, "previous GenP migration backup (not migrated)")
			ContinueLoop
		EndIf
		_MigratePlanFile($aPlan, $sSourceClean & "\" & $sRel, $sDestClean & "\" & $sRel, $sCategory)
	Next
EndFunc

Func _MigrateAddChildTrees(ByRef $aPlan, $sOldParent, $sNewParent, $sChildName, $sCategory)
	If Not FileExists($sOldParent) Then Return
	Local $aDirs = _FileListToArray($sOldParent, "*", 2)
	If @error Then Return
	For $i = 1 To $aDirs[0]
		Local $sOld = $sOldParent & "\" & $aDirs[$i]
		Local $sNew = $sNewParent & "\" & $aDirs[$i]
		If $sChildName <> "" Then
			$sOld &= "\" & $sChildName
			$sNew &= "\" & $sChildName
		EndIf
		If Not FileExists($sOld) Then ContinueLoop
		_MigrateAddTree($aPlan, $sOld, $sNew, $sCategory, "", "")
	Next
EndFunc

Func _MigrateAddFilteredSubdirs(ByRef $aPlan, $sOldParent, $sNewParent, $sPattern, $sCategory)
	If Not FileExists($sOldParent) Then Return
	Local $aDirs = _FileListToArray($sOldParent, $sPattern, 2)
	If @error Then Return
	For $i = 1 To $aDirs[0]
		_MigrateAddTree($aPlan, $sOldParent & "\" & $aDirs[$i], $sNewParent & "\" & $aDirs[$i], $sCategory, "", "")
	Next
EndFunc

Func _MigrateBuildAppPlan($sSAP, $aOldRoots, $sNewRoot, $aOldVersions, $sNewVersion, $sAppDataAdobe, $sDocsAdobe, ByRef $aPlan, ByRef $sNote)
	$sSAP = StringUpper($sSAP)
	$sNote = ""
	$g_mMigratePlannedDest = ObjCreate("Scripting.Dictionary")
	If Not IsObj($g_mMigratePlannedDest) Then $g_mMigratePlannedDest = 0
	Local $iYearOffset
	Switch $sSAP
		Case "AEFT"
			$iYearOffset = 2000
		Case "PHSP"
			$iYearOffset = 1999
		Case "PPRO"
			$iYearOffset = 2000
		Case "AME"
			$iYearOffset = 2000
		Case "AUDT"
			$iYearOffset = 2000
		Case "ILST"
			$iYearOffset = 1996
		Case "IDSN"
			$iYearOffset = 2005
		Case "LTRM"
			$iYearOffset = 0
		Case Else
			$sNote = "No verified migration rules for this app."
			Return False
	EndSwitch
	Local $iNewMajor = _MigrateMajor($sNewVersion)
	Local $sNewYear = String($iNewMajor + $iYearOffset)
	Local $sNewMM = _MigrateMajorMinor($sNewVersion)
	If $sSAP = "AEFT" Then
		For $i = 0 To UBound($aOldRoots) - 1
			_MigrateAddTree($aPlan, $aOldRoots[$i] & "\Support Files\Plug-ins", $sNewRoot & "\Support Files\Plug-ins", "Plugins", "|(AdobePSL)|Cineware by Maxon|Effects|Extensions|Format|Keyframe|", "")
			_MigrateAddTree($aPlan, $aOldRoots[$i] & "\Support Files\Scripts\ScriptUI Panels", $sNewRoot & "\Support Files\Scripts\ScriptUI Panels", "Scripts", "", "|About the ScriptUI Panels folder.txt|Create Nulls From Paths.jsx|VR Comp Editor.jsx|")
			_MigrateAddTree($aPlan, $aOldRoots[$i] & "\Support Files\Scripts\Startup", $sNewRoot & "\Support Files\Scripts\Startup", "Scripts", "", "|1_startup.jsx|About the Startup folder.txt|commandLineRenderer.jsx|")
			_MigrateAddTree($aPlan, $aOldRoots[$i] & "\Support Files\Scripts\Shutdown", $sNewRoot & "\Support Files\Scripts\Shutdown", "Scripts", "", "|About the Shutdown folder.txt|")
			; Third-party effect installers (Video Copilot, Red Giant, ...) add
			; preset folders beside After Effects' own presets. Copy only the
			; non-built-in top-level folders; new defaults stay untouched.
			_MigrateAddTree($aPlan, $aOldRoots[$i] & "\Support Files\Presets", $sNewRoot & "\Support Files\Presets", "Presets", "|Adobe Express|Backgrounds|Behaviors|Image - Creative|Image - Special Effects|Image - Utilities|Legacy|Shapes|Sound Effects|Synthetics|Text|Transitions - Dissolves|Transitions - Movement|Transitions - Wipes|", "")
		Next
		For $i = 0 To UBound($aOldVersions) - 1
			Local $sOldVer = $aOldVersions[$i]
			Local $sOldMM = _MigrateMajorMinor($sOldVer)
			Local $sOldYear = String(_MigrateMajor($sOldVer) + $iYearOffset)
			_MigrateAddTree($aPlan, $sAppDataAdobe & "\After Effects\" & $sOldMM & "\Scripts", $sAppDataAdobe & "\After Effects\" & $sNewMM & "\Scripts", "Scripts", "", "")
			_MigrateAddTree($aPlan, $sAppDataAdobe & "\After Effects\" & $sOldMM & "\Presets", $sAppDataAdobe & "\After Effects\" & $sNewMM & "\Presets", "Presets", "", "")
			_MigrateAddTree($aPlan, $sDocsAdobe & "\After Effects " & $sOldYear & "\User Presets", $sDocsAdobe & "\After Effects " & $sNewYear & "\User Presets", "Presets", "", "")
		Next
	ElseIf $sSAP = "PHSP" Then
		For $i = 0 To UBound($aOldRoots) - 1
			_MigrateAddTree($aPlan, $aOldRoots[$i] & "\Plug-ins", $sNewRoot & "\Plug-ins", "Plugins", "", "")
		Next
		For $i = 0 To UBound($aOldVersions) - 1
			Local $sOldVer = $aOldVersions[$i]
			Local $sOldYear = String(_MigrateMajor($sOldVer) + $iYearOffset)
			_MigrateAddTree($aPlan, $sAppDataAdobe & "\Adobe Photoshop " & $sOldYear & "\Presets", $sAppDataAdobe & "\Adobe Photoshop " & $sNewYear & "\Presets", "Presets", "", "")
		Next
	ElseIf $sSAP = "PPRO" Then
		For $i = 0 To UBound($aOldVersions) - 1
			Local $sOldVer = $aOldVersions[$i]
			Local $sOldMM = _MigrateMajorMinor($sOldVer)
			_MigrateAddFilteredSubdirs($aPlan, $sDocsAdobe & "\Premiere Pro\" & $sOldMM, $sDocsAdobe & "\Premiere Pro\" & $sNewMM, "Profile-*", "Presets")
			_MigratePlanFile($aPlan, $sAppDataAdobe & "\Premiere Pro\" & $sOldMM & "\Effect Presets and Custom Items.prfpset", _
					$sAppDataAdobe & "\Premiere Pro\" & $sNewMM & "\Effect Presets and Custom Items.prfpset", "Presets")
		Next
	ElseIf $sSAP = "AME" Then
		For $i = 0 To UBound($aOldVersions) - 1
			Local $sOldVer = $aOldVersions[$i]
			Local $sOldMM = _MigrateMajorMinor($sOldVer)
			_MigrateAddTree($aPlan, $sDocsAdobe & "\Adobe Media Encoder\" & $sOldMM, $sDocsAdobe & "\Adobe Media Encoder\" & $sNewMM, "Presets", "", "")
		Next
	ElseIf $sSAP = "AUDT" Then
		For $i = 0 To UBound($aOldRoots) - 1
			_MigrateAddTree($aPlan, $aOldRoots[$i] & "\Support Files\Plug-ins", $sNewRoot & "\Support Files\Plug-ins", "Plugins", "", "")
		Next
		For $i = 0 To UBound($aOldVersions) - 1
			Local $sOldVer = $aOldVersions[$i]
			Local $sOldMM = _MigrateMajorMinor($sOldVer)
			_MigrateAddTree($aPlan, $sAppDataAdobe & "\Audition\" & $sOldMM, $sAppDataAdobe & "\Audition\" & $sNewMM, "Presets", "", "")
		Next
	ElseIf $sSAP = "ILST" Then
		For $i = 0 To UBound($aOldRoots) - 1
			_MigrateAddChildTrees($aPlan, $aOldRoots[$i] & "\Presets", $sNewRoot & "\Presets", "Scripts", "Scripts")
		Next
	ElseIf $sSAP = "IDSN" Then
		For $i = 0 To UBound($aOldRoots) - 1
			_MigrateAddTree($aPlan, $aOldRoots[$i] & "\Scripts", $sNewRoot & "\Scripts", "Scripts", "", "")
		Next
		For $i = 0 To UBound($aOldVersions) - 1
			Local $sOldVer = $aOldVersions[$i]
			Local $sOldMM = _MigrateMajorMinor($sOldVer)
			_MigrateAddChildTrees($aPlan, $sAppDataAdobe & "\InDesign\Version " & $sOldMM, _
					$sAppDataAdobe & "\InDesign\Version " & $sNewMM, "Scripts", "Scripts")
		Next
	ElseIf $sSAP = "LTRM" Then
		$sNote = "Lightroom Classic keeps plugins and presets in shared user folders; no per-version migration is needed."
	EndIf
	Return True
EndFunc

Func _MigrateEffectiveAction($sSrc, $sDst)
	If Not FileExists($sDst) Then Return "COPY"
	If FileGetSize($sDst) = FileGetSize($sSrc) And _MigrateSameContent($sSrc, $sDst) Then Return "SKIP_IDENTICAL"
	If Number(FileGetTime($sDst, 0, 1)) >= Number(FileGetTime($sSrc, 0, 1)) Then Return "SKIP_NEWER"
	Return "BACKUP_COPY"
EndFunc

Func _MigrateBackupPath($sDst, $sStamp)
	Local $sPath = $sDst & ".genp-backup-" & $sStamp
	Local $iN = 1
	While FileExists($sPath)
		$iN += 1
		$sPath = $sDst & ".genp-backup-" & $sStamp & "-" & $iN
	WEnd
	Return $sPath
EndFunc

Func _MigrateExecutePlan($aPlan, $sLogFile, $bDryRun, $hDlg, $idStatus, $idProgress, $idCancel)
	Local $aResult[10] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	Local $iTotal = UBound($aPlan)
	$aResult[7] = $iTotal
	Local $hLog = FileOpen($sLogFile, $FO_APPEND)
	If $hLog <> -1 Then FileWrite($hLog, "[" & @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC & "] Migration run" & @CRLF)
	Local $sStamp = @YEAR & @MON & @MDAY & "-" & @HOUR & @MIN & @SEC
	Local $iLastUi = 0
	For $i = 0 To $iTotal - 1
		If $hDlg <> 0 Then
			Local $iMsg = GUIGetMsg()
			If $iMsg = $GUI_EVENT_CLOSE Or $iMsg = $idCancel Then
				$aResult[6] = 1
				If $hLog <> -1 Then FileWrite($hLog, "CANCELLED after " & $i & " of " & $iTotal & " entries." & @CRLF)
				ExitLoop
			EndIf
			If $idProgress > 0 And ($i = 0 Or $i - $iLastUi >= 5 Or $i = $iTotal - 1) Then
				GUICtrlSetData($idProgress, Int($i / $iTotal * 100))
				If $idStatus > 0 Then GUICtrlSetData($idStatus, "Migrating: " & $i & " / " & $iTotal & " - " & $aPlan[$i][3])
				$iLastUi = $i
			EndIf
		EndIf
		Local $sAction = $aPlan[$i][0]
		Local $sSrc = $aPlan[$i][1]
		Local $sDst = $aPlan[$i][2]
		Local $sCat = $aPlan[$i][3]
		Switch $sAction
			Case "SKIP_IDENTICAL"
				$aResult[2] += 1
				If $hLog <> -1 Then FileWrite($hLog, "SKIP identical [" & $sCat & "]: " & $sDst & @CRLF)
			Case "SKIP_NEWER"
				$aResult[3] += 1
				If $hLog <> -1 Then FileWrite($hLog, "SKIP destination newer/same [" & $sCat & "]: " & $sDst & @CRLF)
			Case "SKIP_BUILTIN"
				$aResult[4] += 1
				If $hLog <> -1 Then FileWrite($hLog, "SKIP built-in [" & $sCat & "]: " & $sSrc & @CRLF)
			Case "COPY", "BACKUP_COPY"
				Local $sEff = _MigrateEffectiveAction($sSrc, $sDst)
				If $sEff = "SKIP_IDENTICAL" Then
					$aResult[2] += 1
					If $hLog <> -1 Then FileWrite($hLog, "SKIP identical [" & $sCat & "]: " & $sDst & @CRLF)
				ElseIf $sEff = "SKIP_NEWER" Then
					$aResult[3] += 1
					If $hLog <> -1 Then FileWrite($hLog, "SKIP destination newer/same [" & $sCat & "]: " & $sDst & @CRLF)
				Else
					If $bDryRun Then
						If $sEff = "BACKUP_COPY" Then
							$aResult[9] += 1
							If $hLog <> -1 Then FileWrite($hLog, "WOULD BACKUP+COPY [" & $sCat & "]: " & $sSrc & " -> " & $sDst & @CRLF)
						Else
							$aResult[8] += 1
							If $hLog <> -1 Then FileWrite($hLog, "WOULD COPY [" & $sCat & "]: " & $sSrc & " -> " & $sDst & @CRLF)
						EndIf
					Else
						Local $bCopyOk = True
						If $sEff = "BACKUP_COPY" Then
							Local $sBackup = _MigrateBackupPath($sDst, $sStamp)
							If Not _MigrateMakeDir(_MigrateDirOf($sDst)) Then
								$bCopyOk = False
								$aResult[5] += 1
								If $hLog <> -1 Then FileWrite($hLog, "ERROR creating folder for " & $sDst & @CRLF)
							ElseIf Not FileCopy($sDst, $sBackup, 1) Then
								$bCopyOk = False
								$aResult[5] += 1
								If $hLog <> -1 Then FileWrite($hLog, "ERROR backup failed: " & $sDst & " -> " & $sBackup & @CRLF)
							Else
								$aResult[1] += 1
								If $hLog <> -1 Then FileWrite($hLog, "BACKUP [" & $sCat & "]: " & $sDst & " -> " & $sBackup & @CRLF)
							EndIf
						Else
							If Not _MigrateMakeDir(_MigrateDirOf($sDst)) Then
								$bCopyOk = False
								$aResult[5] += 1
								If $hLog <> -1 Then FileWrite($hLog, "ERROR creating folder for " & $sDst & @CRLF)
							EndIf
						EndIf
						If $bCopyOk Then
							If FileCopy($sSrc, $sDst, 1) And FileExists($sDst) And FileGetSize($sDst) = FileGetSize($sSrc) Then
								$aResult[0] += 1
								If $hLog <> -1 Then FileWrite($hLog, "COPY [" & $sCat & "]: " & $sSrc & " -> " & $sDst & @CRLF)
							Else
								$aResult[5] += 1
								If $hLog <> -1 Then FileWrite($hLog, "ERROR copy failed: " & $sSrc & " -> " & $sDst & @CRLF)
							EndIf
						EndIf
					EndIf
				EndIf
		EndSwitch
	Next
	If $hLog <> -1 Then
		FileWrite($hLog, "RESULT: copied=" & $aResult[0] & " backups=" & $aResult[1] & " identical=" & $aResult[2] & " newer=" & $aResult[3] & " builtin=" & $aResult[4] & " errors=" & $aResult[5] & " cancelled=" & $aResult[6] & @CRLF & @CRLF)
		FileClose($hLog)
	EndIf
	Return $aResult
EndFunc

Func _MigrateResultSummary($aRes)
	Local $sText = "Migration " & ($aRes[6] ? "cancelled" : "finished") & ": " & $aRes[0] & " copied, " & $aRes[1] & " backed up, " & $aRes[2] & " identical, " & $aRes[3] & " newer skipped, " & $aRes[4] & " built-in skipped"
	If $aRes[5] > 0 Then $sText &= ", " & $aRes[5] & " error(s)"
	Return $sText & "."
EndFunc

Func _MigrateCollectInstalls($sSAP)
	Local $aInfo = _MigrateAppInfo($sSAP)
	Local $aOut[0][2]
	If Not IsArray($aInfo) Or UBound($aInfo) < 3 Then Return $aOut
	Local $sPrefix = $aInfo[1]
	Local $sExeRel = $aInfo[2]
	Local $sBase = @ProgramFilesDir & "\Adobe"
	If Not FileExists($sBase) Then Return $aOut
	Local $aDirs = _FileListToArray($sBase, "*", 2)
	If @error Then Return $aOut
	For $i = 1 To $aDirs[0]
		Local $sName = $aDirs[$i]
		If StringLower(StringLeft($sName, StringLen($sPrefix))) <> StringLower($sPrefix) Then ContinueLoop
		Local $sRoot = $sBase & "\" & $sName
		Local $sExe = $sRoot & "\" & $sExeRel
		If Not FileExists($sExe) Then ContinueLoop
		Local $sVer = FileGetVersion($sExe)
		If $sVer = "" Then ContinueLoop
		Local $iRow = UBound($aOut)
		ReDim $aOut[$iRow + 1][2]
		$aOut[$iRow][0] = $sRoot
		$aOut[$iRow][1] = $sVer
	Next
	For $i = 1 To UBound($aOut) - 1
		Local $sRoot = $aOut[$i][0], $sVer = $aOut[$i][1]
		Local $j = $i - 1
		While $j >= 0 And _DlVersionCompare($aOut[$j][1], $sVer) < 0
			$aOut[$j + 1][0] = $aOut[$j][0]
			$aOut[$j + 1][1] = $aOut[$j][1]
			$j -= 1
		WEnd
		$aOut[$j + 1][0] = $sRoot
		$aOut[$j + 1][1] = $sVer
	Next
	Return $aOut
EndFunc

Func _DlAutoMigrate($sSAP, $sNewRoot, $sNewVersion)
	Local $sUp = StringUpper($sSAP)
	Local $aInfo = _MigrateAppInfo($sUp)
	If Not IsArray($aInfo) Or UBound($aInfo) < 3 Then Return "Migration skipped: no verified plugin/preset rules for this app."
	Local $sPrefix = $aInfo[1]
	Local $sExeRel = $aInfo[2]
	Local $sBase = @ProgramFilesDir & "\Adobe"
	If $sNewRoot = "" Then Return "Migration skipped: the new install folder could not be determined."
	Local $aOldRoots[0], $aOldVersions[0]
	Local $aDirs = _FileListToArray($sBase, "*", 2)
	If Not @error Then
		For $i = 1 To $aDirs[0]
			Local $sName = $aDirs[$i]
			If StringLower(StringLeft($sName, StringLen($sPrefix))) <> StringLower($sPrefix) Then ContinueLoop
			Local $sRoot = $sBase & "\" & $sName
			If StringLower($sRoot) = StringLower($sNewRoot) Then ContinueLoop
			Local $sExe = $sRoot & "\" & $sExeRel
			If Not FileExists($sExe) Then ContinueLoop
			Local $sVer = FileGetVersion($sExe)
			If $sVer = "" Then ContinueLoop
			_ArrayAdd($aOldRoots, $sRoot)
			_ArrayAdd($aOldVersions, $sVer)
		Next
	EndIf
	If UBound($aOldRoots) = 0 Then Return "No older version found for migration."
	For $i = 1 To UBound($aOldRoots) - 1
		Local $sRoot = $aOldRoots[$i], $sVer = $aOldVersions[$i]
		Local $j = $i - 1
		While $j >= 0 And _DlVersionCompare($aOldVersions[$j], $sVer) < 0
			$aOldRoots[$j + 1] = $aOldRoots[$j]
			$aOldVersions[$j + 1] = $aOldVersions[$j]
			$j -= 1
		WEnd
		$aOldRoots[$j + 1] = $sRoot
		$aOldVersions[$j + 1] = $sVer
	Next
	Local $aPlan[0][6]
	Local $sNote = ""
	Local $sAppDataAdobe = EnvGet("APPDATA") & "\Adobe"
	Local $sDocsAdobe = @MyDocumentsDir & "\Adobe"
	Local $bSupported = _MigrateBuildAppPlan($sUp, $aOldRoots, $sNewRoot, $aOldVersions, $sNewVersion, $sAppDataAdobe, $sDocsAdobe, $aPlan, $sNote)
	If Not $bSupported Then Return "Migration skipped: " & $sNote
	If UBound($aPlan) = 0 Then
		If $sNote <> "" Then Return $sNote
		Return "Migration: nothing to copy (no third-party plugins or user presets were found)."
	EndIf
	_DlTaskSetStep("Migrating plugins and presets...")
	Local $sLogFile = @ScriptDir & "\migration_log.txt"
	Local $hLog = FileOpen($sLogFile, $FO_APPEND)
	If $hLog <> -1 Then
		FileWrite($hLog, "========== " & @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC & " ==========" & @CRLF)
		FileWrite($hLog, "App: " & $sUp & "  New: " & $sNewVersion & "  New root: " & $sNewRoot & @CRLF)
		For $i = 0 To UBound($aOldVersions) - 1
			FileWrite($hLog, "Old: " & $aOldVersions[$i] & "  " & $aOldRoots[$i] & @CRLF)
		Next
		FileClose($hLog)
	EndIf
	_DlTaskAppendLog(@CRLF & "Migrating plugins and presets from " & UBound($aOldRoots) & " older version(s)..." & @CRLF)
	Local $aRes = _MigrateExecutePlan($aPlan, $sLogFile, False, $g_iDlTaskDlg, $g_idDlTaskStep, $g_idDlTaskBar, $g_idDlTaskCancel)
	Return _MigrateResultSummary($aRes)
EndFunc

Func _DlRunMigrationStandalone()
	Local $aApps[7] = ["AEFT", "PHSP", "PPRO", "AME", "AUDT", "ILST", "IDSN"]
	Local $aNames[7] = ["After Effects", "Photoshop", "Premiere Pro", "Media Encoder", "Audition", "Illustrator", "InDesign"]
	Local $bAny = False
	For $i = 0 To 6
		Local $aInst = _MigrateCollectInstalls($aApps[$i])
		If UBound($aInst) < 2 Then ContinueLoop
		$bAny = True
		Local $sNewRoot = $aInst[0][0], $sNewVer = $aInst[0][1]
		Local $aOldRoots[0], $aOldVersions[0]
		For $j = 1 To UBound($aInst) - 1
			_ArrayAdd($aOldRoots, $aInst[$j][0])
			_ArrayAdd($aOldVersions, $aInst[$j][1])
		Next
		Local $aPlan[0][6]
		Local $sNote = ""
		Local $sAppDataAdobe = EnvGet("APPDATA") & "\Adobe"
		Local $sDocsAdobe = @MyDocumentsDir & "\Adobe"
		Local $bOk = _MigrateBuildAppPlan($aApps[$i], $aOldRoots, $sNewRoot, $aOldVersions, $sNewVer, $sAppDataAdobe, $sDocsAdobe, $aPlan, $sNote)
		If Not $bOk Then ContinueLoop
		If UBound($aPlan) = 0 Then
			If $sNote <> "" Then
				MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Migration", $aNames[$i] & ": " & $sNote)
			Else
				MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Migration", $aNames[$i] & ": nothing to migrate from older versions.")
			EndIf
			ContinueLoop
		EndIf
		Local $iCopy = 0, $iBackup = 0, $iSkip = 0
		For $k = 0 To UBound($aPlan) - 1
			If $aPlan[$k][0] = "COPY" Then $iCopy += 1
			If $aPlan[$k][0] = "BACKUP_COPY" Then $iBackup += 1
			If StringLeft($aPlan[$k][0], 5) = "SKIP_" Then $iSkip += 1
		Next
		Local $iAns = MsgBox(BitOR($MB_YESNO, $MB_ICONQUESTION), "Migrate " & $aNames[$i] & " plugins and presets?", _
				"New version: " & $sNewVer & @CRLF & "Destination: " & $sNewRoot & @CRLF & @CRLF & _
				"Files to copy: " & $iCopy & @CRLF & "Files to back up and replace: " & $iBackup & @CRLF & "Entries to skip: " & $iSkip & @CRLF & @CRLF & _
				"Existing newer or identical files are not overwritten. Replaced files are backed up first." & @CRLF & _
				"Continue?")
		If $iAns <> $IDYES Then ContinueLoop
		_DlTaskOpen("Migrate " & $aNames[$i], "Preparing migration...")
		_DlTaskAppendLog("Migrating " & $aNames[$i] & " into " & $sNewRoot & @CRLF)
		Local $sLogFile = @ScriptDir & "\migration_log.txt"
		Local $hLog = FileOpen($sLogFile, $FO_APPEND)
		If $hLog <> -1 Then
			FileWrite($hLog, "========== " & @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC & " ==========" & @CRLF)
			FileWrite($hLog, "App: " & $aApps[$i] & "  New: " & $sNewVer & "  New root: " & $sNewRoot & @CRLF)
			For $j = 0 To UBound($aOldVersions) - 1
				FileWrite($hLog, "Old: " & $aOldVersions[$j] & "  " & $aOldRoots[$j] & @CRLF)
			Next
			FileClose($hLog)
		EndIf
		Local $aRes = _MigrateExecutePlan($aPlan, $sLogFile, False, $g_iDlTaskDlg, $g_idDlTaskStep, $g_idDlTaskBar, $g_idDlTaskCancel)
		Local $sSummary = _MigrateResultSummary($aRes)
		_DlLog($sSummary)
		_DlTaskFinish("Migration finished", $sSummary)
	Next
	If Not $bAny Then
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Migration", "No app with both an older and a newer installed version was found." & @CRLF & @CRLF & _
				"Migration supports After Effects, Photoshop, Premiere Pro, Media Encoder, Audition, Illustrator and InDesign.")
	EndIf
EndFunc

Func _DlOpenMigrationLog()
	Local $sLogFile = @ScriptDir & "\migration_log.txt"
	If Not FileExists($sLogFile) Then
		Local $h = FileOpen($sLogFile, $FO_OVERWRITE)
		If $h <> -1 Then
			FileWrite($h, "No migration has been run yet." & @CRLF)
			FileClose($h)
		EndIf
	EndIf
	If FileExists($sLogFile) Then ShellExecute($sLogFile)
EndFunc

Func _MigrationFixtureCli($sRoot, $sReport)
	Local $sIni = $sRoot & "\fixture.ini"
	If Not FileExists($sIni) Then Return 2
	Local $sSap = IniRead($sIni, "Fixture", "SAP", "")
	Local $sOldRel = IniRead($sIni, "Fixture", "OldRoot", "")
	Local $sNewRel = IniRead($sIni, "Fixture", "NewRoot", "")
	Local $sOldVer = IniRead($sIni, "Fixture", "OldVersion", "0.0")
	Local $sNewVer = IniRead($sIni, "Fixture", "NewVersion", "0.0")
	Local $bDry = Number(IniRead($sIni, "Fixture", "DryRun", "0")) = 1
	Local $sAppDataRel = IniRead($sIni, "Fixture", "AppDataAdobe", "appdata\Adobe")
	Local $sDocsRel = IniRead($sIni, "Fixture", "DocsAdobe", "documents\Adobe")
	Local $aPlan[0][6]
	Local $sNote = ""
	Local $bOk = False
	Local $aRes[10] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	If $sSap <> "" And $sOldRel <> "" And $sNewRel <> "" Then
		Local $aOldRoots[1] = [$sRoot & "\" & $sOldRel]
		Local $aOldVersions[1] = [$sOldVer]
		$bOk = _MigrateBuildAppPlan($sSap, $aOldRoots, $sRoot & "\" & $sNewRel, $aOldVersions, $sNewVer, $sRoot & "\" & $sAppDataRel, $sRoot & "\" & $sDocsRel, $aPlan, $sNote)
		If $bOk Then
			Local $sLogFile = $sRoot & "\migration.log"
			$aRes = _MigrateExecutePlan($aPlan, $sLogFile, $bDry, 0, 0, 0, 0)
		EndIf
	EndIf
	Local $h = FileOpen($sReport, $FO_OVERWRITE)
	If $h <> -1 Then
		FileWrite($h, "supported=" & ($bOk ? "1" : "0") & @CRLF)
		FileWrite($h, "note=" & $sNote & @CRLF)
		FileWrite($h, "SAP=" & $sSap & @CRLF & "OldVersion=" & $sOldVer & @CRLF & "NewVersion=" & $sNewVer & @CRLF & "DryRun=" & ($bDry ? "1" : "0") & @CRLF)
		FileWrite($h, "[Plan]" & @CRLF)
		For $i = 0 To UBound($aPlan) - 1
			FileWrite($h, $aPlan[$i][0] & @TAB & $aPlan[$i][3] & @TAB & $aPlan[$i][1] & @TAB & $aPlan[$i][2] & @TAB & $aPlan[$i][4] & @TAB & $aPlan[$i][5] & @CRLF)
		Next
		FileWrite($h, "[Result]" & @CRLF)
		FileWrite($h, "copied=" & $aRes[0] & @CRLF & "backups=" & $aRes[1] & @CRLF & "identical=" & $aRes[2] & @CRLF & "newer=" & $aRes[3] & @CRLF & "builtin=" & $aRes[4] & @CRLF & "errors=" & $aRes[5] & @CRLF & "cancelled=" & $aRes[6] & @CRLF & "total=" & $aRes[7] & @CRLF & "wouldCopy=" & $aRes[8] & @CRLF & "wouldBackupCopy=" & $aRes[9] & @CRLF)
		FileClose($h)
	EndIf
	If Not $bOk Then Return 2
	If $aRes[5] > 0 Then Return 2
	Return 0
EndFunc
