; Regression harness for the Topaz custom patch packs (includes the real engine module).
; Run with the AutoIt interpreter, as analysis/test_topaz_patch.py does.
; The full engine's production include order and early CLI dispatch are covered
; separately by the "Topaz CLI status" check in analysis/run_fast_checks.ps1.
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
Local $aDownloadRow = _TopazDownloadRow($aDownloads, 0)
Check("download row copy is one-dimensional", UBound($aDownloadRow) = 6 _
		And $aDownloadRow[0] = "video-ai" And $aDownloadRow[1] = "1.8.0" _
		And $aDownloadRow[2] = "https://downloads.example.invalid/TopazVideo-1.8.0.msi" _
		And $aDownloadRow[4] = 12345 And $aDownloadRow[5] = "TopazVideo-1.8.0.msi")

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

; --- A newer pack manifest upgrades an already patched install --------------
IniDelete($sState, "TopazPatch.video-ai", "PackHash")
Local $aUpgrade = _TopazApplyPack($aProduct, $aInst, $aPack)
Check("pre-PackHash state is restored and re-applied", $aUpgrade[0] And StringInStr($aUpgrade[1], "Applied the custom patch") > 0, $aUpgrade[1])
Check("migration records the pack hash", IniRead($sState, "TopazPatch.video-ai", "PackHash", "") <> "")
Check("migration leaves the bytes patch applied", BinaryMid(ReadTestBinary($sBinPath), 17, 3) = Binary("0xAABBCC"))
WriteTestFile($sPack & "\pack.ini", FileRead($sPack & "\pack.ini") & @CRLF & "; updated pack" & @CRLF)
Local $aPackChanged = _TopazApplyPack($aProduct, $aInst, $aPack)
Check("changed pack manifest is restored and re-applied", $aPackChanged[0] And StringInStr($aPackChanged[1], "Applied the custom patch") > 0, $aPackChanged[1])
Check("changed pack leaves all four files verified", _TopazPatchInfo("video-ai")[1] = 4)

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

; --- Model download flow (local HTTP fixture from test_topaz_patch.py) -----
Local $sDlUrl = StringStripWS(EnvGet("GENP_TOPAZ_TEST_URL"), 3)
Local $sDlResumeUrl = StringStripWS(EnvGet("GENP_TOPAZ_TEST_RESUME_URL"), 3)
Local $sDlFixture = StringStripWS(EnvGet("GENP_TOPAZ_TEST_FIXTURE"), 3)
Local $iDlSize = Number(EnvGet("GENP_TOPAZ_TEST_SIZE"))
Local $sDlEtag = EnvGet("GENP_TOPAZ_TEST_ETAG")
Local $bDlReady = $sDlUrl <> "" And $sDlResumeUrl <> "" And $sDlFixture <> "" _
		And $iDlSize > 0 And $sDlEtag <> "" And FileExists($sDlFixture)
Check("download test fixture configured", $bDlReady, $sDlUrl)
If $bDlReady Then
	Local $sDlRoot = $sRoot & "\download-test"
	DirCreate($sDlRoot)
	Local $aDlProduct[6]
	For $iDl = 0 To 5
		$aDlProduct[$iDl] = $aProduct[$iDl]
	Next
	$aDlProduct[3] = "GenP-Test-Ghost.exe"
	Local $aDlInst[7]
	For $iDl = 0 To 6
		$aDlInst[$iDl] = $aInst[$iDl]
	Next
	Local $aDlModel[11]
	$aDlModel[$TOPAZ_MODEL_ID] = "dlunit"
	$aDlModel[$TOPAZ_MODEL_PRODUCT] = $aDlProduct[0]
	$aDlModel[$TOPAZ_MODEL_NAME] = "Download Unit"
	$aDlModel[$TOPAZ_MODEL_FOLDER] = "unit"
	$aDlModel[$TOPAZ_MODEL_ETAGKEY] = "unitETag"
	$aDlModel[$TOPAZ_MODEL_FILE] = "unit.zip"
	$aDlModel[$TOPAZ_MODEL_URL] = $sDlUrl
	$aDlModel[$TOPAZ_MODEL_SIZE] = $iDlSize
	$aDlModel[$TOPAZ_MODEL_ETAG] = $sDlEtag
	$aDlModel[$TOPAZ_MODEL_DETECT] = "models/unit/blob.a|models/unit/blob.b"
	$aDlModel[$TOPAZ_MODEL_ENABLES] = "Unit"

	; A remote ETag/size mismatch must stop before downloading anything.
	Local $sDlBadBase = $sDlRoot & "\bad-etag"
	DirCreate($sDlBadBase)
	EnvSet("GENP_TOPAZ_MODEL_DIR", $sDlBadBase)
	$g_sTopazModelSettingsTestFile = $sDlRoot & "\settings-bad-etag.txt"
	FileDelete($g_sTopazModelSettingsTestFile)
	Local $aDlBadModel[11]
	For $iDl = 0 To 10
		$aDlBadModel[$iDl] = $aDlModel[$iDl]
	Next
	$aDlBadModel[$TOPAZ_MODEL_ETAG] = '"wrong-etag"'
	Local $aDlBad = _TopazModelDownload($aDlProduct, $aDlInst, $aDlBadModel, $sDlRoot & "\bad-etag-status.json")
	Check("model download rejects a mismatched ETag", Not $aDlBad[0] _
			And StringInStr($aDlBad[1], "no longer matches") > 0, $aDlBad[1])
	Check("mismatched ETag writes no model files", Not FileExists($sDlBadBase & "\models\unit\blob.a"))
	Check("mismatched ETag writes no settings", Not FileExists($g_sTopazModelSettingsTestFile))

	Local $sDlBadSizeBase = $sDlRoot & "\bad-size"
	DirCreate($sDlBadSizeBase)
	EnvSet("GENP_TOPAZ_MODEL_DIR", $sDlBadSizeBase)
	$g_sTopazModelSettingsTestFile = $sDlRoot & "\settings-bad-size.txt"
	FileDelete($g_sTopazModelSettingsTestFile)
	Local $aDlBadSizeModel[11]
	For $iDl = 0 To 10
		$aDlBadSizeModel[$iDl] = $aDlModel[$iDl]
	Next
	$aDlBadSizeModel[$TOPAZ_MODEL_SIZE] = $iDlSize + 1
	Local $aDlBadSize = _TopazModelDownload($aDlProduct, $aDlInst, $aDlBadSizeModel, $sDlRoot & "\bad-size-status.json")
	Check("model download rejects a mismatched size", Not $aDlBadSize[0] _
			And StringInStr($aDlBadSize[1], "no longer matches") > 0, $aDlBadSize[1])
	Check("mismatched size writes no model files", Not FileExists($sDlBadSizeBase & "\models\unit\blob.a"))

	; A fresh download must extract the package and register it.
	Local $sDlBase = $sDlRoot & "\fresh"
	DirCreate($sDlBase)
	EnvSet("GENP_TOPAZ_MODEL_DIR", $sDlBase)
	$g_sTopazModelSettingsTestFile = $sDlRoot & "\settings-fresh.txt"
	FileDelete($g_sTopazModelSettingsTestFile)
	Local $aDlResult = _TopazModelDownload($aDlProduct, $aDlInst, $aDlModel, $sDlRoot & "\fresh-status.json")
	Check("model download installs the package", $aDlResult[0], $aDlResult[1])
	Check("model download extracted both files", _
			FileExists($sDlBase & "\models\unit\blob.a") And FileExists($sDlBase & "\models\unit\blob.b"))
	Check("model download extracted the right contents", _
			FileRead($sDlBase & "\models\unit\blob.a") = "alpha" _
			And FileRead($sDlBase & "\models\unit\blob.b") = "beta")
	Local $sDlSettings = FileRead($g_sTopazModelSettingsTestFile)
	Check("model download registers the ETag", _
			StringInStr($sDlSettings, $aDlModel[$TOPAZ_MODEL_ETAGKEY] & "=" & $sDlEtag) > 0, $sDlSettings)
	Check("model download sets the manual-download flag", _
			StringInStr($sDlSettings, "starlightMiniManuallyDownloaded=true") > 0, $sDlSettings)
	Check("model download removes the cache folder", Not FileExists($sDlBase & "\.genp-model-cache"))
	Local $aDlState = _TopazModelFilesState($aDlModel, $aDlInst)
	Check("model download reports both detection files", _
			$aDlState[0] And $aDlState[1] = 2 And $aDlState[2] = 2, $aDlState[1] & "/" & $aDlState[2])

	; The early "already installed" path must refresh settings without network.
	FileDelete($g_sTopazModelSettingsTestFile)
	Local $aDlOfflineModel[11]
	For $iDl = 0 To 10
		$aDlOfflineModel[$iDl] = $aDlModel[$iDl]
	Next
	$aDlOfflineModel[$TOPAZ_MODEL_URL] = "http://127.0.0.1:1/unreachable.zip"
	Local $aDlRefresh = _TopazModelDownload($aDlProduct, $aDlInst, $aDlOfflineModel, $sDlRoot & "\refresh-status.json")
	Check("installed model refreshes registration without network", $aDlRefresh[0], $aDlRefresh[1])
	Check("installed model refresh writes settings", FileExists($g_sTopazModelSettingsTestFile))

	; A pre-existing partial file must resume from the local HTTP Range server.
	Local $sDlResumeBase = $sDlRoot & "\resume"
	DirCreate($sDlResumeBase)
	EnvSet("GENP_TOPAZ_MODEL_DIR", $sDlResumeBase)
	$g_sTopazModelSettingsTestFile = $sDlRoot & "\settings-resume.txt"
	FileDelete($g_sTopazModelSettingsTestFile)
	Local $sDlCacheKey = $aDlModel[$TOPAZ_MODEL_ID] & "-" & _
			StringLeft(_TopazHashData("etag:" & $sDlEtag), 12)
	Local $sDlPart = $sDlResumeBase & "\.genp-model-cache\" & $sDlCacheKey & "\" & _
			$aDlModel[$TOPAZ_MODEL_FILE] & ".part"
	DirCreate($sDlResumeBase & "\.genp-model-cache\" & $sDlCacheKey)
	WriteTestBinary($sDlPart, BinaryMid(ReadTestBinary($sDlFixture), 1, 64))
	Check("resume fixture starts as a partial package", _
			FileExists($sDlPart) And FileGetSize($sDlPart) = 64, String(FileGetSize($sDlPart)))
	Local $aDlResumeModel[11]
	For $iDl = 0 To 10
		$aDlResumeModel[$iDl] = $aDlModel[$iDl]
	Next
	$aDlResumeModel[$TOPAZ_MODEL_URL] = $sDlResumeUrl
	Local $aDlResume = _TopazModelDownload($aDlProduct, $aDlInst, $aDlResumeModel, $sDlRoot & "\resume-status.json")
	Check("model download resumes a partial package", $aDlResume[0], $aDlResume[1])
	Check("resumed model download extracts both files", _
			FileExists($sDlResumeBase & "\models\unit\blob.a") _
			And FileExists($sDlResumeBase & "\models\unit\blob.b"))
	Check("resumed model download removes the cache folder", _
			Not FileExists($sDlResumeBase & "\.genp-model-cache"))
EndIf
$g_sTopazModelSettingsTestFile = ""
EnvSet("GENP_TOPAZ_MODEL_DIR", "")

; --- Shipped catalogue and the Topaz Photo 1.8.2 pack ----------------------
$g_sTopazRootCache = ""
EnvSet("GENP_TOPAZ_DIR", @ScriptDir & "\..\Topaz")
Local $aShippedProducts = _TopazLoadProducts()
Check("shipped catalogue lists two products", UBound($aShippedProducts) = 2, String(UBound($aShippedProducts)))
Local $iShippedPhoto = _TopazFindProductIndex($aShippedProducts, "photo-ai")
Check("shipped catalogue has photo-ai", $iShippedPhoto >= 0, String($iShippedPhoto))
If $iShippedPhoto >= 0 Then
	Local $aShippedPhoto = _TopazProductRow($aShippedProducts, $iShippedPhoto)
	Check("shipped photo-ai aliases the current and old names", _
			StringInStr($aShippedPhoto[2], "Topaz Photo AI") > 0 And StringInStr($aShippedPhoto[2], "Topaz Photo") > 0, $aShippedPhoto[2])
	Check("shipped photo-ai finds Topaz Photo.exe", StringInStr($aShippedPhoto[3], "Topaz Photo.exe") > 0, $aShippedPhoto[3])
EndIf
Local $aShippedDownloads = _TopazLoadDownloads()
Check("shipped catalogue has two installer rows", UBound($aShippedDownloads) = 2, String(UBound($aShippedDownloads)))
Local $iShippedPhotoDownload = _TopazFindDownloadIndex($aShippedDownloads, "photo-ai", "1.8.2")
Check("shipped catalogue has the photo-ai 1.8.2 installer", $iShippedPhotoDownload >= 0, String($iShippedPhotoDownload))
If $iShippedPhotoDownload >= 0 Then
	Local $aShippedPhotoDownload = _TopazDownloadRow($aShippedDownloads, $iShippedPhotoDownload)
	Check("shipped photo-ai installer is the official 1.8.2 MSI", _
			$aShippedPhotoDownload[2] = "https://downloads.topazlabs.com/deploy/TopazPhoto/1.8.2/TopazPhoto-1.8.2.msi" _
			And $aShippedPhotoDownload[3] = "5f850bad6a706742e7a2bd8901805e0c8a1e04d733b4122addf7c235062137b8" _
			And $aShippedPhotoDownload[4] = 1481469952 And $aShippedPhotoDownload[5] = "TopazPhoto-1.8.2.msi", _
			$aShippedPhotoDownload[2])
EndIf
Local $aShippedPhotoPack = _TopazFindPack("photo-ai", "1.8.2", "1.8.2.0")
Check("shipped photo-ai 1.8.2 pack is found", $aShippedPhotoPack[0], $aShippedPhotoPack[1])
Check("shipped photo-ai pack declares version 1.8.2", $aShippedPhotoPack[3] = "1.8.2", $aShippedPhotoPack[3])
If $aShippedPhotoPack[0] Then
	Local $sShippedPhotoIni = $aShippedPhotoPack[1] & "\pack.ini"
	Check("shipped photo-ai pack has the licence copy action", _
			IniRead($sShippedPhotoIni, "Action1", "Type", "") = "copy" _
			And IniRead($sShippedPhotoIni, "Action1", "To", "") = "{MODELS}\license.lic" _
			And FileExists($aShippedPhotoPack[1] & "\" & IniRead($sShippedPhotoIni, "Action1", "From", "")), _
			IniRead($sShippedPhotoIni, "Action1", "From", ""))
	Local $sShippedPhotoLic = FileRead($aShippedPhotoPack[1] & "\" & IniRead($sShippedPhotoIni, "Action1", "From", ""))
	Check("shipped photo-ai licence uses tpai_floating", _
			StringInStr($sShippedPhotoLic, "LICENSE topazlabs tpai_floating 99999999 permanent uncounted hostid=ANY customer=User_") > 0, _
			$sShippedPhotoLic)
	Check("shipped photo-ai pack has the RLM checkout bytes action", _
			IniRead($sShippedPhotoIni, "Action2", "Type", "") = "bytes" _
			And IniRead($sShippedPhotoIni, "Action2", "To", "") = "{INSTALL}\rlm1611.dll" _
			And StringLower(IniRead($sShippedPhotoIni, "Action2", "ExpectSha256", "")) = "81cef349f2e1a69d25a61927bed72831aaccc270f54420edf864f52654d0e833" _
			And StringLower(IniRead($sShippedPhotoIni, "Action2", "Offset", "")) = "0x2a80e" _
			And StringUpper(IniRead($sShippedPhotoIni, "Action2", "Find", "")) = "74" _
			And StringUpper(IniRead($sShippedPhotoIni, "Action2", "Replace", "")) = "EB", _
			IniRead($sShippedPhotoIni, "Action2", "ExpectSha256", ""))
	Check("shipped photo-ai pack has the main EXE verification verdict action", _
			IniRead($sShippedPhotoIni, "Action3", "Type", "") = "bytes" _
			And IniRead($sShippedPhotoIni, "Action3", "To", "") = "{INSTALL}\Topaz Photo.exe" _
			And StringLower(IniRead($sShippedPhotoIni, "Action3", "ExpectSha256", "")) = "4d0f1d586271a42825a4158cc4b19c2370218b0793160903fdce2de51a4c452c" _
			And StringLower(IniRead($sShippedPhotoIni, "Action3", "Offset", "")) = "0x46767" _
			And StringUpper(IniRead($sShippedPhotoIni, "Action3", "Find", "")) = "4585FF0F848E010000" _
			And StringUpper(IniRead($sShippedPhotoIni, "Action3", "Replace", "")) = "E97E02000090909090", _
			IniRead($sShippedPhotoIni, "Action3", "ExpectSha256", ""))
EndIf

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
EnvSet("GENP_TOPAZ_DIR", "")
DirRemove($sRoot, 1)
Exit($iFail)
