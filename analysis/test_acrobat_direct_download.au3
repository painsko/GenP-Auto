; Regression harness for the direct Acrobat installer downloader (issue #29)
; and the Creative Cloud downloader guard (issue #30).
; Run with the AutoIt interpreter, as analysis/test_acrobat_direct_download.py does.
; It includes the real download-install module and uses a local HTTP fixture.
#include <Array.au3>
#include <File.au3>
#include <FileConstants.au3>

#include "..\work\GenP-v4.2.2-UI\includes\download-install.au3"

Global $g_bUiHeadless = True
Global $g_sUiLogFile = ""
Global $g_idDlTaskStep = 0
Global $g_idDlTaskLog = 0
Global $g_idDlTaskBar = 0
Global $g_sDlTaskLogText = ""
Global $g_sOVD_AUTO_DIR = ""
Global $g_sUiPhase = ""
Global $g_sUiMessage = ""
Global $g_sUiDetail = ""
Global $g_iDlStallSeconds = 600
Global $g_sDlDownloadsDir = ""
Global $g_sDlLastInstallError = ""
Global $g_sDlDirectManifestBase = "https://ccmdls.adobe.com"
Global $g_sDlDirectProductUrl = ""
Global $g_bUiLastFinishDone = False
Global $g_bUiLastFinishOk = False
Global $g_bUiPatchOk = False
Global $g_sUiPatchSummary = ""
Global $g_sUiInstallSap = ""
Global $g_sUiInstallVersion = ""
Global $g_sUiInstallLang = ""
Global $g_sUiInstallDir = ""
Global $g_bComError = False
Global $sINIPath = ""

Func _UiWriteStatus()
EndFunc

Local $sReport = ""
If $CmdLine[0] >= 1 Then $sReport = $CmdLine[1]
If $sReport <> "" Then
	Local $hReport = FileOpen($sReport, 2)
	If $hReport <> -1 Then FileClose($hReport)
EndIf
Local $iFail = 0

Func Check($sName, $bOk, $sDetail = "")
	Local $sLine = ($bOk ? "PASS" : "FAIL") & " | " & $sName
	If $sDetail <> "" Then $sLine &= " | " & StringReplace(StringReplace($sDetail, @CR, " "), @LF, " ")
	If $sReport <> "" Then FileWriteLine($sReport, $sLine)
	If Not $bOk Then $iFail += 1
EndFunc

If $CmdLine[0] < 4 Then
	Check("fixture arguments", False, "expected report, fixture root, base URL and range log")
	If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
	Exit 2
EndIf

Local $sRoot = $CmdLine[2]
Local $sBase = $CmdLine[3]
Local $sRangeLog = $CmdLine[4]
Local $sDownloads = $sRoot & "\downloads"
Local $sOvdDir = $sRoot & "\ovd-auto"
DirCreate($sDownloads)
DirCreate($sOvdDir)
$g_sDlDownloadsDir = $sDownloads
$g_sOVD_AUTO_DIR = $sOvdDir

; Issue #30: KCCC is omitted from the app list, while APRO and normal apps stay.
Local $sTsv = $sRoot & "\apps.tsv"
Local $iParse = _ManifestParseFile($sRoot & "\product_manifest.xml", $sTsv)
Check("manifest parse succeeds", $iParse = 0, "result=" & $iParse)
If FileExists($sTsv) Then
	Local $sTsvText = FileRead($sTsv)
	Check("APRO is listed with its manifest version", StringInStr($sTsvText, "APRO" & @TAB & "Acrobat" & @TAB & "26.1") > 0)
	Check("KCCC is omitted from the app list", StringInStr($sTsvText, "KCCC" & @TAB) = 0)
	Check("PHSP with a build GUID is kept", StringInStr($sTsvText, "PHSP" & @TAB & "Photoshop" & @TAB & "28.0.1") > 0)
Else
	Check("manifest TSV was written", False, $sTsv)
EndIf

; Issue #29: resolve the per-product manifest URL and select the primary EXE.
$g_sDlDirectProductUrl = $sBase & "/product_manifest.xml"
Local $sErr = ""
Local $sManifestPath = _DlFetchManifestUrl("APRO", "26.1", $sErr)
Check("direct manifest URL resolved for win64", $sManifestPath = "/apro-win64.xml", $sManifestPath & " " & $sErr)
Local $sBadPath = _DlFetchManifestUrl("PHSP", "99.0", $sErr)
Check("missing product version is rejected", $sBadPath = "" And $sErr <> "", $sErr)

Local $sXml = FileRead($sRoot & "\apro-manifest.xml")
Local $sAssetUrl = "", $iAssetSize = 0, $sAssetName = ""
Local $bAsset = _DlParseDirectAsset($sXml, $sAssetUrl, $iAssetSize, $sAssetName, $sErr)
Check("primary EXE is selected over older MSP assets", $bAsset And $sAssetName = "Acrobat_DC_Web_x64_WWMUI.exe" And $iAssetSize = 2500000, $sAssetName & " " & $iAssetSize & " " & $sErr)
Check("asset URL is kept from the manifest", StringLeft($sAssetUrl, 8) = "https://" And StringInStr($sAssetUrl, "Acrobat_DC_Web_x64_WWMUI.exe") > 0, $sAssetUrl)
Local $sBadXml = FileRead($sRoot & "\bad-manifest.xml")
Local $bBadAsset = _DlParseDirectAsset($sBadXml, $sAssetUrl, $iAssetSize, $sAssetName, $sErr)
Check("manifest without an EXE is rejected", Not $bBadAsset And $sErr <> "", $sErr)

Local $sArgs = _DlAcrobatSilentArgs("C:\Program Files\Adobe\Acrobat DC")
Check("Acrobat silent arguments contain the required switches", _
		StringInStr($sArgs, "/sAll") > 0 And StringInStr($sArgs, "/rs") > 0 And StringInStr($sArgs, "/msi") > 0 _
		And StringInStr($sArgs, "EULA_ACCEPT=YES") > 0 And StringInStr($sArgs, "SUPPRESS_APP_LAUNCH=YES") > 0 _
		And StringInStr($sArgs, 'INSTALLDIR="C:\Program Files\Adobe\Acrobat DC"') > 0, $sArgs)

; Direct installer download into a workspace, then resume from a partial file.
Local $sWorkspace = $sDownloads & "\Install_APRO_26.1_en_US"
DirCreate($sWorkspace)
Local $sTarget = $sWorkspace & "\Acrobat_DC_Web_x64_WWMUI.exe"
Local $sAsset = $sBase & "/assets/Acrobat_DC_Web_x64_WWMUI.exe"
Local $bCancelled = False
Local $iExit = _DlDownloadDirectAsset($sAsset, $sTarget, 2500000, $bCancelled, $sDownloads, "Install_APRO_26.1_*")
Check("direct download completes", $iExit = 0 And Not $bCancelled, "exit=" & $iExit)
Check("downloaded installer has the expected size", FileExists($sTarget) And FileGetSize($sTarget) = 2500000, FileExists($sTarget) ? String(FileGetSize($sTarget)) : "missing")
Local $bMagic = False
If FileExists($sTarget) Then
	Local $hMagic = FileOpen($sTarget, $FO_READ + $FO_BINARY)
	If $hMagic <> -1 Then
		$bMagic = (BinaryToString(FileRead($hMagic, 2), 1) = "MZ")
		FileClose($hMagic)
	EndIf
EndIf
Check("downloaded installer starts with MZ", $bMagic)

If FileExists($sTarget) Then
	Local $hSrc = FileOpen($sTarget, $FO_READ + $FO_BINARY)
	Local $bHead = FileRead($hSrc, 1000000)
	FileClose($hSrc)
	FileDelete($sTarget)
	If IsBinary($bHead) Then
		Local $hPart = FileOpen($sTarget & ".part", $FO_OVERWRITE + $FO_BINARY)
		FileWrite($hPart, $bHead)
		FileClose($hPart)
	EndIf
	Local $bCancel2 = False
	Local $iExit2 = _DlDownloadDirectAsset($sAsset, $sTarget, 2500000, $bCancel2, $sDownloads, "Install_APRO_26.1_*")
	Check("partial download resumes", $iExit2 = 0 And Not $bCancel2, "exit=" & $iExit2)
	Check("resumed installer size matches", FileExists($sTarget) And FileGetSize($sTarget) = 2500000, FileExists($sTarget) ? String(FileGetSize($sTarget)) : "missing")
	Check("HTTP range request was used for resume", FileExists($sRangeLog) And StringInStr(FileRead($sRangeLog), "range") > 0)
EndIf

Check("direct marker is written", _DlWriteDirectMarker($sWorkspace, "Acrobat_DC_Web_x64_WWMUI.exe", 2500000))
Check("direct workspace is recognized", _DlIsDirectWorkspace($sWorkspace))
Check("direct installer is found from its marker", _DlFindDirectInstaller($sWorkspace) = $sTarget)
Check("workspace lookup finds the direct download", _DlFindWorkspace("APRO", "26.1", $sDownloads) = $sWorkspace)
Check("newest workspace lookup finds the direct download", _DlFindNewestWorkspace($sDownloads) = $sWorkspace)
Check("setup lookup returns the direct installer", _DlFindSetupExe($sWorkspace) = $sTarget)
Check("direct workspace is removable", _DlIsRemovableWorkspace($sWorkspace))

; End-to-end direct Download only flow against the local manifest fixture.
Local $sFlowDownloads = $sRoot & "\flow-downloads"
DirCreate($sFlowDownloads)
$g_sDlDownloadsDir = $sFlowDownloads
$g_sDlDirectManifestBase = $sBase
$g_sDlDirectProductUrl = $sBase & "/product_manifest.xml"
$g_sUiPhase = ""
$g_sUiMessage = ""
Local $mBefore = _DlSnapshotAdobeDirs("")
_DlStartDirectManifestFlow("APRO", "Acrobat", "26.1", "zh_TW", "Chinese (Traditional)", "", $mBefore, $sFlowDownloads, False)
Check("direct download flow finishes", $g_sUiPhase = "DONE" And StringInStr($g_sUiMessage, "Download complete") > 0, $g_sUiPhase & " | " & $g_sUiMessage)
Local $sFlowWorkspace = $sFlowDownloads & "\Install_APRO_26.1_zh_TW"
Check("direct flow produced workspace and installer", _DlFindWorkspace("APRO", "26.1", $sFlowDownloads) = $sFlowWorkspace And FileExists($sFlowWorkspace & "\Acrobat_DC_Web_x64_WWMUI.exe"), $sFlowWorkspace)

; Issue #30: a direct KCCC request gets a clear unsupported message.
$g_sDlDownloadsDir = $sDownloads
$g_sUiInstallSap = "KCCC"
$g_sUiInstallVersion = "6.11.1"
$g_sUiInstallLang = "en_US"
$g_sUiInstallDir = ""
$g_sUiPhase = ""
$g_sUiMessage = ""
_DlStartFlow(True)
Check("KCCC request reports the official-installer guidance", _
		$g_sUiPhase = "STOPPED" And StringInStr($g_sUiMessage, "Install Creative Cloud from Adobe's official website") > 0, _
		$g_sUiPhase & " | " & $g_sUiMessage)

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
Exit ($iFail = 0 ? 0 : 1)
