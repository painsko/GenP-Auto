#include-once
; GenP-Auto engine module: version-specific exact-build profiles.
; Moved 1:1 from the former monolith; behavior unchanged.

; Classify a startup block reason for status display. A support helper that is
; intentionally left alone is different from a file whose user must act.
Func _PatchBlockKind($sReason)
    If $sReason = "" Then Return "none"
    If StringLeft($sReason, 28) = "No additional patch required" Then Return "not-required"
    If StringRegExp($sReason, "(?i)support files belong to an (?:unverified newer|unidentified) build; no changes made\.$") Then Return "support-skipped"
    If StringRegExp($sReason, "(?i)(?:this build requires a separate compatibility check|version could not be identified|newer builds require a separate compatibility check)") Then Return "unsupported-build"
    Return "attention"
EndFunc

Func _IsPhotoshop2711Home($sFilePath)
	Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Photoshop [^\\]+\\)Required\\UXP\\com\.adobe\.ccx\.start\\js\\6\.js$", 1)
	If Not IsArray($aRoot) Then Return False
	Return FileGetVersion($aRoot[0] & "Photoshop.exe") = "27.11.0.26"
EndFunc

Func _Photoshop2711HomeState($sFilePath)
	If Not _IsPhotoshop2711Home($sFilePath) Then Return -1
	Switch _VerifiedPatchFileHash($sFilePath)
		Case "ACFF2276F1983451471B6FFE137C34625F09948873E0D22B50B215E66FCB0878"
			Return 0
		Case "3F5C7FFAE61EB66207FD8740F13C455B8A0EE52908B78F91C6F5E65D1BA7AA75"
			Return 1
	EndSwitch
	Return -2
EndFunc

Func _StartupPatchBlockReason($sFilePath)
    Local $aUpdatedProfile = _UpdatedBuildProfile($sFilePath)
    If $aUpdatedProfile[0] <> "" Then Return _UpdatedBuildBlockReason($sFilePath)
    Local $sLR16Block = _LightroomClassic160BlockReason($sFilePath)
    If $sLR16Block <> "" Then Return $sLR16Block
    Local $sID22Block = _InDesign2200BlockReason($sFilePath)
    If $sID22Block <> "" Then Return $sID22Block
    Local $sPR27Block = _Premiere2700BlockReason($sFilePath)
    If $sPR27Block <> "" Then Return $sPR27Block
    Local $sAI31Block = _Illustrator3100BlockReason($sFilePath)
    If $sAI31Block <> "" Then Return $sAI31Block
    Local $sAEBlock = _AfterEffects2700BlockReason($sFilePath)
    If $sAEBlock <> "" Then Return $sAEBlock
    Local $sPS28Block = _Photoshop2800BlockReason($sFilePath)
    If $sPS28Block <> "" Then Return $sPS28Block
	Local $sAMEBlock = _MediaEncoder2700BlockReason($sFilePath)
	If $sAMEBlock <> "" Then Return $sAMEBlock
	Local $aCCProfile = _CreativeCloudNativeProfile($sFilePath)
	If $aCCProfile[0] <> "" Then Return _CreativeCloudNativeBlockReason($sFilePath)
	If _IsLightroomClassic156($sFilePath) Then
		Local $sLRHash = _VerifiedPatchFileHash($sFilePath)
		If $sLRHash <> "CC1C6D366E8C789A9B2B7E01D9B75007BE9EA3377ABA6EEBC3B96A24BE7F4AB3" And _
				$sLRHash <> "6158824E128DDD4ACD8778001529B8F571A874FD0A4C8AD4CB1BFDCC37C87A03" Then _
				Return "Lightroom Classic 15.6: executable differs from the verified build. Restore its clean backup first."
		If $sLRHash = "6158824E128DDD4ACD8778001529B8F571A874FD0A4C8AD4CB1BFDCC37C87A03" And Not FileExists($sFilePath & ".bak") Then _
				Return "Lightroom Classic 15.6: the original backup is missing."
		If FileExists($sFilePath & ".bak") And _VerifiedPatchFileHash($sFilePath & ".bak") <> "CC1C6D366E8C789A9B2B7E01D9B75007BE9EA3377ABA6EEBC3B96A24BE7F4AB3" Then _
				Return "Lightroom Classic 15.6: the backup does not match the verified original."
		Return ""
	EndIf
	If _IsInDesign216($sFilePath) Then
		Local $sIDHash = _VerifiedPatchFileHash($sFilePath)
		If $sIDHash <> "7DFEBE42EE578B81EE0E2D6995D7C6CD0784058CF39188BB8DCB926CD3E4CFFF" And _
				$sIDHash <> "A0DC11EA1F8F416BDF5A80A570EE4D1E3225423DA43ECE0C0418E901D77EA674" Then _
				Return "InDesign 21.6: Public.dll differs from the verified build. Restore its clean backup first."
		If $sIDHash = "A0DC11EA1F8F416BDF5A80A570EE4D1E3225423DA43ECE0C0418E901D77EA674" And Not FileExists($sFilePath & ".bak") Then _
				Return "InDesign 21.6: the original backup is missing."
		If FileExists($sFilePath & ".bak") And _VerifiedPatchFileHash($sFilePath & ".bak") <> "7DFEBE42EE578B81EE0E2D6995D7C6CD0784058CF39188BB8DCB926CD3E4CFFF" Then _
				Return "InDesign 21.6: the backup does not match the verified original."
		Return ""
	EndIf
	If _IsPremiere2652($sFilePath) Then
		Local $sPRHash = _VerifiedPatchFileHash($sFilePath)
		If $sPRHash <> "B24E2B442A8E0350EDBC0C214D2FCAE2F68C7D9843AE399E5058D5B5A6786094" And _
				$sPRHash <> "CFB60B0438033BCED1DAC3040FD40AEB3FC9C8FA5B36023C7DC0037BDE3E5B63" Then _
				Return "Premiere 26.5.2: executable differs from the verified build. Restore its clean backup first."
		If $sPRHash = "CFB60B0438033BCED1DAC3040FD40AEB3FC9C8FA5B36023C7DC0037BDE3E5B63" And Not FileExists($sFilePath & ".bak") Then _
				Return "Premiere 26.5.2: the original backup is missing."
		If FileExists($sFilePath & ".bak") And _VerifiedPatchFileHash($sFilePath & ".bak") <> "B24E2B442A8E0350EDBC0C214D2FCAE2F68C7D9843AE399E5058D5B5A6786094" Then _
				Return "Premiere 26.5.2: the backup does not match the verified original."
		Return ""
	EndIf
	If _IsPhotoshop2711($sFilePath) Then
		Local $sPSHash = _VerifiedPatchFileHash($sFilePath)
		If $sPSHash <> "87C04A197D3110A770DFB953A5A54393883E4D4C57F7468BA776FF86289951CC" And _
				$sPSHash <> "98ECE2D1E8F93D3BF2BD813C9C411954E96CE3AB5C7805CC74C55EF801BB535B" Then _
				Return "Photoshop 27.11: executable differs from the verified build. Restore its clean backup first."
		If $sPSHash = "98ECE2D1E8F93D3BF2BD813C9C411954E96CE3AB5C7805CC74C55EF801BB535B" And Not FileExists($sFilePath & ".bak") Then _
				Return "Photoshop 27.11: the original backup is missing."
		If FileExists($sFilePath & ".bak") And _VerifiedPatchFileHash($sFilePath & ".bak") <> "87C04A197D3110A770DFB953A5A54393883E4D4C57F7468BA776FF86289951CC" Then _
				Return "Photoshop 27.11: the backup does not match the verified original."
		Return ""
	EndIf

	Local $aAffected[3][4] = [ _
			["Adobe Photoshop 2026", "Photoshop.exe", "27.11.0.26", "Photoshop"], _
			["Adobe Premiere Pro 2026", "Adobe Premiere Pro.exe", "26.5.2.5", "Premiere Pro"], _
			["Adobe InDesign 2026", "InDesign.exe", "21.6.0.57", "InDesign"]]
	For $iGuard = 0 To UBound($aAffected) - 1
		Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\" & $aAffected[$iGuard][0] & "\\)", 1)
		If Not IsArray($aRoot) Then ContinueLoop
		Local $sVersion = FileGetVersion($aRoot[0] & $aAffected[$iGuard][1])
		If $sVersion = $aAffected[$iGuard][2] Then
			; UXP scripts have their own content-aware handler; the native support-file
			; exclusion must not prevent that handler from running.
			If $iGuard <> 1 And StringRegExp($sFilePath, "(?i)\\Required\\UXP\\.*\.js$") Then Return ""
			Return "No additional patch required for " & $aAffected[$iGuard][3] & " " & $sVersion & "."
		EndIf
	Next
	Return ""
EndFunc

; Additive build identities never replace the independent legacy profiles.
Func _ExactBuildVersionToken($sFilePath)
	Local $sVersion = FileGetVersion($sFilePath)
	If @error Then $sVersion = ""
	If StringRegExp($sVersion, "^\d+\.\d+\.\d+\.\d+$") And $sVersion <> "0.0.0.0" Then Return $sVersion
	; UXP scripts have no version resource. Use the surrounding app's library
	; version so exact-build keys can identify the app build (5.js/desktop.js).
	Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe After Effects [^\\]+\\Support Files\\)", 1)
	If IsArray($aRoot) Then
		Local $sLibVersion = FileGetVersion($aRoot[0] & "AfterFXLib.dll")
		If Not @error And StringRegExp($sLibVersion, "^\d+\.\d+\.\d+\.\d+$") And $sLibVersion <> "0.0.0.0" Then Return $sLibVersion
	EndIf
	Return ""
EndFunc

Func _UpdatedBuildProfile($sFilePath)
	Local $aProfile[4] = ["", "", "", ""]
	Local $sVersion = _ExactBuildVersionToken($sFilePath)
	If $sVersion = "" Then Return $aProfile
	Local $sName = StringLower(StringRegExpReplace($sFilePath, "^.*\\", ""))
	Local $sKey = $sName & "|" & $sVersion
	Local $sEntry = IniRead($sINIPath, "ExactBuilds", $sKey, "__unregistered__")
	If $sEntry = "__unregistered__" Then Return $aProfile
	Local $aHashes = StringSplit($sEntry, "|", 2)
	Local $sOriginal = "", $sPatched = "", $sPacked = ""
	If UBound($aHashes) = 2 Then
		$sOriginal = $aHashes[0]
		$sPatched = $aHashes[1]
	ElseIf UBound($aHashes) = 3 Then
		; Optional stage: packed-original|patched|unpacked-original
		; (RuntimeInstaller.dll is UPX-packed and auto-unpacked before patching.)
		$sPacked = $aHashes[0]
		$sPatched = $aHashes[1]
		$sOriginal = $aHashes[2]
	Else
		Return $aProfile
	EndIf
	If Not StringRegExp($sOriginal, "(?i)^[0-9a-f]{64}$") Or Not StringRegExp($sPatched, "(?i)^[0-9a-f]{64}$") Then Return $aProfile
	If StringUpper($sOriginal) = StringUpper($sPatched) Then Return $aProfile
	If $sPacked <> "" Then
		If Not StringRegExp($sPacked, "(?i)^[0-9a-f]{64}$") Then Return $aProfile
		If StringUpper($sPacked) = StringUpper($sOriginal) Or StringUpper($sPacked) = StringUpper($sPatched) Then Return $aProfile
	EndIf
	If StringStripWS(IniRead($sINIPath, "CustomPatterns", $sKey, ""), 3) = "" Then Return $aProfile
	$aProfile[0] = $sKey
	$aProfile[1] = StringUpper($sOriginal)
	$aProfile[2] = StringUpper($sPatched)
	$aProfile[3] = StringUpper($sPacked)
	Return $aProfile
EndFunc

Func _UpdatedBuildBlockReason($sFilePath)
	Local $aProfile = _UpdatedBuildProfile($sFilePath)
	If $aProfile[0] = "" Then Return ""
	If $aProfile[1] = "" Or $aProfile[2] = "" Then Return "Exact build: invalid registry identity or missing exact patterns for " & $aProfile[0] & ". Both files were preserved."
	Local $sHash = _VerifiedPatchFileHash($sFilePath)
	If $sHash <> $aProfile[1] And $sHash <> $aProfile[2] And ($aProfile[3] = "" Or $sHash <> $aProfile[3]) Then Return "Exact build: input does not match its original or complete output: " & $aProfile[0] & ". Both files were preserved."
	If FileExists($sFilePath & ".bak") Then
		; An Adobe update can leave the previous build's .bak next to the new
		; verified original. That stale backup must not block a fresh patch.
		If _VerifiedPatchFileHash($sFilePath & ".bak") <> $aProfile[1] And $sHash <> $aProfile[1] Then Return "Exact build: preserved backup belongs to a different build or has changed: " & $aProfile[0] & ". Both files were preserved."
	ElseIf $sHash = $aProfile[2] Then
		Return "Exact build: complete output is recognized but its original backup is missing: " & $aProfile[0] & "."
	EndIf
	Return ""
EndFunc

Func _UpdatedBuildHasStaleBackup($sFilePath, $aProfile)
	If Not IsArray($aProfile) Or UBound($aProfile) < 2 Then Return False
	If $aProfile[0] = "" Or $aProfile[1] = "" Then Return False
	If _VerifiedPatchFileHash($sFilePath) <> $aProfile[1] Then Return False
	If Not FileExists($sFilePath & ".bak") Then Return False
	Return _VerifiedPatchFileHash($sFilePath & ".bak") <> $aProfile[1]
EndFunc

Func _UpdatedBuildRefreshStaleBackup($sFilePath, $aProfile)
	If Not _UpdatedBuildHasStaleBackup($sFilePath, $aProfile) Then Return False
	Local $sBackup = $sFilePath & ".bak"
	If Not FileCopy($sFilePath, $sBackup, $FC_OVERWRITE) Then Return False
	FileSetTime($sBackup, "", $FT_MODIFIED)
	If _VerifiedPatchFileHash($sBackup) <> $aProfile[1] Then Return False
	LogWrite(1, "Exact build: replaced stale backup with the verified original for this build: " & $aProfile[0])
	Return True
EndFunc

Func _UpdatedBuildStatus($sFilePath)
	Local $aProfile = _UpdatedBuildProfile($sFilePath)
	If $aProfile[0] = "" Then Return ""
	If $aProfile[1] = "" Or $aProfile[2] = "" Then Return "Unknown"
	Local $sHash = _VerifiedPatchFileHash($sFilePath)
	If $sHash = $aProfile[1] Or ($aProfile[3] <> "" And $sHash = $aProfile[3]) Then Return "Unpatched"
	If $sHash = $aProfile[2] Then Return "Patched"
	If FileExists($sFilePath & ".bak") Then Return "Modified"
	Return "Unknown"
EndFunc

Func _UpdatedBuildVerifyOutput($sFilePath, $aExpectedProfile = 0)
	Local $aProfile = $aExpectedProfile
	If Not IsArray($aProfile) Then $aProfile = _UpdatedBuildProfile($sFilePath)
	If $aProfile[0] = "" Then Return True
	If $aProfile[1] = "" Or $aProfile[2] = "" Or _VerifiedPatchFileHash($sFilePath & ".bak") <> $aProfile[1] Then
		LogWrite(1, "Exact build verification failed: original backup or registry identity is invalid; both files preserved: " & $sFilePath)
		Return False
	EndIf
	If _VerifiedPatchFileHash($sFilePath) = $aProfile[2] Then Return True
	If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = $aProfile[1] Then
		LogWrite(1, "Exact build output is incomplete or unexpected; verified original restored: " & $sFilePath)
	Else
		LogWrite(1, "Exact build rollback failed; preserve and restore the verified original backup: " & $sFilePath & ".bak")
	EndIf
	Return False
EndFunc

; These complete outputs were independently verified from pristine CC inputs.
; Match counts alone cannot establish that all required CC changes were applied.
Func _CreativeCloudNativeProfile($sFilePath)
	Local $aProfile[3] = ["", "", ""]
	Local $sVersion = FileGetVersion($sFilePath)
	Switch StringLower(StringRegExpReplace($sFilePath, "^.*\\", ""))
		Case "appspanelbl.dll"
			If $sVersion = "4.9.0.515" Then
				$aProfile[0] = "E509AFCEC295E12D2720D6EFF90D07E01718BD276C8FD8D12B9B001C1AD4BF26"
				$aProfile[1] = "24CE95302EFCB387C668ECAF97A2054A51E1510A5161F7AD76F7381D203E0ADE"
				$aProfile[2] = "AppsPanelBL 4.9.0.515 (legacy fallback)"
			Else
				$aProfile[0] = "4C1158F488EF264D37311C18C1A99AB3C006507A58E42AA616B8EEC59AF23178"
				$aProfile[1] = "6924F19E5C9EBEA3CC0851D53AE518D3B61CA244D76503ADD83AB5004BF26473"
				$aProfile[2] = "AppsPanelBL 6.11.0.479"
			EndIf
		Case "hdpim.dll"
			If $sVersion = "4.9.0.515" Then
				$aProfile[0] = "0026DFCD26FCB45DD9E6B4C44AF1480292002F48DFE1FB5ACC1FAE730ECCADA1"
				$aProfile[1] = "B7D9CE5158115F559E1D580A1911F3304EFB6F37CC603493CC194292FA3CE36B"
				$aProfile[2] = "HDpim 4.9.0.515 (legacy fallback HDBox)"
			ElseIf $sVersion = "4.3.0.256" Then
				$aProfile[0] = "5725BE2A849EB715C14901B8141E05612B6BC9841C029F499A95EFACCB143ED0"
				$aProfile[1] = "DCF12C992AE5F4D04964ED07E1A9DAA799EAE73C07312534736FC5BDC55260DB"
				$aProfile[2] = "HDpim 4.3.0.256 (legacy fallback HDCore)"
			ElseIf $sVersion = "6.11.1.6" Then
				$aProfile[0] = "FE782426C5D675513933E249A63CE9103F864A0A7FF424005BF7522A2BE9544C"
				$aProfile[1] = "1B65AB2C7E8F98C8A08559F0FC546BADE84E454C79179F83047654C435994F00"
				$aProfile[2] = "HDpim 6.11.1.6 (CC 6.11.1.1.9)"
			Else
				$aProfile[0] = "F522B6A6F43FEDA19351269E82C50B9EE5068198275DEC663260EAAED1CC4AA8"
				$aProfile[1] = "06F6E061CE6C58EDD70A43478F21429D4C6AEBAECDDD03F968B1725211F7A306"
				$aProfile[2] = "HDpim 6.11.0.478"
			EndIf
		Case "containerbl.dll"
			If $sVersion = "4.9.0.515" Then
				$aProfile[0] = "64453903D35884A4973BEFCCC7F7A1EF4261489CEAEF29E66F54637AF8796015"
				$aProfile[1] = "14D36B9C803782D36FFF8ED1790D6649ABD562ED43107AA4FE5B52F748F57D8D"
				$aProfile[2] = "ContainerBL 4.9.0.515 (legacy fallback)"
			ElseIf $sVersion = "6.11.1.6" Then
				$aProfile[0] = "4B3199CE0FC4E765EF84E546A6A4D7C4190282C8D94A6C742FD8A862C75C1E2A"
				$aProfile[1] = "82F69E58BDF0F5E72BC83096072016CCFF3D3C7EE22B7CA437B6C1D409477289"
				$aProfile[2] = "ContainerBL 6.11.1.6 (CC 6.11.1.1.9)"
			Else
				$aProfile[0] = "B37E168453386F28B144E0C5984A52F75A699F2D3D1FD8869BBFEF001C0486AB"
				$aProfile[1] = "2CB7743298F8EFE9F1C5C41C2F243D2E820F69882A55D125946CF95C10F359E6"
				$aProfile[2] = "ContainerBL 6.11.0.483"
			EndIf
	EndSwitch
	Return $aProfile
EndFunc

Func _CreativeCloudNativeBlockReason($sFilePath)
	Local $aProfile = _CreativeCloudNativeProfile($sFilePath)
	If $aProfile[0] = "" Then Return ""
	Local $sHash = _VerifiedPatchFileHash($sFilePath)
	If $sHash <> $aProfile[0] And $sHash <> $aProfile[1] Then _
			Return "Creative Cloud: " & $aProfile[2] & " input is not a verified original or current output. Restore a verified clean backup; newer builds require a separate compatibility check."
	If FileExists($sFilePath & ".bak") Then
		If _VerifiedPatchFileHash($sFilePath & ".bak") <> $aProfile[0] Then _
				Return "Creative Cloud: preserved " & $aProfile[2] & " backup does not match the verified original. Both files were preserved."
	ElseIf $sHash = $aProfile[1] Then
		Return "Creative Cloud: current " & $aProfile[2] & " output is recognized, but its original backup is missing."
	EndIf
	Return ""
EndFunc

Func _CreativeCloudNativeStatus($sFilePath)
	Local $aProfile = _CreativeCloudNativeProfile($sFilePath)
	If $aProfile[0] = "" Then Return ""
	Local $sHash = _VerifiedPatchFileHash($sFilePath)
	If $sHash = $aProfile[0] Then Return "Unpatched"
	If $sHash = $aProfile[1] Then Return "Patched"
	If FileExists($sFilePath & ".bak") Then Return "Modified"
	Return "Unknown"
EndFunc

Func _CreativeCloudNativeVerifyOutput($sFilePath)
	Local $aProfile = _CreativeCloudNativeProfile($sFilePath)
	If $aProfile[0] = "" Then Return True
	If _VerifiedPatchFileHash($sFilePath & ".bak") <> $aProfile[0] Then
		LogWrite(1, "Creative Cloud verification failed: original backup identity is invalid; both files preserved: " & $sFilePath)
		Return False
	EndIf
	If _VerifiedPatchFileHash($sFilePath) = $aProfile[1] Then Return True
	If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = $aProfile[0] Then
		LogWrite(1, "Creative Cloud output is incomplete or unexpected; verified original restored: " & $sFilePath)
	Else
		LogWrite(1, "Creative Cloud output verification and rollback failed; preserve the original .bak and restore before launch: " & $sFilePath)
	EndIf
	Return False
EndFunc

Func _IsAfterEffects2700($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\AfterFXLib\.dll$") And FileGetVersion($sFilePath) = "27.0.0.78"
EndFunc

Func _AfterEffects2700BlockReason($sFilePath)
    If StringRegExp($sFilePath, "(?i)\\AfterFXLib\.dll$") Then
        Local $sVersion = FileGetVersion($sFilePath)
        Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
        If Not IsArray($aMajor) Then Return "After Effects: library version could not be identified; no changes were made."
        If Number($aMajor[0]) = 0 Then Return "After Effects: file version could not be identified; no changes were made."
        If Number($aMajor[0]) < 27 Then Return ""
        If $sVersion <> "27.0.0.78" Then Return "After Effects: this build requires a separate compatibility check; only 27.0.0.78 has a verified profile."
        Local $sHash = _VerifiedPatchFileHash($sFilePath)
        If $sHash <> "C2CC887FAF0CA4A0C575C903313087A6420317705F767E4516739116032950B6" And _
                $sHash <> "723800669C340540276CB1E5F5C2EB23C0D3FA57C5F87E871636A9779788E23E" Then _
                Return "After Effects 27.0.0.78: library differs from the verified build. Restore its verified original backup first."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "C2CC887FAF0CA4A0C575C903313087A6420317705F767E4516739116032950B6" Then _
                    Return "After Effects 27.0.0.78: preserved backup does not match the verified original; both files were preserved."
        ElseIf $sHash = "723800669C340540276CB1E5F5C2EB23C0D3FA57C5F87E871636A9779788E23E" Then
            Return "After Effects 27.0.0.78: the verified original backup is missing."
        EndIf
        Return ""
    EndIf
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe After Effects [^\\]+\\Support Files\\)", 1)
    If IsArray($aRoot) Then
        If FileGetVersion($aRoot[0] & "AfterFXLib.dll") = "27.0.0.78" Then _
                Return "No additional patch required for After Effects 27.0.0.78."
        Local $aSupportMajor = StringRegExp(FileGetVersion($aRoot[0] & "AfterFXLib.dll"), "^(\d+)\.", 1)
        If IsArray($aSupportMajor) Then
            If Number($aSupportMajor[0]) = 0 Then Return "After Effects support files belong to an unidentified build; no changes made."
            If Number($aSupportMajor[0]) >= 27 Then Return "After Effects support files belong to an unverified newer build; no changes made."
        Else
            Return "After Effects support files belong to an unidentified build; no changes made."
        EndIf
    EndIf
    Return ""
EndFunc

Func _AfterEffects2700Status($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\AfterFXLib\.dll$") Then Return ""
    Local $sVersion = FileGetVersion($sFilePath)
    Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
    If IsArray($aMajor) Then
        If Number($aMajor[0]) > 0 And Number($aMajor[0]) < 27 Then Return ""
    EndIf
    If $sVersion = "27.0.0.78" Then
        Switch _VerifiedPatchFileHash($sFilePath)
            Case "C2CC887FAF0CA4A0C575C903313087A6420317705F767E4516739116032950B6"
                Return "Unpatched"
            Case "723800669C340540276CB1E5F5C2EB23C0D3FA57C5F87E871636A9779788E23E"
                Return "Patched"
        EndSwitch
    EndIf
    If FileExists($sFilePath & ".bak") Then Return "Modified"
    Return "Unknown"
EndFunc

Func _AfterEffects2700VerifyOutput($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\AfterFXLib\.dll$") Then Return True
    If FileGetVersion($sFilePath) <> "27.0.0.78" And FileGetVersion($sFilePath & ".bak") <> "27.0.0.78" Then Return True
    If _VerifiedPatchFileHash($sFilePath & ".bak") <> "C2CC887FAF0CA4A0C575C903313087A6420317705F767E4516739116032950B6" Then
        LogWrite(1, "After Effects output verification failed: preserved backup identity is invalid; both files preserved.")
        Return False
    EndIf
    If _VerifiedPatchFileHash($sFilePath) = "723800669C340540276CB1E5F5C2EB23C0D3FA57C5F87E871636A9779788E23E" Then Return True
    If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "C2CC887FAF0CA4A0C575C903313087A6420317705F767E4516739116032950B6" Then
        LogWrite(1, "After Effects output verification failed; verified original restored.")
    Else
        LogWrite(1, "After Effects output verification and rollback failed; preserve the original .bak and restore before launch.")
    EndIf
    Return False
EndFunc

Func _IsIllustrator3100($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\Illustrator\.exe$") And FileGetVersion($sFilePath) = "31.0.0.84"
EndFunc

Func _Illustrator3100BlockReason($sFilePath)
    If StringRegExp($sFilePath, "(?i)\\Illustrator\.exe$") Then
        Local $sVersion = FileGetVersion($sFilePath)
        Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
        If Not IsArray($aMajor) Then Return "Illustrator: executable version could not be identified; no changes were made."
        If Number($aMajor[0]) = 0 Then Return "Illustrator: file version could not be identified; no changes were made."
        If Number($aMajor[0]) < 31 Then Return ""
        If $sVersion <> "31.0.0.84" Then Return "Illustrator: this build requires a separate compatibility check; only 31.0.0.84 has a verified profile."
        Local $sHash = _VerifiedPatchFileHash($sFilePath)
        If $sHash <> "4B4A2235E1364712E88E48A826AA0E41345238D3B3D666F20B67A2A660186E3F" And _
                $sHash <> "5D844E5B4E6CE259FF886D5ADC3C7C393D4DB26A061CD4C1975872A4B0B6A31E" Then _
                Return "Illustrator 31.0.0.84: executable differs from the verified build. Restore its verified original backup first."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "4B4A2235E1364712E88E48A826AA0E41345238D3B3D666F20B67A2A660186E3F" Then _
                    Return "Illustrator 31.0.0.84: preserved backup does not match the verified original; both files were preserved."
        ElseIf $sHash = "5D844E5B4E6CE259FF886D5ADC3C7C393D4DB26A061CD4C1975872A4B0B6A31E" Then
            Return "Illustrator 31.0.0.84: the verified original backup is missing."
        EndIf
        Return ""
    EndIf
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Illustrator [^\\]+\\)", 1)
    If IsArray($aRoot) Then
        If FileGetVersion($aRoot[0] & "Support Files\Contents\Windows\Illustrator.exe") = "31.0.0.84" Then _
                Return "No additional patch required for Illustrator 31.0.0.84."
        Local $aSupportMajor = StringRegExp(FileGetVersion($aRoot[0] & "Support Files\Contents\Windows\Illustrator.exe"), "^(\d+)\.", 1)
        If IsArray($aSupportMajor) Then
            If Number($aSupportMajor[0]) = 0 Then Return "Illustrator support files belong to an unidentified build; no changes made."
            If Number($aSupportMajor[0]) >= 31 Then Return "Illustrator support files belong to an unverified newer build; no changes made."
        Else
            Return "Illustrator support files belong to an unidentified build; no changes made."
        EndIf
    EndIf
    Return ""
EndFunc

Func _Illustrator3100Status($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Illustrator\.exe$") Then Return ""
    Local $sVersion = FileGetVersion($sFilePath)
    Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
    If IsArray($aMajor) Then
        If Number($aMajor[0]) > 0 And Number($aMajor[0]) < 31 Then Return ""
    EndIf
    If $sVersion = "31.0.0.84" Then
        Switch _VerifiedPatchFileHash($sFilePath)
            Case "4B4A2235E1364712E88E48A826AA0E41345238D3B3D666F20B67A2A660186E3F"
                Return "Unpatched"
            Case "5D844E5B4E6CE259FF886D5ADC3C7C393D4DB26A061CD4C1975872A4B0B6A31E"
                Return "Patched"
        EndSwitch
    EndIf
    If FileExists($sFilePath & ".bak") Then Return "Modified"
    Return "Unknown"
EndFunc

Func _Illustrator3100VerifyOutput($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Illustrator\.exe$") Then Return True
    If FileGetVersion($sFilePath) <> "31.0.0.84" And FileGetVersion($sFilePath & ".bak") <> "31.0.0.84" Then Return True
    If _VerifiedPatchFileHash($sFilePath & ".bak") <> "4B4A2235E1364712E88E48A826AA0E41345238D3B3D666F20B67A2A660186E3F" Then
        LogWrite(1, "Illustrator output verification failed: preserved backup identity is invalid; both files preserved.")
        Return False
    EndIf
    If _VerifiedPatchFileHash($sFilePath) = "5D844E5B4E6CE259FF886D5ADC3C7C393D4DB26A061CD4C1975872A4B0B6A31E" Then Return True
    If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "4B4A2235E1364712E88E48A826AA0E41345238D3B3D666F20B67A2A660186E3F" Then
        LogWrite(1, "Illustrator output verification failed; verified original restored.")
    Else
        LogWrite(1, "Illustrator output verification and rollback failed; preserve the original .bak and restore before launch.")
    EndIf
    Return False
EndFunc

Func _IsPremiere2700($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\Adobe Premiere Pro\.exe$") And FileGetVersion($sFilePath) = "27.0.0.88"
EndFunc

Func _Premiere2700BlockReason($sFilePath)
    If StringRegExp($sFilePath, "(?i)\\Adobe Premiere Pro\.exe$") Then
        Local $sVersion = FileGetVersion($sFilePath)
        Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
        If Not IsArray($aMajor) Then Return "Premiere Pro: executable version could not be identified; no changes were made."
        If Number($aMajor[0]) = 0 Then Return "Premiere Pro: file version could not be identified; no changes were made."
        If Number($aMajor[0]) < 27 Then Return ""
        If $sVersion <> "27.0.0.88" Then Return "Premiere Pro: this build requires a separate compatibility check; only 27.0.0.88 has a verified profile."
        Local $sHash = _VerifiedPatchFileHash($sFilePath)
        If $sHash <> "CE84C231D3D73DB74F2652A825820094E497443B0A0B56E60974D818050B9A9A" And _
                $sHash <> "A9A7757E7055B65184D4B6FEB008231F06729D6001D14EA926EE82B98F3B1CAA" Then _
                Return "Premiere Pro 27.0.0.88: executable differs from the verified build. Restore its verified original backup first."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "CE84C231D3D73DB74F2652A825820094E497443B0A0B56E60974D818050B9A9A" Then _
                    Return "Premiere Pro 27.0.0.88: preserved backup does not match the verified original; both files were preserved."
        ElseIf $sHash = "A9A7757E7055B65184D4B6FEB008231F06729D6001D14EA926EE82B98F3B1CAA" Then
            Return "Premiere Pro 27.0.0.88: the verified original backup is missing."
        EndIf
        Return ""
    EndIf
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Premiere Pro [^\\]+\\)", 1)
    If IsArray($aRoot) Then
        If FileGetVersion($aRoot[0] & "Adobe Premiere Pro.exe") = "27.0.0.88" Then _
                Return "No additional patch required for Premiere Pro 27.0.0.88."
        Local $aSupportMajor = StringRegExp(FileGetVersion($aRoot[0] & "Adobe Premiere Pro.exe"), "^(\d+)\.", 1)
        If IsArray($aSupportMajor) Then
            If Number($aSupportMajor[0]) = 0 Then Return "Premiere Pro support files belong to an unidentified build; no changes made."
            If Number($aSupportMajor[0]) >= 27 Then Return "Premiere Pro support files belong to an unverified newer build; no changes made."
        Else
            Return "Premiere Pro support files belong to an unidentified build; no changes made."
        EndIf
    EndIf
    Return ""
EndFunc

Func _Premiere2700Status($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Adobe Premiere Pro\.exe$") Then Return ""
    Local $sVersion = FileGetVersion($sFilePath)
    Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
    If IsArray($aMajor) Then
        If Number($aMajor[0]) > 0 And Number($aMajor[0]) < 27 Then Return ""
    EndIf
    If $sVersion = "27.0.0.88" Then
        Switch _VerifiedPatchFileHash($sFilePath)
            Case "CE84C231D3D73DB74F2652A825820094E497443B0A0B56E60974D818050B9A9A"
                Return "Unpatched"
            Case "A9A7757E7055B65184D4B6FEB008231F06729D6001D14EA926EE82B98F3B1CAA"
                Return "Patched"
        EndSwitch
    EndIf
    If FileExists($sFilePath & ".bak") Then Return "Modified"
    Return "Unknown"
EndFunc

Func _Premiere2700VerifyOutput($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Adobe Premiere Pro\.exe$") Then Return True
    If FileGetVersion($sFilePath) <> "27.0.0.88" And FileGetVersion($sFilePath & ".bak") <> "27.0.0.88" Then Return True
    If _VerifiedPatchFileHash($sFilePath & ".bak") <> "CE84C231D3D73DB74F2652A825820094E497443B0A0B56E60974D818050B9A9A" Then
        LogWrite(1, "Premiere Pro output verification failed: preserved backup identity is invalid; both files preserved.")
        Return False
    EndIf
    If _VerifiedPatchFileHash($sFilePath) = "A9A7757E7055B65184D4B6FEB008231F06729D6001D14EA926EE82B98F3B1CAA" Then Return True
    If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "CE84C231D3D73DB74F2652A825820094E497443B0A0B56E60974D818050B9A9A" Then
        LogWrite(1, "Premiere Pro output verification failed; verified original restored.")
    Else
        LogWrite(1, "Premiere Pro output verification and rollback failed; preserve the original .bak and restore before launch.")
    EndIf
    Return False
EndFunc

Func _IsMediaEncoder2700($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\Adobe Media Encoder\.exe$") And FileGetVersion($sFilePath) = "27.0.0.72"
EndFunc

Func _MediaEncoder2700BlockReason($sFilePath)
    If StringRegExp($sFilePath, "(?i)\\Adobe Media Encoder\.exe$") Then
        Local $sVersion = FileGetVersion($sFilePath)
        Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
        If Not IsArray($aMajor) Then Return "Media Encoder: executable version could not be identified; no changes were made."
        If Number($aMajor[0]) = 0 Then Return "Media Encoder: file version could not be identified; no changes were made."
        If Number($aMajor[0]) < 27 Then Return ""
        If $sVersion <> "27.0.0.72" Then Return "Media Encoder: this build requires a separate compatibility check; only 27.0.0.72 has a verified profile."
        Local $sHash = _VerifiedPatchFileHash($sFilePath)
        If $sHash <> "FF66CE033C7A6E9FEA6C43ECC13DB5B6E0231E0EFB738CC68738DEC6116AD888" And _
                $sHash <> "3199D42BEC5D5B330E576DED962FBD39C056F6C54BEB53D75EDE2F42813FD56A" Then _
                Return "Media Encoder 27.0.0.72: executable differs from the verified build. Restore its verified original backup first."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "FF66CE033C7A6E9FEA6C43ECC13DB5B6E0231E0EFB738CC68738DEC6116AD888" Then _
                    Return "Media Encoder 27.0.0.72: preserved backup does not match the verified original; both files were preserved."
        ElseIf $sHash = "3199D42BEC5D5B330E576DED962FBD39C056F6C54BEB53D75EDE2F42813FD56A" Then
            Return "Media Encoder 27.0.0.72: the verified original backup is missing."
        EndIf
        Return ""
    EndIf
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Media Encoder [^\\]+\\)", 1)
    If IsArray($aRoot) Then
        If FileGetVersion($aRoot[0] & "Adobe Media Encoder.exe") = "27.0.0.72" Then _
                Return "No additional patch required for Media Encoder 27.0.0.72."
        Local $aSupportMajor = StringRegExp(FileGetVersion($aRoot[0] & "Adobe Media Encoder.exe"), "^(\d+)\.", 1)
        If IsArray($aSupportMajor) Then
            If Number($aSupportMajor[0]) = 0 Then Return "Media Encoder support files belong to an unidentified build; no changes made."
            If Number($aSupportMajor[0]) >= 27 Then Return "Media Encoder support files belong to an unverified newer build; no changes made."
        Else
            Return "Media Encoder support files belong to an unidentified build; no changes made."
        EndIf
    EndIf
    Return ""
EndFunc

Func _MediaEncoder2700Status($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Adobe Media Encoder\.exe$") Then Return ""
    Local $sVersion = FileGetVersion($sFilePath)
    Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
    If IsArray($aMajor) Then
        If Number($aMajor[0]) > 0 And Number($aMajor[0]) < 27 Then Return ""
    EndIf
    If $sVersion = "27.0.0.72" Then
        Switch _VerifiedPatchFileHash($sFilePath)
            Case "FF66CE033C7A6E9FEA6C43ECC13DB5B6E0231E0EFB738CC68738DEC6116AD888"
                Return "Unpatched"
            Case "3199D42BEC5D5B330E576DED962FBD39C056F6C54BEB53D75EDE2F42813FD56A"
                Return "Patched"
        EndSwitch
    EndIf
    If FileExists($sFilePath & ".bak") Then Return "Modified"
    Return "Unknown"
EndFunc

Func _MediaEncoder2700VerifyOutput($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Adobe Media Encoder\.exe$") Then Return True
    If FileGetVersion($sFilePath) <> "27.0.0.72" And FileGetVersion($sFilePath & ".bak") <> "27.0.0.72" Then Return True
    If _VerifiedPatchFileHash($sFilePath & ".bak") <> "FF66CE033C7A6E9FEA6C43ECC13DB5B6E0231E0EFB738CC68738DEC6116AD888" Then
        LogWrite(1, "Media Encoder output verification failed: preserved backup identity is invalid; both files preserved.")
        Return False
    EndIf
    If _VerifiedPatchFileHash($sFilePath) = "3199D42BEC5D5B330E576DED962FBD39C056F6C54BEB53D75EDE2F42813FD56A" Then Return True
    If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "FF66CE033C7A6E9FEA6C43ECC13DB5B6E0231E0EFB738CC68738DEC6116AD888" Then
        LogWrite(1, "Media Encoder output verification failed; verified original restored.")
    Else
        LogWrite(1, "Media Encoder output verification and rollback failed; preserve the original .bak and restore before launch.")
    EndIf
    Return False
EndFunc

Func _IsPhotoshop2800($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\Photoshop\.exe$") And FileGetVersion($sFilePath) = "28.0.0.20"
EndFunc

Func _Photoshop2800BlockReason($sFilePath)
    If StringRegExp($sFilePath, "(?i)\\Photoshop\.exe$") Then
        Local $sVersion = FileGetVersion($sFilePath)
        Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
        If Not IsArray($aMajor) Then Return "Photoshop: executable version could not be identified; no changes were made."
        If Number($aMajor[0]) = 0 Then Return "Photoshop: file version could not be identified; no changes were made."
        If Number($aMajor[0]) < 28 Then
            Local $aMinor = StringRegExp($sVersion, "^\d+\.(\d+)\.", 1)
            If Number($aMajor[0]) = 27 And IsArray($aMinor) And Number($aMinor[0]) >= 2 And $sVersion <> "27.11.0.26" Then
                Return "Photoshop: this build requires a separate compatibility check; only 27.2.0.15 and 27.11.0.26 have verified Photoshop 2026 profiles."
            EndIf
            Return ""
        EndIf
        If $sVersion <> "28.0.0.20" Then Return "Photoshop: this build requires a separate compatibility check; only 28.0.0.20 has a verified profile."
        Local $sHash = _VerifiedPatchFileHash($sFilePath)
        If $sHash = "569C310E5EE75A12A4450C24394EFBE2D901948A7683DD7FF7DF5A1873A87AF2" Then _
                Return "Photoshop 28.0.0.20: previous patch prevents online panels from loading. Restore its verified original backup, then patch again."
        If $sHash <> "29C6F8A3C3AE07BC49D26BFF7343EFE39FC0265C526B767B67E5106EFC836C8E" And _
                $sHash <> "DA5CFF2B6FE1DEBD01ACEA1D59CD93BE8C086F3A09959A9E9B274746EE922C43" Then _
                Return "Photoshop 28.0.0.20: executable differs from the verified build. Restore its verified original backup first."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "29C6F8A3C3AE07BC49D26BFF7343EFE39FC0265C526B767B67E5106EFC836C8E" Then _
                    Return "Photoshop 28.0.0.20: preserved backup does not match the verified original; both files were preserved."
        ElseIf $sHash = "DA5CFF2B6FE1DEBD01ACEA1D59CD93BE8C086F3A09959A9E9B274746EE922C43" Then
            Return "Photoshop 28.0.0.20: the verified original backup is missing."
        EndIf
        Return ""
    EndIf
    If _IsPhotoshop2800Neural($sFilePath) Then
        Local $iNeuralState = _Photoshop2800NeuralState($sFilePath)
        If $iNeuralState = -2 Then Return "Photoshop Neural Filters: script differs from the reviewed payload."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "4CD882A288E4D5FF3961879F2485450CDD8324B3ABFBF1942272FEFB87864439" Then Return "Photoshop Neural Filters: original backup differs from the reviewed payload."
        ElseIf $iNeuralState = 1 Then
            Return "Photoshop Neural Filters: original backup is missing."
        EndIf
        Return ""
    EndIf
    If _IsPhotoshop2800Home($sFilePath) Then
        Local $iState = _Photoshop2800HomeState($sFilePath)
        If $iState = -2 Then Return "Photoshop 28.0.0.20: active Home Screen differs from the verified build."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "FD1BC42CD5BB5A341E707B0BB1938651B69225A1CD0A04A8AE25B272664FD27B" Then Return "Photoshop 28.0.0.20: Home Screen original backup differs from the verified build."
        ElseIf $iState = 1 Then
            Return "Photoshop 28.0.0.20: Home Screen original backup is missing."
        EndIf
        Return ""
    EndIf
    If _IsPhotoshop281Home($sFilePath) Then
        Local $iState = _Photoshop281HomeState($sFilePath)
        If $iState = -2 Then Return "Photoshop 28.1.0.12: active Home Screen differs from the verified build."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "9A2AABEBC486F9C783894D599E506CE216539A1F9A2B43958C4AB4259EF1E22E" Then Return "Photoshop 28.1.0.12: Home Screen original backup differs from the verified build."
        ElseIf $iState = 1 Then
            Return "Photoshop 28.1.0.12: Home Screen original backup is missing."
        EndIf
        Return ""
    EndIf
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Photoshop [^\\]+\\)", 1)
    If IsArray($aRoot) Then
        If FileGetVersion($aRoot[0] & "Photoshop.exe") = "28.0.0.20" Then _
                Return "No additional patch required for Photoshop 28.0.0.20."
        Local $aSupportMajor = StringRegExp(FileGetVersion($aRoot[0] & "Photoshop.exe"), "^(\d+)\.", 1)
        If IsArray($aSupportMajor) Then
            If Number($aSupportMajor[0]) = 0 Then Return "Photoshop support files belong to an unidentified build; no changes made."
            If Number($aSupportMajor[0]) >= 28 Then Return "Photoshop support files belong to an unverified newer build; no changes made."
        Else
            Return "Photoshop support files belong to an unidentified build; no changes made."
        EndIf
    EndIf
    Return ""
EndFunc

Func _Photoshop2800Status($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Photoshop\.exe$") Then Return ""
    Local $sVersion = FileGetVersion($sFilePath)
    Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
    If IsArray($aMajor) Then
        If Number($aMajor[0]) > 0 And Number($aMajor[0]) < 28 Then Return ""
    EndIf
    If $sVersion = "28.0.0.20" Then
        Switch _VerifiedPatchFileHash($sFilePath)
            Case "29C6F8A3C3AE07BC49D26BFF7343EFE39FC0265C526B767B67E5106EFC836C8E"
                Return "Unpatched"
            Case "DA5CFF2B6FE1DEBD01ACEA1D59CD93BE8C086F3A09959A9E9B274746EE922C43"
                Return "Patched"
        EndSwitch
    EndIf
    If FileExists($sFilePath & ".bak") Then Return "Modified"
    Return "Unknown"
EndFunc

Func _Photoshop2800VerifyOutput($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Photoshop\.exe$") Then Return True
    If FileGetVersion($sFilePath) <> "28.0.0.20" And FileGetVersion($sFilePath & ".bak") <> "28.0.0.20" Then Return True
    If _VerifiedPatchFileHash($sFilePath & ".bak") <> "29C6F8A3C3AE07BC49D26BFF7343EFE39FC0265C526B767B67E5106EFC836C8E" Then
        LogWrite(1, "Photoshop output verification failed: preserved backup identity is invalid; both files preserved.")
        Return False
    EndIf
    If _VerifiedPatchFileHash($sFilePath) = "DA5CFF2B6FE1DEBD01ACEA1D59CD93BE8C086F3A09959A9E9B274746EE922C43" Then Return True
    If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "29C6F8A3C3AE07BC49D26BFF7343EFE39FC0265C526B767B67E5106EFC836C8E" Then
        LogWrite(1, "Photoshop output verification failed; verified original restored.")
    Else
        LogWrite(1, "Photoshop output verification and rollback failed; preserve the original .bak and restore before launch.")
    EndIf
    Return False
EndFunc

Func _IsPhotoshop2800Neural($sFilePath)
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Photoshop [^\\]+\\)Required\\UXP\\com\.adobe\.nfp\.gallery\\js\\143\.js$", 1)
    If Not IsArray($aRoot) Then Return False
    Switch FileGetVersion($aRoot[0] & "Photoshop.exe")
        Case "28.0.0.20"
            Return True
        Case "28.0.1.8", "28.1.0.12"
            Return StringRegExp($aRoot[0], "(?i)\\Adobe Photoshop 2027\\$")
        Case "28.2.0.3774"
            Return StringRegExp($aRoot[0], "(?i)\\Adobe Photoshop \(Beta\)\\$")
    EndSwitch
    Return False
EndFunc

Func _Photoshop2800NeuralState($sFilePath)
    If Not _IsPhotoshop2800Neural($sFilePath) Then Return -1
    Switch _VerifiedPatchFileHash($sFilePath)
        Case "4CD882A288E4D5FF3961879F2485450CDD8324B3ABFBF1942272FEFB87864439"
            Return 0
        Case "42315B649A91602FCBEA1D5A513657F24B3732552F1B45E4F4C0517E2A407399"
            Return 1
    EndSwitch
    Return -2
EndFunc

Func _IsCcxStartSharedHome($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\Common Files\\Adobe\\UXP\\extensions\\com\.adobe\.ccx\.start-10\.16\.4\\js\\6\.js$")
EndFunc

Func _IsPhotoshop2800Home($sFilePath)
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Photoshop [^\\]+\\)Required\\UXP\\com\.adobe\.ccx\.start\\js\\6\.js$", 1)
    If Not IsArray($aRoot) Then Return False
    Return FileGetVersion($aRoot[0] & "Photoshop.exe") = "28.0.0.20"
EndFunc

Func _Photoshop2800HomeState($sFilePath)
    If Not _IsPhotoshop2800Home($sFilePath) Then Return -1
    Switch _VerifiedPatchFileHash($sFilePath)
        Case "FD1BC42CD5BB5A341E707B0BB1938651B69225A1CD0A04A8AE25B272664FD27B"
            Return 0
        Case "BD0FDA11CD4E12C38BB302DAC66F918607212E64116163AF32237A62F84921B4"
            Return 1
    EndSwitch
    Return -2
EndFunc

Func _IsPhotoshop281Home($sFilePath)
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Photoshop [^\\]+\\)Required\\UXP\\com\.adobe\.ccx\.start\\js\\6\.js$", 1)
    If Not IsArray($aRoot) Then Return False
    Return FileGetVersion($aRoot[0] & "Photoshop.exe") = "28.1.0.12"
EndFunc

Func _Photoshop281HomeState($sFilePath)
    If Not _IsPhotoshop281Home($sFilePath) Then Return -1
    Switch _VerifiedPatchFileHash($sFilePath)
        Case "9A2AABEBC486F9C783894D599E506CE216539A1F9A2B43958C4AB4259EF1E22E"
            Return 0
        Case "D64FDEEE654F029F9050BA62E4D49FA278BFBFBCC81C640431AAC953CAD9425F"
            Return 1
    EndSwitch
    Return -2
EndFunc

Func _IsLightroomClassic160($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\Adobe Lightroom Classic\\Lightroom\.exe$") And _
            (FileGetVersion($sFilePath) = "16.0.0.13" Or FileGetVersion($sFilePath) = "16.0.1.1")
EndFunc

Func _IsLightroomClassic161($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\Adobe Lightroom Classic\\Lightroom\.exe$") And FileGetVersion($sFilePath) = "16.0.1.1"
EndFunc

Func _LightroomClassic160BlockReason($sFilePath)
    If StringRegExp($sFilePath, "(?i)\\Adobe Lightroom Classic\\Lightroom\.exe$") Then
        Local $sVersion = FileGetVersion($sFilePath)
        Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
        If Not IsArray($aMajor) Then Return "Lightroom Classic: executable version could not be identified; no changes were made."
        If Number($aMajor[0]) = 0 Then Return "Lightroom Classic: file version could not be identified; no changes were made."
        If Number($aMajor[0]) < 16 Then Return ""
        Local $sOriginal, $sPatched
        Switch $sVersion
            Case "16.0.0.13"
                $sOriginal = "20CD0408290FB2043D6DADB28EE69096D76105879FB3AA10475DEAE19E3A53EE"
                $sPatched = "139E1164EA65EA07F820BBCF091C05557320270AD6CA9E7794933CE72439F627"
            Case "16.0.1.1"
                $sOriginal = "BF633604E036D259670511971F12F681D81A9DF6186D2C594005E88A05E905FB"
                $sPatched = "43355F06CCA8B2D9AC69B0C1D99BF9A804777A3C89E49FC5CC1B9D2F3FFBFFB0"
            Case Else
                Return "Lightroom Classic: this build requires a separate compatibility check; only 16.0.0.13 and 16.0.1.1 have verified profiles."
        EndSwitch
        Local $sHash = _VerifiedPatchFileHash($sFilePath)
        If $sHash <> $sOriginal And $sHash <> $sPatched Then _
                Return "Lightroom Classic " & $sVersion & ": Lightroom.exe differs from the verified build. Restore its verified original backup first."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> $sOriginal Then _
                    Return "Lightroom Classic " & $sVersion & ": preserved backup does not match the verified original; both files were preserved."
        ElseIf $sHash = $sPatched Then
            Return "Lightroom Classic " & $sVersion & ": the verified original backup is missing."
        EndIf
        Return ""
    EndIf
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe Lightroom Classic\\)", 1)
    If IsArray($aRoot) Then
        Local $sPrimary = FileGetVersion($aRoot[0] & "Lightroom.exe")
        If $sPrimary = "16.0.0.13" Or $sPrimary = "16.0.1.1" Then _
                Return "No additional patch required for Lightroom Classic " & $sPrimary & "."
        Local $aSupportMajor = StringRegExp($sPrimary, "^(\d+)\.", 1)
        If IsArray($aSupportMajor) Then
            If Number($aSupportMajor[0]) = 0 Then Return "Lightroom Classic support files belong to an unidentified build; no changes made."
            If Number($aSupportMajor[0]) >= 16 Then Return "Lightroom Classic support files belong to an unverified newer build; no changes made."
        Else
            Return "Lightroom Classic support files belong to an unidentified build; no changes made."
        EndIf
    EndIf
    Return ""
EndFunc

Func _LightroomClassic160Status($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Adobe Lightroom Classic\\Lightroom\.exe$") Then Return ""
    Local $sVersion = FileGetVersion($sFilePath)
    Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
    If IsArray($aMajor) Then
        If Number($aMajor[0]) > 0 And Number($aMajor[0]) < 16 Then Return ""
    EndIf
    If $sVersion = "16.0.0.13" Or $sVersion = "16.0.1.1" Then
        Local $sOriginal, $sPatched
        If $sVersion = "16.0.0.13" Then
            $sOriginal = "20CD0408290FB2043D6DADB28EE69096D76105879FB3AA10475DEAE19E3A53EE"
            $sPatched = "139E1164EA65EA07F820BBCF091C05557320270AD6CA9E7794933CE72439F627"
        Else
            $sOriginal = "BF633604E036D259670511971F12F681D81A9DF6186D2C594005E88A05E905FB"
            $sPatched = "43355F06CCA8B2D9AC69B0C1D99BF9A804777A3C89E49FC5CC1B9D2F3FFBFFB0"
        EndIf
        Local $sHash = _VerifiedPatchFileHash($sFilePath)
        If $sHash = $sOriginal Then Return "Unpatched"
        If $sHash = $sPatched Then Return "Patched"
    EndIf
    If FileExists($sFilePath & ".bak") Then Return "Modified"
    Return "Unknown"
EndFunc

Func _LightroomClassic160VerifyOutput($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Adobe Lightroom Classic\\Lightroom\.exe$") Then Return True
    Local $sVersion = FileGetVersion($sFilePath)
    If $sVersion = "16.0.0.13" Then
        If _VerifiedPatchFileHash($sFilePath & ".bak") <> "20CD0408290FB2043D6DADB28EE69096D76105879FB3AA10475DEAE19E3A53EE" Then
            LogWrite(1, "Lightroom Classic output verification failed: preserved backup identity is invalid; both files preserved.")
            Return False
        EndIf
        If _VerifiedPatchFileHash($sFilePath) = "139E1164EA65EA07F820BBCF091C05557320270AD6CA9E7794933CE72439F627" Then Return True
        If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "20CD0408290FB2043D6DADB28EE69096D76105879FB3AA10475DEAE19E3A53EE" Then
            LogWrite(1, "Lightroom Classic output verification failed; verified original restored.")
        Else
            LogWrite(1, "Lightroom Classic output verification and rollback failed; preserve the original .bak and restore before launch.")
        EndIf
        Return False
    ElseIf $sVersion = "16.0.1.1" Then
        If _VerifiedPatchFileHash($sFilePath & ".bak") <> "BF633604E036D259670511971F12F681D81A9DF6186D2C594005E88A05E905FB" Then
            LogWrite(1, "Lightroom Classic output verification failed: preserved backup identity is invalid; both files preserved.")
            Return False
        EndIf
        If _VerifiedPatchFileHash($sFilePath) = "43355F06CCA8B2D9AC69B0C1D99BF9A804777A3C89E49FC5CC1B9D2F3FFBFFB0" Then Return True
        If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "BF633604E036D259670511971F12F681D81A9DF6186D2C594005E88A05E905FB" Then
            LogWrite(1, "Lightroom Classic output verification failed; verified original restored.")
        Else
            LogWrite(1, "Lightroom Classic output verification and rollback failed; preserve the original .bak and restore before launch.")
        EndIf
        Return False
    EndIf
    Return True
EndFunc

Func _IsLightroomClassic156($sFilePath)
	Return StringRegExp($sFilePath, "(?i)\\Adobe Lightroom Classic\\Lightroom\.exe$") And FileGetVersion($sFilePath) = "15.6.0.2"
EndFunc

Func _LightroomClassic156VerifyOutput($sFilePath)
	If Not StringRegExp($sFilePath, "(?i)\\Adobe Lightroom Classic\\Lightroom\.exe$") Or FileGetVersion($sFilePath & ".bak") <> "15.6.0.2" Then Return True
	If _VerifiedPatchFileHash($sFilePath & ".bak") <> "CC1C6D366E8C789A9B2B7E01D9B75007BE9EA3377ABA6EEBC3B96A24BE7F4AB3" Then
		LogWrite(1, "Lightroom output verification failed; the preserved backup is not the verified original.")
		Return False
	EndIf
	If _VerifiedPatchFileHash($sFilePath) = "6158824E128DDD4ACD8778001529B8F571A874FD0A4C8AD4CB1BFDCC37C87A03" Then Return True
	If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "CC1C6D366E8C789A9B2B7E01D9B75007BE9EA3377ABA6EEBC3B96A24BE7F4AB3" Then
		LogWrite(1, "Lightroom output verification failed; original restored.")
	Else
		LogWrite(1, "Lightroom output verification failed; restore from the preserved .bak is required.")
	EndIf
	Return False
EndFunc

Func _IsInDesign2200($sFilePath)
    Return StringRegExp($sFilePath, "(?i)\\Public\.dll$") And FileGetVersion($sFilePath) = "22.0.0.104"
EndFunc

Func _InDesign2200BlockReason($sFilePath)
    If StringRegExp($sFilePath, "(?i)\\Public\.dll$") Then
        Local $sVersion = FileGetVersion($sFilePath)
        Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
        If Not IsArray($aMajor) Then Return "InDesign: executable version could not be identified; no changes were made."
        If Number($aMajor[0]) = 0 Then Return "InDesign: file version could not be identified; no changes were made."
        If Number($aMajor[0]) < 22 Then Return ""
        If $sVersion <> "22.0.0.104" Then Return "InDesign: this build requires a separate compatibility check; only 22.0.0.104 has a verified profile."
        Local $sHash = _VerifiedPatchFileHash($sFilePath)
        If $sHash <> "2D7DB756CFEA6F367BA056A2F79B41955AC6EE20A3AAD3FAAC2A5F5EE477847D" And _
                $sHash <> "8DF74F2B5EAFB0774E8B621B815D5837E6742AD864A5A36EE08378C70E33F66E" Then _
                Return "InDesign 22.0.0.104: Public.dll differs from the verified build. Restore its verified original backup first."
        If FileExists($sFilePath & ".bak") Then
            If _VerifiedPatchFileHash($sFilePath & ".bak") <> "2D7DB756CFEA6F367BA056A2F79B41955AC6EE20A3AAD3FAAC2A5F5EE477847D" Then _
                    Return "InDesign 22.0.0.104: preserved backup does not match the verified original; both files were preserved."
        ElseIf $sHash = "8DF74F2B5EAFB0774E8B621B815D5837E6742AD864A5A36EE08378C70E33F66E" Then
            Return "InDesign 22.0.0.104: the verified original backup is missing."
        EndIf
        Return ""
    EndIf
    Local $aRoot = StringRegExp($sFilePath, "(?i)^(.*\\Adobe InDesign [^\\]+\\)", 1)
    If IsArray($aRoot) Then
        If FileGetVersion($aRoot[0] & "InDesign.exe") = "22.0.0.104" Then _
                Return "No additional patch required for InDesign 22.0.0.104."
        Local $aSupportMajor = StringRegExp(FileGetVersion($aRoot[0] & "InDesign.exe"), "^(\d+)\.", 1)
        If IsArray($aSupportMajor) Then
            If Number($aSupportMajor[0]) = 0 Then Return "InDesign support files belong to an unidentified build; no changes made."
            If Number($aSupportMajor[0]) >= 22 Then Return "InDesign support files belong to an unverified newer build; no changes made."
        Else
            Return "InDesign support files belong to an unidentified build; no changes made."
        EndIf
    EndIf
    Return ""
EndFunc

Func _InDesign2200Status($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Public\.dll$") Then Return ""
    Local $sVersion = FileGetVersion($sFilePath)
    Local $aMajor = StringRegExp($sVersion, "^(\d+)\.", 1)
    If IsArray($aMajor) Then
        If Number($aMajor[0]) > 0 And Number($aMajor[0]) < 22 Then Return ""
    EndIf
    If $sVersion = "22.0.0.104" Then
        Switch _VerifiedPatchFileHash($sFilePath)
            Case "2D7DB756CFEA6F367BA056A2F79B41955AC6EE20A3AAD3FAAC2A5F5EE477847D"
                Return "Unpatched"
            Case "8DF74F2B5EAFB0774E8B621B815D5837E6742AD864A5A36EE08378C70E33F66E"
                Return "Patched"
        EndSwitch
    EndIf
    If FileExists($sFilePath & ".bak") Then Return "Modified"
    Return "Unknown"
EndFunc

Func _InDesign2200VerifyOutput($sFilePath)
    If Not StringRegExp($sFilePath, "(?i)\\Public\.dll$") Then Return True
    If FileGetVersion($sFilePath) <> "22.0.0.104" And FileGetVersion($sFilePath & ".bak") <> "22.0.0.104" Then Return True
    If _VerifiedPatchFileHash($sFilePath & ".bak") <> "2D7DB756CFEA6F367BA056A2F79B41955AC6EE20A3AAD3FAAC2A5F5EE477847D" Then
        LogWrite(1, "InDesign output verification failed: preserved backup identity is invalid; both files preserved.")
        Return False
    EndIf
    If _VerifiedPatchFileHash($sFilePath) = "8DF74F2B5EAFB0774E8B621B815D5837E6742AD864A5A36EE08378C70E33F66E" Then Return True
    If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "2D7DB756CFEA6F367BA056A2F79B41955AC6EE20A3AAD3FAAC2A5F5EE477847D" Then
        LogWrite(1, "InDesign output verification failed; verified original restored.")
    Else
        LogWrite(1, "InDesign output verification and rollback failed; preserve the original .bak and restore before launch.")
    EndIf
    Return False
EndFunc

Func _IsInDesign216($sFilePath)
	Return StringRegExp($sFilePath, "(?i)\\Public\.dll$") And FileGetVersion($sFilePath) = "21.6.0.57"
EndFunc

Func _InDesign216VerifyOutput($sFilePath)
	If Not StringRegExp($sFilePath, "(?i)\\Public\.dll$") Or FileGetVersion($sFilePath & ".bak") <> "21.6.0.57" Then Return True
	If _VerifiedPatchFileHash($sFilePath) = "A0DC11EA1F8F416BDF5A80A570EE4D1E3225423DA43ECE0C0418E901D77EA674" Then Return True
	If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) Then
		LogWrite(1, "InDesign output verification failed; original restored.")
	Else
		LogWrite(1, "InDesign output verification failed; restore from the preserved .bak is required.")
	EndIf
	Return False
EndFunc

Func _IsPhotoshop2711($sFilePath)
	Return StringRegExp($sFilePath, "(?i)\\Photoshop\.exe$") And FileGetVersion($sFilePath) = "27.11.0.26"
EndFunc

; Creative Cloud 6.11.1 (component files 4.9.0.515) is patched with the same
; generic Acc2/Acc3 sites that official GenP v4.2.1 uses. The 4.2.2 6.11.0
; patterns are build-specific and do not match the 6.11.1 binaries.
Func _CC6111PatternKey($sFilePath)
	Local $sVersion = FileGetVersion($sFilePath)
	Switch StringLower(StringRegExpReplace($sFilePath, "^.*\\", ""))
		Case "appspanelbl.dll"
			If $sVersion = "4.9.0.515" Then Return "appspanelbl.dll|4.9.0.515"
		Case "containerbl.dll"
			If $sVersion = "4.9.0.515" Then Return "containerbl.dll|4.9.0.515"
		Case "hdpim.dll"
			If $sVersion = "4.9.0.515" Or $sVersion = "4.3.0.256" Then Return "hdpim.dll|" & $sVersion
	EndSwitch
	Return ""
EndFunc

Func _IsPremiere2652($sFilePath)
	Return StringRegExp($sFilePath, "(?i)\\Adobe Premiere Pro\.exe$") And FileGetVersion($sFilePath) = "26.5.2.5"
EndFunc

Func _Premiere2652VerifyOutput($sFilePath)
	If Not StringRegExp($sFilePath, "(?i)\\Adobe Premiere Pro\.exe$") Or FileGetVersion($sFilePath & ".bak") <> "26.5.2.5" Then Return True
	If _VerifiedPatchFileHash($sFilePath) = "CFB60B0438033BCED1DAC3040FD40AEB3FC9C8FA5B36023C7DC0037BDE3E5B63" Then Return True
	If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) Then
		LogWrite(1, "Premiere output verification failed; original restored.")
	Else
		LogWrite(1, "Premiere output verification failed; restore from the preserved .bak is required.")
	EndIf
	Return False
EndFunc

Func _VerifiedPatchFileHash($sFilePath)
	_Crypt_Startup()
	Local $sHash = StringUpper(StringTrimLeft(String(_Crypt_HashFile($sFilePath, $CALG_SHA_256)), 2))
	_Crypt_Shutdown()
	Return $sHash
EndFunc

Func _Photoshop2711VerifyOutput($sFilePath)
	If Not StringRegExp($sFilePath, "(?i)\\Photoshop\.exe$") Or FileGetVersion($sFilePath & ".bak") <> "27.11.0.26" Then Return True
	If _VerifiedPatchFileHash($sFilePath & ".bak") <> "87C04A197D3110A770DFB953A5A54393883E4D4C57F7468BA776FF86289951CC" Then
		LogWrite(1, "Photoshop output verification failed; the preserved backup is not the verified original.")
		Return False
	EndIf
	If _VerifiedPatchFileHash($sFilePath) = "98ECE2D1E8F93D3BF2BD813C9C411954E96CE3AB5C7805CC74C55EF801BB535B" Then Return True
	If FileCopy($sFilePath & ".bak", $sFilePath, $FC_OVERWRITE) And _VerifiedPatchFileHash($sFilePath) = "87C04A197D3110A770DFB953A5A54393883E4D4C57F7468BA776FF86289951CC" Then
		LogWrite(1, "Photoshop output verification failed; original restored.")
	Else
		LogWrite(1, "Photoshop output verification failed; restore from the preserved .bak is required.")
	EndIf
	Return False
EndFunc
