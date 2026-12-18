#include-once
; Domains that must stay blocked even when the remote telemetry blocklist
; omits them: both Adobe Genuine Integrity Service endpoints.
Func _HostsApplyRequiredDomains($sDomainList)
	Local $aRequired[2] = ["genuine.adobe.com", "prod.adobegenuine.com"]
	For $sDomain In $aRequired
		Local $sPattern = "(?im)^[ \t]*0\.0\.0\.0[ \t]+" & StringReplace($sDomain, ".", "\.") & "[ \t]*(?:#.*)?\r?$"
		If Not StringRegExp($sDomainList, $sPattern) Then
			If StringLen($sDomainList) > 0 And StringRight($sDomainList, 1) <> @LF Then $sDomainList &= @CRLF
			$sDomainList &= "0.0.0.0 " & $sDomain & @CRLF
		EndIf
	Next
	Return $sDomainList
EndFunc
