; GenP Adobe app downloader, installer and migration helpers.
; Included by GenP-v4.2.2.au3.

Global Const $g_aDlAppSaps[27] = [ _
		"AEFT", "PHSP", "PPRO", "AME", "ILST", "IDSN", "AUDT", "CHAR", "DRWV", "FLPR", _
		"LTRM", "LRCC", "KBRG", "FRSC", "SBSTP", "SBSTD", "SBSTA", "STGR", "SHPR", _
		"AEFTBETA", "PHSPBETA", "PPROBETA", "AMEBETA", "ILSTBETA", "IDSNBETA", "AUDTBETA", "CHARBETA"]
Global Const $g_aDlAppNames[27] = [ _
		"After Effects", "Photoshop", "Premiere Pro", "Media Encoder", "Illustrator", "InDesign", "Audition", _
		"Character Animator", "Dreamweaver", "Animate", "Lightroom Classic", "Lightroom", "Bridge", "Fresco", _
		"Substance 3D Painter", "Substance 3D Designer", "Substance 3D Sampler", "Substance 3D Stager", _
		"Substance 3D Modeler", "After Effects (Beta)", "Photoshop (Beta)", "Premiere Pro (Beta)", _
		"Media Encoder (Beta)", "Illustrator (Beta)", "InDesign (Beta)", "Audition (Beta)", "Character Animator (Beta)"]
Global Const $g_aDlLangCodes[17] = [ _
		"en_US", "en_GB", "de_DE", "fr_FR", "es_ES", "it_IT", "nl_NL", "pl_PL", "pt_BR", "ja_JP", "ko_KR", _
		"zh_CN", "zh_TW", "ru_RU", "sv_SE", "tr_TR", "ALL"]
Global Const $g_aDlLangNames[17] = [ _
		"English (US)", "English (UK)", "German (de_DE)", "French (fr_FR)", "Spanish (es_ES)", "Italian (it_IT)", _
		"Dutch (nl_NL)", "Polish (pl_PL)", "Portuguese (Brazil)", "Japanese (ja_JP)", "Korean (ko_KR)", _
		"Chinese (Simplified)", "Chinese (Traditional)", "Russian (ru_RU)", "Swedish (sv_SE)", "Turkish (tr_TR)", _
		"All languages"]

Global $idDlAppCombo = -1, $idDlVersionCombo = -1, $idDlLangCombo = -1
Global $idDlStatus = -1, $idDlLastResult = -1
Global $idBtnDlInstall = -1, $idBtnDlDownload = -1, $idBtnDlRefresh = -1, $idBtnDlManual = -1
Global $idBtnDlMigrate = -1, $idBtnDlMigrateLog = -1
Global $idBtnDlCleanup = -1, $idDlDeleteSourcesAfterInstall = -1
Global $g_bDlManifestLoaded = False
Global $g_mDlVersions = 0, $g_mDlNames = 0
Global $g_sDlDownloadsDir = @ScriptDir & "\Adobe Downloads"
Global $g_sOVD_AUTO_DIR = @TempDir & "\GenP_OVD_Auto"
Global $g_sOVD_AUTO_EXE = $g_sOVD_AUTO_DIR & "\main.exe"
Global $g_sDlInstallerCacheDir = $g_sDlDownloadsDir & "\_installer"
Global Const $g_sDlInstallerHash = "6490ca587adb40bff3589305fa21f6607ab624cf2feefecd6644f99e3ebf1be2"
Global Const $g_sDlSetupHash = "3d20655679c8829a6baad001851905927ef1b826e3eea594b7be3f8331211e39"
Global Const $g_sDlInstallerUrls = "https://github.com/painsko/GenP-Auto/releases/download/v4.2.2.1/installer-set.zip|https://media.githubusercontent.com/media/TheMythologist/GenP/9c3a5c1bac86865c546e5b341b86235ec963b926/v4.2.1-hotfix/GenP/resources/mitmproxy/installer.zip"
Global $g_iDlTaskDlg = 0, $g_idDlTaskTitle = 0, $g_idDlTaskStep = 0
Global $g_idDlTaskLog = 0, $g_idDlTaskBar = 0, $g_idDlTaskCancel = 0
Global $g_sDlTaskLogText = ""
Global $g_bComError = False
Global $g_mMigratePlannedDest = 0
Global Const $g_sUpdateCheckApiUrl = "https://api.github.com/repos/painsko/GenP-Auto/releases/latest"
Global $g_iManualSetupPid = 0
Global $g_bManualFollowUp = False
Global $g_sManualSetupSap = ""
Global $g_sManualSetupVersion = ""
Global $g_sManualSetupWorkspace = ""
Global $g_mManualBeforeAdobe = 0
Global $g_sClaraLogLast = ""

Func _ClaraJsonEscape($sText)
	Local $s = String($sText)
	$s = StringReplace($s, "\", "\\")
	$s = StringReplace($s, '"', '\"')
	$s = StringReplace($s, @CR, "\r")
	$s = StringReplace($s, @LF, "\n")
	$s = StringReplace($s, @TAB, "\t")
	Return $s
EndFunc

Func _ClaraAppendLog($sText)
	If $g_sClaraLogFile = "" Then Return
	If $sText = "" Then Return
	Local $h = FileOpen($g_sClaraLogFile, $FO_APPEND)
	If $h = -1 Then Return
	FileWrite($h, "[" & @HOUR & ":" & @MIN & ":" & @SEC & "] " & $sText & @CRLF)
	FileClose($h)
EndFunc

Func _ClaraWriteStatus()
	If Not $g_bClaraHeadless Or $g_sClaraStatusFile = "" Then Return
	Local $sJson = '{"done":' & ($g_bClaraLastFinishDone ? "true" : "false") & _
			',"ok":' & ($g_bClaraLastFinishOk ? "true" : "false") & _
			',"phase":"' & _ClaraJsonEscape($g_sClaraPhase) & '"' & _
			',"message":"' & _ClaraJsonEscape($g_sClaraMessage) & '"' & _
			',"detail":"' & _ClaraJsonEscape($g_sClaraDetail) & '"}'
	Local $h = FileOpen($g_sClaraStatusFile, $FO_OVERWRITE + $FO_BINARY)
	If $h = -1 Then Return
	FileWrite($h, StringToBinary($sJson, 4))
	FileClose($h)
	Local $sKey = $g_sClaraPhase & "|" & $g_sClaraMessage
	If $sKey <> $g_sClaraLogLast Then
		$g_sClaraLogLast = $sKey
		_ClaraAppendLog($g_sClaraPhase & ": " & $g_sClaraMessage)
	EndIf
EndFunc

Func _DlComError()
	$g_bComError = True
EndFunc

Func _CliHelperMode()
	If $CmdLine[0] < 1 Then Return False
	Local $sMode = StringLower($CmdLine[1])
	Return $sMode = "-manifestparse" Or $sMode = "-manifestfetch" Or $sMode = "-migrationfixture" _
			Or $sMode = "-dlplanbytes" Or $sMode = "-dlfindws" Or $sMode = "-updatecheck" _
			Or $sMode = "-clara-scan" Or $sMode = "-clara-patch" Or $sMode = "-clara-install" _
			Or $sMode = "-clara-popup"
EndFunc

Func _CliRunHelper()
	Local $sMode = StringLower($CmdLine[1])
	Switch $sMode
		Case "-manifestparse"
			If $CmdLine[0] >= 3 Then Exit(_ManifestParseFile($CmdLine[2], $CmdLine[3]))
		Case "-manifestfetch"
			If $CmdLine[0] >= 2 Then Exit(_ManifestFetchToTsv($CmdLine[2]))
		Case "-migrationfixture"
			If $CmdLine[0] >= 3 Then Exit(_MigrationFixtureCli($CmdLine[2], $CmdLine[3]))
		Case "-dlplanbytes"
			If $CmdLine[0] >= 4 Then Exit(_DlPlanBytesCli($CmdLine[2], $CmdLine[3], $CmdLine[4]))
		Case "-dlfindws"
			If $CmdLine[0] >= 5 Then Exit(_DlFindWorkspaceCli($CmdLine[2], $CmdLine[3], $CmdLine[4], $CmdLine[5]))
		Case "-updatecheck"
			If $CmdLine[0] >= 2 Then
				Local $sUpdateUrl = ""
				If $CmdLine[0] >= 3 Then $sUpdateUrl = $CmdLine[3]
				Exit(_UpdateCheckFetchCli($CmdLine[2], $sUpdateUrl))
			EndIf
		Case "-clara-scan"
			If $CmdLine[0] >= 2 Then Exit(_ClaraCliScan($CmdLine[2]))
		Case "-clara-patch"
			If $CmdLine[0] >= 2 Then Exit(_ClaraCliPatch($CmdLine[2]))
		Case "-clara-install"
			If $CmdLine[0] >= 5 Then Exit(_ClaraCliInstall($CmdLine[2], $CmdLine[3], $CmdLine[4], $CmdLine[5]))
		Case "-clara-popup"
			If $CmdLine[0] >= 3 Then
				Local $sPopupArgs = ""
				If $CmdLine[0] >= 4 Then $sPopupArgs = $CmdLine[4]
				Exit(_ClaraPopupCliRun($CmdLine[2], $CmdLine[3], $sPopupArgs))
			EndIf
	EndSwitch
	Exit 2
EndFunc

; ---------------------------------------------------------------------------
; Adobe product manifest
; ---------------------------------------------------------------------------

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
			Local $sManUrl = ""
			Local $oUrlNodes = $oLs.selectNodes("urls/manifestURL")
			If $oUrlNodes.length > 0 Then $sManUrl = $oUrlNodes.item(0).text
			If $sGuid <> "" Or $sManUrl <> "" Then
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

; ---------------------------------------------------------------------------
; Shared helpers
; ---------------------------------------------------------------------------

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
	$g_sClaraMessage = $sText
	If $g_bClaraHeadless Then
		_ClaraWriteStatus()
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

; ---------------------------------------------------------------------------
; App list loading (runs the compiled GenP with -manifestfetch)
; ---------------------------------------------------------------------------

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

; ---------------------------------------------------------------------------
; Progress dialog
; ---------------------------------------------------------------------------

Func _DlTaskSetStep($sText)
	$g_sClaraDetail = $sText
	If $g_bClaraHeadless Then
		_ClaraWriteStatus()
		Return
	EndIf
	If $g_idDlTaskStep > 0 Then GUICtrlSetData($g_idDlTaskStep, StringLeft($sText, 110))
EndFunc

Func _DlTaskSetStage($sText)
	$g_sClaraPhase = $sText
	If $g_bClaraHeadless Then _ClaraWriteStatus()
EndFunc

Func _DlTaskAppendLog($sText)
	$g_sDlTaskLogText &= $sText
	If StringLen($g_sDlTaskLogText) > 24000 Then $g_sDlTaskLogText = StringRight($g_sDlTaskLogText, 18000)
	If $g_idDlTaskLog > 0 Then
		GUICtrlSetData($g_idDlTaskLog, StringReplace($g_sDlTaskLogText, @CR, @LF))
		_GUICtrlEdit_Scroll($g_idDlTaskLog, 4)
	EndIf
EndFunc

Func _DlTaskOpen($sTitle, $sStep)
	If $g_bClaraHeadless Then
		$g_sClaraMessage = $sStep
		$g_sClaraDetail = $sStep
		_ClaraWriteStatus()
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
	If $g_bClaraHeadless Then Return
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
	If $g_bClaraHeadless Then
		$g_sClaraDetail = $sStep
		Local $sStepLower = StringLower($sStep)
		$g_bClaraLastFinishOk = (StringLeft($sStepLower, 8) = "finished" Or $sStep = "Download complete" Or StringLeft($sStepLower, 18) = "migration finished")
		$g_bClaraLastFinishDone = True
		If $sSummary <> "" Then $g_sClaraMessage = $sSummary
		$g_sClaraPhase = ($g_bClaraLastFinishOk ? "DONE" : "STOPPED")
		_ClaraWriteStatus()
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
		GUICtrlSetTip($idManual, "Close all Adobe apps first. This starts Adobe's Set-up.exe in its normal installer window.")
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

; ---------------------------------------------------------------------------
; Process runner with log capture and cancellation
; ---------------------------------------------------------------------------

Func _DlRunHiddenCapture($sExe, $sArgs, $sWorkDir, $sLog, $sExitFile, $iCancelMode, $bAllowCancel, ByRef $bCancelled, $sStepText, $iProgressTotal = 0, $sProgressRoot = "", $sProgressPattern = "")
	$bCancelled = False
	FileDelete($sLog)
	FileDelete($sExitFile)
	Local $sCmd = @ComSpec & ' /d /s /v:on /c ""' & $sExe & '" ' & $sArgs & ' > "' & $sLog & '" 2>&1 & echo !errorlevel!> "' & $sExitFile & '""'
	Local $iPid = Run($sCmd, $sWorkDir, @SW_HIDE)
	If $iPid = 0 Then Return -1
	_DlTaskSetStep($sStepText)
	Local $iLastSize = 0, $iPulse = 0, $tUi = TimerInit()
	Local $iLastProgressPct = -1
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
			EndIf
		EndIf
		If Not $g_bClaraHeadless Then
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

; ---------------------------------------------------------------------------
; Download plan size (for an accurate overall progress bar)
; ---------------------------------------------------------------------------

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

; ---------------------------------------------------------------------------
; Install folder detection
; ---------------------------------------------------------------------------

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

Func _DlSnapshotAdobeDirs()
	Local $m = ObjCreate("Scripting.Dictionary")
	Local $sBase = @ProgramFilesDir & "\Adobe"
	Local $aDirs = _FileListToArray($sBase, "*", 2)
	If @error Then Return $m
	For $i = 1 To $aDirs[0]
		$m.Item(StringLower($aDirs[$i])) = FileGetTime($sBase & "\" & $aDirs[$i], 0, 1)
	Next
	Return $m
EndFunc

Func _DlFindInstalledRoot($sSAP, $mBefore)
	Local $sBase = @ProgramFilesDir & "\Adobe"
	If Not FileExists($sBase) Then Return ""
	Local $aDirs = _FileListToArray($sBase, "*", 2)
	If @error Then Return ""
	Local $sPrefix = _DlInstallPrefix($sSAP)
	Local $sNewBest = "", $sNewTime = ""
	Local $sChangedBest = "", $sChangedTime = ""
	Local $sAnyNewBest = "", $sAnyNewTime = ""
	Local $sPrefixBest = "", $sPrefixTime = ""
	For $i = 1 To $aDirs[0]
		Local $sName = $aDirs[$i]
		Local $sFull = $sBase & "\" & $sName
		Local $sKey = StringLower($sName)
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
		If (FileExists($sDir & "\setup.exe") Or FileExists($sDir & "\Set-up.exe")) _
				And FileExists($sDir & "\products\driver.xml") Then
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
		If (FileExists($sDir & "\setup.exe") Or FileExists($sDir & "\Set-up.exe")) _
				And FileExists($sDir & "\products\driver.xml") Then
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
	Return ""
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
			If $sScript = "" Then ContinueLoop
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
			If Not FileExists($sPart) Then ContinueLoop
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
			FileDelete($sPart)
		Next
		If Not $bOk Then Return False
	EndIf
	_DlTaskSetStep("Extracting the Adobe installer set...")
	_DlTaskAppendLog("Extracting Set-up.exe, packages and resources..." & @CRLF)
	$sScript = _DlWriteInstallerExtractScript($sZip)
	If $sScript = "" Then Return False
	$iExit = _DlRunHiddenCapture($sPS, '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' & $sScript & '"', $g_sOVD_AUTO_DIR, $sExLog, $sExExit, 1, True, $bCancelled, "Extracting the Adobe installer set...")
	If $bCancelled Then Return False
	If $iExit <> 0 Then
		_DlTaskAppendLog(@CRLF & _DlLogTail($sExLog, 10))
		Return False
	EndIf
	If Not _DlInstallerSetReady($g_sDlInstallerCacheDir) Then Return False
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
	If _DlInstallerSetReady($sWorkspace) Then Return True
	_DlTaskSetStep("Preparing the Adobe installer set...")
	If Not _DlInstallerSetReady($g_sDlInstallerCacheDir) Then
		_DlTaskAppendLog(@CRLF & "The Adobe installer set (Set-up.exe + packages + resources) is missing; downloading it..." & @CRLF)
		If Not _DlDownloadInstallerSet($bCancelled) Then Return False
	EndIf
	_DlTaskSetStep("Staging the Adobe installer set...")
	_DlTaskAppendLog("Staging Set-up.exe, packages and resources into the installer folder..." & @CRLF)
	If Not _DlCopyInstallerSet($sWorkspace) Then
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
			"  $app = Get-Content -LiteralPath $json -Raw | ConvertFrom-Json" & @CRLF & _
			"  if (-not $app.Packages -or -not $app.Packages.Package) { continue }" & @CRLF & _
			"  foreach ($pkg in @($app.Packages.Package)) {" & @CRLF & _
			"    $path = [string]$pkg.Path" & @CRLF & _
			"    if (-not $path) { continue }" & @CRLF & _
			"    $cond = [string]$pkg.Condition" & @CRLF & _
			"    if ($cond) {" & @CRLF & _
			"      if (($cond -match '\[OSProcessorFamily\]==32-bit') -and ($cond -notmatch '\[OSProcessorFamily\]==64-bit')) { continue }" & @CRLF & _
			"      if ($cond -match '\[installLanguage\]==') {" & @CRLF & _
			"        if ($lang -ne 'ALL') {" & @CRLF & _
			"          $m = [regex]::Match($cond, '\[installLanguage\]==([A-Za-z0-9_]+)')" & @CRLF & _
			"          if ($m.Success -and $m.Groups[1].Value -ne $lang) { continue }" & @CRLF & _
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
	If $sScript = "" Then Return False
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
	If _DlApplicationDataReady($sWorkspace) Then Return True
	Local $sDriver = $sWorkspace & "\products\driver.xml"
	If Not FileExists($sDriver) Then
		_DlTaskAppendLog(@CRLF & "products\driver.xml is missing; the Adobe application data cannot be prepared." & @CRLF)
		Return False
	EndIf
	Local $sText = FileRead($sDriver)
	Local $aSap = StringRegExp($sText, "<SAPCode>\s*([^<\s]+)\s*</SAPCode>", 1)
	Local $aVer = StringRegExp($sText, "<CodexVersion>\s*([^<\s]+)\s*</CodexVersion>", 1)
	Local $aLang = StringRegExp($sText, "<InstallLanguage>\s*([^<\s]+)\s*</InstallLanguage>", 1)
	If Not IsArray($aSap) Or Not IsArray($aVer) Then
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
		_DlTaskAppendLog("Could not fetch Application.json: " & $sErr & @CRLF)
		Return False
	EndIf
	If Not _DlCompletePackages($sWorkspace, $sLang, $sCdn, $bCancelled) Then Return False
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

; ---------------------------------------------------------------------------
; Download / install flow
; ---------------------------------------------------------------------------

Func _DlStartFlow($bInstall)
	Local $sSap, $sAppName, $sVersion, $sLangCode, $sLangLabel
	If $g_bClaraHeadless Then
		$sSap = StringUpper($g_sClaraInstallSap)
		$sVersion = $g_sClaraInstallVersion
		$sLangCode = $g_sClaraInstallLang
		$sAppName = _DlFriendlyAppName($sSap)
		If $sAppName = "" Then $sAppName = $sSap
		$sLangLabel = $sLangCode
	Else
		If Not _DlResolveSelection($sSap, $sAppName, $sVersion, $sLangCode, $sLangLabel) Then Return
	EndIf
	DirCreate($g_sDlDownloadsDir)
	Local $sStage = $g_sDlDownloadsDir
	Local $mBeforeAdobe = _DlSnapshotAdobeDirs()
	_DlTaskOpen("Adobe " & $sAppName & " " & $sVersion, "Preparing Adobe downloader...")
	_DlTaskSetStage("DOWNLOAD")
	_DlTaskAppendLog("App: " & $sAppName & " (" & $sSap & ")" & @CRLF & "Version: " & $sVersion & @CRLF & _
			"Language: " & $sLangLabel & @CRLF & "Download folder: " & $sStage & @CRLF)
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
			_DlSetStatus("Adobe installer data could not be prepared.")
			_DlTaskFinish("Installer data error", "GenP-Auto could not prepare Adobe's application data or installer set (Application.json, packages, Set-up.exe, resources). Re-run the download; completed packages are reused. Check the log above for details.")
		EndIf
		Return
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
	Local $sNewRoot = _DlFindInstalledRoot($sSap, $mBeforeAdobe)
	_DlTaskSetStage("MIGRATE")
	Local $sMigMsg = _DlAutoMigrate($sSap, $sNewRoot, $sVersion)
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
	If $g_bClaraHeadless Then
		If $sNewRoot = "" Then
			$g_bClaraPatchOk = False
			$g_sClaraPatchSummary = " The install folder was not detected; nothing was patched."
			$sFinal &= $g_sClaraPatchSummary
		Else
			$sFinal &= " " & $g_sClaraPatchSummary
		EndIf
		_DlSetStatus($sFinal)
		_DlLog("Installed " & $sAppName & " " & $sVersion)
		If $g_bClaraPatchOk Then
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
	$sMsg &= "If needed, GenP-Auto downloads missing Adobe application data and the installer set (about 178 MiB) first." & @CRLF & _
			"The installer opens in its normal window. After it finishes, GenP-Auto migrates plugins and presets and patches the app automatically." & @CRLF & @CRLF & "Start now?"
	If MsgBox(BitOR($MB_YESNO, $MB_ICONQUESTION), "Run installer manually", $sMsg) <> $IDYES Then Return False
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
				_DlTaskFinish("Installer data error", "GenP-Auto could not prepare Adobe's application data or installer set. Check your Internet connection and try again. See the log above for details.")
			EndIf
			_DlSetStatus("Adobe installer data could not be prepared.")
			Return False
		EndIf
	EndIf
	Local $sSetup = _DlFindSetupExe($sWorkspace)
	If $sSetup = "" Then
		MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Run installer manually", _
				"The Adobe installer (Set-up.exe) was not found in:" & @CRLF & $sWorkspace)
		Return False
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
	Local $mBefore = _DlSnapshotAdobeDirs()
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
	If $sSap <> "" Then $sRoot = _DlFindInstalledRoot($sSap, $mBefore)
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
	If $sSap <> "" And $sVersion <> "" Then $sMig = _DlAutoMigrate($sSap, $sRoot, $sVersion)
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

; ---------------------------------------------------------------------------
; Migration engine
; ---------------------------------------------------------------------------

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
	_DlAddScanRoot($aRoots, $sNewRoot)
	If $bFindACC = 1 Then
		_DlAddScanRoot($aRoots, EnvGet('ProgramFiles(x86)') & "\Common Files\Adobe")
		_DlAddScanRoot($aRoots, EnvGet('ProgramFiles') & "\Common Files\Adobe")
	EndIf
	Return $aRoots
EndFunc

Func _ClaraWriteFile($sPath, $sText)
	Local $h = FileOpen($sPath, $FO_OVERWRITE + $FO_BINARY)
	If $h = -1 Then Return False
	FileWrite($h, StringToBinary($sText, 4))
	FileClose($h)
	Return True
EndFunc

Func _ClaraBuildResultJson($sKind, $aFiles, $aRoots, $iNeeded, $iPatched, $iOther, $bOk, $sMessage)
	Local $s = '{"kind":"' & _ClaraJsonEscape($sKind) & '","done":true,"ok":' & ($bOk ? "true" : "false") & _
			',"phase":"DONE","message":"' & _ClaraJsonEscape($sMessage) & '","roots":['
	For $i = 0 To UBound($aRoots) - 1
		If $i > 0 Then $s &= ","
		$s &= '"' & _ClaraJsonEscape($aRoots[$i]) & '"'
	Next
	$s &= '],"files":['
	For $i = 0 To UBound($aFiles) - 1
		If $i > 0 Then $s &= ","
		$s &= '{"path":"' & _ClaraJsonEscape($aFiles[$i][0]) & '","app":"' & _ClaraJsonEscape($aFiles[$i][1]) & _
				'","status":"' & _ClaraJsonEscape($aFiles[$i][2]) & '"}'
	Next
	$s &= '],"counts":{"total":' & UBound($aFiles) & ',"patched":' & $iPatched & ',"needed":' & $iNeeded & ',"other":' & $iOther & '}}'
	Return $s
EndFunc

; Shared headless scan/patch used by the Clara bridge and by the headless
; install flow. It uses exactly the same pattern engine as the UI patch action.
Func _ClaraScanAndPatch($sNewRoot, $bDoPatch, $sOutFile = "", $aFilterApps = 0)
	$g_bIsPatching = True
	$g_sClaraPhase = "SCAN"
	$g_sClaraMessage = "Scanning all installed Adobe apps..."
	$g_sClaraDetail = "Looking for patchable Adobe files..."
	_ClaraWriteStatus()
	Local $aRoots = _DlAutoPatchScanRoots($sNewRoot)
	$fInterrupt = 0
	$g_bFirstFileLogGap = True
	$FilesToPatch = $FilesToPatchNull
	$FilesToRestore = $FilesToPatchNull
	ReDim $g_aAllFiles[0][6]
	$g_bSearchCompleted = False
	$g_mCheckedState.RemoveAll()
	_ResetScanCounters()
	For $iRoot = 0 To UBound($aRoots) - 1
		RecursiveFileSearch($aRoots[$iRoot], 0, 1)
	Next
	Local $aFiles[0][3]
	Local $iNeeded = 0, $iPatched = 0, $iOther = 0
	For $i = 0 To UBound($g_aAllFiles) - 1
		Local $sPath = $g_aAllFiles[$i][0]
		Local $sApp = _GetAppGroupName($sPath)
		If Not _ClaraAppFilterMatch($sApp, $aFilterApps) Then ContinueLoop
		Local $sStatus = _ResolvePatchStatus($sPath)
		Local $iRow = UBound($aFiles)
		ReDim $aFiles[$iRow + 1][3]
		$aFiles[$iRow][0] = $sPath
		$aFiles[$iRow][1] = $sApp
		$aFiles[$iRow][2] = $sStatus
		If $sStatus = "Unpatched" Or $sStatus = "Modified" Or $sStatus = "Unknown" Then
			$iNeeded += 1
		ElseIf $sStatus = "Patched" Then
			$iPatched += 1
		Else
			$iOther += 1
		EndIf
	Next
	Local $iPatchedThisRun = 0
	If $bDoPatch And $iNeeded > 0 Then
		$g_sClaraPhase = "PATCH"
		$g_sClaraMessage = "Patching " & $iNeeded & " file(s)..."
		$g_sClaraDetail = "Applying verified patches..."
		_ClaraWriteStatus()
		Local $bStartedCrypto = False
		If $bEnableMD5 = 1 And Not $g_bCryptActive Then
			_Crypt_Startup()
			$g_bCryptActive = True
			$bStartedCrypto = True
		EndIf
		For $i = 0 To UBound($aFiles) - 1
			If Not ($aFiles[$i][2] = "Unpatched" Or $aFiles[$i][2] = "Modified" Or $aFiles[$i][2] = "Unknown") Then ContinueLoop
			Local $sPath = $aFiles[$i][0]
			Local $sBlock = _StartupPatchBlockReason($sPath)
			If $sBlock <> "" Then
				$g_sClaraDetail = $sBlock
				_ClaraWriteStatus()
				ContinueLoop
			EndIf
			$g_sClaraDetail = "Patching " & _MigrateBaseName($sPath) & " (" & ($i + 1) & "/" & UBound($aFiles) & ")"
			_ClaraWriteStatus()
			If FileGetSize($sPath) > 200 * 1024 * 1024 Then
				_PatchLargeFileWithPatterns($sPath)
			Else
				MyGlobalPatternSearch($sPath)
				MyGlobalPatternPatch($sPath, $aOutHexGlobalArray)
			EndIf
		Next
		_FlushStateQueue()
		If $bClearLicCaches = 1 Then _ClearLicenseCachesLight()
		If $bStartedCrypto And $g_bCryptActive Then
			_Crypt_Shutdown()
			$g_bCryptActive = False
		EndIf
		; Re-check every file after the patch run.
		$iNeeded = 0
		$iPatched = 0
		$iOther = 0
		For $i = 0 To UBound($aFiles) - 1
			Local $sStatus2 = _ResolvePatchStatus($aFiles[$i][0])
			If $aFiles[$i][2] <> "Patched" And $sStatus2 = "Patched" Then $iPatchedThisRun += 1
			$aFiles[$i][2] = $sStatus2
			If $sStatus2 = "Unpatched" Or $sStatus2 = "Modified" Or $sStatus2 = "Unknown" Then
				$iNeeded += 1
			ElseIf $sStatus2 = "Patched" Then
				$iPatched += 1
			Else
				$iOther += 1
			EndIf
		Next
	EndIf
	$g_bIsPatching = False
	Local $bOk = ($iNeeded = 0)
	Local $sMessage
	If UBound($aFiles) = 0 Then
		$sMessage = "No patchable Adobe files were found."
	ElseIf $bDoPatch And $iPatchedThisRun > 0 Then
		If $bOk Then
			$sMessage = "Done. " & $iPatchedThisRun & " file(s) patched; all found files are up to date."
		Else
			$sMessage = "Patched " & $iPatchedThisRun & " file(s), but " & $iNeeded & " file(s) still need patching."
		EndIf
	ElseIf $bOk Then
		$sMessage = "Done. All " & $iPatched & " found file(s) are already patched."
	Else
		$sMessage = $iNeeded & " file(s) need patching."
	EndIf
	$g_sClaraPatchSummary = $sMessage
	$g_bClaraPatchOk = $bOk
	$g_sClaraPhase = "DONE"
	$g_sClaraMessage = $sMessage
	$g_sClaraDetail = $sMessage
	_ClaraAppendLog("RESULT: " & $sMessage)
	For $i = 0 To UBound($aFiles) - 1
		_ClaraAppendLog("[" & $aFiles[$i][2] & "] " & $aFiles[$i][0])
	Next
	If $sOutFile <> "" Then
		_ClaraWriteFile($sOutFile, _ClaraBuildResultJson($bDoPatch ? "patch" : "scan", $aFiles, $aRoots, $iNeeded, $iPatched, $iOther, $bOk, $sMessage))
	Else
		_ClaraWriteStatus()
	EndIf
	Return $bOk
EndFunc

Func _ClaraAppFilterMatch($sApp, $aFilterApps)
	If Not IsArray($aFilterApps) Then Return True
	If UBound($aFilterApps) = 0 Then Return True
	For $i = 0 To UBound($aFilterApps) - 1
		If $sApp = $aFilterApps[$i] Then Return True
	Next
	Return False
EndFunc

Func _ClaraStartLog($sOutFile, $sKind)
	$g_sClaraLogFile = $sOutFile & ".log"
	$g_sClaraLogLast = ""
	FileDelete($g_sClaraLogFile)
	_ClaraAppendLog("=== " & $sKind & " ===")
EndFunc

Func _ClaraCliScan($sOutFile)
	$g_bClaraHeadless = True
	$g_sClaraStatusFile = $sOutFile
	$g_bClaraLastFinishDone = False
	$g_bClaraLastFinishOk = False
	_ClaraStartLog($sOutFile, "scan")
	Local $bOk = _ClaraScanAndPatch("", False, $sOutFile)
	If $bOk Then Return 0
	Return 2
EndFunc

Func _ClaraCliPatch($sOutFile)
	$g_bClaraHeadless = True
	$g_sClaraStatusFile = $sOutFile
	$g_bClaraLastFinishDone = False
	$g_bClaraLastFinishOk = False
	_ClaraStartLog($sOutFile, "patch")
	Local $aFilterApps[0]
	If $CmdLine[0] >= 3 Then
		ReDim $aFilterApps[$CmdLine[0] - 2]
		For $i = 3 To $CmdLine[0]
			$aFilterApps[$i - 3] = $CmdLine[$i]
		Next
	EndIf
	Local $bOk = _ClaraScanAndPatch("", True, $sOutFile, $aFilterApps)
	If $bOk Then Return 0
	Return 2
EndFunc

Func _ClaraCliInstall($sSap, $sVersion, $sLang, $sOutFile)
	$g_bClaraHeadless = True
	$g_sClaraStatusFile = $sOutFile
	$g_bClaraLastFinishDone = False
	$g_bClaraLastFinishOk = False
	_ClaraStartLog($sOutFile, "install")
	$g_sClaraInstallSap = StringUpper(StringStripWS($sSap, 3))
	$g_sClaraInstallVersion = StringStripWS($sVersion, 3)
	$g_sClaraInstallLang = StringStripWS($sLang, 3)
	$g_sClaraPhase = "PREPARE"
	$g_sClaraMessage = "Preparing installation..."
	$g_sClaraDetail = "Preparing installation..."
	_ClaraWriteStatus()
	_DlStartFlow(True)
	If Not $g_bClaraLastFinishDone Then
		$g_bClaraLastFinishDone = True
		$g_bClaraLastFinishOk = False
		$g_sClaraPhase = "STOPPED"
		$g_sClaraMessage = "The installation flow ended unexpectedly. See the log for details."
		$g_sClaraDetail = $g_sClaraMessage
		_ClaraWriteStatus()
	EndIf
	If $g_bClaraLastFinishOk Then Return 0
	Return 2
EndFunc

Func _DlPrepareAutoPatch($sNewRoot)
	If $g_bClaraHeadless Then
		_DlTaskSetStage("PATCH")
		_ClaraScanAndPatch($sNewRoot, True, "")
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
			If $sStatus = "Unpatched" Or $sStatus = "Modified" Or $sStatus = "Unknown" Then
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

; ---------------------------------------------------------------------------
; Offline test / fixture CLI
; ---------------------------------------------------------------------------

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

; ---------------------------------------------------------------------------
; Adobe Downloads cleanup and free-space helpers
; ---------------------------------------------------------------------------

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

; ---------------------------------------------------------------------------
; In-app update check (GitHub releases)
; ---------------------------------------------------------------------------

Func _UpdateCheckHttpGet($sUrl, ByRef $sErr)
	$sErr = ""
	Local $oHttp = ObjCreate("WinHttp.WinHttpRequest.5.1")
	If Not IsObj($oHttp) Then
		$sErr = "WinHTTP is not available on this system."
		Return ""
	EndIf
	$g_bComError = False
	Local $oErr = ObjEvent("AutoIt.Error", "_DlComError")
	$oHttp.SetTimeouts(5000, 5000, 8000, 15000)
	$oHttp.Open("GET", $sUrl, False)
	$oHttp.SetRequestHeader("User-Agent", "GenP-Auto/" & $g_Version)
	$oHttp.SetRequestHeader("Accept", "application/vnd.github+json")
	$oHttp.SetRequestHeader("Accept-Encoding", "identity")
	$oHttp.Send()
	If $g_bComError Then
		$sErr = "Could not connect to GitHub."
		Return ""
	EndIf
	If $oHttp.Status <> 200 Then
		$sErr = "GitHub returned HTTP " & $oHttp.Status & "."
		Return ""
	EndIf
	Return $oHttp.ResponseText
EndFunc

Func _UpdateCheckFetchCli($sOutFile, $sUrl = "")
	If $sUrl = "" Then $sUrl = $g_sUpdateCheckApiUrl
	Local $sErr = ""
	Local $sText = _UpdateCheckHttpGet($sUrl, $sErr)
	Local $sTag = "", $sReleaseUrl = ""
	If $sText <> "" Then
		Local $aTag = StringRegExp($sText, '"tag_name"\s*:\s*"([^"]+)"', 1)
		Local $aUrl = StringRegExp($sText, '"html_url"\s*:\s*"([^"]+)"', 1)
		If IsArray($aTag) And IsArray($aUrl) Then
			$sTag = StringStripWS($aTag[0], 3)
			$sReleaseUrl = StringStripWS($aUrl[0], 3)
		EndIf
		If $sTag = "" Or $sReleaseUrl = "" Then $sErr = "GitHub response did not contain a release tag and URL."
	EndIf
	If $sErr = "" And ($sTag = "" Or $sReleaseUrl = "") Then $sErr = "Update check failed."
	Local $sPart = $sOutFile & ".part"
	FileDelete($sPart)
	Local $h = FileOpen($sPart, $FO_OVERWRITE)
	If $h = -1 Then Return 2
	If $sTag <> "" And $sReleaseUrl <> "" Then
		FileWrite($h, "status=ok" & @CRLF & "tag=" & $sTag & @CRLF & "url=" & $sReleaseUrl & @CRLF)
		FileClose($h)
		If Not FileMove($sPart, $sOutFile, 1) Then
			FileDelete($sPart)
			Return 2
		EndIf
		Return 0
	EndIf
	FileWrite($h, "status=error" & @CRLF & "error=" & StringReplace(StringReplace($sErr, @CR, " "), @LF, " ") & @CRLF)
	FileClose($h)
	If Not FileMove($sPart, $sOutFile, 1) Then
		FileDelete($sPart)
		Return 2
	EndIf
	Return 1
EndFunc

Func _UpdateCheckParse($sFile, ByRef $sTag, ByRef $sUrl, ByRef $sErr)
	$sTag = ""
	$sUrl = ""
	$sErr = ""
	If Not FileExists($sFile) Then
		$sErr = "No update check result was written."
		Return False
	EndIf
	Local $sText = FileRead($sFile)
	If StringInStr($sText, "status=ok") = 0 Then
		Local $aErr = StringRegExp($sText, "(?m)^error=(.*)$", 1)
		If IsArray($aErr) Then $sErr = StringStripWS($aErr[0], 3)
		If $sErr = "" Then $sErr = "Update check failed."
		Return False
	EndIf
	Local $aTag = StringRegExp($sText, "(?m)^tag=(.*)$", 1)
	Local $aUrl = StringRegExp($sText, "(?m)^url=(.*)$", 1)
	If Not IsArray($aTag) Or Not IsArray($aUrl) Then
		$sErr = "The update check result was incomplete."
		Return False
	EndIf
	$sTag = StringStripWS($aTag[0], 3)
	$sUrl = StringStripWS($aUrl[0], 3)
	If $sTag = "" Or $sUrl = "" Then
		$sErr = "The update check result was incomplete."
		Return False
	EndIf
	Return True
EndFunc

Func _VersionParts($sVersion)
	Local $aResult[4] = [0, 0, 0, 0]
	Local $s = StringRegExpReplace(StringStripWS(String($sVersion), 3), "(?i)^v", "")
	$s = StringRegExpReplace($s, "[-+].*$", "")
	If $s = "" Then Return $aResult
	Local $aParts = StringSplit($s, ".")
	If @error Or Not IsArray($aParts) Then Return $aResult
	For $i = 1 To UBound($aParts) - 1
		If $i > 4 Then ExitLoop
		If Not StringRegExp($aParts[$i], "^\d+$") Then Return $aResult
		$aResult[$i - 1] = Number($aParts[$i])
	Next
	Return $aResult
EndFunc

Func _IsVersionNewer($sCandidate, $sCurrent)
	Local $aCand = _VersionParts($sCandidate)
	Local $aCur = _VersionParts($sCurrent)
	If ($aCand[0] + $aCand[1] + $aCand[2] + $aCand[3]) = 0 Then Return False
	If ($aCur[0] + $aCur[1] + $aCur[2] + $aCur[3]) = 0 Then Return False
	For $i = 0 To 3
		If $aCand[$i] > $aCur[$i] Then Return True
		If $aCand[$i] < $aCur[$i] Then Return False
	Next
	Return False
EndFunc

; ---------------------------------------------------------------------------
; Pop-up fix actions for the redesigned UI
;   -clara-popup status <out.json>
;   -clara-popup <action> <out.json>
; Action modes create the classic window hidden so the existing pop-up fix
; functions can run without showing a window.
; ---------------------------------------------------------------------------

Func _ClaraPopupActionKnown($sAction)
	Switch $sAction
		Case "hosts-update", "hosts-clean", "hosts-restore", _
				"hosts-edit", "hosts-schedule-setup", "hosts-schedule-remove", "hosts-schedule-run", "hosts-set-url", _
				"wintrust-on", "wintrust-off", _
				"wintrust-reg-on", "wintrust-reg-off", "wintrust-trust-selected", "wintrust-untrust-selected", "wintrust-set-path", _
				"proxy-setup", "proxy-start", "proxy-stop", "proxy-remove", _
				"proxy-set-targeting", _
				"firewall-create", "firewall-enable", "firewall-disable", "firewall-remove", _
				"firewall-open", _
				"ags-remove", "ags-dummy", "ags-restore"
			Return True
	EndSwitch
	Return False
EndFunc

Func _ClaraPopupActionNeedsAdmin($sAction)
	Return $sAction <> "status" And $sAction <> "catalog"
EndFunc

Func _ClaraPopupWriteResult($sOutFile, $sAction, $bOk, $sMessage, $sDetail, $sStatusJson = "", $sCatalogJson = "")
	Local $sJson = '{"done":true,"ok":' & ($bOk ? "true" : "false") & _
			',"action":"' & _ClaraJsonEscape($sAction) & '"' & _
			',"message":"' & _ClaraJsonEscape($sMessage) & '"' & _
			',"detail":"' & _ClaraJsonEscape($sDetail) & '"'
	If $sStatusJson <> "" Then $sJson &= ',"status":' & $sStatusJson
	If $sCatalogJson <> "" Then $sJson &= ',"catalog":' & $sCatalogJson
	$sJson &= '}'
	Local $h = FileOpen($sOutFile, $FO_OVERWRITE + $FO_BINARY)
	If $h = -1 Then Return False
	FileWrite($h, StringToBinary($sJson, 4))
	FileClose($h)
	Return True
EndFunc

Func _ClaraReadArgLines($sArgsFile)
	Local $aLines[0]
	If $sArgsFile = "" Or Not FileExists($sArgsFile) Then Return $aLines
	Local $sText = FileRead($sArgsFile)
	If @error Then Return $aLines
	Local $aRaw = StringSplit(StringReplace($sText, @CR, ""), @LF, 2)
	For $i = 0 To UBound($aRaw) - 1
		Local $sLine = StringStripWS($aRaw[$i], 3)
		If $sLine <> "" Then _ArrayAdd($aLines, $sLine)
	Next
	Return $aLines
EndFunc

Func _ClaraArgAt($aArgs, $iIndex, $sDefault = "")
	If Not IsArray($aArgs) Then Return $sDefault
	If $iIndex < 0 Or $iIndex >= UBound($aArgs) Then Return $sDefault
	Return $aArgs[$iIndex]
EndFunc

Func _ClaraJsonStringArray($aItems)
	If Not IsArray($aItems) Then Return "[]"
	Local $sJson = "[", $bFirst = True
	For $v In $aItems
		Local $sValue = StringStripWS(String($v), 3)
		If $sValue = "" Then ContinueLoop
		If Not $bFirst Then $sJson &= ","
		$sJson &= '"' & _ClaraJsonEscape($sValue) & '"'
		$bFirst = False
	Next
	Return $sJson & "]"
EndFunc

Func _ClaraJsonBool($bValue)
	If $bValue Then Return "true"
	Return "false"
EndFunc

Func _ClaraHostsPath()
	Return @WindowsDir & "\System32\drivers\etc\hosts"
EndFunc

Func _ClaraHostsBlockCount()
	Local $sPath = _ClaraHostsPath()
	If Not FileExists($sPath) Then Return 0
	Local $sText = FileRead($sPath)
	If @error Then Return 0
	Local $sStart = "# START - Adobe Blocklist"
	Local $sEnd = "# END - Adobe Blocklist"
	Local $iStart = StringInStr($sText, $sStart)
	Local $iEnd = StringInStr($sText, $sEnd)
	If $iStart = 0 Or $iEnd = 0 Or $iEnd <= $iStart Then Return 0
	Local $sBlock = StringMid($sText, $iStart + StringLen($sStart), $iEnd - $iStart - StringLen($sStart))
	Local $aLines = StringSplit(StringReplace($sBlock, @CR, ""), @LF, 2)
	Local $iCount = 0
	For $sLine In $aLines
		$sLine = StringStripWS($sLine, 3)
		If $sLine = "" Or StringLeft($sLine, 1) = "#" Then ContinueLoop
		$iCount += 1
	Next
	Return $iCount
EndFunc

Func _ClaraWinTrustEnabled()
	Local $iIFEO = RegRead($g_sWT_IFEO, "DevOverrideEnable")
	Local $bIFEO = Not @error
	Local $iSxS = RegRead($g_sWT_SxS, "DevOverrideEnable")
	Local $bSxS = Not @error
	Local $iWT64 = RegRead($g_sWT_WT64, "EnableCertPaddingCheck")
	Local $bWT64 = Not @error
	Local $iWT32 = RegRead($g_sWT_WT32, "EnableCertPaddingCheck")
	Local $bWT32 = Not @error
	Return ($bIFEO And $bSxS And $bWT64 And $bWT32 _
			And $iIFEO = 1 And $iSxS = 1 And $iWT64 = 0 And $iWT32 = 0)
EndFunc

Func _ClaraDevOverrideKeyState()
	Local $aState[4] = [False, False, False, False]
	Local $v = RegRead($g_sWT_IFEO, "DevOverrideEnable")
	If Not @error And $v = 1 Then $aState[0] = True
	$v = RegRead($g_sWT_SxS, "DevOverrideEnable")
	If Not @error And $v = 1 Then $aState[1] = True
	$v = RegRead($g_sWT_WT64, "EnableCertPaddingCheck")
	If Not @error And $v = 0 Then $aState[2] = True
	$v = RegRead($g_sWT_WT32, "EnableCertPaddingCheck")
	If Not @error And $v = 0 Then $aState[3] = True
	Return $aState
EndFunc

Func _ClaraAgsStatus()
	Local $iServices = 0
	Local $aServices = ["AGMService", "AGSService"]
	For $sService In $aServices
		If RunWait("sc query " & $sService, "", @SW_HIDE) = 0 Then $iServices += 1
	Next
	Local $sFolder = EnvGet("ProgramFiles(x86)") & "\Common Files\Adobe\AdobeGCClient"
	Local $sNotepad = @WindowsDir & "\System32\notepad.exe"
	Local $iNotepadSize = 0
	If FileExists($sNotepad) Then $iNotepadSize = FileGetSize($sNotepad)
	Local $iFiles = 0
	Local $bDummy = False
	Local $aAgsFiles = ["AdobeGCClient.exe", "AGMService.exe", "AGSService.exe"]
	For $sFile In $aAgsFiles
		Local $sPath = $sFolder & "\" & $sFile
		If FileExists($sPath) Then
			$iFiles += 1
			If $iNotepadSize > 0 And FileGetSize($sPath) = $iNotepadSize Then $bDummy = True
		EndIf
		If FileExists($sPath & ".bak") Then $bDummy = True
	Next
	Local $aResult[4]
	$aResult[0] = $iServices
	$aResult[1] = $iFiles
	$aResult[2] = $bDummy
	$aResult[3] = ($iServices > 0 Or $iFiles > 0)
	Return $aResult
EndFunc

Func _ClaraFirewallRuleCounts()
	Local $aResult[2] = [-1, -1]
	Local $sCmd = 'powershell.exe -NoProfile -Command "$r = @(Get-NetFirewallRule -Direction Outbound -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like ''Adobe-Block*'' }); Write-Output (''RULES='' + $r.Count); Write-Output (''ENABLED='' + @($r | Where-Object { $_.Enabled -eq ''True'' }).Count)"'
	Local $iPID = Run($sCmd, "", @SW_HIDE, $STDOUT_CHILD + $STDERR_CHILD)
	If $iPID = 0 Then Return $aResult
	Local $iWait = ProcessWaitClose($iPID, 10000)
	If $iWait = 0 Then ProcessClose($iPID)
	Local $sOut = StdoutRead($iPID)
	Local $aRules = StringRegExp($sOut, "RULES=(\d+)", 1)
	If IsArray($aRules) Then $aResult[0] = Number($aRules[0])
	Local $aEnabled = StringRegExp($sOut, "ENABLED=(\d+)", 1)
	If IsArray($aEnabled) Then $aResult[1] = Number($aEnabled[0])
	Return $aResult
EndFunc

Func _ClaraPopupStatusJson()
	Local $iHostsCount = _ClaraHostsBlockCount()
	Local $iSchedule = _GetHostsAutoUpdateMethod()
	Local $sSchedule = "none"
	If $iSchedule = $g_iHAU_METHOD_BASIC Then
		$sSchedule = "basic"
	ElseIf $iSchedule = $g_iHAU_METHOD_ADVANCED Then
		$sSchedule = "advanced"
	EndIf
	Local $sHosts = '{"active":' & _ClaraJsonBool($iHostsCount > 0) & _
			',"entries":' & $iHostsCount & _
			',"backup":' & _ClaraJsonBool(FileExists(_ClaraHostsPath() & ".bak")) & _
			',"schedule":"' & $sSchedule & '"' & _
			',"listUrl":"' & _ClaraJsonEscape($sCurrentDomainListURL) & '"}'
	Local $bWtEnabled = _ClaraWinTrustEnabled()
	Local $aUntrusted = FindUntrustedEXEs()
	Local $aTrusted = FindTrustEXEs()
	Local $iUntrusted = IsArray($aUntrusted) ? UBound($aUntrusted) : 0
	Local $iTrusted = IsArray($aTrusted) ? UBound($aTrusted) : 0
	Local $aDevKeys = _ClaraDevOverrideKeyState()
	Local $sDev = '{"ifeo":' & _ClaraJsonBool($aDevKeys[0]) & _
			',"sxs":' & _ClaraJsonBool($aDevKeys[1]) & _
			',"wt64":' & _ClaraJsonBool($aDevKeys[2]) & _
			',"wt32":' & _ClaraJsonBool($aDevKeys[3]) & '}'
	Local $sWintrust = '{"enabled":' & _ClaraJsonBool($bWtEnabled) & _
			',"trusted":' & $iTrusted & ',"untrusted":' & $iUntrusted & _
			',"path":"' & _ClaraJsonEscape($g_sWinTrustPath) & '"' & _
			',"dev":' & $sDev & '}'
	Local $bInstalled = _IsMitmproxyInstalled()
	Local $bRunning = _IsMitmproxyRunning()
	Local $bWindowsProxy = _IsWindowsProxyOn()
	Local $bCertTrusted = _IsMitmproxyCertTrusted()
	Local $sProxyMode = IniRead($sINIPath, "Options", "ProxyMode", "Global")
	Local $sProxyApps = IniRead($sINIPath, "Options", "ProxyApps", "Global")
	Local $sProxy = '{"installed":' & _ClaraJsonBool($bInstalled) & _
			',"running":' & _ClaraJsonBool($bRunning) & _
			',"windowsProxy":' & _ClaraJsonBool($bWindowsProxy) & _
			',"certTrusted":' & _ClaraJsonBool($bCertTrusted) & _
			',"mode":"' & _ClaraJsonEscape($sProxyMode) & '"' & _
			',"apps":"' & _ClaraJsonEscape($sProxyApps) & '"}'
	Local $aFirewall = _ClaraFirewallRuleCounts()
	Local $sFirewall = '{"rules":' & $aFirewall[0] & ',"enabled":' & $aFirewall[1] & '}'
	Local $aAgs = _ClaraAgsStatus()
	Local $sAgs = '{"services":' & $aAgs[0] & ',"files":' & $aAgs[1] & _
			',"dummy":' & _ClaraJsonBool($aAgs[2]) & _
			',"present":' & _ClaraJsonBool($aAgs[3]) & '}'
	Return '{"hosts":' & $sHosts & ',"wintrust":' & $sWintrust & _
			',"proxy":' & $sProxy & ',"firewall":' & $sFirewall & _
			',"ags":' & $sAgs & '}'
EndFunc

Func _ClaraProxyAvailableAppNames()
	Local $aNames[0]
	Local $aApps = _DiscoverAdobeApps()
	If UBound($aApps) = 0 Then $aApps = _ProxyScanPathApps()
	For $i = 0 To UBound($aApps) - 1
		Local $sName = StringStripWS(String($aApps[$i][0]), 3)
		If $sName <> "" Then _ArrayAdd($aNames, $sName)
	Next
	Return $aNames
EndFunc

Func _ClaraPopupCatalogJson()
	Local $aUntrusted = FindUntrustedEXEs()
	Local $aTrusted = FindTrustEXEs()
	Local $aFirewallApps = FindApps()
	Local $aProxyApps = _ClaraProxyAvailableAppNames()
	Local $sWintrust = '{"path":"' & _ClaraJsonEscape($g_sWinTrustPath) & '"' & _
			',"untrustedApps":' & _ClaraJsonStringArray($aUntrusted) & _
			',"trustedApps":' & _ClaraJsonStringArray($aTrusted) & '}'
	Local $sFirewall = '{"apps":' & _ClaraJsonStringArray($aFirewallApps) & '}'
	Local $sProxy = '{"availableApps":' & _ClaraJsonStringArray($aProxyApps) & '}'
	Return '{"wintrust":' & $sWintrust & ',"firewall":' & $sFirewall & ',"proxy":' & $sProxy & '}'
EndFunc

Func _ClaraPopupLogTail()
	If $g_sClaraLogFile = "" Or Not FileExists($g_sClaraLogFile) Then Return ""
	Local $sText = FileRead($g_sClaraLogFile)
	If @error Then Return ""
	If StringLen($sText) > 3000 Then $sText = StringRight($sText, 3000)
	Return $sText
EndFunc

Func _ClaraProxySetupError($iErr)
	Switch $iErr
		Case 1
			Return "Administrator rights required to set up mitmproxy."
		Case 2
			Return "Could not deploy mitmdump.exe."
		Case 3
			Return "Could not deploy the rewrite script."
		Case 4
			Return "mitmdump did not generate its certificate in time."
		Case 5
			Return "The mitmproxy certificate could not be trusted."
		Case Else
			Return "mitmproxy setup failed."
	EndSwitch
EndFunc

Func _ClaraProxyStartError($iErr)
	Switch $iErr
		Case 1
			Return "mitmproxy is not installed. Set it up first."
		Case 2, 3
			Return "mitmdump did not start cleanly."
		Case 4
			Return "No free proxy port (8080-8089) is available."
		Case Else
			Return "The proxy could not be started."
	EndSwitch
EndFunc

Func _ClaraPopupCliRun($sAction, $sOutFile, $sArgsFile = "")
	Local $sAct = StringLower(StringStripWS($sAction, 3))
	$g_bClaraHeadless = True
	$g_sClaraLogFile = $sOutFile & ".log"
	$g_sClaraLogLast = ""
	$g_sClaraStatusFile = ""
	FileDelete($g_sClaraLogFile)
	If $sAct = "status" Then
		_ClaraPopupWriteResult($sOutFile, $sAct, True, "Status loaded.", "", _ClaraPopupStatusJson())
		Return 0
	EndIf
	If $sAct = "catalog" Then
		_ClaraPopupWriteResult($sOutFile, $sAct, True, "Catalog loaded.", "", "", _ClaraPopupCatalogJson())
		Return 0
	EndIf
	If Not _ClaraPopupActionKnown($sAct) Then
		_ClaraPopupWriteResult($sOutFile, $sAct, False, "Unknown pop-up action.", "", "")
		Return 2
	EndIf
	If _ClaraPopupActionNeedsAdmin($sAct) And Not IsAdmin() Then
		_ClaraPopupWriteResult($sOutFile, $sAct, False, _
				"Administrator rights required. Restart GenP-Auto as administrator or approve the elevation prompt.", "", "")
		Return 2
	EndIf

	Local $aArgs = _ClaraReadArgLines($sArgsFile)
	If $sAct = "firewall-create" And $sArgsFile <> "" Then
		If UBound($aArgs) = 0 Then
			_ClaraPopupWriteResult($sOutFile, $sAct, False, "Select at least one app to block.", "", "")
			Return 2
		EndIf
		$g_aClaraFirewallSelection = $aArgs
	EndIf
	If ($sAct = "wintrust-trust-selected" Or $sAct = "wintrust-untrust-selected") Then
		If UBound($aArgs) = 0 Then
			_ClaraPopupWriteResult($sOutFile, $sAct, False, "Select at least one app first.", "", "")
			Return 2
		EndIf
		$g_aClaraTrustSelection = $aArgs
	EndIf

	MainGui()

	Local $bOk = False, $sMessage = "", $sDetail = ""
	Switch $sAct
		Case "hosts-update"
			UpdateHostsFile()
			Local $iHostsAfter = _ClaraHostsBlockCount()
			$bOk = ($iHostsAfter > 0)
			$sMessage = $bOk ? "Hosts blocklist updated (" & $iHostsAfter & " entries)." : "The hosts file was not updated. Check the network connection."
		Case "hosts-clean"
			Local $iHostsBeforeClean = _ClaraHostsBlockCount()
			If $iHostsBeforeClean = 0 Then
				$bOk = True
				$sMessage = "The hosts file has no Adobe blocklist."
			Else
				RemoveHostsEntries()
				$bOk = (_ClaraHostsBlockCount() = 0)
				$sMessage = $bOk ? "Adobe blocklist removed from the hosts file." : "Could not remove the Adobe blocklist from the hosts file."
			EndIf
		Case "hosts-restore"
			Local $sHostsBackup = _ClaraHostsPath() & ".bak"
			If Not FileExists($sHostsBackup) Then
				$sMessage = "No hosts backup was found."
			Else
				RestoreHosts()
				$bOk = Not FileExists($sHostsBackup)
				$sMessage = $bOk ? "Hosts file restored from the backup." : "Could not restore the hosts file from the backup."
			EndIf
		Case "hosts-edit"
			If Not FileExists(_ClaraHostsPath()) Then
				$sMessage = "The Windows hosts file was not found."
			Else
				EditHosts()
				$bOk = True
				$sMessage = "Hosts file editing finished."
			EndIf
		Case "hosts-schedule-setup"
			Local $sScheduleMethod = StringLower(StringStripWS(_ClaraArgAt($aArgs, 0, "basic"), 3))
			Local $iScheduleMethod = 0
			If $sScheduleMethod = "basic" Then
				$iScheduleMethod = $g_iHAU_METHOD_BASIC
			ElseIf $sScheduleMethod = "advanced" Then
				$iScheduleMethod = $g_iHAU_METHOD_ADVANCED
			EndIf
			If $iScheduleMethod = 0 Then
				$sMessage = "Unknown hosts schedule method."
			Else
				Local $bScheduleSetup = _SetupHostsAutoUpdate($iScheduleMethod, "00:00")
				Local $iScheduleErr = @error
				$bOk = $bScheduleSetup
				If $bOk Then
					$sMessage = ($iScheduleMethod = $g_iHAU_METHOD_ADVANCED) ? "Hosts schedule installed (every 3 hours)." : "Hosts schedule installed (daily at 00:00)."
					If StringInStr(@ScriptFullPath, "\Users\") Or StringInStr(@ScriptFullPath, "\Desktop\") Or StringInStr(@ScriptFullPath, "\Documents\") Or StringInStr(@ScriptFullPath, "\Downloads\") Then
						$sMessage &= " The engine is in a user folder; if the SYSTEM task cannot reach it, move the engine to a folder such as C:\GenP."
					EndIf
				Else
					Switch $iScheduleErr
						Case 1
							$sMessage = "Administrator rights are required to install the schedule."
						Case 2
							$sMessage = "The schedule was not installed because the engine is in a user-specific folder such as Downloads. Move it first."
						Case 3
							$sMessage = "The scheduled task could not be created."
						Case 4
							$sMessage = "The schedule helper script could not be deployed."
						Case 5
							$sMessage = "The scheduled task was created but is not visible to Task Scheduler."
						Case Else
							$sMessage = "The hosts schedule could not be installed."
					EndSwitch
				EndIf
			EndIf
		Case "hosts-schedule-remove"
			Local $bScheduleRemoved = _RemoveHostsAutoUpdate(True)
			$bOk = $bScheduleRemoved
			$sMessage = $bOk ? "Hosts schedule removed." : "The hosts schedule could not be removed."
		Case "hosts-schedule-run"
			If Not _IsHostsAutoUpdateInstalled() Then
				$sMessage = "No hosts schedule is installed."
			Else
				$bOk = _RunHostsAutoUpdateNow()
				$sMessage = $bOk ? "The scheduled hosts update was started." : "The scheduled hosts update could not be started."
			EndIf
		Case "hosts-set-url"
			Local $sHostsUrl = StringStripWS(_ClaraArgAt($aArgs, 0, ""), 3)
			If $sHostsUrl = "" Or StringLen($sHostsUrl) > 255 Or Not StringRegExp($sHostsUrl, "(?i)^https?://") Or StringRegExp($sHostsUrl, "\s") Then
				$sMessage = "Enter a valid http:// or https:// list URL (up to 255 characters)."
			Else
				IniWrite($sINIPath, "Options", "CustomDomainListURL", $sHostsUrl)
				$sCurrentDomainListURL = $sHostsUrl
				$bOk = True
				$sMessage = "Hosts list URL saved."
			EndIf
		Case "wintrust-on"
			AddDevOverride()
			TrustEXEs()
			$bOk = _ClaraWinTrustEnabled()
			Local $aTrustedAfter = FindTrustEXEs()
			Local $aUntrustedAfter = FindUntrustedEXEs()
			Local $iTrustedAfter = IsArray($aTrustedAfter) ? UBound($aTrustedAfter) : 0
			Local $iUntrustedAfter = IsArray($aUntrustedAfter) ? UBound($aUntrustedAfter) : 0
			$sMessage = $bOk ? "WinTrust enabled. Trusted apps: " & $iTrustedAfter & "; not trusted: " & $iUntrustedAfter & "." : "WinTrust could not be enabled."
		Case "wintrust-off"
			UntrustEXEs()
			RemoveDevOverride()
			$bOk = Not _ClaraWinTrustEnabled()
			$sMessage = $bOk ? "WinTrust disabled and trusted app files removed." : "WinTrust could not be disabled completely."
		Case "wintrust-reg-on"
			$bOk = AddDevOverride()
			$sMessage = $bOk ? "WinTrust registry keys enabled. A restart may be required." : "WinTrust registry keys could not be enabled."
		Case "wintrust-reg-off"
			$bOk = RemoveDevOverride()
			$sMessage = $bOk ? "WinTrust registry keys restored. A restart may be required." : "WinTrust registry keys could not be restored."
		Case "wintrust-trust-selected"
			TrustEXEs()
			Local $iTrustOk = 0
			For $sTrustApp In $aArgs
				Local $sTrustDir = StringLeft($sTrustApp, StringInStr($sTrustApp, "\", 0, -1) - 1)
				Local $sTrustName = StringMid($sTrustApp, StringInStr($sTrustApp, "\", 0, -1) + 1)
				If $sTrustDir <> "" And FileExists($sTrustDir & "\" & $sTrustName & ".local\wintrust.dll") Then $iTrustOk += 1
			Next
			$bOk = ($iTrustOk = UBound($aArgs))
			$sMessage = "Trusted " & $iTrustOk & " of " & UBound($aArgs) & " selected app(s)."
		Case "wintrust-untrust-selected"
			UntrustEXEs()
			Local $iUntrustOk = 0
			For $sUntrustApp In $aArgs
				Local $sUntrustDir = StringLeft($sUntrustApp, StringInStr($sUntrustApp, "\", 0, -1) - 1)
				Local $sUntrustName = StringMid($sUntrustApp, StringInStr($sUntrustApp, "\", 0, -1) + 1)
				If $sUntrustDir <> "" And Not FileExists($sUntrustDir & "\" & $sUntrustName & ".local\wintrust.dll") Then $iUntrustOk += 1
			Next
			$bOk = ($iUntrustOk = UBound($aArgs))
			$sMessage = "Untrusted " & $iUntrustOk & " of " & UBound($aArgs) & " selected app(s)."
		Case "wintrust-set-path"
			Local $sTrustPath = StringStripWS(_ClaraArgAt($aArgs, 0, ""), 3)
			If $sTrustPath = "" Or Not FileExists($sTrustPath) Or Not StringInStr(FileGetAttrib($sTrustPath), "D") Then
				$sMessage = "The selected WinTrust path is not a valid folder."
			Else
				$g_sWinTrustPath = $sTrustPath
				$g_sCustomWinTrustPath = $sTrustPath
				$bUseCustomWinTrust = 1
				IniWrite($sINIPath, "Custom_WinTrust", "Path", $sTrustPath)
				IniWrite($sINIPath, "Options", "UseCustomWinTrust", "1")
				IniDelete($sINIPath, "Options", "WinTrustPath")
				$bOk = True
				$sMessage = "WinTrust path set to: " & $sTrustPath
			EndIf
		Case "proxy-setup"
			Local $bSetup = _SetupMitmproxy()
			Local $iSetupErr = @error
			$bOk = $bSetup
			$sMessage = $bOk ? "mitmproxy installed and its certificate trusted." : _ClaraProxySetupError($iSetupErr)
		Case "proxy-start"
			If Not _IsMitmproxyInstalled() Then
				$sMessage = "mitmproxy is not set up yet."
			Else
				Local $bStart = _StartMitmproxy()
				Local $iStartErr = @error
				If $bStart Then _EnableWindowsProxy()
				$bOk = ($bStart And _IsMitmproxyRunning() And _IsWindowsProxyOn())
				$sMessage = $bOk ? "Proxy started and the Windows proxy is enabled." : _ClaraProxyStartError($iStartErr)
			EndIf
		Case "proxy-stop"
			_DisableWindowsProxy()
			_StopMitmproxy()
			$bOk = (Not _IsMitmproxyRunning()) And (Not _IsWindowsProxyOn())
			$sMessage = $bOk ? "Proxy stopped and the Windows proxy is disabled." : "The proxy could not be stopped completely."
		Case "proxy-remove"
			_RemoveMitmproxy()
			$bOk = Not _IsMitmproxyInstalled()
			$sMessage = $bOk ? "mitmproxy and its certificate were removed." : "mitmproxy could not be removed completely."
		Case "proxy-set-targeting"
			Local $sProxyModeArg = StringStripWS(_ClaraArgAt($aArgs, 0, "Global"), 3)
			Local $sProxyAppsArg = StringStripWS(_ClaraArgAt($aArgs, 1, ""), 3)
			Local $bProxyOk = False, $sProxyMsg = ""
			If StringLower($sProxyModeArg) = "global" Then
				IniWrite($sINIPath, "Options", "ProxyMode", "Global")
				IniWrite($sINIPath, "Options", "ProxyApps", "Global")
				$bProxyOk = True
				$sProxyMsg = "Proxy targeting saved: Global (all Adobe traffic)."
			ElseIf StringLower($sProxyModeArg) = "target" Then
				If $sProxyAppsArg = "" Then
					$sProxyMsg = "Select between 1 and 4 apps for targeted proxy mode."
				Else
					Local $aAvailableApps = _ClaraProxyAvailableAppNames()
					Local $aChosenApps = StringSplit($sProxyAppsArg, ",", 2)
					Local $aValidApps[0]
					Local $sProxyErr = ""
					For $sChosen In $aChosenApps
						Local $sChosenNorm = StringStripWS(String($sChosen), 3)
						If $sChosenNorm = "" Then ContinueLoop
						Local $bFound = False
						For $sAvailable In $aAvailableApps
							If StringLower(StringStripWS(String($sAvailable), 3)) = StringLower($sChosenNorm) Then
								$sChosenNorm = StringStripWS(String($sAvailable), 3)
								$bFound = True
								ExitLoop
							EndIf
						Next
						If Not $bFound Then
							$sProxyErr = "App not found: " & $sChosenNorm
							ExitLoop
						EndIf
						If UBound($aValidApps) >= 4 Then
							$sProxyErr = "Targeted mode allows at most 4 apps."
							ExitLoop
						EndIf
						_ArrayAdd($aValidApps, $sChosenNorm)
					Next
					If $sProxyErr <> "" Then
						$sProxyMsg = $sProxyErr
					ElseIf UBound($aValidApps) = 0 Then
						$sProxyMsg = "Select between 1 and 4 apps for targeted proxy mode."
					Else
						Local $sTargetedList = _ArrayToString($aValidApps, ", ")
						IniWrite($sINIPath, "Options", "ProxyMode", "Target")
						IniWrite($sINIPath, "Options", "ProxyApps", $sTargetedList)
						$bProxyOk = True
						$sProxyMsg = "Proxy targeting saved: " & $sTargetedList & ". Restart the proxy to apply it."
					EndIf
				EndIf
			Else
				$sProxyMsg = "Unknown proxy mode."
			EndIf
			$bOk = $bProxyOk
			$sMessage = $sProxyMsg
		Case "firewall-create"
			CreateFirewallRules()
			Local $aFirewallAfter = _ClaraFirewallRuleCounts()
			$bOk = ($aFirewallAfter[0] > 0)
			$sMessage = $bOk ? "Adobe block rules are in place (" & $aFirewallAfter[0] & " rules)." : "No firewall rules could be created. Check the engine log."
		Case "firewall-enable"
			EnableAllFWRules()
			Local $aFirewallEnable = _ClaraFirewallRuleCounts()
			$bOk = ($aFirewallEnable[0] > 0 And $aFirewallEnable[1] = $aFirewallEnable[0])
			If $aFirewallEnable[0] <= 0 Then
				$sMessage = "No Adobe block rules were found."
			ElseIf $bOk Then
				$sMessage = "All " & $aFirewallEnable[0] & " Adobe block rules are enabled."
			Else
				$sMessage = "Enabled " & $aFirewallEnable[1] & " of " & $aFirewallEnable[0] & " Adobe block rules."
			EndIf
		Case "firewall-disable"
			DisableAllFWRules()
			Local $aFirewallDisable = _ClaraFirewallRuleCounts()
			$bOk = ($aFirewallDisable[0] > 0 And $aFirewallDisable[1] = 0)
			If $aFirewallDisable[0] <= 0 Then
				$sMessage = "No Adobe block rules were found."
			ElseIf $bOk Then
				$sMessage = "All " & $aFirewallDisable[0] & " Adobe block rules are disabled."
			Else
				$sMessage = $aFirewallDisable[1] & " of " & $aFirewallDisable[0] & " Adobe block rules are still enabled."
			EndIf
		Case "firewall-remove"
			RemoveFirewallRules()
			Local $aFirewallRemove = _ClaraFirewallRuleCounts()
			$bOk = ($aFirewallRemove[0] = 0)
			$sMessage = $bOk ? "All Adobe block rules were removed." : $aFirewallRemove[0] & " Adobe block rules are still present."
		Case "firewall-open"
			OpenWF()
			$bOk = True
			$sMessage = "Windows Firewall opened."
		Case "ags-remove"
			Local $aAgsBefore = _ClaraAgsStatus()
			RemoveAGS()
			Local $aAgsAfter = _ClaraAgsStatus()
			$bOk = (Not $aAgsAfter[0] And Not $aAgsAfter[1])
			If $bOk And ($aAgsBefore[0] + $aAgsBefore[1]) = 0 Then
				$sMessage = "No Adobe Genuine Service components were found."
			ElseIf $bOk Then
				$sMessage = "Adobe Genuine Service components removed."
			Else
				$sMessage = "Removed part of the Adobe Genuine Service; some components remain."
			EndIf
		Case "ags-dummy"
			InstallAGSDummy()
			Local $aAgsDummy = _ClaraAgsStatus()
			$bOk = $aAgsDummy[2]
			$sMessage = $bOk ? "AGS dummy mode installed. Some Adobe apps may need a restart." : "AGS dummy mode could not be installed."
		Case "ags-restore"
			Local $aAgsRestoreBefore = _ClaraAgsStatus()
			If Not $aAgsRestoreBefore[2] Then
				$sMessage = "AGS dummy mode is not active."
			Else
				RestoreAGSDummy()
				Local $aAgsRestoreAfter = _ClaraAgsStatus()
				$bOk = (Not $aAgsRestoreAfter[2])
				$sMessage = $bOk ? "AGS files restored." : "AGS files could not be restored completely."
			EndIf
	EndSwitch
	If Not $bOk Then $sDetail = _ClaraPopupLogTail()
	_ClaraPopupWriteResult($sOutFile, $sAct, $bOk, $sMessage, $sDetail, "")
	Return $bOk ? 0 : 2
EndFunc
