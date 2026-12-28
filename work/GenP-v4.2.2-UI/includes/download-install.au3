#include-once
; GenP-Auto engine module: manifest, OVD download, installer-set completion, silent install and cleanup.
; Moved 1:1 from the former monolith; behavior unchanged.

Global $g_sDlLastInstallError = ""
Global $g_sDlDirectManifestBase = "https://ccmdls.adobe.com"
Global $g_sDlDirectProductUrl = "https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v6/products/all?_type=xml&channel=ccm&channel=sti&platform=win64,win32&productType=Desktop"

Func _DlInstallPrepErrorText()
	Local $sError = $g_sDlLastInstallError
	If $sError = "" Then $sError = "The Adobe application data or installer set could not be prepared."
	Return $sError
EndFunc

Func _DlComError()
	$g_bComError = True
EndFunc

Func _ManifestWriteError($sOutTsv, $sMessage)
	Local $h = FileOpen($sOutTsv & ".error", $FO_OVERWRITE)
	If $h <> -1 Then
		FileWrite($h, $sMessage)
		FileClose($h)
	EndIf
	Return 1
EndFunc

Func _ManifestTsvSafe($sText)
	Return StringReplace(StringReplace(StringReplace($sText, @TAB, " "), @CR, " "), @LF, " ")
EndFunc

Func _ManifestParseFile($sXmlPath, $sOutTsv)
	FileDelete($sOutTsv)
	FileDelete($sOutTsv & ".error")
	If Not FileExists($sXmlPath) Then Return _ManifestWriteError($sOutTsv, "Manifest file not found.")
	Local $oXml = ObjCreate("MSXML2.DOMDocument.6.0")
	If Not IsObj($oXml) Then $oXml = ObjCreate("MSXML2.DOMDocument")
	If Not IsObj($oXml) Then Return _ManifestWriteError($sOutTsv, "MSXML is not available.")
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oXml.async = False
	$oXml.resolveExternals = False
	$oXml.validateOnParse = False
	Local $bLoaded = $oXml.load($sXmlPath)
	If $g_bComError Or Not $bLoaded Then Return _ManifestWriteError($sOutTsv, "The manifest XML could not be parsed.")
	Return _ManifestWriteTsvFromDoc($oXml, $sOutTsv)
EndFunc

Func _ManifestFetchToTsv($sOutTsv)
	FileDelete($sOutTsv)
	FileDelete($sOutTsv & ".error")
	Local $oHttp = ObjCreate("WinHttp.WinHttpRequest.5.1")
	If Not IsObj($oHttp) Then Return _ManifestWriteError($sOutTsv, "WinHTTP is not available on this system.")
	Local $sUrl = "https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v6/products/all?_type=xml&channel=ccm&channel=sti&platform=win64&productType=Desktop"
	Local $sFg = "fg="
	Local $sChars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	For $i = 1 To 26
		$sFg &= StringMid($sChars, Random(1, StringLen($sChars), 1), 1)
	Next
	$sFg &= "======"
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oHttp.SetTimeouts(10000, 10000, 30000, 120000)
	$oHttp.Open("GET", $sUrl, False)
	$oHttp.SetRequestHeader("X-Adobe-App-Id", "accc-apps-panel-desktop")
	$oHttp.SetRequestHeader("User-Agent", "Adobe Application Manager 2.0")
	$oHttp.SetRequestHeader("X-Api-Key", "CC_HD_ESD_1_0")
	$oHttp.SetRequestHeader("Cookie", $sFg)
	$oHttp.SetRequestHeader("Accept-Encoding", "identity")
	$oHttp.Send()
	If $g_bComError Then Return _ManifestWriteError($sOutTsv, "Could not connect to Adobe's servers. Check the internet connection, VPN, proxy, or firewall.")
	Local $iStatus = $oHttp.Status
	If $iStatus <> 200 Then Return _ManifestWriteError($sOutTsv, "Adobe returned HTTP " & $iStatus & " for the product manifest.")
	Local $sXml = $oHttp.ResponseText
	If StringStripWS($sXml, 3) = "" Then Return _ManifestWriteError($sOutTsv, "Adobe returned an empty product manifest.")
	If StringLeft(StringStripWS($sXml, 1), 1) <> "<" Then Return _ManifestWriteError($sOutTsv, "Adobe did not return XML. A proxy, VPN, or block page may be interfering.")
	Local $oXml = ObjCreate("MSXML2.DOMDocument.6.0")
	If Not IsObj($oXml) Then $oXml = ObjCreate("MSXML2.DOMDocument")
	If Not IsObj($oXml) Then Return _ManifestWriteError($sOutTsv, "MSXML is not available.")
	$g_bComError = False
	$oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oXml.async = False
	$oXml.resolveExternals = False
	$oXml.validateOnParse = False
	Local $bLoaded = $oXml.loadXML($sXml)
	If $g_bComError Or Not $bLoaded Then Return _ManifestWriteError($sOutTsv, "Adobe's product manifest could not be parsed.")
	Return _ManifestWriteTsvFromDoc($oXml, $sOutTsv)
EndFunc

Func _ManifestWriteTsvFromDoc($oXml, $sOutTsv)
	Local $oProducts = $oXml.selectNodes("/response/channels/channel/products/product")
	If Not IsObj($oProducts) Then Return _ManifestWriteError($sOutTsv, "The manifest contained no products.")
	If $oProducts.length = 0 Then $oProducts = $oXml.selectNodes("//channels/channel/products/product")
	If Not IsObj($oProducts) Or $oProducts.length = 0 Then Return _ManifestWriteError($sOutTsv, "The manifest contained no products.")
	Local $mVers = ObjCreate("Scripting.Dictionary")
	Local $mNames = ObjCreate("Scripting.Dictionary")
	If Not IsObj($mVers) Or Not IsObj($mNames) Then Return _ManifestWriteError($sOutTsv, "Could not create the app list cache.")
	For $i = 0 To $oProducts.length - 1
		Local $oProd = $oProducts.item($i)
		Local $sSap = $oProd.getAttribute("id")
		Local $sVer = $oProd.getAttribute("version")
		If $sSap = "" Or $sVer = "" Then ContinueLoop
		Local $oPlats = $oProd.selectNodes("platforms/platform")
		Local $bOk = False
		For $j = 0 To $oPlats.length - 1
			Local $oPlat = $oPlats.item($j)
			Local $sPf = $oPlat.getAttribute("id")
			If $sPf <> "win64" And $sPf <> "win32" Then ContinueLoop
			Local $oLsNodes = $oPlat.selectNodes("languageSet")
			If $oLsNodes.length = 0 Then ContinueLoop
			Local $oLs = $oLsNodes.item(0)
			Local $sGuid = $oLs.getAttribute("buildGuid")
			If IsKeyword($sGuid) Then $sGuid = ""
			Local $sManUrl = ""
			Local $oUrlNodes = $oLs.selectNodes("urls/manifestURL")
			If $oUrlNodes.length > 0 Then $sManUrl = $oUrlNodes.item(0).text
			; The embedded OVD only downloads products that expose a build GUID.
			; Creative Cloud (KCCC) has no build GUID and is installed through
			; Adobe's own installer. Acrobat (APRO) is handled by GenP-Auto's
			; direct manifest downloader.
			If $sGuid <> "" Or (StringUpper($sSap) = "APRO" And $sManUrl <> "") Then
				$bOk = True
				ExitLoop
			EndIf
		Next
		If Not $bOk Then ContinueLoop
		If Not $mVers.Exists($sSap) Then
			Local $oNameNodes = $oProd.selectNodes("displayName")
			Local $sName = $sSap
			If $oNameNodes.length > 0 Then $sName = $oNameNodes.item(0).text
			Local $mEmpty = ObjCreate("Scripting.Dictionary")
			$mVers.Item($sSap) = $mEmpty
			$mNames.Item($sSap) = $sName
		EndIf
		Local $oV = $mVers.Item($sSap)
		If Not $oV.Exists($sVer) Then $oV.Item($sVer) = True
	Next
	If $g_bComError Then Return _ManifestWriteError($sOutTsv, "The manifest could not be read completely.")
	If $mNames.Count = 0 Then Return _ManifestWriteError($sOutTsv, "No Windows product versions were found in the manifest.")
	Local $h = FileOpen($sOutTsv, $FO_OVERWRITE)
	If $h = -1 Then Return _ManifestWriteError($sOutTsv, "Could not write the app list cache.")
	Local $aKeys = $mNames.Keys()
	For $i = 0 To UBound($aKeys) - 1
		Local $sSap = $aKeys[$i]
		Local $aVers = $mVers.Item($sSap).Keys()
		$aVers = _DlSortVersionsDesc($aVers)
		FileWrite($h, $sSap & @TAB & _ManifestTsvSafe($mNames.Item($sSap)) & @TAB & _ArrayToString($aVers, ",") & @CRLF)
	Next
	FileClose($h)
	Return 0
EndFunc

Func _DlSortVersionsDesc($aVersions)
	Local $iN = UBound($aVersions)
	If $iN < 2 Then Return $aVersions
	For $i = 1 To $iN - 1
		Local $sKey = $aVersions[$i]
		Local $j = $i - 1
		While $j >= 0 And _DlVersionCompare($aVersions[$j], $sKey) < 0
			$aVersions[$j + 1] = $aVersions[$j]
			$j -= 1
		WEnd
		$aVersions[$j + 1] = $sKey
	Next
	Return $aVersions
EndFunc

Func _DlVersionCompare($sV1, $sV2)
	Local $a1 = StringSplit($sV1, ".")
	Local $a2 = StringSplit($sV2, ".")
	Local $iN = $a1[0]
	If $a2[0] > $iN Then $iN = $a2[0]
	For $i = 1 To $iN
		Local $i1 = 0, $i2 = 0
		If $i <= $a1[0] Then $i1 = Number($a1[$i])
		If $i <= $a2[0] Then $i2 = Number($a2[$i])
		If $i1 < $i2 Then Return -1
		If $i1 > $i2 Then Return 1
	Next
	Return 0
EndFunc

Func _DlFindIndex($aArray, $sValue)
	For $i = 0 To UBound($aArray) - 1
		If $aArray[$i] = $sValue Then Return $i
	Next
	Return -1
EndFunc

Func _DlDefaultLanguageCode()
	Local $m = ObjCreate("Scripting.Dictionary")
	If Not IsObj($m) Then Return "en_US"
	$m.Item("0407") = "de_DE"
	$m.Item("0807") = "de_DE"
	$m.Item("0C07") = "de_DE"
	$m.Item("1007") = "de_DE"
	$m.Item("1407") = "de_DE"
	$m.Item("0809") = "en_GB"
	$m.Item("040C") = "fr_FR"
	$m.Item("080C") = "fr_FR"
	$m.Item("0C0C") = "fr_FR"
	$m.Item("100C") = "fr_FR"
	$m.Item("140C") = "fr_FR"
	$m.Item("0C0A") = "es_ES"
	$m.Item("040A") = "es_ES"
	$m.Item("080A") = "es_ES"
	$m.Item("0410") = "it_IT"
	$m.Item("0810") = "it_IT"
	$m.Item("0413") = "nl_NL"
	$m.Item("0415") = "pl_PL"
	$m.Item("0416") = "pt_BR"
	$m.Item("0816") = "pt_BR"
	$m.Item("0411") = "ja_JP"
	$m.Item("0412") = "ko_KR"
	$m.Item("0804") = "zh_CN"
	$m.Item("0404") = "zh_TW"
	$m.Item("0C04") = "zh_TW"
	$m.Item("1004") = "zh_TW"
	$m.Item("0419") = "ru_RU"
	$m.Item("041D") = "sv_SE"
	$m.Item("041F") = "tr_TR"
	If $m.Exists(@OSLang) Then Return $m.Item(@OSLang)
	Return "en_US"
EndFunc

Func _DlSetStatus($sText)
	$g_sUiMessage = $sText
	If $g_bUiHeadless Then
		_UiWriteStatus()
		Return
	EndIf
	If $idDlStatus > 0 Then GUICtrlSetData($idDlStatus, StringLeft($sText, 400))
EndFunc

Func _DlSetLastResult($sText)
	If $idDlLastResult > 0 Then GUICtrlSetData($idDlLastResult, StringLeft($sText, 400))
EndFunc

Func _DlLog($sMessage)
	If $idLog > 0 Then LogWrite(1, $sMessage)
	If $idDlLastResult > 0 Then GUICtrlSetData($idDlLastResult, StringLeft($sMessage, 400))
EndFunc

Func _DlKillTree($iPid)
	If $iPid <= 0 Then Return
	RunWait(@ComSpec & ' /c taskkill /F /T /PID ' & $iPid & ' >nul 2>&1', "", @SW_HIDE)
EndFunc

Func _DlParseManifestTsv($sTsv)
	If Not IsObj($g_mDlVersions) Then $g_mDlVersions = ObjCreate("Scripting.Dictionary")
	If Not IsObj($g_mDlNames) Then $g_mDlNames = ObjCreate("Scripting.Dictionary")
	If Not IsObj($g_mDlVersions) Or Not IsObj($g_mDlNames) Then Return False
	$g_mDlVersions.RemoveAll()
	$g_mDlNames.RemoveAll()
	Local $sText = FileRead($sTsv)
	If @error Then Return False
	Local $aLines = StringSplit(StringReplace($sText, @CR, ""), @LF, 2)
	For $i = 0 To UBound($aLines) - 1
		Local $sLine = $aLines[$i]
		If StringStripWS($sLine, 3) = "" Then ContinueLoop
		Local $aParts = StringSplit($sLine, @TAB, 2)
		If UBound($aParts) < 3 Then ContinueLoop
		Local $sSap = StringStripWS($aParts[0], 3)
		If $sSap = "" Then ContinueLoop
		$g_mDlVersions.Item($sSap) = StringStripWS($aParts[2], 3)
		$g_mDlNames.Item($sSap) = $aParts[1]
	Next
	$g_bDlManifestLoaded = ($g_mDlVersions.Count > 0)
	Return $g_bDlManifestLoaded
EndFunc

Func _DlVersionListForSap($sSap)
	Local $aEmpty[0]
	If Not IsObj($g_mDlVersions) Then Return $aEmpty
	If Not $g_mDlVersions.Exists($sSap) Then Return $aEmpty
	Local $sVers = $g_mDlVersions.Item($sSap)
	If StringStripWS($sVers, 3) = "" Then Return $aEmpty
	Return StringSplit($sVers, ",", 2)
EndFunc

Func _DlLoadManifest($bForce = False)
	If $g_bDlManifestLoaded And Not $bForce Then Return True
	DirCreate($g_sOVD_DIR)
	Local $sTsv = $g_sOVD_DIR & "\apps.tsv"
	Local $sErr = $sTsv & ".error"
	FileDelete($sTsv)
	FileDelete($sErr)
	_DlSetStatus("Loading Adobe app list...")
	Local $iPid = Run('"' & @AutoItExe & '" -manifestfetch "' & $sTsv & '"', $g_sOVD_DIR, @SW_HIDE)
	If $iPid = 0 Then
		_DlSetStatus("Could not start the Adobe app list helper.")
		Return False
	EndIf
	Local $aPos = WinGetPos($MyhGUI)
	Local $iW = 430, $iH = 136
	Local $iX = 0, $iY = 0
	If IsArray($aPos) Then
		$iX = $aPos[0] + ($aPos[2] - $iW) / 2
		$iY = $aPos[1] + ($aPos[3] - $iH) / 2
	EndIf
	Local $hDlg = GUICreate("GenP-Auto - Adobe app list", $iW, $iH, $iX, $iY, BitOR($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST)
	Local $idLbl = GUICtrlCreateLabel("Fetching Adobe's live product manifest...", 16, 14, $iW - 32, 20)
	Local $idBar = GUICtrlCreateProgress(16, 42, $iW - 32, 18, $PBS_SMOOTH)
	Local $idCancel = GUICtrlCreateButton("Cancel", $iW - 116, $iH - 44, 100, 30)
	GUISetState(@SW_DISABLE, $MyhGUI)
	GUISetState(@SW_SHOW, $hDlg)
	Local $bCancelled = False, $iPulse = 0, $tUi = TimerInit()
	While ProcessExists($iPid)
		Local $iMsg = GUIGetMsg()
		If $iMsg = $GUI_EVENT_CLOSE Or $iMsg = $idCancel Then
			_DlKillTree($iPid)
			$bCancelled = True
			ExitLoop
		EndIf
		If TimerDiff($tUi) > 150 Then
			$iPulse = Mod($iPulse + 8, 100)
			GUICtrlSetData($idBar, $iPulse)
			$tUi = TimerInit()
		EndIf
		Sleep(40)
	WEnd
	GUISetState(@SW_ENABLE, $MyhGUI)
	GUIDelete($hDlg)
	WinActivate($MyhGUI)
	If $bCancelled Then
		_DlSetStatus("App list loading cancelled.")
		Return False
	EndIf
	If Not FileExists($sTsv) Then
		Local $sMsg = "The Adobe app list could not be loaded."
		If FileExists($sErr) Then $sMsg &= " " & StringStripWS(FileRead($sErr), 3)
		_DlSetStatus($sMsg)
		_DlLog($sMsg)
		Return False
	EndIf
	Local $bOk = _DlParseManifestTsv($sTsv)
	FileDelete($sTsv)
	FileDelete($sErr)
	If Not $bOk Then
		_DlSetStatus("The Adobe app list was empty or invalid.")
		Return False
	EndIf
	Return True
EndFunc

Func _DlFillVersionsForCurrentApp()
	If $idDlAppCombo <= 0 Or $idDlVersionCombo <= 0 Then Return False
	Local $sAppLabel = GUICtrlRead($idDlAppCombo)
	Local $iApp = _DlFindIndex($g_aDlAppNames, $sAppLabel)
	If $iApp < 0 Then Return False
	Local $sSap = $g_aDlAppSaps[$iApp]
	Local $aVers = _DlVersionListForSap($sSap)
	_GUICtrlComboBox_ResetContent($idDlVersionCombo)
	If UBound($aVers) = 0 Then
		GUICtrlSetData($idDlVersionCombo, "No versions available", "No versions available")
		_DlSetStatus("No downloadable versions were found for " & $sAppLabel & ".")
		Return False
	EndIf
	GUICtrlSetData($idDlVersionCombo, _ArrayToString($aVers, "|"), $aVers[0])
	_DlSetStatus($sAppLabel & ": " & UBound($aVers) & " version(s) available. Latest: " & $aVers[0])
	Return True
EndFunc

Func _DlOnAppSelectionChanged()
	If $idDlAppCombo <= 0 Then Return
	If Not $g_bDlManifestLoaded Then
		If Not _DlLoadManifest(False) Then Return
	EndIf
	_DlFillVersionsForCurrentApp()
EndFunc

Func _DlRefreshAppList()
	If _DlLoadManifest(True) Then _DlFillVersionsForCurrentApp()
EndFunc

Func _DlResolveSelection(ByRef $sSap, ByRef $sAppName, ByRef $sVersion, ByRef $sLangCode, ByRef $sLangLabel)
	If $idDlAppCombo <= 0 Or $idDlVersionCombo <= 0 Or $idDlLangCombo <= 0 Then Return False
	Local $sAppLabel = GUICtrlRead($idDlAppCombo)
	Local $iApp = _DlFindIndex($g_aDlAppNames, $sAppLabel)
	If $iApp < 0 Then
		_DlSetStatus("Select an app first.")
		Return False
	EndIf
	$sSap = $g_aDlAppSaps[$iApp]
	$sAppName = $sAppLabel
	If Not $g_bDlManifestLoaded Then
		If Not _DlLoadManifest(False) Then Return False
	EndIf
	Local $aVers = _DlVersionListForSap($sSap)
	If UBound($aVers) = 0 Then
		_DlFillVersionsForCurrentApp()
		_DlSetStatus("No downloadable versions were found for " & $sAppName & ".")
		Return False
	EndIf
	Local $sSelVer = GUICtrlRead($idDlVersionCombo)
	If $sSelVer = "" Or $sSelVer = "Latest available" Or $sSelVer = "No versions available" Or _DlFindIndex($aVers, $sSelVer) < 0 Then
		_DlFillVersionsForCurrentApp()
		$sSelVer = $aVers[0]
		_GUICtrlComboBox_SetCurSel($idDlVersionCombo, 0)
	EndIf
	If Not StringRegExp($sSelVer, "^[0-9A-Za-z._-]+$") Then
		_DlSetStatus("The selected version is not valid.")
		Return False
	EndIf
	$sVersion = $sSelVer
	Local $sLangSel = GUICtrlRead($idDlLangCombo)
	Local $iLang = _DlFindIndex($g_aDlLangNames, $sLangSel)
	If $iLang < 0 Then $iLang = _DlFindIndex($g_aDlLangCodes, "en_US")
	If $iLang < 0 Then $iLang = 0
	$sLangCode = $g_aDlLangCodes[$iLang]
	$sLangLabel = $g_aDlLangNames[$iLang]
	Return True
EndFunc

Func _DlTaskSetStep($sText)
	$g_sUiDetail = $sText
	If $g_bUiHeadless Then
		_UiWriteStatus()
		Return
	EndIf
	If $g_idDlTaskStep > 0 Then GUICtrlSetData($g_idDlTaskStep, StringLeft($sText, 110))
EndFunc

Func _DlTaskSetStage($sText)
	$g_sUiPhase = $sText
	If $g_bUiHeadless Then _UiWriteStatus()
EndFunc

Func _DlTaskAppendLog($sText)
	$g_sDlTaskLogText &= $sText
	If StringLen($g_sDlTaskLogText) > 24000 Then $g_sDlTaskLogText = StringRight($g_sDlTaskLogText, 18000)
	Local $sDetail = _DlDetailLogPath()
	If $g_bUiHeadless And $sDetail <> "" And $sText <> "" Then
		Local $hDetail = FileOpen($sDetail, BitOR($FO_APPEND, $FO_UTF8_NOBOM))
		If $hDetail <> -1 Then
			FileWrite($hDetail, $sText)
			FileClose($hDetail)
		EndIf
	EndIf
	If $g_idDlTaskLog > 0 Then
		GUICtrlSetData($g_idDlTaskLog, StringReplace($g_sDlTaskLogText, @CR, @LF))
		_GUICtrlEdit_Scroll($g_idDlTaskLog, 4)
	EndIf
EndFunc

Func _DlDetailLogPath()
	If $g_sUiLogFile = "" Then Return ""
	If StringRight($g_sUiLogFile, 4) = ".log" Then Return StringLeft($g_sUiLogFile, StringLen($g_sUiLogFile) - 4) & ".detail.log"
	Return $g_sUiLogFile & ".detail.log"
EndFunc

Func _DlTaskOpen($sTitle, $sStep)
	If $g_bUiHeadless Then
		$g_sUiMessage = $sStep
		$g_sUiDetail = $sStep
		_UiWriteStatus()
		Return
	EndIf
	Local $aPos = WinGetPos($MyhGUI)
	Local $iW = 600, $iH = 420
	Local $iX = 0, $iY = 0
	If IsArray($aPos) Then
		$iX = $aPos[0] + ($aPos[2] - $iW) / 2
		$iY = $aPos[1] + ($aPos[3] - $iH) / 2
	EndIf
	$g_iDlTaskDlg = GUICreate("GenP-Auto - " & $sTitle, $iW, $iH, $iX, $iY, BitOR($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST)
	GUISetBkColor($g_cUiBackground, $g_iDlTaskDlg)
	$g_idDlTaskTitle = GUICtrlCreateLabel($sTitle, 20, 14, $iW - 40, 24)
	GUICtrlSetFont($g_idDlTaskTitle, 11, 700, 0, "Segoe UI")
	$g_idDlTaskStep = GUICtrlCreateLabel($sStep, 20, 46, $iW - 40, 20)
	$g_idDlTaskBar = GUICtrlCreateProgress(20, 72, $iW - 40, 18, $PBS_SMOOTH)
	_UiStyleProgress($g_idDlTaskBar, $g_cUiAccent)
	$g_idDlTaskLog = GUICtrlCreateEdit("", 20, 100, $iW - 40, $iH - 178, BitOR($ES_READONLY, $ES_MULTILINE, $WS_VSCROLL, $ES_AUTOVSCROLL))
	GUICtrlSetFont($g_idDlTaskLog, 8, 400, 0, "Consolas")
	$g_idDlTaskCancel = GUICtrlCreateButton("Cancel", $iW - 140, $iH - 46, 120, 32)
	$g_sDlTaskLogText = ""
	GUISetState(@SW_DISABLE, $MyhGUI)
	GUISetState(@SW_SHOW, $g_iDlTaskDlg)
	WinActivate($g_iDlTaskDlg)
	_DlTaskSetStep($sStep)
EndFunc

Func _DlTaskClose()
	If $g_bUiHeadless Then Return
	If $g_iDlTaskDlg = 0 Then Return
	GUISetState(@SW_ENABLE, $MyhGUI)
	GUIDelete($g_iDlTaskDlg)
	$g_iDlTaskDlg = 0
	$g_idDlTaskTitle = 0
	$g_idDlTaskStep = 0
	$g_idDlTaskLog = 0
	$g_idDlTaskBar = 0
	$g_idDlTaskCancel = 0
	$g_sDlTaskLogText = ""
	WinActivate($MyhGUI)
EndFunc

Func _DlTaskFinish($sStep, $sSummary, $sManualSetup = "", $sManualDir = "", $bAutoClose = False, $sSapForManual = "", $sVersionForManual = "")
	If $g_bUiHeadless Then
		$g_sUiDetail = $sStep
		Local $sStepLower = StringLower($sStep)
		$g_bUiLastFinishOk = (StringLeft($sStepLower, 8) = "finished" Or $sStep = "Download complete" Or StringLeft($sStepLower, 18) = "migration finished")
		$g_bUiLastFinishDone = True
		If $sSummary <> "" Then $g_sUiMessage = $sSummary
		$g_sUiPhase = ($g_bUiLastFinishOk ? "DONE" : "STOPPED")
		_UiWriteStatus()
		Return
	EndIf
	_DlTaskSetStep($sStep)
	If $g_idDlTaskBar > 0 Then GUICtrlSetData($g_idDlTaskBar, 100)
	If $sSummary <> "" Then _DlTaskAppendLog(@CRLF & $sSummary & @CRLF)
	If $g_idDlTaskCancel > 0 Then GUICtrlSetData($g_idDlTaskCancel, "Close")
	Local $idManual = 0
	If $sManualSetup <> "" And FileExists($sManualSetup) And $g_iDlTaskDlg > 0 Then
		Local $aClient = WinGetClientSize($g_iDlTaskDlg)
		Local $iBtnY = 374
		If IsArray($aClient) And UBound($aClient) >= 2 Then $iBtnY = $aClient[1] - 46
		$idManual = GUICtrlCreateButton("Run installer manually", 20, $iBtnY, 210, 32)
		GUICtrlSetFont($idManual, 9, 600, 0, "Segoe UI")
		GUICtrlSetTip($idManual, "Close all Adobe apps first. This starts Adobe's installer in its normal window.")
	EndIf
	Local $bRunManual = False
	Local $tAutoClose = 0
	If $bAutoClose Then $tAutoClose = TimerInit()
	While 1
		Local $iMsg = GUIGetMsg()
		If $iMsg = $GUI_EVENT_CLOSE Or $iMsg = $g_idDlTaskCancel Then ExitLoop
		If $idManual > 0 And $iMsg = $idManual Then
			$bRunManual = True
			ExitLoop
		EndIf
		If $bAutoClose And TimerDiff($tAutoClose) > 900 Then ExitLoop
		Sleep(30)
	WEnd
	_DlTaskClose()
	If $bRunManual Then _DlStartManualSetup($sManualSetup, $sManualDir, $sSapForManual, $sVersionForManual)
EndFunc

Func _DlRunHiddenCapture($sExe, $sArgs, $sWorkDir, $sLog, $sExitFile, $iCancelMode, $bAllowCancel, ByRef $bCancelled, $sStepText, $iProgressTotal = 0, $sProgressRoot = "", $sProgressPattern = "")
	$bCancelled = False
	FileDelete($sLog)
	FileDelete($sExitFile)
	; Hidden children must never wait for console input; stdin is redirected from NUL.
	Local $sCmd = @ComSpec & ' /d /s /v:on /c ""' & $sExe & '" ' & $sArgs & ' < NUL > "' & $sLog & '" 2>&1 & echo !errorlevel!> "' & $sExitFile & '""'
	Local $iPid = Run($sCmd, $sWorkDir, @SW_HIDE)
	If $iPid = 0 Then Return -1
	_DlTaskSetStep($sStepText)
	Local $iLastSize = 0, $iPulse = 0, $tUi = TimerInit()
	Local $iLastProgressPct = -1
	Local $tActivity = TimerInit()
	Local $iLastDone = -1
	Local $bStallCheck = ($g_iDlStallSeconds > 0 And $iProgressTotal > 0 _
			And $sProgressRoot <> "" And $sProgressPattern <> "")
	While ProcessExists($iPid)
		Local $iSize = FileGetSize($sLog)
		If $iSize > $iLastSize Then
			Local $h = FileOpen($sLog, $FO_READ + $FO_BINARY)
			If $h <> -1 Then
				FileSetPos($h, $iLastSize, 0)
				Local $bData = FileRead($h, $iSize - $iLastSize)
				FileClose($h)
				If BinaryLen($bData) > 0 Then
					Local $sDelta = BinaryToString($bData, 1)
					_DlTaskAppendLog($sDelta)
					If $iProgressTotal <= 0 Then
						Local $aPct = StringRegExp($sDelta, "(\d{1,3})%", 1)
						If IsArray($aPct) Then _DlTaskSetStep($sStepText & " - " & $aPct[0] & "%")
					EndIf
				EndIf
				$iLastSize = $iSize
				If $bStallCheck Then $tActivity = TimerInit()
			EndIf
		EndIf
		If Not $g_bUiHeadless Then
			Local $iMsg = GUIGetMsg()
			If $bAllowCancel And ($iMsg = $GUI_EVENT_CLOSE Or $iMsg = $g_idDlTaskCancel) Then
				Local $bDoCancel = True
				If $iCancelMode = 2 Then
					Local $iConfirm = MsgBox(BitOR($MB_YESNO, $MB_ICONWARNING), "Cancel installation?", _
							"Stop Adobe's installer now?" & @CRLF & @CRLF & _
							"The app may be left partially installed and may need to be reinstalled." & @CRLF & _
							"Continue cancelling?")
					If $iConfirm <> $IDYES Then $bDoCancel = False
				EndIf
				If $bDoCancel Then
					_DlKillTree($iPid)
					$bCancelled = True
					ExitLoop
				EndIf
			EndIf
		EndIf
		If TimerDiff($tUi) > 160 Then
			If $iProgressTotal > 0 And $sProgressRoot <> "" And $sProgressPattern <> "" Then
				Local $iDone = _DlBytesInMatchingDirs($sProgressRoot, $sProgressPattern)
				If $bStallCheck And $iDone > $iLastDone Then $tActivity = TimerInit()
				$iLastDone = $iDone
				Local $iPct = Int($iDone / $iProgressTotal * 100)
				If $iPct > 99 Then $iPct = 99
				If $iPct > $iLastProgressPct Then
					$iLastProgressPct = $iPct
					If $g_idDlTaskBar > 0 Then GUICtrlSetData($g_idDlTaskBar, $iPct)
				EndIf
				_DlTaskSetStep($sStepText & " - " & $iPct & "% (" & _DlFormatBytes($iDone) & " / " & _DlFormatBytes($iProgressTotal) & ")")
			Else
				$iPulse = Mod($iPulse + 7, 100)
				If $g_idDlTaskBar > 0 Then GUICtrlSetData($g_idDlTaskBar, $iPulse)
			EndIf
			$tUi = TimerInit()
		EndIf
		If $bStallCheck And TimerDiff($tActivity) > $g_iDlStallSeconds * 1000 Then
			_DlTaskAppendLog(@CRLF & "The download made no progress for " & $g_iDlStallSeconds & " seconds and was stopped." & @CRLF)
			_DlKillTree($iPid)
			Return -4
		EndIf
		Sleep(50)
	WEnd
	If $bCancelled Then Return -1
	Local $iSize = FileGetSize($sLog)
	If $iSize > $iLastSize Then
		Local $h = FileOpen($sLog, $FO_READ + $FO_BINARY)
		If $h <> -1 Then
			FileSetPos($h, $iLastSize, 0)
			Local $bData = FileRead($h, $iSize - $iLastSize)
			FileClose($h)
			If BinaryLen($bData) > 0 Then _DlTaskAppendLog(BinaryToString($bData, 1))
		EndIf
	EndIf
	Local $tWait = TimerInit()
	While Not FileExists($sExitFile) And TimerDiff($tWait) < 3000
		Sleep(50)
	WEnd
	If Not FileExists($sExitFile) Then Return -2
	Local $sCode = StringStripWS(FileRead($sExitFile), 3)
	If Not StringRegExp($sCode, "^-?\d+$") Then Return -3
	If $iProgressTotal > 0 And $g_idDlTaskBar > 0 Then GUICtrlSetData($g_idDlTaskBar, 100)
	Return Number($sCode)
EndFunc

Func _DlLogTail($sFile, $iLines)
	If Not FileExists($sFile) Then Return ""
	Local $sText = FileRead($sFile)
	If $sText = "" Then Return ""
	Local $aLines = StringSplit(StringReplace($sText, @CR, @LF), @LF, 2)
	Local $sOut = "", $iCount = 0
	For $i = UBound($aLines) - 1 To 0 Step -1
		If StringStripWS($aLines[$i], 3) = "" Then ContinueLoop
		$sOut = $aLines[$i] & @CRLF & $sOut
		$iCount += 1
		If $iCount >= $iLines Then ExitLoop
	Next
	Return $sOut
EndFunc

Func _DlEnsureOvdExe()
	DirRemove($g_sOVD_AUTO_DIR, 1)
	DirCreate($g_sOVD_AUTO_DIR)
	FileInstall("resources\mitmproxy\main.exe", $g_sOVD_AUTO_EXE, 1)
	If FileExists($g_sOVD_AUTO_EXE) Then Return $g_sOVD_AUTO_EXE
	Return ""
EndFunc

Func _DlHttpGetText($sUrl, $sBuildGuid, ByRef $sErr)
	$sErr = ""
	Local $oHttp = ObjCreate("WinHttp.WinHttpRequest.5.1")
	If Not IsObj($oHttp) Then
		$sErr = "WinHTTP is not available on this system."
		Return ""
	EndIf
	Local $sFg = "fg="
	Local $sChars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	For $i = 1 To 26
		$sFg &= StringMid($sChars, Random(1, StringLen($sChars), 1), 1)
	Next
	$sFg &= "======"
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oHttp.SetTimeouts(10000, 10000, 30000, 120000)
	$oHttp.Open("GET", $sUrl, False)
	$oHttp.SetRequestHeader("X-Adobe-App-Id", "accc-apps-panel-desktop")
	$oHttp.SetRequestHeader("User-Agent", "Adobe Application Manager 2.0")
	$oHttp.SetRequestHeader("X-Api-Key", "CC_HD_ESD_1_0")
	$oHttp.SetRequestHeader("Cookie", $sFg)
	$oHttp.SetRequestHeader("Accept-Encoding", "identity")
	If $sBuildGuid <> "" Then $oHttp.SetRequestHeader("x-adobe-build-guid", $sBuildGuid)
	$oHttp.Send()
	If $g_bComError Then
		$sErr = "Could not connect to Adobe's servers."
		Return ""
	EndIf
	If $oHttp.Status <> 200 Then
		$sErr = "Adobe returned HTTP " & $oHttp.Status & "."
		Return ""
	EndIf
	Return $oHttp.ResponseText
EndFunc

Func _DlPlanFindBuildGuid($oProducts, $sSap, $sBaseVersion)
	For $i = 0 To $oProducts.length - 1
		Local $oProd = $oProducts.item($i)
		If StringUpper($oProd.getAttribute("id")) <> StringUpper($sSap) Then ContinueLoop
		Local $oPlats = $oProd.selectNodes("platforms/platform")
		Local $sFallback = ""
		For $j = 0 To $oPlats.length - 1
			Local $oPlat = $oPlats.item($j)
			Local $oLsNodes = $oPlat.selectNodes("languageSet")
			If $oLsNodes.length = 0 Then ContinueLoop
			Local $oLs = $oLsNodes.item(0)
			If $oLs.getAttribute("baseVersion") <> $sBaseVersion Then ContinueLoop
			Local $sGuid = $oLs.getAttribute("buildGuid")
			If $sGuid = "" Then ContinueLoop
			If $oPlat.getAttribute("id") = "win64" Then Return $sGuid
			If $sFallback = "" Then $sFallback = $sGuid
		Next
		If $sFallback <> "" Then Return $sFallback
	Next
	Return ""
EndFunc

Func _DlPlanAppJsonSize($sGuid, ByRef $sErr)
	$sErr = ""
	Local $sJson = _DlHttpGetText("https://cdn-ffc.oobesaas.adobe.com/core/v3/applications", $sGuid, $sErr)
	If $sErr <> "" Then Return 0
	Local $aSize = StringRegExp($sJson, '"PackageVersion"\s*:\s*"[^"]*"\s*,\s*"DownloadSize"\s*:\s*(\d+)', 3)
	If Not IsArray($aSize) Then
		$sErr = "No package sizes were found in Adobe's application data."
		Return 0
	EndIf
	Local $iTotal = 0
	For $i = 0 To UBound($aSize) - 1
		$iTotal += Number($aSize[$i])
	Next
	Return $iTotal
EndFunc

Func _DlPlanComputeBytes($sSap, $sVersion, ByRef $sErr)
	$sErr = ""
	$sSap = StringUpper(StringStripWS($sSap, 3))
	$sVersion = StringStripWS($sVersion, 3)
	Local $sUrl = "https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v6/products/all?_type=xml&channel=ccm&channel=sti&platform=win64,win32&productType=Desktop"
	Local $sXml = _DlHttpGetText($sUrl, "", $sErr)
	If $sErr <> "" Then Return 0
	Local $oXml = ObjCreate("MSXML2.DOMDocument.6.0")
	If Not IsObj($oXml) Then $oXml = ObjCreate("MSXML2.DOMDocument")
	If Not IsObj($oXml) Then
		$sErr = "MSXML is not available."
		Return 0
	EndIf
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oXml.async = False
	$oXml.resolveExternals = False
	$oXml.validateOnParse = False
	If $g_bComError Or Not $oXml.loadXML($sXml) Then
		$sErr = "The Adobe manifest could not be parsed."
		Return 0
	EndIf
	Local $oProducts = $oXml.selectNodes("/response/channels/channel/products/product")
	If Not IsObj($oProducts) Then $oProducts = $oXml.selectNodes("//channels/channel/products/product")
	If Not IsObj($oProducts) Or $oProducts.length = 0 Then
		$sErr = "The Adobe manifest contained no products."
		Return 0
	EndIf
	Local $oMainLs = 0
	For $i = 0 To $oProducts.length - 1
		Local $oProd = $oProducts.item($i)
		If $oProd.getAttribute("id") <> $sSap Or $oProd.getAttribute("version") <> $sVersion Then ContinueLoop
		Local $oPlats = $oProd.selectNodes("platforms/platform")
		Local $oFallbackLs = 0
		For $j = 0 To $oPlats.length - 1
			Local $oPlat = $oPlats.item($j)
			Local $oLsNodes = $oPlat.selectNodes("languageSet")
			If $oLsNodes.length = 0 Then ContinueLoop
			Local $oLs = $oLsNodes.item(0)
			If $oLs.getAttribute("buildGuid") = "" Then ContinueLoop
			If $oPlat.getAttribute("id") = "win64" Then
				$oMainLs = $oLs
				ExitLoop
			EndIf
			If Not IsObj($oFallbackLs) Then $oFallbackLs = $oLs
		Next
		If IsObj($oMainLs) Then ExitLoop
		If IsObj($oFallbackLs) Then
			$oMainLs = $oFallbackLs
			ExitLoop
		EndIf
	Next
	If Not IsObj($oMainLs) Then
		$sErr = "No Windows build was found for " & $sSap & " " & $sVersion & "."
		Return 0
	EndIf
	Local $iTotal = _DlPlanAppJsonSize($oMainLs.getAttribute("buildGuid"), $sErr)
	If $sErr <> "" Then Return 0
	Local $oDeps = $oMainLs.selectNodes("dependencies/dependency")
	If IsObj($oDeps) Then
		For $d = 0 To $oDeps.length - 1
			Local $oDep = $oDeps.item($d)
			Local $oSap = $oDep.selectNodes("sapCode")
			Local $oBase = $oDep.selectNodes("baseVersion")
			If $oSap.length = 0 Or $oBase.length = 0 Then ContinueLoop
			Local $sDepSap = StringUpper(StringStripWS($oSap.item(0).text, 3))
			Local $sDepBase = StringStripWS($oBase.item(0).text, 3)
			Local $sDepGuid = _DlPlanFindBuildGuid($oProducts, $sDepSap, $sDepBase)
			If $sDepGuid = "" Then ContinueLoop
			Local $iDep = _DlPlanAppJsonSize($sDepGuid, $sErr)
			If $sErr <> "" Then Return 0
			$iTotal += $iDep
		Next
	EndIf
	If $g_bComError Then
		$sErr = "The Adobe manifest could not be read completely."
		Return 0
	EndIf
	Return $iTotal
EndFunc

Func _DlPlanBytesCli($sSap, $sVersion, $sOutFile)
	FileDelete($sOutFile)
	Local $sErr = ""
	Local $iTotal = _DlPlanComputeBytes($sSap, $sVersion, $sErr)
	Local $h = FileOpen($sOutFile, $FO_OVERWRITE)
	If $h = -1 Then Return 1
	If $sErr <> "" Then
		FileWrite($h, "ERROR" & @CRLF & $sErr)
	Else
		FileWrite($h, String($iTotal))
	EndIf
	FileClose($h)
	If $sErr <> "" Then Return 1
	Return 0
EndFunc

Func _DlGetPlanTotalBytes($sSap, $sVersion, ByRef $bCancelled)
	$bCancelled = False
	Local $sOut = $g_sOVD_AUTO_DIR & "\plan.txt"
	Local $sLog = $g_sOVD_AUTO_DIR & "\plan.log"
	Local $sExit = $g_sOVD_AUTO_DIR & "\plan.exit"
	Local $iExit = _DlRunHiddenCapture(@AutoItExe, '-dlplanbytes "' & $sSap & '" "' & $sVersion & '" "' & $sOut & '"', _
			$g_sOVD_AUTO_DIR, $sLog, $sExit, 1, True, $bCancelled, "Preparing download plan...")
	If $bCancelled Then Return 0
	If Not FileExists($sOut) Then Return 0
	Local $sText = StringStripWS(FileRead($sOut), 3)
	If StringLeft($sText, 5) = "ERROR" Then
		_DlTaskAppendLog(@CRLF & "Download plan unavailable: " & StringReplace($sText, @CRLF, " ") & @CRLF)
		Return 0
	EndIf
	If Not StringRegExp($sText, "^\d+$") Then Return 0
	Return Number($sText)
EndFunc

Func _DlFormatBytes($iBytes)
	If $iBytes >= 1073741824 Then Return Round($iBytes / 1073741824, 2) & " GB"
	If $iBytes >= 1048576 Then Return Round($iBytes / 1048576, 1) & " MB"
	If $iBytes >= 1024 Then Return Round($iBytes / 1024, 1) & " KB"
	Return $iBytes & " B"
EndFunc

Func _DlBytesInMatchingDirs($sRoot, $sPattern)
	If $sRoot = "" Or Not FileExists($sRoot) Then Return 0
	Local $aDirs = _FileListToArray($sRoot, $sPattern, 2)
	If @error Then Return 0
	Local $sBest = "", $sBestTime = ""
	For $i = 1 To $aDirs[0]
		Local $sFull = $sRoot & "\" & $aDirs[$i]
		Local $sTime = FileGetTime($sFull, 0, 1)
		If $sBest = "" Or Number($sTime) > Number($sBestTime) Then
			$sBest = $sFull
			$sBestTime = $sTime
		EndIf
	Next
	If $sBest = "" Then Return 0
	Local $aFiles = _FileListToArrayRec($sBest, "*", $FLTAR_FILES, $FLTAR_RECUR, $FLTAR_NOSORT, $FLTAR_FULLPATH)
	If @error Then Return 0
	Local $iTotal = 0
	For $i = 1 To $aFiles[0]
		$iTotal += FileGetSize($aFiles[$i])
	Next
	Return $iTotal
EndFunc

Func _DlInstallPrefix($sSAP)
	Switch StringUpper($sSAP)
		Case "AEFT"
			Return "Adobe After Effects "
		Case "PHSP"
			Return "Adobe Photoshop "
		Case "PPRO"
			Return "Adobe Premiere Pro "
		Case "AME"
			Return "Adobe Media Encoder "
		Case "ILST"
			Return "Adobe Illustrator "
		Case "APRO"
			Return "Acrobat"
		Case "IDSN"
			Return "Adobe InDesign "
		Case "AUDT"
			Return "Adobe Audition "
		Case "CHAR"
			Return "Adobe Character Animator "
		Case "DRWV"
			Return "Adobe Dreamweaver "
		Case "FLPR"
			Return "Adobe Animate "
		Case "LTRM"
			Return "Adobe Lightroom Classic"
		Case "LRCC"
			Return "Adobe Lightroom "
		Case "KBRG"
			Return "Adobe Bridge "
		Case "FRSC"
			Return "Adobe Fresco "
		Case "SBSTP"
			Return "Adobe Substance 3D Painter"
		Case "SBSTD"
			Return "Adobe Substance 3D Designer"
		Case "SBSTA"
			Return "Adobe Substance 3D Sampler"
		Case "STGR"
			Return "Adobe Substance 3D Stager"
		Case "SHPR"
			Return "Adobe Substance 3D Modeler"
		Case "AEFTBETA"
			Return "Adobe After Effects (Beta)"
		Case "PHSPBETA"
			Return "Adobe Photoshop (Beta)"
		Case "PPROBETA"
			Return "Adobe Premiere Pro (Beta)"
		Case "AMEBETA"
			Return "Adobe Media Encoder (Beta)"
		Case "ILSTBETA"
			Return "Adobe Illustrator (Beta)"
		Case "IDSNBETA"
			Return "Adobe InDesign (Beta)"
		Case "AUDTBETA"
			Return "Adobe Audition (Beta)"
		Case "CHARBETA"
			Return "Adobe Character Animator (Beta)"
	EndSwitch
	Return ""
EndFunc

Func _DlNormalizeInstallDir($sDir, ByRef $sErr)
	$sErr = ""
	Local $s = StringStripWS(String($sDir), 3)
	If StringLen($s) >= 2 And StringLeft($s, 1) = '"' And StringRight($s, 1) = '"' Then
		$s = StringStripWS(StringMid($s, 2, StringLen($s) - 2), 3)
	EndIf
	$s = StringReplace($s, "/", "\")
	If $s = "" Then Return ""
	Local $bDrive = StringRegExp($s, "^[A-Za-z]:\\")
	Local $bUnc = StringRegExp($s, "^\\\\[^\\]+\\[^\\]+")
	If Not ($bDrive Or $bUnc) Then
		$sErr = "The installation folder must be an absolute path, for example C:\Program Files\Adobe."
		Return ""
	EndIf
	If StringRegExp($s, '[<>"|?*]') Or StringRegExp($s, '[\x00-\x1F]') Then
		$sErr = "The installation folder contains characters that are not allowed in a Windows path."
		Return ""
	EndIf
	If StringRegExp($s, '(^|\\)\.\.(\\|$)') Then
		$sErr = "The installation folder cannot contain '..' path segments."
		Return ""
	EndIf
	While StringLen($s) > 3 And StringRight($s, 1) = "\"
		$s = StringLeft($s, StringLen($s) - 1)
	WEnd
	Return $s
EndFunc

Func _DlReadInstallDirSetting($sIni)
	Local $h = FileOpen($sIni, $FO_READ + $FO_BINARY)
	If $h = -1 Then Return ""
	Local $bData = FileRead($h)
	FileClose($h)
	Local $sText = BinaryToString($bData, $SB_UTF8)
	If StringToBinary($sText, $SB_UTF8) <> $bData Then $sText = BinaryToString($bData, $SB_ANSI)
	If StringLeft($sText, 1) = ChrW(0xFEFF) Then $sText = StringMid($sText, 2)
	Local $aLines = StringSplit(StringReplace($sText, @CR, ""), @LF, 2)
	Local $bOptions = False
	For $i = 0 To UBound($aLines) - 1
		Local $sLine = StringStripWS($aLines[$i], 3)
		If StringLeft($sLine, 1) = "[" And StringRight($sLine, 1) = "]" Then
			$bOptions = (StringLower(StringMid($sLine, 2, StringLen($sLine) - 2)) = "options")
			ContinueLoop
		EndIf
		If $bOptions Then
			Local $iEq = StringInStr($sLine, "=")
			If $iEq > 0 Then
				If StringLower(StringStripWS(StringLeft($sLine, $iEq - 1), 3)) = "installdir" Then
					Local $sValue = StringStripWS(StringMid($sLine, $iEq + 1), 3)
					If StringLen($sValue) >= 2 And StringLeft($sValue, 1) = '"' And StringRight($sValue, 1) = '"' Then _
							$sValue = StringStripWS(StringMid($sValue, 2, StringLen($sValue) - 2), 3)
					Return $sValue
				EndIf
			EndIf
		EndIf
	Next
	Return ""
EndFunc

Func _DlConfiguredInstallDir()
	Local $sErr = ""
	Local $sIni = $sINIPath
	If $sIni = "" Then $sIni = @ScriptDir & "\config.ini"
	Return _DlNormalizeInstallDir(_DlReadInstallDirSetting($sIni), $sErr)
EndFunc

Func _DlResolveInstallDir(ByRef $sErr)
	Local $sRaw = ""
	If $g_bUiHeadless Then $sRaw = $g_sUiInstallDir
	If $sRaw = "" Then
		Local $sIni = $sINIPath
		If $sIni = "" Then $sIni = @ScriptDir & "\config.ini"
		$sRaw = _DlReadInstallDirSetting($sIni)
	EndIf
	Return _DlNormalizeInstallDir($sRaw, $sErr)
EndFunc

Func _DlSetDriverInstallDir($sWorkspace, $sDir, ByRef $sErr)
	$sErr = ""
	Local $sDriver = $sWorkspace & "\products\driver.xml"
	If Not FileExists($sDriver) Then
		$sErr = "products\driver.xml is missing."
		Return False
	EndIf
	Local $h = FileOpen($sDriver, $FO_READ + $FO_BINARY)
	If $h = -1 Then
		$sErr = "products\driver.xml could not be read."
		Return False
	EndIf
	Local $bXml = FileRead($h)
	FileClose($h)
	Local $sXml = BinaryToString($bXml, $SB_UTF8)
	If StringToBinary($sXml, $SB_UTF8) <> $bXml Then
		$sErr = "products\driver.xml is not valid UTF-8."
		Return False
	EndIf
	Local $sXmlDir = StringReplace(StringReplace(StringReplace($sDir, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
	Local $iOpen = StringInStr($sXml, "<InstallDir>")
	If $iOpen > 0 Then
		Local $iClose = StringInStr($sXml, "</InstallDir>", 0, 1, $iOpen + 12)
		If $iClose <= $iOpen Then
			$sErr = "products\driver.xml has an unclosed InstallDir element."
			Return False
		EndIf
		$sXml = StringLeft($sXml, $iOpen + 11) & $sXmlDir & StringMid($sXml, $iClose)
	Else
		Local $iReq = StringInStr($sXml, "<RequestInfo>")
		If $iReq = 0 Then
			$sErr = "products\driver.xml has no RequestInfo element."
			Return False
		EndIf
		$sXml = StringLeft($sXml, $iReq + 12) & "<InstallDir>" & $sXmlDir & "</InstallDir>" & StringMid($sXml, $iReq + 13)
	EndIf
	Local $bNew = StringToBinary($sXml, $SB_UTF8)
	If $bNew = $bXml Then Return True
	Local $hWrite = FileOpen($sDriver, $FO_OVERWRITE + $FO_BINARY)
	If $hWrite = -1 Then
		$sErr = "products\driver.xml could not be written."
		Return False
	EndIf
	Local $bWritten = FileWrite($hWrite, $bNew)
	FileClose($hWrite)
	If Not $bWritten Then
		$sErr = "products\driver.xml could not be written completely."
		Return False
	EndIf
	Return True
EndFunc

Func _DlSnapshotAdobeDirs($sExtraBase = "")
	Local $m = ObjCreate("Scripting.Dictionary")
	Local $aBases[2] = [@ProgramFilesDir & "\Adobe", $sExtraBase]
	For $b = 0 To 1
		Local $sBase = StringRegExpReplace(StringStripWS($aBases[$b], 3), "\\+$", "")
		If $sBase = "" Then ContinueLoop
		If $b = 1 And StringLower($sBase) = StringLower(StringRegExpReplace(@ProgramFilesDir & "\Adobe", "\\+$", "")) Then ContinueLoop
		Local $aDirs = _FileListToArray($sBase, "*", 2)
		If @error Then ContinueLoop
		For $i = 1 To $aDirs[0]
			Local $sFull = $sBase & "\" & $aDirs[$i]
			$m.Item(StringLower($sFull)) = FileGetTime($sFull, 0, 1)
		Next
	Next
	Return $m
EndFunc

Func _DlFindInstalledRoot($sSAP, $mBefore, $sExtraBase = "")
	Local $sPrefix = _DlInstallPrefix($sSAP)
	Local $sNewBest = "", $sNewTime = ""
	Local $sChangedBest = "", $sChangedTime = ""
	Local $sAnyNewBest = "", $sAnyNewTime = ""
	Local $sPrefixBest = "", $sPrefixTime = ""
	Local $aBases[2] = [@ProgramFilesDir & "\Adobe", $sExtraBase]
	For $b = 0 To 1
		Local $sBase = StringRegExpReplace(StringStripWS($aBases[$b], 3), "\\+$", "")
		If $sBase = "" Then ContinueLoop
		If $b = 1 And StringLower($sBase) = StringLower(StringRegExpReplace(@ProgramFilesDir & "\Adobe", "\\+$", "")) Then ContinueLoop
		If Not FileExists($sBase) Then ContinueLoop
		Local $aDirs = _FileListToArray($sBase, "*", 2)
		If @error Then ContinueLoop
		For $i = 1 To $aDirs[0]
			Local $sName = $aDirs[$i]
			Local $sFull = $sBase & "\" & $sName
			Local $sKey = StringLower($sFull)
			Local $sTime = FileGetTime($sFull, 0, 1)
			Local $bPrefix = ($sPrefix <> "" And StringLower(StringLeft($sName, StringLen($sPrefix))) = StringLower($sPrefix))
			Local $bNew = (Not IsObj($mBefore)) Or (Not $mBefore.Exists($sKey))
			If $bNew Then
				If $bPrefix And $sTime > $sNewTime Then
					$sNewTime = $sTime
					$sNewBest = $sFull
				EndIf
				If $sTime > $sAnyNewTime Then
					$sAnyNewTime = $sTime
					$sAnyNewBest = $sFull
				EndIf
			ElseIf $bPrefix Then
				If $sTime > $mBefore.Item($sKey) And $sTime > $sChangedTime Then
					$sChangedTime = $sTime
					$sChangedBest = $sFull
				EndIf
			EndIf
			If $bPrefix And $sTime > $sPrefixTime Then
				$sPrefixTime = $sTime
				$sPrefixBest = $sFull
			EndIf
		Next
	Next
	If $sNewBest <> "" Then Return $sNewBest
	If $sChangedBest <> "" Then Return $sChangedBest
	If $sPrefix = "" Then Return $sAnyNewBest
	If $sPrefixBest <> "" Then Return $sPrefixBest
	Return $sAnyNewBest
EndFunc

Func _DlFindWorkspace($sSap, $sVersion, $sDest)
	Local $aDirs = _FileListToArray($sDest, "Install_" & $sSap & "_" & $sVersion & "_*", 2)
	If @error Then Return ""
	Local $sBest = "", $sBestTime = ""
	For $i = 1 To $aDirs[0]
		Local $sDir = $sDest & "\" & $aDirs[$i]
		; The OVD v4.2.1 layout stages setup.exe plus products\; the newer
		; installer set layout additionally has packages\ and resources\.
		Local $bReady = (FileExists($sDir & "\.genp-direct-installer") _
				And FileExists(_DlFindDirectInstaller($sDir)))
		If Not $bReady Then
			$bReady = (FileExists($sDir & "\setup.exe") Or FileExists($sDir & "\Set-up.exe")) _
					And FileExists($sDir & "\products\driver.xml")
		EndIf
		If $bReady Then
			Local $sTime = FileGetTime($sDir, 0, 1)
			If $sTime > $sBestTime Then
				$sBestTime = $sTime
				$sBest = $sDir
			EndIf
		EndIf
	Next
	Return $sBest
EndFunc

Func _DlFindNewestWorkspace($sDest)
	Local $aDirs = _FileListToArray($sDest, "Install_*", 2)
	If @error Then Return ""
	Local $sBest = "", $sBestTime = ""
	For $i = 1 To $aDirs[0]
		Local $sDir = $sDest & "\" & $aDirs[$i]
		Local $bDirect = FileExists($sDir & "\.genp-direct-installer") _
				And FileExists(_DlFindDirectInstaller($sDir))
		If $bDirect Or ((FileExists($sDir & "\setup.exe") Or FileExists($sDir & "\Set-up.exe")) _
				And FileExists($sDir & "\products\driver.xml")) Then
			Local $sTime = FileGetTime($sDir, 0, 1)
			If $sTime > $sBestTime Then
				$sBestTime = $sTime
				$sBest = $sDir
			EndIf
		EndIf
	Next
	Return $sBest
EndFunc

Func _DlFindSetupExe($sWorkspace)
	If $sWorkspace = "" Then Return ""
	If FileExists($sWorkspace & "\Set-up.exe") Then Return $sWorkspace & "\Set-up.exe"
	If FileExists($sWorkspace & "\setup.exe") Then Return $sWorkspace & "\setup.exe"
	Local $sDirect = _DlFindDirectInstaller($sWorkspace)
	If $sDirect <> "" Then Return $sDirect
	Return ""
EndFunc

Func _DlIsDirectWorkspace($sWorkspace)
	If $sWorkspace = "" Then Return False
	Return FileExists($sWorkspace & "\.genp-direct-installer")
EndFunc

Func _DlFindDirectInstaller($sWorkspace)
	If $sWorkspace = "" Then Return ""
	Local $sMarker = $sWorkspace & "\.genp-direct-installer"
	If Not FileExists($sMarker) Then Return ""
	Local $sText = FileRead($sMarker)
	If @error Then Return ""
	Local $aLines = StringSplit(StringReplace($sText, @CR, ""), @LF, 2)
	If UBound($aLines) < 1 Then Return ""
	Local $sName = StringStripWS($aLines[0], 3)
	If $sName = "" Or $sName = "." Or $sName = ".." Then Return ""
	If StringInStr($sName, "\") Or StringInStr($sName, "/") Or StringInStr($sName, ":") _
			Or StringInStr($sName, "*") Or StringInStr($sName, "?") Or StringInStr($sName, Chr(34)) _
			Or StringInStr($sName, "<") Or StringInStr($sName, ">") Or StringInStr($sName, "|") Then
		Return ""
	EndIf
	Local $sPath = $sWorkspace & "\" & $sName
	If Not FileExists($sPath) Then Return ""
	Return $sPath
EndFunc

Func _DlWriteDirectMarker($sWorkspace, $sFileName, $iSize)
	Local $h = FileOpen($sWorkspace & "\.genp-direct-installer", BitOR($FO_OVERWRITE, $FO_UTF8_NOBOM))
	If $h = -1 Then Return False
	FileWrite($h, $sFileName & @CRLF & String($iSize) & @CRLF)
	FileClose($h)
	Return True
EndFunc

Func _DlXmlChildText($oNode, $sName)
	If Not IsObj($oNode) Then Return ""
	Local $oChild = $oNode.selectSingleNode($sName)
	If Not IsObj($oChild) Then Return ""
	Return $oChild.text
EndFunc

Func _DlFindManifestUrlFromDoc($oXml, $sSap, $sVersion)
	Local $oProducts = $oXml.selectNodes("/response/channels/channel/products/product")
	If Not IsObj($oProducts) Then $oProducts = $oXml.selectNodes("//channels/channel/products/product")
	If Not IsObj($oProducts) Then Return ""
	Local $sSapU = StringUpper(StringStripWS($sSap, 3))
	Local $sVer = StringStripWS($sVersion, 3)
	Local $sFallback = ""
	For $i = 0 To $oProducts.length - 1
		Local $oProd = $oProducts.item($i)
		If StringUpper($oProd.getAttribute("id")) <> $sSapU Then ContinueLoop
		If StringStripWS($oProd.getAttribute("version"), 3) <> $sVer Then ContinueLoop
		Local $oPlats = $oProd.selectNodes("platforms/platform")
		For $j = 0 To $oPlats.length - 1
			Local $oPlat = $oPlats.item($j)
			Local $oUrlNodes = $oPlat.selectNodes("languageSet/urls/manifestURL")
			If $oUrlNodes.length = 0 Then ContinueLoop
			Local $sUrl = StringStripWS($oUrlNodes.item(0).text, 3)
			If $sUrl = "" Then ContinueLoop
			If $oPlat.getAttribute("id") = "win64" Then Return $sUrl
			If $sFallback = "" Then $sFallback = $sUrl
		Next
	Next
	Return $sFallback
EndFunc

Func _DlFetchManifestUrl($sSap, $sVersion, ByRef $sErr)
	$sErr = ""
	Local $sXml = _DlHttpGetText($g_sDlDirectProductUrl, "", $sErr)
	If $sErr <> "" Then Return ""
	Local $oXml = ObjCreate("MSXML2.DOMDocument.6.0")
	If Not IsObj($oXml) Then $oXml = ObjCreate("MSXML2.DOMDocument")
	If Not IsObj($oXml) Then
		$sErr = "MSXML is not available."
		Return ""
	EndIf
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oXml.async = False
	$oXml.resolveExternals = False
	$oXml.validateOnParse = False
	If $g_bComError Or Not $oXml.loadXML($sXml) Then
		$sErr = "The Adobe manifest could not be parsed."
		Return ""
	EndIf
	Local $sUrl = _DlFindManifestUrlFromDoc($oXml, $sSap, $sVersion)
	If $sUrl = "" Then
		$sErr = "No direct installer manifest URL was found for " & $sSap & " " & $sVersion & "."
		Return ""
	EndIf
	Return $sUrl
EndFunc

Func _DlParseDirectAsset($sXml, ByRef $sUrl, ByRef $iSize, ByRef $sName, ByRef $sErr)
	$sErr = ""
	$sUrl = ""
	$iSize = 0
	$sName = ""
	If StringStripWS($sXml, 3) = "" Then
		$sErr = "The product installer manifest is empty."
		Return False
	EndIf
	Local $oXml = ObjCreate("MSXML2.DOMDocument.6.0")
	If Not IsObj($oXml) Then $oXml = ObjCreate("MSXML2.DOMDocument")
	If Not IsObj($oXml) Then
		$sErr = "MSXML is not available."
		Return False
	EndIf
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oXml.async = False
	$oXml.resolveExternals = False
	$oXml.validateOnParse = False
	If $g_bComError Or Not $oXml.loadXML($sXml) Then
		$sErr = "The product installer manifest could not be parsed."
		Return False
	EndIf
	Local $oAssets = $oXml.selectNodes("/manifest/asset_list/asset")
	If Not IsObj($oAssets) Or $oAssets.length = 0 Then
		$sErr = "The product installer manifest contains no assets."
		Return False
	EndIf
	Local $oPrimary = 0, $oFallback = 0
	For $i = 0 To $oAssets.length - 1
		Local $oAsset = $oAssets.item($i)
		Local $sType = StringUpper(StringStripWS(_DlXmlChildText($oAsset, "asset_type"), 3))
		If $sType <> "EXE" Then ContinueLoop
		Local $sPrimaryFlag = StringLower(StringStripWS(_DlXmlChildText($oAsset, "is_primary"), 3))
		If $sPrimaryFlag = "true" Then
			If Not IsObj($oPrimary) Then $oPrimary = $oAsset
		ElseIf Not IsObj($oFallback) Then
			$oFallback = $oAsset
		EndIf
	Next
	Local $oPick = $oPrimary
	If Not IsObj($oPick) Then $oPick = $oFallback
	If Not IsObj($oPick) Then
		$sErr = "The product installer manifest contains no executable installer asset."
		Return False
	EndIf
	$sUrl = StringStripWS(_DlXmlChildText($oPick, "asset_path"), 3)
	Local $sSize = StringStripWS(_DlXmlChildText($oPick, "asset_size"), 3)
	If $sSize = "" Or Not StringRegExp($sSize, "^\d+$") Then
		$sErr = "The installer asset size is missing or invalid."
		Return False
	EndIf
	$iSize = Number($sSize)
	If $iSize <= 0 Then
		$sErr = "The installer asset size is missing or invalid."
		Return False
	EndIf
	Local $sUrlLC = StringLower($sUrl)
	If StringLeft($sUrlLC, 8) <> "https://" And Not StringRegExp($sUrlLC, "^http://(127\.0\.0\.1|localhost)(:\d+)?/") Then
		$sErr = "The installer asset URL is not HTTPS."
		Return False
	EndIf
	Local $sClean = StringReplace($sUrl, "#", "?")
	Local $iQ = StringInStr($sClean, "?")
	If $iQ > 0 Then $sClean = StringLeft($sClean, $iQ - 1)
	Local $iSlash = StringInStr($sClean, "/", 0, -1)
	If $iSlash <= 0 Then
		$sErr = "The installer asset has no file name."
		Return False
	EndIf
	$sName = StringMid($sClean, $iSlash + 1)
	If $sName = "" Or StringInStr($sName, "\") Or StringInStr($sName, "/") Or StringInStr($sName, ":") _
			Or StringInStr($sName, "*") Or StringInStr($sName, "?") Or StringInStr($sName, Chr(34)) _
			Or StringInStr($sName, "<") Or StringInStr($sName, ">") Or StringInStr($sName, "|") Then
		$sErr = "The installer asset file name is invalid."
		Return False
	EndIf
	Return True
EndFunc

Func _DlWriteDirectDownloadScript($sUrl, $sOutFile, $iExpectedSize)
	Local $sScript = $g_sOVD_AUTO_DIR & "\direct_download.ps1"
	Local $sPS = "$ErrorActionPreference = 'Stop'" & @CRLF & _
			"$ProgressPreference = 'SilentlyContinue'" & @CRLF & _
			"try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }" & @CRLF & _
			"$uri = '" & StringReplace($sUrl, "'", "''") & "'" & @CRLF & _
			"$out = '" & StringReplace($sOutFile, "'", "''") & "'" & @CRLF & _
			"$part = $out + '.part'" & @CRLF & _
			"$expected = [int64]" & String($iExpectedSize) & @CRLF & _
			"$existing = 0" & @CRLF & _
			"if (Test-Path -LiteralPath $part) { $existing = (Get-Item -LiteralPath $part).Length }" & @CRLF & _
			"if ($expected -gt 0 -and $existing -eq $expected) {" & @CRLF & _
			"  if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }" & @CRLF & _
			"  Move-Item -LiteralPath $part -Destination $out -Force" & @CRLF & _
			"  exit 0" & @CRLF & _
			"}" & @CRLF & _
			"$req = [Net.HttpWebRequest]::Create($uri)" & @CRLF & _
			"$req.UserAgent = 'Creative Cloud'" & @CRLF & _
			"$req.Timeout = 60000" & @CRLF & _
			"$req.ReadWriteTimeout = 120000" & @CRLF & _
			"$req.Headers.Add('Accept-Encoding', 'identity')" & @CRLF & _
			"if ($existing -gt 0 -and $existing -lt $expected) { $req.AddRange($existing) }" & @CRLF & _
			"$resp = $req.GetResponse()" & @CRLF & _
			"try {" & @CRLF & _
			"  $append = ($existing -gt 0 -and [int]$resp.StatusCode -eq 206)" & @CRLF & _
			"  if ($append) { $start = $existing } else { $start = 0 }" & @CRLF & _
			"  $mode = [IO.FileMode]::Create" & @CRLF & _
			"  if ($append) { $mode = [IO.FileMode]::Append }" & @CRLF & _
			"  $fs = [IO.File]::Open($part, $mode, [IO.FileAccess]::Write, [IO.FileShare]::None)" & @CRLF & _
			"  $in = $resp.GetResponseStream()" & @CRLF & _
			"  $buf = New-Object byte[] 1048576" & @CRLF & _
			"  $done = $start" & @CRLF & _
			"  $next = $start" & @CRLF & _
			"  while (($read = $in.Read($buf, 0, $buf.Length)) -gt 0) {" & @CRLF & _
			"    $fs.Write($buf, 0, $read)" & @CRLF & _
			"    $done += $read" & @CRLF & _
			"    if ($expected -le 0 -or $done -ge $next) {" & @CRLF & _
			"      Write-Output ('Downloaded ' + $done + ' of ' + $expected + ' bytes')" & @CRLF & _
			"      if ($expected -gt 0) { $next = $done + [int64]($expected / 20) } else { $next = $done + 1048576 }" & @CRLF & _
			"    }" & @CRLF & _
			"  }" & @CRLF & _
			"  $fs.Close()" & @CRLF & _
			"  $in.Close()" & @CRLF & _
			"} finally {" & @CRLF & _
			"  $resp.Close()" & @CRLF & _
			"}" & @CRLF & _
			"if ($expected -gt 0) {" & @CRLF & _
			"  $actual = (Get-Item -LiteralPath $part).Length" & @CRLF & _
			"  if ($actual -ne $expected) { throw ('Size mismatch: got ' + $actual + ', expected ' + $expected) }" & @CRLF & _
			"}" & @CRLF & _
			"if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }" & @CRLF & _
			"Move-Item -LiteralPath $part -Destination $out -Force" & @CRLF & _
			"if ((Get-Item -LiteralPath $out).Length -le 0) { throw 'The downloaded installer is empty.' }" & @CRLF
	Local $h = FileOpen($sScript, BitOR($FO_OVERWRITE, $FO_UTF8))
	If $h = -1 Then Return ""
	FileWrite($h, $sPS)
	FileClose($h)
	Return $sScript
EndFunc

Func _DlDownloadDirectAsset($sUrl, $sOutFile, $iExpectedSize, ByRef $bCancelled, $sProgressRoot = "", $sProgressPattern = "")
	$bCancelled = False
	DirCreate($g_sOVD_AUTO_DIR)
	If FileExists($sOutFile) And $iExpectedSize > 0 Then
		If FileGetSize($sOutFile) = $iExpectedSize Then
			_DlTaskAppendLog("Using already downloaded installer: " & $sOutFile & @CRLF)
			Return 0
		EndIf
		FileDelete($sOutFile)
	EndIf
	Local $sPart = $sOutFile & ".part"
	If FileExists($sPart) And $iExpectedSize > 0 Then
		If FileGetSize($sPart) = $iExpectedSize Then
			FileDelete($sOutFile)
			If FileMove($sPart, $sOutFile, 1) Then Return 0
		EndIf
	EndIf
	Local $sScript = _DlWriteDirectDownloadScript($sUrl, $sOutFile, $iExpectedSize)
	If $sScript = "" Then Return -1
	Local $sPS = @SystemDir & "\WindowsPowerShell\v1.0\powershell.exe"
	Local $sLog = $g_sOVD_AUTO_DIR & "\direct_download.log"
	Local $sExit = $g_sOVD_AUTO_DIR & "\direct_download.exit"
	Local $iExit = _DlRunHiddenCapture($sPS, '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' & $sScript & '"', $g_sOVD_AUTO_DIR, $sLog, $sExit, 1, True, $bCancelled, "Downloading Adobe's installer...", $iExpectedSize, $sProgressRoot, $sProgressPattern)
	If $bCancelled Then Return -1
	If $iExit <> 0 Then _DlTaskAppendLog(@CRLF & _DlLogTail($sLog, 12))
	Return $iExit
EndFunc

Func _DlAcrobatSilentArgs($sInstallDir)
	Local $sArgs = '/sAll /rs /msi ALLUSERS=1 EULA_ACCEPT=YES SUPPRESS_APP_LAUNCH=YES'
	If $sInstallDir <> "" Then $sArgs &= ' INSTALLDIR="' & $sInstallDir & '"'
	Return $sArgs
EndFunc

Func _DlStartDirectManifestFlow($sSap, $sAppName, $sVersion, $sLangCode, $sLangLabel, $sInstallBase, $mBeforeAdobe, $sStage, $bInstall)
	Local $sErr = ""
	_DlTaskAppendLog("Using Adobe's direct installer manifest for " & $sSap & " " & $sVersion & "." & @CRLF)
	_DlTaskSetStep("Resolving Adobe's installer manifest...")
	Local $sManifestPath = _DlFetchManifestUrl($sSap, $sVersion, $sErr)
	If $sManifestPath = "" Then
		_DlSetStatus("Adobe manifest lookup failed.")
		_DlTaskFinish("Error", "Could not resolve Adobe's installer manifest for " & $sSap & " " & $sVersion & ": " & $sErr)
		Return
	EndIf
	Local $sManifestUrl = $g_sDlDirectManifestBase & $sManifestPath
	_DlTaskAppendLog("Fetching product manifest: " & $sManifestUrl & @CRLF)
	Local $sProductXml = _DlHttpGetText($sManifestUrl, "", $sErr)
	If $sErr <> "" Then
		_DlSetStatus("Adobe installer manifest could not be downloaded.")
		_DlTaskFinish("Error", "Could not download Adobe's installer manifest: " & $sErr)
		Return
	EndIf
	Local $sAssetUrl = "", $iAssetSize = 0, $sAssetName = ""
	If Not _DlParseDirectAsset($sProductXml, $sAssetUrl, $iAssetSize, $sAssetName, $sErr) Then
		_DlSetStatus("Adobe's installer manifest is invalid.")
		_DlTaskFinish("Error", "Could not read Adobe's installer manifest: " & $sErr)
		Return
	EndIf
	_DlTaskAppendLog("Installer asset: " & $sAssetName & " (" & _DlFormatBytes($iAssetSize) & ")" & @CRLF)
	_DlTaskAppendLog("Installer URL: " & $sAssetUrl & @CRLF)
	Local $sWorkspace = $sStage & "\Install_" & $sSap & "_" & $sVersion & "_" & $sLangCode
	If Not DirCreate($sWorkspace) Then
		_DlSetStatus("Could not create the download folder.")
		_DlTaskFinish("Error", "Could not create the download folder: " & $sWorkspace)
		Return
	EndIf
	Local $iFreeBytes = Number(DriveSpaceFree($sStage)) * 1048576
	Local $iNeedBytes = $iAssetSize + 314572800
	If $iFreeBytes < $iNeedBytes Then
		_DlTaskAppendLog("Free disk space check failed: " & _DlFormatBytes($iFreeBytes) & " available, about " & _DlFormatBytes($iNeedBytes) & " needed." & @CRLF)
		_DlSetStatus("Not enough free disk space.")
		_DlTaskFinish("Not enough disk space", "The download needs about " & _DlFormatBytes($iNeedBytes) & " free space on " & $sStage & ", but only " & _DlFormatBytes($iFreeBytes) & " is available." & @CRLF & @CRLF & "Free up disk space or clean up old installer sources, then try again.")
		Return
	EndIf
	_DlTaskAppendLog("Free disk space: " & _DlFormatBytes($iFreeBytes) & " available, about " & _DlFormatBytes($iNeedBytes) & " needed." & @CRLF)
	Local $sTarget = $sWorkspace & "\" & $sAssetName
	Local $bCancelled = False
	Local $sPattern = "Install_" & $sSap & "_" & $sVersion & "_*"
	Local $iExit = _DlDownloadDirectAsset($sAssetUrl, $sTarget, $iAssetSize, $bCancelled, $sStage, $sPattern)
	If $bCancelled Then
		_DlSetStatus("Download cancelled.")
		_DlTaskFinish("Cancelled", "Download cancelled. The partial download is kept for the next attempt.")
		Return
	EndIf
	If $iExit = -4 Then
		_DlSetStatus("Download stalled. Run the install again to resume.")
		_DlTaskFinish("Download stalled", "The Adobe downloader made no progress for " & $g_iDlStallSeconds & _
				" seconds and was stopped. The partial download is kept. Check your Internet connection, VPN, proxy or firewall, then run the install again to resume.")
		Return
	EndIf
	If $iExit <> 0 Then
		_DlSetStatus("Download failed (exit " & $iExit & ").")
		_DlTaskFinish("Download failed (exit " & $iExit & ")", "The Adobe installer could not be downloaded. Check your Internet connection, VPN, proxy or firewall, then try again.")
		Return
	EndIf
	If $iAssetSize > 0 And FileGetSize($sTarget) <> $iAssetSize Then
		_DlSetStatus("Download was not verified.")
		_DlTaskFinish("Download not verified", "The downloaded installer size does not match Adobe's manifest. Delete it and try again.")
		Return
	EndIf
	If Not _DlWriteDirectMarker($sWorkspace, $sAssetName, $iAssetSize) Then
		_DlSetStatus("Could not save the installer information.")
		_DlTaskFinish("Error", "Could not save the installer information in " & $sWorkspace & ".")
		Return
	EndIf
	_DlTaskAppendLog("Installer ready: " & $sTarget & @CRLF)
	If Not $bInstall Then
		_DlSetStatus("Download complete: " & $sAppName & " " & $sVersion)
		_DlTaskFinish("Download complete", "Download complete: " & $sWorkspace & @CRLF & "Run the downloaded installer as administrator, or use 'Run installer manually' on the Downloads tab. After installation, GenP-Auto can scan and patch Acrobat.", $sTarget, $sWorkspace, False, $sSap, $sVersion)
		Return
	EndIf
	Local $sTargetRoot = $sInstallBase
	If $sTargetRoot = "" Then $sTargetRoot = @ProgramFilesDir & "\Adobe"
	Local $sAcrobatDir = $sTargetRoot & "\Acrobat DC"
	If StringLower(StringRight($sTargetRoot, 11)) = "\acrobat dc" Then $sAcrobatDir = $sTargetRoot
	Local $sArgs = _DlAcrobatSilentArgs($sAcrobatDir)
	Local $sInstLog = $g_sOVD_AUTO_DIR & "\install.log"
	Local $sInstExit = $g_sOVD_AUTO_DIR & "\install.exit"
	_DlTaskSetStage("INSTALL")
	_DlTaskSetStep("Installing " & $sAppName & " " & $sVersion & " (silent, please wait)...")
	_DlTaskAppendLog(@CRLF & "Running installer: " & $sAssetName & " " & $sArgs & @CRLF)
	Local $iInstExit = _DlRunHiddenCapture($sTarget, $sArgs, $sWorkspace, $sInstLog, $sInstExit, 2, True, $bCancelled, "Installing with Adobe's Acrobat installer...")
	If $bCancelled Then
		_DlSetStatus("Installation cancelled.")
		_DlTaskFinish("Cancelled", "Installation cancelled. Acrobat may be partially installed and may need to be reinstalled.")
		Return
	EndIf
	If $iInstExit <> 0 And $iInstExit <> 3010 And $iInstExit <> 1641 Then
		_DlTaskAppendLog(@CRLF & _DlLogTail($sInstLog, 12))
		Local $aRunningApps = _DlRunningAdobeApps()
		Local $sFail = "Adobe's Acrobat installer returned an error (exit " & $iInstExit & ")." & @CRLF & @CRLF
		If UBound($aRunningApps) > 0 Then $sFail &= "Adobe programs still running: " & _ArrayToString($aRunningApps, ", ") & @CRLF & @CRLF
		$sFail &= "The installer is already downloaded. You can run it yourself:" & @CRLF & $sTarget & @CRLF & @CRLF & _
				"Close all Adobe apps, run the installer as administrator, and then use Search and Patch on the Main tab." & @CRLF & @CRLF & _
				"Or click 'Run installer manually' below."
		_DlSetStatus("Installation failed (exit " & $iInstExit & "). You can run the downloaded installer manually.")
		_DlTaskFinish("Installation failed (exit " & $iInstExit & ")", $sFail, $sTarget, $sWorkspace, False, $sSap, $sVersion)
		Return
	EndIf
	Local $sNewRoot = _DlFindInstalledRoot($sSap, $mBeforeAdobe, $sInstallBase)
	_DlFinishInstalledApp($sSap, $sAppName, $sVersion, $sWorkspace, $sNewRoot, $sInstallBase)
EndFunc

Func _DlRunningAdobeApps()
	Local $aProcs = ProcessList()
	Local $aOut[0]
	If Not IsArray($aProcs) Then Return $aOut
	Local $mSeen = ObjCreate("Scripting.Dictionary")
	If Not IsObj($mSeen) Then Return $aOut
	For $i = 1 To $aProcs[0][0]
		Local $sName = $aProcs[$i][0]
		If StringRegExp($sName, "(?i)^(AfterFX|aerender|Adobe.*|Photoshop|Illustrator|InDesign|Premiere.*|Media Encoder.*|Acrobat.*|AcroCEF|AcroRd32|CCXProcess|Creative Cloud|CoreSync|dynamiclinkmanager|AAMUpdater|Set-up|setup)\.exe$") Then
			Local $sKey = StringLower($sName)
			If Not $mSeen.Exists($sKey) Then
				$mSeen.Item($sKey) = True
				_ArrayAdd($aOut, $sName)
			EndIf
		EndIf
	Next
	Return $aOut
EndFunc

Func _DlInstallerSetReady($sDir)
	If $sDir = "" Then Return False
	If Not FileExists($sDir & "\Set-up.exe") Then Return False
	If FileGetSize($sDir & "\Set-up.exe") <> 7638016 Then Return False
	If Not FileExists($sDir & "\packages") Then Return False
	If Not FileExists($sDir & "\resources") Then Return False
	If Not FileExists($sDir & "\resources\Config.xml") Then Return False
	If StringLower(_DiagnosticSHA256($sDir & "\Set-up.exe")) <> $g_sDlSetupHash Then Return False
	Return True
EndFunc

Func _DlWriteInstallerDownloadScript($sUrl, $sOutFile)
	Local $sScript = $g_sOVD_AUTO_DIR & "\installer_download.ps1"
	Local $sPS = "$ErrorActionPreference = 'Stop'" & @CRLF & _
			"$ProgressPreference = 'SilentlyContinue'" & @CRLF & _
			"try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }" & @CRLF & _
			"$uri = '" & StringReplace($sUrl, "'", "''") & "'" & @CRLF & _
			"$out = '" & StringReplace($sOutFile, "'", "''") & "'" & @CRLF & _
			"Invoke-WebRequest -Uri $uri -OutFile $out -UseBasicParsing -TimeoutSec 600" & @CRLF & _
			"if (-not (Test-Path -LiteralPath $out)) { throw 'The download did not create a file.' }" & @CRLF & _
			"if ((Get-Item -LiteralPath $out).Length -le 0) { throw 'The downloaded file is empty.' }" & @CRLF
	Local $h = FileOpen($sScript, BitOR($FO_OVERWRITE, $FO_UTF8))
	If $h = -1 Then Return ""
	FileWrite($h, $sPS)
	FileClose($h)
	Return $sScript
EndFunc

Func _DlWriteInstallerExtractScript($sZip)
	Local $sScript = $g_sOVD_AUTO_DIR & "\installer_extract.ps1"
	Local $sTmp = $g_sDlDownloadsDir & "\_installer_extract"
	Local $sPS = "$ErrorActionPreference = 'Stop'" & @CRLF & _
			"$ProgressPreference = 'SilentlyContinue'" & @CRLF & _
			"$zip = '" & StringReplace($sZip, "'", "''") & "'" & @CRLF & _
			"$tmp = '" & StringReplace($sTmp, "'", "''") & "'" & @CRLF & _
			"$cache = '" & StringReplace($g_sDlInstallerCacheDir, "'", "''") & "'" & @CRLF & _
			"if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }" & @CRLF & _
			"Add-Type -AssemblyName System.IO.Compression.FileSystem" & @CRLF & _
			"[System.IO.Compression.ZipFile]::ExtractToDirectory($zip, $tmp)" & @CRLF & _
			"$inner = Join-Path $tmp 'installer'" & @CRLF & _
			"if (-not (Test-Path -LiteralPath (Join-Path $inner 'Set-up.exe'))) { throw 'The installer layout was not found in the archive.' }" & @CRLF & _
			"if (Test-Path -LiteralPath $cache) { Remove-Item -LiteralPath $cache -Recurse -Force }" & @CRLF & _
			"[System.IO.Directory]::Move($inner, $cache)" & @CRLF & _
			"Remove-Item -LiteralPath $tmp -Recurse -Force" & @CRLF
	Local $h = FileOpen($sScript, BitOR($FO_OVERWRITE, $FO_UTF8))
	If $h = -1 Then Return ""
	FileWrite($h, $sPS)
	FileClose($h)
	Return $sScript
EndFunc

Func _DlDownloadInstallerSet(ByRef $bCancelled)
	$bCancelled = False
	If _DlInstallerSetReady($g_sDlInstallerCacheDir) Then Return True
	DirCreate($g_sOVD_AUTO_DIR)
	Local $sZip = $g_sDlDownloadsDir & "\_installer.zip"
	Local $sPart = $sZip & ".part"
	Local $sPS = @SystemDir & "\WindowsPowerShell\v1.0\powershell.exe"
	Local $sLog = $g_sOVD_AUTO_DIR & "\installer_download.log"
	Local $sExit = $g_sOVD_AUTO_DIR & "\installer_download.exit"
	Local $sExLog = $g_sOVD_AUTO_DIR & "\installer_extract.log"
	Local $sExExit = $g_sOVD_AUTO_DIR & "\installer_extract.exit"
	Local $aUrls, $sUrl, $sScript, $iExit, $bOk, $i
	If FileExists($sZip) Then
		If StringLower(_DiagnosticSHA256($sZip)) <> $g_sDlInstallerHash Then FileDelete($sZip)
	EndIf
	If Not FileExists($sZip) Then
		$aUrls = StringSplit($g_sDlInstallerUrls, "|", 2)
		$bOk = False
		For $i = 0 To UBound($aUrls) - 1
			$sUrl = $aUrls[$i]
			FileDelete($sPart)
			$sScript = _DlWriteInstallerDownloadScript($sUrl, $sPart)
			If $sScript = "" Then
				_DlTaskAppendLog("Could not create the installer download script." & @CRLF)
				ContinueLoop
			EndIf
			_DlTaskSetStep("Downloading the Adobe installer set (" & ($i + 1) & "/" & UBound($aUrls) & ")...")
			_DlTaskAppendLog(@CRLF & "Downloading the Adobe installer set from: " & $sUrl & @CRLF)
			$iExit = _DlRunHiddenCapture($sPS, '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' & $sScript & '"', $g_sOVD_AUTO_DIR, $sLog, $sExit, 1, True, $bCancelled, "Downloading the Adobe installer set...")
			If $bCancelled Then
				FileDelete($sPart)
				Return False
			EndIf
			If $iExit <> 0 Then
				_DlTaskAppendLog(@CRLF & _DlLogTail($sLog, 8))
				FileDelete($sPart)
				ContinueLoop
			EndIf
			If Not FileExists($sPart) Then
				_DlTaskAppendLog("The installer set download did not create a file." & @CRLF)
				ContinueLoop
			EndIf
			If StringLower(_DiagnosticSHA256($sPart)) <> $g_sDlInstallerHash Then
				_DlTaskAppendLog("The downloaded installer set failed its SHA-256 verification." & @CRLF)
				FileDelete($sPart)
				ContinueLoop
			EndIf
			FileDelete($sZip)
			If FileMove($sPart, $sZip, 1) Then
				$bOk = True
				ExitLoop
			EndIf
			_DlTaskAppendLog("Could not move the downloaded installer set into place." & @CRLF)
			FileDelete($sPart)
		Next
		If Not $bOk Then
			_DlTaskAppendLog("Could not download the Adobe installer set from any URL." & @CRLF)
			Return False
		EndIf
	EndIf
	_DlTaskSetStep("Extracting the Adobe installer set...")
	_DlTaskAppendLog("Extracting Set-up.exe, packages and resources..." & @CRLF)
	$sScript = _DlWriteInstallerExtractScript($sZip)
	If $sScript = "" Then
		_DlTaskAppendLog("Could not create the installer extract script." & @CRLF)
		Return False
	EndIf
	$iExit = _DlRunHiddenCapture($sPS, '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' & $sScript & '"', $g_sOVD_AUTO_DIR, $sExLog, $sExExit, 1, True, $bCancelled, "Extracting the Adobe installer set...")
	If $bCancelled Then Return False
	If $iExit <> 0 Then
		_DlTaskAppendLog(@CRLF & _DlLogTail($sExLog, 10))
		Return False
	EndIf
	If Not _DlInstallerSetReady($g_sDlInstallerCacheDir) Then
		_DlTaskAppendLog("The extracted Adobe installer set is incomplete or failed validation." & @CRLF)
		Return False
	EndIf
	FileDelete($sZip)
	Return True
EndFunc

Func _DlCopyInstallerSet($sWorkspace)
	If _DlInstallerSetReady($sWorkspace) Then Return True
	If Not _DlInstallerSetReady($g_sDlInstallerCacheDir) Then Return False
	If Not FileExists($sWorkspace) Then Return False
	If FileExists($sWorkspace & "\packages") Then DirRemove($sWorkspace & "\packages", 1)
	If FileExists($sWorkspace & "\resources") Then DirRemove($sWorkspace & "\resources", 1)
	FileDelete($sWorkspace & "\Set-up.exe")
	If Not FileCopy($g_sDlInstallerCacheDir & "\Set-up.exe", $sWorkspace & "\Set-up.exe", 1) Then Return False
	If Not DirCopy($g_sDlInstallerCacheDir & "\packages", $sWorkspace & "\packages", 1) Then Return False
	If Not DirCopy($g_sDlInstallerCacheDir & "\resources", $sWorkspace & "\resources", 1) Then Return False
	Return _DlInstallerSetReady($sWorkspace)
EndFunc

Func _DlEnsureInstallerSet($sWorkspace, ByRef $bCancelled)
	$g_sDlLastInstallError = ""
	If _DlInstallerSetReady($sWorkspace) Then Return True
	_DlTaskSetStep("Preparing the Adobe installer set...")
	If Not _DlInstallerSetReady($g_sDlInstallerCacheDir) Then
		_DlTaskAppendLog(@CRLF & "The Adobe installer set (Set-up.exe + packages + resources) is missing; downloading it..." & @CRLF)
		If Not _DlDownloadInstallerSet($bCancelled) Then
			If Not $bCancelled Then $g_sDlLastInstallError = "The Adobe installer set (Set-up.exe, packages and resources) could not be downloaded or extracted."
			Return False
		EndIf
	EndIf
	_DlTaskSetStep("Staging the Adobe installer set...")
	_DlTaskAppendLog("Staging Set-up.exe, packages and resources into the installer folder..." & @CRLF)
	If Not _DlCopyInstallerSet($sWorkspace) Then
		$g_sDlLastInstallError = "The Adobe installer set could not be copied into the installer folder."
		_DlTaskAppendLog("The Adobe installer set could not be staged into the installer folder." & @CRLF)
		Return False
	EndIf
	_DlTaskAppendLog("Adobe installer set ready." & @CRLF)
	Return True
EndFunc

Func _DlApplicationDataReady($sWorkspace)
	If $sWorkspace = "" Then Return False
	If Not FileExists($sWorkspace & "\products\driver.xml") Then Return False
	If Not FileExists($sWorkspace & "\.genp-appdata-ok") Then Return False
	Return True
EndFunc

Func _DlSaveApplicationJson($sWorkspace, $sSap, $sGuid, ByRef $sErr)
	If $sGuid = "" Then
		$sErr = "No build GUID was found for " & $sSap & "."
		Return False
	EndIf
	Local $sJson = _DlHttpGetText("https://cdn-ffc.oobesaas.adobe.com/core/v3/applications", $sGuid, $sErr)
	If $sErr <> "" Then Return False
	If StringLen($sJson) < 10 Or StringLeft(StringStripWS($sJson, 1), 1) <> "{" Then
		$sErr = "Adobe returned invalid application data for " & $sSap & "."
		Return False
	EndIf
	Local $sDir = $sWorkspace & "\products\" & $sSap
	If Not FileExists($sDir) Then DirCreate($sDir)
	If Not FileExists($sDir) Then
		$sErr = "Could not create " & $sDir & "."
		Return False
	EndIf
	Local $sFile = $sDir & "\application.json"
	Local $h = FileOpen($sFile, BitOR($FO_OVERWRITE, $FO_UTF8_NOBOM))
	If $h = -1 Then
		$sErr = "Could not write " & $sFile & "."
		Return False
	EndIf
	FileWrite($h, $sJson)
	FileClose($h)
	If FileGetSize($sFile) < 10 Then
		$sErr = "The written application.json for " & $sSap & " is empty."
		Return False
	EndIf
	Return True
EndFunc

Func _DlWriteApplicationJsonFiles($sWorkspace, $sSap, $sVersion, ByRef $sCdn, ByRef $sErr)
	$sErr = ""
	$sCdn = "https://ccmdls.adobe.com"
	$sSap = StringUpper(StringStripWS($sSap, 3))
	$sVersion = StringStripWS($sVersion, 3)
	If $sWorkspace = "" Or $sSap = "" Or $sVersion = "" Then
		$sErr = "Missing workspace, SAP code or version."
		Return False
	EndIf
	Local $sUrl = "https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v6/products/all?_type=xml&channel=ccm&channel=sti&platform=win64,win32&productType=Desktop"
	Local $sXml = _DlHttpGetText($sUrl, "", $sErr)
	If $sErr <> "" Then Return False
	Local $oXml = ObjCreate("MSXML2.DOMDocument.6.0")
	If Not IsObj($oXml) Then $oXml = ObjCreate("MSXML2.DOMDocument")
	If Not IsObj($oXml) Then
		$sErr = "MSXML is not available."
		Return False
	EndIf
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oXml.async = False
	$oXml.resolveExternals = False
	$oXml.validateOnParse = False
	If $g_bComError Or Not $oXml.loadXML($sXml) Then
		$sErr = "The Adobe manifest could not be parsed."
		Return False
	EndIf
	Local $oCdn = $oXml.selectSingleNode("/response/channels/channel/cdn/secure")
	If IsObj($oCdn) Then
		If StringStripWS($oCdn.text, 3) <> "" Then $sCdn = StringStripWS($oCdn.text, 3)
	EndIf
	Local $oProducts = $oXml.selectNodes("/response/channels/channel/products/product")
	If Not IsObj($oProducts) Then $oProducts = $oXml.selectNodes("//channels/channel/products/product")
	If Not IsObj($oProducts) Or $oProducts.length = 0 Then
		$sErr = "The Adobe manifest contained no products."
		Return False
	EndIf
	Local $oMainLs = 0
	For $i = 0 To $oProducts.length - 1
		Local $oProd = $oProducts.item($i)
		If $oProd.getAttribute("id") <> $sSap Or $oProd.getAttribute("version") <> $sVersion Then ContinueLoop
		Local $oPlats = $oProd.selectNodes("platforms/platform")
		For $j = 0 To $oPlats.length - 1
			Local $oPlat = $oPlats.item($j)
			Local $oLsNodes = $oPlat.selectNodes("languageSet")
			If $oLsNodes.length = 0 Then ContinueLoop
			Local $oLs = $oLsNodes.item(0)
			If $oLs.getAttribute("buildGuid") = "" Then ContinueLoop
			If $oPlat.getAttribute("id") = "win64" Then
				$oMainLs = $oLs
				ExitLoop
			EndIf
			If Not IsObj($oMainLs) Then $oMainLs = $oLs
		Next
		If IsObj($oMainLs) Then ExitLoop
	Next
	If Not IsObj($oMainLs) Then
		$sErr = "No Windows build was found for " & $sSap & " " & $sVersion & "."
		Return False
	EndIf
	If Not _DlSaveApplicationJson($sWorkspace, $sSap, $oMainLs.getAttribute("buildGuid"), $sErr) Then Return False
	Local $oDeps = $oMainLs.selectNodes("dependencies/dependency")
	If IsObj($oDeps) Then
		For $d = 0 To $oDeps.length - 1
			Local $oDep = $oDeps.item($d)
			Local $oSap = $oDep.selectNodes("sapCode")
			Local $oBase = $oDep.selectNodes("baseVersion")
			If $oSap.length = 0 Or $oBase.length = 0 Then ContinueLoop
			Local $sDepSap = StringUpper(StringStripWS($oSap.item(0).text, 3))
			Local $sDepBase = StringStripWS($oBase.item(0).text, 3)
			Local $sDepGuid = _DlPlanFindBuildGuid($oProducts, $sDepSap, $sDepBase)
			If $sDepGuid = "" Then
				$sErr = "No Windows build was found for dependency " & $sDepSap & " " & $sDepBase & "."
				Return False
			EndIf
			If Not _DlSaveApplicationJson($sWorkspace, $sDepSap, $sDepGuid, $sErr) Then Return False
		Next
	EndIf
	If $g_bComError Then
		$sErr = "The Adobe manifest could not be read completely."
		Return False
	EndIf
	Return True
EndFunc

Func _DlWritePackageCompleteScript($sWorkspace, $sLang, $sCdn)
	DirCreate($g_sOVD_AUTO_DIR)
	Local $sScript = $g_sOVD_AUTO_DIR & "\complete_packages.ps1"
	Local $sRoot = $sWorkspace & "\products"
	Local $sPS = "$ErrorActionPreference = 'Stop'" & @CRLF & _
			"$ProgressPreference = 'SilentlyContinue'" & @CRLF & _
			"try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }" & @CRLF & _
			"$root = '" & StringReplace($sRoot, "'", "''") & "'" & @CRLF & _
			"$cdn = '" & StringReplace($sCdn, "'", "''") & "'" & @CRLF & _
			"$lang = '" & StringReplace($sLang, "'", "''") & "'" & @CRLF & _
			"$missing = 0" & @CRLF & _
			"foreach ($dir in @(Get-ChildItem -LiteralPath $root -Directory)) {" & @CRLF & _
			"  $json = Join-Path $dir.FullName 'application.json'" & @CRLF & _
			"  if (-not (Test-Path -LiteralPath $json)) { continue }" & @CRLF & _
			"  $app = Get-Content -LiteralPath $json -Raw -Encoding UTF8 | ConvertFrom-Json" & @CRLF & _
			"  if (-not $app.Packages -or -not $app.Packages.Package) { continue }" & @CRLF & _
			"  foreach ($pkg in @($app.Packages.Package)) {" & @CRLF & _
			"    $path = [string]$pkg.Path" & @CRLF & _
			"    if (-not $path) { continue }" & @CRLF & _
			"    $cond = [string]$pkg.Condition" & @CRLF & _
			"    if ($cond) {" & @CRLF & _
			"      if (($cond -match '\[OSProcessorFamily\]==32-bit') -and ($cond -notmatch '\[OSProcessorFamily\]==64-bit')) { continue }" & @CRLF & _
			"      if ($cond -match '\[installLanguage\]==') {" & @CRLF & _
			"        if ($lang -ne 'ALL') {" & @CRLF & _
			"          $langs = @([regex]::Matches($cond, '\[installLanguage\]==([A-Za-z0-9_]+)') | ForEach-Object { $_.Groups[1].Value })" & @CRLF & _
			"          if ($langs.Count -gt 0 -and ($langs -notcontains $lang)) { continue }" & @CRLF & _
			"        }" & @CRLF & _
			"      }" & @CRLF & _
			"    }" & @CRLF & _
			"    $leaf = [IO.Path]::GetFileName(($path -split '\?')[0])" & @CRLF & _
			"    if (-not $leaf) { continue }" & @CRLF & _
			"    $dst = Join-Path $dir.FullName $leaf" & @CRLF & _
			"    if (Test-Path -LiteralPath $dst) {" & @CRLF & _
			"      if ($pkg.DownloadSize -and ((Get-Item -LiteralPath $dst).Length -ne [int64]$pkg.DownloadSize)) {" & @CRLF & _
			"        Remove-Item -LiteralPath $dst -Force" & @CRLF & _
			"      } else { continue }" & @CRLF & _
			"    }" & @CRLF & _
			"    $missing++" & @CRLF & _
			"    Write-Output ('Downloading missing package: ' + $dir.Name + '\' + $leaf)" & @CRLF & _
			"    $url = $cdn.TrimEnd('/') + '/' + $path.TrimStart('/')" & @CRLF & _
			"    $tmp = $dst + '.part'" & @CRLF & _
			"    $ok = $false" & @CRLF & _
			"    for ($attempt = 1; $attempt -le 3 -and -not $ok; $attempt++) {" & @CRLF & _
			"      try {" & @CRLF & _
			"        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }" & @CRLF & _
			"        Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing -UserAgent 'Creative Cloud' -Headers @{ 'Accept-Encoding' = 'identity' }" & @CRLF & _
			"        if ($pkg.DownloadSize -and ((Get-Item -LiteralPath $tmp).Length -ne [int64]$pkg.DownloadSize)) { throw 'File size mismatch' }" & @CRLF & _
			"        Move-Item -LiteralPath $tmp -Destination $dst -Force" & @CRLF & _
			"        $ok = $true" & @CRLF & _
			"      } catch {" & @CRLF & _
			"        Write-Output ('  attempt ' + $attempt + ' failed: ' + $_.Exception.Message)" & @CRLF & _
			"      }" & @CRLF & _
			"    }" & @CRLF & _
			"    if (-not $ok) { throw ('Could not download ' + $leaf + ' from ' + $url) }" & @CRLF & _
			"  }" & @CRLF & _
			"}" & @CRLF & _
			"Write-Output ('Missing package downloads completed: ' + $missing)" & @CRLF
	Local $h = FileOpen($sScript, BitOR($FO_OVERWRITE, $FO_UTF8))
	If $h = -1 Then Return ""
	FileWrite($h, $sPS)
	FileClose($h)
	Return $sScript
EndFunc

Func _DlCompletePackages($sWorkspace, $sLang, $sCdn, ByRef $bCancelled)
	Local $sScript = _DlWritePackageCompleteScript($sWorkspace, $sLang, $sCdn)
	If $sScript = "" Then
		_DlTaskAppendLog("Could not create the Adobe package completion script." & @CRLF)
		Return False
	EndIf
	Local $sPS = @SystemDir & "\WindowsPowerShell\v1.0\powershell.exe"
	Local $sLog = $g_sOVD_AUTO_DIR & "\complete_packages.log"
	Local $sExit = $g_sOVD_AUTO_DIR & "\complete_packages.exit"
	_DlTaskSetStep("Checking the Adobe package set...")
	Local $iExit = _DlRunHiddenCapture($sPS, '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' & $sScript & '"', $g_sOVD_AUTO_DIR, $sLog, $sExit, 1, True, $bCancelled, "Completing the Adobe package set...")
	If $bCancelled Then Return False
	If $iExit <> 0 Then
		_DlTaskAppendLog(@CRLF & "The Adobe package set could not be completed." & @CRLF)
		Return False
	EndIf
	Return True
EndFunc

Func _DlEnsureApplicationData($sWorkspace, ByRef $bCancelled)
	$g_sDlLastInstallError = ""
	If _DlApplicationDataReady($sWorkspace) Then Return True
	Local $sDriver = $sWorkspace & "\products\driver.xml"
	If Not FileExists($sDriver) Then
		$g_sDlLastInstallError = "The downloaded installer set has no products\driver.xml."
		_DlTaskAppendLog(@CRLF & "products\driver.xml is missing; the Adobe application data cannot be prepared." & @CRLF)
		Return False
	EndIf
	Local $sText = FileRead($sDriver)
	Local $aSap = StringRegExp($sText, "<SAPCode>\s*([^<\s]+)\s*</SAPCode>", 1)
	Local $aVer = StringRegExp($sText, "<CodexVersion>\s*([^<\s]+)\s*</CodexVersion>", 1)
	Local $aLang = StringRegExp($sText, "<InstallLanguage>\s*([^<\s]+)\s*</InstallLanguage>", 1)
	If Not IsArray($aSap) Or Not IsArray($aVer) Then
		$g_sDlLastInstallError = "products\driver.xml is missing the product code or version."
		_DlTaskAppendLog(@CRLF & "products\driver.xml is missing the product code or version." & @CRLF)
		Return False
	EndIf
	Local $sSap = StringUpper($aSap[0]), $sVersion = $aVer[0], $sLang = "en_US"
	If IsArray($aLang) Then
		If $aLang[0] <> "" Then $sLang = $aLang[0]
	EndIf
	Local $sCdn = "", $sErr = ""
	_DlTaskSetStep("Fetching Adobe application data...")
	_DlTaskAppendLog(@CRLF & "Fetching Application.json for " & $sSap & " " & $sVersion & " and its dependencies..." & @CRLF)
	If Not _DlWriteApplicationJsonFiles($sWorkspace, $sSap, $sVersion, $sCdn, $sErr) Then
		$g_sDlLastInstallError = "Could not fetch or write Adobe's Application.json data: " & $sErr
		_DlTaskAppendLog("Could not fetch Application.json: " & $sErr & @CRLF)
		Return False
	EndIf
	If Not _DlCompletePackages($sWorkspace, $sLang, $sCdn, $bCancelled) Then
		If Not $bCancelled Then $g_sDlLastInstallError = "The Adobe package set could not be completed. See the detailed install log for the failing package."
		Return False
	EndIf
	Local $h = FileOpen($sWorkspace & "\.genp-appdata-ok", BitOR($FO_OVERWRITE, $FO_UTF8_NOBOM))
	If $h <> -1 Then
		FileWrite($h, "ok")
		FileClose($h)
	EndIf
	_DlTaskAppendLog("Adobe application data and package set are ready." & @CRLF)
	Return True
EndFunc

Func _DlFindWorkspaceCli($sStage, $sSap, $sVersion, $sOutFile)
	Local $sFound = _DlFindWorkspace($sSap, $sVersion, $sStage)
	Local $h = FileOpen($sOutFile, $FO_OVERWRITE)
	If $h = -1 Then Return 1
	FileWrite($h, $sFound)
	FileClose($h)
	Return 0
EndFunc

Func _DlStartFlow($bInstall)
	Local $sSap, $sAppName, $sVersion, $sLangCode, $sLangLabel
	If $g_bUiHeadless Then
		$sSap = StringUpper($g_sUiInstallSap)
		$sVersion = $g_sUiInstallVersion
		$sLangCode = $g_sUiInstallLang
		$sAppName = _DlFriendlyAppName($sSap)
		If $sAppName = "" Then $sAppName = $sSap
		$sLangLabel = $sLangCode
	Else
		If Not _DlResolveSelection($sSap, $sAppName, $sVersion, $sLangCode, $sLangLabel) Then Return
	EndIf
	DirCreate($g_sDlDownloadsDir)
	Local $sStage = $g_sDlDownloadsDir
	Local $sInstallErr = ""
	Local $sInstallBase = _DlResolveInstallDir($sInstallErr)
	_DlTaskOpen("Adobe " & $sAppName & " " & $sVersion, "Preparing Adobe downloader...")
	If StringUpper($sSap) = "KCCC" Then
		_DlSetStatus("Creative Cloud cannot be downloaded by GenP-Auto.")
		_DlTaskAppendLog("Creative Cloud (KCCC) is installed with Adobe's official installer, not through the embedded downloader." & @CRLF)
		_DlTaskFinish("Not supported", "Creative Cloud cannot be downloaded by GenP-Auto. Install Creative Cloud from Adobe's official website, then use GenP-Auto to scan and patch your Adobe apps.")
		Return
	EndIf
	If $sInstallErr <> "" Then
		_DlSetStatus("Invalid installation folder.")
		_DlTaskFinish("Invalid install folder", $sInstallErr)
		Return
	EndIf
	If $sInstallBase <> "" Then
		If FileExists($sInstallBase) Then
			If Not StringInStr(FileGetAttrib($sInstallBase), "D") Then
				_DlSetStatus("Invalid installation folder.")
				_DlTaskFinish("Invalid install folder", "The installation location is a file, not a folder:" & @CRLF & $sInstallBase)
				Return
			EndIf
		ElseIf Not DirCreate($sInstallBase) Then
			_DlSetStatus("Invalid installation folder.")
			_DlTaskFinish("Invalid install folder", "The installation folder could not be created:" & @CRLF & $sInstallBase)
			Return
		EndIf
	EndIf
	Local $mBeforeAdobe = _DlSnapshotAdobeDirs($sInstallBase)
	_DlTaskSetStage("DOWNLOAD")
	_DlTaskAppendLog("App: " & $sAppName & " (" & $sSap & ")" & @CRLF & "Version: " & $sVersion & @CRLF & _
			"Language: " & $sLangLabel & @CRLF & "Download folder: " & $sStage & @CRLF)
	If $sInstallBase <> "" Then _DlTaskAppendLog("Install folder: " & $sInstallBase & @CRLF)
	If StringUpper($sSap) = "APRO" Then
		_DlStartDirectManifestFlow($sSap, $sAppName, $sVersion, $sLangCode, $sLangLabel, $sInstallBase, $mBeforeAdobe, $sStage, $bInstall)
		Return
	EndIf
	Local $sOvdExe = _DlEnsureOvdExe()
	If $sOvdExe = "" Then
		_DlTaskFinish("Error", "Could not extract the Adobe downloader (main.exe).")
		_DlSetStatus("Error: Adobe downloader could not be extracted.")
		Return
	EndIf
	Local $bCancelled = False
	_DlTaskAppendLog("Preparing download plan..." & @CRLF)
	Local $iPlanTotal = _DlGetPlanTotalBytes($sSap, $sVersion, $bCancelled)
	If $bCancelled Then
		_DlSetStatus("Download cancelled.")
		_DlTaskFinish("Cancelled", "Download cancelled before it started.")
		Return
	EndIf
	If $iPlanTotal > 0 Then
		_DlTaskAppendLog("Expected download size: " & _DlFormatBytes($iPlanTotal) & @CRLF)
	Else
		_DlTaskAppendLog("Download size could not be determined; progress will be approximate." & @CRLF)
	EndIf
	If $iPlanTotal > 0 Then
		Local $sExistingWs = _DlFindWorkspace($sSap, $sVersion, $sStage)
		Local $iExistingBytes = 0
		If $sExistingWs <> "" Then $iExistingBytes = Number(DirGetSize($sExistingWs))
		If $iExistingBytes < 0 Then $iExistingBytes = 0
		Local $iNeedBytes = $iPlanTotal - $iExistingBytes
		If $iNeedBytes < 0 Then $iNeedBytes = 0
		$iNeedBytes += 314572800 ; reserve roughly 300 MB for the installer set and metadata
		Local $iFreeBytes = Number(DriveSpaceFree($sStage)) * 1048576
		If $iFreeBytes < $iNeedBytes Then
			_DlTaskAppendLog("Free disk space check failed: " & _DlFormatBytes($iFreeBytes) & " available, about " & _DlFormatBytes($iNeedBytes) & " needed." & @CRLF)
			_DlSetStatus("Not enough free disk space.")
			_DlTaskFinish("Not enough disk space", "The download needs about " & _DlFormatBytes($iNeedBytes) & " free space on " & $sStage & ", but only " & _DlFormatBytes($iFreeBytes) & " is available." & @CRLF & @CRLF & "Free up disk space or clean up old installer sources, then try again.")
			Return
		EndIf
		_DlTaskAppendLog("Free disk space: " & _DlFormatBytes($iFreeBytes) & " available, about " & _DlFormatBytes($iNeedBytes) & " needed." & @CRLF)
	EndIf
	If $g_idDlTaskBar > 0 Then GUICtrlSetData($g_idDlTaskBar, 0)
	Local $sLog = $g_sOVD_AUTO_DIR & "\ovd.log"
	Local $sExit = $g_sOVD_AUTO_DIR & "\ovd.exit"
	Local $sArgs = '-l ' & $sLangCode & ' -s ' & $sSap & ' -v ' & $sVersion & ' -d "' & $sStage & '" -u 6 --skipExisting'
	Local $iExit = _DlRunHiddenCapture($sOvdExe, $sArgs, $g_sOVD_AUTO_DIR, $sLog, $sExit, 1, True, $bCancelled, _
			"Downloading Adobe packages...", $iPlanTotal, $sStage, "Install_" & $sSap & "_" & $sVersion & "_*")
	If $bCancelled Then
		_DlSetStatus("Download cancelled.")
		_DlTaskFinish("Cancelled", "Download cancelled. Completed packages are reused on the next run.")
		Return
	EndIf
	If $iExit <> 0 Then
		_DlTaskAppendLog(@CRLF & _DlLogTail($sLog, 12))
		If $iExit = -4 Then
			_DlSetStatus("Download stalled. Run the install again to resume.")
			_DlTaskFinish("Download stalled", "The Adobe downloader made no progress for " & $g_iDlStallSeconds & _
					" seconds and was stopped. Packages that were already downloaded are kept. Check your Internet connection, VPN, proxy or firewall, then run the install again to resume from the completed packages.")
			Return
		EndIf
		_DlSetStatus("Download failed (exit " & $iExit & ").")
		_DlTaskFinish("Download failed (exit " & $iExit & ")", "The Adobe downloader could not finish. See the log above for details.")
		Return
	EndIf
	Local $sOvdOut = FileRead($sLog)
	If StringInStr($sOvdOut, "DOWNLOAD COMPLETE") = 0 Or StringInStr($sOvdOut, "DOWNLOAD INCOMPLETE") > 0 Then
		_DlTaskAppendLog(@CRLF & _DlLogTail($sLog, 12))
		_DlSetStatus("Download was not verified.")
		_DlTaskFinish("Download not verified", "The downloader did not report a completed download. The Adobe installer was not run.")
		Return
	EndIf
	Local $sWorkspace = _DlFindWorkspace($sSap, $sVersion, $sStage)
	If $sWorkspace = "" Then
		_DlSetStatus("Downloaded installer set was not found.")
		_DlTaskFinish("Installer set not found", "The downloader finished, but no complete installer folder was found in " & $sStage & ".")
		Return
	EndIf
	Local $sFolder = _MigrateBaseName($sWorkspace)
	Local $sFolderPrefix = "Install_" & $sSap & "_" & $sVersion & "_"
	Local $sActualLang = ""
	If StringLeft($sFolder, StringLen($sFolderPrefix)) = $sFolderPrefix Then $sActualLang = StringMid($sFolder, StringLen($sFolderPrefix) + 1)
	_DlTaskAppendLog(@CRLF & "Installer set: " & $sWorkspace & @CRLF)
	If $sActualLang <> "" And $sActualLang <> $sLangCode Then
		_DlTaskAppendLog("Language '" & $sLangCode & "' was not offered by this build; downloaded language pack: " & $sActualLang & @CRLF)
	EndIf
	$bCancelled = False
	_DlTaskSetStage("INSTALLER DATA")
	Local $bPrepared = _DlEnsureApplicationData($sWorkspace, $bCancelled)
	If $bPrepared Then $bPrepared = _DlEnsureInstallerSet($sWorkspace, $bCancelled)
	If Not $bPrepared Then
		If $bCancelled Then
			_DlSetStatus("Installer data download cancelled.")
			_DlTaskFinish("Cancelled", "The Adobe installer data download was cancelled. The downloaded app packages remain in " & $sWorkspace & ".")
		Else
			Local $sPrepError = _DlInstallPrepErrorText()
			_DlSetStatus("Adobe installer data could not be prepared. " & $sPrepError)
			_DlTaskFinish("Installer data error", "GenP-Auto could not prepare Adobe's application data or installer set. " & $sPrepError & @CRLF & @CRLF & "Open the full log for the detailed install log. Completed packages are kept, so a retry does not download them again.")
		EndIf
		Return
	EndIf
	If $sInstallBase <> "" Then
		Local $sDriverErr = ""
		If Not _DlSetDriverInstallDir($sWorkspace, $sInstallBase, $sDriverErr) Then
			_DlTaskAppendLog(@CRLF & "The installation folder could not be written to products\driver.xml: " & $sDriverErr & @CRLF)
			_DlSetStatus("The installation folder could not be applied.")
			_DlTaskFinish("Install folder error", "GenP-Auto could not set the installation folder in Adobe's products\driver.xml: " & $sDriverErr)
			Return
		EndIf
	EndIf
	If Not $bInstall Then
		_DlTaskAppendLog("Installer set ready: " & $sWorkspace & @CRLF)
		_DlSetStatus("Download complete: " & $sAppName & " " & $sVersion)
		_DlTaskFinish("Download complete", "Download complete: " & $sWorkspace & @CRLF & "The installer set is ready. Right-click Set-up.exe and choose 'Run as administrator', or use 'Run installer manually' on the Downloads tab.")
		Return
	EndIf
	Local $sSetup = _DlFindSetupExe($sWorkspace)
	If $sSetup = "" Then
		_DlSetStatus("The Adobe installer was not found.")
		_DlTaskFinish("Installer missing", "Set-up.exe was not found in " & $sWorkspace & ".")
		Return
	EndIf
	Local $sInstLog = $g_sOVD_AUTO_DIR & "\install.log"
	Local $sInstExit = $g_sOVD_AUTO_DIR & "\install.exit"
	_DlTaskSetStage("INSTALL")
	_DlTaskSetStep("Installing " & $sAppName & " " & $sVersion & " (silent, please wait)...")
	$bCancelled = False
	Local $iInstExit = _DlRunHiddenCapture($sSetup, "--silent=1", $sWorkspace, $sInstLog, $sInstExit, 2, True, $bCancelled, "Installing with Adobe's installer...")
	If $bCancelled Then
		_DlSetStatus("Installation cancelled.")
		_DlTaskFinish("Cancelled", "Installation cancelled. The app may be partially installed and may need to be reinstalled.")
		Return
	EndIf
	If $iInstExit <> 0 Then
		_DlTaskAppendLog(@CRLF & _DlLogTail($sInstLog, 12))
		Local $aRunningApps = _DlRunningAdobeApps()
		Local $sFail = "Adobe's installer returned an error." & @CRLF & @CRLF
		If UBound($aRunningApps) > 0 Then
			$sFail &= "Adobe programs still running: " & _ArrayToString($aRunningApps, ", ") & @CRLF & @CRLF
		EndIf
		$sFail &= "The installer set is complete. You can also run Set-up.exe yourself:" & @CRLF & _
				$sSetup & @CRLF & @CRLF & _
				"1. Close all Adobe apps, including older versions that are still running." & @CRLF & _
				"2. Right-click Set-up.exe and choose 'Run as administrator'." & @CRLF & _
				"3. After installation, use Search and Patch on the Main tab." & @CRLF & @CRLF & _
				"Or click 'Run installer manually' below."
		_DlSetStatus("Installation failed (exit " & $iInstExit & "). You can run Set-up.exe manually from the Downloads tab.")
		_DlSetLastResult("Installation failed. Close all Adobe apps, then run Set-up.exe as administrator from the installer folder, or use 'Run installer manually'.")
		_DlTaskFinish("Installation failed (exit " & $iInstExit & ")", $sFail, $sSetup, $sWorkspace, False, $sSap, $sVersion)
		Return
	EndIf
	Local $sNewRoot = _DlFindInstalledRoot($sSap, $mBeforeAdobe, $sInstallBase)
	_DlFinishInstalledApp($sSap, $sAppName, $sVersion, $sWorkspace, $sNewRoot, $sInstallBase)
EndFunc

Func _DlFinishInstalledApp($sSap, $sAppName, $sVersion, $sWorkspace, $sNewRoot, $sInstallBase)
	_DlTaskSetStage("MIGRATE")
	Local $sMigMsg = _DlAutoMigrate($sSap, $sNewRoot, $sVersion, $sInstallBase)
	Local $bPatchQueued = False
	If $sNewRoot <> "" Then
		_DlTaskSetStage("PATCH")
		_DlTaskSetStep("Preparing automatic patch...")
		$bPatchQueued = _DlPrepareAutoPatch($sNewRoot)
	EndIf
	Local $sCleanupMsg = ""
	If _DlCleanupEnabled() And $sWorkspace <> "" Then
		Local $iWorkspaceSize = Number(DirGetSize($sWorkspace))
		If _DlRemoveWorkspace($sWorkspace) Then
			$sCleanupMsg = "Downloaded installer sources were removed (freed " & _DlFormatBytes($iWorkspaceSize) & ")."
			_DlTaskAppendLog(@CRLF & $sCleanupMsg & @CRLF)
		Else
			_DlTaskAppendLog(@CRLF & "The downloaded installer sources could not be removed: " & $sWorkspace & @CRLF)
		EndIf
	EndIf
	Local $sFinal = "Installed Adobe " & $sAppName & " " & $sVersion
	If $sNewRoot <> "" Then $sFinal &= " into " & $sNewRoot
	$sFinal &= "."
	If $sMigMsg <> "" Then $sFinal &= " " & $sMigMsg
	If $sCleanupMsg <> "" Then $sFinal &= " " & $sCleanupMsg
	If $g_bUiHeadless Then
		If $sNewRoot = "" Then
			$g_bUiPatchOk = False
			$g_sUiPatchSummary = " The install folder was not detected; nothing was patched."
			$sFinal &= $g_sUiPatchSummary
		Else
			$sFinal &= " " & $g_sUiPatchSummary
		EndIf
		_DlSetStatus($sFinal)
		_DlLog("Installed " & $sAppName & " " & $sVersion)
		If $g_bUiPatchOk Then
			_DlTaskFinish("Finished", $sFinal)
		Else
			_DlTaskFinish("Not finished", $sFinal)
		EndIf
		Return
	EndIf
	If $bPatchQueued Then
		$sFinal &= " The new installation is being patched automatically."
	ElseIf $sNewRoot = "" Then
		$sFinal &= " The install folder was not detected; run Search and Patch on the Main tab."
	Else
		$sFinal &= " No patchable files were queued; run Search and Patch on the Main tab."
	EndIf
	_DlSetStatus($sFinal)
	_DlLog("Installed " & $sAppName & " " & $sVersion)
	If $bPatchQueued Then
		_DlTaskSetStep("Finished - starting the automatic patch...")
		_DlTaskFinish("Finished", $sFinal, "", "", True)
	Else
		_DlTaskFinish("Finished", $sFinal)
	EndIf
EndFunc

Func _DlRunManualInstaller()
	Local $sWorkspace = ""
	Local $sAppLabel = GUICtrlRead($idDlAppCombo)
	Local $iApp = _DlFindIndex($g_aDlAppNames, $sAppLabel)
	Local $sSelVer = GUICtrlRead($idDlVersionCombo)
	If $iApp >= 0 And StringRegExp($sSelVer, "^[0-9A-Za-z._-]+$") Then
		$sWorkspace = _DlFindWorkspace($g_aDlAppSaps[$iApp], $sSelVer, $g_sDlDownloadsDir)
	EndIf
	If $sWorkspace = "" Then $sWorkspace = _DlFindNewestWorkspace($g_sDlDownloadsDir)
	If $sWorkspace = "" Then
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Run installer manually", _
				"No complete installer set was found in:" & @CRLF & $g_sDlDownloadsDir & @CRLF & @CRLF & _
				"Download the app first (Download only or Download and install), then try again.")
		_DlSetStatus("No complete installer set found. Download it first.")
		Return False
	EndIf
	Local $bDirect = _DlIsDirectWorkspace($sWorkspace)
	Local $sSap = "", $sVer = ""
	If $iApp >= 0 Then $sSap = $g_aDlAppSaps[$iApp]
	If StringRegExp($sSelVer, "^[0-9A-Za-z._-]+$") Then $sVer = $sSelVer
	If $sSap = "" Or $sVer = "" Then
		Local $aWsInfo = _DlWorkspaceAppInfo($sWorkspace)
		If $sSap = "" Then $sSap = $aWsInfo[0]
		If $sVer = "" Then $sVer = $aWsInfo[1]
	EndIf
	Local $aRunning = _DlRunningAdobeApps()
	Local $sMsg = "Start Adobe's installer manually?" & @CRLF & @CRLF & $sWorkspace & @CRLF & @CRLF
	If UBound($aRunning) > 0 Then
		$sMsg &= "Close these Adobe programs first, otherwise the installation can fail:" & @CRLF & _
				_ArrayToString($aRunning, ", ") & @CRLF & @CRLF
	Else
		$sMsg &= "Close all Adobe programs before installing." & @CRLF & @CRLF
	EndIf
	If $bDirect Then
		$sMsg &= "The downloaded Adobe installer opens in its normal window." & @CRLF & _
				"After it finishes, GenP-Auto migrates plugins and presets and patches the app automatically." & @CRLF & @CRLF & "Start now?"
	Else
		$sMsg &= "If needed, GenP-Auto downloads missing Adobe application data and the installer set (about 178 MiB) first." & @CRLF & _
				"The installer opens in its normal window. After it finishes, GenP-Auto migrates plugins and presets and patches the app automatically." & @CRLF & @CRLF & "Start now?"
	EndIf
	If MsgBox(BitOR($MB_YESNO, $MB_ICONQUESTION), "Run installer manually", $sMsg) <> $IDYES Then Return False
	If Not $bDirect Then
		If Not _DlApplicationDataReady($sWorkspace) Or Not _DlInstallerSetReady($sWorkspace) Then
			If $g_iDlTaskDlg > 0 Then Return False
			_DlTaskOpen("Installing manually", "Preparing the Adobe installer data...")
			Local $bPrepCancelled = False
			Local $bPrepared = _DlEnsureApplicationData($sWorkspace, $bPrepCancelled)
			If $bPrepared Then $bPrepared = _DlEnsureInstallerSet($sWorkspace, $bPrepCancelled)
			If $bPrepared Then
				_DlTaskClose()
			Else
				If $bPrepCancelled Then
					_DlTaskFinish("Cancelled", "Preparing the Adobe installer data was cancelled.")
				Else
					Local $sManualPrepError = _DlInstallPrepErrorText()
					_DlTaskFinish("Installer data error", "GenP-Auto could not prepare Adobe's application data or installer set. " & $sManualPrepError & " See the detailed install log for details.")
				EndIf
				If Not $bPrepCancelled Then _DlSetStatus("Adobe installer data could not be prepared. " & $g_sDlLastInstallError)
				Return False
			EndIf
		EndIf
	EndIf
	Local $sSetup = _DlFindSetupExe($sWorkspace)
	If $sSetup = "" Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Run installer manually", _
				"The Adobe installer was not found in:" & @CRLF & $sWorkspace)
		Return False
	EndIf
	Local $sInstallErr = ""
	Local $sInstallBase = _DlResolveInstallDir($sInstallErr)
	If $sInstallErr <> "" Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Run installer manually", $sInstallErr)
		Return False
	EndIf
	If $sInstallBase <> "" And Not FileExists($sInstallBase) Then
		If Not DirCreate($sInstallBase) Then
			MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Run installer manually", _
					"The installation folder could not be created:" & @CRLF & $sInstallBase)
			Return False
		EndIf
	EndIf
	If Not $bDirect Then
		If $sInstallBase <> "" Then
			If Not _DlSetDriverInstallDir($sWorkspace, $sInstallBase, $sInstallErr) Then
				MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Run installer manually", _
						"The installation folder could not be set in Adobe's products\driver.xml:" & @CRLF & $sInstallErr)
				Return False
			EndIf
		EndIf
	EndIf
	Return _DlStartManualSetup($sSetup, $sWorkspace, $sSap, $sVer)
EndFunc

Func _DlWorkspaceAppInfo($sWorkspace)
	Local $aInfo[2] = ["", ""]
	If $sWorkspace = "" Then Return $aInfo
	Local $aParts = StringSplit(_MigrateBaseName($sWorkspace), "_")
	If UBound($aParts) >= 4 And StringLower($aParts[1]) = "install" Then
		$aInfo[0] = StringUpper($aParts[2])
		$aInfo[1] = $aParts[3]
	EndIf
	Return $aInfo
EndFunc

Func _DlFriendlyAppName($sSap)
	If StringUpper($sSap) = "APRO" Then Return "Acrobat"
	If StringUpper($sSap) = "KCCC" Then Return "Creative Cloud"
	Local $i = _DlFindIndex($g_aDlAppSaps, StringUpper($sSap))
	If $i >= 0 Then Return $g_aDlAppNames[$i]
	Return ""
EndFunc

Func _DlInstalledRootVersion($sSap, $sRoot)
	Local $aInfo = _MigrateAppInfo($sSap)
	If Not IsArray($aInfo) Or UBound($aInfo) < 3 Or $sRoot = "" Then Return ""
	Local $sExe = $sRoot & "\" & $aInfo[2]
	If Not FileExists($sExe) Then Return ""
	Return FileGetVersion($sExe)
EndFunc

Func _DlStartManualSetup($sSetup, $sWorkspace, $sSap = "", $sVersion = "")
	If Not FileExists($sSetup) Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Run installer manually", "The Adobe installer was not found:" & @CRLF & $sSetup)
		Return False
	EndIf
	If $sSap = "" Or $sVersion = "" Then
		Local $aWsInfo = _DlWorkspaceAppInfo($sWorkspace)
		If $sSap = "" Then $sSap = $aWsInfo[0]
		If $sVersion = "" Then $sVersion = $aWsInfo[1]
	EndIf
	Local $mBefore = _DlSnapshotAdobeDirs(_DlConfiguredInstallDir())
	Local $iPid = Run('"' & $sSetup & '"', $sWorkspace, @SW_SHOW)
	If $iPid = 0 Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Run installer manually", _
				"Adobe's installer could not be started." & @CRLF & @CRLF & _
				"Run Set-up.exe as administrator from:" & @CRLF & $sWorkspace)
		Return False
	EndIf
	$g_iManualSetupPid = $iPid
	$g_bManualFollowUp = True
	$g_sManualSetupSap = StringUpper($sSap)
	$g_sManualSetupVersion = $sVersion
	$g_sManualSetupWorkspace = $sWorkspace
	$g_mManualBeforeAdobe = $mBefore
	_DlLog("Manual installer started: " & $sSetup)
	_DlSetStatus("Installer started. GenP-Auto finishes automatically when the installer closes.")
	_DlSetLastResult("Installer started. Finish it in the Adobe window; GenP-Auto then migrates plugins and patches the app automatically.")
	MemoWrite(@CRLF & "Manual installer started: " & $sSetup)
	MemoWrite("Close all Adobe apps while installing. GenP-Auto migrates and patches automatically after the installer closes.")
	Return True
EndFunc

; Called from the main event loop. Watches a manually started Adobe installer
; and runs the same post-install pipeline as the automatic flow: migrate the
; old version's third-party content, then scan and patch all patchable files.
Func _DlPollManualSetup()
	If Not $g_bManualFollowUp Then Return
	If $g_iManualSetupPid > 0 And ProcessExists($g_iManualSetupPid) Then Return
	$g_bManualFollowUp = False
	$g_iManualSetupPid = 0
	Local $sSap = $g_sManualSetupSap
	Local $sVersion = $g_sManualSetupVersion
	Local $sWorkspace = $g_sManualSetupWorkspace
	Local $mBefore = $g_mManualBeforeAdobe
	Local $sAppName = _DlFriendlyAppName($sSap)
	If $sAppName = "" Then $sAppName = "Adobe app"
	Sleep(800)
	Local $sRoot = ""
	Local $sInstallBase = _DlConfiguredInstallDir()
	If $sSap <> "" Then $sRoot = _DlFindInstalledRoot($sSap, $mBefore, $sInstallBase)
	If $sRoot = "" Then
		_DlSetStatus("Installer closed, but no new installation was found. Use Patch on the Main tab.")
		_DlSetLastResult("Installer closed. No new installation was detected. Close all Adobe apps, then scan and patch on the Main tab.")
		Return
	EndIf
	If $sVersion = "" Then $sVersion = _DlInstalledRootVersion($sSap, $sRoot)
	_DlTaskOpen("Finishing " & $sAppName, "Adobe's installer closed. Migrating plugins and presets...")
	_DlTaskAppendLog("Installer finished: " & $sRoot & @CRLF)
	_DlTaskSetStep("Migrating plugins and presets...")
	Local $sMig = "Migration skipped: the app version could not be determined."
	If $sSap <> "" And $sVersion <> "" Then $sMig = _DlAutoMigrate($sSap, $sRoot, $sVersion, $sInstallBase)
	_DlTaskSetStep("Preparing automatic patch...")
	Local $bPatchQueued = _DlPrepareAutoPatch($sRoot)
	Local $sCleanupMsg = ""
	If _DlCleanupEnabled() And $sWorkspace <> "" Then
		Local $iWorkspaceSize = Number(DirGetSize($sWorkspace))
		If _DlRemoveWorkspace($sWorkspace) Then
			$sCleanupMsg = " Downloaded installer sources were removed (freed " & _DlFormatBytes($iWorkspaceSize) & ")."
		EndIf
	EndIf
	Local $sSummary = "Installer finished: " & $sAppName
	If $sVersion <> "" Then $sSummary &= " " & $sVersion
	$sSummary &= "." & @CRLF & $sMig & $sCleanupMsg
	If $bPatchQueued Then
		$sSummary &= @CRLF & "The installation is being patched automatically."
		_DlSetStatus("Installed. Patching everything automatically now...")
		_DlSetLastResult($sSummary)
		_DlTaskSetStep("Finished - starting the automatic patch...")
		_DlTaskFinish("Finished", $sSummary, "", "", True)
	Else
		$sSummary &= @CRLF & "No unpatched files need a patch."
		_DlSetStatus("Installed. No automatic patch was needed.")
		_DlSetLastResult($sSummary)
		_DlTaskFinish("Finished", $sSummary)
	EndIf
EndFunc

Func _DlPathWithinRoot($sPath, $sRoot)
	If $sPath = "" Or $sRoot = "" Then Return False
	Local $sP = StringLower(StringReplace(StringStripWS($sPath, 3), "/", "\"))
	Local $sR = StringLower(StringReplace(StringStripWS($sRoot, 3), "/", "\"))
	$sR = StringRegExpReplace($sR, "\\+$", "")
	If $sP = $sR Then Return True
	Return StringLeft($sP, StringLen($sR) + 1) = $sR & "\"
EndFunc

Func _DlAddScanRoot(ByRef $aRoots, $sRoot)
	If $sRoot = "" Then Return
	If Not FileExists($sRoot) Then Return
	For $i = 0 To UBound($aRoots) - 1
		If _DlPathWithinRoot($sRoot, $aRoots[$i]) Then Return
	Next
	_ArrayAdd($aRoots, $sRoot)
EndFunc

; The automatic patch must search the same scope as the manual Search:
; the configured Adobe root, the default Program Files\Adobe root, the
; freshly installed app (if it lives elsewhere) and the shared ACC trees.
Func _DlAutoPatchScanRoots($sNewRoot)
	Local $aRoots[0]
	_DlAddScanRoot($aRoots, $MyDefPath)
	_DlAddScanRoot($aRoots, @ProgramFilesDir & "\Adobe")
	Local $sInstallErr = ""
	Local $sInstallBase = _DlResolveInstallDir($sInstallErr)
	If $sInstallErr = "" Then _DlAddScanRoot($aRoots, $sInstallBase)
	_DlAddScanRoot($aRoots, $sNewRoot)
	If $bFindACC = 1 Then
		_DlAddScanRoot($aRoots, EnvGet('ProgramFiles(x86)') & "\Common Files\Adobe")
		_DlAddScanRoot($aRoots, EnvGet('ProgramFiles') & "\Common Files\Adobe")
	EndIf
	Return $aRoots
EndFunc

Func _DlPrepareAutoPatch($sNewRoot)
	If $g_bUiHeadless Then
		_DlTaskSetStage("PATCH")
		_UiScanAndPatch($sNewRoot, True, "")
		Return False
	EndIf
	If $sNewRoot = "" Or Not FileExists($sNewRoot) Then Return False
	If $idListview <= 0 Or $idBtnCure <= 0 Then Return False
	Local $aScanRoots = _DlAutoPatchScanRoots($sNewRoot)
	If UBound($aScanRoots) = 0 Then Return False
	_DlTaskSetStep("Scanning all installed Adobe apps for patchable files...")
	_DlTaskAppendLog(@CRLF & "Automatic patch: scanning " & _ArrayToString($aScanRoots, ", ") & @CRLF)
	$fInterrupt = 0
	$g_bFirstFileLogGap = True
	$g_bIsPatching = True
	$FilesToPatch = $FilesToPatchNull
	$FilesToRestore = $FilesToPatchNull
	ReDim $g_aAllFiles[0][6]
	$g_bSearchCompleted = False
	$g_mCheckedState.RemoveAll()
	_ResetScanCounters()
	$timestamp = TimerInit()
	_ShowStatusScreen("scanning", $aScanRoots[0])
	Local $iFiles = 0
	For $iRoot = 0 To UBound($aScanRoots) - 1
		Local $aSize = DirGetSize($aScanRoots[$iRoot], $DIR_EXTENDED)
		If IsArray($aSize) And UBound($aSize) >= 2 And Number($aSize[1]) > 0 Then $iFiles += Number($aSize[1])
	Next
	If $iFiles <= 0 Then $iFiles = 1
	$ProgressFileCountScale = 100 / $iFiles
	$FileSearchedCount = 0
	ProgressWrite(0)
	For $iRoot = 0 To UBound($aScanRoots) - 1
		RecursiveFileSearch($aScanRoots[$iRoot], 0, $iFiles)
	Next
	Sleep(100)
	ProgressWrite(0)
	FillListViewWithFiles()
	_VerifyListedFiles(True)
	$g_bIsPatching = False
	UpdateUIState()
	Local $iCount = _GUICtrlListView_GetItemCount($idListview)
	Local $iQueued = 0
	If $g_bSearchCompleted And $iCount > 0 Then
		For $i = 0 To $iCount - 1
			Local $sStatus = _GUICtrlListView_GetItemText($idListview, $i, 2)
			If _PatchStatusNeedsAttempt($sStatus) Then
				_GUICtrlListView_SetItemChecked($idListview, $i, 1)
				$iQueued += 1
			Else
				_GUICtrlListView_SetItemChecked($idListview, $i, 0)
			EndIf
		Next
	EndIf
	GUICtrlSetState($idBtnDeselectAll, $GUI_ENABLE)
	GUICtrlSetState($idListview, $GUI_ENABLE)
	GUICtrlSetState($idButtonCustomFolder, $GUI_ENABLE)
	GUICtrlSetState($idButtonSearch, $GUI_SHOW)
	GUICtrlSetState($idButtonStop, $GUI_HIDE)
	_SetState($g_aToolCtrls, $GUI_ENABLE)
	_SetState($g_aOptCtrls, $GUI_ENABLE)
	GUICtrlSetState($idBtnSaveOptions, $GUI_ENABLE)
	If $iQueued > 0 Then
		$ListViewSelectFlag = 1
		$g_bAutoPatchPending = True
		_DlTaskAppendLog("Automatic patch: " & $iQueued & " file(s) queued from " & $iCount & " listed." & @CRLF)
		_DlSetStatus("Patch queued: " & $iQueued & " file(s). The automatic patch starts now.")
		Return True
	EndIf
	_DlTaskAppendLog("Automatic patch: no unpatched files were found." & @CRLF)
	_DlSetStatus("No unpatched files were found in " & $sNewRoot & ".")
	Return False
EndFunc

Func _DlCleanupEnabled()
	Return Number(IniRead(@ScriptDir & "\config.ini", "Options", "DeleteSourcesAfterInstall", "0")) = 1
EndFunc

Func _DlWorkspaceFolders()
	Local $aResult[0]
	If Not FileExists($g_sDlDownloadsDir) Then Return $aResult
	Local $aDirs = _FileListToArray($g_sDlDownloadsDir, "Install_*", 2)
	If @error Or Not IsArray($aDirs) Or $aDirs[0] < 1 Then Return $aResult
	Local $aResult[$aDirs[0]]
	For $i = 1 To $aDirs[0]
		$aResult[$i - 1] = $g_sDlDownloadsDir & "\" & $aDirs[$i]
	Next
	Return $aResult
EndFunc

Func _DlIsRemovableWorkspace($sDir)
	Local $sBase = StringRegExpReplace($g_sDlDownloadsDir, "\\+$", "")
	Local $sTarget = StringRegExpReplace($sDir, "\\+$", "")
	If StringLower(StringLeft($sTarget, StringLen($sBase) + 1)) <> StringLower($sBase & "\") Then Return False
	Local $sRel = StringMid($sTarget, StringLen($sBase) + 2)
	If $sRel = "" Or StringInStr($sRel, "\") > 0 Then Return False
	If Not StringRegExp($sRel, "(?i)^Install_") Then Return False
	If Not FileExists($sTarget) Then Return False
	Local $sAttrib = FileGetAttrib($sTarget)
	If @error Or StringInStr($sAttrib, "D") = 0 Then Return False
	Return True
EndFunc

Func _DlRemoveWorkspace($sDir)
	If Not _DlIsRemovableWorkspace($sDir) Then Return False
	Return DirRemove($sDir, 1)
EndFunc

Func _DlWorkspacesSizeBytes()
	Local $aWorkspaces = _DlWorkspaceFolders()
	Local $iTotal = 0
	For $i = 0 To UBound($aWorkspaces) - 1
		Local $iSize = Number(DirGetSize($aWorkspaces[$i]))
		If $iSize > 0 Then $iTotal += $iSize
	Next
	Return $iTotal
EndFunc

Func _DlCleanupAllWorkspaces()
	Local $aWorkspaces = _DlWorkspaceFolders()
	Local $iRemoved = 0, $iFreed = 0, $iFailed = 0
	For $i = 0 To UBound($aWorkspaces) - 1
		Local $iSize = Number(DirGetSize($aWorkspaces[$i]))
		If $iSize < 0 Then $iSize = 0
		If _DlRemoveWorkspace($aWorkspaces[$i]) Then
			$iRemoved += 1
			$iFreed += $iSize
		Else
			$iFailed += 1
		EndIf
	Next
	Local $aResult[3] = [$iRemoved, $iFreed, $iFailed]
	Return $aResult
EndFunc

Func _DlCleanupDownloadsDialog()
	Local $iTotalBytes = 0
	If FileExists($g_sDlDownloadsDir) Then
		$iTotalBytes = Number(DirGetSize($g_sDlDownloadsDir))
		If $iTotalBytes < 0 Then $iTotalBytes = 0
	EndIf
	Local $aWorkspaces = _DlWorkspaceFolders()
	If UBound($aWorkspaces) = 0 Then
		MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Clean up Adobe Downloads", _
				"No downloaded app installer sources were found in:" & @CRLF & $g_sDlDownloadsDir & @CRLF & @CRLF & _
				"The folder currently uses " & _DlFormatBytes($iTotalBytes) & ".")
		Return
	EndIf
	Local $iSourcesBytes = _DlWorkspacesSizeBytes()
	Local $sMsg = "Adobe Downloads uses " & _DlFormatBytes($iTotalBytes) & " on disk." & @CRLF & @CRLF & _
			UBound($aWorkspaces) & " downloaded app installer set(s) use " & _DlFormatBytes($iSourcesBytes) & "." & @CRLF & _
			"Remove these installer sources? The Adobe installer framework cache and other files stay." & @CRLF & @CRLF & _
			"You will need to download an app again before reinstalling it."
	If MsgBox(BitOR($MB_YESNO, $MB_ICONQUESTION), "Clean up Adobe Downloads", $sMsg) <> $IDYES Then Return
	Local $aResult = _DlCleanupAllWorkspaces()
	Local $sSummary = "Removed " & $aResult[0] & " installer set(s); freed " & _DlFormatBytes($aResult[1]) & "."
	If $aResult[2] > 0 Then $sSummary &= " " & $aResult[2] & " could not be removed (in use or locked)."
	_DlSetStatus($sSummary)
	_DlLog("Adobe Downloads cleanup: " & $sSummary)
	MemoWrite(@CRLF & "Adobe Downloads cleanup: " & $sSummary & @CRLF)
	MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Clean up Adobe Downloads", $sSummary)
EndFunc
