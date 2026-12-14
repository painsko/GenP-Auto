#NoTrayIcon
#include <GuiTab.au3>
Local $hWnd = WinWait("GenP-Auto v4.2.2.1", "", 10)
If Not $hWnd Then
	ConsoleWrite("no main window" & @CRLF)
	Exit 1
EndIf
WinActivate($hWnd)
WinWaitActive($hWnd, "", 4)
Sleep(300)
Local $hTab = ControlGetHandle($hWnd, "", "[CLASS:SysTabControl32; INSTANCE:1]")
ConsoleWrite("tab handle=" & $hTab & " count=" & _GUICtrlTab_GetItemCount($hTab) & " cur=" & _GUICtrlTab_GetCurSel($hTab) & @CRLF)
Local $r = _GUICtrlTab_ClickTab($hTab, 7)
ConsoleWrite("clicktab ret=" & $r & " cur=" & _GUICtrlTab_GetCurSel($hTab) & @CRLF)
Sleep(700)
Local $hBtn = ControlGetHandle($hWnd, "", "[TEXT:Open app downloader]")
ConsoleWrite("button handle=" & $hBtn & @CRLF)
Local $aPos = ControlGetPos($hWnd, "", $hBtn)
If IsArray($aPos) Then ConsoleWrite("button pos=" & $aPos[0] & "," & $aPos[1] & "," & $aPos[2] & "," & $aPos[3] & @CRLF)
ControlClick($hWnd, "", $hBtn, "left", 1)
ConsoleWrite("clicked" & @CRLF)
For $i = 1 To 20
	Sleep(200)
	Local $a = WinList()
	For $j = 1 To $a[0][0]
		If StringInStr($a[$j][0], "GenP") Or StringInStr($a[$j][0], "Adobe") Or StringInStr($a[$j][0], "Older") Then
			If $a[$j][1] <> $hWnd Then ConsoleWrite("win[" & $j & "]=" & $a[$j][0] & " handle=" & $a[$j][1] & @CRLF)
		EndIf
	Next
Next
ConsoleWrite("temp exists=" & FileExists(@TempDir & "\GenP_OVD\main.exe") & @CRLF)
Exit 0
