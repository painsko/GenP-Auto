; Regression harness for Adobe package completion (issue #13).
; Run with the AutoIt interpreter, as analysis/test_package_completion.py does.
; It includes the real download-install module and runs the generated
; complete_packages.ps1 against a local HTTP fixture of the Adobe CDN.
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
Global $g_iDlStallSeconds = 600 ; Engine default; the completion fixture finishes in well under this limit.
Global $g_sDlLastInstallError = ""
Global $g_sDlDirectManifestBase = ""
Global $g_sDlDirectProductUrl = ""

Func _UiWriteStatus()
EndFunc

Local $sReport = ""
If $CmdLine[0] >= 1 Then $sReport = $CmdLine[1]
Local $iFail = 0

Func Check($sName, $bOk, $sDetail = "")
	Local $sLine = ($bOk ? "PASS" : "FAIL") & " | " & $sName
	If $sDetail <> "" Then $sLine &= " | " & StringReplace(StringReplace($sDetail, @CR, " "), @LF, " ")
	If $sReport <> "" Then FileWriteLine($sReport, $sLine)
	If Not $bOk Then $iFail += 1
EndFunc

If $CmdLine[0] < 4 Then
	Check("fixture arguments", False, "expected report, workspace, ovd dir and CDN URL")
	If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
	Exit 2
EndIf

Local $sWorkspace = $CmdLine[2]
Local $sOvdDir = $CmdLine[3]
Local $sCdn = $CmdLine[4]

If $sReport <> "" Then
	Local $hReport = FileOpen($sReport, 2)
	If $hReport <> -1 Then FileClose($hReport)
EndIf

$g_sOVD_AUTO_DIR = $sOvdDir
DirCreate($sOvdDir)
Local $bCancelled = False
Local $bOk = _DlCompletePackages($sWorkspace, "en_US", $sCdn, $bCancelled)

Check("package completion succeeds", $bOk)
Check("completion was not cancelled", Not $bCancelled)
Check("localized OR condition with a later en_US downloads", _
		FileExists($sWorkspace & "\products\CORE\lang-or-us-late.zip"))
Check("localized OR condition for other languages is skipped", _
		Not FileExists($sWorkspace & "\products\CORE\lang-or-other.zip"))
Check("64-bit architecture package downloads", _
		FileExists($sWorkspace & "\products\CORE\arch-64.zip"))
Check("32-bit-only package is skipped", _
		Not FileExists($sWorkspace & "\products\CORE\arch-32.zip"))
Check("unconditional package downloads", _
		FileExists($sWorkspace & "\products\CORE\unconditional.zip"))
Check("language AND architecture condition downloads", _
		FileExists($sWorkspace & "\products\CORE\lang-and-arch.zip"))
Check("OS version condition package downloads", _
		FileExists($sWorkspace & "\products\CORE\os-and-arch.zip"))
Check("complete existing package is not requested", _
		FileGetSize($sWorkspace & "\products\CORE\existing-right.zip") = 37 _
		And StringLeft(FileRead($sWorkspace & "\products\CORE\existing-right.zip"), 4) = "KEEP")
Check("wrong-size existing package is replaced", _
		FileGetSize($sWorkspace & "\products\CORE\existing-wrong.zip") = 38 _
		And StringLeft(FileRead($sWorkspace & "\products\CORE\existing-wrong.zip"), 1) = "X")
Check("real CORE en_US condition starting with ja_JP downloads", _
		FileExists($sWorkspace & "\products\CORE\core-eu-extra.zip"))
Check("real CORE en_US condition starting with ar_AE downloads", _
		FileExists($sWorkspace & "\products\CORE\core-ja-extra.zip"))
Check("filtered package downloads are counted", _
		FileExists($sOvdDir & "\complete_packages.log") _
		And StringInStr(FileRead($sOvdDir & "\complete_packages.log"), "Missing package downloads completed: 8") > 0, _
		FileExists($sOvdDir & "\complete_packages.log") ? FileRead($sOvdDir & "\complete_packages.log") : "log missing")
Local $sGeneratedScript = $sOvdDir & "\complete_packages.ps1"
Check("completion script reads Adobe JSON explicitly as UTF-8", _
		FileExists($sGeneratedScript) _
		And StringInStr(FileRead($sGeneratedScript), "-Raw -Encoding UTF8 | ConvertFrom-Json") > 0)

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
Exit ($iFail = 0 ? 0 : 1)
