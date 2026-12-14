#NoTrayIcon
#include <GuiTab.au3>
#include <ScreenCapture.au3>
#include <WindowsConstants.au3>

Local $hWnd = WinWait("GenP-Auto v4.2.2.1", "", 15)
If Not $hWnd Then
	ConsoleWrite("main window not found" & @CRLF)
	Exit 1
EndIf
WinActivate($hWnd)
WinWaitActive($hWnd, "", 5)
Sleep(500)
Local $hTab = ControlGetHandle($hWnd, "", "[CLASS:SysTabControl32; INSTANCE:1]")
If $hTab = 0 Then
	ConsoleWrite("tab control not found" & @CRLF)
	Exit 2
EndIf
Local $iCount = _GUICtrlTab_GetItemCount($hTab)
ConsoleWrite("tab count=" & $iCount & @CRLF)
Local $aNames[9] = ["main", "options", "wintrust", "hosts", "proxy", "firewall", "ags", "downloads", "log"]
For $i = 0 To $iCount - 1
	_GUICtrlTab_ClickTab($hTab, $i)
	Sleep(650)
	Local $sFile = "F:\Projekte\Apps\AfterEffectsTry\work\screenshots\" & $aNames[$i] & ".png"
	_ScreenCapture_CaptureWnd($sFile, $hWnd)
	ConsoleWrite("captured " & $i & " " & $sFile & @CRLF)
Next
Exit 0
