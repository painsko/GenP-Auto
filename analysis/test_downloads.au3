#NoTrayIcon
#include <GuiTab.au3>

Local $hWnd = WinWait("GenP-Auto v4.2.2.1", "", 15)
If Not $hWnd Then Exit 1
WinActivate($hWnd)
WinWaitActive($hWnd, "", 5)
Sleep(300)
Local $hTab = ControlGetHandle($hWnd, "", "[CLASS:SysTabControl32; INSTANCE:1]")
_GUICtrlTab_ClickTab($hTab, 7)
Sleep(500)
WinActivate($hWnd)
Local $hButton = ControlGetHandle($hWnd, "", "[TEXT:Open app downloader]")
ConsoleWrite("download button handle=" & $hButton & @CRLF)
ControlClick($hWnd, "", "[TEXT:Open app downloader]", "left", 1)
Sleep(800)
Local $hMsg = WinWait("[CLASS:#32770; TITLE:GenP]", "", 3)
If $hMsg Then
	ConsoleWrite("dialog found" & @CRLF)
	ConsoleWrite(WinGetText($hMsg) & @CRLF)
	Send("{ENTER}")
	Sleep(300)
Else
	ConsoleWrite("no dialog (unexpected in the preview build)" & @CRLF)
EndIf
Exit 0
