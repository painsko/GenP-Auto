; Portable regression harness for the patch-status model added for issue #4,
; extended for issue #5 (Modified markers, UXP no-pattern vs error) and issue
; #6 (specific UXP diagnostics and the real CC 6.11.1.1.9 HDPIM gate).
; It includes the real engine modules (no GUI/top-level engine startup) and
; checks block classification, status resolution, unverified markers, the
; config fingerprint, count aggregation and the no-pattern outcome marker.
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

#include "..\work\GenP-v4.2.2-UI\includes\config-state.au3"
#include "..\work\GenP-v4.2.2-UI\includes\diagnostics.au3"
#include "..\work\GenP-v4.2.2-UI\includes\ui-classic.au3"
#include "..\work\GenP-v4.2.2-UI\includes\patch-engine.au3"
#include "..\work\GenP-v4.2.2-UI\includes\patch-profiles.au3"
#include "..\work\GenP-v4.2.2-UI\includes\download-install.au3"
#include "..\work\GenP-v4.2.2-UI\includes\migration.au3"
#include "..\work\GenP-v4.2.2-UI\includes\ui-cli.au3"

Global $g_bUiHeadless = True
Global $g_sUiLogFile = ""
Global $g_sUiStatusFile = ""
Global $g_bUiLastFinishDone = False
Global $g_bUiLastFinishOk = False
Global $g_sUiPhase = ""
Global $g_sUiMessage = ""
Global $g_sUiDetail = ""
Global $g_sUiLogLast = ""
Global $g_sUiPatchSummary = ""
Global $g_bUiPatchOk = False
Global $g_sUiInstallDir = ""
Global $g_bFirstFileLogGap = True
Global $g_Version = "harness"
Global $ConfigVerVar = "harness"
Global $sINIPath = ""
Global $patchStatesINI = ""
Global $g_bCryptActive = False
Global $g_aStateQueue[0][5]
Global $g_mAppVersionQueue = ObjCreate("Scripting.Dictionary")
Global $g_mWinTrustQueue = ObjCreate("Scripting.Dictionary")
Global $g_mAppPrimaryExe = ObjCreate("Scripting.Dictionary")
Global $g_aAllFiles[0][6]
Global $g_mCheckedState = ObjCreate("Scripting.Dictionary")
Global $g_sPatchAttemptOutcome = ""
Global $g_sPatchConfigFingerprint = ""
Global $g_mPatchUnverified = 0
Global $g_bPatchUnverifiedLoaded = False
Global $g_bUxpHandledFile = False
Global $g_aHitPatternsThisFile[0]
Global $aNullArray[0]
Global $aInHexArray[0]
Global $aOutHexGlobalArray[0]
Global $Count = 0
Global $MyRegExpGlobalPatternSearchCount = 0
Global $MyDefPath = ""
Global $sSpecialFiles = "|"
Global $bEnableGood1 = 0
Global $bEnableMD5 = 1
Global $g_idDlTaskLog = 0
Global $g_sDlTaskLogText = ""
Global $g_sDlLastInstallError = ""
Global $g_sDlDirectManifestBase = ""
Global $g_sDlDirectProductUrl = ""

Local $sReport = ""
If $CmdLine[0] >= 1 Then $sReport = $CmdLine[1]
Local $iFail = 0
Local $sTestRoot = @ScriptDir & "\..\work\ci-automation\tmp\patch-status-test"
Local $sProdConfig = @ScriptDir & "\..\work\GenP-v4.2.2-UI\config.ini"

Func Check($sName, $bOk, $sDetail = "")
    Local $sLine = ($bOk ? "PASS" : "FAIL") & " | " & $sName
    If $sDetail <> "" Then $sLine &= " | " & StringReplace(StringReplace($sDetail, @CR, " "), @LF, " ")
    If $sReport <> "" Then FileWriteLine($sReport, $sLine)
    If Not $bOk Then $iFail += 1
EndFunc

; The status harness intentionally includes only the engine modules above.
; Record process-close requests instead of running TASKKILL in the test.
Global $g_aProcessCloseCalls[0]
Func _ProcessCloseEx($sName)
    _ArrayAdd($g_aProcessCloseCalls, $sName)
EndFunc

Func _GetSystemNativeProcessorArchitecture($sTargetFileInfo)
    Return True
EndFunc

If FileExists($sTestRoot) Then DirRemove($sTestRoot, 1)
DirCreate($sTestRoot)
If $sReport <> "" Then
    Local $hReport = FileOpen($sReport, 2)
    If $hReport <> -1 Then FileClose($hReport)
EndIf

$sINIPath = $sProdConfig
$patchStatesINI = $sTestRoot & "\patch_states.ini"

; ---------------------------------------------------------------------------
; 1. Block-kind classification
; ---------------------------------------------------------------------------
Local $aBlock[7][2] = [ _
	["No additional patch required for Photoshop 28.0.0.20.", "not-required"], _
	["After Effects support files belong to an unverified newer build; no changes made.", "support-skipped"], _
	["Photoshop support files belong to an unidentified build; no changes made.", "support-skipped"], _
	["After Effects: this build requires a separate compatibility check; only 27.0.0.78 has a verified profile.", "unsupported-build"], _
	["Creative Cloud: preserved backup does not match the verified original. Both files were preserved.", "attention"], _
	["Exact build: input does not match its original or complete output: foo. Both files were preserved.", "attention"], _
	["", "none"]]
For $i = 0 To UBound($aBlock) - 1
    Local $sKind = _PatchBlockKind($aBlock[$i][0])
    Check("block kind " & $i, $sKind = $aBlock[$i][1], $sKind)
Next

; ---------------------------------------------------------------------------
; 2. Status resolution with a synthetic Adobe tree
; ---------------------------------------------------------------------------
Local $sAdobe = $sTestRoot & "\Adobe\Adobe After Effects 2027\Support Files"
DirCreate($sAdobe)
Local $sFakeCore = $sAdobe & "\AfterFXLib.dll"
Local $sFakeHelper = $sAdobe & "\dynamic-torqnative.dll"
FileWrite($sFakeCore, "not a real executable")
FileWrite($sFakeHelper, "not a real support helper")
Local $sCoreStatus = _ResolvePatchStatus($sFakeCore)
Check("unidentified After Effects core is Unsupported", $sCoreStatus = "Unsupported", $sCoreStatus)
Local $sHelperStatus = _ResolvePatchStatus($sFakeHelper)
Check("unidentified After Effects support helper is Skipped", $sHelperStatus = "Skipped", $sHelperStatus)

; ---------------------------------------------------------------------------
; 3. Unverified markers
; ---------------------------------------------------------------------------
Local $sDummy = $sTestRoot & "\not-an-adobe-file.dat"
FileWrite($sDummy, "marker-test-no-patterns")
FileWrite($patchStatesINI, "")
$g_bPatchUnverifiedLoaded = False
$g_mPatchUnverified = ObjCreate("Scripting.Dictionary")
$g_sPatchConfigFingerprint = ""
Local $sMD5 = _PatchStatusMD5($sDummy)
_PatchMarkerSet($sDummy, $sMD5)
Check("marker save", _PatchMarkersSave())
Check("marker stored in ledger", IniRead($patchStatesINI, "Unverified", $sDummy, "") <> "")
$g_bPatchUnverifiedLoaded = False
$g_mPatchUnverified = ObjCreate("Scripting.Dictionary")
Local $sMarked = _ResolvePatchStatus($sDummy)
Check("marker resolves to Unverified after reload", $sMarked = "Unverified", $sMarked)
Local $sModified = $sTestRoot & "\modified-file.dat"
FileWrite($sModified, "live-modified")
FileWrite($sModified & ".bak", "original-backup")
$g_bPatchUnverifiedLoaded = False
$g_mPatchUnverified = ObjCreate("Scripting.Dictionary")
$g_sPatchConfigFingerprint = ""
Local $sModifiedBase = _ResolvePatchStatus($sModified)
Check("changed file with backup is Modified", $sModifiedBase = "Modified", $sModifiedBase)
_PatchMarkerSet($sModified, _PatchStatusMD5($sModified))
Local $sModifiedMarked = _ResolvePatchStatus($sModified)
Check("modified marker resolves to Unverified", $sModifiedMarked = "Unverified", $sModifiedMarked)
Check("modified marker saved", _PatchMarkersSave())
$g_bPatchUnverifiedLoaded = False
$g_mPatchUnverified = ObjCreate("Scripting.Dictionary")
Local $sModifiedReloaded = _ResolvePatchStatus($sModified)
Check("modified marker persists after reload", $sModifiedReloaded = "Unverified", $sModifiedReloaded)
$g_Version = "harness-next"
$g_sPatchConfigFingerprint = ""
Local $sModifiedVersionChanged = _ResolvePatchStatus($sModified)
Check("modified marker invalidated by engine version", $sModifiedVersionChanged = "Modified", $sModifiedVersionChanged)
$g_Version = "harness"
$g_sPatchConfigFingerprint = ""
_PatchMarkerClear($sModified)
Local $sModifiedCleared = _ResolvePatchStatus($sModified)
Check("cleared marker returns to Modified", $sModifiedCleared = "Modified", $sModifiedCleared)
FileWrite($sDummy, "-changed")
Local $sChanged = _ResolvePatchStatus($sDummy)
Check("changed file invalidates marker", $sChanged = "Unknown", $sChanged)

Local $sHelperMd5 = _PatchStatusMD5($sFakeHelper)
_PatchMarkerSet($sFakeHelper, $sHelperMd5)
Local $sBlockWins = _ResolvePatchStatus($sFakeHelper)
Check("startup block wins over marker", $sBlockWins = "Skipped", $sBlockWins)

; ---------------------------------------------------------------------------
; 4. Config fingerprint and status helpers
; ---------------------------------------------------------------------------
Local $sTestCfg = $sTestRoot & "\fingerprint.ini"
FileDelete($sTestCfg)
FileWrite($sTestCfg, "[Info]" & @CRLF & "ConfigVer=1" & @CRLF & "[Options]" & @CRLF & "Foo=1" & @CRLF)
$sINIPath = $sTestCfg
$g_sPatchConfigFingerprint = ""
Local $sFP1 = _PatchConfigFingerprint()
FileDelete($sTestCfg)
FileWrite($sTestCfg, "[Info]" & @CRLF & "ConfigVer=2" & @CRLF & "[Options]" & @CRLF & "Foo=1" & @CRLF)
$g_sPatchConfigFingerprint = ""
Local $sFP2 = _PatchConfigFingerprint()
Check("fingerprint ignores the Info section", $sFP1 = $sFP2 And $sFP1 <> "")
$g_Version = "harness-next"
$g_sPatchConfigFingerprint = ""
Local $sFPVer = _PatchConfigFingerprint()
$g_Version = "harness"
Check("fingerprint follows the engine version", $sFP1 <> $sFPVer)
FileDelete($sTestCfg)
FileWrite($sTestCfg, "[Info]" & @CRLF & "ConfigVer=2" & @CRLF & "[Options]" & @CRLF & "Foo=2" & @CRLF)
$g_sPatchConfigFingerprint = ""
Local $sFP3 = _PatchConfigFingerprint()
Check("fingerprint follows patching config", $sFP1 <> $sFP3)

Local $aFiles[6][3] = [ _
	["p1", "App", "Patched"], ["p2", "App", "Unpatched"], ["p3", "App", "Unknown"], _
	["p4", "App", "Skipped"], ["p5", "App", "Unverified"], ["p6", "App", "Unsupported"]]
Local $aCounts = _UiCountFiles($aFiles)
Check("count total", $aCounts[0] = 6, String($aCounts[0]))
Check("count patched", $aCounts[1] = 1, String($aCounts[1]))
Check("count needed", $aCounts[2] = 1, String($aCounts[2]))
Check("count unknown", $aCounts[3] = 1, String($aCounts[3]))
Check("count skipped", $aCounts[5] = 1, String($aCounts[5]))
Check("count unverified", $aCounts[4] = 1, String($aCounts[4]))
Check("count unsupported", $aCounts[7] = 1, String($aCounts[7]))
Check("Unpatched needs attempt", _PatchStatusNeedsAttempt("Unpatched"))
Check("Modified needs attempt", _PatchStatusNeedsAttempt("Modified"))
Check("Unverified does not need attempt", Not _PatchStatusNeedsAttempt("Unverified"))
Check("Skipped is settled", _PatchStatusIsSettled("Skipped"))
Check("Unverified is settled", _PatchStatusIsSettled("Unverified"))
Check("Unsupported is settled", _PatchStatusIsSettled("Unsupported"))

; ---------------------------------------------------------------------------
; 5. No-pattern outcome classification
; ---------------------------------------------------------------------------
$sINIPath = $sProdConfig
$g_sPatchConfigFingerprint = ""
$g_bUxpHandledFile = False
$sSpecialFiles = "|"
$MyDefPath = $sTestRoot & "\Adobe"
Local $sNoPattern = $sTestRoot & "\no-pattern.dat"
FileWrite($sNoPattern, "no configured pattern should match this content")
$g_sPatchAttemptOutcome = ""
MyGlobalPatternSearch($sNoPattern)
MyGlobalPatternPatch($sNoPattern, $aOutHexGlobalArray)
Check("no-pattern outcome", $g_sPatchAttemptOutcome = "no-pattern", $g_sPatchAttemptOutcome)

; UXP files with no matching verified input/correction are no-pattern, not errors.
Local $sUxpShared = $sTestRoot & "\Common Files\Adobe\UXP\extensions\com.adobe.ccx.start-10.16.4\js\6.js"
DirCreate(StringRegExpReplace($sUxpShared, "\\[^\\]+$", ""))
FileWrite($sUxpShared, "unverified UXP content")
Local $sUxpBefore = _PatchStatusMD5($sUxpShared)
$g_sPatchAttemptOutcome = ""
$g_bUxpHandledFile = False
MyGlobalPatternSearch($sUxpShared)
MyGlobalPatternPatch($sUxpShared, $aOutHexGlobalArray)
Check("unmatched verified UXP input is no-pattern", $g_sPatchAttemptOutcome = "no-pattern", $g_sPatchAttemptOutcome)
Check("unmatched verified UXP file unchanged", _PatchStatusMD5($sUxpShared) = $sUxpBefore)

Local $sMissingUxp = $sTestRoot & "\missing-uxp.js"
Local $sUxpLog = $sTestRoot & "\uxp-diagnostics.log"
$g_sUiLogFile = $sUxpLog
FileDelete($sUxpLog)
$g_sPatchAttemptOutcome = ""
$g_bUxpHandledFile = False
MyGlobalPatternSearch($sMissingUxp)
MyGlobalPatternPatch($sMissingUxp, $aOutHexGlobalArray)
Check("missing UXP file stays an error", $g_sPatchAttemptOutcome = "error", $g_sPatchAttemptOutcome)
Local $sUxpDiag = FileRead($sUxpLog)
Check("missing UXP logs the specific failure reason", StringInStr($sUxpDiag, "UXP correction rejected - input file could not be opened") > 0)
Check("missing UXP logs why generic patterns were skipped", StringInStr($sUxpDiag, "UXP patch did not complete; generic patterns were not applied") > 0)
Check("ambiguous UXP rejected-or-failed summary removed", StringInStr($sUxpDiag, "UXP correction rejected or failed") = 0)
Local $iMissingUxp = _PatchAdobeUXPComponent($sMissingUxp)
Check("missing UXP file returns error code", $iMissingUxp = -1, String($iMissingUxp))

Local $sPlainJs = $sTestRoot & "\plain.js"
FileWrite($sPlainJs, "function nothing() {}")
Local $iPlainJs = _PatchAdobeUXPComponent($sPlainJs)
Check("generic UXP js with no change returns 0", $iPlainJs = 0, String($iPlainJs))

Local $sPs143 = $sTestRoot & "\Adobe Photoshop 2027\Required\UXP\com.adobe.nfp.gallery\js\143.js"
DirCreate(StringRegExpReplace($sPs143, "\\[^\\]+$", ""))
FileWrite($sPs143, "unsupported UXP content")
Local $sPs143Before = _PatchStatusMD5($sPs143)
Local $iPs143 = _PatchAdobeUXPComponent($sPs143)
Check("unsupported 143.js is no applicable UXP", $iPs143 = -2, String($iPs143))
Check("unsupported 143.js file unchanged", _PatchStatusMD5($sPs143) = $sPs143Before)

Local $sMissingPs143 = $sTestRoot & "\Adobe Photoshop 2027 (missing)\Required\UXP\com.adobe.nfp.gallery\js\143.js"
Local $iMissingPs143 = _PatchAdobeUXPComponent($sMissingPs143)
Check("missing 143.js stays an error", $iMissingPs143 = -1, String($iMissingPs143))

; Real CC 6.11.1.1.9 fixture: HDPIM.dll 6.11.1.6 must be allowed to run its
; OS-override patterns; otherwise the generic patterns produce incomplete data
; and the verified-output rollback leaves the file pending. The fixture is
; local-only (ignored download), so this integration check is conditional.
Local $sCc6111Hdpim = @ScriptDir & "\..\work\cc6111-live\esd6111-binaries\packages_ADC_HDBox_HDBox__HDPIM.dll"
If FileExists($sCc6111Hdpim) Then
    Local $sHdTest = $sTestRoot & "\Program Files (x86)\Common Files\Adobe\Adobe Desktop Common\HDBox\HDPIM.dll"
    DirCreate(StringRegExpReplace($sHdTest, "\\[^\\]+$", ""))
    FileCopy($sCc6111Hdpim, $sHdTest)
    Local $aHdProfile = _CreativeCloudNativeProfile($sHdTest)
    Check("CC 6.11.1.6 profile selected for HDPIM", $aHdProfile[2] = "HDpim 6.11.1.6 (CC 6.11.1.1.9)", $aHdProfile[2])
    Check("CC 6.11.1.6 HDPIM OS override is allowed", _CCOSNativeBuildSupported($sHdTest))
    $sSpecialFiles = "|hdpim.dll|"
    $g_sPatchAttemptOutcome = ""
    $g_bUxpHandledFile = False
    MyGlobalPatternSearch($sHdTest)
    MyGlobalPatternPatch($sHdTest, $aOutHexGlobalArray)
    Check("CC 6.11.1.6 HDPIM patch succeeds", $g_sPatchAttemptOutcome = "patched", $g_sPatchAttemptOutcome)
    Check("CC 6.11.1.6 HDPIM patched hash matches profile", _VerifiedPatchFileHash($sHdTest) = "1B65AB2C7E8F98C8A08559F0FC546BADE84E454C79179F83047654C435994F00", _VerifiedPatchFileHash($sHdTest))
    Check("CC 6.11.1.6 HDPIM backup is the verified original", _VerifiedPatchFileHash($sHdTest & ".bak") = "FE782426C5D675513933E249A63CE9103F864A0A7FF424005BF7522A2BE9544C", _VerifiedPatchFileHash($sHdTest & ".bak"))
    $sSpecialFiles = "|"
EndIf

; Creative Cloud also loads ContainerBL.dll. The UI patch path patches
; AppsPanelBL and HDPIM after stopping the two Creative Cloud processes, but
; ContainerBL is visited before them and was still locked by the running
; client ("could not open target for writing"). Check the same stop applies
; to ContainerBL. The fixture is local-only (ignored download).
Local $sCc6111Container = @ScriptDir & "\..\work\cc6111-live\esd6111-binaries\packages_ADC_ADS_ADS__ContainerBL.dll"
If FileExists($sCc6111Container) Then
    Local $sCbTest = $sTestRoot & "\Program Files (x86)\Common Files\Adobe\Adobe Desktop Common\ADS\ContainerBL.dll"
    DirCreate(StringRegExpReplace($sCbTest, "\\[^\\]+$", ""))
    FileCopy($sCc6111Container, $sCbTest)
    ReDim $g_aProcessCloseCalls[0]
    $sSpecialFiles = "|containerbl.dll|"
    $g_sPatchAttemptOutcome = ""
    $g_bUxpHandledFile = False
    MyGlobalPatternSearch($sCbTest)
    Local $sClosedForContainer = _ArrayToString($g_aProcessCloseCalls, "|")
    Check("ContainerBL stops Creative Cloud before patching", StringInStr($sClosedForContainer, "Creative Cloud.exe") > 0, $sClosedForContainer)
    Check("ContainerBL stops Adobe Desktop Service before patching", StringInStr($sClosedForContainer, "Adobe Desktop Service.exe") > 0, $sClosedForContainer)
    MyGlobalPatternPatch($sCbTest, $aOutHexGlobalArray)
    Check("CC 6.11.1.6 ContainerBL patch succeeds", $g_sPatchAttemptOutcome = "patched", $g_sPatchAttemptOutcome)
    Check("CC 6.11.1.6 ContainerBL patched hash matches profile", _VerifiedPatchFileHash($sCbTest) = "82F69E58BDF0F5E72BC83096072016CCFF3D3C7EE22B7CA437B6C1D409477289", _VerifiedPatchFileHash($sCbTest))
    $sSpecialFiles = "|"
EndIf

; A verified exact-build profile whose expected output does not match the
; computed UXP output is a profile/output failure (-1), not "no applicable".
Local $sExactVersion = FileGetVersion(@SystemDir & "\version.dll")
If StringRegExp($sExactVersion, "^\d+\.\d+\.\d+\.\d+$") And $sExactVersion <> "0.0.0.0" Then
    Local $sA64 = "", $sB64 = ""
    For $i = 1 To 64
        $sA64 &= "A"
        $sB64 &= "B"
    Next
    Local $sExactCfg = $sTestRoot & "\exact-uxp.ini"
    FileWrite($sExactCfg, "[Info]" & @CRLF & "ConfigVer=test" & @CRLF & _
        "[ExactBuilds]" & @CRLF & "uxp-exact-test.js|" & $sExactVersion & "=" & $sA64 & "|" & $sB64 & @CRLF & _
        "[CustomPatterns]" & @CRLF & "uxp-exact-test.js|" & $sExactVersion & "=@uxp" & @CRLF)
    Local $sAeDir = $sTestRoot & "\ExactUxp\Adobe\Adobe After Effects 2027\Support Files"
    DirCreate($sAeDir)
    FileCopy(@SystemDir & "\version.dll", $sAeDir & "\AfterFXLib.dll")
    Check("exact-build fixture library copied", FileExists($sAeDir & "\AfterFXLib.dll"))
    Local $sExactJs = $sAeDir & "\uxp-exact-test.js"
    FileWrite($sExactJs, 'var x = "e.AppLicenseMode=(null==t?void 0:t.AppLicenseMode)||""";' & @CRLF)
    Local $sExactToken = _ExactBuildVersionToken($sExactJs)
    Check("exact-build fixture version token", $sExactToken = $sExactVersion, $sExactToken)
    $sINIPath = $sExactCfg
    $g_sUiLogFile = $sTestRoot & "\exact-uxp-diagnostics.log"
    FileDelete($g_sUiLogFile)
    Local $iExactUxp = _PatchAdobeUXPComponent($sExactJs)
    Check("exact-build UXP output mismatch stays error", $iExactUxp = -1, String($iExactUxp))
    Check("exact-build UXP output mismatch leaves no backup", Not FileExists($sExactJs & ".bak"))
    Local $sExactDiag = FileRead($g_sUiLogFile)
    Check("exact-build UXP mismatch logs its specific reason", StringInStr($sExactDiag, "UXP exact-build output differs from the verified profile; file preserved:") > 0)
    $sINIPath = $sProdConfig
Else
    Check("exact-build UXP fixture needs version.dll", False, $sExactVersion)
EndIf

; Issue #11: UXP text must use its own UTF-8 encoding instead of the system
; ANSI code page, with a lossless ANSI fallback for non-UTF-8 legacy input.
Local $sUxpSample = 'var label = "Gruesse ' & ChrW(0x00E4) & ChrW(0x20AC) & '"; e.AppLicenseMode=(null==t?void 0:t.AppLicenseMode)||"";'
Local $bUxpSample = StringToBinary($sUxpSample, $SB_UTF8)
Local $iUxpEncoding = 0
Local $sUxpDecoded = _UxpDecodeBytes($bUxpSample, $iUxpEncoding)
Check("UXP decode selects UTF-8 for valid multibyte text", $iUxpEncoding = $SB_UTF8, String($iUxpEncoding))
Check("UXP UTF-8 decode round-trips original bytes", StringToBinary($sUxpDecoded, $iUxpEncoding) = $bUxpSample)
Local $sUxpLegacy = 'var mode = "e.AppLicenseMode=(null==t?void 0:t.AppLicenseMode)||"""; ' & ChrW(0x00E4)
Local $bUxpLegacy = StringToBinary($sUxpLegacy, $SB_ANSI)
Local $sUxpLegacyDecoded = _UxpDecodeBytes($bUxpLegacy, $iUxpEncoding)
Check("UXP decode falls back to ANSI for non-UTF-8 input", $iUxpEncoding = $SB_ANSI, String($iUxpEncoding))
Check("UXP ANSI fallback round-trips original bytes", StringToBinary($sUxpLegacyDecoded, $iUxpEncoding) = $bUxpLegacy)
Local $sUxpRoundTrip = $sTestRoot & "\UxpUtf8\Adobe\Adobe After Effects 2027\Support Files\UXP\plugins\com.adobe.ccx.start\js\5.js"
DirCreate(StringRegExpReplace($sUxpRoundTrip, "\\[^\\]+$", ""))
FileWrite($sUxpRoundTrip, $sUxpSample)
$g_sUiLogFile = $sTestRoot & "\uxp-utf8.log"
Local $iUxpUtf8Patch = _PatchAdobeUXPComponent($sUxpRoundTrip)
Local $hUxpOut = FileOpen($sUxpRoundTrip, $FO_READ + $FO_BINARY)
Local $bUxpOut = FileRead($hUxpOut)
FileClose($hUxpOut)
Check("UXP UTF-8 patch applies", $iUxpUtf8Patch = 1, String($iUxpUtf8Patch))
Check("UXP UTF-8 patch keeps non-ASCII bytes", StringInStr(BinaryToString($bUxpOut, $SB_UTF8), 'var label = "Gruesse ' & ChrW(0x00E4) & ChrW(0x20AC) & '"; e.AppLicenseMode="PAID";') > 0)

; Real AE 27.0.1.10 fixtures when the ignored local copies and the installed
; AfterFXLib.dll are available. They exercise the exact-build output hashes
; that failed on a non-UTF-8 (CP936) Windows installation.
Local $sUxpFixtureDir = @ScriptDir & "\..\work\profile-research\copies\UXP"
Local $sAeAfterFxLib = "C:\Program Files\Adobe\Adobe After Effects 2027\Support Files\AfterFXLib.dll"
If FileExists($sUxpFixtureDir & "\5.js") And FileExists($sUxpFixtureDir & "\desktop.js") And FileExists($sAeAfterFxLib) Then
    Local $sUxpRealRoot = $sTestRoot & "\Adobe\Adobe After Effects 2027\Support Files"
    Local $sUxpRealDir = $sUxpRealRoot & "\UXP\plugins\com.adobe.ccx.start\js"
    DirCreate($sUxpRealDir)
    FileCopy($sAeAfterFxLib, $sUxpRealRoot & "\AfterFXLib.dll")
    Local $aUxpReal[2][2] = [["5.js", "B02E0EF5E27FB5CC53F1F5093F4B78DECD213429CDCE1540ED5EDB2ABFE6D7FB"], ["desktop.js", "3026F93152DBAD571300E3CE36EAAD440B65919F55178ABA88EECEAF506EEA99"]]
    For $iReal = 0 To 1
        Local $sRealPath = $sUxpRealDir & "\" & $aUxpReal[$iReal][0]
        FileCopy($sUxpFixtureDir & "\" & $aUxpReal[$iReal][0], $sRealPath)
        Local $iRealResult = _PatchAdobeUXPComponent($sRealPath)
        Check("AE exact UXP fixture patches: " & $aUxpReal[$iReal][0], $iRealResult = 1, String($iRealResult))
        Check("AE exact UXP hash matches verified profile: " & $aUxpReal[$iReal][0], _VerifiedPatchFileHash($sRealPath) = $aUxpReal[$iReal][1], _VerifiedPatchFileHash($sRealPath))
    Next
EndIf

; Post-update stale exact-build backup: when Adobe replaces the live file with
; the verified original for the new build but leaves the previous build's .bak,
; the verified original must be patchable and the stale backup replaced.
Local $sStaleVersion = FileGetVersion(@SystemDir & "\version.dll")
If StringRegExp($sStaleVersion, "^\d+\.\d+\.\d+\.\d+$") And $sStaleVersion <> "0.0.0.0" Then
    Local $sStaleDir = $sTestRoot & "\StaleExact\Adobe\Acrobat DC\Acrobat"
    DirCreate($sStaleDir)
    Local $sStaleFile = $sStaleDir & "\acrobat.dll"
    FileCopy(@SystemDir & "\version.dll", $sStaleFile)
    Local $hStale = FileOpen($sStaleFile, $FO_READ + $FO_BINARY)
    Local $bStaleOriginal = FileRead($hStale)
    FileClose($hStale)
    Local $sStaleFind = StringUpper(Hex(BinaryMid($bStaleOriginal, 0x201, 16)))
    Local $sStaleReplace = "00000000000000000000000000000000"
    Local $aStalePairs[2] = [$sStaleFind, $sStaleReplace]
    Local $bStalePatched = _BuildByteAlignedPatch($bStaleOriginal, $aStalePairs)
    _Crypt_Startup()
    Local $sStaleOrigHash = StringUpper(StringTrimLeft(String(_Crypt_HashData($bStaleOriginal, $CALG_SHA_256)), 2))
    Local $sStalePatchedHash = StringUpper(StringTrimLeft(String(_Crypt_HashData($bStalePatched, $CALG_SHA_256)), 2))
    _Crypt_Shutdown()
    Local $hStaleBak = FileOpen($sStaleFile & ".bak", $FO_OVERWRITE + $FO_BINARY)
    FileWrite($hStaleBak, $bStaleOriginal & Binary("0xFF"))
    FileClose($hStaleBak)
    Local $sStaleCfg = $sTestRoot & "\stale-exact.ini"
    FileWrite($sStaleCfg, "[Info]" & @CRLF & "ConfigVer=test" & @CRLF & _
        "[ExactBuilds]" & @CRLF & "acrobat.dll|" & $sStaleVersion & "=" & $sStaleOrigHash & "|" & $sStalePatchedHash & @CRLF & _
        "[CustomPatterns]" & @CRLF & "acrobat.dll|" & $sStaleVersion & "=StaleExactPattern" & @CRLF & _
        "[Patches]" & @CRLF & 'StaleExactPattern="' & $sStaleFind & '"|"' & $sStaleReplace & '"' & @CRLF)
    Local $sStaleSavedIni = $sINIPath
    Local $sStaleSavedLog = $g_sUiLogFile
    $sINIPath = $sStaleCfg
    $g_sUiLogFile = $sTestRoot & "\stale-exact.log"
    FileDelete($g_sUiLogFile)
    $g_sPatchConfigFingerprint = ""
    $g_bUxpHandledFile = False
    $sSpecialFiles = "|"
    Local $aStaleProfile = _UpdatedBuildProfile($sStaleFile)
    Check("stale exact fixture profile recognized", $aStaleProfile[0] = "acrobat.dll|" & $sStaleVersion, $aStaleProfile[0])
    Check("stale exact backup no longer blocks a verified original", _UpdatedBuildBlockReason($sStaleFile) = "", _UpdatedBuildBlockReason($sStaleFile))
    Check("stale exact backup keeps file Unpatched", _UpdatedBuildStatus($sStaleFile) = "Unpatched", _UpdatedBuildStatus($sStaleFile))
    $g_sPatchAttemptOutcome = ""
    MyGlobalPatternSearch($sStaleFile)
    MyGlobalPatternPatch($sStaleFile, $aOutHexGlobalArray)
    Check("stale exact backup patch succeeds", $g_sPatchAttemptOutcome = "patched", $g_sPatchAttemptOutcome)
    Check("stale exact patched hash matches profile", _VerifiedPatchFileHash($sStaleFile) = $sStalePatchedHash, _VerifiedPatchFileHash($sStaleFile))
    Check("stale exact backup now holds verified original", _VerifiedPatchFileHash($sStaleFile & ".bak") = $sStaleOrigHash, _VerifiedPatchFileHash($sStaleFile & ".bak"))
    Check("stale exact backup replacement is logged", StringInStr(FileRead($g_sUiLogFile), "Exact build: replaced stale backup") > 0)
    FileWrite($sStaleFile & ".bak", $bStaleOriginal & Binary("0x00"))
    Local $sPatchedBlock = _UpdatedBuildBlockReason($sStaleFile)
    Check("patched exact output with invalid backup stays blocked", StringInStr($sPatchedBlock, "preserved backup belongs to a different build") > 0, $sPatchedBlock)
    Check("stale backup recovery rejects a patched live file", Not _UpdatedBuildRefreshStaleBackup($sStaleFile, $aStaleProfile))
    $sINIPath = $sStaleSavedIni
    $g_sUiLogFile = $sStaleSavedLog
    $g_sPatchConfigFingerprint = ""
Else
    Check("stale exact-build fixture needs version.dll", False, $sStaleVersion)
EndIf

; Issue #11: custom Adobe parent folders such as E:\Work\Adobe After Effects 2027
; have no "\Adobe\" path segment, but still belong to their real app group.
Check("app group keeps standard Adobe After Effects path", _
        _GetAppGroupName("C:\Program Files\Adobe\Adobe After Effects 2027\Support Files\AfterFXLib.dll") = "After Effects 2027", _
        _GetAppGroupName("C:\Program Files\Adobe\Adobe After Effects 2027\Support Files\AfterFXLib.dll"))
Check("app group accepts custom parent for After Effects", _
        _GetAppGroupName("E:\Work\Adobe After Effects 2027\Support Files\AfterFXLib.dll") = "After Effects 2027", _
        _GetAppGroupName("E:\Work\Adobe After Effects 2027\Support Files\AfterFXLib.dll"))
Check("app group accepts custom parent for Premiere Pro", _
        _GetAppGroupName("E:\Work\Adobe Premiere Pro 2027\Adobe Premiere Pro.exe") = "Premiere Pro 2027", _
        _GetAppGroupName("E:\Work\Adobe Premiere Pro 2027\Adobe Premiere Pro.exe"))
Check("app group accepts custom parent for Media Encoder", _
        _GetAppGroupName("E:\Work\Adobe Media Encoder 2027\Adobe Media Encoder.exe") = "Media Encoder 2027", _
        _GetAppGroupName("E:\Work\Adobe Media Encoder 2027\Adobe Media Encoder.exe"))
Check("app group accepts custom parent for nested UXP files", _
        _GetAppGroupName("E:\Work\Adobe After Effects 2027\Support Files\UXP\plugins\com.adobe.ccx.start\js\5.js") = "After Effects 2027", _
        _GetAppGroupName("E:\Work\Adobe After Effects 2027\Support Files\UXP\plugins\com.adobe.ccx.start\js\5.js"))
Check("app group does not use the executable name as app folder", _
        _GetAppGroupName("E:\Work\Adobe Premiere Pro.exe") = "Other", _
        _GetAppGroupName("E:\Work\Adobe Premiere Pro.exe"))
Check("app group still maps unknown paths to Other", _
        _GetAppGroupName("E:\Work\SomeTool\bin\helper.exe") = "Other", _
        _GetAppGroupName("E:\Work\SomeTool\bin\helper.exe"))
Local $sCustomGroupRoot = $sTestRoot & "\CustomGroup"
DirCreate($sCustomGroupRoot & "\Adobe After Effects 2027")
DirCreate($sCustomGroupRoot & "\Adobe After Effects (Beta)")
Local $sCustomBetaFile = $sCustomGroupRoot & "\Adobe After Effects (Beta)\AfterFXLib.dll"
FileWrite($sCustomBetaFile, "stub")
Check("app group resolves a custom-parent beta year from its siblings", _
        _GetAppGroupName($sCustomBetaFile) = "After Effects 2027 (Beta)", _
        _GetAppGroupName($sCustomBetaFile))

; Issue #11: install location for Adobe's Set-up.exe, including installed-root
; detection and migration from the chosen custom parent.
Local $sInstallErr = ""
Check("install dir normalizes quotes, slashes and trailing separator", _
        _DlNormalizeInstallDir('"D:/Adobe/Apps/"', $sInstallErr) = "D:\Adobe\Apps" And $sInstallErr = "", $sInstallErr)
Check("install dir keeps a drive root", _DlNormalizeInstallDir("C:\", $sInstallErr) = "C:\", $sInstallErr)
Check("install dir rejects relative paths", _
        _DlNormalizeInstallDir("Adobe\Apps", $sInstallErr) = "" And $sInstallErr <> "", $sInstallErr)
Check("install dir rejects traversal", _
        _DlNormalizeInstallDir("C:\Adobe\..\Windows", $sInstallErr) = "" And $sInstallErr <> "", $sInstallErr)
Check("install dir rejects invalid path characters", _
        _DlNormalizeInstallDir("C:\Adobe<bad>", $sInstallErr) = "" And $sInstallErr <> "", $sInstallErr)
Check("configured install dir comes from config", _DlConfiguredInstallDir() = "C:\Program Files\Adobe", _DlConfiguredInstallDir())
$g_sUiInstallDir = "e:/custom/adobe/"
$sInstallErr = ""
Check("explicit install dir overrides config", _DlResolveInstallDir($sInstallErr) = "e:\custom\adobe" And $sInstallErr = "", $sInstallErr)
$g_sUiInstallDir = ""
Local $sUtf8Ini = $sTestRoot & "\utf8-install-dir.ini"
Local $hUtf8Ini = FileOpen($sUtf8Ini, 2 + 256)
FileWrite($hUtf8Ini, "[Options]" & @CRLF & "InstallDir=D:\" & ChrW(0x8F6F) & ChrW(0x4EF6) & "\Adobe" & @CRLF)
FileClose($hUtf8Ini)
Local $sSavedIni = $sINIPath
$sINIPath = $sUtf8Ini
Check("configured install dir reads a UTF-8 path", _
        _DlConfiguredInstallDir() = "D:\" & ChrW(0x8F6F) & ChrW(0x4EF6) & "\Adobe", _DlConfiguredInstallDir())
$sINIPath = $sSavedIni

Local $sDriverWs = $sTestRoot & "\driver-ws"
DirCreate($sDriverWs & "\products")
Local $sDriverPath = $sDriverWs & "\products\driver.xml"
FileWrite($sDriverPath, '<DriverInfo><ProductInfo><SAPCode>AEFT</SAPCode><CodexVersion>27.0.1</CodexVersion></ProductInfo><RequestInfo><InstallDir>C:\Program Files\Adobe</InstallDir><InstallLanguage>en_US</InstallLanguage></RequestInfo></DriverInfo>')
Check("driver install dir update succeeds", _DlSetDriverInstallDir($sDriverWs, "E:\Apps & Tools\Adobe", $sInstallErr), $sInstallErr)
Local $sDriverText = FileRead($sDriverPath)
Check("driver install dir is replaced and XML-escaped", StringInStr($sDriverText, '<InstallDir>E:\Apps &amp; Tools\Adobe</InstallDir>') > 0)
Check("driver install dir update keeps other values", _
        StringInStr($sDriverText, '<SAPCode>AEFT</SAPCode>') > 0 And StringInStr($sDriverText, '<InstallLanguage>en_US</InstallLanguage>') > 0)
Local $oDriverXml = ObjCreate("MSXML2.DOMDocument.6.0")
If Not IsObj($oDriverXml) Then $oDriverXml = ObjCreate("MSXML2.DOMDocument")
Local $bDriverXmlOk = False
If IsObj($oDriverXml) Then
    $oDriverXml.async = False
    $bDriverXmlOk = $oDriverXml.load($sDriverPath)
EndIf
Check("driver install dir update keeps valid XML", $bDriverXmlOk)
FileWrite($sDriverPath, '<DriverInfo><RequestInfo><InstallLanguage>en_US</InstallLanguage></RequestInfo></DriverInfo>')
Check("driver install dir is inserted when missing", _DlSetDriverInstallDir($sDriverWs, "D:\Adobe", $sInstallErr), $sInstallErr)
Check("inserted driver install dir is in RequestInfo", _
        StringInStr(FileRead($sDriverPath), '<RequestInfo><InstallDir>D:\Adobe</InstallDir><InstallLanguage>en_US</InstallLanguage></RequestInfo>') > 0)

Local $sCustomBase = $sTestRoot & "\CustomAdobeRoot"
DirCreate($sCustomBase & "\Existing")
Local $mBeforeCustom = _DlSnapshotAdobeDirs($sCustomBase)
Check("Adobe dir snapshot includes the custom base", $mBeforeCustom.Exists(StringLower($sCustomBase & "\Existing")))
Local $sCustomApp = $sCustomBase & "\Adobe After Effects 2027"
DirCreate($sCustomApp)
FileWrite($sCustomApp & "\AfterFX.exe", "stub")
Local $sCustomFound = _DlFindInstalledRoot("AEFT", $mBeforeCustom, $sCustomBase)
Check("installed root detection searches the custom base", $sCustomFound = $sCustomApp, $sCustomFound)

Local $sCustomMig = $sCustomBase & "\Adobe After Effects 9999"
DirCreate($sCustomMig & "\Support Files")
FileCopy(@SystemDir & "\version.dll", $sCustomMig & "\Support Files\AfterFX.exe")
Local $aCollected = _MigrateCollectInstalls("AEFT", $sCustomBase)
Local $bCustomMigrationFound = False
For $iMig = 0 To UBound($aCollected) - 1
    If StringLower($aCollected[$iMig][0]) = StringLower($sCustomMig) Then $bCustomMigrationFound = True
Next
Check("migration collects installs from the custom base", $bCustomMigrationFound)

; Issue #22: keep detailed install task logs and the specific preparation error.
Local $sInstallLogBase = $sTestRoot & "\install-status.json"
$g_bUiHeadless = True
$g_sDlTaskLogText = ""
_UiStartLog($sInstallLogBase, "install")
_DlTaskAppendLog("Could not fetch Application.json: fixture detail" & @CRLF)
Local $sInstallDetailLog = $sInstallLogBase & ".detail.log"
Check("headless install detail log is persisted", FileExists($sInstallDetailLog))
Check("headless install detail log keeps task detail", _
		FileExists($sInstallDetailLog) And StringInStr(FileRead($sInstallDetailLog), "Could not fetch Application.json: fixture detail") > 0)
_UiStartLog($sInstallLogBase, "install")
Check("starting a new install log clears stale detail", Not FileExists($sInstallDetailLog))

Local $sMissingDriverWs = $sTestRoot & "\install-data-missing-driver"
DirCreate($sMissingDriverWs & "\products")
Local $bMissingDriverCancelled = False
Local $bMissingDriverOk = _DlEnsureApplicationData($sMissingDriverWs, $bMissingDriverCancelled)
Check("missing driver.xml fails application-data preparation", Not $bMissingDriverOk)
Check("missing driver.xml has a specific preparation error", StringInStr($g_sDlLastInstallError, "driver.xml") > 0, $g_sDlLastInstallError)
Local $sMissingFieldsWs = $sTestRoot & "\install-data-missing-fields"
DirCreate($sMissingFieldsWs & "\products")
FileWrite($sMissingFieldsWs & "\products\driver.xml", "<DriverInfo><ProductInfo></ProductInfo></DriverInfo>")
Local $bMissingFieldsCancelled = False
Local $bMissingFieldsOk = _DlEnsureApplicationData($sMissingFieldsWs, $bMissingFieldsCancelled)
Check("driver.xml without product and version fails preparation", Not $bMissingFieldsOk)
Check("missing driver.xml fields have a specific error", StringInStr($g_sDlLastInstallError, "product code or version") > 0, $g_sDlLastInstallError)
$g_sDlLastInstallError = "Fixture-specific preparation failure."
Check("install failure text uses the specific error", _DlInstallPrepErrorText() = "Fixture-specific preparation failure.", _DlInstallPrepErrorText())
$g_sDlLastInstallError = ""
Check("install failure text has a fallback", StringInStr(_DlInstallPrepErrorText(), "The Adobe application data or installer set could not be prepared.") > 0, _DlInstallPrepErrorText())
$g_sUiLogFile = ""

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
DirRemove($sTestRoot, 1)
Exit($iFail)
