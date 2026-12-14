#NoTrayIcon
#include <GuiTab.au3>

Local $hWnd = WinWait("GenP-Auto v4.2.2.1", "", 15)
If Not $hWnd Then
	ConsoleWrite("main window not found" & @CRLF)
	Exit 1
EndIf
WinActivate($hWnd)
WinWaitActive($hWnd, "", 5)
Sleep(400)
Local $hTab = ControlGetHandle($hWnd, "", "[CLASS:SysTabControl32; INSTANCE:1]")
_GUICtrlTab_ClickTab($hTab, 7)
Sleep(500)
WinActivate($hWnd)
ControlClick($hWnd, "", "[TEXT:Open app downloader]", "left", 1)
Sleep(600)
Local $hMsg = WinWait("[CLASS:#32770; TITLE:GenP]", "", 1)
If $hMsg Then
	ConsoleWrite("unexpected message box: " & WinGetText($hMsg) & @CRLF)
	Send("{ENTER}")
	Exit 2
EndIf
Local $hCon = WinWait("Adobe Older Versions Downloader", "", 6)
If Not $hCon Then
	ConsoleWrite("downloader console not found" & @CRLF)
	Exit 3
EndIf
ConsoleWrite("downloader console found" & @CRLF)
Local $sMain = "F:\Projekte\Apps\AfterEffectsTry\work\fulltest-env\GenP_OVD\main.exe"
ConsoleWrite("temp main.exe exists=" & FileExists($sMain) & @CRLF)
ConsoleWrite("temp main.exe size=" & FileGetSize($sMain) & @CRLF)
; leave the console open; the outer script closes it
Exit 0
