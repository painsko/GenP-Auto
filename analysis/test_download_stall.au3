; Regression harness for stalled hidden downloads (issue #12).
; Run with the AutoIt interpreter, as analysis/test_download_stall.py does.
; It includes the real download-install module and runs two local PowerShell
; children through _DlRunHiddenCapture: one that stops making progress and one
; that keeps writing package data. No network or Adobe download is used.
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
Global $g_sUiPhase = ""
Global $g_sUiMessage = ""
Global $g_sUiDetail = ""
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

Func WriteTestFile($sPath, $sText)
	Local $h = FileOpen($sPath, 2)
	If $h = -1 Then Return False
	FileWrite($h, $sText)
	FileClose($h)
	Return True
EndFunc

If $CmdLine[0] < 2 Then
	Check("fixture arguments", False, "expected report and test root")
	If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
	Exit 2
EndIf

If $sReport <> "" Then
	Local $hReport = FileOpen($sReport, 2)
	If $hReport <> -1 Then FileClose($hReport)
EndIf

Local $sRoot = $CmdLine[2]
Local $sPS = @SystemDir & "\WindowsPowerShell\v1.0\powershell.exe"
Check("Windows PowerShell is available", FileExists($sPS), $sPS)
Local $sEngineMain = @ScriptDir & "\..\work\GenP-v4.2.2-UI\GenP-v4.2.2.au3"
Local $sEngineText = FileExists($sEngineMain) ? FileRead($sEngineMain) : ""
Check("engine declares the 600 second download stall default", _
		StringInStr($sEngineText, "Global $g_iDlStallSeconds = 600") > 0)

; Keep the stall threshold short for the test.
$g_iDlStallSeconds = 2

; --- Stalled child: writes one line, then stays alive without progress ------
Local $sHangRoot = $sRoot & "\hang"
Local $sHangProgress = $sHangRoot & "\Install_UNIT_1.0_en_US"
DirCreate($sHangProgress)
WriteTestFile($sHangProgress & "\blob.bin", "0123456789")
Local $sHangPs = $sRoot & "\hanger.ps1"
WriteTestFile($sHangPs, _
		"[Console]::Out.WriteLine('started')" & @CRLF & _
		"[Console]::Out.Flush()" & @CRLF & _
		"Start-Sleep -Seconds 6" & @CRLF & _
		"Set-Content -LiteralPath '" & $sRoot & "\hang-marker.txt' -Value 'finished'" & @CRLF)
Local $bCancelled = False
$g_sDlTaskLogText = ""
Local $tHang = TimerInit()
Local $iHangRes = _DlRunHiddenCapture($sPS, _
		'-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' & $sHangPs & '"', _
		$sHangRoot, $sHangRoot & "\hang.log", $sHangRoot & "\hang.exit", 1, False, _
		$bCancelled, "Downloading test packages...", 100, $sHangRoot, "Install_UNIT_*")
Local $iHangMs = TimerDiff($tHang)
Check("stalled downloader is stopped with a stall result", $iHangRes = -4, _
		"result=" & $iHangRes & ", elapsed=" & Round($iHangMs / 1000, 1) & " s")
Check("stalled downloader is stopped before it finishes", $iHangMs < 5500, _
		String(Round($iHangMs / 1000, 1)) & " s")
Check("stall is not reported as a user cancel", Not $bCancelled)
Check("stall message is added to the task log", _
		StringInStr($g_sDlTaskLogText, "no progress for") > 0, $g_sDlTaskLogText)
Sleep(4500)
Check("stalled process tree was terminated", Not FileExists($sRoot & "\hang-marker.txt"))
Check("stall log keeps the downloader output", _
		StringInStr(FileRead($sHangRoot & "\hang.log"), "started") > 0)

; --- Progressing child: keeps writing package bytes and output -------------
Local $sTickRoot = $sRoot & "\tick"
Local $sTickProgress = $sTickRoot & "\Install_UNIT_1.0_en_US"
DirCreate($sTickProgress)
Local $sTickBlob = $sTickProgress & "\blob.bin"
WriteTestFile($sTickBlob, "0123456789")
Local $sTickPs = $sRoot & "\ticker.ps1"
WriteTestFile($sTickPs, _
		"for ($i = 1; $i -le 8; $i++) {" & @CRLF & _
		"  Add-Content -LiteralPath '" & $sTickBlob & "' -Value 'x'" & @CRLF & _
		"  [Console]::Out.WriteLine('tick ' + $i)" & @CRLF & _
		"  [Console]::Out.Flush()" & @CRLF & _
		"  Start-Sleep -Milliseconds 400" & @CRLF & _
		"}" & @CRLF)
$bCancelled = False
$g_sDlTaskLogText = ""
Local $iTickRes = _DlRunHiddenCapture($sPS, _
		'-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' & $sTickPs & '"', _
		$sTickRoot, $sTickRoot & "\tick.log", $sTickRoot & "\tick.exit", 1, False, _
		$bCancelled, "Downloading test packages...", 100, $sTickRoot, "Install_UNIT_*")
Check("progressing downloader is not stopped", $iTickRes = 0, "result=" & $iTickRes)
Check("progressing downloader updates the payload", FileGetSize($sTickBlob) > 10, _
		String(FileGetSize($sTickBlob)))
Check("progressing downloader completes all steps", _
		StringInStr($g_sDlTaskLogText, "tick 8") > 0, $g_sDlTaskLogText)

If $sReport <> "" Then FileWriteLine($sReport, "FAILURES: " & $iFail)
Exit ($iFail = 0 ? 0 : 1)
