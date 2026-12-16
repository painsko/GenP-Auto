; Regression harness for the Topaz custom patch packs (includes the real engine module).
; Run with the AutoIt interpreter, as analysis/test_topaz_patch.py does.
#include <Array.au3>
#include <Crypt.au3>
#include <File.au3>
#include <FileConstants.au3>

#include "..\work\GenP-v4.2.2-UI\includes\topaz.au3"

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

Local $sRoot = @ScriptDir & "\..\work\ci-automation\tmp\topaz-test"
If FileExists($sRoot) Then DirRemove($sRoot, 1)
DirCreate($sRoot)
EnvSet("GENP_TOPAZ_DIR", $sRoot)
$g_sTopazLogFile = $sRoot & "\test.log"
_TopazLog("harness start")
If $sReport <> "" Then
	Local $hReport = FileOpen($sReport, 2)
	If $hReport <> -1 Then FileClose($hReport)
EndIf

; --- Catalogue -------------------------------------------------------------
Local $sCatalog = $sRoot & "\catalog.ini"
WriteTestFile($sCatalog, _
		"[Info]" & @CRLF & "Schema=1" & @CRLF & _
		"[Product.video-ai]" & @CRLF & "Name=Topaz Video AI" & @CRLF & _
		"Aliases=Topaz Video AI|Topaz Video" & @CRLF & "Exe=Topaz Video AI.exe|Topaz Video.exe" & @CRLF & _
		"Folder=Topaz Video AI|Topaz Video" & @CRLF & "Models=Topaz Video AI|Topaz Video" & @CRLF & _
		"[Product.photo-ai]" & @CRLF & "Name=Topaz Photo AI" & @CRLF & _
		"Exe=Topaz Photo AI.exe" & @CRLF & "Folder=Topaz Photo AI" & @CRLF & "Models=Topaz Photo AI" & @CRLF)
Local $aProducts = _TopazLoadProducts()
Check("catalogue loads two products", UBound($aProducts) = 2, String(UBound($aProducts)))
Check("product id parsed", $aProducts[0][0] = "video-ai", $aProducts[0][0])
Check("product alias list parsed", StringInStr($aProducts[0][2], "Topaz Video") > 0, $aProducts[0][2])

; --- Fake install tree -----------------------------------------------------
Local $sInstall = $sRoot & "\fake-install\Topaz Video AI"
Local $sData = $sRoot & "\fake-programdata\Topaz Video AI"
Local $sModels = $sData & "\models"
DirCreate($sInstall)
DirCreate($sModels)
WriteTestFile($sInstall & "\Topaz Video AI.exe", "original-exe")
WriteTestFile($sInstall & "\lib.dll", "original-library")
WriteTestFile($sModels & "\auth.tpz", "original-auth")
Local $aInst[7] = [True, "7.1.5", "7.1.5.0", $sInstall, $sInstall & "\Topaz Video AI.exe", $sModels, $sData]

; --- Patch pack ------------------------------------------------------------
Local $sPack = $sRoot & "\patches\video-ai\7.1.5"
DirCreate($sPack & "\payload")
WriteTestFile($sPack & "\payload\auth.tpz", "patched-auth")
WriteTestFile($sPack & "\payload\lib.dll", "patched-library")
WriteTestFile($sPack & "\payload\new.txt", "patched-new-file")
WriteTestFile($sPack & "\pack.ini", _
		"[Pack]" & @CRLF & "Version=7.1.5" & @CRLF & "Name=Topaz Video AI test patch" & @CRLF & _
		"[Action1]" & @CRLF & "Type=copy" & @CRLF & "From=payload\auth.tpz" & @CRLF & "To={MODELS}\auth.tpz" & @CRLF & _
		"[Action2]" & @CRLF & "Type=copy" & @CRLF & "From=payload\lib.dll" & @CRLF & "To={INSTALL}\lib.dll" & @CRLF & _
		"[Action3]" & @CRLF & "Type=copy" & @CRLF & "From=payload\new.txt" & @CRLF & "To={INSTALL}\new-sub\new.txt" & @CRLF)

Local $aPack = _TopazFindPack("video-ai", "7.1.5", "7.1.5.0")
Check("pack found for exact version", $aPack[0] And $aPack[1] = $sPack, $aPack[1])
Local $aPackFileVer = _TopazFindPack("video-ai", "", "7.1.5.0")
Check("pack matches file version", $aPackFileVer[0], $aPackFileVer[1])
Local $aPackMiss = _TopazFindPack("video-ai", "7.1.6", "7.1.6.0")
Check("pack does not match another version", Not $aPackMiss[0])
Check("pack version Any matches", _TopazPackVersionMatch("Any", "9.9.9", "9.9.9.0"))
Check("pack version list matches", _TopazPackVersionMatch("7.1.4|7.1.5", "7.1.5", "7.1.5.0"))
Check("version trailing zeros are ignored", _TopazVersionEqual("7.1.5", "7.1.5.0"))

; --- Apply -----------------------------------------------------------------
Local $aProduct = _TopazProductRow($aProducts, 0)
Local $aResult = _TopazApplyPack($aProduct, $aInst, $aPack)
Check("apply reports success", $aResult[0], $aResult[1])
Check("auth.tpz replaced", FileRead($sModels & "\auth.tpz") = "patched-auth")
Check("lib.dll replaced", FileRead($sInstall & "\lib.dll") = "patched-library")
Check("new file created in a new folder", FileRead($sInstall & "\new-sub\new.txt") = "patched-new-file")
Local $sState = _TopazStateFile()
Check("state has ActionCount 3", IniRead($sState, "TopazPatch.video-ai", "ActionCount", "") = "3")
Local $sBackup1 = IniRead($sState, "TopazPatch.video-ai", "Backup1", "")
Check("backup exists", $sBackup1 <> "" And FileExists($sBackup1), $sBackup1)
Check("backup keeps the original", FileRead($sBackup1) = "original-auth")
Check("backup of original hash is stored", IniRead($sState, "TopazPatch.video-ai", "OriginalHash1", "") <> "")

Local $aInfo = _TopazPatchInfo("video-ai")
Check("patch state is Patched", $aInfo[0] = "Patched", $aInfo[0])
Check("all three files verify", $aInfo[1] = 3 And $aInfo[2] = 3, $aInfo[1] & "/" & $aInfo[2])

Local $aAgain = _TopazApplyPack($aProduct, $aInst, $aPack)
Check("second apply is an idempotent success", $aAgain[0] And StringInStr($aAgain[1], "already applied") > 0, $aAgain[1])

; --- Modified file is detected ---------------------------------------------
WriteTestFile($sInstall & "\lib.dll", "changed-later")
Local $aModified = _TopazPatchInfo("video-ai")
Check("modified patched file reports Modified", $aModified[0] = "Modified", $aModified[0])
Check("verified count drops to 2", $aModified[1] = 2, String($aModified[1]))

; --- Failed pack leaves files intact ---------------------------------------
Local $sBadPack = $sRoot & "\patches\video-ai\bad"
DirCreate($sBadPack)
WriteTestFile($sBadPack & "\pack.ini", _
		"[Pack]" & @CRLF & "Version=7.1.5" & @CRLF & "[Action1]" & @CRLF & _
		"Type=copy" & @CRLF & "From=payload\missing.bin" & @CRLF & "To={INSTALL}\lib.dll" & @CRLF)
Local $aBad[5] = [True, $sBadPack, "bad pack", "7.1.5", ""]
Local $aBadResult = _TopazApplyPack($aProduct, $aInst, $aBad)
Check("missing payload fails", Not $aBadResult[0], $aBadResult[1])
Check("failed pack does not touch the target", FileRead($sInstall & "\lib.dll") = "changed-later", FileRead($sInstall & "\lib.dll"))

DirCreate($sBadPack & "\payload")
WriteTestFile($sBadPack & "\payload\missing.bin", "x")
WriteTestFile($sBadPack & "\pack.ini", _
		"[Pack]" & @CRLF & "Version=7.1.5" & @CRLF & "[Action1]" & @CRLF & _
		"Type=copy" & @CRLF & "From=..\outside.bin" & @CRLF & "To={INSTALL}\lib.dll" & @CRLF)
Local $aTraversal = _TopazApplyPack($aProduct, $aInst, $aBad)
Check("source traversal is rejected", Not $aTraversal[0], $aTraversal[1])
Check("rejected pack does not touch the target", FileRead($sInstall & "\lib.dll") = "changed-later", FileRead($sInstall & "\lib.dll"))

; --- Restore ---------------------------------------------------------------
Local $aRestore = _TopazRestore($aProduct)
Check("restore reports success", $aRestore[0], $aRestore[1])
Check("auth.tpz restored", FileRead($sModels & "\auth.tpz") = "original-auth")
Check("lib.dll restored", FileRead($sInstall & "\lib.dll") = "original-library")
Check("created file removed", Not FileExists($sInstall & "\new-sub\new.txt"))
Local $aAfter = _TopazPatchInfo("video-ai")
Check("state back to Not patched", $aAfter[0] = "Not patched", $aAfter[0])
Check("state section removed", IniRead($sState, "TopazPatch.video-ai", "ActionCount", "") = "")

; --- JSON / status ---------------------------------------------------------
Local $sJson = _TopazStatusJson()
Check("status JSON mentions video-ai", StringInStr($sJson, '"id":"video-ai"') > 0)
Check("status JSON has catalog_found", StringInStr($sJson, '"catalog_found":true') > 0)
Check("status JSON lists two products", StringInStr($sJson, '"id":"photo-ai"') > 0)
Check("JSON escaping keeps quotes valid", _TopazJsonEscape('a"b\c') = 'a\"b\\c', _TopazJsonEscape('a"b\c'))
Check("target token expansion", _TopazExpandTarget("{INSTALL}\x", $aInst, $aProduct) = $sInstall & "\x")

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
EnvSet("GENP_TOPAZ_DIR", "")
DirRemove($sRoot, 1)
Exit($iFail)
