#include-once
#include <Array.au3>
#include <Crypt.au3>
#include <FileConstants.au3>
#include <InetConstants.au3>
; GenP-Auto engine module: Plugins tab (Maxon / Red Giant).
;
; The catalogue lives in <engine>\Plugins\catalog.ini (or $GENP_PLUGINS_DIR):
;   catalog.ini          hosts, suites, pinned installers and patch operations
;   plugin_states.ini    applied profile files, backups and verification hashes
;   backups\<profile>\   original copies made before the first change
;   downloads\           downloaded installers (SHA-256 checked)
;
; Every patch operation is hash gated, records a backup before its first change
; and refuses files whose SHA-256 is neither a recorded original nor the
; recorded patched value. Only declared operations are allowed; the catalogue
; never supplies a command line for patching.

Global $g_sPluginsRootCache = ""
Global $g_sPluginsLogFile = ""

Func _PluginsRootDir()
	If $g_sPluginsRootCache <> "" Then Return $g_sPluginsRootCache
	Local $sEnv = StringStripWS(EnvGet("GENP_PLUGINS_DIR"), 3)
	If $sEnv <> "" Then
		$g_sPluginsRootCache = StringRegExpReplace($sEnv, "[\\/]+$", "")
		Return $g_sPluginsRootCache
	EndIf
	Local $aCands[3] = [@ScriptDir & "\Plugins", @ScriptDir & "\..\..\Plugins", @ScriptDir & "\..\Plugins"]
	For $i = 0 To UBound($aCands) - 1
		If FileExists($aCands[$i] & "\catalog.ini") Then
			$g_sPluginsRootCache = $aCands[$i]
			Return $g_sPluginsRootCache
		EndIf
	Next
	$g_sPluginsRootCache = @ScriptDir & "\Plugins"
	Return $g_sPluginsRootCache
EndFunc

Func _PluginsCatalogFile()
	Return _PluginsRootDir() & "\catalog.ini"
EndFunc

Func _PluginsStateFile()
	Return _PluginsRootDir() & "\plugin_states.ini"
EndFunc

Func _PluginsLog($sText)
	If $g_sPluginsLogFile = "" Then Return
	Local $h = FileOpen($g_sPluginsLogFile, BitOR($FO_APPEND, $FO_UTF8_NOBOM))
	If $h = -1 Then Return
	FileWrite($h, "[" & @HOUR & ":" & @MIN & ":" & @SEC & "] " & $sText & @CRLF)
	FileClose($h)
EndFunc

Func _PluginsJsonEscape($sText)
	Local $s = String($sText)
	$s = StringReplace($s, "\", "\\")
	$s = StringReplace($s, '"', '\"')
	$s = StringReplace($s, @CR, "\r")
	$s = StringReplace($s, @LF, "\n")
	$s = StringReplace($s, @TAB, "\t")
	Return $s
EndFunc

Func _PluginsJsonBool($bValue)
	If $bValue Then Return "true"
	Return "false"
EndFunc

Func _PluginsWriteText($sPath, $sText)
	Local $h = FileOpen($sPath, $FO_OVERWRITE + $FO_BINARY)
	If $h = -1 Then Return False
	FileWrite($h, StringToBinary($sText, 4))
	FileClose($h)
	Return True
EndFunc

Func _PluginsWriteProgress($sStatusFile, $sPhase, $sMessage, $sDetail = "")
	If $sStatusFile = "" Then Return
	_PluginsWriteText($sStatusFile, '{"done":false,"ok":false,"phase":"' & _PluginsJsonEscape($sPhase) & _
			'","message":"' & _PluginsJsonEscape($sMessage) & '","detail":"' & _PluginsJsonEscape($sDetail) & '"}')
EndFunc

Func _PluginsSafeId($sId)
	Return StringRegExp($sId, "^[a-z0-9][a-z0-9-]*$") = 1
EndFunc

Func _PluginsNormalizePath($sPath)
	Return StringReplace(StringStripWS(String($sPath), 3), "/", "\")
EndFunc

Func _PluginsExpandVars($sText)
	Local $s = String($sText)
	$s = StringReplace($s, "{PF}", @ProgramFilesDir)
	$s = StringReplace($s, "{WINDIR}", @WindowsDir)
	$s = StringReplace($s, "{APPDATA}", @AppDataDir)
	$s = StringReplace($s, "{LOCALAPPDATA}", @LocalAppDataDir)
	$s = StringReplace($s, "{PROGRAMDATA}", @AppDataCommonDir)
	$s = StringReplace($s, "{USERPROFILE}", @UserProfileDir)
	Return _PluginsNormalizePath(StringStripWS($s, 3))
EndFunc

Func _PluginsSplitPipe($sText)
	Local $aOut[0]
	Local $aParts = StringSplit(String($sText), "|", 2)
	If Not IsArray($aParts) Then Return $aOut
	For $i = 0 To UBound($aParts) - 1
		Local $sItem = StringStripWS($aParts[$i], 3)
		If $sItem <> "" Then _ArrayAdd($aOut, $sItem)
	Next
	Return $aOut
EndFunc

Func _PluginsCleanHex($sText)
	Local $s = StringStripWS(String($sText), 3)
	If StringLeft($s, 2) = "0x" Or StringLeft($s, 2) = "0X" Then $s = StringMid($s, 3)
	$s = StringRegExpReplace($s, "[ \t]", "")
	If $s = "" Or StringRegExp($s, "^[0-9A-Fa-f]+$") <> 1 Then Return ""
	If Mod(StringLen($s), 2) <> 0 Then Return ""
	Return StringUpper($s)
EndFunc

Func _PluginsSHA256($sPath)
	If Not FileExists($sPath) Then Return ""
	_Crypt_Startup()
	Local $bHash = _Crypt_HashFile($sPath, $CALG_SHA_256)
	Local $iError = @error
	_Crypt_Shutdown()
	If $iError Or BinaryLen($bHash) <> 32 Then Return ""
	Return StringLower(StringTrimLeft(String($bHash), 2))
EndFunc

Func _PluginsSHA256Data($vData)
	_Crypt_Startup()
	Local $bHash = _Crypt_HashData($vData, $CALG_SHA_256, True)
	Local $iError = @error
	_Crypt_Shutdown()
	If $iError Or BinaryLen($bHash) <> 32 Then Return ""
	Return StringLower(StringTrimLeft(String($bHash), 2))
EndFunc

Func _PluginsTimestamp()
	Return @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC
EndFunc

Func _PluginsIndexInsensitive($aList, $sValue)
	For $i = 0 To UBound($aList) - 1
		If StringLower(StringStripWS(String($aList[$i]), 3)) = StringLower(StringStripWS(String($sValue), 3)) Then Return $i
	Next
	Return -1
EndFunc

; ---------------------------------------------------------------------------
; Catalogue models
; ---------------------------------------------------------------------------

Func _PluginsSectionNamesLike($sPrefix)
	Local $aOut[0]
	Local $aNames = IniReadSectionNames(_PluginsCatalogFile())
	If Not IsArray($aNames) Then Return $aOut
	Local $iLen = StringLen($sPrefix)
	For $i = 1 To $aNames[0]
		If StringLower(StringLeft($aNames[$i], $iLen)) = StringLower($sPrefix) Then
			_ArrayAdd($aOut, StringMid($aNames[$i], $iLen + 1))
		EndIf
	Next
	Return $aOut
EndFunc

Func _PluginsHostIds()
	Local $aIds = _PluginsSectionNamesLike("Host.")
	If UBound($aIds) < 2 Then Return $aIds
	; Insertion sort by the numeric Order value.
	For $i = 1 To UBound($aIds) - 1
		Local $sCur = $aIds[$i]
		Local $iCur = Number(IniRead(_PluginsCatalogFile(), "Host." & $sCur, "Order", "9999"))
		Local $j = $i - 1
		While $j >= 0
			Local $iPrev = Number(IniRead(_PluginsCatalogFile(), "Host." & $aIds[$j], "Order", "9999"))
			If $iPrev <= $iCur Then ExitLoop
			$aIds[$j + 1] = $aIds[$j]
			$j -= 1
		WEnd
		$aIds[$j + 1] = $sCur
	Next
	Return $aIds
EndFunc

Func _PluginsHostName($sHostId)
	Return IniRead(_PluginsCatalogFile(), "Host." & $sHostId, "Name", $sHostId)
EndFunc

Func _PluginsHostProcess($sHostId)
	Return StringStripWS(IniRead(_PluginsCatalogFile(), "Host." & $sHostId, "Process", ""), 3)
EndFunc

Func _PluginsSuiteIds()
	Local $aIds = _PluginsSectionNamesLike("Suite.")
	If UBound($aIds) < 2 Then Return $aIds
	For $i = 1 To UBound($aIds) - 1
		Local $sCur = $aIds[$i]
		Local $iCur = Number(IniRead(_PluginsCatalogFile(), "Suite." & $sCur, "Order", "9999"))
		Local $j = $i - 1
		While $j >= 0
			Local $iPrev = Number(IniRead(_PluginsCatalogFile(), "Suite." & $aIds[$j], "Order", "9999"))
			If $iPrev <= $iCur Then ExitLoop
			$aIds[$j + 1] = $aIds[$j]
			$j -= 1
		WEnd
		$aIds[$j + 1] = $sCur
	Next
	Return $aIds
EndFunc

Func _PluginsSuiteExists($sSuiteId)
	Local $aIds = _PluginsSuiteIds()
	For $i = 0 To UBound($aIds) - 1
		If StringLower($aIds[$i]) = StringLower($sSuiteId) Then Return True
	Next
	Return False
EndFunc

Func _PluginsProfileExists($sProfile)
	If Not _PluginsSafeId($sProfile) Then Return False
	Local $aIds = _PluginsSectionNamesLike("PatchProfile.")
	For $i = 0 To UBound($aIds) - 1
		If StringLower($aIds[$i]) = StringLower($sProfile) Then Return True
	Next
	Return False
EndFunc

; Returns [installed, version, installPath]. Registry uninstall entries are
; matched by DetectName; DetectPath is the fallback for products without an
; uninstall entry (Universe).
Func _PluginsDetectSuite($sSuiteId)
	Local $aOut[3] = [False, "", ""]
	Local $sIni = _PluginsCatalogFile()
	Local $sDetectName = StringStripWS(IniRead($sIni, "Suite." & $sSuiteId, "DetectName", ""), 3)
	If $sDetectName <> "" Then
		Local $aBases[3] = [ _
				"HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall", _
				"HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall", _
				"HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"]
		For $b = 0 To UBound($aBases) - 1
			Local $i = 1
			While True
				Local $sSub = RegEnumKey($aBases[$b], $i)
				If @error Then ExitLoop
				Local $sName = RegRead($aBases[$b] & "\" & $sSub, "DisplayName")
				If Not @error And StringInStr(String($sName), $sDetectName) > 0 Then
					Local $sVersion = RegRead($aBases[$b] & "\" & $sSub, "DisplayVersion")
					If @error Then $sVersion = ""
					Local $sLocation = RegRead($aBases[$b] & "\" & $sSub, "InstallLocation")
					If @error Then $sLocation = ""
					$aOut[0] = True
					$aOut[1] = StringStripWS(String($sVersion), 3)
					$aOut[2] = StringStripWS(String($sLocation), 3)
					Return $aOut
				EndIf
				$i += 1
			WEnd
		Next
	EndIf
	Local $sDetectPath = StringStripWS(IniRead($sIni, "Suite." & $sSuiteId, "DetectPath", ""), 3)
	If $sDetectPath <> "" Then
		Local $sPath = _PluginsExpandVars($sDetectPath)
		If FileExists($sPath) Then
			$aOut[0] = True
			$aOut[1] = ""
			$aOut[2] = $sPath
		EndIf
	EndIf
	Return $aOut
EndFunc

Func _PluginsRunningHosts()
	Local $aOut[0]
	Local $aHosts = _PluginsHostIds()
	For $i = 0 To UBound($aHosts) - 1
		Local $sProc = _PluginsHostProcess($aHosts[$i])
		If $sProc <> "" And ProcessExists($sProc) Then _ArrayAdd($aOut, $aHosts[$i])
	Next
	Return $aOut
EndFunc

Func _PluginsSuiteRunningHostName($sSuiteId)
	Local $aHosts = _PluginsSplitPipe(IniRead(_PluginsCatalogFile(), "Suite." & $sSuiteId, "Hosts", ""))
	For $i = 0 To UBound($aHosts) - 1
		Local $sProc = _PluginsHostProcess($aHosts[$i])
		If $sProc <> "" And ProcessExists($sProc) Then Return _PluginsHostName($aHosts[$i])
	Next
	Return ""
EndFunc

; ---------------------------------------------------------------------------
; State rows: [path, backup, originalSha256, patchedSha256, stepId, size, mtime]
; ---------------------------------------------------------------------------

Func _PluginsLoadProfileRows($sProfile)
	Local $aRows[0][7]
	Local $sState = _PluginsStateFile()
	If Not FileExists($sState) Then Return $aRows
	Local $sSec = "Profile." & $sProfile
	Local $iCount = Number(IniRead($sState, $sSec, "FileCount", "0"))
	For $i = 1 To $iCount
		Local $sPath = IniRead($sState, $sSec, "File" & $i, "")
		If $sPath = "" Then ContinueLoop
		Local $n = UBound($aRows)
		ReDim $aRows[$n + 1][7]
		$aRows[$n][0] = $sPath
		$aRows[$n][1] = IniRead($sState, $sSec, "Backup" & $i, "")
		$aRows[$n][2] = StringLower(IniRead($sState, $sSec, "Original" & $i, ""))
		$aRows[$n][3] = StringLower(IniRead($sState, $sSec, "Patched" & $i, ""))
		$aRows[$n][4] = IniRead($sState, $sSec, "Kind" & $i, "")
		$aRows[$n][5] = IniRead($sState, $sSec, "Size" & $i, "")
		$aRows[$n][6] = IniRead($sState, $sSec, "MTime" & $i, "")
	Next
	Return $aRows
EndFunc

Func _PluginsRowFind($aRows, $sPath)
	For $i = 0 To UBound($aRows) - 1
		If StringLower($aRows[$i][0]) = StringLower($sPath) Then Return $i
	Next
	Return -1
EndFunc

Func _PluginsRowsAdd(ByRef $aRows, $sPath, $sBackup, $sOriginal, $sPatched, $sKind)
	Local $i = _PluginsRowFind($aRows, $sPath)
	If $i >= 0 Then
		If $sBackup <> "" Then $aRows[$i][1] = $sBackup
		If $sOriginal <> "" Then $aRows[$i][2] = StringLower($sOriginal)
		If $sPatched <> "" Then $aRows[$i][3] = StringLower($sPatched)
		If $sKind <> "" Then $aRows[$i][4] = $sKind
		If FileExists($sPath) Then
			$aRows[$i][5] = String(FileGetSize($sPath))
			$aRows[$i][6] = FileGetTime($sPath, 0, 1)
		EndIf
		Return $i
	EndIf
	Local $n = UBound($aRows)
	ReDim $aRows[$n + 1][7]
	$aRows[$n][0] = $sPath
	$aRows[$n][1] = $sBackup
	$aRows[$n][2] = StringLower($sOriginal)
	$aRows[$n][3] = StringLower($sPatched)
	$aRows[$n][4] = $sKind
	If FileExists($sPath) Then
		$aRows[$n][5] = String(FileGetSize($sPath))
		$aRows[$n][6] = FileGetTime($sPath, 0, 1)
	Else
		$aRows[$n][5] = ""
		$aRows[$n][6] = ""
	EndIf
	Return $n
EndFunc

; Refresh the recorded size and modification time of every row after a
; successful apply so the fast status check can notice a replaced file
; (for example after a suite installer ran over a patched file).
Func _PluginsRowsUpdateMeta(ByRef $aRows)
	For $i = 0 To UBound($aRows) - 1
		If FileExists($aRows[$i][0]) Then
			$aRows[$i][5] = String(FileGetSize($aRows[$i][0]))
			$aRows[$i][6] = FileGetTime($aRows[$i][0], 0, 1)
		EndIf
	Next
EndFunc

Func _PluginsSaveProfile($sProfile, $aRows, $bHosts, $sHostsPath, $sHostsMarker, $sStateText, $sApplied)
	Local $sState = _PluginsStateFile()
	Local $sSec = "Profile." & $sProfile
	IniWrite($sState, $sSec, "State", $sStateText)
	IniWrite($sState, $sSec, "Applied", $sApplied)
	IniWrite($sState, $sSec, "FileCount", String(UBound($aRows)))
	IniWrite($sState, $sSec, "Hosts", $bHosts ? "1" : "0")
	IniWrite($sState, $sSec, "HostsPath", $sHostsPath)
	IniWrite($sState, $sSec, "HostsMarker", $sHostsMarker)
	For $i = 0 To UBound($aRows) - 1
		Local $n = $i + 1
		IniWrite($sState, $sSec, "File" & $n, $aRows[$i][0])
		IniWrite($sState, $sSec, "Backup" & $n, $aRows[$i][1])
		IniWrite($sState, $sSec, "Original" & $n, $aRows[$i][2])
		IniWrite($sState, $sSec, "Patched" & $n, $aRows[$i][3])
		IniWrite($sState, $sSec, "Kind" & $n, $aRows[$i][4])
		IniWrite($sState, $sSec, "Size" & $n, $aRows[$i][5])
		IniWrite($sState, $sSec, "MTime" & $n, $aRows[$i][6])
	Next
EndFunc

; Returns [state, present, total, applied]. The state is taken from the state
; file; present counts recorded files that still exist AND whose recorded size
; and modification time still match. Apply/Restore verify the recorded SHA-256
; values before they touch a file. A row written before Size/MTime existed is
; treated as not verified, so the next apply refreshes its metadata.
Func _PluginsProfileInfo($sProfile)
	Local $aOut[4] = ["Not patched", 0, 0, ""]
	Local $sState = _PluginsStateFile()
	If Not FileExists($sState) Then Return $aOut
	Local $sSec = "Profile." & $sProfile
	Local $sStored = IniRead($sState, $sSec, "State", "Not patched")
	If $sStored = "" Then $sStored = "Not patched"
	Local $aRows = _PluginsLoadProfileRows($sProfile)
	Local $iTotal = UBound($aRows)
	Local $iPresent = 0
	Local $iVerified = 0
	For $i = 0 To $iTotal - 1
		Local $sPath = $aRows[$i][0]
		If Not FileExists($sPath) Then ContinueLoop
		$iPresent += 1
		If $aRows[$i][5] = "" Or $aRows[$i][6] = "" Then ContinueLoop
		If String(FileGetSize($sPath)) <> $aRows[$i][5] Then ContinueLoop
		If FileGetTime($sPath, 0, 1) <> $aRows[$i][6] Then ContinueLoop
		$iVerified += 1
	Next
	$aOut[1] = $iVerified
	$aOut[2] = $iTotal
	$aOut[3] = IniRead($sState, $sSec, "Applied", "")
	If $sStored = "Patched" Then
		If $iPresent = $iTotal And $iVerified = $iTotal Then
			Local $bHosts = (IniRead($sState, $sSec, "Hosts", "0") = "1")
			If Not $bHosts Then
				$aOut[0] = "Patched"
			Else
				Local $sHostsPath = IniRead($sState, $sSec, "HostsPath", "")
				Local $sMarker = IniRead($sState, $sSec, "HostsMarker", "")
				If $sMarker <> "" And _PluginsHostsHasBlock($sHostsPath, $sMarker) Then
					$aOut[0] = "Patched"
				Else
					$aOut[0] = "Modified"
				EndIf
			EndIf
		Else
			$aOut[0] = "Modified"
		EndIf
	ElseIf $sStored = "Incomplete" Then
		$aOut[0] = "Modified"
	Else
		$aOut[0] = "Not patched"
	EndIf
	Return $aOut
EndFunc

; ---------------------------------------------------------------------------
; Hosts block (plugin telemetry hosts only, own markers)
; ---------------------------------------------------------------------------

Func _PluginsHostsHasBlock($sHostsPath, $sMarker)
	If $sHostsPath = "" Or Not FileExists($sHostsPath) Then Return False
	Local $sText = FileRead($sHostsPath)
	If @error Then Return False
	Return StringInStr($sText, "# START - " & $sMarker) > 0
EndFunc

; Returns [ok, message, changed].
Func _PluginsHostsAddBlock($sHostsPath, $sMarker, $aDomains, $sAddress)
	Local $aOut[3] = [False, "", 0]
	If $sHostsPath = "" Then
		$aOut[1] = "The hosts file path is empty."
		Return $aOut
	EndIf
	Local $sText = ""
	If FileExists($sHostsPath) Then
		$sText = FileRead($sHostsPath)
		If @error Then
			$aOut[1] = "Could not read the hosts file."
			Return $aOut
		EndIf
	EndIf
	If StringInStr($sText, "# START - " & $sMarker) > 0 Then
		$aOut[0] = True
		$aOut[1] = "The Maxon telemetry hosts block is already present."
		Return $aOut
	EndIf
	If $sText <> "" And StringRight($sText, 1) <> @LF Then $sText &= @CRLF
	If $sText <> "" And StringRight($sText, 2) <> @CRLF Then $sText &= @CRLF
	$sText &= "# START - " & $sMarker & @CRLF
	For $i = 0 To UBound($aDomains) - 1
		$sText &= $sAddress & " " & $aDomains[$i] & @CRLF
	Next
	$sText &= "# END - " & $sMarker & @CRLF
	Local $sAttrib = ""
	If FileExists($sHostsPath) Then $sAttrib = FileGetAttrib($sHostsPath)
	If StringInStr($sAttrib, "R") Then FileSetAttrib($sHostsPath, "-R")
	Local $h = FileOpen($sHostsPath, $FO_OVERWRITE)
	If $h = -1 Then
		If StringInStr($sAttrib, "R") Then FileSetAttrib($sHostsPath, "+R")
		$aOut[1] = "Could not write the hosts file."
		Return $aOut
	EndIf
	FileWrite($h, $sText)
	FileClose($h)
	If StringInStr($sAttrib, "R") Then FileSetAttrib($sHostsPath, "+R")
	$aOut[0] = True
	$aOut[1] = "Maxon telemetry hosts added."
	$aOut[2] = 1
	Return $aOut
EndFunc

; Returns [ok, message, changed].
Func _PluginsHostsRemoveBlock($sHostsPath, $sMarker)
	Local $aOut[3] = [True, "No Maxon telemetry hosts block was present.", 0]
	If $sHostsPath = "" Or Not FileExists($sHostsPath) Then Return $aOut
	Local $sText = FileRead($sHostsPath)
	If @error Then
		$aOut[0] = False
		$aOut[1] = "Could not read the hosts file."
		Return $aOut
	EndIf
	Local $sStart = "# START - " & $sMarker
	Local $sEnd = "# END - " & $sMarker
	Local $iStart = StringInStr($sText, $sStart)
	If $iStart = 0 Then Return $aOut
	Local $iEnd = StringInStr($sText, $sEnd, 0, 1, $iStart)
	If $iEnd = 0 Then
		$aOut[0] = False
		$aOut[1] = "The Maxon telemetry hosts block has no end marker."
		Return $aOut
	EndIf
	$iEnd = $iEnd + StringLen($sEnd)
	If StringMid($sText, $iEnd, 2) = @CRLF Then
		$iEnd += 2
	ElseIf StringMid($sText, $iEnd, 1) = @LF Then
		$iEnd += 1
	EndIf
	Local $sNew = StringLeft($sText, $iStart - 1) & StringMid($sText, $iEnd + 1)
	Local $sAttrib = FileGetAttrib($sHostsPath)
	If StringInStr($sAttrib, "R") Then FileSetAttrib($sHostsPath, "-R")
	Local $h = FileOpen($sHostsPath, $FO_OVERWRITE)
	If $h = -1 Then
		If StringInStr($sAttrib, "R") Then FileSetAttrib($sHostsPath, "+R")
		$aOut[0] = False
		$aOut[1] = "Could not write the hosts file."
		Return $aOut
	EndIf
	FileWrite($h, $sNew)
	FileClose($h)
	If StringInStr($sAttrib, "R") Then FileSetAttrib($sHostsPath, "+R")
	$aOut[0] = True
	$aOut[1] = "Maxon telemetry hosts removed."
	$aOut[2] = 1
	Return $aOut
EndFunc

Func _PluginsFlushDns()
	RunWait(@ComSpec & ' /c ipconfig /flushdns >nul 2>&1', "", @SW_HIDE)
EndFunc

; ---------------------------------------------------------------------------
; File helpers
; ---------------------------------------------------------------------------

Func _PluginsReadBinary($sPath)
	Local $h = FileOpen($sPath, $FO_READ + $FO_BINARY)
	If $h = -1 Then Return Binary("")
	Local $vData = FileRead($h)
	FileClose($h)
	Return $vData
EndFunc

; Finds the first prefix + opcode + 4 bytes + postfix match. Returns
; [byteOffsetOfOpcode, opcodeHex] or -1.
Func _PluginsFindCall($sHex, $sPrefixHex, $sPostfixHex)
	Local $iPos = 1
	Local $iPrefixLen = StringLen($sPrefixHex)
	Local $iPostfixLen = StringLen($sPostfixHex)
	Local $iHexLen = StringLen($sHex)
	While True
		Local $iFound = StringInStr($sHex, $sPrefixHex, 0, 1, $iPos)
		If $iFound = 0 Then Return -1
		Local $iPost = $iFound + $iPrefixLen + 10
		If $iPost + $iPostfixLen - 1 <= $iHexLen Then
			If StringMid($sHex, $iPost, $iPostfixLen) = $sPostfixHex Then
				Local $aOut[2] = [Int(($iFound - 1) / 2) + Int($iPrefixLen / 2), StringUpper(StringMid($sHex, $iFound + $iPrefixLen, 2))]
				Return $aOut
			EndIf
		EndIf
		$iPos = $iFound + 2
	WEnd
EndFunc

Func _PluginsMakeBackup($sProfile, $sPath)
	Local $sDir = _PluginsRootDir() & "\backups\" & $sProfile
	If Not FileExists($sDir) Then DirCreate($sDir)
	Local $sHash = _PluginsSHA256($sPath)
	Local $sBase = StringRegExpReplace($sPath, "^.*\\", "")
	Local $sBak = $sDir & "\" & StringLeft($sHash, 12) & "_" & $sBase & ".bak"
	If FileExists($sBak) Then Return $sBak
	If Not FileCopy($sPath, $sBak, $FC_OVERWRITE) Then Return ""
	Return $sBak
EndFunc

; Writes the file, checks the resulting SHA-256 and restores the backup when
; the check fails. Keeps a ReadOnly attribute intact.
Func _PluginsWriteBytes($sPath, $vData, $sExpectedHash, $sBackup)
	Local $sAttrib = FileGetAttrib($sPath)
	If StringInStr($sAttrib, "R") Then FileSetAttrib($sPath, "-R")
	Local $h = -1
	For $try = 1 To 3
		$h = FileOpen($sPath, $FO_OVERWRITE + $FO_BINARY)
		If $h <> -1 Then ExitLoop
		Sleep(500)
	Next
	If $h = -1 Then
		If StringInStr($sAttrib, "R") Then FileSetAttrib($sPath, "+R")
		Return False
	EndIf
	FileWrite($h, $vData)
	FileClose($h)
	Local $sGot = _PluginsSHA256($sPath)
	If $sGot = "" Or ($sExpectedHash <> "" And $sGot <> StringLower($sExpectedHash)) Then
		If $sBackup <> "" And FileExists($sBackup) Then FileCopy($sBackup, $sPath, $FC_OVERWRITE)
		If StringInStr($sAttrib, "R") Then FileSetAttrib($sPath, "+R")
		Return False
	EndIf
	If StringInStr($sAttrib, "R") Then FileSetAttrib($sPath, "+R")
	Return True
EndFunc

Func _PluginsUint32LEHex($iValue)
	Local $i = Number($iValue)
	Local $iB0 = BitAND($i, 0xFF)
	Local $iB1 = BitAND(BitShift($i, 8), 0xFF)
	Local $iB2 = BitAND(BitShift($i, 16), 0xFF)
	Local $iB3 = BitAND(BitShift($i, 24), 0xFF)
	Return Hex($iB0, 2) & Hex($iB1, 2) & Hex($iB2, 2) & Hex($iB3, 2)
EndFunc

; Expands a path glob where any component may contain * or ?.
Func _PluginsGlobPaths($sPattern)
	Local $aResult[0]
	Local $aParts = StringSplit(_PluginsNormalizePath($sPattern), "\")
	If Not IsArray($aParts) Or $aParts[0] < 2 Then Return $aResult
	Local $aCurrent[1] = [$aParts[1] & "\"]
	For $i = 2 To $aParts[0]
		Local $sPart = $aParts[$i]
		Local $aNext[0]
		If StringInStr($sPart, "*") > 0 Or StringInStr($sPart, "?") > 0 Then
			For $j = 0 To UBound($aCurrent) - 1
				Local $sBase = StringRegExpReplace($aCurrent[$j], "\\$", "")
				Local $hFind = FileFindFirstFile($sBase & "\" & $sPart)
				If $hFind = -1 Then ContinueLoop
				While True
					Local $sName = FileFindNextFile($hFind)
					If @error Then ExitLoop
					Local $sFull = $sBase & "\" & $sName
					If $i < $aParts[0] Then
						If StringInStr(FileGetAttrib($sFull), "D") = 0 Then ContinueLoop
					EndIf
					_ArrayAdd($aNext, $sFull)
				WEnd
				FileClose($hFind)
			Next
		Else
			For $j = 0 To UBound($aCurrent) - 1
				Local $sFull = StringRegExpReplace($aCurrent[$j], "\\$", "") & "\" & $sPart
				If FileExists($sFull) Then _ArrayAdd($aNext, $sFull)
			Next
		EndIf
		$aCurrent = $aNext
		If UBound($aCurrent) = 0 Then ExitLoop
	Next
	Return $aCurrent
EndFunc

Func _PluginsCollectFiles($sDir, $sExt, ByRef $aOut)
	Local $hFind = FileFindFirstFile($sDir & "\*")
	If $hFind = -1 Then Return
	While True
		Local $sName = FileFindNextFile($hFind)
		If @error Then ExitLoop
		Local $sFull = $sDir & "\" & $sName
		If StringInStr(FileGetAttrib($sFull), "D") > 0 Then
			_PluginsCollectFiles($sFull, $sExt, $aOut)
		ElseIf StringRight(StringLower($sName), StringLen($sExt)) = StringLower($sExt) Then
			_ArrayAdd($aOut, $sFull)
		EndIf
	WEnd
	FileClose($hFind)
EndFunc

Func _PluginsRunCapture($sCommandLine)
	Local $iPid = Run($sCommandLine, "", @SW_HIDE, BitOR($STDOUT_CHILD, $STDERR_CHILD))
	If @error Or $iPid = 0 Then Return ""
	Local $sOut = ""
	While ProcessExists($iPid)
		$sOut &= StdoutRead($iPid)
		StderrRead($iPid)
		Sleep(50)
	WEnd
	$sOut &= StdoutRead($iPid)
	Return $sOut
EndFunc

Func _PluginsServiceQuery($sName)
	Return _PluginsRunCapture('sc.exe query "' & $sName & '"')
EndFunc

Func _PluginsServiceExists($sName)
	Return StringInStr(_PluginsServiceQuery($sName), "SERVICE_NAME") > 0
EndFunc

Func _PluginsServiceRunning($sName)
	Local $sOut = _PluginsServiceQuery($sName)
	Return StringInStr($sOut, "RUNNING") > 0
EndFunc

Func _PluginsServiceStopped($sName)
	Local $sOut = _PluginsServiceQuery($sName)
	Return StringInStr($sOut, "STOPPED") > 0
EndFunc

; Wait for STOPPED, not only for "not RUNNING": a service in STOP_PENDING
; still holds its exe open and the following write would fail.
Func _PluginsServiceStop($sName)
	If _PluginsServiceStopped($sName) Then Return True
	If Not _PluginsServiceExists($sName) Then Return False
	RunWait('sc.exe stop "' & $sName & '"', "", @SW_HIDE)
	Local $t = TimerInit()
	While TimerDiff($t) < 30000
		If _PluginsServiceStopped($sName) Then
			Sleep(300)
			Return True
		EndIf
		Sleep(500)
	WEnd
	Return _PluginsServiceStopped($sName)
EndFunc

Func _PluginsServiceStart($sName)
	If _PluginsServiceRunning($sName) Then Return True
	If Not _PluginsServiceExists($sName) Then Return False
	RunWait('sc.exe start "' & $sName & '"', "", @SW_HIDE)
	Local $t = TimerInit()
	While TimerDiff($t) < 30000
		If _PluginsServiceRunning($sName) Then Return True
		Sleep(500)
	WEnd
	Return _PluginsServiceRunning($sName)
EndFunc

; ---------------------------------------------------------------------------
; Patch operations
; Each returns [ok, message, changed, already, skipped, detail].
; ---------------------------------------------------------------------------

Func _PluginsOpStrings($sIni, $sSec, $sProfile, ByRef $aRows, $sKind = "maxonapp_strings")
	Local $aOut[6] = [True, "", 0, 0, 0, ""]
	Local $sPath = _PluginsExpandVars(IniRead($sIni, $sSec, "Path", ""))
	Local $sOrig = StringLower(StringStripWS(IniRead($sIni, $sSec, "OriginalSha256", ""), 3))
	Local $sPatched = StringLower(StringStripWS(IniRead($sIni, $sSec, "PatchedSha256", ""), 3))
	Local $sFind = _PluginsCleanHex(IniRead($sIni, $sSec, "Find", ""))
	Local $sReplace = _PluginsCleanHex(IniRead($sIni, $sSec, "Replace", ""))
	If $sPath = "" Or $sOrig = "" Or $sPatched = "" Or $sFind = "" Or $sReplace = "" Then
		$aOut[0] = False
		$aOut[1] = "The " & $sKind & " operation is incomplete."
		Return $aOut
	EndIf
	If StringLen($sFind) <> StringLen($sReplace) Then
		$aOut[0] = False
		$aOut[1] = "The " & $sKind & " operation must replace the same number of bytes it finds."
		Return $aOut
	EndIf
	If Not FileExists($sPath) Then
		$aOut[1] = "Not found"
		$aOut[4] = 1
		Return $aOut
	EndIf
	Local $sHash = _PluginsSHA256($sPath)
	If $sHash = $sPatched Then
		$aOut[1] = "already patched"
		$aOut[3] = 1
		Return $aOut
	EndIf
	If $sHash <> $sOrig Then
		$aOut[0] = False
		$aOut[1] = "The file has an untracked version: " & $sPath
		$aOut[5] = $sHash
		Return $aOut
	EndIf
	Local $vData = _PluginsReadBinary($sPath)
	If BinaryLen($vData) = 0 Then
		$aOut[0] = False
		$aOut[1] = "Could not read " & $sPath
		Return $aOut
	EndIf
	Local $aOffsets = _PluginsSplitPipe(IniRead($sIni, $sSec, "Offsets", ""))
	If UBound($aOffsets) = 0 Then
		$aOut[0] = False
		$aOut[1] = "The " & $sKind & " operation has no offsets."
		Return $aOut
	EndIf
	Local $vFind = Binary("0x" & $sFind)
	Local $vReplace = Binary("0x" & $sReplace)
	For $i = 0 To UBound($aOffsets) - 1
		Local $iOffset = Number($aOffsets[$i])
		If $iOffset < 0 Or $iOffset + BinaryLen($vFind) > BinaryLen($vData) Then
			$aOut[0] = False
			$aOut[1] = "The offset " & $aOffsets[$i] & " points outside " & $sPath
			Return $aOut
		EndIf
		If BinaryMid($vData, $iOffset + 1, BinaryLen($vFind)) <> $vFind Then
			$aOut[0] = False
			$aOut[1] = "Unexpected bytes at offset " & $aOffsets[$i] & " in " & $sPath
			Return $aOut
		EndIf
	Next
	Local $sBak = _PluginsMakeBackup($sProfile, $sPath)
	If $sBak = "" Then
		$aOut[0] = False
		$aOut[1] = "Could not back up " & $sPath
		Return $aOut
	EndIf
	Local $vNew = $vData
	For $i = 0 To UBound($aOffsets) - 1
		Local $iOffset = Number($aOffsets[$i])
		$vNew = BinaryMid($vNew, 1, $iOffset) & $vReplace & BinaryMid($vNew, $iOffset + BinaryLen($vFind) + 1, BinaryLen($vNew) - $iOffset - BinaryLen($vFind))
	Next
	If Not _PluginsWriteBytes($sPath, $vNew, $sPatched, $sBak) Then
		$aOut[0] = False
		$aOut[1] = "Verification failed after writing " & $sPath
		Return $aOut
	EndIf
	_PluginsRowsAdd($aRows, $sPath, $sBak, $sHash, $sPatched, $sKind)
	_PluginsLog("PATCHED: " & $sPath)
	$aOut[1] = "patched"
	$aOut[2] = 1
	Return $aOut
EndFunc

Func _PluginsOpServiceCall($sIni, $sSec, $sProfile, ByRef $aRows)
	Local $aOut[6] = [True, "", 0, 0, 0, ""]
	Local $sPath = _PluginsExpandVars(IniRead($sIni, $sSec, "Path", ""))
	Local $sService = StringStripWS(IniRead($sIni, $sSec, "ServiceName", ""), 3)
	Local $sOrig = StringLower(StringStripWS(IniRead($sIni, $sSec, "OriginalSha256", ""), 3))
	Local $sPatched = StringLower(StringStripWS(IniRead($sIni, $sSec, "PatchedSha256", ""), 3))
	Local $sPrefix = _PluginsCleanHex(IniRead($sIni, $sSec, "PatternPrefix", ""))
	Local $sPostfix = _PluginsCleanHex(IniRead($sIni, $sSec, "PatternPostfix", ""))
	Local $sCall = _PluginsCleanHex(IniRead($sIni, $sSec, "CallBytes", ""))
	Local $sStrFind = _PluginsCleanHex(IniRead($sIni, $sSec, "StringFind", ""))
	Local $sStrReplace = _PluginsCleanHex(IniRead($sIni, $sSec, "StringReplace", ""))
	If $sPath = "" Or $sOrig = "" Or $sPatched = "" Or $sPrefix = "" Or $sPostfix = "" Or $sCall = "" Then
		$aOut[0] = False
		$aOut[1] = "The service operation is incomplete."
		Return $aOut
	EndIf
	If Not FileExists($sPath) Then
		$aOut[1] = "Not found"
		$aOut[4] = 1
		Return $aOut
	EndIf
	Local $sHash = _PluginsSHA256($sPath)
	If $sHash = $sPatched Then
		$aOut[1] = "already patched"
		$aOut[3] = 1
		Return $aOut
	EndIf
	If $sHash <> $sOrig Then
		$aOut[0] = False
		$aOut[1] = "The file has an untracked version: " & $sPath
		$aOut[5] = $sHash
		Return $aOut
	EndIf
	Local $vData = _PluginsReadBinary($sPath)
	If BinaryLen($vData) = 0 Then
		$aOut[0] = False
		$aOut[1] = "Could not read " & $sPath
		Return $aOut
	EndIf
	Local $sHex = StringTrimLeft(String($vData), 2)
	Local $aCall = _PluginsFindCall($sHex, $sPrefix, $sPostfix)
	If Not IsArray($aCall) Then
		$aOut[0] = False
		$aOut[1] = "The license call pattern was not found in " & $sPath
		Return $aOut
	EndIf
	If $aCall[1] <> "E8" Then
		$aOut[0] = False
		$aOut[1] = "Unexpected opcode " & $aCall[1] & " at the license call in " & $sPath
		Return $aOut
	EndIf
	Local $iCallOffset = $aCall[0]
	Local $iStrOffset = -1
	If $sStrFind <> "" And $sStrReplace <> "" Then
		Local $iStrPos = StringInStr($sHex, $sStrFind)
		If $iStrPos = 0 Then
			$aOut[0] = False
			$aOut[1] = "The license string was not found in " & $sPath
			Return $aOut
		EndIf
		$iStrOffset = Int(($iStrPos - 1) / 2)
	EndIf
	Local $bStopped = True
	If $sService <> "" Then $bStopped = _PluginsServiceStop($sService)
	If Not $bStopped Then
		$aOut[0] = False
		$aOut[1] = "Could not stop the " & $sService & " service."
		Return $aOut
	EndIf
	Local $sBak = _PluginsMakeBackup($sProfile, $sPath)
	If $sBak = "" Then
		If $sService <> "" Then _PluginsServiceStart($sService)
		$aOut[0] = False
		$aOut[1] = "Could not back up " & $sPath
		Return $aOut
	EndIf
	Local $vNew = $vData
	$vNew = BinaryMid($vNew, 1, $iCallOffset) & Binary("0x" & $sCall) & BinaryMid($vNew, $iCallOffset + 6, BinaryLen($vNew) - $iCallOffset - 5)
	If $iStrOffset >= 0 Then
		Local $iStrLen = StringLen($sStrFind) / 2
		$vNew = BinaryMid($vNew, 1, $iStrOffset) & Binary("0x" & $sStrReplace) & BinaryMid($vNew, $iStrOffset + $iStrLen + 1, BinaryLen($vNew) - $iStrOffset - $iStrLen)
	EndIf
	Local $bWritten = _PluginsWriteBytes($sPath, $vNew, $sPatched, $sBak)
	Local $bStarted = True
	If $sService <> "" Then $bStarted = _PluginsServiceStart($sService)
	If Not $bWritten Then
		$aOut[0] = False
		$aOut[1] = "Verification failed after writing " & $sPath
		Return $aOut
	EndIf
	_PluginsRowsAdd($aRows, $sPath, $sBak, $sHash, $sPatched, "maxon_service")
	_PluginsLog("PATCHED: " & $sPath)
	$aOut[1] = "patched"
	$aOut[2] = 1
	If Not $bStarted Then
		$aOut[0] = False
		$aOut[1] = "The service patch was written, but the " & $sService & " service did not start again."
		Return $aOut
	EndIf
	Return $aOut
EndFunc

Func _PluginsOpPrefsTail($sIni, $sSec, $sProfile, ByRef $aRows)
	Local $aOut[6] = [True, "", 0, 0, 0, ""]
	Local $sGlob = _PluginsExpandVars(IniRead($sIni, $sSec, "Glob", ""))
	Local $sValue = StringStripWS(IniRead($sIni, $sSec, "Value", "4"), 3)
	Local $sSuffix = IniRead($sIni, $sSec, "BackupSuffix", ".prepatch.bak")
	If $sGlob = "" Then
		$aOut[0] = False
		$aOut[1] = "The license-type operation has no Glob."
		Return $aOut
	EndIf
	Local $aFiles = _PluginsGlobPaths($sGlob)
	Local $sWantHex = _PluginsUint32LEHex($sValue)
	Local $vWant = Binary("0x" & $sWantHex)
	For $i = 0 To UBound($aFiles) - 1
		Local $sPath = $aFiles[$i]
		Local $vData = _PluginsReadBinary($sPath)
		Local $iLen = BinaryLen($vData)
		If $iLen < 4 Then
			$aOut[4] += 1
			ContinueLoop
		EndIf
		Local $sCurHash = _PluginsSHA256($sPath)
		If BinaryMid($vData, $iLen - 3, 4) = $vWant Then
			$aOut[3] += 1
			ContinueLoop
		EndIf
		Local $sBak = $sPath & $sSuffix
		If Not FileExists($sBak) Then
			If Not FileCopy($sPath, $sBak, $FC_OVERWRITE) Then
				$aOut[0] = False
				$aOut[1] = "Could not back up " & $sPath
				Return $aOut
			EndIf
		EndIf
		Local $vNew = BinaryMid($vData, 1, $iLen - 4) & $vWant
		Local $sNewHash = _PluginsSHA256Data($vNew)
		If Not _PluginsWriteBytes($sPath, $vNew, $sNewHash, $sBak) Then
			$aOut[0] = False
			$aOut[1] = "Verification failed after writing " & $sPath
			Return $aOut
		EndIf
		_PluginsRowsAdd($aRows, $sPath, $sBak, $sCurHash, $sNewHash, "c4d_licensetype")
		_PluginsLog("PATCHED PREF: " & $sPath)
		$aOut[2] += 1
	Next
	$aOut[1] = "patched"
	Return $aOut
EndFunc

Func _PluginsOpPatternFiles($sIni, $sSec, $sProfile, ByRef $aRows)
	Local $aOut[6] = [True, "", 0, 0, 0, ""]
	Local $aPaths = _PluginsSplitPipe(IniRead($sIni, $sSec, "Paths", ""))
	Local $aOrig = _PluginsSplitPipe(StringLower(IniRead($sIni, $sSec, "OriginalSha256", "")))
	Local $aPatched = _PluginsSplitPipe(StringLower(IniRead($sIni, $sSec, "PatchedSha256", "")))
	Local $sPrefix = _PluginsCleanHex(IniRead($sIni, $sSec, "PatternPrefix", ""))
	Local $sPostfix = _PluginsCleanHex(IniRead($sIni, $sSec, "PatternPostfix", ""))
	Local $sCall = _PluginsCleanHex(IniRead($sIni, $sSec, "CallBytes", ""))
	If UBound($aPaths) = 0 Or UBound($aPaths) <> UBound($aOrig) Or UBound($aPaths) <> UBound($aPatched) Then
		$aOut[0] = False
		$aOut[1] = "The pattern_files operation has mismatched path and hash lists."
		Return $aOut
	EndIf
	Local $aStatus[UBound($aPaths)]
	Local $aHash[UBound($aPaths)]
	For $i = 0 To UBound($aPaths) - 1
		Local $sPath = _PluginsExpandVars($aPaths[$i])
		If Not FileExists($sPath) Then
			$aStatus[$i] = "missing"
			ContinueLoop
		EndIf
		Local $sHash = _PluginsSHA256($sPath)
		$aHash[$i] = $sHash
		If $sHash = "" Then
			$aStatus[$i] = "untracked"
		ElseIf $sHash = $aPatched[$i] Then
			$aStatus[$i] = "patched"
		ElseIf $sHash = $aOrig[$i] Then
			$aStatus[$i] = "original"
		Else
			$aStatus[$i] = "untracked"
		EndIf
	Next
	For $i = 0 To UBound($aPaths) - 1
		If $aStatus[$i] = "untracked" Then
			$aOut[0] = False
			$aOut[1] = "The file has an untracked version: " & _PluginsExpandVars($aPaths[$i])
			$aOut[5] = $aHash[$i]
			Return $aOut
		EndIf
	Next
	For $i = 0 To UBound($aPaths) - 1
		If $aStatus[$i] = "missing" Then
			$aOut[4] += 1
			ContinueLoop
		EndIf
		If $aStatus[$i] = "patched" Then
			$aOut[3] += 1
			ContinueLoop
		EndIf
		Local $sPath = _PluginsExpandVars($aPaths[$i])
		Local $vData = _PluginsReadBinary($sPath)
		Local $sHex = StringTrimLeft(String($vData), 2)
		Local $aCall = _PluginsFindCall($sHex, $sPrefix, $sPostfix)
		If Not IsArray($aCall) Or $aCall[1] <> "E8" Then
			$aOut[0] = False
			$aOut[1] = "The license call pattern does not match the recorded hash in " & $sPath
			Return $aOut
		EndIf
		Local $iCall = $aCall[0]
		Local $sBak = _PluginsMakeBackup($sProfile, $sPath)
		If $sBak = "" Then
			$aOut[0] = False
			$aOut[1] = "Could not back up " & $sPath
			Return $aOut
		EndIf
		Local $vNew = BinaryMid($vData, 1, $iCall) & Binary("0x" & $sCall) & BinaryMid($vData, $iCall + 6, BinaryLen($vData) - $iCall - 5)
		If Not _PluginsWriteBytes($sPath, $vNew, $aPatched[$i], $sBak) Then
			$aOut[0] = False
			$aOut[1] = "Verification failed after writing " & $sPath
			Return $aOut
		EndIf
		_PluginsRowsAdd($aRows, $sPath, $sBak, $aHash[$i], $aPatched[$i], "redgiant_ofx")
		_PluginsLog("PATCHED: " & $sPath)
		$aOut[2] += 1
	Next
	$aOut[1] = "patched"
	Return $aOut
EndFunc

Func _PluginsOpPatternTree($sIni, $sSec, $sProfile, ByRef $aRows)
	Local $aOut[6] = [True, "", 0, 0, 0, ""]
	Local $aRoots = _PluginsSplitPipe(IniRead($sIni, $sSec, "Roots", ""))
	Local $sExt = StringStripWS(IniRead($sIni, $sSec, "Ext", ".aex"), 3)
	Local $sExclude = StringStripWS(IniRead($sIni, $sSec, "Exclude", ""), 3)
	Local $aOrig = _PluginsSplitPipe(StringLower(IniRead($sIni, $sSec, "OriginalSha256", "")))
	Local $aPatched = _PluginsSplitPipe(StringLower(IniRead($sIni, $sSec, "PatchedSha256", "")))
	Local $sPrefix = _PluginsCleanHex(IniRead($sIni, $sSec, "PatternPrefix", ""))
	Local $sPostfix = _PluginsCleanHex(IniRead($sIni, $sSec, "PatternPostfix", ""))
	Local $sCall = _PluginsCleanHex(IniRead($sIni, $sSec, "CallBytes", ""))
	If $sPrefix = "" Or $sPostfix = "" Or $sCall = "" Or UBound($aOrig) = 0 Or UBound($aOrig) <> UBound($aPatched) Then
		$aOut[0] = False
		$aOut[1] = "The pattern_tree operation is incomplete."
		Return $aOut
	EndIf
	Local $aFiles[0]
	Local $aSeen = ObjCreate("Scripting.Dictionary")
	For $i = 0 To UBound($aRoots) - 1
		Local $aExpanded = _PluginsGlobPaths(_PluginsExpandVars($aRoots[$i]))
		For $j = 0 To UBound($aExpanded) - 1
			Local $aFound[0]
			If StringInStr(FileGetAttrib($aExpanded[$j]), "D") > 0 Then
				_PluginsCollectFiles($aExpanded[$j], $sExt, $aFound)
			ElseIf StringRight(StringLower($aExpanded[$j]), StringLen($sExt)) = StringLower($sExt) Then
				_ArrayAdd($aFound, $aExpanded[$j])
			EndIf
			For $k = 0 To UBound($aFound) - 1
				Local $sKey = StringLower($aFound[$k])
				If Not $aSeen.Exists($sKey) Then
					$aSeen.Item($sKey) = True
					_ArrayAdd($aFiles, $aFound[$k])
				EndIf
			Next
		Next
	Next
	If $aSeen.Count > 0 Then $aSeen.RemoveAll()
	Local $aPlan[0][4] ; path, status, origHash, patchedHash
	Local $iSkipped = 0
	For $i = 0 To UBound($aFiles) - 1
		Local $sPath = $aFiles[$i]
		If $sExclude <> "" And StringRegExp($sPath, "(?i)(" & $sExclude & ")") = 1 Then
			$iSkipped += 1
			ContinueLoop
		EndIf
		Local $sHash = _PluginsSHA256($sPath)
		Local $iOrig = _PluginsIndexInsensitive($aOrig, $sHash)
		Local $iPatched = _PluginsIndexInsensitive($aPatched, $sHash)
		Local $sStatus = ""
		Local $sOrigHash = ""
		Local $sPatchedHash = ""
		If $iOrig >= 0 And $iOrig = $iPatched Then
			; The same hash can only be listed as one state; prefer original.
			$iPatched = -1
		EndIf
		If $iPatched >= 0 Then
			$sStatus = "patched"
			$sPatchedHash = $sHash
		ElseIf $iOrig >= 0 Then
			$sStatus = "original"
			$sOrigHash = $sHash
			$sPatchedHash = $aPatched[$iOrig]
		Else
			Local $vData = _PluginsReadBinary($sPath)
			Local $sHex = StringTrimLeft(String($vData), 2)
			Local $aCall = _PluginsFindCall($sHex, $sPrefix, $sPostfix)
			If IsArray($aCall) Then
				$aOut[0] = False
				$aOut[1] = "The file has an untracked version: " & $sPath
				$aOut[5] = $sHash
				Return $aOut
			EndIf
			$iSkipped += 1
			ContinueLoop
		EndIf
		Local $n = UBound($aPlan)
		ReDim $aPlan[$n + 1][4]
		$aPlan[$n][0] = $sPath
		$aPlan[$n][1] = $sStatus
		$aPlan[$n][2] = $sOrigHash
		$aPlan[$n][3] = $sPatchedHash
	Next
	$aOut[4] = $iSkipped
	For $i = 0 To UBound($aPlan) - 1
		If $aPlan[$i][1] = "patched" Then
			$aOut[3] += 1
			ContinueLoop
		EndIf
		Local $sPath = $aPlan[$i][0]
		Local $vData = _PluginsReadBinary($sPath)
		Local $sHex = StringTrimLeft(String($vData), 2)
		Local $aCall = _PluginsFindCall($sHex, $sPrefix, $sPostfix)
		If Not IsArray($aCall) Or $aCall[1] <> "E8" Then
			$aOut[0] = False
			$aOut[1] = "The license call pattern does not match the recorded hash in " & $sPath
			Return $aOut
		EndIf
		Local $iCall = $aCall[0]
		Local $sBak = _PluginsMakeBackup($sProfile, $sPath)
		If $sBak = "" Then
			$aOut[0] = False
			$aOut[1] = "Could not back up " & $sPath
			Return $aOut
		EndIf
		Local $vNew = BinaryMid($vData, 1, $iCall) & Binary("0x" & $sCall) & BinaryMid($vData, $iCall + 6, BinaryLen($vData) - $iCall - 5)
		If Not _PluginsWriteBytes($sPath, $vNew, $aPlan[$i][3], $sBak) Then
			$aOut[0] = False
			$aOut[1] = "Verification failed after writing " & $sPath
			Return $aOut
		EndIf
		_PluginsRowsAdd($aRows, $sPath, $sBak, $aPlan[$i][2], $aPlan[$i][3], "redgiant_aex")
		_PluginsLog("PATCHED: " & $sPath)
		$aOut[2] += 1
	Next
	$aOut[1] = "patched"
	Return $aOut
EndFunc

Func _PluginsOpHosts($sIni, $sSec, $sProfile, ByRef $aRows, ByRef $bHosts, ByRef $sHostsPath, ByRef $sHostsMarker)
	Local $aOut[6] = [True, "", 0, 0, 0, ""]
	Local $sPath = _PluginsExpandVars(IniRead($sIni, $sSec, "HostsPath", ""))
	Local $sMarker = StringStripWS(IniRead($sIni, $sSec, "Marker", ""), 3)
	Local $aDomains = _PluginsSplitPipe(IniRead($sIni, $sSec, "Domains", ""))
	Local $sAddress = StringStripWS(IniRead($sIni, $sSec, "Address", "127.0.0.1"), 3)
	If $sPath = "" Or $sMarker = "" Or UBound($aDomains) = 0 Then
		$aOut[0] = False
		$aOut[1] = "The hosts_block operation is incomplete."
		Return $aOut
	EndIf
	Local $aRes = _PluginsHostsAddBlock($sPath, $sMarker, $aDomains, $sAddress)
	If Not $aRes[0] Then
		$aOut[0] = False
		$aOut[1] = $aRes[1]
		Return $aOut
	EndIf
	$bHosts = True
	$sHostsPath = $sPath
	$sHostsMarker = $sMarker
	$aOut[2] = $aRes[2]
	If $aRes[2] = 1 And StringStripWS(IniRead($sIni, $sSec, "FlushDns", "0"), 3) = "1" Then _PluginsFlushDns()
	$aOut[1] = $aRes[1]
	Return $aOut
EndFunc

; ---------------------------------------------------------------------------
; Apply / Restore
; Returns [ok, message, detail].
; ---------------------------------------------------------------------------

Func _PluginsApplyProfile($sProfile, $sStatusFile = "")
	Local $aOut[3] = [False, "", ""]
	Local $sIni = _PluginsCatalogFile()
	If Not FileExists($sIni) Then
		$aOut[1] = "The Plugins catalogue was not found."
		Return $aOut
	EndIf
	If Not _PluginsProfileExists($sProfile) Then
		$aOut[1] = "Unknown patch profile."
		Return $aOut
	EndIf
	Local $aSteps = _PluginsSplitPipe(IniRead($sIni, "PatchProfile." & $sProfile, "Steps", ""))
	If UBound($aSteps) = 0 Then
		$aOut[1] = "The patch profile has no steps."
		Return $aOut
	EndIf
	Local $aRows = _PluginsLoadProfileRows($sProfile)
	Local $sStateFile = _PluginsStateFile()
	Local $sSecP = "Profile." & $sProfile
	Local $bHosts = (IniRead($sStateFile, $sSecP, "Hosts", "0") = "1")
	Local $sHostsPath = IniRead($sStateFile, $sSecP, "HostsPath", "")
	Local $sHostsMarker = IniRead($sStateFile, $sSecP, "HostsMarker", "")
	Local $iChanged = 0, $iAlready = 0, $iSkipped = 0
	For $i = 0 To UBound($aSteps) - 1
		Local $sStep = $aSteps[$i]
		Local $sSec = "PatchOp." & $sStep
		Local $sType = StringLower(StringStripWS(IniRead($sIni, $sSec, "Type", ""), 3))
		_PluginsWriteProgress($sStatusFile, "PATCH", "Applying " & $sStep & "...", "Step " & ($i + 1) & " of " & UBound($aSteps))
		Local $aRes[6] = [False, "Unknown patch operation: " & $sStep, 0, 0, 0, $sStep]
		Switch $sType
			Case "maxonapp_strings"
				$aRes = _PluginsOpStrings($sIni, $sSec, $sProfile, $aRows)
			Case "byte_patch"
				$aRes = _PluginsOpStrings($sIni, $sSec, $sProfile, $aRows, "byte_patch")
			Case "service_call"
				$aRes = _PluginsOpServiceCall($sIni, $sSec, $sProfile, $aRows)
			Case "prefs_tail_uint32"
				$aRes = _PluginsOpPrefsTail($sIni, $sSec, $sProfile, $aRows)
			Case "pattern_files"
				$aRes = _PluginsOpPatternFiles($sIni, $sSec, $sProfile, $aRows)
			Case "pattern_tree"
				$aRes = _PluginsOpPatternTree($sIni, $sSec, $sProfile, $aRows)
			Case "hosts_block"
				$aRes = _PluginsOpHosts($sIni, $sSec, $sProfile, $aRows, $bHosts, $sHostsPath, $sHostsMarker)
		EndSwitch
		If Not $aRes[0] Then
			_PluginsLog("FAILED " & $sStep & ": " & $aRes[1] & " " & $aRes[5])
			_PluginsRowsUpdateMeta($aRows)
			_PluginsSaveProfile($sProfile, $aRows, $bHosts, $sHostsPath, $sHostsMarker, "Incomplete", _PluginsTimestamp())
			$aOut[1] = $aRes[1]
			$aOut[2] = $aRes[5]
			Return $aOut
		EndIf
		$iChanged += $aRes[2]
		$iAlready += $aRes[3]
		$iSkipped += $aRes[4]
	Next
	If $iChanged + $iAlready = 0 Then
		$aOut[0] = True
		$aOut[1] = "No plugin files were found to patch."
		_PluginsLog("PATCH RESULT: " & $aOut[1])
		Return $aOut
	EndIf
	_PluginsRowsUpdateMeta($aRows)
	_PluginsSaveProfile($sProfile, $aRows, $bHosts, $sHostsPath, $sHostsMarker, "Patched", _PluginsTimestamp())
	If $iChanged > 0 Then
		$aOut[1] = "Patched " & $iChanged & " file(s); " & $iAlready & " already patched, " & $iSkipped & " skipped."
	Else
		$aOut[1] = "The plugin patch is already applied (" & $iAlready & " verified)."
	EndIf
	$aOut[0] = True
	_PluginsLog("PATCH RESULT: " & $aOut[1])
	Return $aOut
EndFunc

Func _PluginsRestoreProfile($sProfile, $sStatusFile = "")
	Local $aOut[3] = [False, "", ""]
	If Not _PluginsProfileExists($sProfile) Then
		$aOut[1] = "Unknown patch profile."
		Return $aOut
	EndIf
	Local $sStateFile = _PluginsStateFile()
	Local $sSecP = "Profile." & $sProfile
	Local $aRows = _PluginsLoadProfileRows($sProfile)
	Local $bHosts = (IniRead($sStateFile, $sSecP, "Hosts", "0") = "1")
	Local $sHostsPath = IniRead($sStateFile, $sSecP, "HostsPath", "")
	Local $sHostsMarker = IniRead($sStateFile, $sSecP, "HostsMarker", "")
	If UBound($aRows) = 0 And Not $bHosts Then
		$aOut[0] = True
		$aOut[1] = "Nothing to restore for this profile."
		Return $aOut
	EndIf
	Local $iRestored = 0, $iAlready = 0, $iSkipped = 0
	For $i = 0 To UBound($aRows) - 1
		Local $sPath = $aRows[$i][0]
		Local $sBak = $aRows[$i][1]
		Local $sOrig = $aRows[$i][2]
		Local $sPatched = $aRows[$i][3]
		Local $sKind = $aRows[$i][4]
		_PluginsWriteProgress($sStatusFile, "RESTORE", "Restoring " & StringRegExpReplace($sPath, "^.*\\", "") & "...", "File " & ($i + 1) & " of " & UBound($aRows))
		If Not FileExists($sPath) Then
			$iSkipped += 1
			ContinueLoop
		EndIf
		Local $sCur = _PluginsSHA256($sPath)
		If $sCur = $sOrig Then
			$iAlready += 1
			ContinueLoop
		EndIf
		If $sCur <> $sPatched Then
			$aOut[1] = "Refusing to restore an untracked version: " & $sPath
			$aOut[2] = $sCur
			Return $aOut
		EndIf
		If $sBak = "" Or Not FileExists($sBak) Then
			$aOut[1] = "The backup is missing for " & $sPath
			Return $aOut
		EndIf
		Local $sService = ""
		If $sKind = "maxon_service" Then
			$sService = StringStripWS(IniRead(_PluginsCatalogFile(), "PatchOp.maxon_service", "ServiceName", ""), 3)
			If $sService <> "" And Not _PluginsServiceStop($sService) Then
				$aOut[1] = "Could not stop the " & $sService & " service."
				Return $aOut
			EndIf
		EndIf
		Local $sAttrib = FileGetAttrib($sPath)
		If StringInStr($sAttrib, "R") Then FileSetAttrib($sPath, "-R")
		Local $bCopy = FileCopy($sBak, $sPath, $FC_OVERWRITE)
		If StringInStr($sAttrib, "R") Then FileSetAttrib($sPath, "+R")
		If $sService <> "" Then _PluginsServiceStart($sService)
		If Not $bCopy Or _PluginsSHA256($sPath) <> $sOrig Then
			$aOut[1] = "Could not restore " & $sPath & " from its backup."
			Return $aOut
		EndIf
		_PluginsLog("RESTORED: " & $sPath)
		$iRestored += 1
	Next
	Local $iHostsRemoved = 0
	If $bHosts Then
		Local $aRes = _PluginsHostsRemoveBlock($sHostsPath, $sHostsMarker)
		If Not $aRes[0] Then
			$aOut[1] = $aRes[1]
			Return $aOut
		EndIf
		$iHostsRemoved = $aRes[2]
	EndIf
	Local $aEmpty[0][5]
	_PluginsSaveProfile($sProfile, $aEmpty, False, "", "", "Not patched", _PluginsTimestamp())
	$aOut[0] = True
	If $iRestored + $iAlready + $iHostsRemoved = 0 Then
		$aOut[1] = "Nothing to restore for this profile."
	Else
		$aOut[1] = "Restored " & $iRestored & " file(s); " & $iAlready & " were already original, " & $iSkipped & " skipped."
		If $iHostsRemoved > 0 Then $aOut[1] &= " Maxon telemetry hosts removed."
	EndIf
	_PluginsLog("RESTORE RESULT: " & $aOut[1])
	Return $aOut
EndFunc

; ---------------------------------------------------------------------------
; Status JSON
; ---------------------------------------------------------------------------

Func _PluginsJsonStringArray($aItems)
	Local $sJson = "[", $bFirst = True
	For $i = 0 To UBound($aItems) - 1
		If Not $bFirst Then $sJson &= ","
		$sJson &= '"' & _PluginsJsonEscape($aItems[$i]) & '"'
		$bFirst = False
	Next
	Return $sJson & "]"
EndFunc

Func _PluginsStatusJson()
	Local $sIni = _PluginsCatalogFile()
	Local $bCatalog = FileExists($sIni)
	Local $aHosts = _PluginsHostIds()
	Local $aSuites = _PluginsSuiteIds()
	Local $aRunning = _PluginsRunningHosts()
	Local $sHostsJson = ""
	For $i = 0 To UBound($aHosts) - 1
		If $i > 0 Then $sHostsJson &= ","
		Local $sId = $aHosts[$i]
		Local $bRun = (_PluginsIndexInsensitive($aRunning, $sId) >= 0)
		$sHostsJson &= '{"id":"' & _PluginsJsonEscape($sId) & '","name":"' & _PluginsJsonEscape(_PluginsHostName($sId)) & _
				'","order":' & IniRead($sIni, "Host." & $sId, "Order", "0") & _
				',"process":"' & _PluginsJsonEscape(_PluginsHostProcess($sId)) & '","running":' & _PluginsJsonBool($bRun) & '}'
	Next
	Local $iInstalled = 0
	Local $sSuitesJson = ""
	For $i = 0 To UBound($aSuites) - 1
		Local $sId = $aSuites[$i]
		Local $sSec = "Suite." & $sId
		Local $bPlanned = (StringLower(StringStripWS(IniRead($sIni, $sSec, "Status", ""), 3)) = "planned")
		Local $aInst[3] = [False, "", ""]
		If Not $bPlanned Then $aInst = _PluginsDetectSuite($sId)
		If $aInst[0] Then $iInstalled += 1
		Local $sProfile = StringStripWS(IniRead($sIni, $sSec, "PatchProfile", ""), 3)
		Local $aInfo[4] = ["Not patched", 0, 0, ""]
		If $bPlanned Then
			$aInfo[0] = "Planned"
		ElseIf $sProfile <> "" Then
			$aInfo = _PluginsProfileInfo($sProfile)
		EndIf
		Local $sFile = StringStripWS(IniRead($sIni, $sSec, "File", ""), 3)
		Local $sDownload = _PluginsRootDir() & "\downloads\" & $sFile
		Local $bDownloaded = ($sFile <> "" And FileExists($sDownload))
		Local $sState = "Not patched"
		If $bPlanned Then
			$sState = "Planned"
		ElseIf Not $aInst[0] Then
			$sState = "Not installed"
		ElseIf $aInfo[0] <> "" Then
			$sState = $aInfo[0]
		EndIf
		If $i > 0 Then $sSuitesJson &= ","
		$sSuitesJson &= '{"id":"' & _PluginsJsonEscape($sId) & '","name":"' & _PluginsJsonEscape(IniRead($sIni, $sSec, "Name", $sId)) & _
				'","vendor":"' & _PluginsJsonEscape(IniRead($sIni, $sSec, "Vendor", "")) & _
				'","version":"' & _PluginsJsonEscape(IniRead($sIni, $sSec, "Version", "")) & _
				'","hosts":' & _PluginsJsonStringArray(_PluginsSplitPipe(IniRead($sIni, $sSec, "Hosts", ""))) & _
				',"installed":' & _PluginsJsonBool($aInst[0]) & _
				',"installed_version":"' & _PluginsJsonEscape($aInst[1]) & '","install_path":"' & _PluginsJsonEscape($aInst[2]) & '"' & _
				',"patch_profile":"' & _PluginsJsonEscape($sProfile) & '"' & _
				',"required":' & _PluginsJsonBool(StringStripWS(IniRead($sIni, $sSec, "Required", "0"), 3) = "1") & _
				',"planned":' & _PluginsJsonBool($bPlanned) & _
				',"note":"' & _PluginsJsonEscape(IniRead($sIni, $sSec, "Note", "")) & '"' & _
				',"includes":"' & _PluginsJsonEscape(IniRead($sIni, $sSec, "Includes", "")) & '"' & _
				',"downloaded":' & _PluginsJsonBool($bDownloaded) & _
				',"download_path":"' & _PluginsJsonEscape($bDownloaded ? $sDownload : "") & '"' & _
				',"installer":{"file":"' & _PluginsJsonEscape($sFile) & '","url":"' & _PluginsJsonEscape(IniRead($sIni, $sSec, "Url", "")) & _
				'","sha256":"' & _PluginsJsonEscape(StringLower(IniRead($sIni, $sSec, "Sha256", ""))) & _
				'","size":' & IniRead($sIni, $sSec, "Size", "0") & '}' & _
				',"patch":{"profile":"' & _PluginsJsonEscape($sProfile) & '","state":"' & _PluginsJsonEscape($sState) & _
				'","verified":' & $aInfo[1] & ',"total":' & $aInfo[2] & ',"applied":"' & _PluginsJsonEscape($aInfo[3]) & '"}' & '}'
	Next
	Local $sMessage
	If Not $bCatalog Then
		$sMessage = "The Plugins catalogue was not found."
	ElseIf UBound($aSuites) = 0 Then
		$sMessage = "No plugin suites are defined in catalog.ini."
	Else
		$sMessage = UBound($aSuites) & " plugin suite(s), " & $iInstalled & " installed."
	EndIf
	Return '{"schema":1,"done":true,"ok":' & _PluginsJsonBool($bCatalog) & ',"phase":"DONE"' & _
			',"plugins_dir":"' & _PluginsJsonEscape(_PluginsRootDir()) & '"' & _
			',"catalog_found":' & _PluginsJsonBool($bCatalog) & _
			',"message":"' & _PluginsJsonEscape($sMessage) & '"' & _
			',"running_hosts":' & _PluginsJsonStringArray($aRunning) & _
			',"hosts":[' & $sHostsJson & '],"suites":[' & $sSuitesJson & ']}'
EndFunc

Func _PluginsActionJson($sAction, $sId, $bOk, $sMessage, $sDetail = "")
	Return '{"done":true,"ok":' & _PluginsJsonBool($bOk) & _
			',"phase":"' & ($bOk ? "DONE" : "FAILED") & '"' & _
			',"action":"' & _PluginsJsonEscape($sAction) & '"' & _
			',"id":"' & _PluginsJsonEscape($sId) & '"' & _
			',"message":"' & _PluginsJsonEscape($sMessage) & '"' & _
			',"detail":"' & _PluginsJsonEscape($sDetail) & '"' & _
			',"status":' & _PluginsStatusJson() & '}'
EndFunc

; ---------------------------------------------------------------------------
; Download / Install
; ---------------------------------------------------------------------------

; Returns [ok, installerPath, message].
Func _PluginsDownloadInstaller($sSuiteId, $sStatusFile)
	Local $aOut[3] = [False, "", ""]
	Local $sIni = _PluginsCatalogFile()
	Local $sSec = "Suite." & $sSuiteId
	If StringLower(StringStripWS(IniRead($sIni, $sSec, "Status", ""), 3)) = "planned" Then
		$aOut[2] = "This plugin package is planned and not available yet."
		Return $aOut
	EndIf
	Local $sUrl = StringStripWS(IniRead($sIni, $sSec, "Url", ""), 3)
	Local $sSha = StringLower(StringStripWS(IniRead($sIni, $sSec, "Sha256", ""), 3))
	Local $iSize = Number(IniRead($sIni, $sSec, "Size", "0"))
	Local $sFile = StringStripWS(IniRead($sIni, $sSec, "File", ""), 3)
	Local $sName = IniRead($sIni, $sSec, "Name", $sSuiteId)
	Local $sVersion = IniRead($sIni, $sSec, "Version", "")
	If $sUrl = "" Or $sSha = "" Or $sFile = "" Then
		$aOut[2] = "The suite has no pinned installer download."
		Return $aOut
	EndIf
	Local $sDestDir = _PluginsRootDir() & "\downloads"
	If Not FileExists($sDestDir) Then DirCreate($sDestDir)
	Local $sDest = $sDestDir & "\" & $sFile
	If FileExists($sDest) And _PluginsSHA256($sDest) = $sSha Then
		$aOut[0] = True
		$aOut[1] = $sDest
		$aOut[2] = "Using the already downloaded installer."
		Return $aOut
	EndIf
	Local $sPart = $sDest & ".part"
	If FileExists($sPart) Then FileDelete($sPart)
	_PluginsWriteProgress($sStatusFile, "DOWNLOAD", "Downloading " & $sName & " " & $sVersion & "...", $sUrl)
	_PluginsLog("DOWNLOAD: " & $sUrl)
	Local $hDownload = InetGet($sUrl, $sPart, BitOR($INET_FORCERELOAD, $INET_BINARYTRANSFER), $INET_DOWNLOADBACKGROUND)
	If @error Or $hDownload = 0 Then
		$aOut[2] = "The download could not be started."
		Return $aOut
	EndIf
	Local $iLastPercent = -1
	Local $tLastWrite = TimerInit()
	While True
		Local $aInfo = InetGetInfo($hDownload)
		If @error Or Not IsArray($aInfo) Then
			InetClose($hDownload)
			If FileExists($sPart) Then FileDelete($sPart)
			$aOut[2] = "The download status could not be read."
			Return $aOut
		EndIf
		If $aInfo[$INET_DOWNLOADCOMPLETE] Then ExitLoop
		Local $iRead = Number($aInfo[$INET_DOWNLOADREAD])
		Local $iTotal = Number($aInfo[$INET_DOWNLOADSIZE])
		If $iTotal <= 0 And $iSize > 0 Then $iTotal = $iSize
		Local $iPercent = -1
		If $iTotal > 0 Then $iPercent = Int(($iRead * 100) / $iTotal)
		If $iPercent <> $iLastPercent And TimerDiff($tLastWrite) > 700 Then
			$iLastPercent = $iPercent
			$tLastWrite = TimerInit()
			Local $sProgress = Round($iRead / 1048576, 1) & " / " & Round($iTotal / 1048576, 1) & " MB"
			If $iPercent >= 0 Then $sProgress = $iPercent & "% (" & $sProgress & ")"
			_PluginsWriteProgress($sStatusFile, "DOWNLOAD", "Downloading " & $sName & " " & $sVersion & "...", $sProgress)
		EndIf
		Sleep(250)
	WEnd
	Local $aDone = InetGetInfo($hDownload)
	Local $bSuccess = False
	Local $iDownloadError = 0
	If IsArray($aDone) Then
		$bSuccess = $aDone[$INET_DOWNLOADSUCCESS]
		$iDownloadError = Number($aDone[$INET_DOWNLOADERROR])
	EndIf
	InetClose($hDownload)
	If Not $bSuccess Then
		If FileExists($sPart) Then FileDelete($sPart)
		$aOut[2] = "The download failed (network error " & $iDownloadError & ")."
		Return $aOut
	EndIf
	If $iSize > 0 And FileGetSize($sPart) <> $iSize Then
		If FileExists($sPart) Then FileDelete($sPart)
		$aOut[2] = "The downloaded installer is incomplete."
		Return $aOut
	EndIf
	Local $sGot = _PluginsSHA256($sPart)
	If $sGot = "" Or $sGot <> $sSha Then
		If FileExists($sPart) Then FileDelete($sPart)
		$aOut[2] = "The downloaded installer failed the SHA-256 check."
		Return $aOut
	EndIf
	If FileExists($sDest) Then FileDelete($sDest)
	If Not FileMove($sPart, $sDest) Then
		If FileExists($sPart) Then FileDelete($sPart)
		$aOut[2] = "The installer could not be stored in " & $sDestDir & "."
		Return $aOut
	EndIf
	$aOut[0] = True
	$aOut[1] = $sDest
	$aOut[2] = "Downloaded " & $sName & " " & $sVersion & "."
	Return $aOut
EndFunc

Func _PluginsExtractZip($sZip, $sDest)
	If FileExists($sDest) Then DirRemove($sDest, 1)
	If Not DirCreate($sDest) Then Return False
	Local $sScript = $sDest & ".extract.ps1"
	Local $sZipQ = StringReplace($sZip, "'", "''")
	Local $sDestQ = StringReplace($sDest, "'", "''")
	Local $sPs = "Add-Type -AssemblyName System.IO.Compression.FileSystem" & @CRLF & _
			"[System.IO.Compression.ZipFile]::ExtractToDirectory('" & $sZipQ & "', '" & $sDestQ & "')" & @CRLF & "exit 0" & @CRLF
	If Not _PluginsWriteText($sScript, $sPs) Then Return False
	Local $iExit = RunWait('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' & $sScript & '"', "", @SW_HIDE)
	FileDelete($sScript)
	Return ($iExit = 0)
EndFunc

; Returns [ok, message, detail].
Func _PluginsRunInstaller($sSuiteId, $sInstaller, $sStatusFile = "")
	Local $aOut[3] = [False, "", ""]
	Local $sIni = _PluginsCatalogFile()
	Local $sSec = "Suite." & $sSuiteId
	Local $sName = IniRead($sIni, $sSec, "Name", $sSuiteId)
	Local $sVersion = IniRead($sIni, $sSec, "Version", "")
	Local $sSha = StringLower(StringStripWS(IniRead($sIni, $sSec, "Sha256", ""), 3))
	Local $iSize = Number(IniRead($sIni, $sSec, "Size", "0"))
	Local $sSilent = StringStripWS(IniRead($sIni, $sSec, "SilentArgs", ""), 3)
	Local $sArchive = StringLower(StringStripWS(IniRead($sIni, $sSec, "Archive", ""), 3))
	Local $sInnerInstaller = StringStripWS(IniRead($sIni, $sSec, "InnerInstaller", ""), 3)
	If $sInstaller = "" Then $sInstaller = _PluginsRootDir() & "\downloads\" & StringStripWS(IniRead($sIni, $sSec, "File", ""), 3)
	If Not FileExists($sInstaller) Then
		$aOut[1] = "The installer was not found. Download it first."
		$aOut[2] = $sInstaller
		Return $aOut
	EndIf
	If $iSize > 0 And FileGetSize($sInstaller) <> $iSize Then
		$aOut[1] = "The installer size does not match the pinned catalogue entry."
		$aOut[2] = $sInstaller
		Return $aOut
	EndIf
	Local $sHash = _PluginsSHA256($sInstaller)
	If $sSha = "" Or $sHash <> $sSha Then
		$aOut[1] = "The installer failed the SHA-256 check."
		$aOut[2] = $sHash
		Return $aOut
	EndIf
	Local $sRun = $sInstaller
	Local $sExtracted = ""
	If $sArchive <> "" Then
		If $sArchive <> "zip" Or $sInnerInstaller = "" Then
			$aOut[1] = "The suite has an unsupported installer archive."
			$aOut[2] = $sInstaller
			Return $aOut
		EndIf
		$sExtracted = _PluginsRootDir() & "\downloads\extract-" & $sSuiteId
		If Not _PluginsExtractZip($sInstaller, $sExtracted) Then
			$aOut[1] = "The " & $sName & " installer archive could not be extracted."
			$aOut[2] = $sInstaller
			Return $aOut
		EndIf
		$sRun = $sExtracted & "\" & $sInnerInstaller
		If Not FileExists($sRun) Then
			$aOut[1] = "The " & $sName & " installer archive has no " & $sInnerInstaller & "."
			$aOut[2] = $sRun
			Return $aOut
		EndIf
	EndIf
	Local $sRunning = _PluginsSuiteRunningHostName($sSuiteId)
	If $sRunning <> "" Then
		$aOut[1] = "Close " & $sRunning & " before installing."
		Return $aOut
	EndIf
	If Not IsAdmin() Then
		$aOut[1] = "Administrator rights are required to install " & $sName & "."
		Return $aOut
	EndIf
	_PluginsLog("INSTALL: " & $sRun & " " & $sSilent)
	_PluginsWriteProgress($sStatusFile, "INSTALL", "Installing " & $sName & " " & $sVersion & "...", "The installer runs silently. This can take several minutes.")
	Local $iExit = RunWait('"' & $sRun & '" ' & $sSilent, "", @SW_HIDE)
	If $iExit <> 0 And $iExit <> 3010 Then
		$aOut[1] = "The " & $sName & " installer exited with code " & $iExit & "."
		$aOut[2] = $sInstaller
		Return $aOut
	EndIf
	_PluginsWriteProgress($sStatusFile, "INSTALL", "Waiting for " & $sName & " to appear...", $sInstaller)
	Local $aInst = _PluginsDetectSuite($sSuiteId)
	For $t = 1 To 20
		If $aInst[0] Then ExitLoop
		Sleep(500)
		$aInst = _PluginsDetectSuite($sSuiteId)
	Next
	If Not $aInst[0] Then
		$aOut[1] = "The installer finished, but " & $sName & " was not detected."
		$aOut[2] = $sInstaller
		Return $aOut
	EndIf
	$aOut[0] = True
	$aOut[1] = "Installed " & $sName & " " & $sVersion & "."
	$aOut[2] = $sInstaller
	Return $aOut
EndFunc

; Combined one-click pipeline: download (when needed) -> silent install (when
; the suite is not installed yet) -> apply the suite's patch profile.
; An already installed suite is patched in place without downloading or running
; its installer again. Returns [ok, message, detail].
Func _PluginsInstallSuite($sSuiteId, $sInstaller = "", $sStatusFile = "")
	Local $aOut[3] = [False, "", ""]
	Local $sIni = _PluginsCatalogFile()
	Local $sSec = "Suite." & $sSuiteId
	Local $sName = IniRead($sIni, $sSec, "Name", $sSuiteId)
	Local $sVersion = IniRead($sIni, $sSec, "Version", "")
	If StringLower(StringStripWS(IniRead($sIni, $sSec, "Status", ""), 3)) = "planned" Then
		$aOut[1] = "This plugin package is planned and not available yet."
		Return $aOut
	EndIf
	Local $sProfile = StringStripWS(IniRead($sIni, $sSec, "PatchProfile", ""), 3)
	If $sProfile = "" Or Not _PluginsProfileExists($sProfile) Then
		$aOut[1] = "The suite has no valid patch profile."
		Return $aOut
	EndIf

	Local $aInst = _PluginsDetectSuite($sSuiteId)
	Local $sInstalledMsg = ""
	If Not $aInst[0] Then
		Local $sRunning = _PluginsSuiteRunningHostName($sSuiteId)
		If $sRunning <> "" Then
			$aOut[1] = "Close " & $sRunning & " before installing."
			Return $aOut
		EndIf
		Local $sUse = $sInstaller
		If $sUse = "" Then $sUse = _PluginsRootDir() & "\downloads\" & StringStripWS(IniRead($sIni, $sSec, "File", ""), 3)
		Local $bHaveInstaller = False
		If FileExists($sUse) Then
			If $sInstaller <> "" Then
				$bHaveInstaller = True
			Else
				Local $sWantSha = StringLower(StringStripWS(IniRead($sIni, $sSec, "Sha256", ""), 3))
				If $sWantSha <> "" And _PluginsSHA256($sUse) = $sWantSha Then $bHaveInstaller = True
			EndIf
		EndIf
		If Not $bHaveInstaller Then
			_PluginsWriteProgress($sStatusFile, "DOWNLOAD", "Downloading " & $sName & " " & $sVersion & "...", "")
			Local $aDl = _PluginsDownloadInstaller($sSuiteId, $sStatusFile)
			If Not $aDl[0] Then
				$aOut[1] = "Download failed: " & $aDl[2]
				Return $aOut
			EndIf
			$sUse = $aDl[1]
			_PluginsLog("DOWNLOAD RESULT: " & $aDl[2])
		EndIf
		Local $aInstall = _PluginsRunInstaller($sSuiteId, $sUse, $sStatusFile)
		If Not $aInstall[0] Then
			$aOut[1] = $aInstall[1]
			$aOut[2] = $aInstall[2]
			Return $aOut
		EndIf
		$sInstalledMsg = $aInstall[1]
	Else
		_PluginsLog("INSTALL: " & $sName & " is already installed; applying the patch in place.")
	EndIf

	Local $sRunningPatch = _PluginsSuiteRunningHostName($sSuiteId)
	If $sRunningPatch <> "" Then
		If $sInstalledMsg <> "" Then
			$aOut[1] = $sInstalledMsg & " Close " & $sRunningPatch & " before patching."
		Else
			$aOut[1] = "Close " & $sRunningPatch & " before patching."
		EndIf
		Return $aOut
	EndIf
	_PluginsWriteProgress($sStatusFile, "PATCH", "Applying the plugin patch...", "")
	Local $aPatch = _PluginsApplyProfile($sProfile, $sStatusFile)
	If Not $aPatch[0] Then
		If $sInstalledMsg <> "" Then
			$aOut[1] = $sInstalledMsg & " The patch failed: " & $aPatch[1]
		Else
			$aOut[1] = "The patch failed: " & $aPatch[1]
		EndIf
		$aOut[2] = $aPatch[2]
		Return $aOut
	EndIf
	$aOut[0] = True
	If $sInstalledMsg <> "" Then
		$aOut[1] = $sInstalledMsg & " " & $aPatch[1]
	Else
		$aOut[1] = "Already installed. " & $aPatch[1]
	EndIf
	Return $aOut
EndFunc

; ---------------------------------------------------------------------------
; CLI (called from ui-cli.au3)
; ---------------------------------------------------------------------------

Func _PluginsCliStatus($sOutFile)
	$g_sPluginsLogFile = $sOutFile & ".log"
	FileDelete($g_sPluginsLogFile)
	_PluginsWriteText($sOutFile, _PluginsStatusJson())
	Return 0
EndFunc

Func _PluginsCliPatch($sProfile, $sOutFile)
	$g_sPluginsLogFile = $sOutFile & ".log"
	FileDelete($g_sPluginsLogFile)
	Local $sId = StringLower(StringStripWS($sProfile, 3))
	If Not _PluginsSafeId($sId) Then
		_PluginsWriteText($sOutFile, _PluginsActionJson("patch", $sId, False, "Invalid patch profile id.", ""))
		Return 2
	EndIf
	If Not _PluginsProfileExists($sId) Then
		_PluginsWriteText($sOutFile, _PluginsActionJson("patch", $sId, False, "Unknown patch profile.", ""))
		Return 2
	EndIf
	_PluginsWriteProgress($sOutFile, "PATCH", "Starting the plugin patch...", "")
	Local $aResult = _PluginsApplyProfile($sId, $sOutFile)
	_PluginsWriteText($sOutFile, _PluginsActionJson("patch", $sId, $aResult[0], $aResult[1], $aResult[2]))
	If $aResult[0] Then Return 0
	Return 2
EndFunc

Func _PluginsCliRestore($sProfile, $sOutFile)
	$g_sPluginsLogFile = $sOutFile & ".log"
	FileDelete($g_sPluginsLogFile)
	Local $sId = StringLower(StringStripWS($sProfile, 3))
	If Not _PluginsSafeId($sId) Then
		_PluginsWriteText($sOutFile, _PluginsActionJson("restore", $sId, False, "Invalid patch profile id.", ""))
		Return 2
	EndIf
	If Not _PluginsProfileExists($sId) Then
		_PluginsWriteText($sOutFile, _PluginsActionJson("restore", $sId, False, "Unknown patch profile.", ""))
		Return 2
	EndIf
	_PluginsWriteProgress($sOutFile, "RESTORE", "Starting the restore...", "")
	Local $aResult = _PluginsRestoreProfile($sId, $sOutFile)
	_PluginsWriteText($sOutFile, _PluginsActionJson("restore", $sId, $aResult[0], $aResult[1], $aResult[2]))
	If $aResult[0] Then Return 0
	Return 2
EndFunc

Func _PluginsCliDownload($sSuiteId, $sOutFile)
	$g_sPluginsLogFile = $sOutFile & ".log"
	FileDelete($g_sPluginsLogFile)
	Local $sId = StringLower(StringStripWS($sSuiteId, 3))
	If Not _PluginsSafeId($sId) Then
		_PluginsWriteText($sOutFile, _PluginsActionJson("download", $sId, False, "Invalid plugin suite id.", ""))
		Return 2
	EndIf
	If Not _PluginsSuiteExists($sId) Then
		_PluginsWriteText($sOutFile, _PluginsActionJson("download", $sId, False, "Unknown plugin suite.", ""))
		Return 2
	EndIf
	Local $aResult = _PluginsDownloadInstaller($sId, $sOutFile)
	_PluginsWriteText($sOutFile, _PluginsActionJson("download", $sId, $aResult[0], $aResult[2], $aResult[1]))
	If $aResult[0] Then Return 0
	Return 2
EndFunc

Func _PluginsCliInstall($sSuiteId, $sOutFile, $sInstaller = "")
	$g_sPluginsLogFile = $sOutFile & ".log"
	FileDelete($g_sPluginsLogFile)
	Local $sId = StringLower(StringStripWS($sSuiteId, 3))
	If Not _PluginsSafeId($sId) Then
		_PluginsWriteText($sOutFile, _PluginsActionJson("install", $sId, False, "Invalid plugin suite id.", ""))
		Return 2
	EndIf
	If Not _PluginsSuiteExists($sId) Then
		_PluginsWriteText($sOutFile, _PluginsActionJson("install", $sId, False, "Unknown plugin suite.", ""))
		Return 2
	EndIf
	_PluginsWriteProgress($sOutFile, "DOWNLOAD", "Preparing the " & $sId & " installation...", "")
	Local $aResult = _PluginsInstallSuite($sId, $sInstaller, $sOutFile)
	_PluginsWriteText($sOutFile, _PluginsActionJson("install", $sId, $aResult[0], $aResult[1], $aResult[2]))
	If $aResult[0] Then Return 0
	Return 2
EndFunc
