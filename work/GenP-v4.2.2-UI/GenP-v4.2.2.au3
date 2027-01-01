#NoTrayIcon
#RequireAdmin
#AutoIt3Wrapper_Icon=Skull.ico
#AutoIt3Wrapper_Outfile_x64=GenP-v4.2.2.exe
#AutoIt3Wrapper_Res_Comment=GenP
#AutoIt3Wrapper_Res_CompanyName=GenP
#AutoIt3Wrapper_Res_Description=GenP
#AutoIt3Wrapper_Res_Fileversion=4.2.2.9
#AutoIt3Wrapper_Res_LegalCopyright=GenP 2026
#AutoIt3Wrapper_Res_LegalTradeMarks=GenP 2026
#AutoIt3Wrapper_Res_ProductName=GenP
#AutoIt3Wrapper_Res_ProductVersion=4.2.2.9
#AutoIt3Wrapper_Res_Field=ID|GenP-%date%-%time%
#AutoIt3Wrapper_Run_Au3Stripper=y
#AutoIt3Wrapper_Run_Tidy=n
#AutoIt3Wrapper_UseUpx=n
#AutoIt3Wrapper_UseX64=y

#include <Array.au3>
#include <ButtonConstants.au3>
#include <Crypt.au3>
#include <Date.au3>
#include <EditConstants.au3>
#include <File.au3>
#include <GUIConstantsEx.au3>
#include <GuiEdit.au3>
#include <GuiRichEdit.au3>
#include <GuiListView.au3>
#include <GUITab.au3>
#include <GuiTreeView.au3>
#include <Inet.au3>
#include <ListBoxConstants.au3>
#include <Misc.au3>
#include <MsgBoxConstants.au3>
#include <Process.au3>
#include <ProgressConstants.au3>
#include <ProcessConstants.au3>
#include <StaticConstants.au3>  
#include <String.au3>
#include <TreeViewConstants.au3>
#include <WindowsConstants.au3>
#include <WinAPI.au3>
#include <WinAPIProc.au3>
#include <WinAPISysWin.au3>
#include <WinAPITheme.au3>
#include <ComboConstants.au3>
#include <GUIComboBox.au3>

; Topaz declares module-level globals and model constants. Keep this include
; above the top-level UI-CLI dispatch so -ui-topaz-* actions can use them.
#include "includes\topaz.au3"
; Plugins module globals must also exist before the early UI-CLI dispatch.
#include "includes\plugins.au3"

AutoItSetOption("GUICloseOnESC", 0)

Global $g_Version = "4.2.2.21"
Global $g_bUiHeadless = False
Global $g_aUiTrustSelection = 0
Global $g_aUiFirewallSelection = 0
Global $g_sUiStatusFile = ""
Global $g_sUiLogFile = ""
Global $g_sUiPhase = ""
Global $g_sUiDetail = ""
Global $g_sUiMessage = ""
Global $g_bUiLastFinishOk = False
Global $g_bUiLastFinishDone = False
Global $g_sUiInstallSap = ""
Global $g_sUiInstallVersion = ""
Global $g_sUiInstallLang = ""
Global $g_sUiInstallDir = ""
Global $g_sUiPatchSummary = ""
Global $g_bUiPatchOk = False
Global $g_sPatchAttemptOutcome = ""
Global $g_sPatchConfigFingerprint = ""
Global $g_mPatchUnverified = 0
Global $g_bPatchUnverifiedLoaded = False
Global Const $g_sRepositoryURL = "https://github.com/painsko/GenP-Auto"
Global Const $g_cUiBackground = 0xFBF8F6
Global Const $g_cUiCard = 0xFFFFFF
Global Const $g_cUiHeader = 0x271811
Global Const $g_cUiHeaderMuted = 0xAFA39C
Global Const $g_cUiHeaderLink = 0xFDC593
Global Const $g_cUiText = 0x271811
Global Const $g_cUiTextMuted = 0x80726B
Global Const $g_cUiAccent = 0xF6823B
Global Const $g_cUiLink = 0xA6510F
Global Const $g_cUiProgressBack = 0xF0E8E2
Global Const $g_cUiError = 0x2828C6
Global $idBtnOpenDownloader = -1, $idBtnOpenDownloadsFolder = -1
Global $g_idRepositoryLink = 0, $g_idCopyFilePath = 0, $g_idCopyDirectory = 0
Global $g_idDiagnostics = 0
Global $g_idLightroomGuard = 0, $g_idLightroomGuardStatus = 0, $g_idLightroomGuardLog = 0
Global $g_sLightroomGuardDir = EnvGet("LOCALAPPDATA") & "\LightroomServiceGuard"
Global $g_sLightroomGuardPending = "", $g_tLightroomGuardPending = 0, $g_tLightroomGuardPoll = TimerInit()
Global $g_AppWndTitle = "GenP-Auto v" & $g_Version
Global $g_AppVersion = "GenP-Auto" & @CRLF & "Originally created by uncia" & @CRLF & "Download, install, migration and UI by Pyno"

Global $patchStatesINI = @ScriptDir & "\patch_states.ini"
Global $g_aStateQueue[0][5]
Global $g_bCryptActive = False
Global $g_mAppVersionQueue = ObjCreate("Scripting.Dictionary")
Global $g_mWinTrustQueue = ObjCreate("Scripting.Dictionary")
Global $g_mAppPrimaryExe = ObjCreate("Scripting.Dictionary")
Global $idSubProgress = -1
Global $idShowBetaApps = -1
Global $idEnableGood1 = -1
Global $idEnableNGLFirewall = -1
Global $idShowLaunchBar = -1
Global $idOlderVerDl = -1
Global $idFinalCleanCheck = -1
Global $idFullAdobeClean = -1
Global $idLabelRuntimeAuto = -1

Global $g_aAllFiles[0][6]
Global $g_hAppsBar = 0
Global $g_aAppsBarBtns[0][2]
Global $g_bAppsBarBuilt = False
Global $g_idAppsBarMinBtn    = -1
Global $g_idAppsBarConfigBtn = -1
Global $g_mCheckedState = ObjCreate("Scripting.Dictionary")
Global $g_bSearchCompleted = False
Global $g_bUpdateNoticeShown = False
Global $g_idOptionsProgress = -1
Global $g_sRequiresGood1Files = "|"
Global $g_idUpdateLink = 0
Global $g_sUpdateCheckOutFile = @ScriptDir & "\GenP_UpdateCheck_" & @AutoItPID & ".txt"
Global $g_bUpdateCheckRunning = False
Global $g_tUpdateCheckStart = 0
Global $g_iUpdatePollTick = 0
Global $g_bUpdateAvailable = False
Global $g_sUpdateAvailableTag = ""
Global $g_sUpdateAvailableUrl = ""
Global $g_bUpdateManualBusy = False

Global Const $g_iDownloadsTabIndex = 1 ; Downloads is the second tab
Global Const $g_iLogTabIndex = 8 ; Log is the last tab

Global $g_idStatusTitle = -1, $g_idStatusDetail = -1
Global $g_sCurrentSearchPath = ""

If Not _CliHelperMode() Then
	If _Singleton($g_AppWndTitle, 1) = 0 Then
		Exit
	EndIf
EndIf

Global $MyLVGroupIsExpanded = True
Global $g_aGroupIDs[0]
Global $fInterrupt = 0
Global $FilesToPatch[0][1], $FilesToPatchNull[0][1]
Global $FilesToRestore[0][1], $fFilesListed = 0
Global $MyhGUI, $hTab, $hMainTab, $hLogTab, $idMsg, $idListview, $g_idListview, $idButtonSearch, $idButtonStop
Global $g_hMsgBoxHook = 0, $g_pMsgBoxCBT = 0
OnAutoItExitRegister("_MsgBoxCenterDone")
Global $idButtonCustomFolder, $idBtnCure, $idBtnDeselectAll, $ListViewSelectFlag = 1
Global $idBtnModified = 0
Global $idBtnUpdateHosts, $idMemo, $timestamp, $idLog, $idBtnRestore, $idBtnCopyLog, $idFindACC
Global $idEnableMD5, $idOnlyAFolders, $idBtnSaveOptions, $idCustomDomainListLabel, $idCustomDomainListInput
Global $hPopupTab, $idBtnRemoveAGS, $idBtnCleanHosts, $idBtnEditHosts, $idLabelEditHosts, $sEditHostsText, $idBtnRestoreHosts, $idBtnAutoUpdateHosts

Global $g_aToolCtrls, $g_aOptCtrls, $g_aCheckCtrls, $idTriggerCaptureLaunch
Global $idBtnProxySetup, $idBtnProxyTargeting, $idBtnProxyStartStop, $idBtnProxyOpenLog, $idBtnProxyRemove
Global $g_idLblProxyStatus = 0

#Au3Stripper_Ignore_Variables=$g_sMITM_DIR,$g_sMITM_EXE,$g_sMITM_SCRIPT,$g_sMITM_LOG,$g_sMITM_PORT,$g_sMITM_PROXY,$g_sMITM_CERT_NAME,$g_iMitmproxyPID,$g_sOVD_DIR,$g_sOVD_EXE
Global Const $g_sMITM_DIR = @AppDataCommonDir & "\GenP\mitmproxy"
Global Const $g_sMITM_EXE = $g_sMITM_DIR & "\mitmdump.exe"
Global Const $g_sMITM_SCRIPT = $g_sMITM_DIR & "\mitmproxy_genuine_fullguard.py"
Global Const $g_sOVD_DIR = @TempDir & "\GenP_OVD"
Global Const $g_sOVD_EXE = $g_sOVD_DIR & "\main.exe"
Global Const $g_sMITM_LOG = $g_sMITM_DIR & "\mitmdump.log"
Global $g_sMITM_PORT = "8080"
Global $g_sMITM_PROXY = "127.0.0.1:8080"
Global Const $g_sMITM_CERT_NAME = "mitmproxy"
Global $g_iMitmproxyPID = 0
Global $g_sLastCertError = ""
Global $g_hMitmLogWin = 0
Global $g_hMitmRichEdit = 0
Global $g_idBtnLogClose = 0
Global $g_idBtnLogClear = 0
Global $g_idBtnLogAddToHosts = 0
Global $g_idLblLogStatus = 0
Global $g_bMitmLogWindowExists = False
Global $g_bHostsInjectInProgress = False
Global $g_iMitmAppendCounter = 0
Global Const $g_iMitmLogCharCap = 500000

#Au3Stripper_Ignore_Variables=$g_sHAU_TASK_NAME,$g_sHAU_PS1_TARGET,$g_sHAU_LOG_TARGET,$g_iHAU_METHOD_NONE,$g_iHAU_METHOD_BASIC,$g_iHAU_METHOD_ADVANCED
Global Const $g_sHAU_TASK_NAME = "UpdateHostsFile"
Global Const $g_sHAU_PS1_TARGET = @WindowsDir & "\System32\drivers\etc\UpdateHostsFile.ps1"
Global Const $g_sHAU_LOG_TARGET = @WindowsDir & "\System32\drivers\etc\UpdateHostsFile.log"
Global Const $g_iHAU_METHOD_NONE = 0
Global Const $g_iHAU_METHOD_BASIC = 1
Global Const $g_iHAU_METHOD_ADVANCED = 2

#Au3Stripper_Ignore_Variables=$g_sGUDE_DIR,$g_sGUDE_TASK_NAME,$g_sGUDE_PS1_TARGET,$g_sGUDE_LOG_TARGET
Global Const $g_sGUDE_DIR        = @AppDataCommonDir & "\GenP\gude"
Global Const $g_sGUDE_TASK_NAME  = "GenP Gude Log Cleanup"
Global Const $g_sGUDE_PS1_TARGET = $g_sGUDE_DIR & "\RemoveGudeLogs.ps1"
Global Const $g_sGUDE_LOG_TARGET = $g_sGUDE_DIR & "\RemoveGudeLogs.log"

Global $sRemoveAGSText, $idLabelRemoveAGS, $sCleanFirewallText, $idLabelCleanFirewall, $idBtnOpenWF, $idBtnCreateFW, $idBtnRemoveFW, $idBtnToggleFW
Global $sRuntimeInstallerText, $idLabelRuntimeInstaller, $idBtnToggleRuntimeInstaller, $sWinTrustText, $idLabelWinTrust, $idBtnToggleWinTrust, $idBtnDevOverride
Global $idBtnAGSInfo, $idBtnFirewallInfo, $idBtnHostsInfo, $idBtnRuntimeInfo, $idBtnWintrustInfo

#Au3Stripper_Ignore_Variables=$g_aHitPatternsThisFile
Global $g_aHitPatternsThisFile[0]
Global $g_idHyperlinkMain, $g_idHyperlinkOptions, $g_idHyperlinkPopup, $g_idHyperlinkLog
Global $g_idHyperlinkFW = 0, $g_idHyperlinkHosts = 0, $g_idHyperlinkWT = 0, $g_idHyperlinkAGS = 0, $g_idHyperlinkProxy = 0

Global $idBtnCollapseAll = 0, $idBtnExpandAll = 0
Global $idBtnCheckAll = 0, $idBtnUncheckAll = 0
Global $idBtnCheckUnpatched = 0, $idBtnCheckPatched = 0, $idBtnRefresh = 0

Global $g_bBetaPatchedThisRun = False
Global $g_bLightroomCloudThisRun = False

Global $idResetOnSave = 0
Global $idClearLicCaches = 0
Global $idReconcileStates = 0
Global $idCreateStates = 0
Global $idUseCustomDefault = 0
Global $idBtnSetCustomPath = 0
Global $idOptionsReminder = 0
Global $g_mOptionsSnapshot = 0
Global $g_bOptionsDirty = False
Global $g_iOptionsPollTick = 0
Global $g_bIsPatching = False
Global $g_bUxpHandledFile = False
Global $g_bPendingInfoReset = False
Global $g_bInModifiedMode = False
Global $g_bAutoPatchPending = False
Global $g_bAutoPatchRun = False

Global $g_AppCount = 0
Global $g_FilesToPatchCount = 0
Global $g_dotCounter = 0
Global $g_mScannedApps = 0
Global $g_mBlockedParents = 0
Global $g_mBlockedAppPaths = 0
Global $g_sLastScanDir = ""
Global $g_bStatusScreenReady = False
Global $g_bIsHighDpiScalingActive = False
Global $g_bFirstFileLogGap = True
Global $idBtnDummyAGS = 0
Global $idBtnRestoreAGS = 0
Global $idBtnSetTrustPath = 0
Global $idLabelTrustPath = 0
Global $g_sWinTrustPath
Global Const $g_sWT_IFEO = "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options"
Global Const $g_sWT_SxS = "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\SideBySide"
Global Const $g_sWT_WT64 = "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Cryptography\Wintrust\Config"
Global Const $g_sWT_WT32 = "HKEY_LOCAL_MACHINE\SOFTWARE\Wow6432Node\Microsoft\Cryptography\Wintrust\Config"

Global $sINIPath = @ScriptDir & "\config.ini"
If Not FileExists($sINIPath) Then
	FileInstall("config.ini", @ScriptDir & "\config.ini")
EndIf
Global $ConfigVerVar = IniRead($sINIPath, "Info", "ConfigVer", "????")

Global $g_aExpectedCounts[7][2] = [ _
		["TargetFiles", 85], _
		["RuntimeInstallers", 2], _
		["FirewallTrust", 36], _
		["DefaultPatterns", 1], _
		["CustomPatterns", 113], _
		["ExactBuilds", 38], _
		["Patches", 248]]

Local $sCfgProblem = _ConfigHealthProblem()
If $sCfgProblem <> "" Then
	MsgBox(BitOR($MB_OK, $MB_ICONERROR, $MB_SYSTEMMODAL), "GenP - Config Problem", $sCfgProblem)
	Exit
Else
	Local $sCountProblem = _ConfigCountProblems()
	If $sCountProblem <> "" Then
		MsgBox(BitOR($MB_OK, $MB_ICONWARNING, $MB_SYSTEMMODAL), "GenP - Config Incomplete", _
				"config.ini version matches (" & $g_Version & "), but the sections do not" & @CRLF & _
				"contain the expected number of entries for this build:" & @CRLF & @CRLF & _
				$sCountProblem & @CRLF & _
				"The config may be truncated or hand-edited." & @CRLF & _
				"Patching, firewall and hosts results could be incomplete." & @CRLF & _
				"Replace config.ini with the one shipped for " & $g_Version & ".")
		Exit
	EndIf
EndIf

Global $bUseCustomDefault = Number(IniRead($sINIPath, "Options", "UseCustomDefault", "0"))
Global $g_sCustomDefaultPath = StringRegExpReplace(IniRead($sINIPath, "Custom_Default", "Path", ""), "\\\\+", "\\")
Global $g_sPendingCustomPath = $g_sCustomDefaultPath

Global $bUseCustomWinTrust = Number(IniRead($sINIPath, "Options", "UseCustomWinTrust", "0"))
Global $g_sCustomWinTrustPath = StringRegExpReplace(IniRead($sINIPath, "Custom_WinTrust", "Path", ""), "\\\\+", "\\")
If $bUseCustomWinTrust = 1 And $g_sCustomWinTrustPath <> "" And FileExists($g_sCustomWinTrustPath) Then
	$g_sWinTrustPath = $g_sCustomWinTrustPath
Else
	$g_sWinTrustPath = @ProgramFilesDir & "\Adobe"
EndIf
$g_sWinTrustPath = StringRegExpReplace($g_sWinTrustPath, "\\\\+", "\\")
IniDelete($sINIPath, "Options", "WinTrustPath")

Global $MyDefPath
If $bUseCustomDefault = 1 And $g_sCustomDefaultPath <> "" And FileExists($g_sCustomDefaultPath) Then
	$MyDefPath = $g_sCustomDefaultPath
Else
	$MyDefPath = @ProgramFilesDir & "\Adobe"
EndIf
$MyDefPath = StringRegExpReplace($MyDefPath, "\\\\+", "\\")

IniWrite($sINIPath, "Default", "Path", @ProgramFilesDir & "\Adobe")

If Not FileExists($MyDefPath) Or Not StringInStr(FileGetAttrib($MyDefPath), "D") Then
	$MyDefPath = StringRegExpReplace(@ProgramFilesDir & "\Adobe", "\\\\+", "\\")
EndIf

Global $MyRegExpGlobalPatternSearchCount = 0, $Count = 0, $idProgressBar
Global $aOutHexGlobalArray[0], $aNullArray[0], $aInHexArray[0]
Global $MyFileToParse = "", $MyFileToParsSweatPea = "", $MyFileToParseEaclient = ""
Global $sz_type, $bFoundAcro32 = False, $bFoundGenericARM = False, $aSpecialFiles, $sSpecialFiles = "|"
Global $ProgressFileCountScale, $FileSearchedCount

Global $bFindACC = IniRead($sINIPath, "Options", "FindACC", "1")
Global $bEnableMD5 = 1
Global $bOnlyAFolders = IniRead($sINIPath, "Options", "OnlyDefaultFolders", "1")
Global $bShowBetaApps = IniRead($sINIPath, "Options", "ShowBetaApps", "1")
Global $bEnableGood1 = IniRead($sINIPath, "Options", "EnableGood1", "1")
Global $bClearLicCaches = IniRead($sINIPath, "Options", "ClearLicenseCaches", "1")
Global $bShowLaunchBar = Number(IniRead($sINIPath, "Options", "ShowLaunchBar", "0"))
Global $g_iAppsBarX = Number(IniRead($sINIPath, "Options", "LaunchBarX", "-1"))
Global $g_iAppsBarY    = Number(IniRead($sINIPath, "Options", "LaunchBarY", "-1"))
Global $g_sToolbarApps = IniRead($patchStatesINI, "Info", "ToolbarApps", "")
Global $bEnableNGLFirewall = IniRead($sINIPath, "Options", "NGLFirewall", "0")

Global $g_aNGLRelativePaths[9] = [ _
		"Common Files\Adobe\Adobe Desktop Common\NGL\adobe_licensing_wf.exe", _
		"Common Files\Adobe\Adobe Desktop Common\NGL\adobe_licensing_wf_helper.exe", _
		"Common Files\Adobe\Adobe Desktop Common\LCC\adobe_licensing_helper.exe", _
		"Adobe\Adobe Substance 3D Modeler\ngl\mangl\NGLWF_CCD\adobe_licensing_wf.exe", _
		"Adobe\Adobe Substance 3D Modeler\ngl\mangl\NGLWF_CCD\adobe_licensing_wf_helper.exe", _
		"Adobe\Adobe Substance 3D Modeler\ngl\mangl\LCC\adobe_licensing_helper.exe", _
		"Adobe\Adobe Substance 3D Modeler Beta\ngl\mangl\NGLWF_CCD\adobe_licensing_wf.exe", _
		"Adobe\Adobe Substance 3D Modeler Beta\ngl\mangl\NGLWF_CCD\adobe_licensing_wf_helper.exe", _
		"Adobe\Adobe Substance 3D Modeler Beta\ngl\mangl\LCC\adobe_licensing_helper.exe" _
		]
Global $g_sEdition = IniRead($sINIPath, "Options", "Edition", "GenP")

Global $g_sThirdPartyFirewall = ""
Global $fwc = ""
Global $SelectedApps = []

Global $sDefaultDomainListURL = "https://a.dove.isdumb.one/list.txt"
Global $sCurrentDomainListURL = IniRead($sINIPath, "Options", "CustomDomainListURL", $sDefaultDomainListURL)
Global $g_iDisplayOrientationScale = 1
Global $g_iHyperlinkClickTime = 0
Global Const $STN_CLICKED = 0

Local $tTargetFileList = IniReadSection($sINIPath, "TargetFiles")
Global $TargetFileList[0]
If Not @error Then
	ReDim $TargetFileList[$tTargetFileList[0][0]]
	For $i = 1 To $tTargetFileList[0][0]
		$TargetFileList[$i - 1] = StringReplace($tTargetFileList[$i][1], '"', "")
	Next
EndIf

$aSpecialFiles = IniReadSection($sINIPath, "CustomPatterns")
For $i = 1 To UBound($aSpecialFiles) - 1
	$sSpecialFiles = $sSpecialFiles & $aSpecialFiles[$i][0] & "|"
	Local $sPatternList = StringLower(StringReplace(StringReplace($aSpecialFiles[$i][1], '"', ''), ' ', ''))
	If StringInStr($sPatternList, "good1") > 0 Then
		$g_sRequiresGood1Files = $g_sRequiresGood1Files & StringLower($aSpecialFiles[$i][0]) & "|"
	EndIf
Next
; Adobe download/install/migration globals (moved from GenP-adobeApps.au3)


Global Const $g_aDlAppSaps[28] = [ _
		"AEFT", "PHSP", "PPRO", "AME", "ILST", "IDSN", "APRO", "AUDT", "CHAR", "DRWV", "FLPR", _
		"LTRM", "LRCC", "KBRG", "FRSC", "SBSTP", "SBSTD", "SBSTA", "STGR", "SHPR", _
		"AEFTBETA", "PHSPBETA", "PPROBETA", "AMEBETA", "ILSTBETA", "IDSNBETA", "AUDTBETA", "CHARBETA"]
Global Const $g_aDlAppNames[28] = [ _
		"After Effects", "Photoshop", "Premiere Pro", "Media Encoder", "Illustrator", "InDesign", "Acrobat", "Audition", _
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
Global $g_sDlLastInstallError = ""
Global $g_sDlDirectManifestBase = "https://ccmdls.adobe.com"
Global $g_sDlDirectProductUrl = "https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v6/products/all?_type=xml&channel=ccm&channel=sti&platform=win64,win32&productType=Desktop"
Global Const $g_sDlInstallerHash = "6490ca587adb40bff3589305fa21f6607ab624cf2feefecd6644f99e3ebf1be2"
Global Const $g_sDlSetupHash = "3d20655679c8829a6baad001851905927ef1b826e3eea594b7be3f8331211e39"
Global Const $g_sDlInstallerUrls = "https://github.com/painsko/GenP-Auto/releases/download/v4.2.2.1/installer-set.zip|https://media.githubusercontent.com/media/TheMythologist/GenP/9c3a5c1bac86865c546e5b341b86235ec963b926/v4.2.1-hotfix/GenP/resources/mitmproxy/installer.zip"
Global $g_iDlTaskDlg = 0, $g_idDlTaskTitle = 0, $g_idDlTaskStep = 0
Global $g_idDlTaskLog = 0, $g_idDlTaskBar = 0, $g_idDlTaskCancel = 0
Global $g_sDlTaskLogText = ""
Global $g_iDlStallSeconds = 600 ; Stop a download after this long without log or package growth (0 disables).
Global $g_bComError = False
Global $g_mMigratePlannedDest = 0
Global Const $g_sUpdateCheckApiUrl = "https://api.github.com/repos/painsko/GenP-Auto/releases/latest"
Global $g_iManualSetupPid = 0
Global $g_bManualFollowUp = False
Global $g_sManualSetupSap = ""
Global $g_sManualSetupVersion = ""
Global $g_sManualSetupWorkspace = ""
Global $g_mManualBeforeAdobe = 0
Global $g_sUiLogLast = ""

Global $g_aSignature = "r~~z}D99""sus8nl%o|:8myw9qoxz7q sno}9"

If $CmdLine[0] = 1 And $CmdLine[1] = "-updatehosts" Then
	UpdateHostsFile()
	Exit
EndIf

Global $g_bNoSplash = False
For $iNosplash = 1 To $CmdLine[0]
	If StringLower(StringStripWS($CmdLine[$iNosplash], 3)) = "-nosplash" Then $g_bNoSplash = True
Next

_InitializeFontLayoutEngine()







If _CliHelperMode() Then _CliRunHelper()

_CheckPatchStatesVersion()

GUIRegisterMsg($WM_COMMAND, "WM_COMMAND")

MainGui()
_ApplyStartupTab()
_UiApplyExternalLog()

Local $bHostsbakExists = False
If FileExists(@WindowsDir & "\System32\drivers\etc\hosts.bak") Then
	GUICtrlSetState($idBtnRestoreHosts, $GUI_ENABLE)
	$bHostsbakExists = True
EndIf

If _IsMitmproxyInstalled() Then
	GUICtrlSetState($idBtnProxyTargeting, $GUI_ENABLE)
	GUICtrlSetState($idBtnProxyStartStop, $GUI_ENABLE)
	GUICtrlSetState($idBtnProxyOpenLog, $GUI_ENABLE)
	GUICtrlSetState($idBtnProxyRemove, $GUI_ENABLE)
EndIf

If StringInStr(FileRead(@WindowsDir & "\System32\drivers\etc\hosts"), "# START - Adobe Blocklist") Then
	GUICtrlSetState($idBtnCleanHosts, $GUI_ENABLE)
EndIf

_ShowUpdateNoticeIfNeeded()
_UpdateCheckStartAuto()

If $bShowLaunchBar Then _RefreshAppsToolbar()

While 1

	If $g_iDisplayOrientationScale <> 1 And WinGetTitle($MyhGUI) <> $g_AppWndTitle Then
		WinSetTitle($MyhGUI, "", $g_AppWndTitle)
	EndIf

	Local $bHostsbakExistsNow
	If FileExists(@WindowsDir & "\System32\drivers\etc\hosts.bak") Then
		$bHostsbakExistsNow = True
	Else
		$bHostsbakExistsNow = False
	EndIf

	If $bHostsbakExistsNow <> $bHostsbakExists Then
		If $bHostsbakExistsNow Then
			GUICtrlSetState($idBtnRestoreHosts, $GUI_ENABLE)
		Else
			GUICtrlSetState($idBtnRestoreHosts, $GUI_DISABLE)
		EndIf
		$bHostsbakExists = $bHostsbakExistsNow
	EndIf

	$g_iOptionsPollTick += 1
	If $g_iOptionsPollTick >= 50 And Not $g_bIsPatching Then
		$g_iOptionsPollTick = 0
		CheckOptionsChanged()
		_RefreshLightroomGuard()
	EndIf
	$g_iUpdatePollTick += 1
	If $g_iUpdatePollTick >= 50 Then
		$g_iUpdatePollTick = 0
		_UpdateCheckPoll()
	EndIf
	If $g_bManualFollowUp Then _DlPollManualSetup()

	$idMsg = GUIGetMsg()
	If _AppsBar_Dispatch($idMsg) Then ContinueLoop

	If $g_bAutoPatchPending Then
		$g_bAutoPatchPending = False
		$g_bAutoPatchRun = True
		$idMsg = $idBtnCure
	EndIf

	Select
		Case $idMsg = $g_idLightroomGuard
			_ToggleLightroomGuard()
		Case $idMsg = $g_idLightroomGuardLog
			If FileExists($g_sLightroomGuardDir & "\guard.log") Then ShellExecute("notepad.exe", '"' & $g_sLightroomGuardDir & '\guard.log"')
		Case $idMsg = $g_idCopyFilePath
			_CopyListedPaths(False)
		Case $idMsg = $g_idCopyDirectory
			_CopyListedPaths(True)
		Case $idMsg = $GUI_EVENT_CLOSE
			If Not _FlushStateQueue() Then
				MsgBox($MB_ICONERROR, "Patch History Not Saved", "GenP could not save patch_states.ini." & @CRLF & @CRLF & _
						"Queued patch history is still held in this window. Correct the folder permissions, free space, or file lock, then choose Save Options or close this window again to retry.")
				ContinueLoop
			EndIf
			GUIDelete($MyhGUI)
			_Exit()
		Case $idMsg = $GUI_EVENT_RESIZED
			ContinueCase
		Case $idMsg = $GUI_EVENT_RESTORE
			ContinueCase
		Case $idMsg = $GUI_EVENT_MAXIMIZE
			Local $iWidth
			Local $aGui = WinGetPos($MyhGUI)
			Local $aRect = _GUICtrlListView_GetViewRect($g_idListview)
			If ($aRect[2] > $aGui[2]) Then
				$iWidth = $aGui[2] - 75
			Else
				$iWidth = $aRect[2] - 25
			EndIf
			GUICtrlSendMsg($idListview, $LVM_SETCOLUMNWIDTH, 1, $iWidth)

		Case $idMsg = $idButtonStop
			$ListViewSelectFlag = 0
			$fInterrupt = 1
			_ShowStatusScreen("stopped", $g_sLastScanDir)
			Sleep(1500)
			ReDim $g_aAllFiles[0][6]
			$g_bSearchCompleted = False
			$g_mCheckedState.RemoveAll()
			_ResetScanCounters()
			FillListViewWithInfo()
			MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "Waiting for user action.")
			GUICtrlSetState($idButtonStop, $GUI_HIDE)
			GUICtrlSetState($idButtonSearch, $GUI_SHOW)
			GUICtrlSetState($idButtonSearch, $GUI_ENABLE)
			GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
			GUICtrlSetState($idBtnDeselectAll, $GUI_DISABLE)
			GUICtrlSetState($idBtnCure, $GUI_DISABLE)
			_SetState($g_aToolCtrls, $GUI_ENABLE)
			_SetState($g_aOptCtrls, $GUI_ENABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_ENABLE)

		Case $idMsg = $idButtonSearch
			$fInterrupt = 0
			$g_bIsPatching = True
			GUICtrlSetData($idLog, "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP-Auto Version: " & $g_Version & @CRLF & "Config Version: " & $ConfigVerVar & @CRLF)
			GUICtrlSetState($idButtonSearch, $GUI_HIDE)
			GUICtrlSetState($idButtonStop, $GUI_SHOW)
			ToggleLog(0)
			GUICtrlSetState($idBtnDeselectAll, $GUI_DISABLE)
			GUICtrlSetState($idListview, $GUI_DISABLE)
			GUICtrlSetState($idBtnCure, $GUI_DISABLE)
			GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
			GUICtrlSetState($idBtnModified, $GUI_DISABLE)
			GUICtrlSetState($idButtonCustomFolder, $GUI_DISABLE)
			_SetState($g_aCheckCtrls, $GUI_DISABLE)
			_SetState($g_aToolCtrls, $GUI_DISABLE)
			_SetState($g_aOptCtrls, $GUI_DISABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)
			_ResetScanCounters()
			$g_bFirstFileLogGap = True
			_ShowStatusScreen("scanning", $MyDefPath)

			$FilesToPatch = $FilesToPatchNull
			$FilesToRestore = $FilesToPatchNull
			ReDim $g_aAllFiles[0][6]
			$g_bSearchCompleted = False
			$g_mCheckedState.RemoveAll()

			$timestamp = TimerInit()

			Local $FileCount

			If $bFindACC = 1 Then
				Local $aACCDirs[2]
				$aACCDirs[0] = EnvGet('ProgramFiles(x86)') & "\Common Files\Adobe"
				$aACCDirs[1] = EnvGet('ProgramFiles') & "\Common Files\Adobe"
				For $sAppsPanelDir In $aACCDirs
					If Not FileExists($sAppsPanelDir) Then ContinueLoop
					Local $aSize = DirGetSize($sAppsPanelDir, $DIR_EXTENDED)
					If UBound($aSize) >= 2 Then
						$FileCount = $aSize[1]
						RecursiveFileSearch($sAppsPanelDir, 0, $FileCount)
						ProgressWrite(0)
					EndIf
				Next
			EndIf

			$aSize = DirGetSize($MyDefPath, $DIR_EXTENDED)
			If UBound($aSize) >= 2 Then
				$FileCount = $aSize[1]
				$ProgressFileCountScale = 100 / $FileCount
				$FileSearchedCount = 0
				ProgressWrite(0)
				RecursiveFileSearch($MyDefPath, 0, $FileCount)
				Sleep(100)
				ProgressWrite(0)
			EndIf

			If $fInterrupt = 0 Then
				_ShowStatusScreen("complete", $MyDefPath)
				_SubProgressWrite(0)
				Sleep(3000)
			EndIf

			FillListViewWithFiles()

			_VerifyListedFiles(True)

			UpdateUIState()

			If _GUICtrlListView_GetItemCount($idListview) > 0 Then

				$ListViewSelectFlag = 1
				GUICtrlSetState($idButtonSearch, $GUI_DISABLE)
				GUICtrlSetState($idBtnDeselectAll, $GUI_DISABLE)
				GUICtrlSetState($idBtnCure, $GUI_ENABLE)

				If UBound($FilesToRestore) > 0 Then
					GUICtrlSetState($idBtnRestore, $GUI_ENABLE)
				EndIf
			Else
				$ListViewSelectFlag = 0
				FillListViewWithInfo()
				GUICtrlSetState($idBtnCure, $GUI_DISABLE)
				GUICtrlSetState($idBtnDeselectAll, $GUI_DISABLE)
				GUICtrlSetState($idButtonSearch, $GUI_ENABLE)
			EndIf

			_Expand_All_Click()

			GUICtrlSetState($idBtnDeselectAll, $GUI_ENABLE)
			GUICtrlSetState($idListview, $GUI_ENABLE)
			GUICtrlSetState($idButtonCustomFolder, $GUI_ENABLE)
			GUICtrlSetState($idButtonSearch, $GUI_SHOW)
			GUICtrlSetState($idButtonStop, $GUI_HIDE)
			_SetState($g_aToolCtrls, $GUI_ENABLE)
			_SetState($g_aOptCtrls, $GUI_ENABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_ENABLE)
			$g_bIsPatching = False

		Case $idMsg = $idButtonCustomFolder
			ToggleLog(0)
			MyFileOpenDialog()
			_Expand_All_Click()
			If $fFilesListed = 0 Then
				GUICtrlSetState($idBtnCure, $GUI_DISABLE)
				GUICtrlSetState($idBtnDeselectAll, $GUI_DISABLE)
				GUICtrlSetState($idButtonSearch, $GUI_ENABLE)
			Else
				GUICtrlSetState($idButtonSearch, $GUI_DISABLE)
				GUICtrlSetState($idBtnDeselectAll, $GUI_ENABLE)
				GUICtrlSetState($idBtnCure, $GUI_ENABLE)
			EndIf

		Case $idMsg = $idBtnCheckAll
			ToggleLog(0)
			For $i = 0 To _GUICtrlListView_GetItemCount($idListview) - 1
				_GUICtrlListView_SetItemChecked($idListview, $i, 1)
			Next
			$ListViewSelectFlag = 1

		Case $idMsg = $idBtnUncheckAll
			ToggleLog(0)
			For $i = 0 To _GUICtrlListView_GetItemCount($idListview) - 1
				_GUICtrlListView_SetItemChecked($idListview, $i, 0)
			Next
			$ListViewSelectFlag = 0

		Case $idMsg = $idBtnCheckUnpatched
			ToggleLog(0)
			Local $iCt = _GUICtrlListView_GetItemCount($idListview)
			Local $iChecked = 0
			For $i = 0 To $iCt - 1
				Local $sStatus = _GUICtrlListView_GetItemText($idListview, $i, 2)
				If _PatchStatusNeedsAttempt($sStatus) Then
					_GUICtrlListView_SetItemChecked($idListview, $i, 1)
					$iChecked += 1
				Else
					_GUICtrlListView_SetItemChecked($idListview, $i, 0)
				EndIf
			Next
			MemoWrite(@CRLF & "Checked " & $iChecked & " non-patched file(s) of " & $iCt & " listed.")
			$ListViewSelectFlag = ($iChecked > 0) ? 1 : 0

		Case $idMsg = $idBtnCheckPatched
			Local $iCt = _GUICtrlListView_GetItemCount($idListview)
			Local $iChecked = 0
			For $i = 0 To $iCt - 1
				Local $sStatus = _GUICtrlListView_GetItemText($idListview, $i, 2)
				If $sStatus = "Patched" Then
					_GUICtrlListView_SetItemChecked($idListview, $i, 1)
					$iChecked += 1
				Else
					_GUICtrlListView_SetItemChecked($idListview, $i, 0)
				EndIf
			Next
			MemoWrite(@CRLF & "Checked " & $iChecked & " patched file(s) of " & $iCt & " listed.")
			$ListViewSelectFlag = ($iChecked > 0) ? 1 : 0

		Case $idMsg = $idBtnRefresh
			ToggleLog(0)
			$fInterrupt = 0
			_RefreshSearch()

		Case $idMsg = $idBtnCure
			Local $bAutoPatchThisRun = $g_bAutoPatchRun
			$g_bAutoPatchRun = False
			Local $iAutoPatched = 0, $iAutoLeft = 0, $sAutoStatus = ""
			Local $sCureTgtWhy = _TargetFolderReady($MyDefPath)
			If $sCureTgtWhy <> "" Then
				MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Cannot Patch - Target Folder", $sCureTgtWhy)
				LogWrite(1, "Patch aborted - target folder not ready: " & $MyDefPath)
				If $bAutoPatchThisRun Then _DlSetStatus("Automatic patch aborted: the target folder is not ready.")
				ContinueLoop
			EndIf
			Local $sCureCfgWhy = _ConfigHealthProblem()
			If $sCureCfgWhy <> "" Then
				Local $iCureGo = MsgBox(BitOR($MB_YESNO, $MB_DEFBUTTON2, $MB_ICONWARNING, $MB_SYSTEMMODAL), _
						"GenP - Patch With Unverified Config?", _
						$sCureCfgWhy & @CRLF & @CRLF & _
						"Patching now may apply an incomplete or wrong pattern set, which can" & @CRLF & _
						"leave Adobe apps unbootable (black screens). Continue patching anyway?")
				If $iCureGo <> $IDYES Then
					MemoWrite(@CRLF & "Patch cancelled: config.ini failed verification." & @CRLF)
					LogWrite(1, "Patch aborted by config gate: " & StringReplace($sCureCfgWhy, @CRLF, " "))
					If $bAutoPatchThisRun Then _DlSetStatus("Automatic patch cancelled at the config check. Use Patch on the Main tab after saving options.")
					ContinueLoop
				EndIf
				LogWrite(1, "Patch proceeding despite config gate (user confirmed).")
			EndIf
			If _PromptStopAdobeProcessesForOp("patched") = 0 Then
				LogWrite(1, "Patch aborted by user at Adobe-process prompt.")
				If $bAutoPatchThisRun Then _DlSetStatus("Automatic patch cancelled. Use Patch on the Main tab when you are ready.")
				ContinueLoop
			EndIf
			Local $bPSE2026 = False, $bPRE2026 = False, $bORG2026 = False
			Local $aOrgItems[0], $aPseItems[0], $aPreItems[0]
			Local $iCountAll = _GUICtrlListView_GetItemCount($idListview)
			For $i = 0 To $iCountAll - 1
				If Not _GUICtrlListView_GetItemChecked($idListview, $i) Then ContinueLoop
				Local $sPath = _GUICtrlListView_GetItemText($idListview, $i, 1)
				Local $sGrp = _GetAppGroupName($sPath)
				If $sGrp = "Elements 2026 Organizer" Then
					$bORG2026 = True
					_ArrayAdd($aOrgItems, $i)
				ElseIf $sGrp = "Photoshop Elements 2026" Then
					$bPSE2026 = True
					_ArrayAdd($aPseItems, $i)
				ElseIf $sGrp = "Premiere Elements 2026" Then
					$bPRE2026 = True
					_ArrayAdd($aPreItems, $i)
				EndIf
			Next
			If $bAutoPatchThisRun Then
				LogWrite(1, "Auto-patch (create-states): Elements 2026 'patch together' prompt skipped." & @CRLF & "All installed items already queued and ready to patch.")
			ElseIf ($bPSE2026 Or $bPRE2026 Or $bORG2026) And Not ($bPSE2026 And $bPRE2026 And $bORG2026) Then
				Local $bHasPSE = False, $bHasPRE = False, $bHasORG = False
				For $i = 0 To $iCountAll - 1
					Local $sPath = _GUICtrlListView_GetItemText($idListview, $i, 1)
					Local $sGrp = _GetAppGroupName($sPath)
					If $sGrp = "Photoshop Elements 2026" Then $bHasPSE = True
					If $sGrp = "Premiere Elements 2026" Then $bHasPRE = True
					If $sGrp = "Elements 2026 Organizer" Then $bHasORG = True
				Next
				Local $sMissing = ""
				If $bHasPSE And Not $bPSE2026 Then $sMissing &= "  - Photoshop Elements 2026" & @CRLF
				If $bHasPRE And Not $bPRE2026 Then $sMissing &= "  - Premiere Elements 2026" & @CRLF
				If $bHasORG And Not $bORG2026 Then $sMissing &= "  - Elements 2026 Organizer" & @CRLF
				Local $iAns = MsgBox($MB_YESNOCANCEL, _
						"Elements 2026 - patch together?", _
						"Photoshop Elements, Premiere Elements and the Organizer" & @CRLF & _
						"share components and should be patched as a single unit." & @CRLF & @CRLF & _
						"These items are unchecked:" & @CRLF & $sMissing & @CRLF & _
						"Yes = auto-check them and continue" & @CRLF & _
						"No  = continue anyway (not recommended)" & @CRLF & _
						"Cancel = abort patch")
				If $iAns = $IDCANCEL Then
					$g_bIsPatching = False
					ContinueLoop
				ElseIf $iAns = $IDYES Then
					For $i = 0 To $iCountAll - 1
						Local $sPath = _GUICtrlListView_GetItemText($idListview, $i, 1)
						Local $sGrp = _GetAppGroupName($sPath)
						If ($sGrp = "Photoshop Elements 2026" And $bHasPSE) Or _
								($sGrp = "Premiere Elements 2026" And $bHasPRE) Or _
								($sGrp = "Elements 2026 Organizer" And $bHasORG) Then
							_GUICtrlListView_SetItemChecked($idListview, $i, 1)
						EndIf
					Next
					MemoWrite(@CRLF & "Auto-checked missing Elements 2026 items for consistent patch.")
				EndIf
			EndIf

			Local $bAppsSelected = False
			For $i = 0 To $iCountAll - 1
				If _GUICtrlListView_GetItemChecked($idListview, $i) Then
					$bAppsSelected = True
					ExitLoop
				EndIf
			Next

			If $bAppsSelected And $bEnableNGLFirewall = 1 Then
				If _EnableNGLFirewallRules(False) = -99 Then
					MemoWrite(@CRLF & "Patch cancelled - add your third-party firewall rules, then patch again.")
					ContinueLoop
				EndIf
			EndIf

			ToggleLog(0)
			If $bAutoPatchThisRun Then _DlSetStatus("Patching the new installation automatically...")
			$g_bIsPatching = True
			$g_bBetaPatchedThisRun = False
			$g_bLightroomCloudThisRun = False
			_SetState($g_aOptCtrls, $GUI_DISABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)
			_SetState($g_aCheckCtrls, $GUI_DISABLE)
			GUICtrlSetState($idListview, $GUI_DISABLE)
			GUICtrlSetState($idBtnDeselectAll, $GUI_DISABLE)
			GUICtrlSetState($idButtonSearch, $GUI_DISABLE)
			GUICtrlSetState($idBtnCure, $GUI_DISABLE)
			GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
			GUICtrlSetState($idButtonCustomFolder, $GUI_DISABLE)
			_SetState($g_aToolCtrls, $GUI_DISABLE)
			_SetState($g_aOptCtrls, $GUI_DISABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)
			_Expand_All_Click()

			Local $ItemFromList
			Local $iTotalChecked = 0, $iDone = 0
			Local $iFirstChecked = -1
			For $i = 0 To _GUICtrlListView_GetItemCount($idListview) - 1
				If _GUICtrlListView_GetItemChecked($idListview, $i) = True Then
					$iTotalChecked += 1
					If $iFirstChecked = -1 Then $iFirstChecked = $i
				EndIf
			Next

			If $iFirstChecked >= 0 Then
				_GUICtrlListView_EnsureVisible($idListview, $iFirstChecked, 0)
			EndIf

			ProgressWrite(0)
			_SubProgressWrite(0)
			If $bEnableMD5 = 1 Then
				_Crypt_Startup()
				$g_bCryptActive = True
			EndIf

			For $i = 0 To _GUICtrlListView_GetItemCount($idListview) - 1

				If _GUICtrlListView_GetItemChecked($idListview, $i) = True Then

					_GUICtrlListView_SetItemSelected($idListview, $i)
					$ItemFromList = _GUICtrlListView_GetItemText($idListview, $i, 1)
					Local $sStartupBlock = _StartupPatchBlockReason($ItemFromList)
					If $sStartupBlock <> "" Then
						MemoWrite(@CRLF & $sStartupBlock & @CRLF & "No files changed: " & $ItemFromList)
						LogWrite(1, $sStartupBlock & " - " & $ItemFromList)
						Local $sBlockKind = _PatchBlockKind($sStartupBlock)
						Local $sBlockStatus = "Unsupported"
						If $sBlockKind = "not-required" Or $sBlockKind = "support-skipped" Then $sBlockStatus = "Skipped"
						_GUICtrlListView_SetItemText($idListview, $i, $sBlockStatus, 2)
						_GUICtrlListView_SetItemChecked($idListview, $i, False)
						$iDone += 1
						ContinueLoop
					EndIf

					_GUICtrlListView_SetItemText($idListview, $i, "Patching...", 2)

					_GUICtrlListView_EnsureVisible($idListview, $i, 0)

					If $g_bFirstFileLogGap Then
						LogWrite(1, "")
						$g_bFirstFileLogGap = False
					EndIf

					If _PathIsBeta($ItemFromList) Then
						$g_bBetaPatchedThisRun = True
						LogWrite(1, "Beta app detected. This may break with any update, no support provided.")
					EndIf

					If _PathIsLightroomCloud($ItemFromList) Then
						$g_bLightroomCloudThisRun = True
						LogWrite(1, "Lightroom (cloud) detected. Patched installs are unreliable - use Lightroom Classic for full compatibility.")
					EndIf

					If FileGetSize($ItemFromList) > 200 * 1024 * 1024 Then
						_PatchLargeFileWithPatterns($ItemFromList)
					Else
						MyGlobalPatternSearch($ItemFromList)
						If Not $g_bUxpHandledFile Then
							MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $ItemFromList & @CRLF & "---" & @CRLF & "medication :)")
							LogWrite(1, $ItemFromList)
						EndIf

						MyGlobalPatternPatch($ItemFromList, $aOutHexGlobalArray)
					EndIf

					_GUICtrlListView_SetItemText($idListview, $i, "Verifying...", 2)

					$iDone += 1
					If $bAutoPatchThisRun Then _DlSetStatus("Patching the new installation automatically (" & $iDone & "/" & $iTotalChecked & " files)...")
					If $iTotalChecked > 0 Then ProgressWrite(Round($iDone / $iTotalChecked * 100))

					Sleep(50)

				EndIf

				_GUICtrlListView_SetItemChecked($idListview, $i, False)
			Next

			If $g_bCryptActive Then
				_Crypt_Shutdown()
				$g_bCryptActive = False
			EndIf

			_FlushStateQueue()
			_VerifyListedFiles(True)
			_RefreshAppsToolbar()

			If $bAutoPatchThisRun Then
				For $iAuto = 0 To _GUICtrlListView_GetItemCount($idListview) - 1
					$sAutoStatus = _GUICtrlListView_GetItemText($idListview, $iAuto, 2)
					If $sAutoStatus = "Patched" Then
						$iAutoPatched += 1
					ElseIf _PatchStatusNeedsAttempt($sAutoStatus) Then
						$iAutoLeft += 1
					EndIf
				Next
			EndIf

			If $idClearLicCaches <> 0 And _IsChecked($idClearLicCaches) Then _ClearLicenseCachesLight()

			ProgressWrite(0)
			_SubProgressWrite(0)

			$g_bIsPatching = False
			_SetState($g_aOptCtrls, $GUI_ENABLE)
			CheckOptionsChanged()

			If $g_bInModifiedMode Then
				Local $iStillTodo = 0
				Local $iRow = _GUICtrlListView_GetItemCount($g_idListview) - 1
				_SendMessageL($g_idListview, $WM_SETREDRAW, False, 0)
				While $iRow >= 0
					Local $sStatusMod = _GUICtrlListView_GetItemText($g_idListview, $iRow, 2)
					If $sStatusMod = "Patched" Then
						_GUICtrlListView_DeleteItem($g_idListview, $iRow)
					Else
						$iStillTodo += 1
					EndIf
					$iRow -= 1
				WEnd
				_SendMessageL($g_idListview, $WM_SETREDRAW, True, 0)
				_RedrawWindow($g_idListview)

				If $iStillTodo = 0 Then
					MemoWrite(@CRLF & "Modified work queue is now empty.")
					LogWrite(1, "Modified work queue drained - all files patched.")

					If $bEnableNGLFirewall = 1 Then
						MemoWrite(@CRLF & "Notice: NGL Firewall isolation rule is active; network channels are locked down.")
						MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Network Isolation Active", _
								"The NGL Firewall rule is successfully monitoring active modules." & @CRLF & @CRLF & _
								"A full system restart is not strictly mandatory for the firewall rules, " & @CRLF & _
								"but closing and reopening your applications is recommended to apply states.")
					EndIf
					_ShowEmptyModifiedNotice()
					$g_bIsPatching = False
					$g_bPendingInfoReset = False
					_RestorePostOpUI()
					UpdateUIState()
					ToggleLog(1)
					_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
					MemoWrite(@CRLF & "Patch run finished. Review the file results before continuing.")
				Else
					MemoWrite(@CRLF & "Unpatched: " & $iStillTodo & " file(s) still need patching (click Patch again).")
					LogWrite(1, "Unpatched: " & $iStillTodo & " file(s) remain after patch run.")
					$g_bIsPatching = False
					$g_bPendingInfoReset = True
					_RestorePostOpUI()
					UpdateUIState()
					ToggleLog(1)
					GUICtrlSetState($hLogTab, $GUI_SHOW)
					_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
					MemoWrite(@CRLF & "Patch run finished. Review the file results before continuing.")

					_FinalisePatchRun()
					ContinueLoop
				EndIf
			EndIf

			$g_bPendingInfoReset = True

			UpdateUIState()

			MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "waiting for user action")
			GUICtrlSetState($idListview, $GUI_ENABLE)
			GUICtrlSetState($idButtonSearch, $GUI_ENABLE)
			GUICtrlSetState($idButtonCustomFolder, $GUI_ENABLE)
			GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
			GUICtrlSetState($idBtnCure, $GUI_DISABLE)
			_SetState($g_aToolCtrls, $GUI_ENABLE)
			_SetState($g_aOptCtrls, $GUI_ENABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_ENABLE)
			FillListViewWithInfo()

			If $bFoundAcro32 = True Then
				MsgBox($MB_SYSTEMMODAL, "Information", "GenP does not patch the x32 bit version of Acrobat." & @CRLF & @CRLF & "Please use the x64 bit version of Acrobat.")
				LogWrite(1, "GenP does not patch the x32 bit version of Acrobat. Please use the x64 bit version of Acrobat.")
			EndIf
			If $bFoundGenericARM = True Then
				MsgBox($MB_SYSTEMMODAL, "Information", "This GenP build does not support ARM binaries, only x64.")
				LogWrite(1, "This GenP build does not support ARM binaries, only x64.")
			EndIf

			ToggleLog(1)
			If $bAutoPatchThisRun Then
				MemoWrite(@CRLF & "Patch run finished. Review the file results before continuing.")
				_FinalisePatchRun()
				Local $sAutoMsg = "Automatic patch finished: " & $iAutoPatched & " file(s) patched"
				If $iAutoLeft > 0 Then $sAutoMsg &= ", " & $iAutoLeft & " still unpatched or unknown"
				$sAutoMsg &= ". See the Log tab for details."
				_DlSetStatus($sAutoMsg)
				_DlLog($sAutoMsg)
				_GUICtrlTab_SetCurFocus($hTab, $g_iDownloadsTabIndex)
			Else
				GUICtrlSetState($hLogTab, $GUI_SHOW)
				_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)
				MemoWrite(@CRLF & "Patch run finished. Review the file results before continuing.")
				_FinalisePatchRun()
			EndIf

		Case $idMsg = $idBtnModified
			$fInterrupt = 0
			$g_bIsPatching = True
			GUICtrlSetData($idLog, "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP-Auto Version: " & $g_Version & @CRLF & "Config Version: " & $ConfigVerVar & @CRLF)
			GUICtrlSetState($idButtonSearch, $GUI_HIDE)
			GUICtrlSetState($idButtonStop, $GUI_SHOW)
			ToggleLog(0)
			GUICtrlSetState($idBtnDeselectAll, $GUI_DISABLE)
			GUICtrlSetState($idListview, $GUI_DISABLE)
			GUICtrlSetState($idBtnCure, $GUI_DISABLE)
			GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
			GUICtrlSetState($idBtnModified, $GUI_DISABLE)
			GUICtrlSetState($idButtonCustomFolder, $GUI_DISABLE)
			_SetState($g_aCheckCtrls, $GUI_DISABLE)
			_SetState($g_aToolCtrls, $GUI_DISABLE)
			_SetState($g_aOptCtrls, $GUI_DISABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)

			MemoWrite(@CRLF & "Modified workflow: scanning + verifying...")
			_RefreshSearch()

			GUICtrlSetState($idButtonStop, $GUI_HIDE)
			GUICtrlSetState($idButtonSearch, $GUI_SHOW)
			GUICtrlSetState($idListview, $GUI_ENABLE)
			GUICtrlSetState($idButtonCustomFolder, $GUI_ENABLE)
			_SetState($g_aToolCtrls, $GUI_ENABLE)
			_SetState($g_aOptCtrls, $GUI_ENABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_ENABLE)

			Local $iKept = _ApplyModifiedFilter()

			If $iKept = 0 Then
				$g_bIsPatching = False
				_ShowEmptyModifiedNotice()
			Else
				UpdateUIState()
			EndIf

		Case $idMsg = $idBtnRestore
			Local $sRestTgtWhy = _TargetFolderReady($MyDefPath)
			If $sRestTgtWhy <> "" Then
				MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Cannot Restore - Target Folder", $sRestTgtWhy)
				LogWrite(1, "Restore aborted - target folder not ready: " & $MyDefPath)
				ContinueLoop
			EndIf

			If _PromptStopAdobeProcessesForOp("restored") = 0 Then
				LogWrite(1, "Restore aborted by user at Adobe-process prompt.")
				ContinueLoop
			EndIf

			GUICtrlSetData($idLog, "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP-Auto Version: " & $g_Version & "" & @CRLF & "Config Version: " & $ConfigVerVar & "" & @CRLF)
			ToggleLog(0)
			$g_bIsPatching = True

			_SetState($g_aOptCtrls, $GUI_DISABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_DISABLE)
			_SetState($g_aCheckCtrls, $GUI_DISABLE)
			GUICtrlSetState($idListview, $GUI_DISABLE)
			GUICtrlSetState($idBtnDeselectAll, $GUI_DISABLE)
			GUICtrlSetState($idButtonSearch, $GUI_DISABLE)
			GUICtrlSetState($idBtnCure, $GUI_DISABLE)
			GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
			GUICtrlSetState($idButtonCustomFolder, $GUI_DISABLE)
			_SetState($g_aToolCtrls, $GUI_DISABLE)
			_Expand_All_Click()

			Local $ItemFromList
			Local $iTotalChecked = 0, $iDone = 0
			Local $aRestoredPaths[0]
			Local $aUnrestoredInUse[0]
			Local $iFirstChecked = -1
			For $i = 0 To _GUICtrlListView_GetItemCount($idListview) - 1
				If _GUICtrlListView_GetItemChecked($idListview, $i) = True Then
					$iTotalChecked += 1
					If $iFirstChecked = -1 Then $iFirstChecked = $i
				EndIf
			Next

			If $iFirstChecked >= 0 Then
				_GUICtrlListView_EnsureVisible($idListview, $iFirstChecked, 0)
			EndIf

			ProgressWrite(0)
			_SubProgressWrite(0)
			If $bEnableMD5 = 1 Then
				_Crypt_Startup()
				$g_bCryptActive = True
			EndIf

			For $i = 0 To _GUICtrlListView_GetItemCount($idListview) - 1

				If _GUICtrlListView_GetItemChecked($idListview, $i) = True Then

					_GUICtrlListView_SetItemSelected($idListview, $i)

					$ItemFromList = _GUICtrlListView_GetItemText($idListview, $i, 1)
					_ArrayAdd($aRestoredPaths, $ItemFromList)

					_GUICtrlListView_SetItemText($idListview, $i, "Restoring...", 2)
					_SubProgressWrite(50)

					_GUICtrlListView_EnsureVisible($idListview, $i, 0)

					Local $bOk = RestoreFile($ItemFromList)

					If $bOk = 1 Then
						_GUICtrlListView_SetItemText($idListview, $i, "Unpatched", 2)
					ElseIf $bOk = -1 Then
						_GUICtrlListView_SetItemText($idListview, $i, "In use", 2)
						_ArrayAdd($aUnrestoredInUse, $ItemFromList)
					Else
						_GUICtrlListView_SetItemText($idListview, $i, "No backup", 2)
					EndIf

					_SubProgressWrite(100)
					$iDone += 1
					If $iTotalChecked > 0 Then ProgressWrite(Round($iDone / $iTotalChecked * 100))

					MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $ItemFromList & @CRLF & "---" & @CRLF & "restoring :)")
					Sleep(50)

				EndIf

				_GUICtrlListView_SetItemChecked($idListview, $i, False)
			Next

			If $g_bCryptActive Then
				_Crypt_Shutdown()
				$g_bCryptActive = False
			EndIf

			_CleanOrphanBaks($aRestoredPaths)

			_FlushStateQueue()
			_RefreshAppsToolbar()

			If UBound($aUnrestoredInUse) > 0 Then
				Local $sUnrestMsg = UBound($aUnrestoredInUse) & " file(s) could not be restored because they were still in use:" & @CRLF & @CRLF
				For $iU = 0 To UBound($aUnrestoredInUse) - 1
					$sUnrestMsg &= "  - " & $aUnrestoredInUse[$iU] & @CRLF
				Next
				$sUnrestMsg &= @CRLF & "Their backups (.bak) have been preserved. Close any open" & @CRLF & "Adobe apps and run Restore again to finish."
				LogWrite(1, "Restore finished with " & UBound($aUnrestoredInUse) & " file(s) left unrestored (in use).")
				MsgBox(BitOR($MB_OK, $MB_ICONEXCLAMATION, $MB_SYSTEMMODAL), "Some Files Not Restored", $sUnrestMsg)
			EndIf

			ProgressWrite(0)
			_SubProgressWrite(0)

			$g_bIsPatching = False

			_SetState($g_aOptCtrls, $GUI_ENABLE)
			CheckOptionsChanged()

			$g_bPendingInfoReset = True

			UpdateUIState()

			MemoWrite(@CRLF & "Path" & @CRLF & "---" & @CRLF & $MyDefPath & @CRLF & "---" & @CRLF & "waiting for user action")

			GUICtrlSetState($idListview, $GUI_ENABLE)
			GUICtrlSetState($idButtonCustomFolder, $GUI_ENABLE)
			GUICtrlSetState($idBtnRestore, $GUI_DISABLE)
			GUICtrlSetState($idBtnCure, $GUI_DISABLE)
			GUICtrlSetState($idButtonSearch, $GUI_ENABLE)
			_SetState($g_aToolCtrls, $GUI_ENABLE)
			GUICtrlSetState($idBtnSaveOptions, $GUI_ENABLE)
			FillListViewWithInfo()

			ToggleLog(1)
			_GUICtrlTab_SetCurFocus($hTab, $g_iLogTabIndex)

		Case $idMsg = $idBtnCopyLog
			SendToClipBoard()
		Case $idMsg = $g_idDiagnostics
			_ShowDiagnostics()

		Case $idMsg = $idFindACC
			If _IsChecked($idFindACC) Then
				$bFindACC = 1
			Else
				$bFindACC = 0
			EndIf
			_ApplyVisibilityFilter()
			CheckOptionsChanged()

		Case $idMsg = $idOnlyAFolders
			If _IsChecked($idOnlyAFolders) Then
				$bOnlyAFolders = 1
			Else
				$bOnlyAFolders = 0
			EndIf
			If Not $g_bSearchCompleted Then FillListViewWithInfo()
			CheckOptionsChanged()

		Case $idMsg = $idShowBetaApps
			If _IsChecked($idShowBetaApps) Then
				$bShowBetaApps = 1
			Else
				$bShowBetaApps = 0
			EndIf
			_ApplyVisibilityFilter()
			CheckOptionsChanged()

		Case $idMsg = $idEnableGood1
			If _IsChecked($idEnableGood1) Then
				$bEnableGood1 = 1
			Else
				$bEnableGood1 = 0
			EndIf
			_ApplyVisibilityFilter()
			CheckOptionsChanged()

		Case $idMsg = $idResetOnSave
			CheckOptionsChanged()

		Case $idMsg = $idFinalCleanCheck
			CheckOptionsChanged()

		Case $idMsg = $idEnableNGLFirewall
			If _IsChecked($idEnableNGLFirewall) Then
				$bEnableNGLFirewall = 1
			Else
				$bEnableNGLFirewall = 0
			EndIf
			CheckOptionsChanged()

		Case $idMsg = $idClearLicCaches
			If Not _IsChecked($idClearLicCaches) Then
				Local $iKeepLic = MsgBox(BitOR($MB_YESNO, $MB_ICONQUESTION, $MB_DEFBUTTON1, $MB_SYSTEMMODAL), _
						"Clear License Caches  -  Recommended", _
						"Clearing licence caches after patching is recommended and is on by default." & @CRLF & @CRLF & _
						"Leaving it on clears stale licence state so apps don't show licence errors" & @CRLF & _
						"straight after patching." & @CRLF & @CRLF & _
						"Keep it enabled?" & @CRLF & @CRLF & _
						"Yes = keep it on (recommended)." & @CRLF & _
						"No = turn it off.")
				If $iKeepLic <> $IDNO Then GUICtrlSetState($idClearLicCaches, $GUI_CHECKED)
			EndIf
			CheckOptionsChanged()

		Case $idMsg = $idShowLaunchBar
			CheckOptionsChanged()

		Case $idMsg = $idOlderVerDl
			CheckOptionsChanged()

		Case $idMsg = $idFullAdobeClean
			_RunFullAdobeClean()

		Case $idMsg = $idReconcileStates
			If _IsChecked($idReconcileStates) Then GUICtrlSetState($idCreateStates, $GUI_UNCHECKED)
			CheckOptionsChanged()

		Case $idMsg = $idCreateStates
			If _IsChecked($idCreateStates) Then GUICtrlSetState($idReconcileStates, $GUI_UNCHECKED)
			CheckOptionsChanged()

		Case $idMsg = $idUseCustomDefault
			If _IsChecked($idUseCustomDefault) Then
				Local $sPickedPath = _BrowseForFolderDialog("Select the folder to open to on launch", $MyhGUI)
				If $sPickedPath <> "" Then
					GUICtrlSetData($idBtnSetCustomPath, StringRegExpReplace($sPickedPath, "\\\\+", "\\\\"))
				EndIf
			EndIf
			CheckOptionsChanged()

		Case $idMsg = $idTriggerCaptureLaunch
			CheckOptionsChanged()

		Case $idMsg = $idDlDeleteSourcesAfterInstall
			CheckOptionsChanged()

		Case $idMsg = $idBtnOpenDownloader
			_LaunchAdobeDownloader()

		Case $idMsg = $idBtnOpenDownloadsFolder
			_OpenAdobeDownloadsFolder()

		Case $idMsg = $idBtnDlInstall
			_DlStartFlow(True)

		Case $idMsg = $idBtnDlDownload
			_DlStartFlow(False)

		Case $idMsg = $idBtnDlManual
			_DlRunManualInstaller()

		Case $idMsg = $idBtnDlRefresh
			_DlRefreshAppList()

		Case $idMsg = $idBtnDlMigrate
			_DlRunMigrationStandalone()

		Case $idMsg = $idBtnDlMigrateLog
			_DlOpenMigrationLog()

		Case $idMsg = $idBtnDlCleanup
			_DlCleanupDownloadsDialog()

		Case $idMsg = $idBtnSaveOptions
			Local $bShouldTrigger    = _IsChecked($idTriggerCaptureLaunch)
			Local $bLaunchOlderVerDl = _IsChecked($idOlderVerDl)
			SaveOptionsToConfig()

			If $bLaunchOlderVerDl Then
				GUICtrlSetState($idOlderVerDl, $GUI_UNCHECKED)
				_SnapshotOptions()
				_LaunchAdobeDownloader()
			EndIf

			If $bShouldTrigger Then
				_TriggerOneOffCaptureAndLaunch()
				GUICtrlSetState($idTriggerCaptureLaunch, $GUI_UNCHECKED)
				_SnapshotOptions()
			EndIf

			If Number($bEnableGood1) Then
				If Not _IsGudeCleanupInstalled() And IniRead($sINIPath, "Options", "GudeDismissed", "0") <> "1" Then
					_ShowGudeSetupPrompt()
				EndIf
			Else
				If _IsGudeCleanupInstalled() And IniRead($sINIPath, "Options", "GudeDismissedRemove", "0") <> "1" Then
					_ShowGudeRemovePrompt()
				EndIf
			EndIf

		Case $idMsg = $idBtnRemoveAGS
			RemoveAGS()

		Case $idMsg = $idBtnDummyAGS
			InstallAGSDummy()

			MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION, $MB_SYSTEMMODAL), _
					"Restart Required", _
					"Dummy AGS components have been installed." & @CRLF & @CRLF & _
					"A device restart is required so the changes take effect." & @CRLF & _
					"GenP will now restart your device. Please save any open work" & @CRLF & _
					"in other applications before continuing.")

			LogWrite(1, "Dummy AGS install - restart enforced.")
			Shutdown(BitOR(2, 16))
			Exit

		Case $idMsg = $idBtnRestoreAGS
			RestoreAGSDummy()

		Case $idMsg = $idBtnSetTrustPath
			Local $sSelected = _BrowseForFolderDialog("Select the Adobe installation folder for WinTrust", $MyhGUI)
			If $sSelected = "" Then ContinueLoop
			$g_sWinTrustPath = $sSelected
			$g_sCustomWinTrustPath = $sSelected
			$bUseCustomWinTrust = 1
			GUICtrlSetData($idLabelTrustPath, "Path: " & $g_sWinTrustPath)
			IniWrite($sINIPath, "Custom_WinTrust", "Path", $g_sWinTrustPath)
			IniWrite($sINIPath, "Options", "UseCustomWinTrust", "1")
			IniDelete($sINIPath, "Options", "WinTrustPath")
			MemoWrite(@CRLF & "WinTrust path set to: " & $g_sWinTrustPath)
			LogWrite(1, "WinTrust path changed to: " & $g_sWinTrustPath)
			_TidyConfigSpacing($sINIPath)

		Case $idMsg = $idBtnUpdateHosts
			ToggleLog(0)
			UpdateHostsFile()
			GUICtrlSetState($idBtnCleanHosts, $GUI_ENABLE)

		Case $idMsg = $idBtnCleanHosts
			RemoveHostsEntries()

		Case $idMsg = $idBtnEditHosts
			EditHosts()
			GUICtrlSetState($idBtnCleanHosts, $GUI_ENABLE)

		Case $idMsg = $idBtnRestoreHosts
			RestoreHosts()

		Case $idMsg = $idBtnAutoUpdateHosts
			_ShowHostsAutoUpdateDialog()

		Case $idMsg = $idBtnProxySetup
			Local $bOk = _SetupMitmproxy()
			If $bOk Then
				GUICtrlSetState($idBtnProxyTargeting, $GUI_ENABLE)
				GUICtrlSetState($idBtnProxyStartStop, $GUI_ENABLE)
				GUICtrlSetState($idBtnProxyOpenLog, $GUI_ENABLE)
				GUICtrlSetState($idBtnProxyRemove, $GUI_ENABLE)
				MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Setup complete", _
						"mitmproxy installed and certificate trusted." & @CRLF & @CRLF & _
						"Next steps:" & @CRLF & _
						"  - Targeting (optional) to pick Global or specific apps" & @CRLF & _
						"  - Start / Stop Proxy to run it and route Windows traffic through it")
			Else
				Local $sErrMsg = "Setup failed."
				Switch @error
					Case 1
						$sErrMsg = "GenP must be running as Administrator."
					Case 2
						$sErrMsg = "Could not deploy mitmdump.exe." & @CRLF & _
								"Verify resources\mitmproxy\mitmdump.exe is in the build tree."
					Case 3
						$sErrMsg = "Could not deploy the rewrite script." & @CRLF & _
								"Verify resources\mitmproxy\mitmproxy_genuine_fullguard.py is in the build tree."
					Case 4
						$sErrMsg = "mitmdump didn't generate a certificate in 8 seconds." & @CRLF & _
								"This usually means the standalone binary couldn't unpack to %TEMP%." & @CRLF & _
								"Try running mitmdump.exe manually once, then click Setup again."
					Case 5
						$sErrMsg = "certutil failed to install the cert (exit " & @extended & ")." & @CRLF & _
								"Check that you're running GenP as Administrator."
				EndSwitch
				MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Setup failed", $sErrMsg)
			EndIf
			_RefreshProxyStatus()

		Case $idMsg = $idBtnProxyTargeting
			_ShowProxyTargetingDialog()

		Case $idMsg = $idBtnProxyStartStop
			If _IsMitmproxyRunning() Or _IsWindowsProxyOn() Then
				_DisableWindowsProxy()
				_StopMitmproxy()
				MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Proxy stopped", _
					"mitmdump stopped / Windows system proxy disabled.")
			Else
				Local $bOk = _StartMitmproxy()
				If $bOk Then
					_EnableWindowsProxy()
					Local $sPMode = IniRead($sINIPath, "Options", "ProxyMode", "Global")
					MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Proxy started", _
						"mitmdump is listening on " & $g_sMITM_PROXY & " and the Windows proxy is enabled." & @CRLF & @CRLF & _
						"Mode: " & (StringLower($sPMode) = "target" ? "Targeted apps" : "Global (recommended)") & ".")
				Else
					Local $sErrMsg2 = "Start failed."
					Switch @error
						Case 1
							$sErrMsg2 = "mitmproxy is not installed. Click Setup first."
						Case 2, 3
							$sErrMsg2 = "mitmdump didn't start cleanly." & @CRLF & _
								"Likely cause: the standalone binary couldn't unpack to %TEMP%." & @CRLF & _
								"Check Task Manager for old mitmdump processes."
						Case 4
							$sErrMsg2 = "All proxy ports 8080-8089 are busy on this machine." & @CRLF & _
								"Close whatever's holding them (other proxies, dev tools) and retry."
					EndSwitch
					MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Start failed", $sErrMsg2)
				EndIf
			EndIf
			_RefreshProxyStatus()

		Case $idMsg = $idBtnProxyOpenLog
			_OpenMitmproxyLogWindow()

		Case $idMsg = $idBtnProxyRemove
			If MsgBox(BitOR($MB_YESNO, $MB_ICONWARNING), "Remove mitmproxy", _
					"This will:" & @CRLF & _
					"  - Stop mitmdump if running" & @CRLF & _
					"  - Disable Windows system proxy" & @CRLF & _
					"  - Uninstall the trusted certificate" & @CRLF & _
					"  - Delete " & $g_sMITM_DIR & @CRLF & @CRLF & _
					"Your %USERPROFILE%\.mitmproxy\ folder (cert source files)" & @CRLF & _
					"is preserved so a future Setup is faster. Continue?") = $IDYES Then
				If _RemoveMitmproxy() Then
					GUICtrlSetState($idBtnProxyTargeting, $GUI_DISABLE)
					GUICtrlSetState($idBtnProxyStartStop, $GUI_DISABLE)
					GUICtrlSetState($idBtnProxyOpenLog, $GUI_DISABLE)
					GUICtrlSetState($idBtnProxyRemove, $GUI_DISABLE)
					MsgBox(BitOR($MB_OK, $MB_ICONINFORMATION), "Removed", "mitmproxy uninstalled.")
				Else
					MsgBox(BitOR($MB_OK, $MB_ICONERROR), "Remove failed", _
						"Removal partially failed (@error=" & @error & "). Check the GenP log.")
				EndIf
			EndIf
			_RefreshProxyStatus()

		Case $idMsg = $idBtnCreateFW
			MsgBox(64, "Firewall Rules", "Adobe applications will be scanned and rules applied." & @CRLF & "Windows Firewall users will be prompted to select apps." & @CRLF & "Third-party users check the Log tab for paths to add.")
			ToggleLog(0)
			CreateFirewallRules()
			GUICtrlSetState($idBtnToggleFW, $GUI_ENABLE)
			GUICtrlSetState($idBtnRemoveFW, $GUI_ENABLE)

		Case $idMsg = $idBtnToggleFW
			ToggleLog(0)
			ShowToggleRulesGUI()

		Case $idMsg = $idBtnRemoveFW
			ToggleLog(0)
			RemoveFirewallRules()
			GUICtrlSetState($idBtnToggleFW, $GUI_DISABLE)
			GUICtrlSetState($idBtnRemoveFW, $GUI_DISABLE)

		Case $idMsg = $idBtnOpenWF
			OpenWF()

		Case $idMsg = $idBtnToggleRuntimeInstaller

		Case $idMsg = $idBtnToggleWinTrust
			ToggleLog(0)
			ManageWinTrust()

		Case $idMsg = $idBtnDevOverride
			ToggleLog(0)
			ManageDevOverride()

		Case $idMsg = $idBtnAGSInfo

		Case $idMsg = $idBtnFirewallInfo

		Case $idMsg = $idBtnHostsInfo

		Case $idMsg = $idBtnWintrustInfo

	EndSelect
WEnd






















































































































































































































































































































































; --- engine modules (split from GenP-v4.2.2.au3 / GenP-adobeApps.au3) ---
#include "includes\config-state.au3"
#include "includes\diagnostics.au3"
#include "includes\ui-classic.au3"
#include "includes\patch-engine.au3"
#include "includes\patch-profiles.au3"
#include "includes\system-cleanup.au3"
#include "includes\hosts-domains.au3"
#include "includes\ae-genuine-guard.au3"
#include "includes\popup-hosts.au3"
#include "includes\popup-proxy.au3"
#include "includes\popup-firewall.au3"
#include "includes\popup-wintrust.au3"
#include "includes\popup-ags.au3"
#include "includes\update-check.au3"
#include "includes\download-install.au3"
#include "includes\migration.au3"       
#include "includes\ui-cli.au3"          
