; Regression harness for Adobe process detection (issue #31).
; Run with an AutoIt interpreter copied into a folder whose path contains
; "\adobe\", as analysis/test_adobe_process_safety.py does. It verifies that
; GenP-Auto never classifies and stops itself as an Adobe process, while a
; real Adobe-path process is still detected.
#include <WinAPIProc.au3>
#include <FileConstants.au3>

#include "..\work\GenP-v4.2.2-UI\includes\system-cleanup.au3"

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

If $CmdLine[0] < 2 Then
	Check("fixture arguments", False, "expected report and fixture root")
	If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
	Exit 2
EndIf

Local $sRoot = $CmdLine[2]
Local $sAdobeDir = $sRoot & "\adobe"
Local $sSelfPath = StringLower(_WinAPI_GetProcessFileName(@AutoItPID))
If $sReport <> "" Then
	Local $hHead = FileOpen($sReport, 1)
	If $hHead <> -1 Then
		FileWriteLine($hHead, "SELF=" & $sSelfPath)
		FileClose($hHead)
	EndIf
EndIf
Check("test interpreter runs from an Adobe-named folder", StringInStr($sSelfPath, "\adobe\") > 0, $sSelfPath)
Check("GenP-Auto does not classify its own process as Adobe", Not _IsAdobeProcess(StringLower(@ScriptName), @AutoItPID), $sSelfPath)
Check("GenP-Auto name is never classified as Adobe", Not _IsAdobeProcess("genp-auto-engine.exe", @AutoItPID))

Local $iFakeAdobe = Run('"' & $sAdobeDir & '\FakeAdobeApp.exe" -n 30 127.0.0.1', "", @SW_HIDE)
Sleep(300)
Check("Adobe-path application is still detected", $iFakeAdobe > 0 And _IsAdobeProcess("fakeadobeapp.exe", $iFakeAdobe), "PID=" & $iFakeAdobe)
If $iFakeAdobe > 0 Then
	ProcessClose($iFakeAdobe)
	ProcessWaitClose($iFakeAdobe, 3000)
EndIf

Local $iGenPChild = Run('"' & $sAdobeDir & '\GenP-Auto-engine.exe" -n 30 127.0.0.1', "", @SW_HIDE)
Sleep(300)
Check("Another GenP-Auto process is not classified as Adobe", $iGenPChild > 0 And Not _IsAdobeProcess("genp-auto-engine.exe", $iGenPChild), "PID=" & $iGenPChild)
If $iGenPChild > 0 Then
	ProcessClose($iGenPChild)
	ProcessWaitClose($iGenPChild, 3000)
EndIf

Local $iNormal = Run('"' & $sRoot & '\FakeApp.exe" -n 30 127.0.0.1', "", @SW_HIDE)
Sleep(300)
Check("Unrelated application is not classified as Adobe", $iNormal > 0 And Not _IsAdobeProcess("fakeapp.exe", $iNormal), "PID=" & $iNormal)
If $iNormal > 0 Then
	ProcessClose($iNormal)
	ProcessWaitClose($iNormal, 3000)
EndIf

If $sReport <> "" Then
	Local $hEnd = FileOpen($sReport, 1)
	If $hEnd <> -1 Then
		FileWriteLine($hEnd, "FAILURES: " & $iFail)
		FileClose($hEnd)
	EndIf
EndIf
Exit ($iFail = 0 ? 0 : 1)
