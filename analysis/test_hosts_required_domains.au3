; Regression harness for the licensing endpoint omitted by the telemetry list.
#include <String.au3>
#include "..\work\GenP-v4.2.2-UI\includes\hosts-domains.au3"

Local $iFailures = 0
Func CheckHosts($sName, $bOk)
	If Not $bOk Then
		ConsoleWrite("FAIL: " & $sName & @CRLF)
		$iFailures += 1
	EndIf
EndFunc

Local $sEmpty = _HostsApplyRequiredDomains("")
CheckHosts("empty list gains all required hosts", $sEmpty = "0.0.0.0 genuine.adobe.com" & @CRLF & "0.0.0.0 prod.adobegenuine.com" & @CRLF)
CheckHosts("empty list result has two lines", UBound(StringSplit(StringReplace(StringStripWS($sEmpty, 2), @CR, ""), @LF, 2)) = 2)

Local $sExisting = "0.0.0.0 genuine.adobe.com" & @CRLF & "0.0.0.0 prod.adobegenuine.com" & @CRLF & "0.0.0.0 lcs-cops.adobe.io" & @CRLF & "0.0.0.0 adobe.io" & @CRLF
CheckHosts("existing required hosts are not duplicated", _HostsApplyRequiredDomains($sExisting) = $sExisting)

Local $sWithComment = "0.0.0.0 GENUINE.ADOBE.COM # keep" & @CRLF
Local $sCommentOut = _HostsApplyRequiredDomains($sWithComment)
CheckHosts("existing host is case-insensitive and may have a comment", StringLeft($sCommentOut, StringLen($sWithComment)) = $sWithComment And UBound(StringSplit(StringReplace(StringStripWS($sCommentOut, 2), @CR, ""), @LF, 2)) = 2)

Local $sNoNewline = "0.0.0.0 adobe.io"
Local $sAdded = _HostsApplyRequiredDomains($sNoNewline)
CheckHosts("list without newline gets a separator and all required hosts", $sAdded = $sNoNewline & @CRLF & "0.0.0.0 genuine.adobe.com" & @CRLF & "0.0.0.0 prod.adobegenuine.com" & @CRLF)

Local $sLookalike = "0.0.0.0 lcs-cops.adobe.io.example" & @CRLF
Local $sLookalikeOut = _HostsApplyRequiredDomains($sLookalike)
CheckHosts("lookalike domain is not treated as present", UBound(StringSplit(StringReplace(StringStripWS($sLookalikeOut, 2), @CR, ""), @LF, 2)) = 3)

Local $sWithCommentAtEnd = "0.0.0.0 genuine.adobe.com" & @CRLF & "0.0.0.0 adobe.io" & @CRLF & "0.0.0.0 prod.adobegenuine.com" & @CRLF
CheckHosts("existing entries keep ordering", _HostsApplyRequiredDomains($sWithCommentAtEnd) = $sWithCommentAtEnd)

ConsoleWrite("FAILURES: " & $iFailures & @CRLF)
If $iFailures = 0 Then ConsoleWrite("RESULT: PASS" & @CRLF)
Exit($iFailures)
