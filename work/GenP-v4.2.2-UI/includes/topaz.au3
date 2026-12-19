#include-once
#include <InetConstants.au3>
#include <ProcessConstants.au3>
; GenP-Auto engine module: Topaz product detection, online download, MSI
; install, custom patch packs (copy/bytes + SHA-256 verify + backup/restore)
; and their CLI. It also serves the Neuroserver AI model packages into the
; Topaz model store.
;
; Assets live in <engine>\Topaz (or $GENP_TOPAZ_DIR for development):
;   catalog.ini                 product definitions
;   models.ini                  Neuroserver model package definitions
;   patches\<id>\<folder>\      pack.ini + payload
;   topaz_state.ini             applied patch state
;   backups\<id>\<stamp>\       originals saved by Apply patch
;
; Only declared copy and byte-patch actions are allowed. A pack never supplies
; a command line.

Global $g_sTopazLogFile = ""
Global $g_sTopazRootCache = ""
; Test harnesses may point model registration at a disposable registry key.
Global $g_sTopazModelSettingsKey = ""
; Test harnesses may capture the exact settings that would be written to the
; registry in a local key=value file (no registry access in that mode).
Global $g_sTopazModelSettingsTestFile = ""

; Columns of a models.ini row, see _TopazLoadModels.
Global Const $TOPAZ_MODEL_ID = 0
Global Const $TOPAZ_MODEL_PRODUCT = 1
Global Const $TOPAZ_MODEL_NAME = 2
Global Const $TOPAZ_MODEL_FOLDER = 3
Global Const $TOPAZ_MODEL_ETAGKEY = 4
Global Const $TOPAZ_MODEL_FILE = 5
Global Const $TOPAZ_MODEL_URL = 6
Global Const $TOPAZ_MODEL_SIZE = 7
Global Const $TOPAZ_MODEL_ETAG = 8
Global Const $TOPAZ_MODEL_DETECT = 9
Global Const $TOPAZ_MODEL_ENABLES = 10

Func _TopazLog($sText)
	If $g_sTopazLogFile = "" Then Return
	Local $h = FileOpen($g_sTopazLogFile, BitOR($FO_APPEND, $FO_UTF8_NOBOM))
	If $h = -1 Then Return
	FileWrite($h, "[" & @HOUR & ":" & @MIN & ":" & @SEC & "] " & $sText & @CRLF)
	FileClose($h)
EndFunc

Func _TopazRootDir()
	If $g_sTopazRootCache <> "" Then Return $g_sTopazRootCache
	Local $sEnv = StringStripWS(EnvGet("GENP_TOPAZ_DIR"), 3)
	If $sEnv <> "" Then
		$g_sTopazRootCache = StringRegExpReplace($sEnv, "[\\/]+$", "")
		Return $g_sTopazRootCache
	EndIf
	Local $aCands[3] = [@ScriptDir & "\Topaz", @ScriptDir & "\..\..\Topaz", @ScriptDir & "\..\Topaz"]
	For $i = 0 To UBound($aCands) - 1
		If FileExists($aCands[$i] & "\catalog.ini") Then
			$g_sTopazRootCache = $aCands[$i]
			Return $g_sTopazRootCache
		EndIf
	Next
	$g_sTopazRootCache = @ScriptDir & "\Topaz"
	Return $g_sTopazRootCache
EndFunc

Func _TopazStateFile()
	Return _TopazRootDir() & "\topaz_state.ini"
EndFunc

Func _TopazJsonEscape($sText)
	Local $s = String($sText)
	$s = StringReplace($s, "\", "\\")
	$s = StringReplace($s, '"', '\"')
	$s = StringReplace($s, @CR, "\r")
	$s = StringReplace($s, @LF, "\n")
	$s = StringReplace($s, @TAB, "\t")
	Return $s
EndFunc

Func _TopazJsonBool($bValue)
	If $bValue Then Return "true"
	Return "false"
EndFunc

Func _TopazWriteText($sPath, $sText)
	Local $h = FileOpen($sPath, $FO_OVERWRITE + $FO_BINARY)
	If $h = -1 Then Return False
	FileWrite($h, StringToBinary($sText, 4))
	FileClose($h)
	Return True
EndFunc

Func _TopazSafeId($sId)
	Return StringRegExp($sId, "^[a-z0-9][a-z0-9-]*$") = 1
EndFunc

Func _TopazNormPath($sPath)
	Return StringReplace(StringStripWS(String($sPath), 3), "/", "\")
EndFunc

Func _TopazSplitList($sText)
	Local $aOut[0]
	Local $aParts = StringSplit(String($sText), "|", 2)
	If Not IsArray($aParts) Then Return $aOut
	For $i = 0 To UBound($aParts) - 1
		Local $sItem = StringStripWS($aParts[$i], 3)
		If $sItem <> "" Then _ArrayAdd($aOut, $sItem)
	Next
	Return $aOut
EndFunc

Func _TopazSHA256($sPath)
	If Not FileExists($sPath) Then Return ""
	_Crypt_Startup()
	Local $bHash = _Crypt_HashFile($sPath, $CALG_SHA_256)
	Local $iError = @error
	_Crypt_Shutdown()
	If $iError Or BinaryLen($bHash) <> 32 Then Return ""
	Return StringLower(StringTrimLeft(String($bHash), 2))
EndFunc

Func _TopazHashData($vData)
	_Crypt_Startup()
	Local $bHash = _Crypt_HashData($vData, $CALG_SHA_256, True)
	Local $iError = @error
	_Crypt_Shutdown()
	If $iError Or BinaryLen($bHash) <> 32 Then Return ""
	Return StringLower(StringTrimLeft(String($bHash), 2))
EndFunc

Func _TopazCleanHex($sText)
	Local $s = StringStripWS(String($sText), 3)
	If StringLeft($s, 2) = "0x" Or StringLeft($s, 2) = "0X" Then $s = StringMid($s, 3)
	$s = StringRegExpReplace($s, "[ \t]", "")
	If $s = "" Or StringRegExp($s, "^[0-9A-Fa-f]+$") <> 1 Then Return ""
	If Mod(StringLen($s), 2) <> 0 Then Return ""
	Return $s
EndFunc

Func _TopazTimestamp()
	Return @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC
EndFunc

; ---------------------------------------------------------------------------
; Catalogue
; ---------------------------------------------------------------------------

Func _TopazLoadProducts()
	Local $aOut[0][6]
	Local $sCatalog = _TopazRootDir() & "\catalog.ini"
	If Not FileExists($sCatalog) Then Return $aOut
	Local $aNames = IniReadSectionNames($sCatalog)
	If Not IsArray($aNames) Then Return $aOut
	For $i = 1 To $aNames[0]
		Local $sSection = $aNames[$i]
		If StringLower(StringLeft($sSection, 8)) <> "product." Then ContinueLoop
		Local $sId = StringLower(StringMid($sSection, 9))
		If Not _TopazSafeId($sId) Then ContinueLoop
		Local $sName = IniRead($sCatalog, $sSection, "Name", $sId)
		If StringStripWS($sName, 3) = "" Then $sName = $sId
		Local $sAliases = IniRead($sCatalog, $sSection, "Aliases", $sName)
		Local $sExes = IniRead($sCatalog, $sSection, "Exe", $sName & ".exe")
		Local $sFolders = IniRead($sCatalog, $sSection, "Folder", $sName)
		Local $sModels = IniRead($sCatalog, $sSection, "Models", $sFolders)
		Local $iRow = UBound($aOut)
		ReDim $aOut[$iRow + 1][6]
		$aOut[$iRow][0] = $sId
		$aOut[$iRow][1] = $sName
		$aOut[$iRow][2] = $sAliases
		$aOut[$iRow][3] = $sExes
		$aOut[$iRow][4] = $sFolders
		$aOut[$iRow][5] = $sModels
	Next
	Return $aOut
EndFunc

Func _TopazFindProductIndex($aProducts, $sId)
	Local $sWant = StringLower(StringStripWS($sId, 3))
	For $i = 0 To UBound($aProducts) - 1
		If StringLower($aProducts[$i][0]) = $sWant Then Return $i
	Next
	Return -1
EndFunc

Func _TopazProductRow($aProducts, $iRow)
	Local $aOut[6]
	For $c = 0 To 5
		$aOut[$c] = $aProducts[$iRow][$c]
	Next
	Return $aOut
EndFunc

; Returns one row per [Download.<product>.<version>] catalogue section:
; [product id, version, url, sha256, size, file name].
Func _TopazLoadDownloads()
	Local $aOut[0][6]
	Local $sCatalog = _TopazRootDir() & "\catalog.ini"
	If Not FileExists($sCatalog) Then Return $aOut
	Local $aNames = IniReadSectionNames($sCatalog)
	If Not IsArray($aNames) Then Return $aOut
	For $i = 1 To $aNames[0]
		Local $sSection = $aNames[$i]
		If StringLower(StringLeft($sSection, 9)) <> "download." Then ContinueLoop
		Local $sRest = StringMid($sSection, 10)
		Local $iDot = StringInStr($sRest, ".")
		If $iDot = 0 Then ContinueLoop
		Local $sId = StringLower(StringLeft($sRest, $iDot - 1))
		Local $sVer = StringStripWS(StringMid($sRest, $iDot + 1), 3)
		If Not _TopazSafeId($sId) Or $sVer = "" Then ContinueLoop
		Local $sUrl = StringStripWS(IniRead($sCatalog, $sSection, "Url", ""), 3)
		Local $sSha = StringLower(StringStripWS(IniRead($sCatalog, $sSection, "Sha256", ""), 3))
		If StringRegExp($sUrl, "(?i)^https://") <> 1 Then ContinueLoop
		If StringRegExp($sSha, "^[0-9a-f]{64}$") <> 1 Then ContinueLoop
		Local $sFile = StringStripWS(IniRead($sCatalog, $sSection, "File", ""), 3)
		If $sFile = "" Then $sFile = StringRegExpReplace($sUrl, "^.*/", "")
		If StringRegExp($sFile, "^[A-Za-z0-9][A-Za-z0-9 ._-]*$") <> 1 Then ContinueLoop
		Local $iSize = Number(IniRead($sCatalog, $sSection, "Size", "0"))
		If $iSize < 0 Then $iSize = 0
		Local $iRow = UBound($aOut)
		ReDim $aOut[$iRow + 1][6]
		$aOut[$iRow][0] = $sId
		$aOut[$iRow][1] = $sVer
		$aOut[$iRow][2] = $sUrl
		$aOut[$iRow][3] = $sSha
		$aOut[$iRow][4] = $iSize
		$aOut[$iRow][5] = $sFile
	Next
	Return $aOut
EndFunc

Func _TopazFindDownloadIndex($aDownloads, $sId, $sVersion)
	Local $sWantId = StringLower(StringStripWS($sId, 3))
	For $i = 0 To UBound($aDownloads) - 1
		If $aDownloads[$i][0] <> $sWantId Then ContinueLoop
		If _TopazVersionEqual($aDownloads[$i][1], $sVersion) Then Return $i
	Next
	Return -1
EndFunc

Func _TopazDownloadRow($aDownloads, $iRow)
	Local $aOut[6]
	For $c = 0 To 5
		$aOut[$c] = $aDownloads[$iRow][$c]
	Next
	Return $aOut
EndFunc

; ---------------------------------------------------------------------------
; Neuroserver model catalogue and model-store helpers
; ---------------------------------------------------------------------------

; Reads models.ini. Rows are the same for every product and are filtered by
; Product when needed. Invalid rows are skipped rather than trusted.
Func _TopazLoadModels()
	Local $aOut[0][11]
	Local $sIni = _TopazRootDir() & "\models.ini"
	If Not FileExists($sIni) Then Return $aOut
	Local $aNames = IniReadSectionNames($sIni)
	If Not IsArray($aNames) Then Return $aOut
	For $i = 1 To $aNames[0]
		Local $sSection = $aNames[$i]
		If StringLower(StringLeft($sSection, 6)) <> "model." Then ContinueLoop
		Local $sId = StringLower(StringMid($sSection, 7))
		If Not _TopazSafeId($sId) Then ContinueLoop
		Local $sProduct = StringLower(StringStripWS(IniRead($sIni, $sSection, "Product", ""), 3))
		Local $sName = StringStripWS(IniRead($sIni, $sSection, "Name", ""), 3)
		Local $sFolder = StringStripWS(IniRead($sIni, $sSection, "Folder", ""), 3)
		Local $sEtagKey = StringStripWS(IniRead($sIni, $sSection, "EtagKey", ""), 3)
		Local $sFile = StringStripWS(IniRead($sIni, $sSection, "FileName", ""), 3)
		Local $sUrl = StringStripWS(IniRead($sIni, $sSection, "Url", ""), 3)
		Local $sSizeRaw = StringStripWS(IniRead($sIni, $sSection, "Size", "0"), 3)
		Local $sEtag = StringStripWS(IniRead($sIni, $sSection, "ETag", ""), 3)
		; IniRead removes surrounding quotes, so models.ini stores them as %22.
		$sEtag = StringReplace($sEtag, "%22", '"')
		Local $sDetect = IniRead($sIni, $sSection, "Detect", "")
		Local $sEnables = StringStripWS(IniRead($sIni, $sSection, "Enables", $sName), 3)

		If Not _TopazSafeId($sProduct) Or $sName = "" Then ContinueLoop
		If StringRegExp($sFolder, "^[A-Za-z0-9][A-Za-z0-9._-]*$") <> 1 Then ContinueLoop
		If StringRegExp($sEtagKey, "^[A-Za-z0-9_]+$") <> 1 Then ContinueLoop
		If $sFile = "" Then $sFile = StringRegExpReplace($sUrl, "^.*/", "")
		If StringRegExp($sFile, "^[A-Za-z0-9][A-Za-z0-9 ._-]*$") <> 1 Then ContinueLoop
		If StringRegExp($sUrl, "(?i)^https://") <> 1 Then ContinueLoop
		If StringRegExp($sSizeRaw, "^\d+$") <> 1 Then ContinueLoop
		Local $iSize = Number($sSizeRaw)
		If $iSize <= 0 Then ContinueLoop
		If $sEtag = "" Or StringLen($sEtag) > 512 Then ContinueLoop

		Local $aDetect = StringSplit($sDetect, "|", 2)
		If Not IsArray($aDetect) Or UBound($aDetect) = 0 Then ContinueLoop
		Local $bDetectOk = True
		For $d = 0 To UBound($aDetect) - 1
			Local $sPath = StringReplace(StringStripWS($aDetect[$d], 3), "\", "/")
			If StringRegExp($sPath, "^models/[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)+$") <> 1 _
					Or StringRegExp($sPath, "(^|/)\.\.(/|$)") = 1 Then
				$bDetectOk = False
				ExitLoop
			EndIf
			$aDetect[$d] = $sPath
		Next
		If Not $bDetectOk Then ContinueLoop
		$sDetect = _ArrayToString($aDetect, "|")
		If $sEnables = "" Then $sEnables = $sName

		Local $iRow = UBound($aOut)
		ReDim $aOut[$iRow + 1][11]
		$aOut[$iRow][$TOPAZ_MODEL_ID] = $sId
		$aOut[$iRow][$TOPAZ_MODEL_PRODUCT] = $sProduct
		$aOut[$iRow][$TOPAZ_MODEL_NAME] = $sName
		$aOut[$iRow][$TOPAZ_MODEL_FOLDER] = $sFolder
		$aOut[$iRow][$TOPAZ_MODEL_ETAGKEY] = $sEtagKey
		$aOut[$iRow][$TOPAZ_MODEL_FILE] = $sFile
		$aOut[$iRow][$TOPAZ_MODEL_URL] = $sUrl
		$aOut[$iRow][$TOPAZ_MODEL_SIZE] = $iSize
		$aOut[$iRow][$TOPAZ_MODEL_ETAG] = $sEtag
		$aOut[$iRow][$TOPAZ_MODEL_DETECT] = $sDetect
		$aOut[$iRow][$TOPAZ_MODEL_ENABLES] = $sEnables
	Next
	Return $aOut
EndFunc

Func _TopazFindModelIndex($aModels, $sId, $sProductId = "")
	Local $sWantId = StringLower(StringStripWS($sId, 3))
	Local $sWantProduct = StringLower(StringStripWS($sProductId, 3))
	For $i = 0 To UBound($aModels) - 1
		If $aModels[$i][$TOPAZ_MODEL_ID] <> $sWantId Then ContinueLoop
		If $sWantProduct <> "" And $aModels[$i][$TOPAZ_MODEL_PRODUCT] <> $sWantProduct Then ContinueLoop
		Return $i
	Next
	Return -1
EndFunc

Func _TopazModelRow($aModels, $iRow)
	Local $aOut[11]
	For $c = 0 To 10
		$aOut[$c] = $aModels[$iRow][$c]
	Next
	Return $aOut
EndFunc

Func _TopazModelBaseDir($aInst)
	; Development/tests may redirect the model store without touching Topaz.
	Local $s = StringStripWS(EnvGet("GENP_TOPAZ_MODEL_DIR"), 3)
	If $s = "" Then
		$s = RegRead("HKCU\Software\Topaz Labs LLC\Topaz Video", "veaiDataFolder")
		If @error Then $s = ""
	EndIf
	If StringStripWS($s, 3) = "" Then $s = $aInst[5]
	$s = _TopazNormPath($s)
	Return StringRegExpReplace($s, "\\+$", "")
EndFunc

Func _TopazModelDataDir($aInst)
	Local $sBase = _TopazModelBaseDir($aInst)
	If $sBase = "" Then Return ""
	Return $sBase & "\models"
EndFunc

; Returns [installed, present, total] by checking the same detection paths the
; Topaz runtime uses. Paths are relative to the models root, e.g. models/slp26/blob.*.
Func _TopazModelFilesState($aModel, $aInst)
	Local $aOut[3] = [False, 0, 0]
	Local $aDetect = _TopazSplitList($aModel[$TOPAZ_MODEL_DETECT])
	$aOut[2] = UBound($aDetect)
	If $aOut[2] = 0 Then Return $aOut
	Local $sBase = _TopazModelBaseDir($aInst)
	If $sBase = "" Then Return $aOut
	For $i = 0 To $aOut[2] - 1
		Local $sRel = StringReplace($aDetect[$i], "/", "\")
		If FileExists($sBase & "\" & $sRel) Then $aOut[1] += 1
	Next
	$aOut[0] = ($aOut[1] = $aOut[2])
	Return $aOut
EndFunc

Func _TopazJsonStringArray($sText)
	Local $aItems = _TopazSplitList($sText)
	Local $sOut = "["
	For $i = 0 To UBound($aItems) - 1
		If $i > 0 Then $sOut &= ","
		$sOut &= '"' & _TopazJsonEscape($aItems[$i]) & '"'
	Next
	Return $sOut & "]"
EndFunc

Func _TopazModelAppReady($aModel, $aState, $bProductInstalled)
	If Not $bProductInstalled Or Not $aState[0] Then Return False
	; Development/tests use an isolated model store and must not read the real
	; Topaz per-user registration.
	If StringStripWS(EnvGet("GENP_TOPAZ_MODEL_DIR"), 3) <> "" Then Return True
	Local $sKey = _TopazModelSettingsKey()
	Local $sEtag = RegRead($sKey, $aModel[$TOPAZ_MODEL_ETAGKEY])
	If @error Or StringStripWS(String($sEtag), 3) = "" Then Return False
	Local $sManual = RegRead($sKey, "starlightMiniManuallyDownloaded")
	If @error Then Return False
	Local $sManualText = StringLower(StringStripWS(String($sManual), 3))
	Return ($sManualText = "true" Or $sManualText = "1")
EndFunc

Func _TopazModelJson($aModel, $aInst, $bProductInstalled)
	Local $aState[3] = [False, 0, UBound(_TopazSplitList($aModel[$TOPAZ_MODEL_DETECT]))]
	If $bProductInstalled Then $aState = _TopazModelFilesState($aModel, $aInst)
	Local $sStatus = "Not installed"
	If $aState[0] And $bProductInstalled Then
		$sStatus = "Installed"
	ElseIf $bProductInstalled And $aState[1] > 0 Then
		$sStatus = "Incomplete"
	EndIf
	Return '{"id":"' & _TopazJsonEscape($aModel[$TOPAZ_MODEL_ID]) & '"' & _
			',"name":"' & _TopazJsonEscape($aModel[$TOPAZ_MODEL_NAME]) & '"' & _
			',"folder":"' & _TopazJsonEscape($aModel[$TOPAZ_MODEL_FOLDER]) & '"' & _
			',"size":' & StringFormat("%.0f", $aModel[$TOPAZ_MODEL_SIZE]) & _
			',"file":"' & _TopazJsonEscape($aModel[$TOPAZ_MODEL_FILE]) & '"' & _
			',"url":"' & _TopazJsonEscape($aModel[$TOPAZ_MODEL_URL]) & '"' & _
			',"etag":"' & _TopazJsonEscape($aModel[$TOPAZ_MODEL_ETAG]) & '"' & _
			',"etag_key":"' & _TopazJsonEscape($aModel[$TOPAZ_MODEL_ETAGKEY]) & '"' & _
			',"installed":' & _TopazJsonBool($aState[0] And $bProductInstalled) & _
			',"app_ready":' & _TopazJsonBool(_TopazModelAppReady($aModel, $aState, $bProductInstalled)) & _
			',"present":' & $aState[1] & ',"expected":' & $aState[2] & _
			',"status":"' & _TopazJsonEscape($sStatus) & '"' & _
			',"enables":' & _TopazJsonStringArray($aModel[$TOPAZ_MODEL_ENABLES]) & '}'
EndFunc

Func _TopazModelsJson($sProductId, $aInst, $bProductInstalled)
	Local $aModels = _TopazLoadModels()
	Local $sOut = "["
	Local $bFirst = True
	Local $aRow
	For $i = 0 To UBound($aModels) - 1
		If $aModels[$i][$TOPAZ_MODEL_PRODUCT] <> $sProductId Then ContinueLoop
		If Not $bFirst Then $sOut &= ","
		$bFirst = False
		$aRow = _TopazModelRow($aModels, $i)
		$sOut &= _TopazModelJson($aRow, $aInst, $bProductInstalled)
	Next
	Return $sOut & "]"
EndFunc

Func _TopazModelSettingsKey()
	If $g_sTopazModelSettingsKey <> "" Then Return $g_sTopazModelSettingsKey
	Return "HKCU\Software\Topaz Labs LLC\Topaz Video"
EndFunc

Func _TopazEnsureRegKey($sKey)
	Local $sReg = @SystemDir & "\reg.exe"
	If Not FileExists($sReg) Then Return False
	Local $iExit = RunWait('"' & $sReg & '" add "' & $sKey & '" /f', "", @SW_HIDE)
	Return ($iExit = 0)
EndFunc

; The Topaz model manager records the server ETag and a "manually downloaded"
; flag. Without these, Topaz considers present files outdated or missing and
; refuses local export. GenP resolves packages itself, so it has to put the
; corresponding values into the app's settings.
Func _TopazModelSettingsPairs($aModel)
	Local $aOut[2][2]
	$aOut[0][0] = $aModel[$TOPAZ_MODEL_ETAGKEY]
	$aOut[0][1] = $aModel[$TOPAZ_MODEL_ETAG]
	$aOut[1][0] = "starlightMiniManuallyDownloaded"
	$aOut[1][1] = "true"
	Return $aOut
EndFunc

Func _TopazModelSyncSettings($aModel)
	Local $aPairs = _TopazModelSettingsPairs($aModel)
	If $g_sTopazModelSettingsTestFile <> "" Then
		Local $h = FileOpen($g_sTopazModelSettingsTestFile, 2)
		If $h = -1 Then Return False
		For $i = 0 To UBound($aPairs) - 1
			FileWriteLine($h, $aPairs[$i][0] & "=" & $aPairs[$i][1])
		Next
		FileClose($h)
		Return True
	EndIf
	Local $sKey = _TopazModelSettingsKey()
	If Not _TopazEnsureRegKey($sKey) Then Return False
	For $i = 0 To UBound($aPairs) - 1
		If RegWrite($sKey, $aPairs[$i][0], "REG_SZ", $aPairs[$i][1]) <> 1 Then Return False
		Local $sGot = RegRead($sKey, $aPairs[$i][0])
		If @error Or $sGot <> $aPairs[$i][1] Then Return False
	Next
	Return True
EndFunc
Func _TopazDownloadsJson($sId)
	Local $aDownloads = _TopazLoadDownloads()
	Local $sOut = "["
	Local $bFirst = True
	For $i = 0 To UBound($aDownloads) - 1
		If $aDownloads[$i][0] <> $sId Then ContinueLoop
		If Not $bFirst Then $sOut &= ","
		$bFirst = False
		$sOut &= '{"version":"' & _TopazJsonEscape($aDownloads[$i][1]) & '"' & _
				',"url":"' & _TopazJsonEscape($aDownloads[$i][2]) & '"' & _
				',"sha256":"' & _TopazJsonEscape($aDownloads[$i][3]) & '"' & _
				',"size":' & $aDownloads[$i][4] & _
				',"file":"' & _TopazJsonEscape($aDownloads[$i][5]) & '"}'
	Next
	Return $sOut & "]"
EndFunc

Func _TopazWriteProgress($sStatusFile, $sPhase, $sMessage, $sDetail = "")
	If $sStatusFile = "" Then Return
	_TopazWriteText($sStatusFile, '{"done":false,"ok":false,"phase":"' & _TopazJsonEscape($sPhase) & _
			'","message":"' & _TopazJsonEscape($sMessage) & '","detail":"' & _TopazJsonEscape($sDetail) & '"}')
EndFunc

; Returns [ok, installer path, message]. Downloads to <Topaz>\downloads and
; verifies the pinned size and SHA-256 before moving the .part file into place.
Func _TopazDownloadFile($aDownload, $sStatusFile, $sDisplayName)
	Local $aOut[3] = [False, "", ""]
	Local $sUrl = $aDownload[2]
	Local $sSha = StringLower($aDownload[3])
	Local $iSize = Number($aDownload[4])
	Local $sFile = $aDownload[5]
	Local $sDestDir = _TopazRootDir() & "\downloads"
	If Not FileExists($sDestDir) Then DirCreate($sDestDir)
	Local $sDest = $sDestDir & "\" & $sFile
	If FileExists($sDest) And StringLower(_TopazSHA256($sDest)) = $sSha Then
		$aOut[0] = True
		$aOut[1] = $sDest
		$aOut[2] = "Using the already downloaded installer."
		Return $aOut
	EndIf
	Local $sPart = $sDest & ".part"
	If FileExists($sPart) Then FileDelete($sPart)
	_TopazWriteProgress($sStatusFile, "DOWNLOAD", "Downloading " & $sDisplayName & " " & $aDownload[1] & "...", $sUrl)
	Local $hDownload = InetGet($sUrl, $sPart, BitOR($INET_FORCERELOAD, $INET_BINARYTRANSFER), $INET_DOWNLOADBACKGROUND)
	If @error Or $hDownload = 0 Then
		$aOut[2] = "The Topaz download could not be started."
		Return $aOut
	EndIf
	Local $iLastPercent = -1
	Local $tLastWrite = TimerInit()
	While True
		Local $aInfo = InetGetInfo($hDownload)
		If @error Or Not IsArray($aInfo) Then
			InetClose($hDownload)
			If FileExists($sPart) Then FileDelete($sPart)
			$aOut[2] = "The Topaz download status could not be read."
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
			_TopazWriteProgress($sStatusFile, "DOWNLOAD", "Downloading " & $sDisplayName & " " & $aDownload[1] & "...", $sProgress)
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
		$aOut[2] = "The Topaz download failed (network error " & $iDownloadError & ")."
		Return $aOut
	EndIf
	If $iSize > 0 And FileGetSize($sPart) <> $iSize Then
		If FileExists($sPart) Then FileDelete($sPart)
		$aOut[2] = "The downloaded Topaz installer is incomplete."
		Return $aOut
	EndIf
	Local $sGot = _TopazSHA256($sPart)
	If $sGot = "" Or $sGot <> $sSha Then
		If FileExists($sPart) Then FileDelete($sPart)
		$aOut[2] = "The downloaded Topaz installer failed the SHA-256 check."
		Return $aOut
	EndIf
	If Not FileMove($sPart, $sDest, $FC_OVERWRITE) Then
		If FileExists($sPart) Then FileDelete($sPart)
		$aOut[2] = "The Topaz installer could not be stored in " & $sDestDir & "."
		Return $aOut
	EndIf
	$aOut[0] = True
	$aOut[1] = $sDest
	$aOut[2] = "Downloaded " & $sDisplayName & " " & $aDownload[1] & "."
	Return $aOut
EndFunc

; ---------------------------------------------------------------------------
; Model download helpers (curl for resumable transfers, tar for extraction)
; ---------------------------------------------------------------------------

Func _TopazFindCurl()
	Local $aCands[4] = [ _
			@SystemDir & "\curl.exe", _
			@WindowsDir & "\System32\curl.exe", _
			@WindowsDir & "\Sysnative\curl.exe", _
			EnvGet("SystemRoot") & "\System32\curl.exe"]
	For $i = 0 To UBound($aCands) - 1
		If $aCands[$i] <> "\curl.exe" And $aCands[$i] <> "\System32\curl.exe" _
				And FileExists($aCands[$i]) Then Return $aCands[$i]
	Next
	Return ""
EndFunc

Func _TopazFindTar()
	Local $aCands[3] = [ _
			@SystemDir & "\tar.exe", _
			@WindowsDir & "\System32\tar.exe", _
			EnvGet("SystemRoot") & "\System32\tar.exe"]
	For $i = 0 To UBound($aCands) - 1
		If $aCands[$i] <> "\tar.exe" And $aCands[$i] <> "\System32\tar.exe" _
				And FileExists($aCands[$i]) Then Return $aCands[$i]
	Next
	Return ""
EndFunc

Func _TopazRunCapture($sExe, $sArgs, ByRef $sOut, ByRef $sErr)
	$sOut = ""
	$sErr = ""
	Local $iPid = Run('"' & $sExe & '" ' & $sArgs, "", @SW_HIDE, BitOR($STDOUT_CHILD, $STDERR_CHILD))
	If @error Or $iPid = 0 Then Return False
	While ProcessExists($iPid)
		$sOut &= StdoutRead($iPid)
		$sErr &= StderrRead($iPid)
		Sleep(20)
	WEnd
	$sOut &= StdoutRead($iPid)
	$sErr &= StderrRead($iPid)
	Return True
EndFunc

; HEAD the package and return its ETag and Content-Length. Keeps the format of
; the ETag header, including quotes, because Topaz compares these strings.
Func _TopazHttpHead($sUrl, ByRef $sEtag, ByRef $iSize, ByRef $sError)
	$sEtag = ""
	$iSize = 0
	$sError = ""
	Local $sCurl = _TopazFindCurl()
	If $sCurl = "" Then
		$sError = "curl.exe was not found."
		Return False
	EndIf
	Local $sOut = "", $sErr = ""
	If Not _TopazRunCapture($sCurl, '-sSIL --max-time 60 "' & $sUrl & '"', $sOut, $sErr) Then
		$sError = "curl.exe could not be started."
		Return False
	EndIf
	Local $aStatus = StringRegExp($sOut, "(?im)^HTTP/\S+\s+(\d{3})", 3)
	If Not IsArray($aStatus) Or UBound($aStatus) = 0 Then
		$sError = "No HTTP response was received from the model server."
		Local $sErrTrim = StringStripWS($sErr, 3)
		If $sErrTrim <> "" Then $sError &= " " & $sErrTrim
		Return False
	EndIf
	Local $sCode = $aStatus[UBound($aStatus) - 1]
	If $sCode <> "200" Then
		$sError = "The model server returned HTTP " & $sCode & "."
		Return False
	EndIf
	Local $aEtag = StringRegExp($sOut, "(?im)^ETag:\s*([^\r\n]+)", 3)
	Local $aSize = StringRegExp($sOut, "(?im)^Content-Length:\s*(\d+)", 3)
	If Not IsArray($aEtag) Or UBound($aEtag) = 0 _
			Or Not IsArray($aSize) Or UBound($aSize) = 0 Then
		$sError = "The model server did not return an ETag and file size."
		Return False
	EndIf
	$sEtag = StringStripWS($aEtag[UBound($aEtag) - 1], 3)
	$iSize = Number($aSize[UBound($aSize) - 1])
	If $iSize <= 0 Then
		$sError = "The model server returned an invalid file size."
		Return False
	EndIf
	Return True
EndFunc

; Downloads to a .part file, resuming from its current length. Returns an array
; [ok, message]. A network error keeps the partial file for a later retry.
Func _TopazCurlDownload($sUrl, $sPart, $iExpectedSize, $sStatusFile, $sLabel)
	Local $aOut[2] = [False, ""]
	Local $sCurl = _TopazFindCurl()
	If $sCurl = "" Then
		$aOut[1] = "curl.exe was not found."
		Return $aOut
	EndIf
	If FileExists($sPart) Then
		Local $iHave = FileGetSize($sPart)
		If $iHave > $iExpectedSize Then FileDelete($sPart)
	EndIf
	If Not FileExists($sPart) Or FileGetSize($sPart) < $iExpectedSize Then
		Local $sLog = $sPart & ".curl.log"
		If FileExists($sLog) Then FileDelete($sLog)
		Local $sResume = ""
		If FileExists($sPart) Then $sResume = " --continue-at -"
		Local $sCmd = '"' & $sCurl & '" -sS --fail --location --retry 5 --retry-delay 5 --connect-timeout 30' & $sResume & _
				' --output "' & $sPart & '" --stderr "' & $sLog & '" "' & $sUrl & '"'
		Local $iPid = Run($sCmd, "", @SW_HIDE)
		If @error Or $iPid = 0 Then
			$aOut[1] = "curl.exe could not be started."
			Return $aOut
		EndIf
		Local $iLastPercent = -1
		Local $tLast = TimerInit()
		While ProcessExists($iPid)
			Sleep(300)
			Local $iGot = 0
			If FileExists($sPart) Then $iGot = FileGetSize($sPart)
			Local $iPercent = -1
			If $iExpectedSize > 0 Then $iPercent = Int(($iGot * 100) / $iExpectedSize)
			If $iPercent <> $iLastPercent And TimerDiff($tLast) > 700 Then
				$iLastPercent = $iPercent
				$tLast = TimerInit()
				Local $sDetail = "0 MB / " & Round($iExpectedSize / 1048576, 1) & " MB"
				If $iGot > 0 Then
					$sDetail = Round($iGot / 1048576, 1) & " / " & Round($iExpectedSize / 1048576, 1) & " MB"
				EndIf
				If $iPercent >= 0 Then $sDetail = $iPercent & "% (" & $sDetail & ")"
				_TopazWriteProgress($sStatusFile, "DOWNLOAD", "Downloading the " & $sLabel & " model...", $sDetail)
			EndIf
		WEnd
	EndIf
	Local $iFinal = 0
	If FileExists($sPart) Then $iFinal = FileGetSize($sPart)
	If $iFinal = $iExpectedSize Then
		$aOut[0] = True
		$aOut[1] = "Downloaded the " & $sLabel & " model."
		Return $aOut
	EndIf
	$aOut[1] = "The " & $sLabel & " download is incomplete (" & $iFinal & " of " & $iExpectedSize & _
			" bytes). The partial file was kept so the download can be resumed."
	Return $aOut
EndFunc

Func _TopazExtractZip($sZip, $sDestDir, ByRef $sError)
	$sError = ""
	Local $sTar = _TopazFindTar()
	If $sTar <> "" Then
		Local $iExit = RunWait('"' & $sTar & '" -xf "' & $sZip & '" -C "' & $sDestDir & '"', "", @SW_HIDE)
		If $iExit = 0 Then Return True
	EndIf
	Local $sPs = @SystemDir & "\WindowsPowerShell\v1.0\powershell.exe"
	If Not FileExists($sPs) Then $sPs = "powershell.exe"
	Local $sCmdText = "Expand-Archive -LiteralPath '" & StringReplace($sZip, "'", "''") & _
			"' -DestinationPath '" & StringReplace($sDestDir, "'", "''") & "' -Force"
	Local $iExit = RunWait('"' & $sPs & '" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "' & $sCmdText & '"', "", @SW_HIDE)
	If $iExit = 0 Then Return True
	$sError = "The model archive could not be extracted (exit " & $iExit & ")."
	Return False
EndFunc

; Returns [ok, message, detail].
Func _TopazModelDownload($aProduct, $aInst, $aModel, $sStatusFile)
	Local $aOut[3] = [False, "", ""]
	Local $sName = $aModel[$TOPAZ_MODEL_NAME]
	Local $sId = $aModel[$TOPAZ_MODEL_ID]
	If Not $aInst[0] Then
		$aOut[1] = $aProduct[1] & " is not installed."
		Return $aOut
	EndIf
	Local $sRunning = _TopazRunningProcess($aProduct)
	If $sRunning <> "" Then
		$aOut[1] = "Close " & $sRunning & " before downloading models."
		Return $aOut
	EndIf
	Local $aState = _TopazModelFilesState($aModel, $aInst)
	If $aState[0] Then
		If _TopazModelSyncSettings($aModel) Then
			$aOut[0] = True
			$aOut[1] = "The " & $sName & " model is already installed."
			$aOut[2] = "The Topaz model registration was refreshed."
		Else
			$aOut[1] = "The model files are installed, but the Topaz settings could not be updated."
		EndIf
		Return $aOut
	EndIf
	Local $sBase = _TopazModelBaseDir($aInst)
	If $sBase = "" Then
		$aOut[1] = "The Topaz model folder is not configured."
		Return $aOut
	EndIf
	If Not FileExists($sBase) Or StringInStr(FileGetAttrib($sBase), "D") = 0 Then
		$aOut[1] = "The Topaz model folder was not found: " & $sBase
		Return $aOut
	EndIf
	Local $sDataRoot = $sBase & "\models"
	If FileExists($sDataRoot) Then
		If StringInStr(FileGetAttrib($sDataRoot), "D") = 0 Then
			$aOut[1] = "The Topaz model data path is not a folder: " & $sDataRoot
			Return $aOut
		EndIf
	Else
		DirCreate($sDataRoot)
		If Not FileExists($sDataRoot) Then
			$aOut[1] = "The Topaz model data folder could not be created: " & $sDataRoot
			Return $aOut
		EndIf
	EndIf
	; Include the ETag in the cache name so a .part from an older package
	; version can never be resumed against a newer source.
	Local $sCacheKey = $sId & "-" & StringLeft(_TopazHashData("etag:" & $aModel[$TOPAZ_MODEL_ETAG]), 12)
	Local $sCache = $sBase & "\.genp-model-cache\" & $sCacheKey
	If Not FileExists($sCache) Then DirCreate($sCache)
	If Not FileExists($sCache) Then
		$aOut[1] = "The model download cache folder could not be created: " & $sCache
		Return $aOut
	EndIf
	Local $sPart = $sCache & "\" & $aModel[$TOPAZ_MODEL_FILE] & ".part"

	_TopazWriteProgress($sStatusFile, "CHECK", "Checking the " & $sName & " model source...", $aModel[$TOPAZ_MODEL_URL])
	Local $sRemoteEtag = "", $iRemoteSize = 0, $sHeadError = ""
	If Not _TopazHttpHead($aModel[$TOPAZ_MODEL_URL], $sRemoteEtag, $iRemoteSize, $sHeadError) Then
		$aOut[1] = "The model source could not be checked: " & $sHeadError
		Return $aOut
	EndIf
	If $iRemoteSize <> $aModel[$TOPAZ_MODEL_SIZE] Or $sRemoteEtag <> $aModel[$TOPAZ_MODEL_ETAG] Then
		$aOut[1] = "The model package on the server no longer matches the pinned source."
		$aOut[2] = "Expected " & $aModel[$TOPAZ_MODEL_SIZE] & " bytes, got " & $iRemoteSize & "."
		Return $aOut
	EndIf

	_TopazWriteProgress($sStatusFile, "DOWNLOAD", "Downloading the " & $sName & " model...", "")
	Local $aDl = _TopazCurlDownload($aModel[$TOPAZ_MODEL_URL], $sPart, $aModel[$TOPAZ_MODEL_SIZE], $sStatusFile, $sName)
	If Not $aDl[0] Then
		$aOut[1] = $aDl[1]
		Return $aOut
	EndIf
	_TopazWriteProgress($sStatusFile, "EXTRACT", "Extracting the " & $sName & " model...", $sDataRoot)
	Local $sExtractError = ""
	If Not _TopazExtractZip($sPart, $sDataRoot, $sExtractError) Then
		$aOut[1] = $sExtractError
		Return $aOut
	EndIf
	Local $aAfter = _TopazModelFilesState($aModel, $aInst)
	If Not $aAfter[0] Then
		$aOut[1] = "The " & $sName & " model was extracted, but its expected files are incomplete (" & _
				$aAfter[1] & " of " & $aAfter[2] & ")."
		Return $aOut
	EndIf
	If Not _TopazModelSyncSettings($aModel) Then
		$aOut[1] = "The model files are installed, but the Topaz settings could not be updated."
		Return $aOut
	EndIf
	FileDelete($sPart)
	FileDelete($sPart & ".curl.log")
	DirRemove($sCache, 1)
	; Remove the cache container too, but only if this was the last model cache.
	DirRemove($sBase & "\.genp-model-cache")
	$aOut[0] = True
	$aOut[1] = "Installed the " & $sName & " model."
	$aOut[2] = $sDataRoot
	Return $aOut
EndFunc

; ---------------------------------------------------------------------------
; Product detection (registry first, standard folders second)
; ---------------------------------------------------------------------------

Func _TopazAliasMatch($sDisplay, $aAliases)
	Local $sDisp = StringLower(StringStripWS($sDisplay, 3))
	If $sDisp = "" Then Return False
	For $i = 0 To UBound($aAliases) - 1
		Local $sAlias = StringLower(StringStripWS($aAliases[$i], 3))
		If $sAlias = "" Then ContinueLoop
		If $sDisp = $sAlias Then Return True
		If StringLeft($sDisp, StringLen($sAlias)) = $sAlias Then Return True
	Next
	Return False
EndFunc

Func _TopazFindExeInDir($sDir, $aExes)
	If $sDir = "" Then Return ""
	For $i = 0 To UBound($aExes) - 1
		Local $sExe = $sDir & "\" & $aExes[$i]
		If FileExists($sExe) Then Return $sExe
	Next
	Return ""
EndFunc

Func _TopazCommandPath($sCmd)
	Local $s = StringStripWS(String($sCmd), 3)
	If $s = "" Then Return ""
	$s = StringRegExpReplace($s, ",.*$", "")
	Local $aMatch = StringRegExp($s, '^"([^"]+)"', 1)
	If IsArray($aMatch) Then
		$s = $aMatch[0]
	Else
		$aMatch = StringRegExp($s, '(?i)^(.+?\.exe)', 1)
		If IsArray($aMatch) Then $s = $aMatch[0]
	EndIf
	$s = StringStripWS($s, 3)
	If $s = "" Then Return ""
	If FileExists($s) And StringInStr(FileGetAttrib($s), "D") > 0 Then Return $s
	Local $sDir = StringRegExpReplace($s, "\\[^\\]+$", "")
	If $sDir <> $s And $sDir <> "" Then Return $sDir
	Return ""
EndFunc

Func _TopazResolveInstallDir($sLoc, $sUn, $sIcon)
	Local $s = StringStripWS(String($sLoc), 3)
	If $s <> "" Then
		$s = _TopazNormPath($s)
		$s = StringRegExpReplace($s, "\\+$", "")
		If FileExists($s) Then Return $s
	EndIf
	Local $aCandidates[2] = [$sUn, $sIcon]
	For $i = 0 To 1
		Local $sPath = _TopazCommandPath($aCandidates[$i])
		If $sPath <> "" Then Return $sPath
	Next
	Return ""
EndFunc

Func _TopazFileVersion($sExe)
	If $sExe = "" Or Not FileExists($sExe) Then Return ""
	Local $sVer = FileGetVersion($sExe)
	If @error Then Return ""
	If $sVer = "0.0.0.0" Then Return ""
	Return $sVer
EndFunc

Func _TopazDetectRegistry($aAliases, $aExes)
	Local $aOut[4] = [False, "", "", ""]
	Local $aBases[3] = [ _
			"HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall", _
			"HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall", _
			"HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"]
	For $b = 0 To UBound($aBases) - 1
		Local $i = 1
		While True
			Local $sSub = RegEnumKey($aBases[$b], $i)
			If @error Or $sSub = "" Then ExitLoop
			$i += 1
			Local $sKey = $aBases[$b] & "\" & $sSub
			Local $sDisplay = RegRead($sKey, "DisplayName")
			If @error Or $sDisplay = "" Then ContinueLoop
			If Not _TopazAliasMatch($sDisplay, $aAliases) Then ContinueLoop
			Local $sVer = RegRead($sKey, "DisplayVersion")
			If @error Then $sVer = ""
			Local $sLoc = RegRead($sKey, "InstallLocation")
			If @error Then $sLoc = ""
			Local $sUn = RegRead($sKey, "UninstallString")
			If @error Then $sUn = ""
			Local $sIcon = RegRead($sKey, "DisplayIcon")
			If @error Then $sIcon = ""
			Local $sDir = _TopazResolveInstallDir($sLoc, $sUn, $sIcon)
			If $sDir = "" Or Not FileExists($sDir) Then ContinueLoop
			$aOut[0] = True
			$aOut[1] = StringStripWS($sVer, 3)
			$aOut[2] = $sDir
			$aOut[3] = _TopazFindExeInDir($sDir, $aExes)
			Return $aOut
		WEnd
	Next
	Return $aOut
EndFunc

Func _TopazDetectFolder($aFolders, $aExes)
	Local $aOut[3] = [False, "", ""]
	Local $sX86 = EnvGet("ProgramFiles(x86)")
	Local $aBases[4] = [ _
			@ProgramFilesDir & "\Topaz Labs LLC", @ProgramFilesDir & "\Topaz Labs", _
			$sX86 & "\Topaz Labs LLC", $sX86 & "\Topaz Labs"]
	For $b = 0 To UBound($aBases) - 1
		If $aBases[$b] = "\Topaz Labs LLC" Or $aBases[$b] = "\Topaz Labs" Then ContinueLoop
		For $f = 0 To UBound($aFolders) - 1
			Local $sDir = $aBases[$b] & "\" & $aFolders[$f]
			If Not FileExists($sDir) Then ContinueLoop
			$aOut[0] = True
			$aOut[1] = $sDir
			$aOut[2] = _TopazFindExeInDir($sDir, $aExes)
			Return $aOut
		Next
	Next
	Return $aOut
EndFunc

; Returns [installed, version, file_version, install_path, exe_path, models_path, data_path].
Func _TopazDetectProduct($aProduct)
	Local $aOut[7] = [False, "", "", "", "", "", ""]
	Local $aAliases = _TopazSplitList($aProduct[2])
	Local $aExes = _TopazSplitList($aProduct[3])
	Local $aFolders = _TopazSplitList($aProduct[4])
	Local $aModels = _TopazSplitList($aProduct[5])

	Local $sInstall = "", $sExe = "", $sVer = ""
	Local $aReg = _TopazDetectRegistry($aAliases, $aExes)
	If $aReg[0] Then
		$sInstall = $aReg[2]
		$sExe = $aReg[3]
		$sVer = $aReg[1]
	EndIf
	If $sExe = "" Then
		Local $aFolder = _TopazDetectFolder($aFolders, $aExes)
		If $aFolder[0] Then
			If $sInstall = "" Then $sInstall = $aFolder[1]
			$sExe = $aFolder[2]
		EndIf
	EndIf
	If $sInstall = "" And $sExe <> "" Then $sInstall = StringRegExpReplace($sExe, "\\[^\\]+$", "")
	If $sExe = "" And $sInstall <> "" Then $sExe = _TopazFindExeInDir($sInstall, $aExes)
	If $sInstall <> "" Then $sInstall = StringRegExpReplace($sInstall, "\\+$", "")
	Local $sFileVer = _TopazFileVersion($sExe)
	If $sVer = "" Then $sVer = $sFileVer

	Local $sData = ""
	For $i = 0 To UBound($aModels) - 1
		Local $sCand = @AppDataCommonDir & "\Topaz Labs LLC\" & $aModels[$i]
		If FileExists($sCand) Then
			$sData = $sCand
			ExitLoop
		EndIf
	Next
	If $sData = "" And UBound($aModels) > 0 Then $sData = @AppDataCommonDir & "\Topaz Labs LLC\" & $aModels[0]
	Local $sModelsPath = ""
	If $sData <> "" Then $sModelsPath = $sData & "\models"

	$aOut[0] = ($sInstall <> "" And FileExists($sInstall))
	$aOut[1] = $sVer
	$aOut[2] = $sFileVer
	$aOut[3] = $sInstall
	$aOut[4] = $sExe
	$aOut[5] = $sModelsPath
	$aOut[6] = $sData
	Return $aOut
EndFunc

Func _TopazRunningProcess($aProduct)
	Local $aExes = _TopazSplitList($aProduct[3])
	For $i = 0 To UBound($aExes) - 1
		If ProcessExists($aExes[$i]) Then Return $aExes[$i]
	Next
	Return ""
EndFunc

; ---------------------------------------------------------------------------
; Patch packs and state
; ---------------------------------------------------------------------------

Func _TopazTrimZeros($sVersion)
	Local $s = StringRegExpReplace(StringStripWS(String($sVersion), 3), "(?i)^v", "")
	While StringLen($s) > 2 And StringRight($s, 2) = ".0"
		$s = StringLeft($s, StringLen($s) - 2)
	WEnd
	Return $s
EndFunc

Func _TopazVersionEqual($sA, $sB)
	Local $a = StringStripWS(String($sA), 3), $b = StringStripWS(String($sB), 3)
	If $a = "" Or $b = "" Then Return False
	If StringLower($a) = StringLower($b) Then Return True
	Local $na = _TopazTrimZeros($a), $nb = _TopazTrimZeros($b)
	Return ($na <> "" And StringLower($na) = StringLower($nb))
EndFunc

Func _TopazPackVersionMatch($sPackVer, $sVersion, $sFileVersion)
	Local $s = StringLower(StringStripWS(String($sPackVer), 3))
	If $s = "" Or $s = "any" Or $s = "*" Then Return True
	Local $aParts = StringSplit(StringReplace($s, ",", "|"), "|", 2)
	If Not IsArray($aParts) Then Return False
	For $i = 0 To UBound($aParts) - 1
		Local $sPart = StringStripWS($aParts[$i], 3)
		If $sPart = "" Then ContinueLoop
		If $sPart = "any" Or $sPart = "*" Then Return True
		If _TopazVersionEqual($sPart, $sVersion) Or _TopazVersionEqual($sPart, $sFileVersion) Then Return True
	Next
	Return False
EndFunc

; Returns [found, pack_dir, name, version, note].
Func _TopazFindPack($sId, $sVersion, $sFileVersion)
	Local $aOut[5] = [False, "", "", "", ""]
	Local $sBase = _TopazRootDir() & "\patches\" & $sId
	If Not FileExists($sBase) Then Return $aOut
	Local $aCandidates[0]
	If FileExists($sBase & "\pack.ini") Then _ArrayAdd($aCandidates, $sBase)
	Local $aDirs = _FileListToArray($sBase, "*", 2)
	If @error Then $aDirs = 0
	If IsArray($aDirs) Then
		For $i = 1 To $aDirs[0]
			_ArrayAdd($aCandidates, $sBase & "\" & $aDirs[$i])
		Next
	EndIf
	For $i = 0 To UBound($aCandidates) - 1
		Local $sIni = $aCandidates[$i] & "\pack.ini"
		If Not FileExists($sIni) Then ContinueLoop
		Local $sFolderName = StringRegExpReplace($aCandidates[$i], "^.*\\", "")
		Local $sPackVer = StringStripWS(IniRead($sIni, "Pack", "Version", ""), 3)
		If $sPackVer = "" Then $sPackVer = $sFolderName
		If Not _TopazPackVersionMatch($sPackVer, $sVersion, $sFileVersion) Then ContinueLoop
		$aOut[0] = True
		$aOut[1] = $aCandidates[$i]
		$aOut[2] = IniRead($sIni, "Pack", "Name", $sFolderName)
		$aOut[3] = $sPackVer
		$aOut[4] = IniRead($sIni, "Pack", "Note", "")
		Return $aOut
	Next
	Return $aOut
EndFunc

; Returns [state, verified, total, applied, pack_name, pack_version].
; state is "Not patched", "Patched" or "Modified".
Func _TopazPatchInfo($sId)
	Local $aOut[6] = ["Not patched", 0, 0, "", "", ""]
	Local $sState = _TopazStateFile()
	If Not FileExists($sState) Then Return $aOut
	Local $sSection = "TopazPatch." & $sId
	Local $iTotal = Number(IniRead($sState, $sSection, "ActionCount", "0"))
	If $iTotal <= 0 Then Return $aOut
	Local $iVerified = 0
	For $n = 1 To $iTotal
		Local $sPath = IniRead($sState, $sSection, "File" & $n, "")
		Local $sHash = IniRead($sState, $sSection, "Hash" & $n, "")
		If $sPath <> "" And $sHash <> "" And FileExists($sPath) Then
			If _TopazSHA256($sPath) = $sHash Then $iVerified += 1
		EndIf
	Next
	$aOut[0] = ($iVerified = $iTotal) ? "Patched" : "Modified"
	$aOut[1] = $iVerified
	$aOut[2] = $iTotal
	$aOut[3] = IniRead($sState, $sSection, "Applied", "")
	$aOut[4] = IniRead($sState, $sSection, "PackName", "")
	$aOut[5] = IniRead($sState, $sSection, "PackVersion", "")
	Return $aOut
EndFunc

Func _TopazExpandTarget($sTarget, $aInst, $aProduct)
	Local $s = String($sTarget)
	$s = StringReplace($s, "{INSTALL}", $aInst[3])
	$s = StringReplace($s, "{MODELS}", $aInst[5])
	$s = StringReplace($s, "{DATA}", $aInst[6])
	$s = StringReplace($s, "{PROGRAMDATA}", @AppDataCommonDir)
	$s = StringReplace($s, "{PROGRAMFILES}", @ProgramFilesDir)
	$s = StringReplace($s, "{APPDATA}", @AppDataDir)
	$s = StringReplace($s, "{LOCALAPPDATA}", @LocalAppDataDir)
	$s = StringReplace($s, "{USERPROFILE}", @UserProfileDir)
	$s = StringReplace($s, "{PRODUCT}", StringRegExpReplace($aInst[3], "^.*\\", ""))
	Return _TopazNormPath($s)
EndFunc

Func _TopazRollbackRecords($aRecords, $iCount)
	For $i = $iCount - 1 To 0 Step -1
		Local $sDst = $aRecords[$i][0]
		Local $sBak = $aRecords[$i][1]
		If $aRecords[$i][2] Then
			If $sBak <> "" And FileExists($sBak) Then
				If FileExists($sDst) Then FileSetAttrib($sDst, "-R")
				If Not FileCopy($sBak, $sDst, $FC_OVERWRITE) Then
					_TopazLog("ROLLBACK FAILED: " & $sDst)
				Else
					_TopazLog("ROLLED BACK: " & $sDst)
				EndIf
			EndIf
		Else
			If FileExists($sDst) Then
				If Not FileDelete($sDst) Then _TopazLog("ROLLBACK DELETE FAILED: " & $sDst)
			EndIf
		EndIf
	Next
EndFunc

; Returns [ok, message, detail].
Func _TopazApplyPack($aProduct, $aInst, $aPack)
	Local $aOut[3] = [False, "", ""]
	Local $sId = $aProduct[0]
	Local $sPackDir = $aPack[1]
	Local $sIni = $sPackDir & "\pack.ini"
	If Not FileExists($sIni) Then
		$aOut[1] = "The patch pack manifest is missing."
		Return $aOut
	EndIf
	Local $sRunning = _TopazRunningProcess($aProduct)
	If $sRunning <> "" Then
		$aOut[1] = "Close " & $sRunning & " before patching."
		Return $aOut
	EndIf
	Local $aPatch = _TopazPatchInfo($sId)
	Local $sPackHash = _TopazSHA256($sIni)
	If $aPatch[0] = "Patched" Then
		Local $sState = _TopazStateFile()
		Local $sSection = "TopazPatch." & $sId
		If _TopazVersionEqual(IniRead($sState, $sSection, "PackVersion", ""), $aPack[3]) _
				And _TopazVersionEqual(IniRead($sState, $sSection, "Version", ""), $aInst[1]) _
				And $sPackHash <> "" _
				And IniRead($sState, $sSection, "PackHash", "") = $sPackHash Then
			$aOut[0] = True
			$aOut[1] = "The custom patch is already applied."
			Return $aOut
		EndIf
		; A changed pack manifest or a state written before PackHash existed
		; must not keep the old patched files. Restore their backups first:
		; the updated byte actions are gated on the original file hashes.
		Local $aOldRestore = _TopazRestore($aProduct)
		If Not $aOldRestore[0] Then
			$aOut[1] = "Could not restore the previous patch before applying the updated pack: " & $aOldRestore[1]
			Return $aOut
		EndIf
	EndIf
	Local $aNames = IniReadSectionNames($sIni)
	If Not IsArray($aNames) Then
		$aOut[1] = "The patch pack has no actions."
		Return $aOut
	EndIf
	Local $aActions[0]
	For $i = 1 To $aNames[0]
		If StringLower(StringLeft($aNames[$i], 6)) = "action" Then _ArrayAdd($aActions, $aNames[$i])
	Next
	If UBound($aActions) = 0 Then
		$aOut[1] = "The patch pack has no actions."
		Return $aOut
	EndIf

	Local $sStamp = @YEAR & @MON & @MDAY & "_" & @HOUR & @MIN & @SEC & "_" & @AutoItPID
	Local $aRecords[0][5]
	Local $bFailed = False
	Local $sFailMsg = ""
	For $i = 0 To UBound($aActions) - 1
		Local $sAction = $aActions[$i]
		Local $sType = StringLower(StringStripWS(IniRead($sIni, $sAction, "Type", "copy"), 3))
		If $sType = "bytes" Then
			Local $sBToRaw = IniRead($sIni, $sAction, "To", "")
			If StringStripWS($sBToRaw, 3) = "" Then
				$bFailed = True
				$sFailMsg = "Patch action " & $sAction & " is missing To."
				ExitLoop
			EndIf
			Local $sBDst = _TopazExpandTarget($sBToRaw, $aInst, $aProduct)
			If StringInStr($sBDst, "{") > 0 Or Not StringRegExp($sBDst, "^[A-Za-z]:\\") Then
				$bFailed = True
				$sFailMsg = "Patch action " & $sAction & " has an invalid target path: " & $sBDst
				ExitLoop
			EndIf
			If StringInStr(FileGetAttrib($sBDst), "D") > 0 Then
				$bFailed = True
				$sFailMsg = "Patch target is a folder: " & $sBDst
				ExitLoop
			EndIf
			If Not FileExists($sBDst) Then
				If IniRead($sIni, $sAction, "Optional", "0") = "1" Then
					_TopazLog("SKIPPED optional action " & $sAction & " (target missing): " & $sBDst)
					ContinueLoop
				EndIf
				$bFailed = True
				$sFailMsg = "Patch target is missing: " & $sBDst
				ExitLoop
			EndIf
			Local $sBExpect = StringLower(StringStripWS(IniRead($sIni, $sAction, "ExpectSha256", ""), 3))
			If $sBExpect = "" Then
				$bFailed = True
				$sFailMsg = "Patch action " & $sAction & " needs ExpectSha256 for a bytes patch."
				ExitLoop
			EndIf
			Local $sBHash = _TopazSHA256($sBDst)
			If $sBHash = "" Or $sBHash <> $sBExpect Then
				$bFailed = True
				$sFailMsg = "The file does not match the expected build: " & $sBDst
				ExitLoop
			EndIf
			Local $sBMode = StringLower(StringStripWS(IniRead($sIni, $sAction, "Mode", "offset"), 3))
			If $sBMode <> "offset" Then
				$bFailed = True
				$sFailMsg = "Unsupported bytes action mode in " & $sAction & ": " & $sBMode
				ExitLoop
			EndIf
			Local $sBOffsetRaw = StringStripWS(IniRead($sIni, $sAction, "Offset", ""), 3)
			If StringRegExp($sBOffsetRaw, "^(0x[0-9A-Fa-f]+|\d+)$") <> 1 Then
				$bFailed = True
				$sFailMsg = "Patch action " & $sAction & " has an invalid Offset."
				ExitLoop
			EndIf
			Local $iBOffset = Number($sBOffsetRaw)
			Local $sBFind = _TopazCleanHex(IniRead($sIni, $sAction, "Find", ""))
			Local $sBReplace = _TopazCleanHex(IniRead($sIni, $sAction, "Replace", ""))
			If $sBFind = "" Or $sBReplace = "" Then
				$bFailed = True
				$sFailMsg = "Patch action " & $sAction & " needs Find and Replace hex bytes."
				ExitLoop
			EndIf
			If StringLen($sBFind) <> StringLen($sBReplace) Then
				$bFailed = True
				$sFailMsg = "Patch action " & $sAction & " must replace the same number of bytes it finds."
				ExitLoop
			EndIf
			Local $hBRead = FileOpen($sBDst, $FO_READ + $FO_BINARY)
			If $hBRead = -1 Then
				$bFailed = True
				$sFailMsg = "Could not read " & $sBDst & "."
				ExitLoop
			EndIf
			Local $bBData = FileRead($hBRead)
			FileClose($hBRead)
			Local $iBFindLen = StringLen($sBFind) / 2
			If $iBOffset < 0 Or $iBOffset + $iBFindLen > BinaryLen($bBData) Then
				$bFailed = True
				$sFailMsg = "Patch action " & $sAction & " points outside " & $sBDst & "."
				ExitLoop
			EndIf
			If BinaryMid($bBData, $iBOffset + 1, $iBFindLen) <> Binary("0x" & $sBFind) Then
				$bFailed = True
				$sFailMsg = "Unexpected bytes at offset " & $sBOffsetRaw & " in " & $sBDst & "."
				ExitLoop
			EndIf
			Local $bBNew = BinaryMid($bBData, 1, $iBOffset) & Binary("0x" & $sBReplace)
			If $iBOffset + $iBFindLen < BinaryLen($bBData) Then
				$bBNew &= BinaryMid($bBData, $iBOffset + $iBFindLen + 1, BinaryLen($bBData) - ($iBOffset + $iBFindLen))
			EndIf
			If BinaryLen($bBNew) <> BinaryLen($bBData) Then
				$bFailed = True
				$sFailMsg = "The bytes patch for " & $sBDst & " changed the file length."
				ExitLoop
			EndIf
			Local $sBBakDir = _TopazRootDir() & "\backups\" & $sId & "\" & $sStamp
			If Not FileExists($sBBakDir) Then DirCreate($sBBakDir)
			Local $sBBak = $sBBakDir & "\" & ($i + 1) & "_" & StringRegExpReplace($sBDst, "^.*\\", "")
			If FileExists($sBBak) Then FileDelete($sBBak)
			If Not FileCopy($sBDst, $sBBak, $FC_OVERWRITE) Then
				$bFailed = True
				$sFailMsg = "Could not back up " & $sBDst & "."
				ExitLoop
			EndIf
			Local $sBOrigHash = _TopazSHA256($sBBak)
			FileSetAttrib($sBDst, "-R")
			Local $hBWrite = FileOpen($sBDst, $FO_OVERWRITE + $FO_BINARY)
			If $hBWrite = -1 Then
				$bFailed = True
				$sFailMsg = "Could not write " & $sBDst & "."
				ExitLoop
			EndIf
			FileWrite($hBWrite, $bBNew)
			FileClose($hBWrite)
			Local $sBWriteHash = _TopazSHA256($sBDst)
			Local $sBWantHash = _TopazHashData($bBNew)
			If $sBWriteHash = "" Or $sBWantHash = "" Or $sBWriteHash <> $sBWantHash Then
				FileCopy($sBBak, $sBDst, $FC_OVERWRITE)
				$bFailed = True
				$sFailMsg = "Verification failed after writing " & $sBDst & "."
				ExitLoop
			EndIf
			Local $iBRow = UBound($aRecords)
			ReDim $aRecords[$iBRow + 1][5]
			$aRecords[$iBRow][0] = $sBDst
			$aRecords[$iBRow][1] = $sBBak
			$aRecords[$iBRow][2] = True
			$aRecords[$iBRow][3] = $sBWriteHash
			$aRecords[$iBRow][4] = $sBOrigHash
			_TopazLog("PATCHED BYTES: " & $sBDst & " @ " & $sBOffsetRaw)
			ContinueLoop
		EndIf
		If $sType <> "copy" Then
			$bFailed = True
			$sFailMsg = "Unsupported patch action type in " & $sAction & ": " & $sType
			ExitLoop
		EndIf
		Local $sFromRaw = _TopazNormPath(IniRead($sIni, $sAction, "From", ""))
		Local $sToRaw = IniRead($sIni, $sAction, "To", "")
		If $sFromRaw = "" Or StringStripWS($sToRaw, 3) = "" Then
			$bFailed = True
			$sFailMsg = "Patch action " & $sAction & " is missing From or To."
			ExitLoop
		EndIf
		If StringRegExp($sFromRaw, "(^|\\)\.\.(\\|$)") Or StringRegExp($sFromRaw, "^[A-Za-z]:") Or StringLeft($sFromRaw, 1) = "\" Then
			$bFailed = True
			$sFailMsg = "Patch action " & $sAction & " has an invalid source path."
			ExitLoop
		EndIf
		Local $sSrc = $sPackDir & "\" & $sFromRaw
		If Not FileExists($sSrc) Then
			$bFailed = True
			$sFailMsg = "Patch file is missing: " & $sFromRaw
			ExitLoop
		EndIf
		If StringInStr(FileGetAttrib($sSrc), "D") > 0 Then
			$bFailed = True
			$sFailMsg = "Patch source is a folder: " & $sFromRaw
			ExitLoop
		EndIf
		Local $sDst = _TopazExpandTarget($sToRaw, $aInst, $aProduct)
		If StringInStr($sDst, "{") > 0 Or Not StringRegExp($sDst, "^[A-Za-z]:\\") Then
			$bFailed = True
			$sFailMsg = "Patch action " & $sAction & " has an invalid target path: " & $sDst
			ExitLoop
		EndIf
		If StringInStr(FileGetAttrib($sDst), "D") > 0 Then
			$bFailed = True
			$sFailMsg = "Patch target is a folder: " & $sDst
			ExitLoop
		EndIf
		Local $sDir = StringRegExpReplace($sDst, "\\[^\\]+$", "")
		If $sDir <> "" And Not FileExists($sDir) Then DirCreate($sDir)

		Local $bExisted = FileExists($sDst)
		Local $sBak = ""
		Local $sOrigHash = ""
		If $bExisted Then
			Local $sBakDir = _TopazRootDir() & "\backups\" & $sId & "\" & $sStamp
			If Not FileExists($sBakDir) Then DirCreate($sBakDir)
			$sBak = $sBakDir & "\" & ($i + 1) & "_" & StringRegExpReplace($sDst, "^.*\\", "")
			If FileExists($sBak) Then FileDelete($sBak)
			If Not FileCopy($sDst, $sBak, $FC_OVERWRITE) Then
				$bFailed = True
				$sFailMsg = "Could not back up " & $sDst & "."
				ExitLoop
			EndIf
			$sOrigHash = _TopazSHA256($sBak)
		EndIf
		If FileExists($sDst) Then FileSetAttrib($sDst, "-R")
		If Not FileCopy($sSrc, $sDst, $FC_OVERWRITE) Then
			If $bExisted Then FileCopy($sBak, $sDst, $FC_OVERWRITE)
			$bFailed = True
			$sFailMsg = "Could not write " & $sDst & "."
			ExitLoop
		EndIf
		Local $sHash = _TopazSHA256($sDst)
		If $sHash = "" Or $sHash <> _TopazSHA256($sSrc) Then
			If $bExisted Then
				FileCopy($sBak, $sDst, $FC_OVERWRITE)
			Else
				If FileExists($sDst) Then FileDelete($sDst)
			EndIf
			$bFailed = True
			$sFailMsg = "Verification failed after writing " & $sDst & "."
			ExitLoop
		EndIf
		Local $iRow = UBound($aRecords)
		ReDim $aRecords[$iRow + 1][5]
		$aRecords[$iRow][0] = $sDst
		$aRecords[$iRow][1] = $sBak
		$aRecords[$iRow][2] = $bExisted
		$aRecords[$iRow][3] = $sHash
		$aRecords[$iRow][4] = $sOrigHash
		_TopazLog("PATCHED: " & $sDst)
	Next
	If $bFailed Then
		_TopazRollbackRecords($aRecords, UBound($aRecords))
		$aOut[1] = $sFailMsg
		_TopazLog("FAILED: " & $sFailMsg)
		Return $aOut
	EndIf

	Local $sState = _TopazStateFile()
	Local $sSection = "TopazPatch." & $sId
	IniDelete($sState, $sSection)
	IniWrite($sState, $sSection, "Name", $aProduct[1])
	IniWrite($sState, $sSection, "Version", $aInst[1])
	IniWrite($sState, $sSection, "PackName", $aPack[2])
	IniWrite($sState, $sSection, "PackVersion", $aPack[3])
	IniWrite($sState, $sSection, "PackHash", $sPackHash)
	IniWrite($sState, $sSection, "PackPath", $sPackDir)
	IniWrite($sState, $sSection, "Applied", _TopazTimestamp())
	IniWrite($sState, $sSection, "ActionCount", String(UBound($aRecords)))
	For $n = 1 To UBound($aRecords)
		IniWrite($sState, $sSection, "File" & $n, $aRecords[$n - 1][0])
		IniWrite($sState, $sSection, "Backup" & $n, $aRecords[$n - 1][1])
		IniWrite($sState, $sSection, "Existed" & $n, $aRecords[$n - 1][2] ? "1" : "0")
		IniWrite($sState, $sSection, "Hash" & $n, $aRecords[$n - 1][3])
		IniWrite($sState, $sSection, "OriginalHash" & $n, $aRecords[$n - 1][4])
	Next
	If IniRead($sState, $sSection, "ActionCount", "") <> String(UBound($aRecords)) Then
		_TopazRollbackRecords($aRecords, UBound($aRecords))
		IniDelete($sState, $sSection)
		$aOut[1] = "The patch state could not be written; the original files were restored."
		Return $aOut
	EndIf
	$aOut[0] = True
	$aOut[1] = "Applied the custom patch (" & UBound($aRecords) & " file(s))."
	$aOut[2] = $aPack[2]
	Return $aOut
EndFunc

; Returns [ok, message, detail].
Func _TopazRestore($aProduct)
	Local $aOut[3] = [False, "", ""]
	Local $sId = $aProduct[0]
	Local $sState = _TopazStateFile()
	Local $sSection = "TopazPatch." & $sId
	Local $iTotal = Number(IniRead($sState, $sSection, "ActionCount", "0"))
	If Not FileExists($sState) Or $iTotal <= 0 Then
		$aOut[0] = True
		$aOut[1] = "No custom patch is applied for this product."
		Return $aOut
	EndIf
	Local $sRunning = _TopazRunningProcess($aProduct)
	If $sRunning <> "" Then
		$aOut[1] = "Close " & $sRunning & " before restoring."
		Return $aOut
	EndIf
	Local $aPlan[0][4]
	For $n = 1 To $iTotal
		Local $sPath = IniRead($sState, $sSection, "File" & $n, "")
		Local $sBak = IniRead($sState, $sSection, "Backup" & $n, "")
		Local $bExisted = IniRead($sState, $sSection, "Existed" & $n, "0") = "1"
		Local $sOrigHash = IniRead($sState, $sSection, "OriginalHash" & $n, "")
		If $sPath = "" Then
			$aOut[1] = "The patch state is incomplete; restore was not started."
			Return $aOut
		EndIf
		If $bExisted And ($sBak = "" Or Not FileExists($sBak)) Then
			$aOut[1] = "The backup file is missing for " & $sPath & "; restore was not started."
			Return $aOut
		EndIf
		Local $iRow = UBound($aPlan)
		ReDim $aPlan[$iRow + 1][4]
		$aPlan[$iRow][0] = $sPath
		$aPlan[$iRow][1] = $sBak
		$aPlan[$iRow][2] = $bExisted
		$aPlan[$iRow][3] = $sOrigHash
	Next
	For $i = 0 To UBound($aPlan) - 1
		Local $sPath = $aPlan[$i][0]
		If $aPlan[$i][2] Then
			Local $sDir = StringRegExpReplace($sPath, "\\[^\\]+$", "")
			If $sDir <> "" And Not FileExists($sDir) Then DirCreate($sDir)
			If FileExists($sPath) Then FileSetAttrib($sPath, "-R")
			If Not FileCopy($aPlan[$i][1], $sPath, $FC_OVERWRITE) Then
				$aOut[1] = "Could not restore " & $sPath & "."
				Return $aOut
			EndIf
			If $aPlan[$i][3] <> "" And _TopazSHA256($sPath) <> $aPlan[$i][3] Then
				$aOut[1] = "The restored file did not verify: " & $sPath
				Return $aOut
			EndIf
		Else
			If FileExists($sPath) Then
				FileSetAttrib($sPath, "-R")
				If Not FileDelete($sPath) Then
					$aOut[1] = "Could not remove " & $sPath & "."
					Return $aOut
				EndIf
			EndIf
		EndIf
	Next
	IniDelete($sState, $sSection)
	$aOut[0] = True
	$aOut[1] = "Restored " & UBound($aPlan) & " file(s) from the patch backup."
	Return $aOut
EndFunc

; ---------------------------------------------------------------------------
; JSON
; ---------------------------------------------------------------------------

Func _TopazProductJson($aProduct, $aInst, $aPack)
	Local $sId = $aProduct[0]
	Local $sState = "Not installed"
	Local $aPatch = _TopazPatchInfo($sId)
	If $aInst[0] Then $sState = $aPatch[0]
	Local $bInstalled = $aInst[0]
	Local $sPatch = '{"state":"' & _TopazJsonEscape($sState) & '","verified":' & $aPatch[1] & _
			',"total":' & $aPatch[2] & ',"applied":"' & _TopazJsonEscape($aPatch[3]) & '"' & _
			',"applied_pack_name":"' & _TopazJsonEscape($aPatch[4]) & '"' & _
			',"applied_pack_version":"' & _TopazJsonEscape($aPatch[5]) & '"' & _
			',"pack_available":' & _TopazJsonBool($aPack[0]) & _
			',"pack_version":"' & _TopazJsonEscape($aPack[3]) & '"' & _
			',"pack_name":"' & _TopazJsonEscape($aPack[2]) & '"' & _
			',"pack_path":"' & _TopazJsonEscape($aPack[1]) & '"}'
	Return '{"id":"' & _TopazJsonEscape($sId) & '","name":"' & _TopazJsonEscape($aProduct[1]) & '"' & _
			',"installed":' & _TopazJsonBool($bInstalled) & _
			',"version":"' & _TopazJsonEscape($aInst[1]) & '"' & _
			',"file_version":"' & _TopazJsonEscape($aInst[2]) & '"' & _
			',"install_path":"' & _TopazJsonEscape($aInst[3]) & '"' & _
			',"exe_path":"' & _TopazJsonEscape($aInst[4]) & '"' & _
			',"models_path":"' & _TopazJsonEscape($aInst[5]) & '"' & _
			',"data_path":"' & _TopazJsonEscape($aInst[6]) & '"' & _
			',"patch":' & $sPatch & ',"downloads":' & _TopazDownloadsJson($sId) & _
			',"models":' & _TopazModelsJson($sId, $aInst, $bInstalled) & '}'
EndFunc

Func _TopazStatusJson()
	Local $aProducts = _TopazLoadProducts()
	Local $sCatalog = _TopazRootDir() & "\catalog.ini"
	Local $bCatalog = FileExists($sCatalog)
	Local $sItems = "", $iInstalled = 0
	For $i = 0 To UBound($aProducts) - 1
		Local $aProduct = _TopazProductRow($aProducts, $i)
		Local $aInst = _TopazDetectProduct($aProduct)
		Local $aPack[5] = [False, "", "", "", ""]
		If $aInst[0] Then $aPack = _TopazFindPack($aProduct[0], $aInst[1], $aInst[2])
		If $aInst[0] Then $iInstalled += 1
		If $i > 0 Then $sItems &= ","
		$sItems &= _TopazProductJson($aProduct, $aInst, $aPack)
	Next
	Local $sMessage
	If Not $bCatalog Then
		$sMessage = "The Topaz catalogue was not found."
	ElseIf UBound($aProducts) = 0 Then
		$sMessage = "No Topaz products are defined in catalog.ini."
	ElseIf $iInstalled = 0 Then
		$sMessage = "No installed Topaz products were found."
	Else
		$sMessage = $iInstalled & " installed Topaz product(s) found."
	EndIf
	Return '{"schema":1,"done":true,"ok":' & _TopazJsonBool($bCatalog) & ',"phase":"DONE"' & _
			',"topaz_dir":"' & _TopazJsonEscape(_TopazRootDir()) & '"' & _
			',"catalog_found":' & _TopazJsonBool($bCatalog) & _
			',"installed_count":' & $iInstalled & _
			',"message":"' & _TopazJsonEscape($sMessage) & '","products":[' & $sItems & ']}'
EndFunc

Func _TopazActionResultJson($sAction, $sProductId, $bOk, $sMessage, $sDetail, $sModelId = "")
	Local $sModel = ""
	If $sModelId <> "" Then $sModel = ',"model":"' & _TopazJsonEscape($sModelId) & '"'
	Return '{"done":true,"ok":' & _TopazJsonBool($bOk) & _
			',"phase":"' & ($bOk ? "DONE" : "FAILED") & '"' & _
			',"action":"' & _TopazJsonEscape($sAction) & '"' & _
			',"product":"' & _TopazJsonEscape($sProductId) & '"' & _
			$sModel & _
			',"message":"' & _TopazJsonEscape($sMessage) & '"' & _
			',"detail":"' & _TopazJsonEscape($sDetail) & '"' & _
			',"status":' & _TopazStatusJson() & '}'
EndFunc

; ---------------------------------------------------------------------------
; CLI (called from ui-cli.au3)
; ---------------------------------------------------------------------------

Func _TopazCliStatus($sOutFile)
	$g_sTopazLogFile = $sOutFile & ".log"
	FileDelete($g_sTopazLogFile)
	_TopazWriteText($sOutFile, _TopazStatusJson())
	Return 0
EndFunc

Func _TopazCliPatch($sId, $sOutFile)
	$g_sTopazLogFile = $sOutFile & ".log"
	FileDelete($g_sTopazLogFile)
	$g_sTopazLogFile = $sOutFile & ".log"
	Local $sIdNorm = StringLower(StringStripWS($sId, 3))
	If Not _TopazSafeId($sIdNorm) Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("patch", $sId, False, "Invalid Topaz product id.", ""))
		Return 2
	EndIf
	Local $aProducts = _TopazLoadProducts()
	Local $i = _TopazFindProductIndex($aProducts, $sIdNorm)
	If $i < 0 Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("patch", $sIdNorm, False, "Unknown Topaz product.", ""))
		Return 2
	EndIf
	Local $aProduct = _TopazProductRow($aProducts, $i)
	Local $aInst = _TopazDetectProduct($aProduct)
	If Not $aInst[0] Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("patch", $sIdNorm, False, $aProduct[1] & " is not installed.", "Install the product first."))
		Return 2
	EndIf
	Local $aPack = _TopazFindPack($sIdNorm, $aInst[1], $aInst[2])
	If Not $aPack[0] Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("patch", $sIdNorm, False, _
				"No custom patch pack matches " & $aProduct[1] & " " & $aInst[1] & ".", _
				"Add a pack under Topaz\patches\" & $sIdNorm & "\."))
		Return 2
	EndIf
	_TopazLog("Applying patch pack " & $aPack[1] & " to " & $aProduct[1] & " " & $aInst[1])
	Local $aResult = _TopazApplyPack($aProduct, $aInst, $aPack)
	_TopazWriteText($sOutFile, _TopazActionResultJson("patch", $sIdNorm, $aResult[0], $aResult[1], $aResult[2]))
	If $aResult[0] Then Return 0
	Return 2
EndFunc

Func _TopazCliRestore($sId, $sOutFile)
	$g_sTopazLogFile = $sOutFile & ".log"
	FileDelete($g_sTopazLogFile)
	Local $sIdNorm = StringLower(StringStripWS($sId, 3))
	If Not _TopazSafeId($sIdNorm) Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("restore", $sId, False, "Invalid Topaz product id.", ""))
		Return 2
	EndIf
	Local $aProducts = _TopazLoadProducts()
	Local $i = _TopazFindProductIndex($aProducts, $sIdNorm)
	If $i < 0 Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("restore", $sIdNorm, False, "Unknown Topaz product.", ""))
		Return 2
	EndIf
	Local $aProduct = _TopazProductRow($aProducts, $i)
	Local $aResult = _TopazRestore($aProduct)
	_TopazWriteText($sOutFile, _TopazActionResultJson("restore", $sIdNorm, $aResult[0], $aResult[1], $aResult[2]))
	If $aResult[0] Then Return 0
	Return 2
EndFunc

; Returns [ok, message, detail]. Validates the installer and runs msiexec.
Func _TopazRunInstaller($aProduct, $sInstaller, $sStatusFile = "")
	Local $aOut[3] = [False, "", ""]
	Local $sIdNorm = $aProduct[0]
	If Not FileExists($sInstaller) Then
		$aOut[1] = "The installer file was not found."
		$aOut[2] = $sInstaller
		Return $aOut
	EndIf
	Local $sExt = StringLower(StringRegExpReplace($sInstaller, "^.*\.", ""))
	If $sExt <> "msi" Then
		$aOut[1] = "Only Topaz .msi installers can be installed unattended."
		$aOut[2] = $sInstaller
		Return $aOut
	EndIf
	Local $sRunning = _TopazRunningProcess($aProduct)
	If $sRunning <> "" Then
		$aOut[1] = "Close " & $sRunning & " before installing."
		Return $aOut
	EndIf
	If Not IsAdmin() Then
		$aOut[1] = "Administrator rights are required to install Topaz apps."
		Return $aOut
	EndIf
	Local $sLogDir = _TopazRootDir() & "\logs"
	If Not FileExists($sLogDir) Then DirCreate($sLogDir)
	Local $sLog = $sLogDir & "\topaz-install-" & $sIdNorm & ".log"
	_TopazLog("Installing " & $aProduct[1] & " from " & $sInstaller)
	_TopazWriteProgress($sStatusFile, "INSTALL", "Installing " & $aProduct[1] & "...", $sInstaller)
	Local $iExit = RunWait('msiexec.exe /i "' & $sInstaller & '" /qn /norestart /l*v "' & $sLog & '"', "", @SW_HIDE)
	If $iExit <> 0 And $iExit <> 3010 Then
		$aOut[1] = "The Topaz installer exited with code " & $iExit & "."
		$aOut[2] = $sLog
		Return $aOut
	EndIf
	_TopazWriteProgress($sStatusFile, "INSTALL", "Waiting for " & $aProduct[1] & " to appear...", $sLog)
	Local $aInst = _TopazDetectProduct($aProduct)
	For $t = 1 To 20
		If $aInst[0] Then ExitLoop
		Sleep(500)
		$aInst = _TopazDetectProduct($aProduct)
	Next
	If Not $aInst[0] Then
		$aOut[1] = "The installer finished, but " & $aProduct[1] & " was not detected."
		$aOut[2] = $sLog
		Return $aOut
	EndIf
	Local $sMessage = "Installed " & $aProduct[1]
	If $aInst[1] <> "" Then $sMessage &= " " & $aInst[1]
	$sMessage &= "."
	$aOut[0] = True
	$aOut[1] = $sMessage
	$aOut[2] = $sLog
	Return $aOut
EndFunc

Func _TopazCliInstall($sId, $sInstaller, $sOutFile)
	$g_sTopazLogFile = $sOutFile & ".log"
	FileDelete($g_sTopazLogFile)
	Local $sIdNorm = StringLower(StringStripWS($sId, 3))
	If Not _TopazSafeId($sIdNorm) Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("install", $sId, False, "Invalid Topaz product id.", ""))
		Return 2
	EndIf
	Local $aProducts = _TopazLoadProducts()
	Local $i = _TopazFindProductIndex($aProducts, $sIdNorm)
	If $i < 0 Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("install", $sIdNorm, False, "Unknown Topaz product.", ""))
		Return 2
	EndIf
	Local $aProduct = _TopazProductRow($aProducts, $i)
	Local $aResult = _TopazRunInstaller($aProduct, $sInstaller, $sOutFile)
	_TopazWriteText($sOutFile, _TopazActionResultJson("install", $sIdNorm, $aResult[0], $aResult[1], $aResult[2]))
	If $aResult[0] Then Return 0
	Return 2
EndFunc

Func _TopazCliDownloadInstall($sId, $sVersion, $sOutFile)
	$g_sTopazLogFile = $sOutFile & ".log"
	FileDelete($g_sTopazLogFile)
	Local $sIdNorm = StringLower(StringStripWS($sId, 3))
	If Not _TopazSafeId($sIdNorm) Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-install", $sId, False, "Invalid Topaz product id.", ""))
		Return 2
	EndIf
	Local $aProducts = _TopazLoadProducts()
	Local $i = _TopazFindProductIndex($aProducts, $sIdNorm)
	If $i < 0 Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-install", $sIdNorm, False, "Unknown Topaz product.", ""))
		Return 2
	EndIf
	Local $aProduct = _TopazProductRow($aProducts, $i)
	Local $aDownloads = _TopazLoadDownloads()
	Local $iDownload = _TopazFindDownloadIndex($aDownloads, $sIdNorm, $sVersion)
	If $iDownload < 0 Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-install", $sIdNorm, False, _
				"No Topaz installer source is configured for version " & $sVersion & ".", ""))
		Return 2
	EndIf
	Local $aDownload = _TopazDownloadRow($aDownloads, $iDownload)
	Local $aDl = _TopazDownloadFile($aDownload, $sOutFile, $aProduct[1])
	If Not $aDl[0] Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-install", $sIdNorm, False, $aDl[2], ""))
		Return 2
	EndIf
	_TopazLog($aDl[2] & " " & $aDl[1])
	Local $aInstall = _TopazRunInstaller($aProduct, $aDl[1], $sOutFile)
	If Not $aInstall[0] Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-install", $sIdNorm, False, $aInstall[1], $aInstall[2]))
		Return 2
	EndIf
	_TopazWriteText($sOutFile, _TopazActionResultJson("download-install", $sIdNorm, True, $aInstall[1], $aDl[1]))
	Return 0
EndFunc

Func _TopazCliDownloadModel($sId, $sModelId, $sOutFile)
	$g_sTopazLogFile = $sOutFile & ".log"
	FileDelete($g_sTopazLogFile)
	Local $sIdNorm = StringLower(StringStripWS($sId, 3))
	Local $sModelNorm = StringLower(StringStripWS($sModelId, 3))
	If Not _TopazSafeId($sIdNorm) Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-model", $sId, False, "Invalid Topaz product id.", "", $sModelNorm))
		Return 2
	EndIf
	If Not _TopazSafeId($sModelNorm) Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-model", $sIdNorm, False, "Invalid Topaz model id.", "", $sModelNorm))
		Return 2
	EndIf
	Local $aProducts = _TopazLoadProducts()
	Local $i = _TopazFindProductIndex($aProducts, $sIdNorm)
	If $i < 0 Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-model", $sIdNorm, False, "Unknown Topaz product.", "", $sModelNorm))
		Return 2
	EndIf
	Local $aProduct = _TopazProductRow($aProducts, $i)
	Local $aInst = _TopazDetectProduct($aProduct)
	If Not $aInst[0] Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-model", $sIdNorm, False, _
				$aProduct[1] & " is not installed.", "Install the product first.", $sModelNorm))
		Return 2
	EndIf
	Local $aModels = _TopazLoadModels()
	Local $iModel = _TopazFindModelIndex($aModels, $sModelNorm, $sIdNorm)
	If $iModel < 0 Then
		_TopazWriteText($sOutFile, _TopazActionResultJson("download-model", $sIdNorm, False, _
				"No model source is configured for " & $sModelNorm & ".", "", $sModelNorm))
		Return 2
	EndIf
	Local $aModel = _TopazModelRow($aModels, $iModel)
	_TopazLog("Downloading model " & $sModelNorm & " for " & $aProduct[1] & " " & $aInst[1])
	Local $aResult = _TopazModelDownload($aProduct, $aInst, $aModel, $sOutFile)
	_TopazWriteText($sOutFile, _TopazActionResultJson("download-model", $sIdNorm, $aResult[0], $aResult[1], $aResult[2], $sModelNorm))
	If $aResult[0] Then Return 0
	Return 2
EndFunc
