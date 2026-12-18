#include-once
; Deploy and start the per-session watcher for After Effects' cached
; "Adobe Genuine Service Alert" window. The guard hides that window and
; re-enables the AE main window, which remains disabled while the alert exists.
Func _StartAeGenuineGuard()
	Local $sDir = @LocalAppDataDir & "\GenP-Auto"
	If Not DirCreate($sDir) Then Return False
	Local $sScript = $sDir & "\AeGenuineGuard.ps1"
	If Not FileInstall("resources\AeGenuineGuard.ps1", $sScript, 1) Then Return False
	Local $sPowerShell = @SystemDir & "\WindowsPowerShell\v1.0\powershell.exe"
	Local $sCommand = '"' & $sPowerShell & '" -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "' & $sScript & '"'
	Local $iPID = Run($sCommand, $sDir, @SW_HIDE)
	Return $iPID <> 0
EndFunc
