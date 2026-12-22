; Regression harness for the Plugins (Maxon / Red Giant) engine module.
; Run with the AutoIt interpreter, as analysis/test_plugins_patch.py does.
; It uses a synthetic catalogue and root; the real hosts file, Adobe and Maxon
; installations are never touched.
#include <Array.au3>
#include <Crypt.au3>
#include <File.au3>
#include <FileConstants.au3>

#include "..\work\GenP-v4.2.2-UI\includes\plugins.au3"

Local $sReport = ""
If $CmdLine[0] >= 1 Then $sReport = $CmdLine[1]
Local $iFail = 0

Func Check($sName, $bOk, $sDetail = "")
	Local $sLine = ($bOk ? "PASS" : "FAIL") & " | " & $sName
	If $sDetail <> "" Then $sLine &= " | " & StringReplace(StringReplace($sDetail, @CR, " "), @LF, " ")
	If $sReport <> "" Then FileWriteLine($sReport, $sLine)
	If Not $bOk Then $iFail += 1
EndFunc

Func WriteTestFile($sPath, $sText)
	Local $h = FileOpen($sPath, 2)
	If $h = -1 Then Return False
	FileWrite($h, $sText)
	FileClose($h)
	Return True
EndFunc

Func WriteTestBinary($sPath, $vData)
	Local $h = FileOpen($sPath, 2 + 16)
	If $h = -1 Then Return False
	FileWrite($h, $vData)
	FileClose($h)
	Return True
EndFunc

Func ReadTestBinary($sPath)
	Local $h = FileOpen($sPath, 16)
	If $h = -1 Then Return Binary("")
	Local $vData = FileRead($h)
	FileClose($h)
	Return $vData
EndFunc

Func ZeroHex($iBytes)
	Local $s = ""
	For $i = 1 To $iBytes
		$s &= "00"
	Next
	Return $s
EndFunc

Func HexSetByte($sHex, $iOffset, $sByteHex)
	Return StringLeft($sHex, $iOffset * 2) & $sByteHex & StringMid($sHex, $iOffset * 2 + 3)
EndFunc

Func HexFile($sPath, $sHex)
	Return WriteTestBinary($sPath, Binary("0x" & $sHex))
EndFunc

Func CountText($sText, $sNeedle)
	Local $iCount = 0
	Local $iPos = 1
	While True
		Local $iFound = StringInStr($sText, $sNeedle, 0, 1, $iPos)
		If $iFound = 0 Then ExitLoop
		$iCount += 1
		$iPos = $iFound + StringLen($sNeedle)
	WEnd
	Return $iCount
EndFunc

Local $sRoot = @ScriptDir & "\..\work\ci-automation\tmp\plugins-test"
If FileExists($sRoot) Then
	FileSetAttrib($sRoot, "-R", 1)
	DirRemove($sRoot, 1)
EndIf
DirCreate($sRoot)
EnvSet("GENP_PLUGINS_DIR", $sRoot)
$g_sPluginsLogFile = $sRoot & "\test.log"
If $sReport <> "" Then
	Local $hReport = FileOpen($sReport, 2)
	If $hReport <> -1 Then FileClose($hReport)
EndIf

Local $sPrefix = "448B4C24684533C0488B542448488B4C2440"
Local $sPostfix = "89442420837C24200074"

; --- Synthetic files --------------------------------------------------------

; 1) Maxon.exe-style string patch: two 0x6E bytes at offsets 8 and 17.
Local $sStrings = $sRoot & "\App Manager\Maxon.exe"
DirCreate($sRoot & "\App Manager")
Local $sStrHex = ZeroHex(48)
$sStrHex = HexSetByte($sStrHex, 8, "6E")
$sStrHex = HexSetByte($sStrHex, 17, "6E")
HexFile($sStrings, $sStrHex)
Local $sStrOrig = _PluginsSHA256($sStrings)
Local $sStrPatchedHex = HexSetByte(HexSetByte($sStrHex, 8, "7A"), 17, "7A")
Local $sStrTmp = $sRoot & "\strings-patched.tmp"
HexFile($sStrTmp, $sStrPatchedHex)
Local $sStrPatched = _PluginsSHA256($sStrTmp)
FileDelete($sStrTmp)

; 2) Service-style call and string patch.
Local $sSvc = $sRoot & "\Services\Red Giant Service.exe"
DirCreate($sRoot & "\Services")
Local $sSvcHex = ZeroHex(12) & $sPrefix & "E811223344" & $sPostfix & ZeroHex(12) & "616E7469706972616379" & ZeroHex(12)
HexFile($sSvc, $sSvcHex)
Local $sSvcOrig = _PluginsSHA256($sSvc)
Local $sSvcPatchedHex = ZeroHex(12) & $sPrefix & "B800000000" & $sPostfix & ZeroHex(12) & "306E7469706972616379" & ZeroHex(12)
Local $sSvcTmp = $sRoot & "\service-patched.tmp"
HexFile($sSvcTmp, $sSvcPatchedHex)
Local $sSvcPatched = _PluginsSHA256($sSvcTmp)
FileDelete($sSvcTmp)

; 3) Two Cinema 4D license-type prefs files plus one unrelated file.
Local $sPrefDir1 = $sRoot & "\appdata\Maxon\Maxon Cinema 4D 2026_ABC"
Local $sPrefDir2 = $sRoot & "\appdata\Maxon\Maxon Cinema 4D 2027_XYZ"
Local $sPrefDir3 = $sRoot & "\appdata\Maxon\Other Product"
DirCreate($sPrefDir1)
DirCreate($sPrefDir2)
DirCreate($sPrefDir3)
Local $sPref1 = $sPrefDir1 & "\licensetype.prf"
Local $sPref2 = $sPrefDir2 & "\licensetype.prf"
Local $sPref3 = $sPrefDir3 & "\licensetype.prf"
Local $sPrefHex = ZeroHex(12) & "06000000"
HexFile($sPref1, $sPrefHex)
HexFile($sPref2, $sPrefHex)
HexFile($sPref3, $sPrefHex)
Local $sPref3Hash = _PluginsSHA256($sPref3)

; 4) Two pattern_files targets plus one missing path.
Local $sOfxDir = $sRoot & "\Program Files\Red Giant\Plugins\OFX"
DirCreate($sOfxDir)
Local $sOfx1 = $sOfxDir & "\Shine.OFX"
Local $sOfx2 = $sOfxDir & "\Starglow.ofx"
Local $sOfxHex1 = ZeroHex(16) & $sPrefix & "E811223344" & $sPostfix & ZeroHex(16)
Local $sOfxHex2 = ZeroHex(20) & $sPrefix & "E899887766" & $sPostfix & ZeroHex(20)
HexFile($sOfx1, $sOfxHex1)
HexFile($sOfx2, $sOfxHex2)
Local $sOfxOrig1 = _PluginsSHA256($sOfx1)
Local $sOfxOrig2 = _PluginsSHA256($sOfx2)
Local $sOfxPatched1Hex = ZeroHex(16) & $sPrefix & "B800000000" & $sPostfix & ZeroHex(16)
Local $sOfxPatched2Hex = ZeroHex(20) & $sPrefix & "B800000000" & $sPostfix & ZeroHex(20)
Local $sTmpOfx = $sRoot & "\ofx.tmp"
HexFile($sTmpOfx, $sOfxPatched1Hex)
Local $sOfxPatched1 = _PluginsSHA256($sTmpOfx)
HexFile($sTmpOfx, $sOfxPatched2Hex)
Local $sOfxPatched2 = _PluginsSHA256($sTmpOfx)
FileDelete($sTmpOfx)

; 5) AEX tree with good, already patched, unrelated and excluded files.
Local $sTreeRoot = $sRoot & "\adobe\MediaCore\Red Giant Universe"
Local $sTreeRoot2 = $sRoot & "\adobe\Adobe After Effects 2027\Support Files\Plug-ins\Trapcode"
Local $sTreeRoot3 = $sRoot & "\adobe\Adobe After Effects 2026\Support Files\Plug-ins\Trapcode"
DirCreate($sTreeRoot & "\Topaz Labs")
DirCreate($sTreeRoot2)
DirCreate($sTreeRoot3)
Local $sGood = $sTreeRoot & "\Good.aex"
Local $sGoodHex = ZeroHex(16) & $sPrefix & "E811223344" & $sPostfix & ZeroHex(16)
HexFile($sGood, $sGoodHex)
Local $sGoodOrig = _PluginsSHA256($sGood)
Local $sGoodPatchedHex = ZeroHex(16) & $sPrefix & "B800000000" & $sPostfix & ZeroHex(16)
Local $sTmpAex = $sRoot & "\aex.tmp"
HexFile($sTmpAex, $sGoodPatchedHex)
Local $sGoodPatched = _PluginsSHA256($sTmpAex)

Local $sAlready = $sTreeRoot & "\Already.aex"
Local $sAlreadyHex = ZeroHex(24) & $sPrefix & "B800000000" & $sPostfix & ZeroHex(24)
HexFile($sAlready, $sAlreadyHex)
Local $sAlreadyHash = _PluginsSHA256($sAlready)

Local $sParticularHex = ZeroHex(32) & $sPrefix & "E855667788" & $sPostfix & ZeroHex(32)
Local $sParticular = $sTreeRoot2 & "\Particular.aex"
Local $sParticular2 = $sTreeRoot3 & "\Particular.aex"
HexFile($sParticular, $sParticularHex)
HexFile($sParticular2, $sParticularHex)
Local $sParticularOrig = _PluginsSHA256($sParticular)
Local $sParticularPatchedHex = ZeroHex(32) & $sPrefix & "B800000000" & $sPostfix & ZeroHex(32)
HexFile($sTmpAex, $sParticularPatchedHex)
Local $sParticularPatched = _PluginsSHA256($sTmpAex)
FileDelete($sTmpAex)

Local $sTreeUnrelated = $sTreeRoot & "\Unrelated.aex"
HexFile($sTreeUnrelated, ZeroHex(40))
Local $sTreeUnrelatedHash = _PluginsSHA256($sTreeUnrelated)

Local $sTopazFile = $sTreeRoot & "\Topaz Labs\topazfake.aex"
Local $sTopazHex = ZeroHex(16) & $sPrefix & "E811223344" & $sPostfix & ZeroHex(16)
HexFile($sTopazFile, $sTopazHex)
Local $sTopazHash = _PluginsSHA256($sTopazFile)

; 6) Hosts file with an existing unrelated block and the ReadOnly attribute.
Local $sHosts = $sRoot & "\hosts"
WriteTestFile($sHosts, "# existing hosts" & @CRLF & "127.0.0.1 adobe.example" & @CRLF)
FileSetAttrib($sHosts, "+R")

; 7) A file whose hash is not tracked (hash gate refusal).
Local $sBad = $sRoot & "\bad\Maxon.exe"
DirCreate($sRoot & "\bad")
Local $sBadHex = HexSetByte(ZeroHex(48), 8, "6E")
HexFile($sBad, $sBadHex)
Local $sBadHash = _PluginsSHA256($sBad)

; 8) Exact-offset byte_patch operation (Boris FX fixed-build profiles).
Local $sByteDir = $sRoot & "\binary"
DirCreate($sByteDir)
Local $sByteFile = $sByteDir & "\guard.bin"
HexFile($sByteFile, "112233445566" & ZeroHex(10))
Local $sByteOrig = _PluginsSHA256($sByteFile)
Local $sBytePatchedFile = $sByteDir & "\patched.tmp"
HexFile($sBytePatchedFile, "B801000000C3" & ZeroHex(10))
Local $sBytePatched = _PluginsSHA256($sBytePatchedFile)
FileDelete($sBytePatchedFile)

; --- Catalogue -------------------------------------------------------------

Local $sZeroHash = "0000000000000000000000000000000000000000000000000000000000000000"
Local $sOrigAex = $sGoodOrig & "|" & $sParticularOrig & "|" & $sZeroHash
Local $sPatchedAex = $sGoodPatched & "|" & $sParticularPatched
Local $sCatalog = "[Info]" & @CRLF & "Schema=1" & @CRLF & @CRLF
$sCatalog &= "[Host.after-effects]" & @CRLF & "Name=After Effects" & @CRLF & "Order=1" & @CRLF & "Process=GenPNotARealProcess.exe" & @CRLF & @CRLF
$sCatalog &= "[Suite.plugin-test]" & @CRLF & "Name=Plugin Test Suite" & @CRLF & "Vendor=Test" & @CRLF & "Version=1.0.0" & @CRLF & _
		"Order=1" & @CRLF & "Hosts=after-effects" & @CRLF & "File=unit.exe" & @CRLF & _
		"Url=https://example.invalid/unit.exe" & @CRLF & "Sha256=" & $sZeroHash & @CRLF & "Size=1" & @CRLF & _
		"SilentArgs=--mode unattended" & @CRLF & "PatchProfile=test" & @CRLF & @CRLF
$sCatalog &= "[PatchProfile.test]" & @CRLF & "Name=Test patch" & @CRLF & _
		"Steps=strings|service|prefs|ofx|tree|hosts" & @CRLF & @CRLF
$sCatalog &= "[PatchOp.strings]" & @CRLF & "Type=maxonapp_strings" & @CRLF & "Path=" & $sStrings & @CRLF & _
		"OriginalSha256=" & $sStrOrig & @CRLF & "PatchedSha256=" & $sStrPatched & @CRLF & _
		"Offsets=8|17" & @CRLF & "Find=6E" & @CRLF & "Replace=7A" & @CRLF & @CRLF
$sCatalog &= "[PatchOp.service]" & @CRLF & "Type=service_call" & @CRLF & "Path=" & $sSvc & @CRLF & _
		"OriginalSha256=" & $sSvcOrig & @CRLF & "PatchedSha256=" & $sSvcPatched & @CRLF & _
		"PatternPrefix=" & $sPrefix & @CRLF & "PatternPostfix=" & $sPostfix & @CRLF & _
		"CallBytes=B800000000" & @CRLF & "StringFind=616E7469706972616379" & @CRLF & _
		"StringReplace=306E7469706972616379" & @CRLF & @CRLF
$sCatalog &= "[PatchOp.prefs]" & @CRLF & "Type=prefs_tail_uint32" & @CRLF & _
		"Glob=" & $sRoot & "\appdata\Maxon\Maxon Cinema 4D*\licensetype.prf" & @CRLF & _
		"Value=4" & @CRLF & "BackupSuffix=.prepatch.bak" & @CRLF & @CRLF
$sCatalog &= "[PatchOp.ofx]" & @CRLF & "Type=pattern_files" & @CRLF & _
		"Paths=" & $sOfx1 & "|" & $sOfx2 & "|" & $sRoot & "\missing-ofx.ofx" & @CRLF & _
		"OriginalSha256=" & $sOfxOrig1 & "|" & $sOfxOrig2 & "|" & $sZeroHash & @CRLF & _
		"PatchedSha256=" & $sOfxPatched1 & "|" & $sOfxPatched2 & "|" & $sZeroHash & @CRLF & _
		"PatternPrefix=" & $sPrefix & @CRLF & "PatternPostfix=" & $sPostfix & @CRLF & _
		"CallBytes=B800000000" & @CRLF & @CRLF
$sCatalog &= "[PatchOp.tree]" & @CRLF & "Type=pattern_tree" & @CRLF & _
		"Roots=" & $sRoot & "\adobe\MediaCore\Red Giant Universe|" & $sRoot & "\adobe\Adobe After Effects *\Support Files\Plug-ins\Trapcode" & @CRLF & _
		"Ext=.aex" & @CRLF & "Exclude=Topaz|rlm1611" & @CRLF & _
		"OriginalSha256=" & $sOrigAex & @CRLF & "PatchedSha256=" & $sPatchedAex & "|" & $sAlreadyHash & @CRLF & _
		"PatternPrefix=" & $sPrefix & @CRLF & "PatternPostfix=" & $sPostfix & @CRLF & _
		"CallBytes=B800000000" & @CRLF & @CRLF
$sCatalog &= "[PatchOp.hosts]" & @CRLF & "Type=hosts_block" & @CRLF & "HostsPath=" & $sHosts & @CRLF & _
		"Marker=GenP-Auto Maxon telemetry block" & @CRLF & "Domains=et.maxon.net|et-test.maxon.net" & @CRLF & _
		"Address=127.0.0.1" & @CRLF & "FlushDns=0" & @CRLF & @CRLF
$sCatalog &= "[PatchProfile.bad]" & @CRLF & "Name=Bad patch" & @CRLF & "Steps=badstrings" & @CRLF & @CRLF
$sCatalog &= "[PatchOp.badstrings]" & @CRLF & "Type=maxonapp_strings" & @CRLF & "Path=" & $sBad & @CRLF & _
		"OriginalSha256=" & $sZeroHash & @CRLF & "PatchedSha256=" & $sStrPatched & @CRLF & _
		"Offsets=8" & @CRLF & "Find=6E" & @CRLF & "Replace=7A" & @CRLF
$sCatalog &= "[PatchProfile.bytes]" & @CRLF & "Name=Exact byte patch" & @CRLF & "Steps=bytes" & @CRLF & @CRLF
$sCatalog &= "[PatchOp.bytes]" & @CRLF & "Type=byte_patch" & @CRLF & "Path=" & $sByteFile & @CRLF & _
		"OriginalSha256=" & $sByteOrig & @CRLF & "PatchedSha256=" & $sBytePatched & @CRLF & _
		"Offsets=0x0" & @CRLF & "Find=112233445566" & @CRLF & "Replace=B801000000C3" & @CRLF
WriteTestFile($sRoot & "\catalog.ini", $sCatalog)

; --- Catalogue parsing -----------------------------------------------------
Local $aHosts = _PluginsHostIds()
Check("catalogue loads one host", UBound($aHosts) = 1 And $aHosts[0] = "after-effects", UBound($aHosts))
Local $aSuites = _PluginsSuiteIds()
Check("catalogue loads one suite", UBound($aSuites) = 1 And $aSuites[0] = "plugin-test", $aSuites[0])
Check("profile exists", _PluginsProfileExists("test"))
Check("unknown profile rejected", Not _PluginsProfileExists("nope"))
Check("running host process is absent", _PluginsSuiteRunningHostName("plugin-test") = "")

; --- Apply -----------------------------------------------------------------
Local $aResult = _PluginsApplyProfile("test")
Check("apply succeeds", $aResult[0], $aResult[1])
Check("apply reports each changed file", StringInStr($aResult[1], "Patched ") = 1, $aResult[1])

Local $vStrAfter = ReadTestBinary($sStrings)
Check("Maxon string byte 8 patched to 0x7A", BinaryMid($vStrAfter, 9, 1) = Binary("0x7A"))
Check("Maxon string byte 17 patched to 0x7A", BinaryMid($vStrAfter, 18, 1) = Binary("0x7A"))
Check("Maxon string has its patched hash", _PluginsSHA256($sStrings) = $sStrPatched)

Local $vSvcAfter = ReadTestBinary($sSvc)
Check("service call patched to mov eax,0", BinaryMid($vSvcAfter, 31, 5) = Binary("0xB800000000"))
Check("service string patched to 0ntipiracy", StringInStr(String($vSvcAfter), "306E7469706972616379") > 0)
Check("service has its patched hash", _PluginsSHA256($sSvc) = $sSvcPatched)

Local $vPref1 = ReadTestBinary($sPref1)
Local $vPref2 = ReadTestBinary($sPref2)
Local $vPref3 = ReadTestBinary($sPref3)
Check("first C4D prefs ends with type 4", BinaryMid($vPref1, BinaryLen($vPref1) - 3, 4) = Binary("0x04000000"))
Check("second C4D prefs ends with type 4", BinaryMid($vPref2, BinaryLen($vPref2) - 3, 4) = Binary("0x04000000"))
Check("unrelated prefs are untouched", _PluginsSHA256($sPref3) = $sPref3Hash)
Check("prefs backup written beside the file", FileExists($sPref1 & ".prepatch.bak") And FileExists($sPref2 & ".prepatch.bak"))

Check("OFX 1 patched to mov eax,0", _PluginsSHA256($sOfx1) = $sOfxPatched1)
Check("OFX 2 patched to mov eax,0", _PluginsSHA256($sOfx2) = $sOfxPatched2)
Check("AEX good file patched", _PluginsSHA256($sGood) = $sGoodPatched)
Check("AEX Particular patched in both hosts", _PluginsSHA256($sParticular) = $sParticularPatched And _PluginsSHA256($sParticular2) = $sParticularPatched)
Check("already patched AEX stayed patched", _PluginsSHA256($sAlready) = $sAlreadyHash)
Check("unrelated AEX is untouched", _PluginsSHA256($sTreeUnrelated) = $sTreeUnrelatedHash)
Check("Topaz-labelled AEX is never touched", _PluginsSHA256($sTopazFile) = $sTopazHash)

Local $sHostsText = FileRead($sHosts)
Check("hosts block added once", CountText($sHostsText, "# START - GenP-Auto Maxon telemetry block") = 1)
Check("both telemetry hosts are present", StringInStr($sHostsText, "127.0.0.1 et.maxon.net") > 0 And StringInStr($sHostsText, "127.0.0.1 et-test.maxon.net") > 0)
Check("existing hosts content kept", StringInStr($sHostsText, "127.0.0.1 adobe.example") > 0)
Check("hosts ReadOnly attribute restored", StringInStr(FileGetAttrib($sHosts), "R") > 0)

; --- State and backup ------------------------------------------------------
Local $aInfo = _PluginsProfileInfo("test")
Check("patch state is Patched", $aInfo[0] = "Patched", $aInfo[0])
Check("state records every changed file", $aInfo[2] = 9, "total=" & $aInfo[2])
Local $sState = _PluginsStateFile()
Local $iCountRows = Number(IniRead($sState, "Profile.test", "FileCount", "0"))
Check("state rows saved", $iCountRows = 9, "rows=" & $iCountRows)
Local $sFirstBackup = IniRead($sState, "Profile.test", "Backup1", "")
Check("backup exists and holds the original", $sFirstBackup <> "" And FileExists($sFirstBackup) And _PluginsSHA256($sFirstBackup) = $sStrOrig)
Local $aStateText = _PluginsStatusJson()
Check("status JSON has the suite", StringInStr($aStateText, '"id":"plugin-test"') > 0)
Check("status JSON reports installed host order", StringInStr($aStateText, '"id":"after-effects"') > 0)

; --- Fast state change detection through recorded size/mtime ----------------
Local $vStringsPatched = ReadTestBinary($sStrings)
WriteTestBinary($sStrings, $vStringsPatched & Binary("0x58"))
Local $aInfoChanged = _PluginsProfileInfo("test")
Check("a replaced patched file turns the fast state into Modified", $aInfoChanged[0] = "Modified", $aInfoChanged[0])
WriteTestBinary($sStrings, $vStringsPatched)

; --- Idempotence -----------------------------------------------------------
Local $aAgain = _PluginsApplyProfile("test")
Check("second apply is an idempotent success", $aAgain[0] And StringInStr($aAgain[1], "already applied") > 0, $aAgain[1])
Check("second apply changes nothing", StringInStr($aAgain[1], "Patched 0") = 0)
$sHostsText = FileRead($sHosts)
Check("hosts block still written once after second apply", CountText($sHostsText, "# START - GenP-Auto Maxon telemetry block") = 1)

; --- Hash-gate refusal -----------------------------------------------------
Local $aBad = _PluginsApplyProfile("bad")
Check("untracked version is refused", Not $aBad[0] And StringInStr($aBad[1], "untracked") > 0, $aBad[1])
Check("refused file is unchanged", _PluginsSHA256($sBad) = $sBadHash)
Check("refusal names the untracked hash", $aBad[2] = $sBadHash, $aBad[2])

; --- Restore refuses an untracked patched file -----------------------------
Local $vGoodPatched = ReadTestBinary($sGood)
WriteTestBinary($sGood, $vGoodPatched & Binary("0x58"))
Local $aBadRestore = _PluginsRestoreProfile("test")
Check("restore refuses an untracked version", Not $aBadRestore[0] And StringInStr($aBadRestore[1], "untracked") > 0, $aBadRestore[1])
WriteTestBinary($sGood, $vGoodPatched)

; --- Restore ---------------------------------------------------------------
Local $aRestore = _PluginsRestoreProfile("test")
Check("restore succeeds", $aRestore[0], $aRestore[1])
Check("restore reports restored files", StringInStr($aRestore[1], "Restored ") = 1, $aRestore[1])
Check("Maxon string restored to original hash", _PluginsSHA256($sStrings) = $sStrOrig)
Check("service restored to original hash", _PluginsSHA256($sSvc) = $sSvcOrig)
Check("prefs restored to original value", BinaryMid(ReadTestBinary($sPref1), BinaryLen($vPref1) - 3, 4) = Binary("0x06000000"))
Local $sHostsAfter = FileRead($sHosts)
Check("telemetry hosts block removed on restore", StringInStr($sHostsAfter, "GenP-Auto Maxon telemetry block") = 0)
Check("Adobe-style hosts line kept after restore", StringInStr($sHostsAfter, "127.0.0.1 adobe.example") > 0)
Check("hosts ReadOnly attribute still set after restore", StringInStr(FileGetAttrib($sHosts), "R") > 0)
Check("OFX restored to original hash", _PluginsSHA256($sOfx1) = $sOfxOrig1 And _PluginsSHA256($sOfx2) = $sOfxOrig2)
Check("AEX restored to original hash", _PluginsSHA256($sGood) = $sGoodOrig)
Check("AEX Particular restored in both hosts", _PluginsSHA256($sParticular) = $sParticularOrig And _PluginsSHA256($sParticular2) = $sParticularOrig)
Check("Topaz-labelled AEX still untouched after restore", _PluginsSHA256($sTopazFile) = $sTopazHash)
Local $aInfoAfter = _PluginsProfileInfo("test")
Check("patch state is Not patched after restore", $aInfoAfter[0] = "Not patched", $aInfoAfter[0])

; --- No-op restore ---------------------------------------------------------
Local $aNoop = _PluginsRestoreProfile("test")
Check("second restore is a successful no-op", $aNoop[0] And StringInStr($aNoop[1], "Nothing to restore") > 0, $aNoop[1])

; --- Exact-offset byte patch -------------------------------------------------
Local $aByteApply = _PluginsApplyProfile("bytes")
Check("byte_patch apply succeeds", $aByteApply[0], $aByteApply[1])
Check("byte_patch changes only the declared bytes", _PluginsSHA256($sByteFile) = $sBytePatched)
Local $aByteAgain = _PluginsApplyProfile("bytes")
Check("byte_patch second apply is idempotent", $aByteAgain[0] And StringInStr($aByteAgain[1], "already applied") > 0, $aByteAgain[1])
Local $aByteRestore = _PluginsRestoreProfile("bytes")
Check("byte_patch restore succeeds", $aByteRestore[0] And _PluginsSHA256($sByteFile) = $sByteOrig, $aByteRestore[1])

; --- ZIP installer extraction helper ----------------------------------------
Local $sZipSrc = $sRoot & "\zip-src"
DirCreate($sZipSrc)
WriteTestFile($sZipSrc & "\payload.txt", "GenP-Auto zip helper")
Local $sZipFile = $sRoot & "\installer-fixture.zip"
Local $sZipCmd = "Add-Type -AssemblyName System.IO.Compression.FileSystem; [System.IO.Compression.ZipFile]::CreateFromDirectory('" & StringReplace($sZipSrc, "'", "''") & "','" & StringReplace($sZipFile, "'", "''") & "')"
RunWait('powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "' & $sZipCmd & '"', "", @SW_HIDE)
Local $sZipDest = $sRoot & "\zip-out"
Local $bZipExtract = _PluginsExtractZip($sZipFile, $sZipDest)
Check("zip installer helper extracts payload", $bZipExtract And FileExists($sZipDest & "\payload.txt"))

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
ConsoleWrite("FAILURES: " & $iFail & @CRLF)
Exit($iFail = 0 ? 0 : 1)
