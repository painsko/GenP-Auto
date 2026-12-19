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

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
DirRemove($sTestRoot, 1)
Exit($iFail)
