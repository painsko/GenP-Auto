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
		"Exe=Topaz Photo AI.exe" & @CRLF & "Folder=Topaz Photo AI" & @CRLF & "Models=Topaz Photo AI" & @CRLF & _
		"[Download.video-ai.1.8.0]" & @CRLF & _
		"Url=https://downloads.example.invalid/TopazVideo-1.8.0.msi" & @CRLF & _
		"Sha256=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef" & @CRLF & _
		"Size=12345" & @CRLF & "File=TopazVideo-1.8.0.msi" & @CRLF)
Local $aProducts = _TopazLoadProducts()
Check("catalogue loads two products", UBound($aProducts) = 2, String(UBound($aProducts)))
Check("product id parsed", $aProducts[0][0] = "video-ai", $aProducts[0][0])
Check("product alias list parsed", StringInStr($aProducts[0][2], "Topaz Video") > 0, $aProducts[0][2])
Local $aDownloads = _TopazLoadDownloads()
Check("catalogue loads a download entry", UBound($aDownloads) = 1, String(UBound($aDownloads)))
Check("download fields parsed", $aDownloads[0][0] = "video-ai" And $aDownloads[0][1] = "1.8.0" _
		And $aDownloads[0][2] = "https://downloads.example.invalid/TopazVideo-1.8.0.msi" _
		And $aDownloads[0][4] = 12345 And $aDownloads[0][5] = "TopazVideo-1.8.0.msi", $aDownloads[0][5])
Check("download lookup matches", _TopazFindDownloadIndex($aDownloads, "video-ai", "1.8.0") = 0)
Check("download lookup ignores other versions", _TopazFindDownloadIndex($aDownloads, "video-ai", "1.9.0") = -1)

; --- Fake install tree -----------------------------------------------------
Local $sInstall = $sRoot & "\fake-install\Topaz Video AI"
Local $sData = $sRoot & "\fake-programdata\Topaz Video AI"
Local $sModels = $sData & "\models"
DirCreate($sInstall)
DirCreate($sModels)
WriteTestFile($sInstall & "\Topaz Video AI.exe", "original-exe")
WriteTestFile($sInstall & "\lib.dll", "original-library")
WriteTestFile($sModels & "\auth.tpz", "original-auth")
Local $sBinPath = $sInstall & "\binary.bin"
Local $sBinHex = "000102030405060708090A0B0C0D0E0F101112131415161718191A1B1C1D1E1F"
WriteTestBinary($sBinPath, Binary("0x" & $sBinHex))
Local $sBinHash = _TopazSHA256($sBinPath)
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
		"[Action3]" & @CRLF & "Type=copy" & @CRLF & "From=payload\new.txt" & @CRLF & "To={INSTALL}\new-sub\new.txt" & @CRLF & _
		"[Action4]" & @CRLF & "Type=bytes" & @CRLF & "To={INSTALL}\binary.bin" & @CRLF & _
		"ExpectSha256=" & $sBinHash & @CRLF & "Mode=offset" & @CRLF & "Offset=0x10" & @CRLF & _
		"Find=101112" & @CRLF & "Replace=AABBCC" & @CRLF & _
		"[Action5]" & @CRLF & "Type=bytes" & @CRLF & "To={INSTALL}\missing-optional.bin" & @CRLF & _
		"Optional=1" & @CRLF & "ExpectSha256=00" & @CRLF & "Mode=offset" & @CRLF & "Offset=0" & @CRLF & _
		"Find=00" & @CRLF & "Replace=00" & @CRLF)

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
Local $bBinAfter = ReadTestBinary($sBinPath)
Check("bytes patch applied at offset", BinaryMid($bBinAfter, 17, 3) = Binary("0xAABBCC"))
Check("bytes patch keeps the prefix", BinaryMid($bBinAfter, 1, 4) = Binary("0x00010203"))
Check("bytes patch keeps the suffix", BinaryMid($bBinAfter, 31, 2) = Binary("0x1E1F"))
Local $sState = _TopazStateFile()
Check("state has ActionCount 4", IniRead($sState, "TopazPatch.video-ai", "ActionCount", "") = "4")
Local $sBackup1 = IniRead($sState, "TopazPatch.video-ai", "Backup1", "")
Check("backup exists", $sBackup1 <> "" And FileExists($sBackup1), $sBackup1)
Check("backup keeps the original", FileRead($sBackup1) = "original-auth")
Check("backup of original hash is stored", IniRead($sState, "TopazPatch.video-ai", "OriginalHash1", "") <> "")

Local $aInfo = _TopazPatchInfo("video-ai")
Check("patch state is Patched", $aInfo[0] = "Patched", $aInfo[0])
Check("all four files verify", $aInfo[1] = 4 And $aInfo[2] = 4, $aInfo[1] & "/" & $aInfo[2])

Local $aAgain = _TopazApplyPack($aProduct, $aInst, $aPack)
Check("second apply is an idempotent success", $aAgain[0] And StringInStr($aAgain[1], "already applied") > 0, $aAgain[1])

; --- Modified file is detected ---------------------------------------------
WriteTestFile($sInstall & "\lib.dll", "changed-later")
Local $aModified = _TopazPatchInfo("video-ai")
Check("modified patched file reports Modified", $aModified[0] = "Modified", $aModified[0])
Check("verified count drops to 3", $aModified[1] = 3, String($aModified[1]))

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
Check("binary file restored", ReadTestBinary($sBinPath) = Binary("0x" & $sBinHex))
Local $aAfter = _TopazPatchInfo("video-ai")
Check("state back to Not patched", $aAfter[0] = "Not patched", $aAfter[0])
Check("state section removed", IniRead($sState, "TopazPatch.video-ai", "ActionCount", "") = "")

; --- Bytes action rejection paths ------------------------------------------
WriteTestFile($sBadPack & "\pack.ini", _
		"[Pack]" & @CRLF & "Version=7.1.5" & @CRLF & "[Action1]" & @CRLF & _
		"Type=bytes" & @CRLF & "To={INSTALL}\binary.bin" & @CRLF & "ExpectSha256=0000000000000000000000000000000000000000000000000000000000000000" & @CRLF & _
		"Mode=offset" & @CRLF & "Offset=0x10" & @CRLF & "Find=101112" & @CRLF & "Replace=AABBCC" & @CRLF)
Local $aBadHash = _TopazApplyPack($aProduct, $aInst, $aBad)
Check("bytes hash mismatch fails", Not $aBadHash[0], $aBadHash[1])
Check("bytes hash mismatch leaves the file", _TopazSHA256($sBinPath) = $sBinHash)
WriteTestFile($sBadPack & "\pack.ini", _
		"[Pack]" & @CRLF & "Version=7.1.5" & @CRLF & "[Action1]" & @CRLF & _
		"Type=bytes" & @CRLF & "To={INSTALL}\binary.bin" & @CRLF & "ExpectSha256=" & $sBinHash & @CRLF & _
		"Mode=offset" & @CRLF & "Offset=0x10" & @CRLF & "Find=000000" & @CRLF & "Replace=AABBCC" & @CRLF)
Local $aBadFind = _TopazApplyPack($aProduct, $aInst, $aBad)
Check("bytes find mismatch fails", Not $aBadFind[0] And StringInStr($aBadFind[1], "Unexpected bytes") > 0, $aBadFind[1])
Check("bytes find mismatch leaves the file", _TopazSHA256($sBinPath) = $sBinHash)
WriteTestFile($sBadPack & "\pack.ini", _
		"[Pack]" & @CRLF & "Version=7.1.5" & @CRLF & "[Action1]" & @CRLF & _
		"Type=bytes" & @CRLF & "To={INSTALL}\binary.bin" & @CRLF & "ExpectSha256=" & $sBinHash & @CRLF & _
		"Mode=offset" & @CRLF & "Offset=0x10" & @CRLF & "Find=101112" & @CRLF & "Replace=AABB" & @CRLF)
Local $aBadLen = _TopazApplyPack($aProduct, $aInst, $aBad)
Check("bytes length mismatch fails", Not $aBadLen[0] And StringInStr($aBadLen[1], "same number of bytes") > 0, $aBadLen[1])
Check("bytes length mismatch leaves the file", _TopazSHA256($sBinPath) = $sBinHash)

; --- JSON / status ---------------------------------------------------------
Local $sJson = _TopazStatusJson()
Check("status JSON mentions video-ai", StringInStr($sJson, '"id":"video-ai"') > 0)
Check("status JSON has catalog_found", StringInStr($sJson, '"catalog_found":true') > 0)
Check("status JSON lists two products", StringInStr($sJson, '"id":"photo-ai"') > 0)
Check("status JSON includes the download entry", StringInStr($sJson, '"downloads":[{"version":"1.8.0"') > 0)
Check("JSON escaping keeps quotes valid", _TopazJsonEscape('a"b\c') = 'a\"b\\c', _TopazJsonEscape('a"b\c'))
Check("target token expansion", _TopazExpandTarget("{INSTALL}\x", $aInst, $aProduct) = $sInstall & "\x")
_TopazWriteProgress($sRoot & "\progress.json", "DOWNLOAD", "Downloading...", "50%")
Local $sProgress = FileRead($sRoot & "\progress.json")
Check("progress JSON is a non-final status", StringInStr($sProgress, '"done":false') > 0 _
		And StringInStr($sProgress, '"phase":"DOWNLOAD"') > 0 And StringInStr($sProgress, '"detail":"50%"') > 0, $sProgress)

; --- Model catalogue and detection -----------------------------------------
Local $sModelsIni = $sRoot & "\models.ini"
WriteTestFile($sModelsIni, _
		"[Model.unit]" & @CRLF & "Product=video-ai" & @CRLF & "Name=Unit model" & @CRLF & _
		"Folder=unit" & @CRLF & "EtagKey=unitETag" & @CRLF & "FileName=unit.zip" & @CRLF & _
		"Url=https://video-models.example.invalid/unit/unit.zip" & @CRLF & "Size=4321" & @CRLF & _
		'ETag=%22etag-unit%22' & @CRLF & "Enables=Unit one|Unit two" & @CRLF & _
		"Detect=models/unit/blob.a|models/unit/blob.b" & @CRLF & @CRLF & _
		"[Model.badurl]" & @CRLF & "Product=video-ai" & @CRLF & "Name=Bad model" & @CRLF & _
		"Folder=bad" & @CRLF & "EtagKey=badETag" & @CRLF & "FileName=bad.zip" & @CRLF & _
		"Url=http://video-models.example.invalid/bad.zip" & @CRLF & "Size=1" & @CRLF & _
		'ETag="bad"' & @CRLF & "Enables=Bad" & @CRLF & "Detect=models/bad/blob.a" & @CRLF)
Local $aModels = _TopazLoadModels()
Check("models catalogue skips invalid rows", UBound($aModels) = 1, String(UBound($aModels)))
Check("model fields parsed", UBound($aModels) = 1 And $aModels[0][$TOPAZ_MODEL_ID] = "unit" _
		And $aModels[0][$TOPAZ_MODEL_PRODUCT] = "video-ai" And $aModels[0][$TOPAZ_MODEL_NAME] = "Unit model" _
		And $aModels[0][$TOPAZ_MODEL_FOLDER] = "unit" And $aModels[0][$TOPAZ_MODEL_ETAGKEY] = "unitETag" _
		And $aModels[0][$TOPAZ_MODEL_FILE] = "unit.zip" And $aModels[0][$TOPAZ_MODEL_SIZE] = 4321 _
		And $aModels[0][$TOPAZ_MODEL_ETAG] = '"etag-unit"', $aModels[0][$TOPAZ_MODEL_ETAG])
Check("model lookup respects product", UBound($aModels) = 1 _
		And _TopazFindModelIndex($aModels, "unit", "video-ai") = 0 _
		And _TopazFindModelIndex($aModels, "unit", "photo-ai") = -1)
Check("model enables become a JSON array", UBound($aModels) = 1 _
		And _TopazJsonStringArray($aModels[0][$TOPAZ_MODEL_ENABLES]) = '["Unit one","Unit two"]', _
		UBound($aModels) = 1 ? _TopazJsonStringArray($aModels[0][$TOPAZ_MODEL_ENABLES]) : "")

Local $sModelBase = $sRoot & "\model-base"
DirCreate($sModelBase & "\models\unit")
WriteTestFile($sModelBase & "\models\unit\blob.a", "a")
EnvSet("GENP_TOPAZ_MODEL_DIR", $sModelBase)
Local $aModelRow = _TopazModelRow($aModels, 0)
Local $aModelState = _TopazModelFilesState($aModelRow, $aInst)
Check("partial model files are detected", Not $aModelState[0] And $aModelState[1] = 1 And $aModelState[2] = 2, _
		$aModelState[1] & "/" & $aModelState[2])
WriteTestFile($sModelBase & "\models\unit\blob.b", "b")
$aModelState = _TopazModelFilesState($aModelRow, $aInst)
Check("complete model files are detected", $aModelState[0] And $aModelState[1] = 2 And $aModelState[2] = 2, _
		$aModelState[1] & "/" & $aModelState[2])
Local $sModelJson = _TopazModelJson($aModelRow, $aInst, True)
Check("model JSON marks the installed model", StringInStr($sModelJson, '"installed":true') > 0 _
		And StringInStr($sModelJson, '"app_ready":true') > 0 _
		And StringInStr($sModelJson, '"enables":["Unit one","Unit two"]') > 0, $sModelJson)
Local $sModelsJson = _TopazModelsJson("video-ai", $aInst, True)
Check("models JSON lists the product model", StringInStr($sModelsJson, '"id":"unit"') > 0 _
		And StringInStr($sModelsJson, '"name":"Unit model"') > 0, $sModelsJson)
Check("models JSON filters by product", _TopazModelsJson("photo-ai", $aInst, True) = "[]")
EnvSet("GENP_TOPAZ_MODEL_DIR", "")

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
EnvSet("GENP_TOPAZ_DIR", "")
DirRemove($sRoot, 1)
Exit($iFail)
