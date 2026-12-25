; Regression checks for the WinTrust / Camera Raw 19.1 loader conflict (issue #21).
; Includes the real WinTrust module only; no registry, file trust or GUI action is run.
#include <Array.au3>
#include <String.au3>
#include "..\work\GenP-v4.2.2-UI\includes\popup-wintrust.au3"

Local $iFailures = 0

Func CheckWinTrust($sName, $bOk, $sDetail = "")
	If Not $bOk Then $iFailures += 1
	If $sDetail <> "" Then $sName &= " | " & $sDetail
	ConsoleWrite(($bOk ? "PASS | " : "FAIL | ") & $sName & @CRLF)
EndFunc

CheckWinTrust("19.1 equals 19.1", _WinTrustVersionCompare("19.1", "19.1") = 0)
CheckWinTrust("19.1.0.43 is at least 19.1", _WinTrustVersionCompare("19.1.0.43", "19.1") > 0)
CheckWinTrust("19.10 is newer than 19.1", _WinTrustVersionCompare("19.10", "19.1") > 0)
CheckWinTrust("19.0.1 is older than 19.1", _WinTrustVersionCompare("19.0.1", "19.1") < 0)
CheckWinTrust("empty version is older", _WinTrustVersionCompare("", "19.1") < 0)

Local $sPhotoshop = "C:\Program Files\Adobe\Adobe Photoshop 2027\Photoshop.exe"
Local $sPhotoshopUpper = "C:\Program Files\Adobe\Adobe Photoshop 2027\PHOTOSHOP.EXE"
Local $sAfterEffects = "C:\Program Files\Adobe\Adobe After Effects 2027\Support Files\AfterFX.exe"

Local $sReason = _WinTrustSkipReason($sPhotoshop, "19.1.0.43")
CheckWinTrust("Photoshop with Camera Raw 19.1 is blocked", $sReason <> "", $sReason)
CheckWinTrust("block reason names Photoshop", StringInStr($sReason, "Photoshop") > 0, $sReason)
CheckWinTrust("block reason names Camera Raw version", StringInStr($sReason, "19.1.0.43") > 0, $sReason)
CheckWinTrust("Photoshop path is case-insensitive", _WinTrustSkipReason($sPhotoshopUpper, "19.1.0.43") <> "")
CheckWinTrust("Photoshop with Camera Raw 19.0.1 is allowed", _WinTrustSkipReason($sPhotoshop, "19.0.1") = "")
CheckWinTrust("Photoshop with unknown Camera Raw version is allowed", _WinTrustSkipReason($sPhotoshop, "") = "")
CheckWinTrust("other Adobe apps are not blocked by Camera Raw", _WinTrustSkipReason($sAfterEffects, "19.1.0.43") = "")
CheckWinTrust("non-Photoshop exe with similar name is allowed", _WinTrustSkipReason("C:\Temp\Photoshop.exe.bak", "19.1.0.43") = "")

Local $sHostCameraRaw = @ProgramFilesDir & "\Common Files\Adobe\Plug-Ins\CC\File Formats\Camera Raw.8bi"
Local $sExpectedCameraRaw = ""
If FileExists($sHostCameraRaw) Then
	Local $sHostVersion = FileGetVersion($sHostCameraRaw)
	If @error = 0 And StringRegExp($sHostVersion, "^\d+(\.\d+)+") Then $sExpectedCameraRaw = $sHostVersion
EndIf
CheckWinTrust("Camera Raw detection reads the shared plug-in when present", _WinTrustCameraRawVersion() = $sExpectedCameraRaw, _WinTrustCameraRawVersion())

ConsoleWrite("FAILURES: " & $iFailures & @CRLF)
If $iFailures = 0 Then ConsoleWrite("RESULT: PASS" & @CRLF)
Exit($iFailures)
