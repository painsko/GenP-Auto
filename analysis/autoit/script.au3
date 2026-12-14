#NoTrayIcon
#RequireAdmin
Global Const $STDOUT_CHILD = 2
Global Const $STDERR_CHILD = 4
Global Const $UBOUND_DIMENSIONS = 0
Global Const $UBOUND_ROWS = 1
Global Const $UBOUND_COLUMNS = 2
Global Const $DIR_EXTENDED = 1
Global Const $NUMBER_DOUBLE = 3
Global Const $MB_OK = 0
Global Const $MB_YESNOCANCEL = 3
Global Const $MB_YESNO = 4
Global Const $MB_ICONERROR = 16
Global Const $MB_ICONQUESTION = 32
Global Const $MB_ICONEXCLAMATION = 48
Global Const $MB_ICONWARNING = 48
Global Const $MB_ICONINFORMATION = 64
Global Const $MB_DEFBUTTON1 = 0
Global Const $MB_DEFBUTTON2 = 256
Global Const $MB_SYSTEMMODAL = 4096
Global Const $IDCANCEL = 2
Global Const $IDYES = 6
Global Const $IDNO = 7
Global Const $STR_NOCASESENSEBASIC = 2
Global Const $STR_STRIPLEADING = 1
Global Const $STR_STRIPTRAILING = 2
Global Const $STR_ENTIRESPLIT = 1
Global Const $STR_NOCOUNT = 2
Global Const $STR_REGEXPARRAYGLOBALFULLMATCH = 4
Global Enum $ARRAYFILL_FORCE_DEFAULT , $ARRAYFILL_FORCE_SINGLEITEM , $ARRAYFILL_FORCE_INT , $ARRAYFILL_FORCE_NUMBER , $ARRAYFILL_FORCE_PTR , $ARRAYFILL_FORCE_HWND , $ARRAYFILL_FORCE_STRING , $ARRAYFILL_FORCE_BOOLEAN
Global Enum $ARRAYUNIQUE_NOCOUNT , $ARRAYUNIQUE_COUNT
Global Enum $ARRAYUNIQUE_AUTO , $ARRAYUNIQUE_FORCE32 , $ARRAYUNIQUE_FORCE64 , $ARRAYUNIQUE_MATCH , $ARRAYUNIQUE_DISTINCT
Func _ARRAYADD ( ByRef $AARRAY , $VVALUE , $ISTART = 0 , $SDELIM_ITEM = "|" , $SDELIM_ROW = @CRLF , $IFORCE = $ARRAYFILL_FORCE_DEFAULT )
	If $ISTART = Default Then $ISTART = 0
	If $SDELIM_ITEM = Default Then $SDELIM_ITEM = "|"
	If $SDELIM_ROW = Default Then $SDELIM_ROW = @CRLF
	If $IFORCE = Default Then $IFORCE = $ARRAYFILL_FORCE_DEFAULT
	If Not IsArray ( $AARRAY ) Then Return SetError ( 1 , 0 , + 4294967295 )
	Local $IDIM_1 = UBound ( $AARRAY , $UBOUND_ROWS )
	Local $HDATATYPE = 0
	Switch $IFORCE
	Case $ARRAYFILL_FORCE_INT
		$HDATATYPE = Int
	Case $ARRAYFILL_FORCE_NUMBER
		$HDATATYPE = Number
	Case $ARRAYFILL_FORCE_PTR
		$HDATATYPE = Ptr
	Case $ARRAYFILL_FORCE_HWND
		$HDATATYPE = HWnd
	Case $ARRAYFILL_FORCE_STRING
		$HDATATYPE = String
	Case $ARRAYFILL_FORCE_BOOLEAN
		$HDATATYPE = "Boolean"
	EndSwitch
	Switch UBound ( $AARRAY , $UBOUND_DIMENSIONS )
	Case 1
		If $IFORCE = $ARRAYFILL_FORCE_SINGLEITEM Then
			ReDim $AARRAY [ $IDIM_1 + 1 ]
			$AARRAY [ $IDIM_1 ] = $VVALUE
			Return $IDIM_1
		EndIf
		If IsArray ( $VVALUE ) Then
			If UBound ( $VVALUE , $UBOUND_DIMENSIONS ) <> 1 Then Return SetError ( 5 , 0 , + 4294967295 )
			$HDATATYPE = 0
		Else
			Local $ATMP = StringSplit ( $VVALUE , $SDELIM_ITEM , $STR_NOCOUNT + $STR_ENTIRESPLIT )
			If UBound ( $ATMP , $UBOUND_ROWS ) = 1 Then
				$ATMP [ 0 ] = $VVALUE
			EndIf
			$VVALUE = $ATMP
		EndIf
		Local $IADD = UBound ( $VVALUE , $UBOUND_ROWS )
		ReDim $AARRAY [ $IDIM_1 + $IADD ]
		For $I = 0 To $IADD + 4294967295
			If String ( $HDATATYPE ) = "Boolean" Then
				Switch $VVALUE [ $I ]
				Case "True" , "1"
					$AARRAY [ $IDIM_1 + $I ] = True
				Case "False" , "0" , ""
					$AARRAY [ $IDIM_1 + $I ] = False
				EndSwitch
			ElseIf IsFunc ( $HDATATYPE ) Then
				$AARRAY [ $IDIM_1 + $I ] = $HDATATYPE ( $VVALUE [ $I ] )
			Else
				$AARRAY [ $IDIM_1 + $I ] = $VVALUE [ $I ]
			EndIf
		Next
		Return $IDIM_1 + $IADD + 4294967295
	Case 2
		Local $IDIM_2 = UBound ( $AARRAY , $UBOUND_COLUMNS )
		If $ISTART < 0 Or $ISTART > $IDIM_2 + 4294967295 Then Return SetError ( 4 , 0 , + 4294967295 )
		Local $IVALDIM_1 , $IVALDIM_2 = 0 , $ICOLCOUNT
		If IsArray ( $VVALUE ) Then
			If UBound ( $VVALUE , $UBOUND_DIMENSIONS ) <> 2 Then Return SetError ( 5 , 0 , + 4294967295 )
			$IVALDIM_1 = UBound ( $VVALUE , $UBOUND_ROWS )
			$IVALDIM_2 = UBound ( $VVALUE , $UBOUND_COLUMNS )
			$HDATATYPE = 0
		Else
			Local $ASPLIT_1 = StringSplit ( $VVALUE , $SDELIM_ROW , $STR_NOCOUNT + $STR_ENTIRESPLIT )
			$IVALDIM_1 = UBound ( $ASPLIT_1 , $UBOUND_ROWS )
			Local $ATMP [ $IVALDIM_1 ] [ 0 ] , $ASPLIT_2
			For $I = 0 To $IVALDIM_1 + 4294967295
				$ASPLIT_2 = StringSplit ( $ASPLIT_1 [ $I ] , $SDELIM_ITEM , $STR_NOCOUNT + $STR_ENTIRESPLIT )
				$ICOLCOUNT = UBound ( $ASPLIT_2 )
				If $ICOLCOUNT > $IVALDIM_2 Then
					$IVALDIM_2 = $ICOLCOUNT
					ReDim $ATMP [ $IVALDIM_1 ] [ $IVALDIM_2 ]
				EndIf
				For $J = 0 To $ICOLCOUNT + 4294967295
					$ATMP [ $I ] [ $J ] = $ASPLIT_2 [ $J ]
				Next
			Next
			$VVALUE = $ATMP
		EndIf
		If UBound ( $VVALUE , $UBOUND_COLUMNS ) + $ISTART > UBound ( $AARRAY , $UBOUND_COLUMNS ) Then Return SetError ( 3 , 0 , + 4294967295 )
		ReDim $AARRAY [ $IDIM_1 + $IVALDIM_1 ] [ $IDIM_2 ]
		For $IWRITETO_INDEX = 0 To $IVALDIM_1 + 4294967295
			For $J = 0 To $IDIM_2 + 4294967295
				If $J < $ISTART Then
					$AARRAY [ $IWRITETO_INDEX + $IDIM_1 ] [ $J ] = ""
				ElseIf $J - $ISTART > $IVALDIM_2 + 4294967295 Then
					$AARRAY [ $IWRITETO_INDEX + $IDIM_1 ] [ $J ] = ""
				Else
					If String ( $HDATATYPE ) = "Boolean" Then
						Switch $VVALUE [ $IWRITETO_INDEX ] [ $J - $ISTART ]
						Case "True" , "1"
							$AARRAY [ $IWRITETO_INDEX + $IDIM_1 ] [ $J ] = True
						Case "False" , "0" , ""
							$AARRAY [ $IWRITETO_INDEX + $IDIM_1 ] [ $J ] = False
						EndSwitch
					ElseIf IsFunc ( $HDATATYPE ) Then
						$AARRAY [ $IWRITETO_INDEX + $IDIM_1 ] [ $J ] = $HDATATYPE ( $VVALUE [ $IWRITETO_INDEX ] [ $J - $ISTART ] )
					Else
						$AARRAY [ $IWRITETO_INDEX + $IDIM_1 ] [ $J ] = $VVALUE [ $IWRITETO_INDEX ] [ $J - $ISTART ]
					EndIf
				EndIf
			Next
		Next
Case Else
		Return SetError ( 2 , 0 , + 4294967295 )
	EndSwitch
	Return UBound ( $AARRAY , $UBOUND_ROWS ) + 4294967295
EndFunc
Func _ARRAYCONCATENATE ( ByRef $AARRAYTARGET , Const ByRef $AARRAYSOURCE , $ISTART = 0 )
	If $ISTART = Default Then $ISTART = 0
	If Not IsArray ( $AARRAYTARGET ) Then Return SetError ( 1 , 0 , + 4294967295 )
	If Not IsArray ( $AARRAYSOURCE ) Then Return SetError ( 2 , 0 , + 4294967295 )
	Local $IDIM_TOTAL_TGT = UBound ( $AARRAYTARGET , $UBOUND_DIMENSIONS )
	Local $IDIM_TOTAL_SRC = UBound ( $AARRAYSOURCE , $UBOUND_DIMENSIONS )
	Local $IDIM_1_TGT = UBound ( $AARRAYTARGET , $UBOUND_ROWS )
	Local $IDIM_1_SRC = UBound ( $AARRAYSOURCE , $UBOUND_ROWS )
	If $ISTART < 0 Or $ISTART > $IDIM_1_SRC + 4294967295 Then Return SetError ( 6 , 0 , + 4294967295 )
	Switch $IDIM_TOTAL_TGT
	Case 1
		If $IDIM_TOTAL_SRC <> 1 Then Return SetError ( 4 , 0 , + 4294967295 )
		ReDim $AARRAYTARGET [ $IDIM_1_TGT + $IDIM_1_SRC - $ISTART ]
		For $I = $ISTART To $IDIM_1_SRC + 4294967295
			$AARRAYTARGET [ $IDIM_1_TGT + $I - $ISTART ] = $AARRAYSOURCE [ $I ]
		Next
	Case 2
		If $IDIM_TOTAL_SRC <> 2 Then Return SetError ( 4 , 0 , + 4294967295 )
		Local $IDIM_2_TGT = UBound ( $AARRAYTARGET , $UBOUND_COLUMNS )
		If UBound ( $AARRAYSOURCE , $UBOUND_COLUMNS ) <> $IDIM_2_TGT Then Return SetError ( 5 , 0 , + 4294967295 )
		ReDim $AARRAYTARGET [ $IDIM_1_TGT + $IDIM_1_SRC - $ISTART ] [ $IDIM_2_TGT ]
		For $I = $ISTART To $IDIM_1_SRC + 4294967295
			For $J = 0 To $IDIM_2_TGT + 4294967295
				$AARRAYTARGET [ $IDIM_1_TGT + $I - $ISTART ] [ $J ] = $AARRAYSOURCE [ $I ] [ $J ]
			Next
		Next
Case Else
		Return SetError ( 3 , 0 , + 4294967295 )
	EndSwitch
	Return UBound ( $AARRAYTARGET , $UBOUND_ROWS )
EndFunc
Func _ARRAYINSERT ( ByRef $AARRAY , $VRANGE , $VVALUE = "" , $ISTART = 0 , $SDELIM_ITEM = "|" , $SDELIM_ROW = @CRLF , $IFORCE = $ARRAYFILL_FORCE_DEFAULT )
	If $VVALUE = Default Then $VVALUE = ""
	If $ISTART = Default Then $ISTART = 0
	If $SDELIM_ITEM = Default Then $SDELIM_ITEM = "|"
	If $SDELIM_ROW = Default Then $SDELIM_ROW = @CRLF
	If $IFORCE = Default Then $IFORCE = $ARRAYFILL_FORCE_DEFAULT
	If Not IsArray ( $AARRAY ) Then Return SetError ( 1 , 0 , + 4294967295 )
	Local $IDIM_1 = UBound ( $AARRAY , $UBOUND_ROWS ) + 4294967295
	Local $HDATATYPE = 0
	Switch $IFORCE
	Case $ARRAYFILL_FORCE_INT
		$HDATATYPE = Int
	Case $ARRAYFILL_FORCE_NUMBER
		$HDATATYPE = Number
	Case $ARRAYFILL_FORCE_PTR
		$HDATATYPE = Ptr
	Case $ARRAYFILL_FORCE_HWND
		$HDATATYPE = HWnd
	Case $ARRAYFILL_FORCE_STRING
		$HDATATYPE = String
	EndSwitch
	Local $ASPLIT_1 , $ASPLIT_2
	If IsArray ( $VRANGE ) Then
		If UBound ( $VRANGE , $UBOUND_DIMENSIONS ) <> 1 Or UBound ( $VRANGE , $UBOUND_ROWS ) < 2 Then Return SetError ( 4 , 0 , + 4294967295 )
	Else
		Local $INUMBER
		$VRANGE = StringStripWS ( $VRANGE , 8 )
		$ASPLIT_1 = StringSplit ( $VRANGE , ";" )
		$VRANGE = ""
		For $I = 1 To $ASPLIT_1 [ 0 ]
			If Not StringRegExp ( $ASPLIT_1 [ $I ] , "^\d+(-\d+)?$" ) Then Return SetError ( 3 , 0 , + 4294967295 )
			$ASPLIT_2 = StringSplit ( $ASPLIT_1 [ $I ] , "-" )
			Switch $ASPLIT_2 [ 0 ]
			Case 1
				$VRANGE &= $ASPLIT_2 [ 1 ] & ";"
			Case 2
				If Number ( $ASPLIT_2 [ 2 ] ) >= Number ( $ASPLIT_2 [ 1 ] ) Then
					$INUMBER = $ASPLIT_2 [ 1 ] + 4294967295
					Do
						$INUMBER += 1
						$VRANGE &= $INUMBER & ";"
					Until $INUMBER = $ASPLIT_2 [ 2 ]
				EndIf
			EndSwitch
		Next
		$VRANGE = StringSplit ( StringTrimRight ( $VRANGE , 1 ) , ";" )
	EndIf
	For $I = 1 To $VRANGE [ 0 ]
		$VRANGE [ $I ] = Number ( $VRANGE [ $I ] )
	Next
	If $VRANGE [ 1 ] < 0 Or $VRANGE [ $VRANGE [ 0 ] ] > $IDIM_1 Then Return SetError ( 5 , 0 , + 4294967295 )
	For $I = 2 To $VRANGE [ 0 ]
		If $VRANGE [ $I ] < $VRANGE [ $I + 4294967295 ] Then Return SetError ( 3 , 0 , + 4294967295 )
	Next
	Local $ICOPYTO_INDEX = $IDIM_1 + $VRANGE [ 0 ]
	Local $IINSERTPOINT_INDEX = $VRANGE [ 0 ]
	Local $IINSERT_INDEX = $VRANGE [ $IINSERTPOINT_INDEX ]
	Switch UBound ( $AARRAY , $UBOUND_DIMENSIONS )
	Case 1
		If $IFORCE = $ARRAYFILL_FORCE_SINGLEITEM Then
			ReDim $AARRAY [ $IDIM_1 + $VRANGE [ 0 ] + 1 ]
			For $IREADFROMINDEX = $IDIM_1 To 0 Step + 4294967295
				$AARRAY [ $ICOPYTO_INDEX ] = $AARRAY [ $IREADFROMINDEX ]
				$ICOPYTO_INDEX -= 1
				$IINSERT_INDEX = $VRANGE [ $IINSERTPOINT_INDEX ]
				While $IREADFROMINDEX = $IINSERT_INDEX
					$AARRAY [ $ICOPYTO_INDEX ] = $VVALUE
					$ICOPYTO_INDEX -= 1
					$IINSERTPOINT_INDEX -= 1
					If $IINSERTPOINT_INDEX < 1 Then ExitLoop 2
					$IINSERT_INDEX = $VRANGE [ $IINSERTPOINT_INDEX ]
				WEnd
			Next
			Return $IDIM_1 + $VRANGE [ 0 ] + 1
		EndIf
		ReDim $AARRAY [ $IDIM_1 + $VRANGE [ 0 ] + 1 ]
		If IsArray ( $VVALUE ) Then
			If UBound ( $VVALUE , $UBOUND_DIMENSIONS ) <> 1 Then Return SetError ( 5 , 0 , + 4294967295 )
			$HDATATYPE = 0
		Else
			Local $ATMP = StringSplit ( $VVALUE , $SDELIM_ITEM , $STR_NOCOUNT + $STR_ENTIRESPLIT )
			If UBound ( $ATMP , $UBOUND_ROWS ) = 1 Then
				$ATMP [ 0 ] = $VVALUE
				$HDATATYPE = 0
			EndIf
			$VVALUE = $ATMP
		EndIf
		For $IREADFROMINDEX = $IDIM_1 To 0 Step + 4294967295
			$AARRAY [ $ICOPYTO_INDEX ] = $AARRAY [ $IREADFROMINDEX ]
			$ICOPYTO_INDEX -= 1
			$IINSERT_INDEX = $VRANGE [ $IINSERTPOINT_INDEX ]
			While $IREADFROMINDEX = $IINSERT_INDEX
				If $IINSERTPOINT_INDEX <= UBound ( $VVALUE , $UBOUND_ROWS ) Then
					If IsFunc ( $HDATATYPE ) Then
						$AARRAY [ $ICOPYTO_INDEX ] = $HDATATYPE ( $VVALUE [ $IINSERTPOINT_INDEX + 4294967295 ] )
					Else
						$AARRAY [ $ICOPYTO_INDEX ] = $VVALUE [ $IINSERTPOINT_INDEX + 4294967295 ]
					EndIf
				Else
					$AARRAY [ $ICOPYTO_INDEX ] = ""
				EndIf
				$ICOPYTO_INDEX -= 1
				$IINSERTPOINT_INDEX -= 1
				If $IINSERTPOINT_INDEX = 0 Then ExitLoop 2
				$IINSERT_INDEX = $VRANGE [ $IINSERTPOINT_INDEX ]
			WEnd
		Next
	Case 2
		Local $IDIM_2 = UBound ( $AARRAY , $UBOUND_COLUMNS )
		If $ISTART < 0 Or $ISTART > $IDIM_2 + 4294967295 Then Return SetError ( 6 , 0 , + 4294967295 )
		Local $IVALDIM_1 , $IVALDIM_2
		If IsArray ( $VVALUE ) Then
			If UBound ( $VVALUE , $UBOUND_DIMENSIONS ) <> 2 Then Return SetError ( 7 , 0 , + 4294967295 )
			$IVALDIM_1 = UBound ( $VVALUE , $UBOUND_ROWS )
			$IVALDIM_2 = UBound ( $VVALUE , $UBOUND_COLUMNS )
			$HDATATYPE = 0
		Else
			$ASPLIT_1 = StringSplit ( $VVALUE , $SDELIM_ROW , $STR_NOCOUNT + $STR_ENTIRESPLIT )
			$IVALDIM_1 = UBound ( $ASPLIT_1 , $UBOUND_ROWS )
			StringReplace ( $ASPLIT_1 [ 0 ] , $SDELIM_ITEM , "" )
			$IVALDIM_2 = @extended + 1
			Local $ATMP [ $IVALDIM_1 ] [ $IVALDIM_2 ]
			For $I = 0 To $IVALDIM_1 + 4294967295
				$ASPLIT_2 = StringSplit ( $ASPLIT_1 [ $I ] , $SDELIM_ITEM , $STR_NOCOUNT + $STR_ENTIRESPLIT )
				For $J = 0 To $IVALDIM_2 + 4294967295
					$ATMP [ $I ] [ $J ] = $ASPLIT_2 [ $J ]
				Next
			Next
			$VVALUE = $ATMP
		EndIf
		If UBound ( $VVALUE , $UBOUND_COLUMNS ) + $ISTART > UBound ( $AARRAY , $UBOUND_COLUMNS ) Then Return SetError ( 8 , 0 , + 4294967295 )
		ReDim $AARRAY [ $IDIM_1 + $VRANGE [ 0 ] + 1 ] [ $IDIM_2 ]
		For $IREADFROMINDEX = $IDIM_1 To 0 Step + 4294967295
			For $J = 0 To $IDIM_2 + 4294967295
				$AARRAY [ $ICOPYTO_INDEX ] [ $J ] = $AARRAY [ $IREADFROMINDEX ] [ $J ]
			Next
			$ICOPYTO_INDEX -= 1
			$IINSERT_INDEX = $VRANGE [ $IINSERTPOINT_INDEX ]
			While $IREADFROMINDEX = $IINSERT_INDEX
				For $J = 0 To $IDIM_2 + 4294967295
					If $J < $ISTART Then
						$AARRAY [ $ICOPYTO_INDEX ] [ $J ] = ""
					ElseIf $J - $ISTART > $IVALDIM_2 + 4294967295 Then
						$AARRAY [ $ICOPYTO_INDEX ] [ $J ] = ""
					Else
						If $IINSERTPOINT_INDEX + 4294967295 < $IVALDIM_1 Then
							If IsFunc ( $HDATATYPE ) Then
								$AARRAY [ $ICOPYTO_INDEX ] [ $J ] = $HDATATYPE ( $VVALUE [ $IINSERTPOINT_INDEX + 4294967295 ] [ $J - $ISTART ] )
							Else
								$AARRAY [ $ICOPYTO_INDEX ] [ $J ] = $VVALUE [ $IINSERTPOINT_INDEX + 4294967295 ] [ $J - $ISTART ]
							EndIf
						Else
							$AARRAY [ $ICOPYTO_INDEX ] [ $J ] = ""
						EndIf
					EndIf
				Next
				$ICOPYTO_INDEX -= 1
				$IINSERTPOINT_INDEX -= 1
				If $IINSERTPOINT_INDEX = 0 Then ExitLoop 2
				$IINSERT_INDEX = $VRANGE [ $IINSERTPOINT_INDEX ]
			WEnd
		Next
Case Else
		Return SetError ( 2 , 0 , + 4294967295 )
	EndSwitch
	Return UBound ( $AARRAY , $UBOUND_ROWS )
EndFunc
Func _ARRAYREVERSE ( ByRef $AARRAY , $ISTART = 0 , $IEND = 0 )
	If $ISTART = Default Then $ISTART = 0
	If $IEND = Default Then $IEND = 0
	If Not IsArray ( $AARRAY ) Then Return SetError ( 1 , 0 , 0 )
	If UBound ( $AARRAY , $UBOUND_DIMENSIONS ) <> 1 Then Return SetError ( 3 , 0 , 0 )
	If Not UBound ( $AARRAY ) Then Return SetError ( 4 , 0 , 0 )
	Local $VTMP , $IUBOUND = UBound ( $AARRAY ) + 4294967295
	If $IEND < 1 Or $IEND > $IUBOUND Then $IEND = $IUBOUND
	If $ISTART < 0 Then $ISTART = 0
	If $ISTART > $IEND Then Return SetError ( 2 , 0 , 0 )
	For $I = $ISTART To Int ( ( $ISTART + $IEND + 4294967295 ) / 2 )
		$VTMP = $AARRAY [ $I ]
		$AARRAY [ $I ] = $AARRAY [ $IEND ]
		$AARRAY [ $IEND ] = $VTMP
		$IEND -= 1
	Next
	Return 1
EndFunc
Func _ARRAYSEARCH ( Const ByRef $AARRAY , $VVALUE , $ISTART = 0 , $IEND = 0 , $ICASE = 0 , $ICOMPARE = 0 , $IFORWARD = 1 , $ISUBITEM = + 4294967295 , $BROW = False )
	If $ISTART = Default Then $ISTART = 0
	If $IEND = Default Then $IEND = 0
	If $ICASE = Default Then $ICASE = 0
	If $ICOMPARE = Default Then $ICOMPARE = 0
	If $IFORWARD = Default Then $IFORWARD = 1
	If $ISUBITEM = Default Then $ISUBITEM = + 4294967295
	If $BROW = Default Then $BROW = False
	If Not IsArray ( $AARRAY ) Then Return SetError ( 1 , 0 , + 4294967295 )
	Local $IDIM_1 = UBound ( $AARRAY ) + 4294967295
	If $IDIM_1 = + 4294967295 Then Return SetError ( 3 , 0 , + 4294967295 )
	Local $IDIM_2 = UBound ( $AARRAY , $UBOUND_COLUMNS ) + 4294967295
	Local $BCOMPTYPE = False
	If $ICOMPARE = 2 Then
		$ICOMPARE = 0
		$BCOMPTYPE = True
	EndIf
	If $BROW Then
		If UBound ( $AARRAY , $UBOUND_DIMENSIONS ) = 1 Then Return SetError ( 5 , 0 , + 4294967295 )
		If $IEND < 1 Or $IEND > $IDIM_2 Then $IEND = $IDIM_2
		If $ISTART < 0 Then $ISTART = 0
		If $ISTART > $IEND Then Return SetError ( 4 , 0 , + 4294967295 )
	Else
		If $IEND < 1 Or $IEND > $IDIM_1 Then $IEND = $IDIM_1
		If $ISTART < 0 Then $ISTART = 0
		If $ISTART > $IEND Then Return SetError ( 4 , 0 , + 4294967295 )
	EndIf
	Local $ISTEP = 1
	If Not $IFORWARD Then
		Local $ITMP = $ISTART
		$ISTART = $IEND
		$IEND = $ITMP
		$ISTEP = + 4294967295
	EndIf
	Switch UBound ( $AARRAY , $UBOUND_DIMENSIONS )
	Case 1
		If Not $ICOMPARE Then
			If Not $ICASE Then
				For $I = $ISTART To $IEND Step $ISTEP
					If $BCOMPTYPE And VarGetType ( $AARRAY [ $I ] ) <> VarGetType ( $VVALUE ) Then ContinueLoop
					If $AARRAY [ $I ] = $VVALUE Then Return $I
				Next
			Else
				For $I = $ISTART To $IEND Step $ISTEP
					If $BCOMPTYPE And VarGetType ( $AARRAY [ $I ] ) <> VarGetType ( $VVALUE ) Then ContinueLoop
					If $AARRAY [ $I ] == $VVALUE Then Return $I
				Next
			EndIf
		Else
			For $I = $ISTART To $IEND Step $ISTEP
				If $ICOMPARE = 3 Then
					If StringRegExp ( $AARRAY [ $I ] , $VVALUE ) Then Return $I
				Else
					If StringInStr ( $AARRAY [ $I ] , $VVALUE , $ICASE ) > 0 Then Return $I
				EndIf
			Next
		EndIf
	Case 2
		Local $IDIM_SUB
		If $BROW Then
			$IDIM_SUB = $IDIM_1
			If $ISUBITEM > $IDIM_SUB Then $ISUBITEM = $IDIM_SUB
			If $ISUBITEM < 0 Then
				$ISUBITEM = 0
			Else
				$IDIM_SUB = $ISUBITEM
			EndIf
		Else
			$IDIM_SUB = $IDIM_2
			If $ISUBITEM > $IDIM_SUB Then $ISUBITEM = $IDIM_SUB
			If $ISUBITEM < 0 Then
				$ISUBITEM = 0
			Else
				$IDIM_SUB = $ISUBITEM
			EndIf
		EndIf
		For $J = $ISUBITEM To $IDIM_SUB
			If Not $ICOMPARE Then
				If Not $ICASE Then
					For $I = $ISTART To $IEND Step $ISTEP
						If $BROW Then
							If $BCOMPTYPE And VarGetType ( $AARRAY [ $J ] [ $I ] ) <> VarGetType ( $VVALUE ) Then ContinueLoop
							If $AARRAY [ $J ] [ $I ] = $VVALUE Then Return $I
						Else
							If $BCOMPTYPE And VarGetType ( $AARRAY [ $I ] [ $J ] ) <> VarGetType ( $VVALUE ) Then ContinueLoop
							If $AARRAY [ $I ] [ $J ] = $VVALUE Then Return $I
						EndIf
					Next
				Else
					For $I = $ISTART To $IEND Step $ISTEP
						If $BROW Then
							If $BCOMPTYPE And VarGetType ( $AARRAY [ $J ] [ $I ] ) <> VarGetType ( $VVALUE ) Then ContinueLoop
							If $AARRAY [ $J ] [ $I ] == $VVALUE Then Return $I
						Else
							If $BCOMPTYPE And VarGetType ( $AARRAY [ $I ] [ $J ] ) <> VarGetType ( $VVALUE ) Then ContinueLoop
							If $AARRAY [ $I ] [ $J ] == $VVALUE Then Return $I
						EndIf
					Next
				EndIf
			Else
				For $I = $ISTART To $IEND Step $ISTEP
					If $ICOMPARE = 3 Then
						If $BROW Then
							If StringRegExp ( $AARRAY [ $J ] [ $I ] , $VVALUE ) Then Return $I
						Else
							If StringRegExp ( $AARRAY [ $I ] [ $J ] , $VVALUE ) Then Return $I
						EndIf
					Else
						If $BROW Then
							If StringInStr ( $AARRAY [ $J ] [ $I ] , $VVALUE , $ICASE ) > 0 Then Return $I
						Else
							If StringInStr ( $AARRAY [ $I ] [ $J ] , $VVALUE , $ICASE ) > 0 Then Return $I
						EndIf
					EndIf
				Next
			EndIf
		Next
Case Else
		Return SetError ( 2 , 0 , + 4294967295 )
	EndSwitch
	Return SetError ( 6 , 0 , + 4294967295 )
EndFunc
Func _ARRAYSORT ( ByRef $AARRAY , $IDESCENDING = 0 , $ISTART = 0 , $IEND = 0 , $ISUBITEM = 0 , $IPIVOT = 0 )
	If $IDESCENDING = Default Then $IDESCENDING = 0
	If $ISTART = Default Then $ISTART = 0
	If $IEND = Default Then $IEND = 0
	If $ISUBITEM = Default Then $ISUBITEM = 0
	If $IPIVOT = Default Then $IPIVOT = 0
	If Not IsArray ( $AARRAY ) Then Return SetError ( 1 , 0 , 0 )
	Local $IUBOUND = UBound ( $AARRAY ) + 4294967295
	If $IUBOUND = + 4294967295 Then Return SetError ( 5 , 0 , 0 )
	If $IEND = Default Then $IEND = 0
	If $IEND < 1 Or $IEND > $IUBOUND Or $IEND = Default Then $IEND = $IUBOUND
	If $ISTART < 0 Or $ISTART = Default Then $ISTART = 0
	If $ISTART > $IEND Then Return SetError ( 2 , 0 , 0 )
	Switch UBound ( $AARRAY , $UBOUND_DIMENSIONS )
	Case 1
		If $IPIVOT Then
			__ARRAYDUALPIVOTSORT ( $AARRAY , $ISTART , $IEND )
		Else
			__ARRAYQUICKSORT1D ( $AARRAY , $ISTART , $IEND )
		EndIf
		If $IDESCENDING Then _ARRAYREVERSE ( $AARRAY , $ISTART , $IEND )
	Case 2
		If $IPIVOT Then Return SetError ( 6 , 0 , 0 )
		Local $ISUBMAX = UBound ( $AARRAY , $UBOUND_COLUMNS ) + 4294967295
		If $ISUBITEM > $ISUBMAX Then Return SetError ( 3 , 0 , 0 )
		If $IDESCENDING Then
			$IDESCENDING = + 4294967295
		Else
			$IDESCENDING = 1
		EndIf
		__ARRAYQUICKSORT2D ( $AARRAY , $IDESCENDING , $ISTART , $IEND , $ISUBITEM , $ISUBMAX )
Case Else
		Return SetError ( 4 , 0 , 0 )
	EndSwitch
	Return 1
EndFunc
Func __ARRAYQUICKSORT1D ( ByRef $AARRAY , Const ByRef $ISTART , Const ByRef $IEND )
	If $IEND <= $ISTART Then Return
	Local $VTMP
	If ( $IEND - $ISTART ) < 15 Then
		Local $VCUR
		For $I = $ISTART + 1 To $IEND
			$VTMP = $AARRAY [ $I ]
			If IsNumber ( $VTMP ) Then
				For $J = $I + 4294967295 To $ISTART Step + 4294967295
					$VCUR = $AARRAY [ $J ]
					If ( $VTMP >= $VCUR And IsNumber ( $VCUR ) ) Or ( Not IsNumber ( $VCUR ) And StringCompare ( $VTMP , $VCUR ) >= 0 ) Then ExitLoop
					$AARRAY [ $J + 1 ] = $VCUR
				Next
			Else
				For $J = $I + 4294967295 To $ISTART Step + 4294967295
					If ( StringCompare ( $VTMP , $AARRAY [ $J ] ) >= 0 ) Then ExitLoop
					$AARRAY [ $J + 1 ] = $AARRAY [ $J ]
				Next
			EndIf
			$AARRAY [ $J + 1 ] = $VTMP
		Next
		Return
	EndIf
	Local $L = $ISTART , $R = $IEND , $VPIVOT = $AARRAY [ Int ( ( $ISTART + $IEND ) / 2 ) ] , $BNUM = IsNumber ( $VPIVOT )
	Do
		If $BNUM Then
			While ( $AARRAY [ $L ] < $VPIVOT And IsNumber ( $AARRAY [ $L ] ) ) Or ( Not IsNumber ( $AARRAY [ $L ] ) And StringCompare ( $AARRAY [ $L ] , $VPIVOT ) < 0 )
				$L += 1
			WEnd
			While ( $AARRAY [ $R ] > $VPIVOT And IsNumber ( $AARRAY [ $R ] ) ) Or ( Not IsNumber ( $AARRAY [ $R ] ) And StringCompare ( $AARRAY [ $R ] , $VPIVOT ) > 0 )
				$R -= 1
			WEnd
		Else
			While ( StringCompare ( $AARRAY [ $L ] , $VPIVOT ) < 0 )
				$L += 1
			WEnd
			While ( StringCompare ( $AARRAY [ $R ] , $VPIVOT ) > 0 )
				$R -= 1
			WEnd
		EndIf
		If $L <= $R Then
			$VTMP = $AARRAY [ $L ]
			$AARRAY [ $L ] = $AARRAY [ $R ]
			$AARRAY [ $R ] = $VTMP
			$L += 1
			$R -= 1
		EndIf
	Until $L > $R
	__ARRAYQUICKSORT1D ( $AARRAY , $ISTART , $R )
	__ARRAYQUICKSORT1D ( $AARRAY , $L , $IEND )
EndFunc
Func __ARRAYQUICKSORT2D ( ByRef $AARRAY , Const ByRef $ISTEP , Const ByRef $ISTART , Const ByRef $IEND , Const ByRef $ISUBITEM , Const ByRef $ISUBMAX )
	If $IEND <= $ISTART Then Return
	Local $VTMP , $L = $ISTART , $R = $IEND , $VPIVOT = $AARRAY [ Int ( ( $ISTART + $IEND ) / 2 ) ] [ $ISUBITEM ] , $BNUM = IsNumber ( $VPIVOT )
	Do
		If $BNUM Then
			While ( $ISTEP * ( $AARRAY [ $L ] [ $ISUBITEM ] - $VPIVOT ) < 0 And IsNumber ( $AARRAY [ $L ] [ $ISUBITEM ] ) ) Or ( Not IsNumber ( $AARRAY [ $L ] [ $ISUBITEM ] ) And $ISTEP * StringCompare ( $AARRAY [ $L ] [ $ISUBITEM ] , $VPIVOT ) < 0 )
				$L += 1
			WEnd
			While ( $ISTEP * ( $AARRAY [ $R ] [ $ISUBITEM ] - $VPIVOT ) > 0 And IsNumber ( $AARRAY [ $R ] [ $ISUBITEM ] ) ) Or ( Not IsNumber ( $AARRAY [ $R ] [ $ISUBITEM ] ) And $ISTEP * StringCompare ( $AARRAY [ $R ] [ $ISUBITEM ] , $VPIVOT ) > 0 )
				$R -= 1
			WEnd
		Else
			While ( $ISTEP * StringCompare ( $AARRAY [ $L ] [ $ISUBITEM ] , $VPIVOT ) < 0 )
				$L += 1
			WEnd
			While ( $ISTEP * StringCompare ( $AARRAY [ $R ] [ $ISUBITEM ] , $VPIVOT ) > 0 )
				$R -= 1
			WEnd
		EndIf
		If $L <= $R Then
			For $I = 0 To $ISUBMAX
				$VTMP = $AARRAY [ $L ] [ $I ]
				$AARRAY [ $L ] [ $I ] = $AARRAY [ $R ] [ $I ]
				$AARRAY [ $R ] [ $I ] = $VTMP
			Next
			$L += 1
			$R -= 1
		EndIf
	Until $L > $R
	__ARRAYQUICKSORT2D ( $AARRAY , $ISTEP , $ISTART , $R , $ISUBITEM , $ISUBMAX )
	__ARRAYQUICKSORT2D ( $AARRAY , $ISTEP , $L , $IEND , $ISUBITEM , $ISUBMAX )
EndFunc
Func __ARRAYDUALPIVOTSORT ( ByRef $AARRAY , $IPIVOT_LEFT , $IPIVOT_RIGHT , $BLEFTMOST = True )
	If $IPIVOT_LEFT > $IPIVOT_RIGHT Then Return
	Local $ILENGTH = $IPIVOT_RIGHT - $IPIVOT_LEFT + 1
	Local $I , $J , $K , $IAI , $IAK , $IA1 , $IA2 , $ILAST
	If $ILENGTH < 45 Then
		If $BLEFTMOST Then
			$I = $IPIVOT_LEFT
			While $I < $IPIVOT_RIGHT
				$J = $I
				$IAI = $AARRAY [ $I + 1 ]
				While $IAI < $AARRAY [ $J ]
					$AARRAY [ $J + 1 ] = $AARRAY [ $J ]
					$J -= 1
					If $J + 1 = $IPIVOT_LEFT Then ExitLoop
				WEnd
				$AARRAY [ $J + 1 ] = $IAI
				$I += 1
			WEnd
		Else
			While 1
				If $IPIVOT_LEFT >= $IPIVOT_RIGHT Then Return 1
				$IPIVOT_LEFT += 1
				If $AARRAY [ $IPIVOT_LEFT ] < $AARRAY [ $IPIVOT_LEFT + 4294967295 ] Then ExitLoop
			WEnd
			While 1
				$K = $IPIVOT_LEFT
				$IPIVOT_LEFT += 1
				If $IPIVOT_LEFT > $IPIVOT_RIGHT Then ExitLoop
				$IA1 = $AARRAY [ $K ]
				$IA2 = $AARRAY [ $IPIVOT_LEFT ]
				If $IA1 < $IA2 Then
					$IA2 = $IA1
					$IA1 = $AARRAY [ $IPIVOT_LEFT ]
				EndIf
				$K -= 1
				While $IA1 < $AARRAY [ $K ]
					$AARRAY [ $K + 2 ] = $AARRAY [ $K ]
					$K -= 1
				WEnd
				$AARRAY [ $K + 2 ] = $IA1
				While $IA2 < $AARRAY [ $K ]
					$AARRAY [ $K + 1 ] = $AARRAY [ $K ]
					$K -= 1
				WEnd
				$AARRAY [ $K + 1 ] = $IA2
				$IPIVOT_LEFT += 1
			WEnd
			$ILAST = $AARRAY [ $IPIVOT_RIGHT ]
			$IPIVOT_RIGHT -= 1
			While $ILAST < $AARRAY [ $IPIVOT_RIGHT ]
				$AARRAY [ $IPIVOT_RIGHT + 1 ] = $AARRAY [ $IPIVOT_RIGHT ]
				$IPIVOT_RIGHT -= 1
			WEnd
			$AARRAY [ $IPIVOT_RIGHT + 1 ] = $ILAST
		EndIf
		Return 1
	EndIf
	Local $ISEVENTH = BitShift ( $ILENGTH , 3 ) + BitShift ( $ILENGTH , 6 ) + 1
	Local $IE1 , $IE2 , $IE3 , $IE4 , $IE5 , $T
	$IE3 = Ceiling ( ( $IPIVOT_LEFT + $IPIVOT_RIGHT ) / 2 )
	$IE2 = $IE3 - $ISEVENTH
	$IE1 = $IE2 - $ISEVENTH
	$IE4 = $IE3 + $ISEVENTH
	$IE5 = $IE4 + $ISEVENTH
	If $AARRAY [ $IE2 ] < $AARRAY [ $IE1 ] Then
		$T = $AARRAY [ $IE2 ]
		$AARRAY [ $IE2 ] = $AARRAY [ $IE1 ]
		$AARRAY [ $IE1 ] = $T
	EndIf
	If $AARRAY [ $IE3 ] < $AARRAY [ $IE2 ] Then
		$T = $AARRAY [ $IE3 ]
		$AARRAY [ $IE3 ] = $AARRAY [ $IE2 ]
		$AARRAY [ $IE2 ] = $T
		If $T < $AARRAY [ $IE1 ] Then
			$AARRAY [ $IE2 ] = $AARRAY [ $IE1 ]
			$AARRAY [ $IE1 ] = $T
		EndIf
	EndIf
	If $AARRAY [ $IE4 ] < $AARRAY [ $IE3 ] Then
		$T = $AARRAY [ $IE4 ]
		$AARRAY [ $IE4 ] = $AARRAY [ $IE3 ]
		$AARRAY [ $IE3 ] = $T
		If $T < $AARRAY [ $IE2 ] Then
			$AARRAY [ $IE3 ] = $AARRAY [ $IE2 ]
			$AARRAY [ $IE2 ] = $T
			If $T < $AARRAY [ $IE1 ] Then
				$AARRAY [ $IE2 ] = $AARRAY [ $IE1 ]
				$AARRAY [ $IE1 ] = $T
			EndIf
		EndIf
	EndIf
	If $AARRAY [ $IE5 ] < $AARRAY [ $IE4 ] Then
		$T = $AARRAY [ $IE5 ]
		$AARRAY [ $IE5 ] = $AARRAY [ $IE4 ]
		$AARRAY [ $IE4 ] = $T
		If $T < $AARRAY [ $IE3 ] Then
			$AARRAY [ $IE4 ] = $AARRAY [ $IE3 ]
			$AARRAY [ $IE3 ] = $T
			If $T < $AARRAY [ $IE2 ] Then
				$AARRAY [ $IE3 ] = $AARRAY [ $IE2 ]
				$AARRAY [ $IE2 ] = $T
				If $T < $AARRAY [ $IE1 ] Then
					$AARRAY [ $IE2 ] = $AARRAY [ $IE1 ]
					$AARRAY [ $IE1 ] = $T
				EndIf
			EndIf
		EndIf
	EndIf
	Local $ILESS = $IPIVOT_LEFT
	Local $IGREATER = $IPIVOT_RIGHT
	If ( ( $AARRAY [ $IE1 ] <> $AARRAY [ $IE2 ] ) And ( $AARRAY [ $IE2 ] <> $AARRAY [ $IE3 ] ) And ( $AARRAY [ $IE3 ] <> $AARRAY [ $IE4 ] ) And ( $AARRAY [ $IE4 ] <> $AARRAY [ $IE5 ] ) ) Then
		Local $IPIVOT_1 = $AARRAY [ $IE2 ]
		Local $IPIVOT_2 = $AARRAY [ $IE4 ]
		$AARRAY [ $IE2 ] = $AARRAY [ $IPIVOT_LEFT ]
		$AARRAY [ $IE4 ] = $AARRAY [ $IPIVOT_RIGHT ]
		Do
			$ILESS += 1
		Until $AARRAY [ $ILESS ] >= $IPIVOT_1
		Do
			$IGREATER -= 1
		Until $AARRAY [ $IGREATER ] <= $IPIVOT_2
		$K = $ILESS
		While $K <= $IGREATER
			$IAK = $AARRAY [ $K ]
			If $IAK < $IPIVOT_1 Then
				$AARRAY [ $K ] = $AARRAY [ $ILESS ]
				$AARRAY [ $ILESS ] = $IAK
				$ILESS += 1
			ElseIf $IAK > $IPIVOT_2 Then
				While $AARRAY [ $IGREATER ] > $IPIVOT_2
					$IGREATER -= 1
					If $IGREATER + 1 = $K Then ExitLoop 2
				WEnd
				If $AARRAY [ $IGREATER ] < $IPIVOT_1 Then
					$AARRAY [ $K ] = $AARRAY [ $ILESS ]
					$AARRAY [ $ILESS ] = $AARRAY [ $IGREATER ]
					$ILESS += 1
				Else
					$AARRAY [ $K ] = $AARRAY [ $IGREATER ]
				EndIf
				$AARRAY [ $IGREATER ] = $IAK
				$IGREATER -= 1
			EndIf
			$K += 1
		WEnd
		$AARRAY [ $IPIVOT_LEFT ] = $AARRAY [ $ILESS + 4294967295 ]
		$AARRAY [ $ILESS + 4294967295 ] = $IPIVOT_1
		$AARRAY [ $IPIVOT_RIGHT ] = $AARRAY [ $IGREATER + 1 ]
		$AARRAY [ $IGREATER + 1 ] = $IPIVOT_2
		__ARRAYDUALPIVOTSORT ( $AARRAY , $IPIVOT_LEFT , $ILESS + 4294967294 , True )
		__ARRAYDUALPIVOTSORT ( $AARRAY , $IGREATER + 2 , $IPIVOT_RIGHT , False )
		If ( $ILESS < $IE1 ) And ( $IE5 < $IGREATER ) Then
			While $AARRAY [ $ILESS ] = $IPIVOT_1
				$ILESS += 1
			WEnd
			While $AARRAY [ $IGREATER ] = $IPIVOT_2
				$IGREATER -= 1
			WEnd
			$K = $ILESS
			While $K <= $IGREATER
				$IAK = $AARRAY [ $K ]
				If $IAK = $IPIVOT_1 Then
					$AARRAY [ $K ] = $AARRAY [ $ILESS ]
					$AARRAY [ $ILESS ] = $IAK
					$ILESS += 1
				ElseIf $IAK = $IPIVOT_2 Then
					While $AARRAY [ $IGREATER ] = $IPIVOT_2
						$IGREATER -= 1
						If $IGREATER + 1 = $K Then ExitLoop 2
					WEnd
					If $AARRAY [ $IGREATER ] = $IPIVOT_1 Then
						$AARRAY [ $K ] = $AARRAY [ $ILESS ]
						$AARRAY [ $ILESS ] = $IPIVOT_1
						$ILESS += 1
					Else
						$AARRAY [ $K ] = $AARRAY [ $IGREATER ]
					EndIf
					$AARRAY [ $IGREATER ] = $IAK
					$IGREATER -= 1
				EndIf
				$K += 1
			WEnd
		EndIf
		__ARRAYDUALPIVOTSORT ( $AARRAY , $ILESS , $IGREATER , False )
	Else
		Local $IPIVOT = $AARRAY [ $IE3 ]
		$K = $ILESS
		While $K <= $IGREATER
			If $AARRAY [ $K ] = $IPIVOT Then
				$K += 1
				ContinueLoop
			EndIf
			$IAK = $AARRAY [ $K ]
			If $IAK < $IPIVOT Then
				$AARRAY [ $K ] = $AARRAY [ $ILESS ]
				$AARRAY [ $ILESS ] = $IAK
				$ILESS += 1
			Else
				While $AARRAY [ $IGREATER ] > $IPIVOT
					$IGREATER -= 1
				WEnd
				If $AARRAY [ $IGREATER ] < $IPIVOT Then
					$AARRAY [ $K ] = $AARRAY [ $ILESS ]
					$AARRAY [ $ILESS ] = $AARRAY [ $IGREATER ]
					$ILESS += 1
				Else
					$AARRAY [ $K ] = $IPIVOT
				EndIf
				$AARRAY [ $IGREATER ] = $IAK
				$IGREATER -= 1
			EndIf
			$K += 1
		WEnd
		__ARRAYDUALPIVOTSORT ( $AARRAY , $IPIVOT_LEFT , $ILESS + 4294967295 , True )
		__ARRAYDUALPIVOTSORT ( $AARRAY , $IGREATER + 1 , $IPIVOT_RIGHT , False )
	EndIf
EndFunc
Func _ARRAYTOSTRING ( Const ByRef $AARRAY , $SDELIM_COL = "|" , $ISTART_ROW = Default , $IEND_ROW = Default , $SDELIM_ROW = @CRLF , $ISTART_COL = Default , $IEND_COL = Default )
	If $SDELIM_COL = Default Then $SDELIM_COL = "|"
	If $SDELIM_ROW = Default Then $SDELIM_ROW = @CRLF
	If $ISTART_ROW = Default Then $ISTART_ROW = + 4294967295
	If $IEND_ROW = Default Then $IEND_ROW = + 4294967295
	If $ISTART_COL = Default Then $ISTART_COL = + 4294967295
	If $IEND_COL = Default Then $IEND_COL = + 4294967295
	If Not IsArray ( $AARRAY ) Then Return SetError ( 1 , 0 , + 4294967295 )
	Local $IDIM_1 = UBound ( $AARRAY , $UBOUND_ROWS ) + 4294967295
	If $IDIM_1 = + 4294967295 Then Return ""
	If $ISTART_ROW = + 4294967295 Then $ISTART_ROW = 0
	If $IEND_ROW = + 4294967295 Then $IEND_ROW = $IDIM_1
	If $ISTART_ROW < + 4294967295 Or $IEND_ROW < + 4294967295 Then Return SetError ( 3 , 0 , + 4294967295 )
	If $ISTART_ROW > $IDIM_1 Or $IEND_ROW > $IDIM_1 Then Return SetError ( 3 , 0 , "" )
	If $ISTART_ROW > $IEND_ROW Then Return SetError ( 4 , 0 , + 4294967295 )
	Local $SRET = ""
	Switch UBound ( $AARRAY , $UBOUND_DIMENSIONS )
	Case 1
		For $I = $ISTART_ROW To $IEND_ROW
			$SRET &= $AARRAY [ $I ] & $SDELIM_COL
		Next
		Return StringTrimRight ( $SRET , StringLen ( $SDELIM_COL ) )
	Case 2
		Local $IDIM_2 = UBound ( $AARRAY , $UBOUND_COLUMNS ) + 4294967295
		If $IDIM_2 = + 4294967295 Then Return ""
		If $ISTART_COL = + 4294967295 Then $ISTART_COL = 0
		If $IEND_COL = + 4294967295 Then $IEND_COL = $IDIM_2
		If $ISTART_COL < + 4294967295 Or $IEND_COL < + 4294967295 Then Return SetError ( 5 , 0 , + 4294967295 )
		If $ISTART_COL > $IDIM_2 Or $IEND_COL > $IDIM_2 Then Return SetError ( 5 , 0 , + 4294967295 )
		If $ISTART_COL > $IEND_COL Then Return SetError ( 6 , 0 , + 4294967295 )
		Local $IDELIMCOLLEN = StringLen ( $SDELIM_COL )
		For $I = $ISTART_ROW To $IEND_ROW
			For $J = $ISTART_COL To $IEND_COL
				$SRET &= $AARRAY [ $I ] [ $J ] & $SDELIM_COL
			Next
			$SRET = StringTrimRight ( $SRET , $IDELIMCOLLEN ) & $SDELIM_ROW
		Next
		Return StringTrimRight ( $SRET , StringLen ( $SDELIM_ROW ) )
Case Else
		Return SetError ( 2 , 0 , + 4294967295 )
	EndSwitch
	Return 1
EndFunc
Func _ARRAYUNIQUE ( Const ByRef $AARRAY , $ICOLUMN = 0 , $IBASE = 0 , $ICASE = 0 , $ICOUNT = $ARRAYUNIQUE_COUNT , $IINTTYPE = $ARRAYUNIQUE_AUTO )
	If $ICOLUMN = Default Then $ICOLUMN = 0
	If $IBASE = Default Then $IBASE = 0
	If $ICASE = Default Then $ICASE = 0
	If $ICOUNT = Default Then $ICOUNT = $ARRAYUNIQUE_COUNT
	If $IINTTYPE = Default Then $IINTTYPE = $ARRAYUNIQUE_AUTO
	If UBound ( $AARRAY , $UBOUND_ROWS ) = 0 Then Return SetError ( 1 , 0 , 0 )
	Local $IDIMS = UBound ( $AARRAY , $UBOUND_DIMENSIONS ) , $INUMCOLUMNS = UBound ( $AARRAY , $UBOUND_COLUMNS )
	If $IDIMS > 2 Then Return SetError ( 2 , 0 , 0 )
	If $IBASE < 0 Or $IBASE > 1 Or ( Not IsInt ( $IBASE ) ) Then Return SetError ( 3 , 0 , 0 )
	If $ICASE < 0 Or $ICASE > 1 Or ( Not IsInt ( $ICASE ) ) Then Return SetError ( 3 , 0 , 0 )
	If $ICOUNT < 0 Or $ICOUNT > 1 Or ( Not IsInt ( $ICOUNT ) ) Then Return SetError ( 4 , 0 , 0 )
	If $IINTTYPE < 0 Or $IINTTYPE > 4 Or ( Not IsInt ( $IINTTYPE ) ) Then Return SetError ( 5 , 0 , 0 )
	If $ICOLUMN < 0 Or ( $INUMCOLUMNS = 0 And $ICOLUMN > 0 ) Or ( $INUMCOLUMNS > 0 And $ICOLUMN >= $INUMCOLUMNS ) Then Return SetError ( 6 , 0 , 0 )
	If $IINTTYPE = $ARRAYUNIQUE_AUTO Then
		Local $BINT , $SVARTYPE
		If $IDIMS = 1 Then
			$BINT = IsInt ( $AARRAY [ $IBASE ] )
			$SVARTYPE = VarGetType ( $AARRAY [ $IBASE ] )
		Else
			$BINT = IsInt ( $AARRAY [ $IBASE ] [ $ICOLUMN ] )
			$SVARTYPE = VarGetType ( $AARRAY [ $IBASE ] [ $ICOLUMN ] )
		EndIf
		If $BINT And $SVARTYPE = "Int64" Then
			$IINTTYPE = $ARRAYUNIQUE_FORCE64
		Else
			$IINTTYPE = $ARRAYUNIQUE_FORCE32
		EndIf
	EndIf
	ObjEvent ( "AutoIt.Error" , __ARRAYUNIQUE_AUTOERRFUNC )
	Local $ODICTIONARY = ObjCreate ( "Scripting.Dictionary" )
	$ODICTIONARY .CompareMode = Number ( Not $ICASE )
	Local $VELEM , $STYPE , $VKEY , $BCOMERROR = False
	For $I = $IBASE To UBound ( $AARRAY ) + 4294967295
		If $IDIMS = 1 Then
			$VELEM = $AARRAY [ $I ]
		Else
			$VELEM = $AARRAY [ $I ] [ $ICOLUMN ]
		EndIf
		Switch $IINTTYPE
		Case $ARRAYUNIQUE_FORCE32
			$ODICTIONARY .Item ( $VELEM )
			If @error Then
				$BCOMERROR = True
				ExitLoop
			EndIf
		Case $ARRAYUNIQUE_FORCE64
			$STYPE = VarGetType ( $VELEM )
			If $STYPE = "Int32" Then
				$BCOMERROR = True
				ExitLoop
			EndIf
			$VKEY = "#" & $STYPE & "#" & String ( $VELEM )
			If Not $ODICTIONARY .Item ( $VKEY ) Then
				$ODICTIONARY ( $VKEY ) = $VELEM
			EndIf
		Case $ARRAYUNIQUE_MATCH
			$STYPE = VarGetType ( $VELEM )
			If StringLeft ( $STYPE , 3 ) = "Int" Then
				$VKEY = "#Int#" & String ( $VELEM )
			Else
				$VKEY = "#" & $STYPE & "#" & String ( $VELEM )
			EndIf
			If Not $ODICTIONARY .Item ( $VKEY ) Then
				$ODICTIONARY ( $VKEY ) = $VELEM
			EndIf
		Case $ARRAYUNIQUE_DISTINCT
			$VKEY = "#" & VarGetType ( $VELEM ) & "#" & String ( $VELEM )
			If Not $ODICTIONARY .Item ( $VKEY ) Then
				$ODICTIONARY ( $VKEY ) = $VELEM
			EndIf
		EndSwitch
	Next
	Local $AVALUES , $J = 0
	If $BCOMERROR Then
		Return SetError ( 7 , 0 , 0 )
	ElseIf $IINTTYPE <> $ARRAYUNIQUE_FORCE32 Then
		Local $AVALUES [ $ODICTIONARY .Count ]
		For $VKEY In $ODICTIONARY .Keys ( )
			$AVALUES [ $J ] = $ODICTIONARY ( $VKEY )
			If StringLeft ( $VKEY , 5 ) = "#Ptr#" Then
				$AVALUES [ $J ] = Ptr ( $AVALUES [ $J ] )
			EndIf
			$J += 1
		Next
	Else
		$AVALUES = $ODICTIONARY .Keys ( )
	EndIf
	If $ICOUNT Then
		_ARRAYINSERT ( $AVALUES , 0 , $ODICTIONARY .Count )
	EndIf
	Return $AVALUES
EndFunc
Func __ARRAYUNIQUE_AUTOERRFUNC ( )
EndFunc
Global Const $BS_LEFT = 256
Global Const $BS_AUTOCHECKBOX = 3
Global Const $FC_OVERWRITE = 1
Global Const $FT_MODIFIED = 0
Global Const $FO_READ = 0
Global Const $FO_OVERWRITE = 2
Global Const $FO_BINARY = 16
Global Const $FV_PRODUCTVERSION = "ProductVersion"
Global Const $FLTA_FILESFOLDERS = 0
Global Const $FLTAR_FILESFOLDERS = 0
Global Const $FLTAR_FILES = 1
Global Const $FLTAR_NOHIDDEN = 4
Global Const $FLTAR_NOSYSTEM = 8
Global Const $FLTAR_NOLINK = 16
Global Const $FLTAR_NORECUR = 0
Global Const $FLTAR_RECUR = 1
Global Const $FLTAR_NOSORT = 0
Global Const $FLTAR_RELPATH = 1
Global Const $FLTAR_FULLPATH = 2
Func _WINAPI_GETLASTERROR ( Const $_ICALLERERROR = @error , Const $_ICALLEREXTENDED = @extended )
	Local $ACALL = DllCall ( "kernel32.dll" , "dword" , "GetLastError" )
	Return SetError ( $_ICALLERERROR , $_ICALLEREXTENDED , $ACALL [ 0 ] )
EndFunc
Func _WINAPI_SETLASTERROR ( $IERRORCODE , Const $_ICALLERERROR = @error , Const $_ICALLEREXTENDED = @extended )
	DllCall ( "kernel32.dll" , "none" , "SetLastError" , "dword" , $IERRORCODE )
	Return SetError ( $_ICALLERERROR , $_ICALLEREXTENDED , Null )
EndFunc
Global Const $PROV_RSA_AES = 24
Global Const $CRYPT_VERIFYCONTEXT = 4026531840
Global Const $HP_HASHSIZE = 4
Global Const $HP_HASHVAL = 2
Global Const $CRYPT_USERDATA = 1
Global Const $CALG_MD5 = 32771
Global Const $CALG_SHA_256 = 32780
Global $__G_ACRYPTINTERNALDATA [ 3 ]
Func _CRYPT_STARTUP ( )
	If __CRYPT_REFCOUNT ( ) = 0 Then
		Local $HADVAPI32 = DllOpen ( "Advapi32.dll" )
		If $HADVAPI32 = + 4294967295 Then Return SetError ( 1001 , 0 , False )
		__CRYPT_DLLHANDLESET ( $HADVAPI32 )
		Local $IPROVIDERID = $PROV_RSA_AES
		Local $ACALL = DllCall ( __CRYPT_DLLHANDLE ( ) , "bool" , "CryptAcquireContext" , "handle*" , 0 , "ptr" , 0 , "ptr" , 0 , "dword" , $IPROVIDERID , "dword" , $CRYPT_VERIFYCONTEXT )
		If @error Or Not $ACALL [ 0 ] Then
			Local $IERROR = @error + 1002 , $IEXTENDED = @extended
			If Not $ACALL [ 0 ] Then $IEXTENDED = _WINAPI_GETLASTERROR ( )
			DllClose ( __CRYPT_DLLHANDLE ( ) )
			Return SetError ( $IERROR , $IEXTENDED , False )
		Else
			__CRYPT_CONTEXTSET ( $ACALL [ 1 ] )
		EndIf
	EndIf
	__CRYPT_REFCOUNTINC ( )
	Return True
EndFunc
Func _CRYPT_SHUTDOWN ( )
	__CRYPT_REFCOUNTDEC ( )
	If __CRYPT_REFCOUNT ( ) = 0 Then
		DllCall ( __CRYPT_DLLHANDLE ( ) , "bool" , "CryptReleaseContext" , "handle" , __CRYPT_CONTEXT ( ) , "dword" , 0 )
		DllClose ( __CRYPT_DLLHANDLE ( ) )
	EndIf
EndFunc
Func _CRYPT_HASHDATA ( $VDATA , $IALGID , $BFINAL = True , $HCRYPTHASH = 0 )
	Local $ACALL , $TBUFF = 0 , $IERROR = 0 , $IEXTENDED = 0 , $IHASHSIZE = 0 , $VRETURN = 0
	_CRYPT_STARTUP ( )
	If @error Then Return SetError ( @error , @extended , + 4294967295 )
	Do
		If $HCRYPTHASH = 0 Then
			$ACALL = DllCall ( __CRYPT_DLLHANDLE ( ) , "bool" , "CryptCreateHash" , "handle" , __CRYPT_CONTEXT ( ) , "uint" , $IALGID , "ptr" , 0 , "dword" , 0 , "handle*" , 0 )
			If @error Or Not $ACALL [ 0 ] Then
				$IERROR = @error + 10
				$IEXTENDED = @extended
				If Not $ACALL [ 0 ] Then $IEXTENDED = _WINAPI_GETLASTERROR ( )
				$VRETURN = + 4294967295
				ExitLoop
			EndIf
			$HCRYPTHASH = $ACALL [ 5 ]
		EndIf
		$TBUFF = DllStructCreate ( "byte[" & BinaryLen ( $VDATA ) & "]" )
		DllStructSetData ( $TBUFF , 1 , $VDATA )
		$ACALL = DllCall ( __CRYPT_DLLHANDLE ( ) , "bool" , "CryptHashData" , "handle" , $HCRYPTHASH , "struct*" , $TBUFF , "dword" , DllStructGetSize ( $TBUFF ) , "dword" , $CRYPT_USERDATA )
		If @error Or Not $ACALL [ 0 ] Then
			$IERROR = @error + 20
			$IEXTENDED = @extended
			If Not $ACALL [ 0 ] Then $IEXTENDED = _WINAPI_GETLASTERROR ( )
			$VRETURN = + 4294967295
			ExitLoop
		EndIf
		If $BFINAL Then
			$ACALL = DllCall ( __CRYPT_DLLHANDLE ( ) , "bool" , "CryptGetHashParam" , "handle" , $HCRYPTHASH , "dword" , $HP_HASHSIZE , "dword*" , 0 , "dword*" , 4 , "dword" , 0 )
			If @error Or Not $ACALL [ 0 ] Then
				$IERROR = @error + 30
				$IEXTENDED = @extended
				If Not $ACALL [ 0 ] Then $IEXTENDED = _WINAPI_GETLASTERROR ( )
				$VRETURN = + 4294967295
				ExitLoop
			EndIf
			$IHASHSIZE = $ACALL [ 3 ]
			$TBUFF = DllStructCreate ( "byte[" & $IHASHSIZE & "]" )
			$ACALL = DllCall ( __CRYPT_DLLHANDLE ( ) , "bool" , "CryptGetHashParam" , "handle" , $HCRYPTHASH , "dword" , $HP_HASHVAL , "struct*" , $TBUFF , "dword*" , $IHASHSIZE , "dword" , 0 )
			If @error Or Not $ACALL [ 0 ] Then
				$IERROR = @error + 40
				$IEXTENDED = @extended
				If Not $ACALL [ 0 ] Then $IEXTENDED = _WINAPI_GETLASTERROR ( )
				$VRETURN = + 4294967295
				ExitLoop
			EndIf
			$VRETURN = DllStructGetData ( $TBUFF , 1 )
		Else
			$VRETURN = $HCRYPTHASH
		EndIf
	Until True
	If $HCRYPTHASH <> 0 And $BFINAL Then DllCall ( __CRYPT_DLLHANDLE ( ) , "bool" , "CryptDestroyHash" , "handle" , $HCRYPTHASH )
	_CRYPT_SHUTDOWN ( )
	Return SetError ( $IERROR , $IEXTENDED , $VRETURN )
EndFunc
Func _CRYPT_HASHFILE ( $SFILEPATH , $IALGID )
	Local $DTEMPDATA = 0 , $HFILE = 0 , $HHASHOBJECT = 0 , $IERROR = 0 , $IEXTENDED = 0 , $VRETURN = 0
	_CRYPT_STARTUP ( )
	If @error Then Return SetError ( @error , @extended , + 4294967295 )
	Do
		$HFILE = FileOpen ( $SFILEPATH , $FO_BINARY )
		If $HFILE = + 4294967295 Then
			$IERROR = 1
			$IEXTENDED = _WINAPI_GETLASTERROR ( )
			$VRETURN = + 4294967295
			ExitLoop
		EndIf
		Do
			$DTEMPDATA = FileRead ( $HFILE , 512 * 1024 )
			If @error Then
				$VRETURN = _CRYPT_HASHDATA ( $DTEMPDATA , $IALGID , True , $HHASHOBJECT )
				If @error Then
					$IERROR = @error
					$IEXTENDED = @extended
					$VRETURN = + 4294967295
					ExitLoop 2
				EndIf
				ExitLoop 2
			Else
				$HHASHOBJECT = _CRYPT_HASHDATA ( $DTEMPDATA , $IALGID , False , $HHASHOBJECT )
				If @error Then
					$IERROR = @error + 100
					$IEXTENDED = @extended
					$VRETURN = + 4294967295
					ExitLoop 2
				EndIf
			EndIf
		Until False
	Until True
	_CRYPT_SHUTDOWN ( )
	If $HFILE <> + 4294967295 Then FileClose ( $HFILE )
	Return SetError ( $IERROR , $IEXTENDED , $VRETURN )
EndFunc
Func __CRYPT_REFCOUNT ( )
	Return $__G_ACRYPTINTERNALDATA [ 0 ]
EndFunc
Func __CRYPT_REFCOUNTINC ( )
	$__G_ACRYPTINTERNALDATA [ 0 ] += 1
EndFunc
Func __CRYPT_REFCOUNTDEC ( )
	If $__G_ACRYPTINTERNALDATA [ 0 ] > 0 Then $__G_ACRYPTINTERNALDATA [ 0 ] -= 1
EndFunc
Func __CRYPT_DLLHANDLE ( )
	Return $__G_ACRYPTINTERNALDATA [ 1 ]
EndFunc
Func __CRYPT_DLLHANDLESET ( $HADVAPI32 )
	$__G_ACRYPTINTERNALDATA [ 1 ] = $HADVAPI32
EndFunc
Func __CRYPT_CONTEXT ( )
	Return $__G_ACRYPTINTERNALDATA [ 2 ]
EndFunc
Func __CRYPT_CONTEXTSET ( $HCRYPTCONTEXT )
	$__G_ACRYPTINTERNALDATA [ 2 ] = $HCRYPTCONTEXT
EndFunc
Global Const $MEM_COMMIT = 4096
Global Const $MEM_RESERVE = 8192
Global Const $PAGE_READWRITE = 4
Global Const $MEM_RELEASE = 32768
Global Const $PROCESS_VM_OPERATION = 8
Global Const $PROCESS_VM_READ = 16
Global Const $PROCESS_VM_WRITE = 32
Global Const $PROCESS_QUERY_INFORMATION = 1024
Global Const $PROCESS_QUERY_LIMITED_INFORMATION = 4096
Global Const $SE_DEBUG_NAME = "SeDebugPrivilege"
Global Const $SE_PRIVILEGE_ENABLED = 2
Global Enum $SECURITYANONYMOUS = 0 , $SECURITYIDENTIFICATION , $SECURITYIMPERSONATION , $SECURITYDELEGATION
Global Const $TOKEN_QUERY = 8
Global Const $TOKEN_ADJUST_PRIVILEGES = 32
Func _SECURITY__ADJUSTTOKENPRIVILEGES ( $HTOKEN , $BDISABLEALL , $TNEWSTATE , $IBUFFERLEN , $TPREVSTATE = 0 , $PREQUIRED = 0 )
	Local $ACALL = DllCall ( "advapi32.dll" , "bool" , "AdjustTokenPrivileges" , "handle" , $HTOKEN , "bool" , $BDISABLEALL , "struct*" , $TNEWSTATE , "dword" , $IBUFFERLEN , "struct*" , $TPREVSTATE , "struct*" , $PREQUIRED )
	If @error Then Return SetError ( @error , @extended , False )
	Return Not ( $ACALL [ 0 ] = 0 )
EndFunc
Func _SECURITY__IMPERSONATESELF ( $ILEVEL = $SECURITYIMPERSONATION )
	Local $ACALL = DllCall ( "advapi32.dll" , "bool" , "ImpersonateSelf" , "int" , $ILEVEL )
	If @error Then Return SetError ( @error , @extended , False )
	Return Not ( $ACALL [ 0 ] = 0 )
EndFunc
Func _SECURITY__LOOKUPPRIVILEGEVALUE ( $SSYSTEM , $SNAME )
	Local $ACALL = DllCall ( "advapi32.dll" , "bool" , "LookupPrivilegeValueW" , "wstr" , $SSYSTEM , "wstr" , $SNAME , "int64*" , 0 )
	If @error Or Not $ACALL [ 0 ] Then Return SetError ( @error + 10 , @extended , 0 )
	Return $ACALL [ 3 ]
EndFunc
Func _SECURITY__OPENTHREADTOKEN ( $IACCESS , $HTHREAD = 0 , $BOPENASSELF = False )
	Local $ACALL
	If $HTHREAD = 0 Then
		$ACALL = DllCall ( "kernel32.dll" , "handle" , "GetCurrentThread" )
		If @error Then Return SetError ( @error + 20 , @extended , 0 )
		$HTHREAD = $ACALL [ 0 ]
	EndIf
	$ACALL = DllCall ( "advapi32.dll" , "bool" , "OpenThreadToken" , "handle" , $HTHREAD , "dword" , $IACCESS , "bool" , $BOPENASSELF , "handle*" , 0 )
	If @error Or Not $ACALL [ 0 ] Then Return SetError ( @error + 10 , @extended , 0 )
	Return $ACALL [ 4 ]
EndFunc
Func _SECURITY__OPENTHREADTOKENEX ( $IACCESS , $HTHREAD = 0 , $BOPENASSELF = False )
	Local $HTOKEN = _SECURITY__OPENTHREADTOKEN ( $IACCESS , $HTHREAD , $BOPENASSELF )
	If $HTOKEN = 0 Then
		Local Const $ERROR_NO_TOKEN = 1008
		If _WINAPI_GETLASTERROR ( ) <> $ERROR_NO_TOKEN Then Return SetError ( 20 , _WINAPI_GETLASTERROR ( ) , 0 )
		If Not _SECURITY__IMPERSONATESELF ( ) Then Return SetError ( @error + 10 , _WINAPI_GETLASTERROR ( ) , 0 )
		$HTOKEN = _SECURITY__OPENTHREADTOKEN ( $IACCESS , $HTHREAD , $BOPENASSELF )
		If $HTOKEN = 0 Then Return SetError ( @error , _WINAPI_GETLASTERROR ( ) , 0 )
	EndIf
	Return $HTOKEN
EndFunc
Func _SECURITY__SETPRIVILEGE ( $HTOKEN , $SPRIVILEGE , $BENABLE )
	Local $ILUID = _SECURITY__LOOKUPPRIVILEGEVALUE ( "" , $SPRIVILEGE )
	If $ILUID = 0 Then Return SetError ( @error + 10 , @extended , False )
	Local Const $TAGTOKEN_PRIVILEGES = "dword Count;align 4;int64 LUID;dword Attributes"
	Local $TCURRSTATE = DllStructCreate ( $TAGTOKEN_PRIVILEGES )
	Local $ICURRSTATE = DllStructGetSize ( $TCURRSTATE )
	Local $TPREVSTATE = DllStructCreate ( $TAGTOKEN_PRIVILEGES )
	Local $IPREVSTATE = DllStructGetSize ( $TPREVSTATE )
	Local $TREQUIRED = DllStructCreate ( "int Data" )
	DllStructSetData ( $TCURRSTATE , "Count" , 1 )
	DllStructSetData ( $TCURRSTATE , "LUID" , $ILUID )
	If Not _SECURITY__ADJUSTTOKENPRIVILEGES ( $HTOKEN , False , $TCURRSTATE , $ICURRSTATE , $TPREVSTATE , $TREQUIRED ) Then Return SetError ( 2 , @error , False )
	DllStructSetData ( $TPREVSTATE , "Count" , 1 )
	DllStructSetData ( $TPREVSTATE , "LUID" , $ILUID )
	Local $IATTRIBUTES = DllStructGetData ( $TPREVSTATE , "Attributes" )
	If $BENABLE Then
		$IATTRIBUTES = BitOR ( $IATTRIBUTES , $SE_PRIVILEGE_ENABLED )
	Else
		$IATTRIBUTES = BitAND ( $IATTRIBUTES , BitNOT ( $SE_PRIVILEGE_ENABLED ) )
	EndIf
	DllStructSetData ( $TPREVSTATE , "Attributes" , $IATTRIBUTES )
	If Not _SECURITY__ADJUSTTOKENPRIVILEGES ( $HTOKEN , False , $TPREVSTATE , $IPREVSTATE , $TCURRSTATE , $TREQUIRED ) Then Return SetError ( 3 , @error , False )
	Return True
EndFunc
Global Const $TAGMEMMAP = "handle hProc;ulong_ptr Size;ptr Mem"
Func _MEMFREE ( ByRef $TMEMMAP )
	Local $PMEMORY = DllStructGetData ( $TMEMMAP , "Mem" )
	Local $HPROCESS = DllStructGetData ( $TMEMMAP , "hProc" )
	Local $BRESULT = _MEMVIRTUALFREEEX ( $HPROCESS , $PMEMORY , 0 , $MEM_RELEASE )
	DllCall ( "kernel32.dll" , "bool" , "CloseHandle" , "handle" , $HPROCESS )
	If @error Then Return SetError ( @error , @extended , False )
	Return $BRESULT
EndFunc
Func _MEMINIT ( $HWND , $ISIZE , ByRef $TMEMMAP )
	Local $ACALL = DllCall ( "user32.dll" , "dword" , "GetWindowThreadProcessId" , "hwnd" , $HWND , "dword*" , 0 )
	If @error Then Return SetError ( @error + 10 , @extended , 0 )
	Local $IPROCESSID = $ACALL [ 2 ]
	If $IPROCESSID = 0 Then Return SetError ( 1 , 0 , 0 )
	Local $IACCESS = BitOR ( $PROCESS_VM_OPERATION , $PROCESS_VM_READ , $PROCESS_VM_WRITE )
	Local $HPROCESS = __MEM_OPENPROCESS ( $IACCESS , False , $IPROCESSID , True )
	Local $IALLOC = BitOR ( $MEM_RESERVE , $MEM_COMMIT )
	Local $PMEMORY = _MEMVIRTUALALLOCEX ( $HPROCESS , 0 , $ISIZE , $IALLOC , $PAGE_READWRITE )
	If $PMEMORY = 0 Then Return SetError ( 2 , 0 , 0 )
	$TMEMMAP = DllStructCreate ( $TAGMEMMAP )
	DllStructSetData ( $TMEMMAP , "hProc" , $HPROCESS )
	DllStructSetData ( $TMEMMAP , "Size" , $ISIZE )
	DllStructSetData ( $TMEMMAP , "Mem" , $PMEMORY )
	Return $PMEMORY
EndFunc
Func _MEMREAD ( ByRef $TMEMMAP , $PSRCE , $PDEST , $ISIZE )
	Local $ACALL = DllCall ( "kernel32.dll" , "bool" , "ReadProcessMemory" , "handle" , DllStructGetData ( $TMEMMAP , "hProc" ) , "ptr" , $PSRCE , "struct*" , $PDEST , "ulong_ptr" , $ISIZE , "ulong_ptr*" , 0 )
	If @error Then Return SetError ( @error , @extended , False )
	Return $ACALL [ 0 ]
EndFunc
Func _MEMWRITE ( ByRef $TMEMMAP , $PSRCE , $PDEST = 0 , $ISIZE = 0 , $SSRCE = "struct*" )
	If $PDEST = 0 Then $PDEST = DllStructGetData ( $TMEMMAP , "Mem" )
	If $ISIZE = 0 Then $ISIZE = DllStructGetData ( $TMEMMAP , "Size" )
	Local $ACALL = DllCall ( "kernel32.dll" , "bool" , "WriteProcessMemory" , "handle" , DllStructGetData ( $TMEMMAP , "hProc" ) , "ptr" , $PDEST , $SSRCE , $PSRCE , "ulong_ptr" , $ISIZE , "ulong_ptr*" , 0 )
	If @error Then Return SetError ( @error , @extended , False )
	Return $ACALL [ 0 ]
EndFunc
Func _MEMVIRTUALALLOCEX ( $HPROCESS , $PADDRESS , $ISIZE , $IALLOCATION , $IPROTECT )
	Local $ACALL = DllCall ( "kernel32.dll" , "ptr" , "VirtualAllocEx" , "handle" , $HPROCESS , "ptr" , $PADDRESS , "ulong_ptr" , $ISIZE , "dword" , $IALLOCATION , "dword" , $IPROTECT )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func _MEMVIRTUALFREEEX ( $HPROCESS , $PADDRESS , $ISIZE , $IFREETYPE )
	Local $ACALL = DllCall ( "kernel32.dll" , "bool" , "VirtualFreeEx" , "handle" , $HPROCESS , "ptr" , $PADDRESS , "ulong_ptr" , $ISIZE , "dword" , $IFREETYPE )
	If @error Then Return SetError ( @error , @extended , False )
	Return $ACALL [ 0 ]
EndFunc
Func __MEM_OPENPROCESS ( $IACCESS , $BINHERIT , $IPID , $BDEBUGPRIV = False )
	Local $ACALL = DllCall ( "kernel32.dll" , "handle" , "OpenProcess" , "dword" , $IACCESS , "bool" , $BINHERIT , "dword" , $IPID )
	If @error Then Return SetError ( @error , @extended , 0 )
	If $ACALL [ 0 ] Then Return $ACALL [ 0 ]
	If Not $BDEBUGPRIV Then Return SetError ( 100 , 0 , 0 )
	Local $HTOKEN = _SECURITY__OPENTHREADTOKENEX ( BitOR ( $TOKEN_ADJUST_PRIVILEGES , $TOKEN_QUERY ) )
	If @error Then Return SetError ( @error + 10 , @extended , 0 )
	_SECURITY__SETPRIVILEGE ( $HTOKEN , $SE_DEBUG_NAME , True )
	Local $IERROR = @error
	Local $IEXTENDED = @extended
	Local $IRET = 0
	If Not @error Then
		$ACALL = DllCall ( "kernel32.dll" , "handle" , "OpenProcess" , "dword" , $IACCESS , "bool" , $BINHERIT , "dword" , $IPID )
		$IERROR = @error
		$IEXTENDED = @extended
		If $ACALL [ 0 ] Then $IRET = $ACALL [ 0 ]
		_SECURITY__SETPRIVILEGE ( $HTOKEN , $SE_DEBUG_NAME , False )
		If @error Then
			$IERROR = @error + 20
			$IEXTENDED = @extended
		EndIf
	Else
		$IERROR = @error + 30
	EndIf
	DllCall ( "kernel32.dll" , "bool" , "CloseHandle" , "handle" , $HTOKEN )
	Return SetError ( $IERROR , $IEXTENDED , $IRET )
EndFunc
Global Const $TAGPOINT = "struct;long X;long Y;endstruct"
Global Const $TAGRECT = "struct;long Left;long Top;long Right;long Bottom;endstruct"
Global Const $TAGSYSTEMTIME = "struct;word Year;word Month;word Dow;word Day;word Hour;word Minute;word Second;word MSeconds;endstruct"
Global Const $TAGNMHDR = "struct;hwnd hWndFrom;uint_ptr IDFrom;INT Code;endstruct"
Global Const $TAGLVHITTESTINFO = $TAGPOINT & ";uint Flags;int Item;int SubItem;int iGroup"
Global Const $TAGLVITEM = "struct;uint Mask;int Item;int SubItem;uint State;uint StateMask;ptr Text;int TextMax;int Image;lparam Param;" & "int Indent;int GroupID;uint Columns;ptr pColumns;ptr piColFmt;int iGroup;endstruct"
Global Const $TAGNMITEMACTIVATE = $TAGNMHDR & ";int Index;int SubItem;uint NewState;uint OldState;uint Changed;" & $TAGPOINT & ";lparam lParam;uint KeyFlags"
Global Const $TAGTVITEM = "struct;uint Mask;handle hItem;uint State;uint StateMask;ptr Text;int TextMax;int Image;int SelectedImage;" & "int Children;lparam Param;endstruct"
Global Const $TAGTVITEMEX = "struct;" & $TAGTVITEM & ";int Integral;uint uStateEx;hwnd hwnd;int iExpandedImage;int iReserved;endstruct"
Global Const $TAGSECURITY_ATTRIBUTES = "dword Length;ptr Descriptor;bool InheritHandle"
Global Const $TAGWIN32_FIND_DATA = "dword dwFileAttributes;dword ftCreationTime[2];dword ftLastAccessTime[2];dword ftLastWriteTime[2];dword nFileSizeHigh;dword nFileSizeLow;dword dwReserved0;dword dwReserved1;wchar cFileName[260];wchar cAlternateFileName[14]"
Global Const $TAGOSVERSIONINFO = "struct;dword OSVersionInfoSize;dword MajorVersion;dword MinorVersion;dword BuildNumber;dword PlatformId;wchar CSDVersion[128];endstruct"
Func _WINAPI_GETDLGCTRLID ( $HWND )
	Local $ACALL = DllCall ( "user32.dll" , "int" , "GetDlgCtrlID" , "hwnd" , $HWND )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func _WINAPI_GETMODULEHANDLE ( $SMODULENAME )
	If $SMODULENAME = "" Then $SMODULENAME = Null
	Local $ACALL = DllCall ( "kernel32.dll" , "handle" , "GetModuleHandleW" , "wstr" , $SMODULENAME )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func _WINAPI_GETSTRING ( $PSTRING , $BUNICODE = True )
	Local $ILENGTH = _WINAPI_STRLEN ( $PSTRING , $BUNICODE )
	If @error Or Not $ILENGTH Then Return SetError ( @error + 10 , @extended , "" )
	Local $TSTRING = DllStructCreate ( ( $BUNICODE ? "wchar" : "char" ) & "[" & ( $ILENGTH + 1 ) & "]" , $PSTRING )
	If @error Then Return SetError ( @error , @extended , "" )
	Return SetExtended ( $ILENGTH , DllStructGetData ( $TSTRING , 1 ) )
EndFunc
Func _WINAPI_GETVERSION ( )
	Local $TOSVI = DllStructCreate ( $TAGOSVERSIONINFO )
	DllStructSetData ( $TOSVI , 1 , DllStructGetSize ( $TOSVI ) )
	Local $ACALL = DllCall ( "kernel32.dll" , "bool" , "GetVersionExW" , "struct*" , $TOSVI )
	If @error Or Not $ACALL [ 0 ] Then Return SetError ( @error , @extended , 0 )
	Return Number ( DllStructGetData ( $TOSVI , 2 ) & "." & DllStructGetData ( $TOSVI , 3 ) , $NUMBER_DOUBLE )
EndFunc
Func _WINAPI_STRLEN ( $PSTRING , $BUNICODE = True )
	Local $W = ""
	If $BUNICODE Then $W = "W"
	Local $ACALL = DllCall ( "kernel32.dll" , "int" , "lstrlen" & $W , "struct*" , $PSTRING )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func __CONVPROCESDESIREDACCESS ( $IACCESS = 0 )
	Local Static $BVERSION = _WINAPI_GETVERSION ( ) < 6.0
	Return $BVERSION ? ( $PROCESS_QUERY_INFORMATION + $IACCESS ) : ( $PROCESS_QUERY_LIMITED_INFORMATION + $IACCESS )
EndFunc
Global Const $DEFAULT_GUI_FONT = 17
Func _WINAPI_GETSTOCKOBJECT ( $IOBJECT )
	Local $ACALL = DllCall ( "gdi32.dll" , "handle" , "GetStockObject" , "int" , $IOBJECT )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func _NOWCALC ( )
	Local $TLOCALTIME = _DATE_TIME_GETLOCALTIME ( )
	If @error Then Return SetError ( @error , @extended , "" )
	Return $TLOCALTIME .Year & "/" & StringRight ( "00" & $TLOCALTIME .Month , 2 ) & "/" & StringRight ( "00" & $TLOCALTIME .Day , 2 ) & " " & StringRight ( "00" & $TLOCALTIME .Hour , 2 ) & ":" & StringRight ( "00" & $TLOCALTIME .Minute , 2 ) & ":" & StringRight ( "00" & $TLOCALTIME .Second , 2 )
EndFunc
Func _DATE_TIME_GETLOCALTIME ( )
	Local $TLOCALTIME = DllStructCreate ( $TAGSYSTEMTIME )
	DllCall ( "kernel32.dll" , "none" , "GetLocalTime" , "struct*" , $TLOCALTIME )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $TLOCALTIME
EndFunc
Global Const $ES_LEFT = 0
Global Const $ES_CENTER = 1
Global Const $ES_MULTILINE = 4
Global Const $ES_AUTOVSCROLL = 64
Global Const $ES_AUTOHSCROLL = 128
Global Const $ES_READONLY = 2048
Global Const $ES_WANTRETURN = 4096
Global Const $EM_SETSEL = 177
Func _FILELISTTOARRAY ( $SFILEPATH , $SFILTER = "*" , $IFLAG = $FLTA_FILESFOLDERS , $BRETURNPATH = False )
	Local $SDELIMITER = "|" , $SFILELIST = "" , $SFILENAME = "" , $SFULLPATH = ""
	$SFILEPATH = StringRegExpReplace ( $SFILEPATH , "[\\/]+$" , "" ) & "\"
	If $IFLAG = Default Then $IFLAG = $FLTA_FILESFOLDERS
	If $BRETURNPATH Then $SFULLPATH = $SFILEPATH
	If $SFILTER = Default Then $SFILTER = "*"
	If Not FileExists ( $SFILEPATH ) Then Return SetError ( 1 , 0 , 0 )
	If StringRegExp ( $SFILTER , "[\\/:><\|]|(?s)^\s*$" ) Then Return SetError ( 2 , 0 , 0 )
	If Not ( $IFLAG = 0 Or $IFLAG = 1 Or $IFLAG = 2 ) Then Return SetError ( 3 , 0 , 0 )
	Local $HSEARCH = FileFindFirstFile ( $SFILEPATH & $SFILTER )
	If @error Then Return SetError ( 4 , 0 , 0 )
	While 1
		$SFILENAME = FileFindNextFile ( $HSEARCH )
		If @error Then ExitLoop
		If ( $IFLAG + @extended = 2 ) Then ContinueLoop
		$SFILELIST &= $SDELIMITER & $SFULLPATH & $SFILENAME
	WEnd
	FileClose ( $HSEARCH )
	If $SFILELIST = "" Then Return SetError ( 4 , 0 , 0 )
	Return StringSplit ( StringTrimLeft ( $SFILELIST , 1 ) , $SDELIMITER )
EndFunc
Func _FILELISTTOARRAYREC ( $SFILEPATH , $SMASK = "*" , $IRETURN = $FLTAR_FILESFOLDERS , $IRECUR = $FLTAR_NORECUR , $ISORT = $FLTAR_NOSORT , $IRETURNPATH = $FLTAR_RELPATH )
	If Not FileExists ( $SFILEPATH ) Then Return SetError ( 1 , 1 , "" )
	If $SMASK = Default Then $SMASK = "*"
	If $IRETURN = Default Then $IRETURN = $FLTAR_FILESFOLDERS
	If $IRECUR = Default Then $IRECUR = $FLTAR_NORECUR
	If $ISORT = Default Then $ISORT = $FLTAR_NOSORT
	If $IRETURNPATH = Default Then $IRETURNPATH = $FLTAR_RELPATH
	If $IRECUR > 1 Or Not IsInt ( $IRECUR ) Then Return SetError ( 1 , 6 , "" )
	Local $BLONGPATH = False
	If StringLeft ( $SFILEPATH , 4 ) == "\\?\" Then
		$BLONGPATH = True
	EndIf
	Local $SFOLDERSLASH = ""
	If StringRight ( $SFILEPATH , 1 ) = "\" Then
		$SFOLDERSLASH = "\"
	Else
		$SFILEPATH = $SFILEPATH & "\"
	EndIf
	Local $ASFOLDERSEARCHLIST [ 100 ] = [ 1 ]
	$ASFOLDERSEARCHLIST [ 1 ] = $SFILEPATH
	Local $IHIDE_HS = 0 , $SHIDE_HS = ""
	If BitAND ( $IRETURN , $FLTAR_NOHIDDEN ) Then
		$IHIDE_HS += 2
		$SHIDE_HS &= "H"
		$IRETURN -= $FLTAR_NOHIDDEN
	EndIf
	If BitAND ( $IRETURN , $FLTAR_NOSYSTEM ) Then
		$IHIDE_HS += 4
		$SHIDE_HS &= "S"
		$IRETURN -= $FLTAR_NOSYSTEM
	EndIf
	Local $IHIDE_LINK = 0
	If BitAND ( $IRETURN , $FLTAR_NOLINK ) Then
		$IHIDE_LINK = 1024
		$IRETURN -= $FLTAR_NOLINK
	EndIf
	Local $IMAXLEVEL = 0
	If $IRECUR < 0 Then
		StringReplace ( $SFILEPATH , "\" , "" , 0 , $STR_NOCASESENSEBASIC )
		$IMAXLEVEL = @extended - $IRECUR
	EndIf
	Local $SEXCLUDE_LIST = "" , $SEXCLUDE_LIST_FOLDER = "" , $SINCLUDE_LIST = "*"
	Local $AMASKSPLIT = StringSplit ( $SMASK , "|" )
	Switch $AMASKSPLIT [ 0 ]
	Case 3
		$SEXCLUDE_LIST_FOLDER = $AMASKSPLIT [ 3 ]
		ContinueCase
	Case 2
		$SEXCLUDE_LIST = $AMASKSPLIT [ 2 ]
		ContinueCase
	Case 1
		$SINCLUDE_LIST = $AMASKSPLIT [ 1 ]
	EndSwitch
	Local $SINCLUDE_FILE_MASK = ".+"
	If $SINCLUDE_LIST <> "*" Then
		If Not __FLTAR_LISTTOMASK ( $SINCLUDE_FILE_MASK , $SINCLUDE_LIST ) Then Return SetError ( 1 , 2 , "" )
	EndIf
	Local $SINCLUDE_FOLDER_MASK = ".+"
	Switch $IRETURN
	Case 0
		Switch $IRECUR
		Case 0
			$SINCLUDE_FOLDER_MASK = $SINCLUDE_FILE_MASK
		EndSwitch
	Case 2
		$SINCLUDE_FOLDER_MASK = $SINCLUDE_FILE_MASK
	EndSwitch
	Local $SEXCLUDE_FILE_MASK = ":"
	If $SEXCLUDE_LIST <> "" Then
		If Not __FLTAR_LISTTOMASK ( $SEXCLUDE_FILE_MASK , $SEXCLUDE_LIST ) Then Return SetError ( 1 , 3 , "" )
	EndIf
	Local $SEXCLUDE_FOLDER_MASK = ":"
	If $IRECUR Then
		If $SEXCLUDE_LIST_FOLDER Then
			If Not __FLTAR_LISTTOMASK ( $SEXCLUDE_FOLDER_MASK , $SEXCLUDE_LIST_FOLDER ) Then Return SetError ( 1 , 4 , "" )
		EndIf
		If $IRETURN = 2 Then
			$SEXCLUDE_FOLDER_MASK = $SEXCLUDE_FILE_MASK
		EndIf
	Else
		$SEXCLUDE_FOLDER_MASK = $SEXCLUDE_FILE_MASK
	EndIf
	If Not ( $IRETURN = 0 Or $IRETURN = 1 Or $IRETURN = 2 ) Then Return SetError ( 1 , 5 , "" )
	If Not ( $ISORT = 0 Or $ISORT = 1 Or $ISORT = 2 ) Then Return SetError ( 1 , 7 , "" )
	If Not ( $IRETURNPATH = 0 Or $IRETURNPATH = 1 Or $IRETURNPATH = 2 ) Then Return SetError ( 1 , 8 , "" )
	If $IHIDE_LINK Then
		Local $TFILE_DATA = DllStructCreate ( $TAGWIN32_FIND_DATA )
		Local $HDLL = DllOpen ( "kernel32.dll" ) , $ADLL_RET
	EndIf
	Local $ASRETURNLIST [ 100 ] = [ 0 ]
	Local $ASFILEMATCHLIST = $ASRETURNLIST , $ASROOTFILEMATCHLIST = $ASRETURNLIST , $ASFOLDERMATCHLIST = $ASRETURNLIST
	Local $BFOLDER = False , $HSEARCH = 0 , $SCURRENTPATH = "" , $SNAME = "" , $SRETPATH = ""
	Local $IATTRIBS = 0 , $SATTRIBS = ""
	Local $ASFOLDERFILESECTIONLIST [ 100 ] [ 2 ] = [ [ 0 , 0 ] ]
	While $ASFOLDERSEARCHLIST [ 0 ] > 0
		$SCURRENTPATH = $ASFOLDERSEARCHLIST [ $ASFOLDERSEARCHLIST [ 0 ] ]
		$ASFOLDERSEARCHLIST [ 0 ] -= 1
		Switch $IRETURNPATH
		Case 1
			$SRETPATH = StringReplace ( $SCURRENTPATH , $SFILEPATH , "" )
		Case 2
			If $BLONGPATH Then
				$SRETPATH = StringTrimLeft ( $SCURRENTPATH , 4 )
			Else
				$SRETPATH = $SCURRENTPATH
			EndIf
		EndSwitch
		If $IHIDE_LINK Then
			$ADLL_RET = DllCall ( $HDLL , "handle" , "FindFirstFileW" , "wstr" , $SCURRENTPATH & "*" , "struct*" , $TFILE_DATA )
			If @error Or Not $ADLL_RET [ 0 ] Then
				ContinueLoop
			EndIf
			$HSEARCH = $ADLL_RET [ 0 ]
		Else
			$HSEARCH = FileFindFirstFile ( $SCURRENTPATH & "*" )
			If $HSEARCH = + 4294967295 Then
				ContinueLoop
			EndIf
		EndIf
		If $IRETURN = 0 And $ISORT And $IRETURNPATH Then
			__FLTAR_ADDTOLIST ( $ASFOLDERFILESECTIONLIST , $SRETPATH , $ASFILEMATCHLIST [ 0 ] + 1 )
		EndIf
		$SATTRIBS = ""
		While 1
			If $IHIDE_LINK Then
				$ADLL_RET = DllCall ( $HDLL , "int" , "FindNextFileW" , "handle" , $HSEARCH , "struct*" , $TFILE_DATA )
				If @error Or Not $ADLL_RET [ 0 ] Then
					ExitLoop
				EndIf
				$SNAME = DllStructGetData ( $TFILE_DATA , "FileName" )
				If $SNAME = ".." Or $SNAME = "." Then
					ContinueLoop
				EndIf
				$IATTRIBS = DllStructGetData ( $TFILE_DATA , "FileAttributes" )
				If $IHIDE_HS And BitAND ( $IATTRIBS , $IHIDE_HS ) Then
					ContinueLoop
				EndIf
				If BitAND ( $IATTRIBS , $IHIDE_LINK ) Then
					ContinueLoop
				EndIf
				$BFOLDER = False
				If BitAND ( $IATTRIBS , 16 ) Then
					$BFOLDER = True
				EndIf
			Else
				$BFOLDER = False
				$SNAME = FileFindNextFile ( $HSEARCH , 1 )
				If @error Then
					ExitLoop
				EndIf
				If $SNAME = ".." Or $SNAME = "." Then
					ContinueLoop
				EndIf
				$SATTRIBS = @extended
				If StringInStr ( $SATTRIBS , "D" ) Then
					$BFOLDER = True
				EndIf
				If StringRegExp ( $SATTRIBS , "[" & $SHIDE_HS & "]" ) Then
					ContinueLoop
				EndIf
			EndIf
			If $BFOLDER Then
				Select
				Case $IRECUR < 0
					StringReplace ( $SCURRENTPATH , "\" , "" , 0 , $STR_NOCASESENSEBASIC )
					If @extended < $IMAXLEVEL Then
						ContinueCase
					EndIf
				Case $IRECUR = 1
					If Not StringRegExp ( $SNAME , $SEXCLUDE_FOLDER_MASK ) Then
						__FLTAR_ADDTOLIST ( $ASFOLDERSEARCHLIST , $SCURRENTPATH & $SNAME & "\" )
					EndIf
				EndSelect
			EndIf
			If $ISORT Then
				If $BFOLDER Then
					If StringRegExp ( $SNAME , $SINCLUDE_FOLDER_MASK ) And Not StringRegExp ( $SNAME , $SEXCLUDE_FOLDER_MASK ) Then
						__FLTAR_ADDTOLIST ( $ASFOLDERMATCHLIST , $SRETPATH & $SNAME & $SFOLDERSLASH )
					EndIf
				Else
					If StringRegExp ( $SNAME , $SINCLUDE_FILE_MASK ) And Not StringRegExp ( $SNAME , $SEXCLUDE_FILE_MASK ) Then
						If $SCURRENTPATH = $SFILEPATH Then
							__FLTAR_ADDTOLIST ( $ASROOTFILEMATCHLIST , $SRETPATH & $SNAME )
						Else
							__FLTAR_ADDTOLIST ( $ASFILEMATCHLIST , $SRETPATH & $SNAME )
						EndIf
					EndIf
				EndIf
			Else
				If $BFOLDER Then
					If $IRETURN <> 1 And StringRegExp ( $SNAME , $SINCLUDE_FOLDER_MASK ) And Not StringRegExp ( $SNAME , $SEXCLUDE_FOLDER_MASK ) Then
						__FLTAR_ADDTOLIST ( $ASRETURNLIST , $SRETPATH & $SNAME & $SFOLDERSLASH )
					EndIf
				Else
					If $IRETURN <> 2 And StringRegExp ( $SNAME , $SINCLUDE_FILE_MASK ) And Not StringRegExp ( $SNAME , $SEXCLUDE_FILE_MASK ) Then
						__FLTAR_ADDTOLIST ( $ASRETURNLIST , $SRETPATH & $SNAME )
					EndIf
				EndIf
			EndIf
		WEnd
		If $IHIDE_LINK Then
			DllCall ( $HDLL , "int" , "FindClose" , "ptr" , $HSEARCH )
		Else
			FileClose ( $HSEARCH )
		EndIf
	WEnd
	If $IHIDE_LINK Then
		DllClose ( $HDLL )
	EndIf
	If $ISORT Then
		Switch $IRETURN
		Case 2
			If $ASFOLDERMATCHLIST [ 0 ] = 0 Then Return SetError ( 1 , 9 , "" )
			ReDim $ASFOLDERMATCHLIST [ $ASFOLDERMATCHLIST [ 0 ] + 1 ]
			$ASRETURNLIST = $ASFOLDERMATCHLIST
			__ARRAYDUALPIVOTSORT ( $ASRETURNLIST , 1 , $ASRETURNLIST [ 0 ] )
		Case 1
			If $ASROOTFILEMATCHLIST [ 0 ] = 0 And $ASFILEMATCHLIST [ 0 ] = 0 Then Return SetError ( 1 , 9 , "" )
			If $IRETURNPATH = 0 Then
				__FLTAR_ADDFILELISTS ( $ASRETURNLIST , $ASROOTFILEMATCHLIST , $ASFILEMATCHLIST )
				__ARRAYDUALPIVOTSORT ( $ASRETURNLIST , 1 , $ASRETURNLIST [ 0 ] )
			Else
				__FLTAR_ADDFILELISTS ( $ASRETURNLIST , $ASROOTFILEMATCHLIST , $ASFILEMATCHLIST , 1 )
			EndIf
		Case 0
			If $ASROOTFILEMATCHLIST [ 0 ] = 0 And $ASFOLDERMATCHLIST [ 0 ] = 0 Then Return SetError ( 1 , 9 , "" )
			If $IRETURNPATH = 0 Then
				__FLTAR_ADDFILELISTS ( $ASRETURNLIST , $ASROOTFILEMATCHLIST , $ASFILEMATCHLIST )
				$ASRETURNLIST [ 0 ] += $ASFOLDERMATCHLIST [ 0 ]
				ReDim $ASFOLDERMATCHLIST [ $ASFOLDERMATCHLIST [ 0 ] + 1 ]
				_ARRAYCONCATENATE ( $ASRETURNLIST , $ASFOLDERMATCHLIST , 1 )
				__ARRAYDUALPIVOTSORT ( $ASRETURNLIST , 1 , $ASRETURNLIST [ 0 ] )
			Else
				Local $ASRETURNLIST [ $ASFILEMATCHLIST [ 0 ] + $ASROOTFILEMATCHLIST [ 0 ] + $ASFOLDERMATCHLIST [ 0 ] + 1 ]
				$ASRETURNLIST [ 0 ] = $ASFILEMATCHLIST [ 0 ] + $ASROOTFILEMATCHLIST [ 0 ] + $ASFOLDERMATCHLIST [ 0 ]
				__ARRAYDUALPIVOTSORT ( $ASROOTFILEMATCHLIST , 1 , $ASROOTFILEMATCHLIST [ 0 ] )
				For $I = 1 To $ASROOTFILEMATCHLIST [ 0 ]
					$ASRETURNLIST [ $I ] = $ASROOTFILEMATCHLIST [ $I ]
				Next
				Local $INEXTINSERTIONINDEX = $ASROOTFILEMATCHLIST [ 0 ] + 1
				__ARRAYDUALPIVOTSORT ( $ASFOLDERMATCHLIST , 1 , $ASFOLDERMATCHLIST [ 0 ] )
				Local $SFOLDERTOFIND = ""
				For $I = 1 To $ASFOLDERMATCHLIST [ 0 ]
					$ASRETURNLIST [ $INEXTINSERTIONINDEX ] = $ASFOLDERMATCHLIST [ $I ]
					$INEXTINSERTIONINDEX += 1
					If $SFOLDERSLASH Then
						$SFOLDERTOFIND = $ASFOLDERMATCHLIST [ $I ]
					Else
						$SFOLDERTOFIND = $ASFOLDERMATCHLIST [ $I ] & "\"
					EndIf
					Local $IFILESECTIONENDINDEX = 0 , $IFILESECTIONSTARTINDEX = 0
					For $J = 1 To $ASFOLDERFILESECTIONLIST [ 0 ] [ 0 ]
						If $SFOLDERTOFIND = $ASFOLDERFILESECTIONLIST [ $J ] [ 0 ] Then
							$IFILESECTIONSTARTINDEX = $ASFOLDERFILESECTIONLIST [ $J ] [ 1 ]
							If $J = $ASFOLDERFILESECTIONLIST [ 0 ] [ 0 ] Then
								$IFILESECTIONENDINDEX = $ASFILEMATCHLIST [ 0 ]
							Else
								$IFILESECTIONENDINDEX = $ASFOLDERFILESECTIONLIST [ $J + 1 ] [ 1 ] + 4294967295
							EndIf
							If $ISORT = 1 Then
								__ARRAYDUALPIVOTSORT ( $ASFILEMATCHLIST , $IFILESECTIONSTARTINDEX , $IFILESECTIONENDINDEX )
							EndIf
							For $K = $IFILESECTIONSTARTINDEX To $IFILESECTIONENDINDEX
								$ASRETURNLIST [ $INEXTINSERTIONINDEX ] = $ASFILEMATCHLIST [ $K ]
								$INEXTINSERTIONINDEX += 1
							Next
							ExitLoop
						EndIf
					Next
				Next
			EndIf
		EndSwitch
	Else
		If $ASRETURNLIST [ 0 ] = 0 Then Return SetError ( 1 , 9 , "" )
		ReDim $ASRETURNLIST [ $ASRETURNLIST [ 0 ] + 1 ]
	EndIf
	Return $ASRETURNLIST
EndFunc
Func __FLTAR_ADDFILELISTS ( ByRef $ASTARGET , $ASSOURCE_1 , $ASSOURCE_2 , $ISORT = 0 )
	ReDim $ASSOURCE_1 [ $ASSOURCE_1 [ 0 ] + 1 ]
	If $ISORT = 1 Then __ARRAYDUALPIVOTSORT ( $ASSOURCE_1 , 1 , $ASSOURCE_1 [ 0 ] )
	$ASTARGET = $ASSOURCE_1
	$ASTARGET [ 0 ] += $ASSOURCE_2 [ 0 ]
	ReDim $ASSOURCE_2 [ $ASSOURCE_2 [ 0 ] + 1 ]
	If $ISORT = 1 Then __ARRAYDUALPIVOTSORT ( $ASSOURCE_2 , 1 , $ASSOURCE_2 [ 0 ] )
	_ARRAYCONCATENATE ( $ASTARGET , $ASSOURCE_2 , 1 )
EndFunc
Func __FLTAR_ADDTOLIST ( ByRef $ALIST , $VVALUE_0 , $VVALUE_1 = + 4294967295 )
	If $VVALUE_1 = + 4294967295 Then
		$ALIST [ 0 ] += 1
		If UBound ( $ALIST ) <= $ALIST [ 0 ] Then ReDim $ALIST [ UBound ( $ALIST ) * 2 ]
		$ALIST [ $ALIST [ 0 ] ] = $VVALUE_0
	Else
		$ALIST [ 0 ] [ 0 ] += 1
		If UBound ( $ALIST ) <= $ALIST [ 0 ] [ 0 ] Then ReDim $ALIST [ UBound ( $ALIST ) * 2 ] [ 2 ]
		$ALIST [ $ALIST [ 0 ] [ 0 ] ] [ 0 ] = $VVALUE_0
		$ALIST [ $ALIST [ 0 ] [ 0 ] ] [ 1 ] = $VVALUE_1
	EndIf
EndFunc
Func __FLTAR_LISTTOMASK ( ByRef $SMASK , $SLIST )
	If StringRegExp ( $SLIST , "\\|/|:|\<|\>|\|" ) Then Return 0
	$SLIST = StringReplace ( StringStripWS ( StringRegExpReplace ( $SLIST , "\s*;\s*" , ";" ) , BitOR ( $STR_STRIPLEADING , $STR_STRIPTRAILING ) ) , ";" , "|" )
	$SLIST = StringReplace ( StringReplace ( StringRegExpReplace ( $SLIST , "[][$^.{}()+\-]" , "\\$0" ) , "?" , "." ) , "*" , ".*?" )
	$SMASK = "(?i)^(" & $SLIST & ")\z"
	Return 1
EndFunc
Func _TEMPFILE ( $SDIRECTORYNAME = @TempDir , $SFILEPREFIX = "~" , $SFILEEXTENSION = ".tmp" , $IRANDOMLENGTH = 7 )
	If $IRANDOMLENGTH = Default Or $IRANDOMLENGTH <= 0 Then $IRANDOMLENGTH = 7
	If $SDIRECTORYNAME = Default Or ( Not FileExists ( $SDIRECTORYNAME ) ) Then $SDIRECTORYNAME = @TempDir
	If $SFILEEXTENSION = Default Then $SFILEEXTENSION = ".tmp"
	If $SFILEPREFIX = Default Then $SFILEPREFIX = "~"
	If Not FileExists ( $SDIRECTORYNAME ) Then $SDIRECTORYNAME = @ScriptDir
	$SDIRECTORYNAME = StringRegExpReplace ( $SDIRECTORYNAME , "[\\/]+$" , "" )
	$SFILEEXTENSION = StringRegExpReplace ( $SFILEEXTENSION , "^\.+" , "" )
	$SFILEPREFIX = StringRegExpReplace ( $SFILEPREFIX , "[\\/:*?""<>|]" , "" )
	Local $STEMPNAME = ""
	Do
		$STEMPNAME = ""
		While StringLen ( $STEMPNAME ) < $IRANDOMLENGTH
			$STEMPNAME &= Chr ( Random ( 97 , 122 , 1 ) )
		WEnd
		$STEMPNAME = $SDIRECTORYNAME & "\" & $SFILEPREFIX & $STEMPNAME & "." & $SFILEEXTENSION
	Until Not FileExists ( $STEMPNAME )
	Return $STEMPNAME
EndFunc
Global Const $GUI_EVENT_CLOSE = + 4294967293
Global Const $GUI_EVENT_RESTORE = + 4294967291
Global Const $GUI_EVENT_MAXIMIZE = + 4294967290
Global Const $GUI_EVENT_PRIMARYDOWN = + 4294967289
Global Const $GUI_EVENT_RESIZED = + 4294967284
Global Const $GUI_RUNDEFMSG = "GUI_RUNDEFMSG"
Global Const $GUI_CHECKED = 1
Global Const $GUI_UNCHECKED = 4
Global Const $GUI_SHOW = 16
Global Const $GUI_HIDE = 32
Global Const $GUI_ENABLE = 64
Global Const $GUI_DISABLE = 128
Global Const $GUI_FOCUS = 256
Global Const $GUI_DOCKAUTO = 1
Global Const $GUI_DOCKLEFT = 2
Global Const $GUI_DOCKRIGHT = 4
Global Const $GUI_DOCKTOP = 32
Global Const $GUI_DOCKVCENTER = 128
Global Const $GUI_DOCKWIDTH = 256
Global Const $GUI_DOCKSIZE = 768
Global Const $GUI_BKCOLOR_TRANSPARENT = + 4294967294
Func _SENDMESSAGE ( $HWND , $IMSG , $WPARAM = 0 , $LPARAM = 0 , $IRETURN = 0 , $WPARAMTYPE = "wparam" , $LPARAMTYPE = "lparam" , $SRETURNTYPE = "lresult" )
	Local $ACALL = DllCall ( "user32.dll" , $SRETURNTYPE , "SendMessageW" , "hwnd" , $HWND , "uint" , $IMSG , $WPARAMTYPE , $WPARAM , $LPARAMTYPE , $LPARAM )
	If @error Then Return SetError ( @error , @extended , "" )
	If $IRETURN >= 0 And $IRETURN <= 4 Then Return $ACALL [ $IRETURN ]
	Return $ACALL
EndFunc
Global Const $GWL_STYLE = 4294967280
Func _WINAPI_CREATEWINDOWEX ( $IEXSTYLE , $SCLASS , $SNAME , $ISTYLE , $IX , $IY , $IWIDTH , $IHEIGHT , $HPARENT , $HMENU = 0 , $HINSTANCE = 0 , $PPARAM = 0 )
	If $HINSTANCE = 0 Then $HINSTANCE = _WINAPI_GETMODULEHANDLE ( "" )
	Local $ACALL = DllCall ( "user32.dll" , "hwnd" , "CreateWindowExW" , "dword" , $IEXSTYLE , "wstr" , $SCLASS , "wstr" , $SNAME , "dword" , $ISTYLE , "int" , $IX , "int" , $IY , "int" , $IWIDTH , "int" , $IHEIGHT , "hwnd" , $HPARENT , "handle" , $HMENU , "handle" , $HINSTANCE , "struct*" , $PPARAM )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func _WINAPI_ENABLEWINDOW ( $HWND , $BENABLE = True )
	Local $ACALL = DllCall ( "user32.dll" , "bool" , "EnableWindow" , "hwnd" , $HWND , "bool" , $BENABLE )
	If @error Then Return SetError ( @error , @extended , False )
	Return $ACALL [ 0 ]
EndFunc
Func _WINAPI_GETCLASSNAME ( $HWND )
	If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
	Local $ACALL = DllCall ( "user32.dll" , "int" , "GetClassNameW" , "hwnd" , $HWND , "wstr" , "" , "int" , 4096 )
	If @error Or Not $ACALL [ 0 ] Then Return SetError ( @error , @extended , "" )
	Return SetExtended ( $ACALL [ 0 ] , $ACALL [ 2 ] )
EndFunc
Func _WINAPI_GETWINDOWLONG ( $HWND , $IINDEX )
	Local $SFUNCNAME = "GetWindowLongW"
	If @AutoItX64 Then $SFUNCNAME = "GetWindowLongPtrW"
	Local $ACALL = DllCall ( "user32.dll" , "long_ptr" , $SFUNCNAME , "hwnd" , $HWND , "int" , $IINDEX )
	If @error Or Not $ACALL [ 0 ] Then Return SetError ( @error + 10 , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func _WINAPI_INVALIDATERECT ( $HWND , $TRECT = 0 , $BERASE = True )
	If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
	Local $ACALL = DllCall ( "user32.dll" , "bool" , "InvalidateRect" , "hwnd" , $HWND , "struct*" , $TRECT , "bool" , $BERASE )
	If @error Then Return SetError ( @error , @extended , False )
	Return $ACALL [ 0 ]
EndFunc
Func _WINAPI_ISCLASSNAME ( $HWND , $SCLASSNAME )
	Local $SSEPARATOR = Opt ( "GUIDataSeparatorChar" )
	Local $ACLASSNAME = StringSplit ( $SCLASSNAME , $SSEPARATOR )
	If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
	Local $SCLASSCHECK = _WINAPI_GETCLASSNAME ( $HWND )
	For $X = 1 To UBound ( $ACLASSNAME ) + 4294967295
		If StringUpper ( StringMid ( $SCLASSCHECK , 1 , StringLen ( $ACLASSNAME [ $X ] ) ) ) = StringUpper ( $ACLASSNAME [ $X ] ) Then Return True
	Next
	Return False
EndFunc
Func _WINAPI_ISWINDOW ( $HWND )
	Local $ACALL = DllCall ( "user32.dll" , "bool" , "IsWindow" , "hwnd" , $HWND )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func _WINAPI_SETFOCUS ( $HWND )
	Local $ACALL = DllCall ( "user32.dll" , "hwnd" , "SetFocus" , "hwnd" , $HWND )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Global Const $__GUICTRL_IDS_OFFSET = 2
Global Const $__GUICTRL_ID_MAX_WIN = 16
Global Const $__GUICTRL_STARTID = 10000
Global Const $__GUICTRL_ID_MAX_IDS = 65535 - $__GUICTRL_STARTID
Global Const $__GUICTRLCONSTANT_WS_TABSTOP = 65536
Global Const $__GUICTRLCONSTANT_WS_VISIBLE = 268435456
Global Const $__GUICTRLCONSTANT_WS_CHILD = 1073741824
Global Const $__GUICTRLCONSTANT_WS_EX_CLIENTEDGE = 512
Global $__G_HGUICTRL_LASTWND
Global $__G_AGUICTRL_IDS_USED [ $__GUICTRL_ID_MAX_WIN ] [ $__GUICTRL_ID_MAX_IDS + $__GUICTRL_IDS_OFFSET + 1 ]
Func __GUICTRL_SENDMSG ( $HWND , $IMSG , $IINDEX , ByRef $TITEM , $TBUFFER = 0 , $BRETITEM = False , $IELEMENT = + 4294967295 , $BRETBUFFER = False , $IELEMENTMAX = $IELEMENT )
	If $IELEMENT > 0 Then
		DllStructSetData ( $TITEM , $IELEMENT , DllStructGetPtr ( $TBUFFER ) )
		If $IELEMENT = $IELEMENTMAX Then DllStructSetData ( $TITEM , $IELEMENT + 1 , DllStructGetSize ( $TBUFFER ) )
	EndIf
	Local $IRET
	If IsHWnd ( $HWND ) Then
		If ( $HWND = $__G_HGUICTRL_LASTWND ) Or ( DllCall ( "user32.dll" , "dword" , "GetWindowThreadProcessId" , "hwnd" , $HWND , "dword*" , 0 ) [ 2 ] = @AutoItPID ) Then
			$__G_HGUICTRL_LASTWND = $HWND
			$IRET = DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HWND , "uint" , $IMSG , "wparam" , $IINDEX , "struct*" , $TITEM ) [ 0 ]
		Else
			Local $IITEM = Ceiling ( DllStructGetSize ( $TITEM ) / 16 ) * 16
			Local $TMEMMAP , $PTEXT
			Local $IBUFFER = 0
			If ( $IELEMENT > 0 ) Or ( $IELEMENTMAX = 0 ) Then $IBUFFER = DllStructGetSize ( $TBUFFER )
			Local $PMEMORY = _MEMINIT ( $HWND , $IITEM + $IBUFFER , $TMEMMAP )
			If $IBUFFER Then
				$PTEXT = $PMEMORY + $IITEM
				If $IELEMENTMAX Then
					DllStructSetData ( $TITEM , $IELEMENT , $PTEXT )
				Else
					$IINDEX = $PTEXT
				EndIf
				_MEMWRITE ( $TMEMMAP , $TBUFFER , $PTEXT , $IBUFFER )
			EndIf
			_MEMWRITE ( $TMEMMAP , $TITEM , $PMEMORY , $IITEM )
			$IRET = DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HWND , "uint" , $IMSG , "wparam" , $IINDEX , "ptr" , $PMEMORY ) [ 0 ]
			If $IBUFFER And $BRETBUFFER Then
				_MEMREAD ( $TMEMMAP , $PTEXT , $TBUFFER , $IBUFFER )
			EndIf
			If $BRETITEM Then _MEMREAD ( $TMEMMAP , $PMEMORY , $TITEM , $IITEM )
			_MEMFREE ( $TMEMMAP )
		EndIf
	Else
		$IRET = GUICtrlSendMsg ( $HWND , $IMSG , $IINDEX , DllStructGetPtr ( $TITEM ) )
	EndIf
	Return $IRET
EndFunc
Func __GUICTRL_SENDMSG_INIT ( $HWND , $IMSG , $IINDEX , ByRef $TITEM , $TBUFFER = 0 , $BRETITEM = False , $IELEMENT = + 4294967295 , $BRETBUFFER = False , $IELEMENTMAX = $IELEMENT )
	#forceref $iMsg, $iIndex, $bRetItem, $bRetBuffer
	DllStructSetData ( $TITEM , $IELEMENT , DllStructGetPtr ( $TBUFFER ) )
	If $IELEMENT = $IELEMENTMAX Then DllStructSetData ( $TITEM , $IELEMENT + 1 , DllStructGetSize ( $TBUFFER ) )
	Local $PFUNC
	If IsHWnd ( $HWND ) Then
		If ( $HWND = $__G_HGUICTRL_LASTWND ) Or DllCall ( "user32.dll" , "dword" , "GetWindowThreadProcessId" , "hwnd" , $HWND , "dword*" , 0 ) [ 2 ] = @AutoItPID Then
			$__G_HGUICTRL_LASTWND = $HWND
			$PFUNC = __GUICTRL_SENDMSG_INPROCESS
			SetExtended ( 1 )
		Else
			$PFUNC = __GUICTRL_SENDMSG_OUTPROCESS
			SetExtended ( 2 )
		EndIf
	Else
		$PFUNC = __GUICTRL_SENDMSG_INTERNAL
		SetExtended ( 3 )
	EndIf
	Return $PFUNC
EndFunc
Func __GUICTRL_SENDMSG_INPROCESS ( $HWND , $IMSG , $IINDEX , ByRef $TITEM , $TBUFFER = 0 , $BRETITEM = False , $IELEMENT = + 4294967295 , $BRETBUFFER = False , $IELEMENTMAX = $IELEMENT )
	#forceref $tBuffer, $bRetItem, $bRetBuffer, $iElementMax
	Return DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HWND , "uint" , $IMSG , "wparam" , $IINDEX , "struct*" , $TITEM ) [ 0 ]
EndFunc
Func __GUICTRL_SENDMSG_OUTPROCESS ( $HWND , $IMSG , $IINDEX , ByRef $TITEM , $TBUFFER = 0 , $BRETITEM = False , $IELEMENT = + 4294967295 , $BRETBUFFER = False , $IELEMENTMAX = $IELEMENT )
	Local $IITEM = DllStructGetSize ( $TITEM )
	Local $TMEMMAP , $PTEXT
	Local $IBUFFER = 0
	If ( $IELEMENT > 0 ) Or ( $IELEMENTMAX = 0 ) Then $IBUFFER = DllStructGetSize ( $TBUFFER )
	Local $PMEMORY = _MEMINIT ( $HWND , $IITEM + $IBUFFER , $TMEMMAP )
	If $IBUFFER Then
		$PTEXT = $PMEMORY + $IITEM
		If $IELEMENTMAX Then
			DllStructSetData ( $TITEM , $IELEMENT , $PTEXT )
		Else
			$IINDEX = $PTEXT
		EndIf
		_MEMWRITE ( $TMEMMAP , $TBUFFER , $PTEXT , $IBUFFER )
	EndIf
	_MEMWRITE ( $TMEMMAP , $TITEM , $PMEMORY , $IITEM )
	Local $IRET = DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HWND , "uint" , $IMSG , "wparam" , $IINDEX , "ptr" , $PMEMORY ) [ 0 ]
	If $IBUFFER And $BRETBUFFER Then _MEMREAD ( $TMEMMAP , $PTEXT , $TBUFFER , $IBUFFER )
	If $BRETITEM Then _MEMREAD ( $TMEMMAP , $PMEMORY , $TITEM , $IITEM )
	_MEMFREE ( $TMEMMAP )
	Return $IRET
EndFunc
Func __GUICTRL_SENDMSG_INTERNAL ( $HWND , $IMSG , $IINDEX , ByRef $TITEM , $TBUFFER = 0 , $BRETITEM = False , $IELEMENT = + 4294967295 , $BRETBUFFER = False , $IELEMENTMAX = $IELEMENT )
	#forceref $tBuffer, $bRetItem, $bRetBuffer, $iElementMax
	Return GUICtrlSendMsg ( $HWND , $IMSG , $IINDEX , DllStructGetPtr ( $TITEM ) )
EndFunc
Func __GUICTRL_GETNEXTGLOBALID ( $HWND )
	If DllCall ( "user32.dll" , "dword" , "GetWindowThreadProcessId" , "hwnd" , $HWND , "dword*" , 0 ) [ 2 ] <> @AutoItPID Then
		Return SetError ( 4 , 0 , 0 )
	EndIf
	Local $NCTRLID , $IUSEDINDEX = + 4294967295 , $BALLUSED = True
	If Not WinExists ( $HWND ) Then Return SetError ( 2 , + 4294967295 , 0 )
	For $IINDEX = 0 To $__GUICTRL_ID_MAX_WIN + 4294967295
		If $__G_AGUICTRL_IDS_USED [ $IINDEX ] [ 0 ] <> 0 Then
			If Not WinExists ( $__G_AGUICTRL_IDS_USED [ $IINDEX ] [ 0 ] ) Then
				For $X = 0 To UBound ( $__G_AGUICTRL_IDS_USED , 2 ) + 4294967295
					$__G_AGUICTRL_IDS_USED [ $IINDEX ] [ $X ] = 0
				Next
				$__G_AGUICTRL_IDS_USED [ $IINDEX ] [ 1 ] = $__GUICTRL_STARTID
				$BALLUSED = False
			EndIf
		EndIf
	Next
	For $IINDEX = 0 To $__GUICTRL_ID_MAX_WIN + 4294967295
		If $__G_AGUICTRL_IDS_USED [ $IINDEX ] [ 0 ] = $HWND Then
			$IUSEDINDEX = $IINDEX
			ExitLoop
		EndIf
	Next
	If $IUSEDINDEX = + 4294967295 Then
		For $IINDEX = 0 To $__GUICTRL_ID_MAX_WIN + 4294967295
			If $__G_AGUICTRL_IDS_USED [ $IINDEX ] [ 0 ] = 0 Then
				$__G_AGUICTRL_IDS_USED [ $IINDEX ] [ 0 ] = $HWND
				$__G_AGUICTRL_IDS_USED [ $IINDEX ] [ 1 ] = $__GUICTRL_STARTID
				$BALLUSED = False
				$IUSEDINDEX = $IINDEX
				ExitLoop
			EndIf
		Next
	EndIf
	If $IUSEDINDEX = + 4294967295 And $BALLUSED Then Return SetError ( 16 , 0 , 0 )
	If $__G_AGUICTRL_IDS_USED [ $IUSEDINDEX ] [ 1 ] = ( $__GUICTRL_STARTID + $__GUICTRL_ID_MAX_IDS ) Then
		For $IIDINDEX = $__GUICTRL_IDS_OFFSET To UBound ( $__G_AGUICTRL_IDS_USED , 2 ) + 4294967295
			If $__G_AGUICTRL_IDS_USED [ $IUSEDINDEX ] [ $IIDINDEX ] = 0 Then
				$NCTRLID = ( $IIDINDEX - $__GUICTRL_IDS_OFFSET ) + $__GUICTRL_STARTID
				$__G_AGUICTRL_IDS_USED [ $IUSEDINDEX ] [ $IIDINDEX ] = $NCTRLID
				Return $NCTRLID
			EndIf
		Next
		Return SetError ( 8 , $__GUICTRL_ID_MAX_IDS , 0 )
	EndIf
	$NCTRLID = $__G_AGUICTRL_IDS_USED [ $IUSEDINDEX ] [ 1 ]
	$__G_AGUICTRL_IDS_USED [ $IUSEDINDEX ] [ 1 ] += 1
	$__G_AGUICTRL_IDS_USED [ $IUSEDINDEX ] [ ( $NCTRLID - $__GUICTRL_STARTID ) + $__GUICTRL_IDS_OFFSET ] = $NCTRLID
	Return $NCTRLID
EndFunc
Global Const $CP_ACP = 0
Func _WINAPI_MULTIBYTETOWIDECHAR ( $VTEXT , $ICODEPAGE = $CP_ACP , $IFLAGS = 0 , $BRETSTRING = False )
	Local $STEXTTYPE = ""
	If IsString ( $VTEXT ) Then $STEXTTYPE = "str"
	If ( IsDllStruct ( $VTEXT ) Or IsPtr ( $VTEXT ) ) Then $STEXTTYPE = "struct*"
	If $STEXTTYPE = "" Then Return SetError ( 1 , 0 , 0 )
	Local $ITEXTLEN = IsDllStruct ( $VTEXT ) ? DllStructGetSize ( $VTEXT ) : + 4294967295
	Local $ACALL = DllCall ( "kernel32.dll" , "int" , "MultiByteToWideChar" , "uint" , $ICODEPAGE , "dword" , $IFLAGS , $STEXTTYPE , $VTEXT , "int" , $ITEXTLEN , "ptr" , 0 , "int" , 0 )
	If @error Or Not $ACALL [ 0 ] Then Return SetError ( @error + 10 , @extended , 0 )
	Local $IOUT = $ACALL [ 0 ]
	Local $TOUT = DllStructCreate ( "wchar[" & $IOUT & "]" )
	$ACALL = DllCall ( "kernel32.dll" , "int" , "MultiByteToWideChar" , "uint" , $ICODEPAGE , "dword" , $IFLAGS , $STEXTTYPE , $VTEXT , "int" , $ITEXTLEN , "struct*" , $TOUT , "int" , $IOUT )
	If @error Or Not $ACALL [ 0 ] Then Return SetError ( @error + 20 , @extended , 0 )
	If $BRETSTRING Then Return DllStructGetData ( $TOUT , 1 )
	Return $TOUT
EndFunc
Func _CLIPBOARD_REGISTERFORMAT ( $SFORMAT )
	Local $ACALL = DllCall ( "user32.dll" , "uint" , "RegisterClipboardFormatW" , "wstr" , $SFORMAT )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Global Const $__RICHEDITCONSTANT_WM_USER = 1024
Global Const $EM_GETTEXTEX = $__RICHEDITCONSTANT_WM_USER + 94
Global Const $EM_GETTEXTLENGTHEX = $__RICHEDITCONSTANT_WM_USER + 95
Global Const $EM_HIDESELECTION = $__RICHEDITCONSTANT_WM_USER + 63
Global Const $EM_SETBKGNDCOLOR = $__RICHEDITCONSTANT_WM_USER + 67
Global Const $EM_SETCHARFORMAT = $__RICHEDITCONSTANT_WM_USER + 68
Global Const $EM_SETTEXTEX = $__RICHEDITCONSTANT_WM_USER + 97
Global Const $ST_DEFAULT = 0
Global Const $ST_SELECTION = 2
Global Const $GT_USECRLF = 1
Global Const $GTL_CLOSE = 4
Global Const $GTL_DEFAULT = 0
Global Const $GTL_NUMBYTES = 16
Global Const $GTL_PRECISE = 2
Global Const $GTL_USECRLF = 1
Global Const $CFM_CHARSET = 134217728
Global Const $CFM_COLOR = 1073741824
Global Const $CFM_FACE = 536870912
Global Const $CFM_LCID = 33554432
Global Const $CFM_SIZE = 2147483648
Global Const $CFE_AUTOCOLOR = $CFM_COLOR
Global Const $SCF_SELECTION = 1
Global Const $LF_FACESIZE = 32
Global $__G_SRTFCLASSNAME , $__G_SRTFVERSION , $__G_IRTFTWIPSPESPACEUNIT = 1440
Global $__G_SGRE_CF_RTF , $__G_SGRE_CF_RETEXTOBJ
Global $__G_PGRC_STREAMFROMFILECALLBACK = DllCallbackRegister ( "__GCR_StreamFromFileCallback" , "dword" , "long_ptr;ptr;long;ptr" )
Global $__G_PGRC_STREAMFROMVARCALLBACK = DllCallbackRegister ( "__GCR_StreamFromVarCallback" , "dword" , "long_ptr;ptr;long;ptr" )
Global $__G_PGRC_STREAMTOFILECALLBACK = DllCallbackRegister ( "__GCR_StreamToFileCallback" , "dword" , "long_ptr;ptr;long;ptr" )
Global $__G_PGRC_STREAMTOVARCALLBACK = DllCallbackRegister ( "__GCR_StreamToVarCallback" , "dword" , "long_ptr;ptr;long;ptr" )
Global $__G_PGRC_SSTREAMVAR
Global $__G_TOBJ_RICHCOMOBJECT = DllStructCreate ( "ptr pIntf; dword  Refcount" )
Global $__G_TCALL_RICHCOM , $__G_POBJ_RICHCOM
Global $__G_HLIB_RICHCOM_OLE32 = DllOpen ( "OLE32.DLL" )
Global $__G_PRICHCOM_OBJECT_QUERYINTERFACE = DllCallbackRegister ( "__RichCom_Object_QueryInterface" , "long" , "ptr;dword;dword" )
Global $__G_PRICHCOM_OBJECT_ADDREF = DllCallbackRegister ( "__RichCom_Object_AddRef" , "long" , "ptr" )
Global $__G_PRICHCOM_OBJECT_RELEASE = DllCallbackRegister ( "__RichCom_Object_Release" , "long" , "ptr" )
Global $__G_PRICHCOM_OBJECT_GETNEWSTORAGE = DllCallbackRegister ( "__RichCom_Object_GetNewStorage" , "long" , "ptr;ptr" )
Global $__G_PRICHCOM_OBJECT_GETINPLACECONTEXT = DllCallbackRegister ( "__RichCom_Object_GetInPlaceContext" , "long" , "ptr;dword;dword;dword" )
Global $__G_PRICHCOM_OBJECT_SHOWCONTAINERUI = DllCallbackRegister ( "__RichCom_Object_ShowContainerUI" , "long" , "ptr;long" )
Global $__G_PRICHCOM_OBJECT_QUERYINSERTOBJECT = DllCallbackRegister ( "__RichCom_Object_QueryInsertObject" , "long" , "ptr;dword;ptr;long" )
Global $__G_PRICHCOM_OBJECT_DELETEOBJECT = DllCallbackRegister ( "__RichCom_Object_DeleteObject" , "long" , "ptr;ptr" )
Global $__G_PRICHCOM_OBJECT_QUERYACCEPTDATA = DllCallbackRegister ( "__RichCom_Object_QueryAcceptData" , "long" , "ptr;ptr;dword;dword;dword;ptr" )
Global $__G_PRICHCOM_OBJECT_CONTEXTSENSITIVEHELP = DllCallbackRegister ( "__RichCom_Object_ContextSensitiveHelp" , "long" , "ptr;long" )
Global $__G_PRICHCOM_OBJECT_GETCLIPBOARDDATA = DllCallbackRegister ( "__RichCom_Object_GetClipboardData" , "long" , "ptr;ptr;dword;ptr" )
Global $__G_PRICHCOM_OBJECT_GETDRAGDROPEFFECT = DllCallbackRegister ( "__RichCom_Object_GetDragDropEffect" , "long" , "ptr;dword;dword;dword" )
Global $__G_PRICHCOM_OBJECT_GETCONTEXTMENU = DllCallbackRegister ( "__RichCom_Object_GetContextMenu" , "long" , "ptr;short;ptr;ptr;ptr" )
Global Const $__RICHEDITCONSTANT_WM_SETFONT = 48
Global Const $__RICHEDITCONSTANT_CP_ACP = 0
Global Const $__RICHEDITCONSTANT_CP_UNICODE = 1200
Global Const $_GCR_S_OK = 0
Global Const $_GCR_E_NOTIMPL = 2147500033
Global Const $TAGCHARFORMAT = "struct;uint cbSize;dword dwMask;dword dwEffects;long yHeight;long yOffset;INT crCharColor;" & "byte bCharSet;byte bPitchAndFamily;wchar szFaceName[32];endstruct"
Global Const $TAGCHARFORMAT2 = $TAGCHARFORMAT & ";word wWeight;short sSpacing;INT crBackColor;dword lcid;dword dwReserved;" & "short sStyle;word wKerning;byte bUnderlineType;byte bAnimation;byte bRevAuthor;byte bReserved1"
Global Const $TAGGETTEXTEX = "struct;align 4;dword cb;dword flags;uint codepage;ptr lpDefaultChar;ptr lpbUsedDefChar;endstruct"
Global Const $TAGGETTEXTLENGTHEX = "dword flags;uint codepage"
Global Const $TAGSETTEXTEX = "dword flags;uint codepage"
Func _GUICTRLRICHEDIT_APPENDTEXT ( $HWND , $STEXT )
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , False )
	Local $ILENGTH = _GUICTRLRICHEDIT_GETTEXTLENGTH ( $HWND )
	_GUICTRLRICHEDIT_SETSEL ( $HWND , $ILENGTH , $ILENGTH )
	Local $TSETTEXT = DllStructCreate ( $TAGSETTEXTEX )
	DllStructSetData ( $TSETTEXT , 1 , $ST_SELECTION )
	Local $IRET
	If StringLeft ( $STEXT , 5 ) <> "{\rtf" And StringLeft ( $STEXT , 5 ) <> "{urtf" Then
		DllStructSetData ( $TSETTEXT , 2 , $__RICHEDITCONSTANT_CP_UNICODE )
		$IRET = _SENDMESSAGE ( $HWND , $EM_SETTEXTEX , $TSETTEXT , $STEXT , 0 , "struct*" , "wstr" )
	Else
		DllStructSetData ( $TSETTEXT , 2 , $__RICHEDITCONSTANT_CP_ACP )
		$IRET = _SENDMESSAGE ( $HWND , $EM_SETTEXTEX , $TSETTEXT , $STEXT , 0 , "struct*" , "STR" )
	EndIf
	If Not $IRET Then Return SetError ( 700 , 0 , False )
	Return True
EndFunc
Func _GUICTRLRICHEDIT_CREATE ( $HWND , $STEXT , $ILEFT , $ITOP , $IWIDTH = 150 , $IHEIGHT = 150 , $ISTYLE = + 4294967295 , $IEXSTYLE = + 4294967295 )
	If Not IsHWnd ( $HWND ) Then Return SetError ( 1 , 0 , 0 )
	If Not IsString ( $STEXT ) Then Return SetError ( 2 , 0 , 0 )
	If Not __GCR_ISNUMERIC ( $IWIDTH , ">0,-1" ) Then Return SetError ( 105 , 0 , 0 )
	If Not __GCR_ISNUMERIC ( $IHEIGHT , ">0,-1" ) Then Return SetError ( 106 , 0 , 0 )
	If Not __GCR_ISNUMERIC ( $ISTYLE , ">=0,-1" ) Then Return SetError ( 107 , 0 , 0 )
	If Not __GCR_ISNUMERIC ( $IEXSTYLE , ">=0,-1" ) Then Return SetError ( 108 , 0 , 0 )
	If $IWIDTH = + 4294967295 Then $IWIDTH = 150
	If $IHEIGHT = + 4294967295 Then $IHEIGHT = 150
	If $ISTYLE = + 4294967295 Then $ISTYLE = BitOR ( $ES_WANTRETURN , $ES_MULTILINE )
	If BitAND ( $ISTYLE , $ES_MULTILINE ) <> 0 Then $ISTYLE = BitOR ( $ISTYLE , $ES_WANTRETURN )
	If $IEXSTYLE = + 4294967295 Then $IEXSTYLE = $__GUICTRLCONSTANT_WS_EX_CLIENTEDGE
	$ISTYLE = BitOR ( $ISTYLE , $__GUICTRLCONSTANT_WS_CHILD , $__GUICTRLCONSTANT_WS_VISIBLE )
	If BitAND ( $ISTYLE , $ES_READONLY ) = 0 Then $ISTYLE = BitOR ( $ISTYLE , $__GUICTRLCONSTANT_WS_TABSTOP )
	Local $NCTRLID = __GUICTRL_GETNEXTGLOBALID ( $HWND )
	If @error Then Return SetError ( @error , @extended , 0 )
	__GCR_INIT ( )
	Local $HRICHEDIT = _WINAPI_CREATEWINDOWEX ( $IEXSTYLE , $__G_SRTFCLASSNAME , "" , $ISTYLE , $ILEFT , $ITOP , $IWIDTH , $IHEIGHT , $HWND , $NCTRLID )
	If $HRICHEDIT = 0 Then Return SetError ( 700 , 0 , False )
	__GCR_SETOLECALLBACK ( $HRICHEDIT )
	_SENDMESSAGE ( $HRICHEDIT , $__RICHEDITCONSTANT_WM_SETFONT , _WINAPI_GETSTOCKOBJECT ( $DEFAULT_GUI_FONT ) , True )
	_GUICTRLRICHEDIT_APPENDTEXT ( $HRICHEDIT , $STEXT )
	Return $HRICHEDIT
EndFunc
Func _GUICTRLRICHEDIT_DESELECT ( $HWND )
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , False )
	_SENDMESSAGE ( $HWND , $EM_SETSEL , + 4294967295 , 0 )
	Return True
EndFunc
Func _GUICTRLRICHEDIT_GETTEXT ( $HWND , $BCRTOCRLF = False , $ICODEPAGE = 0 , $SREPLCHAR = "" )
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , "" )
	If Not IsBool ( $BCRTOCRLF ) Then Return SetError ( 102 , 0 , "" )
	If Not __GCR_ISNUMERIC ( $ICODEPAGE ) Then Return SetError ( 103 , 0 , "" )
	Local $ILEN = _GUICTRLRICHEDIT_GETTEXTLENGTH ( $HWND , False , True ) + 1
	Local $SUNI = ""
	If $ICODEPAGE = $__RICHEDITCONSTANT_CP_UNICODE Or Not $ICODEPAGE Then $SUNI = "w"
	Local $TTEXT = DllStructCreate ( $SUNI & "char[" & $ILEN & "]" )
	Local $TGETTEXTEX = DllStructCreate ( $TAGGETTEXTEX )
	DllStructSetData ( $TGETTEXTEX , "cb" , DllStructGetSize ( $TTEXT ) )
	Local $IFLAGS = 0
	If $BCRTOCRLF Then $IFLAGS = $GT_USECRLF
	DllStructSetData ( $TGETTEXTEX , "flags" , $IFLAGS )
	If $ICODEPAGE = 0 Then $ICODEPAGE = $__RICHEDITCONSTANT_CP_UNICODE
	DllStructSetData ( $TGETTEXTEX , "codepage" , $ICODEPAGE )
	Local $PUSEDDEFCHAR = 0 , $PDEFAULTCHAR = 0
	If $SREPLCHAR <> "" Then
		Local $TDEFAULTCHAR = DllStructCreate ( "char" )
		$PDEFAULTCHAR = DllStructGetPtr ( $TDEFAULTCHAR , 1 )
		DllStructSetData ( $TDEFAULTCHAR , 1 , $SREPLCHAR )
		Local $TUSEDDEFCHAR = DllStructCreate ( "bool" )
		$PUSEDDEFCHAR = DllStructGetPtr ( $TUSEDDEFCHAR , 1 )
	EndIf
	DllStructSetData ( $TGETTEXTEX , "lpDefaultChar" , $PDEFAULTCHAR )
	DllStructSetData ( $TGETTEXTEX , "lpbUsedDefChar" , $PUSEDDEFCHAR )
	Local $IRET = _SENDMESSAGE ( $HWND , $EM_GETTEXTEX , $TGETTEXTEX , $TTEXT , 0 , "struct*" , "struct*" )
	If $IRET = 0 Then Return SetError ( 700 , 0 , "" )
	If $SREPLCHAR <> "" Then SetExtended ( DllStructGetData ( $TUSEDDEFCHAR , 1 ) <> 0 )
	Return DllStructGetData ( $TTEXT , 1 )
EndFunc
Func _GUICTRLRICHEDIT_GETTEXTLENGTH ( $HWND , $BEXACT = True , $BCHARS = False , $IUSECRLF = 1 )
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , 0 )
	If Not IsBool ( $BEXACT ) Then Return SetError ( 102 , 0 , 0 )
	If Not IsBool ( $BCHARS ) Then Return SetError ( 103 , 0 , 0 )
	Local $TGETTEXTLEN = DllStructCreate ( $TAGGETTEXTLENGTHEX )
	Local $IFLAGS = BitOR ( $IUSECRLF * $GTL_USECRLF , ( $BEXACT ? $GTL_PRECISE : $GTL_CLOSE ) )
	$IFLAGS = BitOR ( $IFLAGS , ( $BCHARS ? $GTL_DEFAULT : $GTL_NUMBYTES ) )
	DllStructSetData ( $TGETTEXTLEN , 1 , $IFLAGS )
	DllStructSetData ( $TGETTEXTLEN , 2 , ( $BCHARS ? $__RICHEDITCONSTANT_CP_ACP : $__RICHEDITCONSTANT_CP_UNICODE ) )
	Local $IRET = _SENDMESSAGE ( $HWND , $EM_GETTEXTLENGTHEX , $TGETTEXTLEN , 0 , 0 , "struct*" )
	Return $IRET
EndFunc
Func _GUICTRLRICHEDIT_SETCHARCOLOR ( $HWND , $ICOLOR = Default )
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , False )
	Local $TCHARFORMAT = DllStructCreate ( $TAGCHARFORMAT )
	DllStructSetData ( $TCHARFORMAT , 1 , DllStructGetSize ( $TCHARFORMAT ) )
	If $ICOLOR = Default Then
		DllStructSetData ( $TCHARFORMAT , 3 , $CFE_AUTOCOLOR )
		$ICOLOR = 0
	Else
		If BitAND ( $ICOLOR , 4278190080 ) Then Return SetError ( 1022 , 0 , False )
	EndIf
	DllStructSetData ( $TCHARFORMAT , 2 , $CFM_COLOR )
	DllStructSetData ( $TCHARFORMAT , 6 , $ICOLOR )
	Return _SENDMESSAGE ( $HWND , $EM_SETCHARFORMAT , $SCF_SELECTION , $TCHARFORMAT , 0 , "wparam" , "struct*" ) <> 0
EndFunc
Func _GUICTRLRICHEDIT_SETBKCOLOR ( $HWND , $IBNGCOLOR = Default )
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , False )
	Local $BSYSCOLOR = False
	If $IBNGCOLOR = Default Then
		$BSYSCOLOR = True
		$IBNGCOLOR = 0
	Else
		If BitAND ( $IBNGCOLOR , 4278190080 ) Then Return SetError ( 1022 , 0 , False )
	EndIf
	_SENDMESSAGE ( $HWND , $EM_SETBKGNDCOLOR , $BSYSCOLOR , $IBNGCOLOR )
	Return True
EndFunc
Func _GUICTRLRICHEDIT_SETFONT ( $HWND , $IPOINTS = Default , $SNAME = Default , $ICHARSET = Default , $ILCID = Default )
	Local $IDWMASK = 0
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , False )
	If Not ( $IPOINTS = Default Or __GCR_ISNUMERIC ( $IPOINTS , ">0" ) ) Then Return SetError ( 102 , 0 , False )
	If $SNAME <> Default Then
		Local $AS = StringSplit ( $SNAME , " " )
		For $I = 1 To UBound ( $AS ) + 4294967295
			If Not StringIsAlpha ( $AS [ $I ] ) Then Return SetError ( 103 , 0 , False )
		Next
	EndIf
	If Not ( $ICHARSET = Default Or __GCR_ISNUMERIC ( $ICHARSET ) ) Then Return SetError ( 104 , 0 , False )
	If Not ( $ILCID = Default Or __GCR_ISNUMERIC ( $ILCID ) ) Then Return SetError ( 105 , 0 , False )
	Local $TCHARFORMAT = DllStructCreate ( $TAGCHARFORMAT2 )
	DllStructSetData ( $TCHARFORMAT , 1 , DllStructGetSize ( $TCHARFORMAT ) )
	If $IPOINTS <> Default Then
		$IDWMASK = $CFM_SIZE
		DllStructSetData ( $TCHARFORMAT , 4 , Int ( $IPOINTS * 20 ) )
	EndIf
	If $SNAME <> Default Then
		If StringLen ( $SNAME ) > $LF_FACESIZE + 4294967295 Then Return SetError ( + 4294967295 , 0 , False )
		$IDWMASK = BitOR ( $IDWMASK , $CFM_FACE )
		DllStructSetData ( $TCHARFORMAT , 9 , $SNAME )
	EndIf
	If $ICHARSET <> Default Then
		$IDWMASK = BitOR ( $IDWMASK , $CFM_CHARSET )
		DllStructSetData ( $TCHARFORMAT , 7 , $ICHARSET )
	EndIf
	If $ILCID <> Default Then
		$IDWMASK = BitOR ( $IDWMASK , $CFM_LCID )
		DllStructSetData ( $TCHARFORMAT , 13 , $ILCID )
	EndIf
	DllStructSetData ( $TCHARFORMAT , 2 , $IDWMASK )
	Local $IRET = _SENDMESSAGE ( $HWND , $EM_SETCHARFORMAT , $SCF_SELECTION , $TCHARFORMAT , 0 , "wparam" , "struct*" )
	If Not $IRET Then Return SetError ( @error + 200 , 0 , False )
	Return True
EndFunc
Func _GUICTRLRICHEDIT_SETSEL ( $HWND , $IANCHOR , $IACTIVE , $BHIDESEL = False )
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , False )
	If Not __GCR_ISNUMERIC ( $IANCHOR , ">=0,-1" ) Then Return SetError ( 102 , 0 , False )
	If Not __GCR_ISNUMERIC ( $IACTIVE , ">=0,-1" ) Then Return SetError ( 103 , 0 , False )
	If Not IsBool ( $BHIDESEL ) Then Return SetError ( 104 , 0 , False )
	_SENDMESSAGE ( $HWND , $EM_SETSEL , $IANCHOR , $IACTIVE )
	If $BHIDESEL Then _SENDMESSAGE ( $HWND , $EM_HIDESELECTION , $BHIDESEL )
	_WINAPI_SETFOCUS ( $HWND )
	Return True
EndFunc
Func _GUICTRLRICHEDIT_SETTEXT ( $HWND , $STEXT )
	If Not _WINAPI_ISCLASSNAME ( $HWND , $__G_SRTFCLASSNAME ) Then Return SetError ( 101 , 0 , False )
	Local $TSETTEXT = DllStructCreate ( $TAGSETTEXTEX )
	DllStructSetData ( $TSETTEXT , 1 , $ST_DEFAULT )
	DllStructSetData ( $TSETTEXT , 2 , $__RICHEDITCONSTANT_CP_ACP )
	Local $IRET
	If StringLeft ( $STEXT , 5 ) <> "{\rtf" And StringLeft ( $STEXT , 5 ) <> "{urtf" Then
		DllStructSetData ( $TSETTEXT , 2 , $__RICHEDITCONSTANT_CP_UNICODE )
		$IRET = _SENDMESSAGE ( $HWND , $EM_SETTEXTEX , $TSETTEXT , $STEXT , 0 , "struct*" , "wstr" )
	Else
		$IRET = _SENDMESSAGE ( $HWND , $EM_SETTEXTEX , $TSETTEXT , $STEXT , 0 , "struct*" , "STR" )
	EndIf
	If Not $IRET Then Return SetError ( 700 , 0 , False )
	Return True
EndFunc
Func __GCR_INIT ( )
	Local $AH_GUICTRLRTF_LIB = DllCall ( "kernel32.dll" , "ptr" , "LoadLibraryW" , "wstr" , "MSFTEDIT.DLL" )
	If $AH_GUICTRLRTF_LIB [ 0 ] <> 0 Then
		$__G_SRTFCLASSNAME = "RichEdit50W"
		$__G_SRTFVERSION = 4.1
	Else
		$AH_GUICTRLRTF_LIB = DllCall ( "kernel32.dll" , "ptr" , "LoadLibraryW" , "wstr" , "RICHED20.DLL" )
		$__G_SRTFVERSION = FileGetVersion ( @SystemDir & "\riched20.dll" , "ProductVersion" )
		Switch $__G_SRTFVERSION
		Case 3.0
			$__G_SRTFCLASSNAME = "RichEdit20W"
		Case 5.0
			$__G_SRTFCLASSNAME = "RichEdit50W"
		Case 6.0
			$__G_SRTFCLASSNAME = "RichEdit60W"
		EndSwitch
	EndIf
	$__G_SGRE_CF_RTF = _CLIPBOARD_REGISTERFORMAT ( "Rich Text Format" )
	$__G_SGRE_CF_RETEXTOBJ = _CLIPBOARD_REGISTERFORMAT ( "Rich Text Format with Objects" )
EndFunc
Func __GCR_STREAMFROMFILECALLBACK ( $HFILE , $PBUF , $IBUFLEN , $PQBYTES )
	Local $TQBYTES = DllStructCreate ( "long" , $PQBYTES )
	DllStructSetData ( $TQBYTES , 1 , 0 )
	Local $TBUF = DllStructCreate ( "char[" & $IBUFLEN & "]" , $PBUF )
	Local $SBUF = FileRead ( $HFILE , $IBUFLEN + 4294967295 )
	If @error Then Return 1
	DllStructSetData ( $TBUF , 1 , $SBUF )
	DllStructSetData ( $TQBYTES , 1 , StringLen ( $SBUF ) )
	Return 0
EndFunc
Func __GCR_STREAMFROMVARCALLBACK ( $ICOOKIE , $PBUF , $IBUFLEN , $PQBYTES )
	#forceref $iCookie
	Local $TQBYTES = DllStructCreate ( "long" , $PQBYTES )
	DllStructSetData ( $TQBYTES , 1 , 0 )
	Local $TCTL = DllStructCreate ( "char[" & $IBUFLEN & "]" , $PBUF )
	Local $SCTL = StringLeft ( $__G_PGRC_SSTREAMVAR , $IBUFLEN + 4294967295 )
	If $SCTL = "" Then Return 1
	DllStructSetData ( $TCTL , 1 , $SCTL )
	Local $ILEN = StringLen ( $SCTL )
	DllStructSetData ( $TQBYTES , 1 , $ILEN )
	$__G_PGRC_SSTREAMVAR = StringMid ( $__G_PGRC_SSTREAMVAR , $ILEN + 1 )
	Return 0
EndFunc
Func __GCR_STREAMTOFILECALLBACK ( $HFILE , $PBUF , $IBUFLEN , $PQBYTES )
	Local $TQBYTES = DllStructCreate ( "long" , $PQBYTES )
	DllStructSetData ( $TQBYTES , 1 , 0 )
	Local $TBUF = DllStructCreate ( "char[" & $IBUFLEN & "]" , $PBUF )
	Local $S = StringReplace ( DllStructGetData ( $TBUF , 1 ) , "\par" & @CRLF & "}" , @CRLF & "}" )
	FileWrite ( $HFILE , $S )
	DllStructSetData ( $TQBYTES , 1 , StringLen ( $S ) )
	Return 0
EndFunc
Func __GCR_STREAMTOVARCALLBACK ( $ICOOKIE , $PBUF , $IBUFLEN , $PQBYTES )
	#forceref $iCookie
	Local $TQBYTES = DllStructCreate ( "long" , $PQBYTES )
	DllStructSetData ( $TQBYTES , 1 , 0 )
	Local $TBUF = DllStructCreate ( "char[" & $IBUFLEN & "]" , $PBUF )
	Local $S = DllStructGetData ( $TBUF , 1 )
	$__G_PGRC_SSTREAMVAR &= $S
	DllStructSetData ( $TQBYTES , 1 , StringLen ( $S ) )
	Return 0
EndFunc
Func __GCR_ISNUMERIC ( $VN , $SRANGE = "" )
	If Not ( IsNumber ( $VN ) Or StringIsInt ( $VN ) Or StringIsFloat ( $VN ) ) Then Return False
	Switch $SRANGE
	Case ">0"
		If $VN <= 0 Then Return False
	Case ">=0"
		If $VN < 0 Then Return False
	Case ">0,-1"
		If Not ( $VN > 0 Or $VN = + 4294967295 ) Then Return False
	Case ">=0,-1"
		If Not ( $VN >= 0 Or $VN = + 4294967295 ) Then Return False
	EndSwitch
	Return True
EndFunc
Func __GCR_SETOLECALLBACK ( $HWND )
	If Not IsHWnd ( $HWND ) Then Return SetError ( 101 , 0 , False )
	If Not $__G_POBJ_RICHCOM Then
		$__G_TCALL_RICHCOM = DllStructCreate ( "ptr[20]" )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_QUERYINTERFACE ) , 1 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_ADDREF ) , 2 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_RELEASE ) , 3 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_GETNEWSTORAGE ) , 4 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_GETINPLACECONTEXT ) , 5 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_SHOWCONTAINERUI ) , 6 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_QUERYINSERTOBJECT ) , 7 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_DELETEOBJECT ) , 8 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_QUERYACCEPTDATA ) , 9 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_CONTEXTSENSITIVEHELP ) , 10 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_GETCLIPBOARDDATA ) , 11 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_GETDRAGDROPEFFECT ) , 12 )
		DllStructSetData ( $__G_TCALL_RICHCOM , 1 , DllCallbackGetPtr ( $__G_PRICHCOM_OBJECT_GETCONTEXTMENU ) , 13 )
		DllStructSetData ( $__G_TOBJ_RICHCOMOBJECT , 1 , DllStructGetPtr ( $__G_TCALL_RICHCOM ) )
		DllStructSetData ( $__G_TOBJ_RICHCOMOBJECT , 2 , 1 )
		$__G_POBJ_RICHCOM = DllStructGetPtr ( $__G_TOBJ_RICHCOMOBJECT )
	EndIf
	Local Const $EM_SETOLECALLBACK = 1024 + 70
	If _SENDMESSAGE ( $HWND , $EM_SETOLECALLBACK , 0 , $__G_POBJ_RICHCOM ) = 0 Then Return SetError ( 700 , 0 , False )
	Return True
EndFunc
Func __RICHCOM_OBJECT_QUERYINTERFACE ( $POBJECT , $IREFIID , $PPVOBJ )
	#forceref $pObject, $iREFIID, $pPvObj
	Return $_GCR_S_OK
EndFunc
Func __RICHCOM_OBJECT_ADDREF ( $POBJECT )
	Local $TDATA = DllStructCreate ( "ptr;dword" , $POBJECT )
	DllStructSetData ( $TDATA , 2 , DllStructGetData ( $TDATA , 2 ) + 1 )
	Return DllStructGetData ( $TDATA , 2 )
EndFunc
Func __RICHCOM_OBJECT_RELEASE ( $POBJECT )
	Local $TDATA = DllStructCreate ( "ptr;dword" , $POBJECT )
	If DllStructGetData ( $TDATA , 2 ) > 0 Then
		DllStructSetData ( $TDATA , 2 , DllStructGetData ( $TDATA , 2 ) + 4294967295 )
		Return DllStructGetData ( $TDATA , 2 )
	EndIf
EndFunc
Func __RICHCOM_OBJECT_GETINPLACECONTEXT ( $POBJECT , $PPFRAME , $PPDOC , $PFRAMEINFO )
	#forceref $pObject, $pPFrame, $pPDoc, $pFrameInfo
	Return $_GCR_E_NOTIMPL
EndFunc
Func __RICHCOM_OBJECT_SHOWCONTAINERUI ( $POBJECT , $BSHOW )
	#forceref $pObject, $bShow
	Return $_GCR_E_NOTIMPL
EndFunc
Func __RICHCOM_OBJECT_QUERYINSERTOBJECT ( $POBJECT , $PCLSID , $TSTG , $VCP )
	#forceref $pObject, $pClsid, $tStg, $vCp
	Return $_GCR_S_OK
EndFunc
Func __RICHCOM_OBJECT_DELETEOBJECT ( $POBJECT , $POLEOBJ )
	#forceref $pObject, $pOleobj
	Return $_GCR_E_NOTIMPL
EndFunc
Func __RICHCOM_OBJECT_QUERYACCEPTDATA ( $POBJECT , $PDATAOBJ , $PCFFORMAT , $VRECO , $BREALLY , $HMETAPICT )
	#forceref $pObject, $pDataobj, $pCfFormat, $vReco, $bReally, $hMetaPict
	Return $_GCR_S_OK
EndFunc
Func __RICHCOM_OBJECT_CONTEXTSENSITIVEHELP ( $POBJECT , $BENTERMODE )
	#forceref $pObject, $bEnterMode
	Return $_GCR_E_NOTIMPL
EndFunc
Func __RICHCOM_OBJECT_GETCLIPBOARDDATA ( $POBJECT , $PCHRG , $VRECO , $PPDATAOBJ )
	#forceref $pObject, $pChrg, $vReco, $pPdataobj
	Return $_GCR_E_NOTIMPL
EndFunc
Func __RICHCOM_OBJECT_GETDRAGDROPEFFECT ( $POBJECT , $BDRAG , $IGRFKEYSTATE , $PIEFFECT )
	#forceref $pObject, $bDrag, $iGrfKeyState, $piEffect
	Return $_GCR_E_NOTIMPL
EndFunc
Func __RICHCOM_OBJECT_GETCONTEXTMENU ( $POBJECT , $ISELTYPE , $POLEOBJ , $PCHRG , $PHMENU )
	#forceref $pObject, $iSeltype, $pOleobj, $pChrg, $pHmenu
	Return $_GCR_E_NOTIMPL
EndFunc
Func __RICHCOM_OBJECT_GETNEWSTORAGE ( $POBJECT , $PPSTG )
	#forceref $pObject
	Local $ASC = DllCall ( $__G_HLIB_RICHCOM_OLE32 , "dword" , "CreateILockBytesOnHGlobal" , "hwnd" , 0 , "int" , 1 , "ptr*" , 0 )
	Local $PLOCKBYTES = $ASC [ 3 ]
	$ASC = $ASC [ 0 ]
	If $ASC Then Return $ASC
	$ASC = DllCall ( $__G_HLIB_RICHCOM_OLE32 , "dword" , "StgCreateDocfileOnILockBytes" , "ptr" , $PLOCKBYTES , "dword" , BitOR ( 16 , 2 , 4096 ) , "dword" , 0 , "ptr*" , 0 )
	Local $TSTG = DllStructCreate ( "ptr" , $PPSTG )
	DllStructSetData ( $TSTG , 1 , $ASC [ 4 ] )
	$ASC = $ASC [ 0 ]
	If $ASC Then
		Local $TOBJ = DllStructCreate ( "ptr" , $PLOCKBYTES )
		Local $TUNKNOWNFUNCTABLE = DllStructCreate ( "ptr[3]" , DllStructGetData ( $TOBJ , 1 ) )
		Local $PRELEASEFUNC = DllStructGetData ( $TUNKNOWNFUNCTABLE , 3 )
		DllCallAddress ( "long" , $PRELEASEFUNC , "ptr" , $PLOCKBYTES )
	EndIf
	Return $ASC
EndFunc
Global Const $LVGS_NORMAL = 0
Global Const $LVGS_COLLAPSED = 1
Global Const $LVGS_COLLAPSIBLE = 8
Global Const $LVGS_SELECTED = 32
Global Const $LV_ERR = + 4294967295
Global Const $LV_VIEW_DETAILS = 1
Global Const $LV_VIEW_ICON = 0
Global Const $LV_VIEW_LIST = 3
Global Const $LV_VIEW_SMALLICON = 2
Global Const $LV_VIEW_TILE = 4
Global Const $LVCF_FMT = 1
Global Const $LVCF_IMAGE = 16
Global Const $LVCF_TEXT = 4
Global Const $LVCF_WIDTH = 2
Global Const $LVCFMT_BITMAP_ON_RIGHT = 4096
Global Const $LVCFMT_CENTER = 2
Global Const $LVCFMT_COL_HAS_IMAGES = 32768
Global Const $LVCFMT_IMAGE = 2048
Global Const $LVCFMT_LEFT = 0
Global Const $LVCFMT_RIGHT = 1
Global Const $LVGA_HEADER_LEFT = 1
Global Const $LVGA_HEADER_CENTER = 2
Global Const $LVGA_HEADER_RIGHT = 4
Global Const $LVGF_ALIGN = 8
Global Const $LVGF_GROUPID = 16
Global Const $LVGF_HEADER = 1
Global Const $LVGF_ITEMS = 16384
Global Const $LVGF_STATE = 4
Global Const $LVHT_ABOVE = 8
Global Const $LVHT_BELOW = 16
Global Const $LVHT_NOWHERE = 1
Global Const $LVHT_ONITEMICON = 2
Global Const $LVHT_ONITEMLABEL = 4
Global Const $LVHT_ONITEMSTATEICON = 8
Global Const $LVHT_TOLEFT = 64
Global Const $LVHT_TORIGHT = 32
Global Const $LVHT_ONITEM = BitOR ( $LVHT_ONITEMICON , $LVHT_ONITEMLABEL , $LVHT_ONITEMSTATEICON )
Global Const $LVIF_GROUPID = 256
Global Const $LVIF_IMAGE = 2
Global Const $LVIF_PARAM = 4
Global Const $LVIF_STATE = 8
Global Const $LVIF_TEXT = 1
Global Const $LVIS_FOCUSED = 1
Global Const $LVIS_SELECTED = 2
Global Const $LVS_NOCOLUMNHEADER = 16384
Global Const $LVS_REPORT = 1
Global Const $LVS_SHOWSELALWAYS = 8
Global Const $LVS_EX_CHECKBOXES = 4
Global Const $LVS_EX_DOUBLEBUFFER = 65536
Global Const $LVS_EX_FULLROWSELECT = 32
Global Const $LVS_EX_GRIDLINES = 1
Global Const $LVM_FIRST = 4096
Global Const $LVM_DELETEALLITEMS = ( $LVM_FIRST + 9 )
Global Const $LVM_DELETECOLUMN = ( $LVM_FIRST + 28 )
Global Const $LVM_DELETEITEM = ( $LVM_FIRST + 8 )
Global Const $LVM_ENABLEGROUPVIEW = ( $LVM_FIRST + 157 )
Global Const $LVM_ENSUREVISIBLE = ( $LVM_FIRST + 19 )
Global Const $LVM_GETGROUPCOUNT = ( $LVM_FIRST + 152 )
Global Const $LVM_GETGROUPINFO = ( $LVM_FIRST + 149 )
Global Const $LVM_GETGROUPINFOBYINDEX = ( $LVM_FIRST + 153 )
Global Const $LVM_GETHEADER = ( $LVM_FIRST + 31 )
Global Const $LVM_GETITEMA = ( $LVM_FIRST + 5 )
Global Const $LVM_GETITEMW = ( $LVM_FIRST + 75 )
Global Const $LVM_GETITEMCOUNT = ( $LVM_FIRST + 4 )
Global Const $LVM_GETITEMRECT = ( $LVM_FIRST + 14 )
Global Const $LVM_GETITEMTEXTA = ( $LVM_FIRST + 45 )
Global Const $LVM_GETITEMTEXTW = ( $LVM_FIRST + 115 )
Global Const $LVM_GETUNICODEFORMAT = 8192 + 6
Global Const $LVM_GETVIEW = ( $LVM_FIRST + 143 )
Global Const $LVM_GETVIEWRECT = ( $LVM_FIRST + 34 )
Global Const $LVM_HITTEST = ( $LVM_FIRST + 18 )
Global Const $LVM_INSERTCOLUMNA = ( $LVM_FIRST + 27 )
Global Const $LVM_INSERTCOLUMNW = ( $LVM_FIRST + 97 )
Global Const $LVM_INSERTGROUP = ( $LVM_FIRST + 145 )
Global Const $LVM_INSERTITEMA = ( $LVM_FIRST + 7 )
Global Const $LVM_INSERTITEMW = ( $LVM_FIRST + 77 )
Global Const $LVM_REMOVEGROUP = ( $LVM_FIRST + 150 )
Global Const $LVM_SETCOLUMNA = ( $LVM_FIRST + 26 )
Global Const $LVM_SETCOLUMNW = ( $LVM_FIRST + 96 )
Global Const $LVM_SETCOLUMNWIDTH = ( $LVM_FIRST + 30 )
Global Const $LVM_SETEXTENDEDLISTVIEWSTYLE = ( $LVM_FIRST + 54 )
Global Const $LVM_SETGROUPINFO = ( $LVM_FIRST + 147 )
Global Const $LVM_SETITEMA = ( $LVM_FIRST + 6 )
Global Const $LVM_SETITEMW = ( $LVM_FIRST + 76 )
Global Const $LVM_SETITEMCOUNT = ( $LVM_FIRST + 47 )
Global Const $LVM_SETITEMSTATE = ( $LVM_FIRST + 43 )
Global Const $LVN_FIRST = + 4294967196
Global Const $LVN_COLUMNCLICK = ( $LVN_FIRST + 4294967288 )
Global Const $LVSICF_NOINVALIDATEALL = 1
Global Const $LVSICF_NOSCROLL = 2
Func _WINAPI_REDRAWWINDOW ( $HWND , $TRECT = 0 , $HREGION = 0 , $IFLAGS = 5 )
	Local $ACALL = DllCall ( "user32.dll" , "bool" , "RedrawWindow" , "hwnd" , $HWND , "struct*" , $TRECT , "handle" , $HREGION , "uint" , $IFLAGS )
	If @error Then Return SetError ( @error , @extended , False )
	Return $ACALL [ 0 ]
EndFunc
Global Const $WM_SIZE = 5
Global Const $WM_ACTIVATE = 6
Global Const $WM_SETREDRAW = 11
Global Const $WM_CLOSE = 16
Global Const $WM_NOTIFY = 78
Global Const $WM_COMMAND = 273
Global Const $NM_FIRST = 0
Global Const $NM_CLICK = $NM_FIRST + 4294967294
Global Const $NM_RCLICK = $NM_FIRST + 4294967291
Global Const $__LISTVIEWCONSTANT_SORTINFOSIZE = 11
Global $__G_ALISTVIEWSORTINFO [ 1 ] [ $__LISTVIEWCONSTANT_SORTINFOSIZE ]
Global $__G_TLISTVIEWBUFFER , $__G_TLISTVIEWBUFFERANSI
Global $__G_TLISTVIEWITEM = DllStructCreate ( $TAGLVITEM )
Global Const $__LISTVIEWCONSTANT_WM_SETREDRAW = 11
Global Const $TAGLVCOLUMN = "uint Mask;int Fmt;int CX;ptr Text;int TextMax;int SubItem;int Image;int Order;int cxMin;int cxDefault;int cxIdeal"
Global Const $TAGLVGROUP = "uint Size;uint Mask;ptr Header;int HeaderMax;ptr Footer;int FooterMax;int GroupID;uint StateMask;uint State;uint Align;" & "ptr  pszSubtitle;uint cchSubtitle;ptr pszTask;uint cchTask;ptr pszDescriptionTop;uint cchDescriptionTop;ptr pszDescriptionBottom;" & "uint cchDescriptionBottom;int iTitleImage;int iExtendedImage;int iFirstItem;uint cItems;ptr pszSubsetTitle;uint cchSubsetTitle"
Func _GUICTRLLISTVIEW_ADDARRAY ( $HWND , ByRef $AITEMS )
	Local $TBUFFER , $IMSG , $IMSGSET
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$TBUFFER = $__G_TLISTVIEWBUFFER
		$IMSG = $LVM_INSERTITEMW
		$IMSGSET = $LVM_SETITEMW
	Else
		$TBUFFER = $__G_TLISTVIEWBUFFERANSI
		$IMSG = $LVM_INSERTITEMA
		$IMSGSET = $LVM_SETITEMA
	EndIf
	Local $TITEM = $__G_TLISTVIEWITEM
	DllStructSetData ( $TITEM , "Mask" , $LVIF_TEXT )
	Local $ILASTITEM = _GUICTRLLISTVIEW_GETITEMCOUNT ( $HWND )
	_GUICTRLLISTVIEW_BEGINUPDATE ( $HWND )
	Local $PSENDMSG = __GUICTRL_SENDMSG_INIT ( $HWND , $IMSG , 0 , $TITEM , $TBUFFER , False , 6 )
	For $II = 0 To UBound ( $AITEMS ) + 4294967295
		DllStructSetData ( $TITEM , "Item" , $II + $ILASTITEM )
		DllStructSetData ( $TITEM , "SubItem" , 0 )
		DllStructSetData ( $TBUFFER , 1 , $AITEMS [ $II ] [ 0 ] )
		$PSENDMSG ( $HWND , $IMSG , 0 , $TITEM , $TBUFFER , False , 6 )
		For $IJ = 1 To UBound ( $AITEMS , $UBOUND_COLUMNS ) + 4294967295
			DllStructSetData ( $TITEM , "SubItem" , $IJ )
			DllStructSetData ( $TBUFFER , 1 , $AITEMS [ $II ] [ $IJ ] )
			$PSENDMSG ( $HWND , $IMSGSET , 0 , $TITEM , $TBUFFER , False , 6 )
		Next
	Next
	_GUICTRLLISTVIEW_ENDUPDATE ( $HWND )
EndFunc
Func _GUICTRLLISTVIEW_ADDCOLUMN ( $HWND , $STEXT , $IWIDTH = 50 , $IALIGN = + 4294967295 , $IIMAGE = + 4294967295 , $BONRIGHT = False )
	Return _GUICTRLLISTVIEW_INSERTCOLUMN ( $HWND , _GUICTRLLISTVIEW_GETCOLUMNCOUNT ( $HWND ) , $STEXT , $IWIDTH , $IALIGN , $IIMAGE , $BONRIGHT )
EndFunc
Func _GUICTRLLISTVIEW_ADDITEM ( $HWND , $STEXT , $IIMAGE = + 4294967295 , $IPARAM = 0 )
	Return _GUICTRLLISTVIEW_INSERTITEM ( $HWND , $STEXT , + 4294967295 , $IIMAGE , $IPARAM )
EndFunc
Func _GUICTRLLISTVIEW_BEGINUPDATE ( $HWND )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $__LISTVIEWCONSTANT_WM_SETREDRAW , False ) = 0
	Else
		Return GUICtrlSendMsg ( $HWND , $__LISTVIEWCONSTANT_WM_SETREDRAW , False , 0 ) = 0
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_DELETEALLITEMS ( $HWND )
	If _GUICTRLLISTVIEW_GETITEMCOUNT ( $HWND ) = 0 Then Return True
	Local $VCID = 0
	If IsHWnd ( $HWND ) Then
		$VCID = _WINAPI_GETDLGCTRLID ( $HWND )
	Else
		$VCID = $HWND
		$HWND = GUICtrlGetHandle ( $HWND )
	EndIf
	If $VCID < $__GUICTRL_STARTID Then
		Local $IPARAM = 0
		For $IINDEX = _GUICTRLLISTVIEW_GETITEMCOUNT ( $HWND ) + 4294967295 To 0 Step + 4294967295
			$IPARAM = _GUICTRLLISTVIEW_GETITEMPARAM ( $HWND , $IINDEX )
			If GUICtrlGetState ( $IPARAM ) > 0 And GUICtrlGetHandle ( $IPARAM ) = 0 Then
				GUICtrlDelete ( $IPARAM )
			EndIf
		Next
		If _GUICTRLLISTVIEW_GETITEMCOUNT ( $HWND ) = 0 Then Return True
	EndIf
	Return _SENDMESSAGE ( $HWND , $LVM_DELETEALLITEMS ) <> 0
EndFunc
Func _GUICTRLLISTVIEW_DELETECOLUMN ( $HWND , $ICOL )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $LVM_DELETECOLUMN , $ICOL ) <> 0
	Else
		Return GUICtrlSendMsg ( $HWND , $LVM_DELETECOLUMN , $ICOL , 0 ) <> 0
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_DELETEITEM ( $HWND , $IINDEX )
	Local $VCID = 0
	If IsHWnd ( $HWND ) Then
		$VCID = _WINAPI_GETDLGCTRLID ( $HWND )
	Else
		$VCID = $HWND
		$HWND = GUICtrlGetHandle ( $HWND )
	EndIf
	If $VCID < $__GUICTRL_STARTID Then
		Local $IPARAM = _GUICTRLLISTVIEW_GETITEMPARAM ( $HWND , $IINDEX )
		If GUICtrlGetState ( $IPARAM ) > 0 And GUICtrlGetHandle ( $IPARAM ) = 0 Then
			If GUICtrlDelete ( $IPARAM ) Then
				Return True
			EndIf
		EndIf
	EndIf
	Return _SENDMESSAGE ( $HWND , $LVM_DELETEITEM , $IINDEX ) <> 0
EndFunc
Func _GUICTRLLISTVIEW_ENABLEGROUPVIEW ( $HWND , $BENABLE = True )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $LVM_ENABLEGROUPVIEW , $BENABLE )
	Else
		Return GUICtrlSendMsg ( $HWND , $LVM_ENABLEGROUPVIEW , $BENABLE , 0 )
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_ENDUPDATE ( $HWND )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $__LISTVIEWCONSTANT_WM_SETREDRAW , True ) = 0
	Else
		Return GUICtrlSendMsg ( $HWND , $__LISTVIEWCONSTANT_WM_SETREDRAW , True , 0 ) = 0
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_ENSUREVISIBLE ( $HWND , $IINDEX , $BPARTIALOK = False )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $LVM_ENSUREVISIBLE , $IINDEX , $BPARTIALOK )
	Else
		Return GUICtrlSendMsg ( $HWND , $LVM_ENSUREVISIBLE , $IINDEX , $BPARTIALOK )
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_GETCOLUMNCOUNT ( $HWND )
	Return _SENDMESSAGE ( _GUICTRLLISTVIEW_GETHEADER ( $HWND ) , 4608 )
EndFunc
Func _GUICTRLLISTVIEW_GETGROUPCOUNT ( $HWND )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $LVM_GETGROUPCOUNT )
	Else
		Return GUICtrlSendMsg ( $HWND , $LVM_GETGROUPCOUNT , 0 , 0 )
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_GETGROUPINFO ( $HWND , $IGROUPID )
	Local $TGROUP = __GUICTRLLISTVIEW_GETGROUPINFOEX ( $HWND , $IGROUPID , BitOR ( $LVGF_HEADER , $LVGF_ALIGN ) )
	Local $IERR = @error
	Local $AGROUP [ 2 ]
	$AGROUP [ 0 ] = _WINAPI_GETSTRING ( DllStructGetData ( $TGROUP , "Header" ) )
	Select
	Case BitAND ( DllStructGetData ( $TGROUP , "Align" ) , $LVGA_HEADER_CENTER ) <> 0
		$AGROUP [ 1 ] = 1
	Case BitAND ( DllStructGetData ( $TGROUP , "Align" ) , $LVGA_HEADER_RIGHT ) <> 0
		$AGROUP [ 1 ] = 2
Case Else
		$AGROUP [ 1 ] = 0
	EndSelect
	Return SetError ( $IERR , 0 , $AGROUP )
EndFunc
Func __GUICTRLLISTVIEW_GETGROUPINFOEX ( $HWND , $IGROUPID , $IMASK )
	Local $TGROUP = DllStructCreate ( $TAGLVGROUP )
	Local $IGROUP = DllStructGetSize ( $TGROUP )
	DllStructSetData ( $TGROUP , "Size" , $IGROUP )
	DllStructSetData ( $TGROUP , "Mask" , $IMASK )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $LVM_GETGROUPINFO , $IGROUPID , $TGROUP , 0 , True , + 4294967295 )
	Return SetError ( $IRET <> $IGROUPID , 0 , $TGROUP )
EndFunc
Func _GUICTRLLISTVIEW_GETGROUPINFOBYINDEX ( $HWND , $IINDEX )
	Local $TGROUP = DllStructCreate ( $TAGLVGROUP )
	Local $IGROUP = DllStructGetSize ( $TGROUP )
	DllStructSetData ( $TGROUP , "Size" , $IGROUP )
	DllStructSetData ( $TGROUP , "Mask" , BitOR ( $LVGF_HEADER , $LVGF_ALIGN , $LVGF_GROUPID ) )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $LVM_GETGROUPINFOBYINDEX , $IINDEX , $TGROUP , 0 , True , + 4294967295 )
	Local $AGROUP [ 3 ]
	$AGROUP [ 0 ] = _WINAPI_GETSTRING ( DllStructGetData ( $TGROUP , "Header" ) )
	Select
	Case BitAND ( DllStructGetData ( $TGROUP , "Align" ) , $LVGA_HEADER_CENTER ) <> 0
		$AGROUP [ 1 ] = 1
	Case BitAND ( DllStructGetData ( $TGROUP , "Align" ) , $LVGA_HEADER_RIGHT ) <> 0
		$AGROUP [ 1 ] = 2
Case Else
		$AGROUP [ 1 ] = 0
	EndSelect
	$AGROUP [ 2 ] = DllStructGetData ( $TGROUP , "GroupID" )
	Return SetError ( $IRET = 0 , 0 , $AGROUP )
EndFunc
Func _GUICTRLLISTVIEW_GETHEADER ( $HWND )
	If IsHWnd ( $HWND ) Then
		Return HWnd ( _SENDMESSAGE ( $HWND , $LVM_GETHEADER ) )
	Else
		Return HWnd ( GUICtrlSendMsg ( $HWND , $LVM_GETHEADER , 0 , 0 ) )
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_GETITEMCHECKED ( $HWND , $IINDEX )
	Local $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$IMSG = $LVM_GETITEMW
	Else
		$IMSG = $LVM_GETITEMA
	EndIf
	Local $TITEM = $__G_TLISTVIEWITEM
	DllStructSetData ( $TITEM , "Mask" , $LVIF_STATE )
	DllStructSetData ( $TITEM , "Item" , $IINDEX )
	DllStructSetData ( $TITEM , "SubItem" , 0 )
	DllStructSetData ( $TITEM , "StateMask" , 65535 )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , 0 , True , + 4294967295 )
	If Not $IRET Then Return SetError ( $LV_ERR , $LV_ERR , False )
	Return BitAND ( DllStructGetData ( $TITEM , "State" ) , 8192 ) <> 0
EndFunc
Func _GUICTRLLISTVIEW_GETITEMCOUNT ( $HWND )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $LVM_GETITEMCOUNT )
	Else
		Return GUICtrlSendMsg ( $HWND , $LVM_GETITEMCOUNT , 0 , 0 )
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_GETITEMEX ( $HWND , ByRef $TITEM )
	Local $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$IMSG = $LVM_GETITEMW
	Else
		$IMSG = $LVM_GETITEMA
	EndIf
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , 0 , True , + 4294967295 )
	Return $IRET <> 0
EndFunc
Func _GUICTRLLISTVIEW_GETITEMGROUPID ( $HWND , $IINDEX )
	Local $TITEM = $__G_TLISTVIEWITEM
	DllStructSetData ( $TITEM , "Mask" , $LVIF_GROUPID )
	DllStructSetData ( $TITEM , "Item" , $IINDEX )
	DllStructSetData ( $TITEM , "SubItem" , 0 )
	_GUICTRLLISTVIEW_GETITEMEX ( $HWND , $TITEM )
	Return DllStructGetData ( $TITEM , "GroupID" )
EndFunc
Func _GUICTRLLISTVIEW_GETITEMPARAM ( $HWND , $IINDEX )
	Local $TITEM = $__G_TLISTVIEWITEM
	DllStructSetData ( $TITEM , "Mask" , $LVIF_PARAM )
	DllStructSetData ( $TITEM , "Item" , $IINDEX )
	DllStructSetData ( $TITEM , "SubItem" , 0 )
	_GUICTRLLISTVIEW_GETITEMEX ( $HWND , $TITEM )
	Return DllStructGetData ( $TITEM , "Param" )
EndFunc
Func _GUICTRLLISTVIEW_GETITEMRECT ( $HWND , $IINDEX , $IPART = 3 )
	Local $TRECT = _GUICTRLLISTVIEW_GETITEMRECTEX ( $HWND , $IINDEX , $IPART )
	Local $ARECT [ 4 ]
	$ARECT [ 0 ] = DllStructGetData ( $TRECT , "Left" )
	$ARECT [ 1 ] = DllStructGetData ( $TRECT , "Top" )
	$ARECT [ 2 ] = DllStructGetData ( $TRECT , "Right" )
	$ARECT [ 3 ] = DllStructGetData ( $TRECT , "Bottom" )
	Return $ARECT
EndFunc
Func _GUICTRLLISTVIEW_GETITEMRECTEX ( $HWND , $IINDEX , $IPART = 3 )
	Local $TRECT = DllStructCreate ( $TAGRECT )
	DllStructSetData ( $TRECT , "Left" , $IPART )
	__GUICTRL_SENDMSG ( $HWND , $LVM_GETITEMRECT , $IINDEX , $TRECT , 0 , True , + 4294967295 )
	Return $TRECT
EndFunc
Func _GUICTRLLISTVIEW_GETITEMTEXT ( $HWND , $IINDEX , $ISUBITEM = 0 )
	Local $TBUFFER , $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$TBUFFER = $__G_TLISTVIEWBUFFER
		$IMSG = $LVM_GETITEMTEXTW
	Else
		$TBUFFER = $__G_TLISTVIEWBUFFERANSI
		$IMSG = $LVM_GETITEMTEXTA
	EndIf
	Local $TITEM = $__G_TLISTVIEWITEM
	DllStructSetData ( $TBUFFER , 1 , "" )
	DllStructSetData ( $TITEM , "Mask" , $LVIF_TEXT )
	DllStructSetData ( $TITEM , "SubItem" , $ISUBITEM )
	__GUICTRL_SENDMSG ( $HWND , $IMSG , $IINDEX , $TITEM , $TBUFFER , False , 6 , True )
	Return DllStructGetData ( $TBUFFER , 1 )
EndFunc
Func _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND )
	If Not IsDllStruct ( $__G_TLISTVIEWBUFFER ) Then
		$__G_TLISTVIEWBUFFER = DllStructCreate ( "wchar Text[4096]" )
		$__G_TLISTVIEWBUFFERANSI = DllStructCreate ( "char Text[4096]" , DllStructGetPtr ( $__G_TLISTVIEWBUFFER ) )
	EndIf
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $LVM_GETUNICODEFORMAT ) <> 0
	Else
		Return GUICtrlSendMsg ( $HWND , $LVM_GETUNICODEFORMAT , 0 , 0 ) <> 0
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_GETVIEW ( $HWND )
	Local $IVIEW
	If IsHWnd ( $HWND ) Then
		$IVIEW = _SENDMESSAGE ( $HWND , $LVM_GETVIEW )
	Else
		$IVIEW = GUICtrlSendMsg ( $HWND , $LVM_GETVIEW , 0 , 0 )
	EndIf
	Switch $IVIEW
	Case $LV_VIEW_ICON
		Return Int ( $LV_VIEW_ICON )
	Case $LV_VIEW_DETAILS
		Return Int ( $LV_VIEW_DETAILS )
	Case $LV_VIEW_LIST
		Return Int ( $LV_VIEW_LIST )
	Case $LV_VIEW_SMALLICON
		Return Int ( $LV_VIEW_SMALLICON )
	Case $LV_VIEW_TILE
		Return Int ( $LV_VIEW_TILE )
Case Else
		Return + 4294967295
	EndSwitch
EndFunc
Func _GUICTRLLISTVIEW_GETVIEWRECT ( $HWND )
	Local $ARECT [ 4 ] = [ 0 , 0 , 0 , 0 ]
	Local $IVIEW = _GUICTRLLISTVIEW_GETVIEW ( $HWND )
	If ( $IVIEW < 0 ) And ( $IVIEW > 4 ) Then Return $ARECT
	Local $TRECT = DllStructCreate ( $TAGRECT )
	__GUICTRL_SENDMSG ( $HWND , $LVM_GETVIEWRECT , 0 , $TRECT , 0 , True , + 4294967295 )
	$ARECT [ 0 ] = DllStructGetData ( $TRECT , "Left" )
	$ARECT [ 1 ] = DllStructGetData ( $TRECT , "Top" )
	$ARECT [ 2 ] = DllStructGetData ( $TRECT , "Right" )
	$ARECT [ 3 ] = DllStructGetData ( $TRECT , "Bottom" )
	Return $ARECT
EndFunc
Func _GUICTRLLISTVIEW_HITTEST ( $HWND , $IX = + 4294967295 , $IY = + 4294967295 )
	Local $IMODE = Opt ( "MouseCoordMode" , 1 )
	Local $APOS = MouseGetPos ( )
	Opt ( "MouseCoordMode" , $IMODE )
	Local $TPOINT = DllStructCreate ( $TAGPOINT )
	DllStructSetData ( $TPOINT , "X" , $APOS [ 0 ] )
	DllStructSetData ( $TPOINT , "Y" , $APOS [ 1 ] )
	Local $ACALL = DllCall ( "user32.dll" , "bool" , "ScreenToClient" , "hwnd" , $HWND , "struct*" , $TPOINT )
	If @error Then Return SetError ( @error , @extended , 0 )
	If $ACALL [ 0 ] = 0 Then Return 0
	If $IX = + 4294967295 Then $IX = DllStructGetData ( $TPOINT , "X" )
	If $IY = + 4294967295 Then $IY = DllStructGetData ( $TPOINT , "Y" )
	Local $TTEST = DllStructCreate ( $TAGLVHITTESTINFO )
	DllStructSetData ( $TTEST , "X" , $IX )
	DllStructSetData ( $TTEST , "Y" , $IY )
	Local $ATEST [ 10 ]
	$ATEST [ 0 ] = __GUICTRL_SENDMSG ( $HWND , $LVM_HITTEST , 0 , $TTEST , 0 , True , + 4294967295 )
	Local $IFLAGS = DllStructGetData ( $TTEST , "Flags" )
	$ATEST [ 1 ] = BitAND ( $IFLAGS , $LVHT_NOWHERE ) <> 0
	$ATEST [ 2 ] = BitAND ( $IFLAGS , $LVHT_ONITEMICON ) <> 0
	$ATEST [ 3 ] = BitAND ( $IFLAGS , $LVHT_ONITEMLABEL ) <> 0
	$ATEST [ 4 ] = BitAND ( $IFLAGS , $LVHT_ONITEMSTATEICON ) <> 0
	$ATEST [ 5 ] = BitAND ( $IFLAGS , $LVHT_ONITEM ) <> 0
	$ATEST [ 6 ] = BitAND ( $IFLAGS , $LVHT_ABOVE ) <> 0
	$ATEST [ 7 ] = BitAND ( $IFLAGS , $LVHT_BELOW ) <> 0
	$ATEST [ 8 ] = BitAND ( $IFLAGS , $LVHT_TOLEFT ) <> 0
	$ATEST [ 9 ] = BitAND ( $IFLAGS , $LVHT_TORIGHT ) <> 0
	Return $ATEST
EndFunc
Func _GUICTRLLISTVIEW_INSERTCOLUMN ( $HWND , $IINDEX , $STEXT , $IWIDTH = 50 , $IALIGN = + 4294967295 , $IIMAGE = + 4294967295 , $BONRIGHT = False )
	Local $AALIGN [ 3 ] = [ $LVCFMT_LEFT , $LVCFMT_RIGHT , $LVCFMT_CENTER ]
	Local $TBUFFER , $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$TBUFFER = $__G_TLISTVIEWBUFFER
		$IMSG = $LVM_INSERTCOLUMNW
	Else
		$TBUFFER = $__G_TLISTVIEWBUFFERANSI
		$IMSG = $LVM_INSERTCOLUMNA
	EndIf
	Local $TCOLUMN = DllStructCreate ( $TAGLVCOLUMN )
	Local $IMASK = BitOR ( $LVCF_FMT , $LVCF_WIDTH , $LVCF_TEXT )
	If $IALIGN < 0 Or $IALIGN > 2 Then $IALIGN = 0
	Local $IFMT = $AALIGN [ $IALIGN ]
	If $IIMAGE <> + 4294967295 Then
		$IMASK = BitOR ( $IMASK , $LVCF_IMAGE )
		$IFMT = BitOR ( $IFMT , $LVCFMT_COL_HAS_IMAGES , $LVCFMT_IMAGE )
	EndIf
	If $BONRIGHT Then $IFMT = BitOR ( $IFMT , $LVCFMT_BITMAP_ON_RIGHT )
	DllStructSetData ( $TBUFFER , 1 , $STEXT )
	DllStructSetData ( $TCOLUMN , "Mask" , $IMASK )
	DllStructSetData ( $TCOLUMN , "Fmt" , $IFMT )
	DllStructSetData ( $TCOLUMN , "CX" , $IWIDTH )
	DllStructSetData ( $TCOLUMN , "Image" , $IIMAGE )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , $IINDEX , $TCOLUMN , $TBUFFER , False , 4 )
	If $IALIGN > 0 Then _GUICTRLLISTVIEW_SETCOLUMN ( $HWND , $IRET , $STEXT , $IWIDTH , $IALIGN , $IIMAGE , $BONRIGHT )
	Return $IRET
EndFunc
Func _GUICTRLLISTVIEW_INSERTGROUP ( $HWND , $IINDEX , $IGROUPID , $SHEADER , $IALIGN = 0 )
	Local $AALIGN [ 3 ] = [ $LVGA_HEADER_LEFT , $LVGA_HEADER_CENTER , $LVGA_HEADER_RIGHT ]
	If $IALIGN < 0 Or $IALIGN > 2 Then $IALIGN = 0
	Local $THEADER = _WINAPI_MULTIBYTETOWIDECHAR ( $SHEADER )
	Local $TGROUP = DllStructCreate ( $TAGLVGROUP )
	Local $IMASK = BitOR ( $LVGF_HEADER , $LVGF_ALIGN , $LVGF_GROUPID )
	DllStructSetData ( $TGROUP , "Size" , DllStructGetSize ( $TGROUP ) )
	DllStructSetData ( $TGROUP , "Mask" , $IMASK )
	DllStructSetData ( $TGROUP , "GroupID" , $IGROUPID )
	DllStructSetData ( $TGROUP , "Align" , $AALIGN [ $IALIGN ] )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $LVM_INSERTGROUP , $IINDEX , $TGROUP , $THEADER , False , 3 )
	Return $IRET
EndFunc
Func _GUICTRLLISTVIEW_INSERTITEM ( $HWND , $STEXT , $IINDEX = + 4294967295 , $IIMAGE = + 4294967295 , $IPARAM = 0 )
	Local $TBUFFER , $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$TBUFFER = $__G_TLISTVIEWBUFFER
		$IMSG = $LVM_INSERTITEMW
	Else
		$TBUFFER = $__G_TLISTVIEWBUFFERANSI
		$IMSG = $LVM_INSERTITEMA
	EndIf
	Local $TITEM = $__G_TLISTVIEWITEM
	If $IINDEX = + 4294967295 Then $IINDEX = 999999999
	DllStructSetData ( $TBUFFER , 1 , $STEXT )
	Local $IMASK = BitOR ( $LVIF_TEXT , $LVIF_PARAM )
	If $IIMAGE >= 0 Then $IMASK = BitOR ( $IMASK , $LVIF_IMAGE )
	DllStructSetData ( $TITEM , "Mask" , $IMASK )
	DllStructSetData ( $TITEM , "Item" , $IINDEX )
	DllStructSetData ( $TITEM , "SubItem" , 0 )
	DllStructSetData ( $TITEM , "Image" , $IIMAGE )
	DllStructSetData ( $TITEM , "Param" , $IPARAM )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , $TBUFFER , False , 6 )
	Return $IRET
EndFunc
Func _GUICTRLLISTVIEW_REMOVEALLGROUPS ( $HWND )
	_GUICTRLLISTVIEW_BEGINUPDATE ( $HWND )
	Local $IGROUPID
	For $X = _GUICTRLLISTVIEW_GETGROUPCOUNT ( $HWND ) + 4294967295 To 0 Step + 4294967295
		$IGROUPID = _GUICTRLLISTVIEW_GETGROUPINFOBYINDEX ( $HWND , $X ) [ 2 ]
		_GUICTRLLISTVIEW_REMOVEGROUP ( $HWND , $IGROUPID )
	Next
	_GUICTRLLISTVIEW_ENDUPDATE ( $HWND )
EndFunc
Func _GUICTRLLISTVIEW_REMOVEGROUP ( $HWND , $IGROUPID )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $LVM_REMOVEGROUP , $IGROUPID )
	Else
		Return GUICtrlSendMsg ( $HWND , $LVM_REMOVEGROUP , $IGROUPID , 0 )
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_SETCOLUMN ( $HWND , $IINDEX , $STEXT , $IWIDTH = + 4294967295 , $IALIGN = + 4294967295 , $IIMAGE = + 4294967295 , $BONRIGHT = False )
	Local $AALIGN [ 3 ] = [ $LVCFMT_LEFT , $LVCFMT_RIGHT , $LVCFMT_CENTER ]
	Local $TBUFFER , $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$TBUFFER = $__G_TLISTVIEWBUFFER
		$IMSG = $LVM_SETCOLUMNW
	Else
		$TBUFFER = $__G_TLISTVIEWBUFFERANSI
		$IMSG = $LVM_SETCOLUMNA
	EndIf
	Local $TCOLUMN = DllStructCreate ( $TAGLVCOLUMN )
	Local $IMASK = $LVCF_TEXT
	If $IALIGN < 0 Or $IALIGN > 2 Then $IALIGN = 0
	$IMASK = BitOR ( $IMASK , $LVCF_FMT )
	Local $IFMT = $AALIGN [ $IALIGN ]
	If $IWIDTH <> + 4294967295 Then $IMASK = BitOR ( $IMASK , $LVCF_WIDTH )
	If $IIMAGE <> + 4294967295 Then
		$IMASK = BitOR ( $IMASK , $LVCF_IMAGE )
		$IFMT = BitOR ( $IFMT , $LVCFMT_COL_HAS_IMAGES , $LVCFMT_IMAGE )
	Else
		$IIMAGE = 0
	EndIf
	If $BONRIGHT Then $IFMT = BitOR ( $IFMT , $LVCFMT_BITMAP_ON_RIGHT )
	DllStructSetData ( $TBUFFER , 1 , $STEXT )
	DllStructSetData ( $TCOLUMN , "Mask" , $IMASK )
	DllStructSetData ( $TCOLUMN , "Fmt" , $IFMT )
	DllStructSetData ( $TCOLUMN , "CX" , $IWIDTH )
	DllStructSetData ( $TCOLUMN , "Image" , $IIMAGE )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , $IINDEX , $TCOLUMN , $TBUFFER , False , 4 )
	Return $IRET <> 0
EndFunc
Func _GUICTRLLISTVIEW_SETEXTENDEDLISTVIEWSTYLE ( $HWND , $IEXSTYLE , $IEXMASK = 0 )
	Local $IRET
	If IsHWnd ( $HWND ) Then
		$IRET = _SENDMESSAGE ( $HWND , $LVM_SETEXTENDEDLISTVIEWSTYLE , $IEXMASK , $IEXSTYLE )
	Else
		$IRET = GUICtrlSendMsg ( $HWND , $LVM_SETEXTENDEDLISTVIEWSTYLE , $IEXMASK , $IEXSTYLE )
	EndIf
	_WINAPI_INVALIDATERECT ( $HWND )
	Return $IRET
EndFunc
Func _GUICTRLLISTVIEW_SETGROUPINFO ( $HWND , $IGROUPID , $SHEADER , $IALIGN = 0 , $ISTATE = $LVGS_NORMAL )
	Local $TGROUP = 0
	If BitAND ( $ISTATE , $LVGS_SELECTED ) Then
		$TGROUP = __GUICTRLLISTVIEW_GETGROUPINFOEX ( $HWND , $IGROUPID , BitOR ( $LVGF_GROUPID , $LVGF_ITEMS ) )
		If @error Or DllStructGetData ( $TGROUP , "cItems" ) = 0 Then Return False
	EndIf
	Local $AALIGN [ 3 ] = [ $LVGA_HEADER_LEFT , $LVGA_HEADER_CENTER , $LVGA_HEADER_RIGHT ]
	If $IALIGN < 0 Or $IALIGN > 2 Then $IALIGN = 0
	Local $THEADER = _WINAPI_MULTIBYTETOWIDECHAR ( $SHEADER )
	$TGROUP = DllStructCreate ( $TAGLVGROUP )
	Local $IMASK = BitOR ( $LVGF_HEADER , $LVGF_ALIGN , $LVGF_STATE )
	DllStructSetData ( $TGROUP , "Size" , DllStructGetSize ( $TGROUP ) )
	DllStructSetData ( $TGROUP , "Mask" , $IMASK )
	DllStructSetData ( $TGROUP , "Align" , $AALIGN [ $IALIGN ] )
	DllStructSetData ( $TGROUP , "State" , $ISTATE )
	DllStructSetData ( $TGROUP , "StateMask" , $ISTATE )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $LVM_SETGROUPINFO , $IGROUPID , $TGROUP , $THEADER , False , 3 )
	DllStructSetData ( $TGROUP , "Mask" , $LVGF_GROUPID )
	DllStructSetData ( $TGROUP , "GroupID" , $IGROUPID )
	__GUICTRL_SENDMSG ( $HWND , $LVM_SETGROUPINFO , 0 , $TGROUP , 0 , False , + 4294967295 )
	_WINAPI_INVALIDATERECT ( $HWND )
	Return $IRET <> 0
EndFunc
Func _GUICTRLLISTVIEW_SETITEMCHECKED ( $HWND , $IINDEX , $BCHECK = True )
	Local $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$IMSG = $LVM_SETITEMW
	Else
		$IMSG = $LVM_SETITEMA
	EndIf
	Local $TITEM = $__G_TLISTVIEWITEM
	If ( $BCHECK ) Then
		DllStructSetData ( $TITEM , "State" , 8192 )
	Else
		DllStructSetData ( $TITEM , "State" , 4096 )
	EndIf
	DllStructSetData ( $TITEM , "StateMask" , 61440 )
	DllStructSetData ( $TITEM , "Mask" , $LVIF_STATE )
	DllStructSetData ( $TITEM , "SubItem" , 0 )
	Local $IINDEXMAX = $IINDEX
	If $IINDEX = + 4294967295 Then
		$IINDEX = 0
		$IINDEXMAX = _GUICTRLLISTVIEW_GETITEMCOUNT ( $HWND ) + 4294967295
	EndIf
	Local $IRET
	For $X = $IINDEX To $IINDEXMAX
		DllStructSetData ( $TITEM , "Item" , $X )
		$IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , 0 , False , + 4294967295 )
		If $IRET = 0 Then ExitLoop
	Next
	Return $IRET <> 0
EndFunc
Func _GUICTRLLISTVIEW_SETITEMCOUNT ( $HWND , $IITEMS )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $LVM_SETITEMCOUNT , $IITEMS , BitOR ( $LVSICF_NOINVALIDATEALL , $LVSICF_NOSCROLL ) ) <> 0
	Else
		Return GUICtrlSendMsg ( $HWND , $LVM_SETITEMCOUNT , $IITEMS , BitOR ( $LVSICF_NOINVALIDATEALL , $LVSICF_NOSCROLL ) ) <> 0
	EndIf
EndFunc
Func _GUICTRLLISTVIEW_SETITEMEX ( $HWND , ByRef $TITEM , $INESTED = 0 )
	Local $TBUFFER , $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$TBUFFER = $__G_TLISTVIEWBUFFER
		$IMSG = $LVM_SETITEMW
	Else
		$TBUFFER = $__G_TLISTVIEWBUFFERANSI
		$IMSG = $LVM_SETITEMA
	EndIf
	Local $IBUFFER = 0
	If $INESTED Then
		$TBUFFER = 0
		DllStructSetData ( $TITEM , "Text" , 0 )
	Else
		If DllStructGetData ( $TITEM , "Text" ) <> + 4294967295 Then
			$IBUFFER = DllStructGetSize ( $TBUFFER )
		Else
		EndIf
	EndIf
	DllStructSetData ( $TITEM , "TextMax" , $IBUFFER )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , $TBUFFER , False , + 4294967295 )
	Return $IRET <> 0
EndFunc
Func _GUICTRLLISTVIEW_SETITEMGROUPID ( $HWND , $IINDEX , $IGROUPID )
	Local $TITEM = $__G_TLISTVIEWITEM
	DllStructSetData ( $TITEM , "Mask" , $LVIF_GROUPID )
	DllStructSetData ( $TITEM , "Item" , $IINDEX )
	DllStructSetData ( $TITEM , "SubItem" , 0 )
	DllStructSetData ( $TITEM , "GroupID" , $IGROUPID )
	Return _GUICTRLLISTVIEW_SETITEMEX ( $HWND , $TITEM , 1 )
EndFunc
Func _GUICTRLLISTVIEW_SETITEMSELECTED ( $HWND , $IINDEX , $BSELECTED = True , $BFOCUSED = False )
	Local $TITEM = $__G_TLISTVIEWITEM
	Local $ISELECTED = 0 , $IFOCUSED = 0
	If ( $BSELECTED = True ) Then $ISELECTED = $LVIS_SELECTED
	If ( $BFOCUSED = True And $IINDEX <> + 4294967295 ) Then $IFOCUSED = $LVIS_FOCUSED
	DllStructSetData ( $TITEM , "Mask" , $LVIF_STATE )
	DllStructSetData ( $TITEM , "Item" , $IINDEX )
	DllStructSetData ( $TITEM , "SubItem" , 0 )
	DllStructSetData ( $TITEM , "State" , BitOR ( $ISELECTED , $IFOCUSED ) )
	DllStructSetData ( $TITEM , "StateMask" , BitOR ( $LVIS_SELECTED , $IFOCUSED ) )
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $LVM_SETITEMSTATE , $IINDEX , $TITEM , 0 , False , + 4294967295 )
	Return $IRET <> 0
EndFunc
Func _GUICTRLLISTVIEW_SETITEMTEXT ( $HWND , $IINDEX , $STEXT , $ISUBITEM = 0 )
	Local $IRET
	If $ISUBITEM = + 4294967295 Then
		Local $SSEPARATORCHAR = Opt ( "GUIDataSeparatorChar" )
		Local $I_COLS = _GUICTRLLISTVIEW_GETCOLUMNCOUNT ( $HWND )
		Local $A_TEXT = StringSplit ( $STEXT , $SSEPARATORCHAR )
		If $I_COLS > $A_TEXT [ 0 ] Then $I_COLS = $A_TEXT [ 0 ]
		For $I = 1 To $I_COLS
			$IRET = _GUICTRLLISTVIEW_SETITEMTEXT ( $HWND , $IINDEX , $A_TEXT [ $I ] , $I + 4294967295 )
			If Not $IRET Then ExitLoop
		Next
		Return $IRET
	EndIf
	Local $TBUFFER , $IMSG
	If _GUICTRLLISTVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$TBUFFER = $__G_TLISTVIEWBUFFER
		$IMSG = $LVM_SETITEMW
	Else
		$TBUFFER = $__G_TLISTVIEWBUFFERANSI
		$IMSG = $LVM_SETITEMA
	EndIf
	Local $TITEM = $__G_TLISTVIEWITEM
	DllStructSetData ( $TBUFFER , 1 , $STEXT )
	DllStructSetData ( $TITEM , "Mask" , $LVIF_TEXT )
	DllStructSetData ( $TITEM , "Item" , $IINDEX )
	DllStructSetData ( $TITEM , "SubItem" , $ISUBITEM )
	$IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , $TBUFFER , False , 6 , False , + 4294967295 )
	Return $IRET <> 0
EndFunc
#Au3Stripper_Ignore_Funcs=__GUICtrlListView_Sort
Func __GUICTRLLISTVIEW_SORT ( $NITEM1 , $NITEM2 , $HWND )
	Local $IINDEX , $SVAL1 , $SVAL2 , $NRESULT
	Local $TBUFFER , $IMSG
	If $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 0 ] Then
		$TBUFFER = $__G_TLISTVIEWBUFFER
		$IMSG = $LVM_GETITEMTEXTW
	Else
		$TBUFFER = $__G_TLISTVIEWBUFFERANSI
		$IMSG = $LVM_GETITEMTEXTA
	EndIf
	Local $TITEM = $__G_TLISTVIEWITEM
	For $X = 1 To $__G_ALISTVIEWSORTINFO [ 0 ] [ 0 ]
		If $HWND = $__G_ALISTVIEWSORTINFO [ $X ] [ 1 ] Then
			$IINDEX = $X
			ExitLoop
		EndIf
	Next
	If $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 3 ] = $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 4 ] Then
		If Not $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 7 ] Then
			$__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 5 ] *= + 4294967295
			$__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 7 ] = 1
		EndIf
	Else
		$__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 7 ] = 1
	EndIf
	$__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 6 ] = $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 3 ]
	DllStructSetData ( $TITEM , "Mask" , $LVIF_TEXT )
	DllStructSetData ( $TITEM , "SubItem" , $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 3 ] )
	__GUICTRL_SENDMSG ( $HWND , $IMSG , $NITEM1 , $TITEM , $TBUFFER , False , 6 , True )
	$SVAL1 = DllStructGetData ( $TBUFFER , 1 )
	__GUICTRL_SENDMSG ( $HWND , $IMSG , $NITEM2 , $TITEM , $TBUFFER , False , 6 , True )
	$SVAL2 = DllStructGetData ( $TBUFFER , 1 )
	If $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 8 ] = 1 Then
		If ( StringIsFloat ( $SVAL1 ) Or StringIsInt ( $SVAL1 ) ) Then $SVAL1 = Number ( $SVAL1 )
		If ( StringIsFloat ( $SVAL2 ) Or StringIsInt ( $SVAL2 ) ) Then $SVAL2 = Number ( $SVAL2 )
	EndIf
	If $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 8 ] < 2 Then
		$NRESULT = 0
		If $SVAL1 < $SVAL2 Then
			$NRESULT = + 4294967295
		ElseIf $SVAL1 > $SVAL2 Then
			$NRESULT = 1
		EndIf
	Else
		$NRESULT = DllCall ( "shlwapi.dll" , "int" , "StrCmpLogicalW" , "wstr" , $SVAL1 , "wstr" , $SVAL2 ) [ 0 ]
	EndIf
	$NRESULT = $NRESULT * $__G_ALISTVIEWSORTINFO [ $IINDEX ] [ 5 ]
	Return $NRESULT
EndFunc
Global Const $TCS_FIXEDWIDTH = 1024
Global Const $TCM_FIRST = 4864
Global Const $TCM_GETCURFOCUS = ( $TCM_FIRST + 47 )
Global Const $TCM_SETCURFOCUS = ( $TCM_FIRST + 48 )
Func _GUICTRLTAB_GETCURFOCUS ( $HWND )
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $TCM_GETCURFOCUS )
	Else
		Return GUICtrlSendMsg ( $HWND , $TCM_GETCURFOCUS , 0 , 0 )
	EndIf
EndFunc
Func _GUICTRLTAB_SETCURFOCUS ( $HWND , $IINDEX )
	If IsHWnd ( $HWND ) Then
		_SENDMESSAGE ( $HWND , $TCM_SETCURFOCUS , $IINDEX )
	Else
		GUICtrlSendMsg ( $HWND , $TCM_SETCURFOCUS , $IINDEX , 0 )
	EndIf
EndFunc
Global Const $TVS_HASBUTTONS = 1
Global Const $TVS_HASLINES = 2
Global Const $TVS_LINESATROOT = 4
Global Const $TVS_CHECKBOXES = 256
Global Const $TVGN_ROOT = 0
Global Const $TVGN_NEXT = 1
Global Const $TVGN_PARENT = 3
Global Const $TVGN_CHILD = 4
Global Const $TVGN_CARET = 9
Global Const $TVIF_TEXT = 1
Global Const $TVIF_STATE = 8
Global Const $TVIF_HANDLE = 16
Global Const $TVIS_CHECKED = 8192
Global Const $TV_FIRST = 4352
Global Const $TVM_GETNEXTITEM = $TV_FIRST + 10
Global Const $TVM_GETITEMA = $TV_FIRST + 12
Global Const $TVM_SETITEMA = $TV_FIRST + 13
Global Const $TVM_GETITEMW = $TV_FIRST + 62
Global Const $TVM_SETITEMW = $TV_FIRST + 63
Global Const $TVM_GETUNICODEFORMAT = 8192 + 6
Global $__G_TTVBUFFER , $__G_TTVBUFFERANSI
Global $__G_TTVITEMEX = DllStructCreate ( $TAGTVITEMEX )
Func _GUICTRLTREEVIEW_GETCHECKED ( $HWND , $HITEM )
	If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
	Local $TITEM = $__G_TTVITEMEX
	DllStructSetData ( $TITEM , "Mask" , $TVIF_STATE )
	DllStructSetData ( $TITEM , "hItem" , $HITEM )
	__GUICTRLTREEVIEW_GETITEM ( $HWND , $TITEM )
	Return BitAND ( DllStructGetData ( $TITEM , "State" ) , $TVIS_CHECKED ) = $TVIS_CHECKED
EndFunc
Func _GUICTRLTREEVIEW_GETCHILDCOUNT ( $HWND , $HITEM )
	If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
	Local $IRET = 0
	Local $HNEXT = _GUICTRLTREEVIEW_GETFIRSTCHILD ( $HWND , $HITEM )
	If $HNEXT = 0 Then Return + 4294967295
	Do
		$IRET += 1
		$HNEXT = _GUICTRLTREEVIEW_GETNEXTSIBLING ( $HWND , $HNEXT )
	Until $HNEXT = 0
	Return $IRET
EndFunc
Func _GUICTRLTREEVIEW_GETFIRSTCHILD ( $HWND , $HITEM )
	If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
	If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
	Return _SENDMESSAGE ( $HWND , $TVM_GETNEXTITEM , $TVGN_CHILD , $HITEM , 0 , "wparam" , "handle" , "handle" )
EndFunc
Func _GUICTRLTREEVIEW_GETFIRSTITEM ( $HWND )
	If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
	Return _SENDMESSAGE ( $HWND , $TVM_GETNEXTITEM , $TVGN_ROOT , 0 , 0 , "wparam" , "lparam" , "handle" )
EndFunc
Func __GUICTRLTREEVIEW_GETITEM ( $HWND , ByRef $TITEM )
	Local $IMSG
	If _GUICTRLTREEVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$IMSG = $TVM_GETITEMW
	Else
		$IMSG = $TVM_GETITEMA
	EndIf
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , 0 , True )
	Return $IRET <> 0
EndFunc
Func _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM = Null )
	If IsHWnd ( $HWND ) Then
		If $HITEM = Null Then $HITEM = _SENDMESSAGE ( $HWND , $TVM_GETNEXTITEM , $TVGN_ROOT , 0 , 0 , "wparam" , "lparam" , "handle" )
	Else
		If $HITEM = Null Then
			$HITEM = Ptr ( GUICtrlSendMsg ( $HWND , $TVM_GETNEXTITEM , $TVGN_ROOT , 0 ) )
		Else
			Local $HTEMPITEM = GUICtrlGetHandle ( $HITEM )
			If $HTEMPITEM And Not IsPtr ( $HITEM ) Then
				$HITEM = $HTEMPITEM
			Else
				SetExtended ( 1 )
			EndIf
		EndIf
	EndIf
	Return $HITEM
EndFunc
Func _GUICTRLTREEVIEW_GETNEXT ( $HWND , $HITEM )
	If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
	Local $HRESULT = 0
	If $HITEM <> 0 Then
		Local $HNEXT = _GUICTRLTREEVIEW_GETFIRSTCHILD ( $HWND , $HITEM )
		If $HNEXT = 0 Then
			$HNEXT = _GUICTRLTREEVIEW_GETNEXTSIBLING ( $HWND , $HITEM )
		EndIf
		Local $HPARENT = $HITEM
		While ( $HNEXT = 0 ) And ( $HPARENT <> 0 )
			$HPARENT = _GUICTRLTREEVIEW_GETPARENTHANDLE ( $HWND , $HPARENT )
			If $HPARENT = 0 Then
				$HNEXT = Ptr ( 0 )
				ExitLoop
			EndIf
			$HNEXT = _GUICTRLTREEVIEW_GETNEXTSIBLING ( $HWND , $HPARENT )
		WEnd
		$HRESULT = $HNEXT
	EndIf
	Return $HRESULT
EndFunc
Func _GUICTRLTREEVIEW_GETNEXTCHILD ( $HWND , $HITEM )
	Return _GUICTRLTREEVIEW_GETNEXTSIBLING ( $HWND , $HITEM )
EndFunc
Func _GUICTRLTREEVIEW_GETNEXTSIBLING ( $HWND , $HITEM )
	If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
	If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
	Return _SENDMESSAGE ( $HWND , $TVM_GETNEXTITEM , $TVGN_NEXT , $HITEM , 0 , "wparam" , "handle" , "handle" )
EndFunc
Func _GUICTRLTREEVIEW_GETPARENTHANDLE ( $HWND , $HITEM = Null )
	If $HITEM = Null Then
		If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
		$HITEM = _SENDMESSAGE ( $HWND , $TVM_GETNEXTITEM , $TVGN_CARET , 0 , 0 , "wparam" , "handle" , "handle" )
		If $HITEM = 0 Then Return 0
	Else
		If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
		If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
	EndIf
	Local $HPARENT = _SENDMESSAGE ( $HWND , $TVM_GETNEXTITEM , $TVGN_PARENT , $HITEM , 0 , "wparam" , "handle" , "handle" )
	Return $HPARENT
EndFunc
Func _GUICTRLTREEVIEW_GETTEXT ( $HWND , $HITEM = Null )
	If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
	Local $TITEM = $__G_TTVITEMEX
	Local $TTEXT , $IMSG
	Local $BUNICODE = _GUICTRLTREEVIEW_GETUNICODEFORMAT ( $HWND )
	If $BUNICODE Then
		$TTEXT = $__G_TTVBUFFER
		$IMSG = $TVM_GETITEMW
	Else
		$TTEXT = $__G_TTVBUFFERANSI
		$IMSG = $TVM_GETITEMA
	EndIf
	DllStructSetData ( $TTEXT , 1 , "" )
	DllStructSetData ( $TITEM , "Mask" , $TVIF_TEXT )
	DllStructSetData ( $TITEM , "hItem" , $HITEM )
	__GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , $TTEXT , False , 5 , True )
	Return DllStructGetData ( $TTEXT , 1 )
EndFunc
Func _GUICTRLTREEVIEW_GETUNICODEFORMAT ( $HWND )
	If Not IsDllStruct ( $__G_TTVBUFFER ) Then
		$__G_TTVBUFFER = DllStructCreate ( "wchar Text[4096]" )
		$__G_TTVBUFFERANSI = DllStructCreate ( "char Text[4096]" , DllStructGetPtr ( $__G_TTVBUFFER ) )
	EndIf
	If IsHWnd ( $HWND ) Then
		Return _SENDMESSAGE ( $HWND , $TVM_GETUNICODEFORMAT ) <> 0
	Else
		Return GUICtrlSendMsg ( $HWND , $TVM_GETUNICODEFORMAT , 0 , 0 ) <> 0
	EndIf
EndFunc
Func _GUICTRLTREEVIEW_SETCHECKED ( $HWND , $HITEM , $BCHECK = True )
	If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
	Local $TITEM = $__G_TTVITEMEX
	DllStructSetData ( $TITEM , "Mask" , $TVIF_STATE )
	DllStructSetData ( $TITEM , "hItem" , $HITEM )
	If $BCHECK Then
		DllStructSetData ( $TITEM , "State" , 8192 )
	Else
		DllStructSetData ( $TITEM , "State" , 4096 )
	EndIf
	DllStructSetData ( $TITEM , "StateMask" , 61440 )
	Return __GUICTRLTREEVIEW_SETITEM ( $HWND , $TITEM )
EndFunc
Func __GUICTRLTREEVIEW_SETITEM ( $HWND , ByRef $TITEM )
	Local $IMSG
	If _GUICTRLTREEVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$IMSG = $TVM_SETITEMW
	Else
		$IMSG = $TVM_SETITEMA
	EndIf
	Local $IRET = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM )
	Return $IRET <> 0
EndFunc
Func _GUICTRLTREEVIEW_SETTEXT ( $HWND , $HITEM = Null , $STEXT = "" )
	If Not IsHWnd ( $HITEM ) Then $HITEM = _GUICTRLTREEVIEW_GETITEMHANDLE ( $HWND , $HITEM )
	If @error Or $STEXT = "" Then Return SetError ( @error + 10 , 0 , False )
	Local $TITEM = $__G_TTVITEMEX
	Local $TBUFFER , $IMSG
	If _GUICTRLTREEVIEW_GETUNICODEFORMAT ( $HWND ) Then
		$TBUFFER = $__G_TTVBUFFER
		$IMSG = $TVM_SETITEMW
	Else
		$TBUFFER = $__G_TTVBUFFERANSI
		$IMSG = $TVM_SETITEMA
	EndIf
	DllStructSetData ( $TBUFFER , "Text" , $STEXT )
	DllStructSetData ( $TITEM , "Mask" , BitOR ( $TVIF_HANDLE , $TVIF_TEXT ) )
	DllStructSetData ( $TITEM , "hItem" , $HITEM )
	Local $BRESULT = __GUICTRL_SENDMSG ( $HWND , $IMSG , 0 , $TITEM , $TBUFFER , False , 5 )
	Return $BRESULT <> 0
EndFunc
Func _SINGLETON ( $SOCCURRENCENAME , $IFLAG = 0 )
	Local Const $ERROR_ALREADY_EXISTS = 183
	Local Const $SECURITY_DESCRIPTOR_REVISION = 1
	Local $TSECURITYATTRIBUTES = 0
	If BitAND ( $IFLAG , 2 ) Then
		Local $TSECURITYDESCRIPTOR = DllStructCreate ( "byte;byte;word;ptr[4]" )
		Local $ACALL = DllCall ( "advapi32.dll" , "bool" , "InitializeSecurityDescriptor" , "struct*" , $TSECURITYDESCRIPTOR , "dword" , $SECURITY_DESCRIPTOR_REVISION )
		If @error Then Return SetError ( @error , @extended , 0 )
		If $ACALL [ 0 ] Then
			$ACALL = DllCall ( "advapi32.dll" , "bool" , "SetSecurityDescriptorDacl" , "struct*" , $TSECURITYDESCRIPTOR , "bool" , 1 , "ptr" , 0 , "bool" , 0 )
			If @error Then Return SetError ( @error , @extended , 0 )
			If $ACALL [ 0 ] Then
				$TSECURITYATTRIBUTES = DllStructCreate ( $TAGSECURITY_ATTRIBUTES )
				DllStructSetData ( $TSECURITYATTRIBUTES , 1 , DllStructGetSize ( $TSECURITYATTRIBUTES ) )
				DllStructSetData ( $TSECURITYATTRIBUTES , 2 , DllStructGetPtr ( $TSECURITYDESCRIPTOR ) )
				DllStructSetData ( $TSECURITYATTRIBUTES , 3 , 0 )
			EndIf
		EndIf
	EndIf
	Local $AHANDLE = DllCall ( "kernel32.dll" , "handle" , "CreateMutexW" , "struct*" , $TSECURITYATTRIBUTES , "bool" , 1 , "wstr" , $SOCCURRENCENAME )
	If @error Then Return SetError ( @error , @extended , 0 )
	Local $ALASTERROR = DllCall ( "kernel32.dll" , "dword" , "GetLastError" )
	If @error Then Return SetError ( @error , @extended , 0 )
	If $ALASTERROR [ 0 ] = $ERROR_ALREADY_EXISTS Then
		If BitAND ( $IFLAG , 1 ) Then
			DllCall ( "kernel32.dll" , "bool" , "CloseHandle" , "handle" , $AHANDLE [ 0 ] )
			If @error Then Return SetError ( @error , @extended , 0 )
			Return SetError ( $ALASTERROR [ 0 ] , $ALASTERROR [ 0 ] , 0 )
		Else
			Exit + 4294967295
		EndIf
	EndIf
	Return $AHANDLE [ 0 ]
EndFunc
Global Const $PBS_MARQUEE = 8
Global Const $PBS_SMOOTH = 1
Global Const $SS_LEFT = 0
Global Const $SS_CENTER = 1
Global Const $SS_BLACKFRAME = 7
Global Const $SS_NOTIFY = 256
Func _STRINGREPEAT ( $SSTRING , $IREPEATCOUNT )
	$IREPEATCOUNT = Int ( $IREPEATCOUNT )
	If $IREPEATCOUNT = 0 Then Return ""
	If StringLen ( $SSTRING ) < 1 Or $IREPEATCOUNT < 0 Then Return SetError ( 1 , 0 , "" )
	Local $SRESULT = ""
	While $IREPEATCOUNT > 1
		If BitAND ( $IREPEATCOUNT , 1 ) Then $SRESULT &= $SSTRING
		$SSTRING &= $SSTRING
		$IREPEATCOUNT = BitShift ( $IREPEATCOUNT , 1 )
	WEnd
	Return $SSTRING & $SRESULT
EndFunc
Global Const $WS_MINIMIZEBOX = 131072
Global Const $WS_SYSMENU = 524288
Global Const $WS_VSCROLL = 2097152
Global Const $WS_BORDER = 8388608
Global Const $WS_CAPTION = 12582912
Global Const $WS_OVERLAPPEDWINDOW = 13565952
Global Const $WS_CLIPSIBLINGS = 67108864
Global Const $WS_DISABLED = 134217728
Global Const $WS_POPUP = 2147483648
Global Const $WS_POPUPWINDOW = 2156396544
Global Const $WS_EX_TOOLWINDOW = 128
Global Const $WS_EX_TOPMOST = 8
Global Const $GUI_SS_DEFAULT_GUI = 2160721920
Global Const $HGDI_ERROR = Ptr ( + 4294967295 )
Global Const $INVALID_HANDLE_VALUE = Ptr ( + 4294967295 )
Global Const $KF_EXTENDED = 256
Global Const $KF_ALTDOWN = 8192
Global Const $KF_UP = 32768
Global Const $LLKHF_EXTENDED = BitShift ( $KF_EXTENDED , 8 )
Global Const $LLKHF_ALTDOWN = BitShift ( $KF_ALTDOWN , 8 )
Global Const $LLKHF_UP = BitShift ( $KF_UP , 8 )
Func _WINAPI_GETMODULEFILENAMEEX ( $HPROCESS , $HMODULE = 0 )
	Local $ACALL = DllCall ( @SystemDir & "\psapi.dll" , "dword" , "GetModuleFileNameExW" , "handle" , $HPROCESS , "handle" , $HMODULE , "wstr" , "" , "int" , 4096 )
	If @error Or Not $ACALL [ 0 ] Then Return SetError ( @error + 10 , @extended , "" )
	Return $ACALL [ 3 ]
EndFunc
Func _WINAPI_GETPROCESSFILENAME ( $IPID = 0 )
	If Not $IPID Then $IPID = @AutoItPID
	Local $HPROCESS = DllCall ( "kernel32.dll" , "handle" , "OpenProcess" , "dword" , __CONVPROCESDESIREDACCESS ( $PROCESS_VM_READ ) , "bool" , 0 , "dword" , $IPID )
	If @error Or Not $HPROCESS [ 0 ] Then Return SetError ( @error + 20 , @extended , "" )
	Local $SPATH = _WINAPI_GETMODULEFILENAMEEX ( $HPROCESS [ 0 ] )
	Local $IERROR = @error
	DllCall ( "kernel32.dll" , "bool" , "CloseHandle" , "handle" , $HPROCESS [ 0 ] )
	If $IERROR Then Return SetError ( @error , 0 , "" )
	Return $SPATH
EndFunc
Func _WINAPI_SETWINDOWLONG ( $HWND , $IINDEX , $IVALUE )
	_WINAPI_SETLASTERROR ( 0 )
	Local $SFUNCNAME = "SetWindowLongW"
	If @AutoItX64 Then $SFUNCNAME = "SetWindowLongPtrW"
	Local $ACALL = DllCall ( "user32.dll" , "long_ptr" , $SFUNCNAME , "hwnd" , $HWND , "int" , $IINDEX , "long_ptr" , $IVALUE )
	If @error Then Return SetError ( @error , @extended , 0 )
	Return $ACALL [ 0 ]
EndFunc
Func _WINAPI_SETWINDOWTHEME ( $HWND , $SNAME = Default , $SLIST = Default )
	If Not IsString ( $SNAME ) Then $SNAME = Null
	If Not IsString ( $SLIST ) Then $SLIST = Null
	Local $SRESULT = DllCall ( "uxtheme.dll" , "long" , "SetWindowTheme" , "hwnd" , $HWND , "wstr" , $SNAME , "wstr" , $SLIST )
	If @error Then Return SetError ( @error , @extended , 0 )
	If $SRESULT [ 0 ] Then Return SetError ( 10 , $SRESULT [ 0 ] , 0 )
	Return 1
EndFunc
AutoItSetOption ( "GUICloseOnESC" , 0 )
Global $G_VERSION = "4.2.1"
Global $G_APPWNDTITLE = "GenP v" & $G_VERSION
Global $PATCHSTATESINI = @ScriptDir & "\patch_states.ini"
Global $G_ASTATEQUEUE [ 0 ] [ 5 ]
Global $G_BCRYPTACTIVE = False
Global $G_MAPPVERSIONQUEUE = ObjCreate ( "Scripting.Dictionary" )
Global $G_MWINTRUSTQUEUE = ObjCreate ( "Scripting.Dictionary" )
Global $G_MAPPPRIMARYEXE = ObjCreate ( "Scripting.Dictionary" )
Global $IDSUBPROGRESS = + 4294967295
Global $IDSHOWBETAAPPS = + 4294967295
Global $IDENABLEGOOD1 = + 4294967295
Global $IDENABLENGLFIREWALL = + 4294967295
Global $IDSHOWLAUNCHBAR = + 4294967295
Global $IDOLDERVERDL = + 4294967295
Global $IDFINALCLEANCHECK = + 4294967295
Global $G_AALLFILES [ 0 ] [ 6 ]
Global $G_HAPPSBAR = 0
Global $G_AAPPSBARBTNS [ 0 ] [ 2 ]
Global $G_BAPPSBARBUILT = False
Global $G_IDAPPSBARMINBTN = + 4294967295
Global $G_IDAPPSBARCONFIGBTN = + 4294967295
Global $G_MCHECKEDSTATE = ObjCreate ( "Scripting.Dictionary" )
Global $G_BSEARCHCOMPLETED = False
Global $G_BUPDATENOTICESHOWN = False
Global $G_IDOPTIONSPROGRESS = + 4294967295
Global $G_SREQUIRESGOOD1FILES = "|"
Global Const $G_ILOGTABINDEX = 7
If _SINGLETON ( $G_APPWNDTITLE , 1 ) = 0 Then
	Exit
EndIf
Global $MYLVGROUPISEXPANDED = True
Global $G_AGROUPIDS [ 0 ]
Global $FINTERRUPT = 0
Global $FILESTOPATCH [ 0 ] [ 1 ] , $FILESTOPATCHNULL [ 0 ] [ 1 ]
Global $FILESTORESTORE [ 0 ] [ 1 ] , $FFILESLISTED = 0
Global $MYHGUI , $HTAB , $HMAINTAB , $HLOGTAB , $IDMSG , $IDLISTVIEW , $G_IDLISTVIEW , $IDBUTTONSEARCH , $IDBUTTONSTOP
Global $G_HMSGBOXHOOK = 0 , $G_PMSGBOXCBT = 0
Global $IDBUTTONCUSTOMFOLDER , $IDBTNCURE , $IDBTNDESELECTALL , $LISTVIEWSELECTFLAG = 1
Global $IDBTNMODIFIED = 0
Global $IDBTNUPDATEHOSTS , $IDMEMO , $TIMESTAMP , $IDLOG , $IDBTNRESTORE , $IDBTNCOPYLOG , $IDFINDACC
Global $IDENABLEMD5 , $IDONLYAFOLDERS , $IDBTNSAVEOPTIONS , $IDCUSTOMDOMAINLISTLABEL , $IDCUSTOMDOMAINLISTINPUT
Global $HPOPUPTAB , $IDBTNREMOVEAGS , $IDBTNCLEANHOSTS , $IDBTNEDITHOSTS , $IDLABELEDITHOSTS , $SEDITHOSTSTEXT , $IDBTNRESTOREHOSTS , $IDBTNAUTOUPDATEHOSTS
Global $G_ATOOLCTRLS , $G_AOPTCTRLS , $G_ACHECKCTRLS , $IDTRIGGERCAPTURELAUNCH
Global $IDBTNPROXYSETUP , $IDBTNPROXYTARGETING , $IDBTNPROXYSTARTSTOP , $IDBTNPROXYOPENLOG , $IDBTNPROXYREMOVE
Global $G_IDLBLPROXYSTATUS = 0
#Au3Stripper_Ignore_Variables=$g_sMITM_DIR,$g_sMITM_EXE,$g_sMITM_SCRIPT,$g_sMITM_LOG,$g_sMITM_PORT,$g_sMITM_PROXY,$g_sMITM_CERT_NAME,$g_iMitmproxyPID,$g_sOVD_DIR,$g_sOVD_EXE
Global Const $G_SMITM_DIR = @AppDataCommonDir & "\GenP\mitmproxy"
Global Const $G_SMITM_EXE = $G_SMITM_DIR & "\mitmdump.exe"
Global Const $G_SMITM_SCRIPT = $G_SMITM_DIR & "\mitmproxy_genuine_fullguard.py"
Global Const $G_SOVD_DIR = @TempDir & "\GenP_OVD"
Global Const $G_SOVD_EXE = $G_SOVD_DIR & "\main.exe"
Global Const $G_SMITM_LOG = $G_SMITM_DIR & "\mitmdump.log"
Global $G_SMITM_PORT = "8080"
Global $G_SMITM_PROXY = "127.0.0.1:8080"
Global Const $G_SMITM_CERT_NAME = "mitmproxy"
Global $G_IMITMPROXYPID = 0
Global $G_SLASTCERTERROR = ""
Global $G_HMITMLOGWIN = 0
Global $G_HMITMRICHEDIT = 0
Global $G_IDBTNLOGCLOSE = 0
Global $G_IDBTNLOGCLEAR = 0
Global $G_IDBTNLOGADDTOHOSTS = 0
Global $G_IDLBLLOGSTATUS = 0
Global $G_BMITMLOGWINDOWEXISTS = False
Global $G_BHOSTSINJECTINPROGRESS = False
Global $G_IMITMAPPENDCOUNTER = 0
Global Const $G_IMITMLOGCHARCAP = 500000
#Au3Stripper_Ignore_Variables=$g_sHAU_TASK_NAME,$g_sHAU_PS1_TARGET,$g_sHAU_LOG_TARGET,$g_iHAU_METHOD_NONE,$g_iHAU_METHOD_BASIC,$g_iHAU_METHOD_ADVANCED
Global Const $G_SHAU_TASK_NAME = "UpdateHostsFile"
Global Const $G_SHAU_PS1_TARGET = @WindowsDir & "\System32\drivers\etc\UpdateHostsFile.ps1"
Global Const $G_SHAU_LOG_TARGET = @WindowsDir & "\System32\drivers\etc\UpdateHostsFile.log"
Global Const $G_IHAU_METHOD_NONE = 0
Global Const $G_IHAU_METHOD_BASIC = 1
Global Const $G_IHAU_METHOD_ADVANCED = 2
#Au3Stripper_Ignore_Variables=$g_sGUDE_DIR,$g_sGUDE_TASK_NAME,$g_sGUDE_PS1_TARGET,$g_sGUDE_LOG_TARGET
Global Const $G_SGUDE_DIR = @AppDataCommonDir & "\GenP\gude"
Global Const $G_SGUDE_TASK_NAME = "GenP Gude Log Cleanup"
Global Const $G_SGUDE_PS1_TARGET = $G_SGUDE_DIR & "\RemoveGudeLogs.ps1"
Global Const $G_SGUDE_LOG_TARGET = $G_SGUDE_DIR & "\RemoveGudeLogs.log"
Global $SREMOVEAGSTEXT , $IDLABELREMOVEAGS , $SCLEANFIREWALLTEXT , $IDLABELCLEANFIREWALL , $IDBTNOPENWF , $IDBTNCREATEFW , $IDBTNREMOVEFW , $IDBTNTOGGLEFW
Global $SRUNTIMEINSTALLERTEXT , $IDLABELRUNTIMEINSTALLER , $IDBTNTOGGLERUNTIMEINSTALLER , $SWINTRUSTTEXT , $IDLABELWINTRUST , $IDBTNTOGGLEWINTRUST , $IDBTNDEVOVERRIDE
Global $IDBTNAGSINFO , $IDBTNFIREWALLINFO , $IDBTNHOSTSINFO , $IDBTNRUNTIMEINFO , $IDBTNWINTRUSTINFO
#Au3Stripper_Ignore_Variables=$g_aHitPatternsThisFile
Global $G_AHITPATTERNSTHISFILE [ 0 ]
Global $G_IDHYPERLINKMAIN , $G_IDHYPERLINKOPTIONS , $G_IDHYPERLINKPOPUP , $G_IDHYPERLINKLOG
Global $G_IDHYPERLINKFW = 0 , $G_IDHYPERLINKHOSTS = 0 , $G_IDHYPERLINKWT = 0 , $G_IDHYPERLINKAGS = 0 , $G_IDHYPERLINKPROXY = 0
Global $IDBTNCOLLAPSEALL = 0 , $IDBTNEXPANDALL = 0
Global $IDBTNCHECKALL = 0 , $IDBTNUNCHECKALL = 0
Global $IDBTNCHECKUNPATCHED = 0 , $IDBTNCHECKPATCHED = 0 , $IDBTNREFRESH = 0
Global $G_BBETAPATCHEDTHISRUN = False
Global $G_BLIGHTROOMCLOUDTHISRUN = False
Global $IDRESETONSAVE = 0
Global $IDCLEARLICCACHES = 0
Global $IDRECONCILESTATES = 0
Global $IDCREATESTATES = 0
Global $IDUSECUSTOMDEFAULT = 0
Global $IDBTNSETCUSTOMPATH = 0
Global $IDOPTIONSREMINDER = 0
Global $G_MOPTIONSSNAPSHOT = 0
Global $G_BOPTIONSDIRTY = False
Global $G_IOPTIONSPOLLTICK = 0
Global $G_BISPATCHING = False
Global $G_BUXPHANDLEDFILE = False
Global $G_BPENDINGINFORESET = False
Global $G_BINMODIFIEDMODE = False
Global $G_BAUTOPATCHPENDING = False
Global $G_BAUTOPATCHRUN = False
Global $G_APPCOUNT = 0
Global $G_FILESTOPATCHCOUNT = 0
Global $G_DOTCOUNTER = 0
Global $G_MSCANNEDAPPS = 0
Global $G_MBLOCKEDPARENTS = 0
Global $G_MBLOCKEDAPPPATHS = 0
Global $G_SLASTSCANDIR = ""
Global $G_BSTATUSSCREENREADY = False
Global $G_BISHIGHDPISCALINGACTIVE = False
Global $G_BFIRSTFILELOGGAP = True
Global $IDBTNDUMMYAGS = 0
Global $IDBTNRESTOREAGS = 0
Global $IDBTNSETTRUSTPATH = 0
Global $IDLABELTRUSTPATH = 0
Global $G_SWINTRUSTPATH
Global Const $G_SWT_IFEO = "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options"
Global Const $G_SWT_SXS = "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\SideBySide"
Global Const $G_SWT_WT64 = "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Cryptography\Wintrust\Config"
Global Const $G_SWT_WT32 = "HKEY_LOCAL_MACHINE\SOFTWARE\Wow6432Node\Microsoft\Cryptography\Wintrust\Config"
Global $SINIPATH = @ScriptDir & "\config.ini"
If Not FileExists ( $SINIPATH ) Then
	FileInstall ( "config.ini" , @ScriptDir & "\config.ini" )
EndIf
Global $CONFIGVERVAR = IniRead ( $SINIPATH , "Info" , "ConfigVer" , "????" )
Global $G_AEXPECTEDCOUNTS [ 6 ] [ 2 ] = [ [ "TargetFiles" , 80 ] , [ "RuntimeInstallers" , 2 ] , [ "FirewallTrust" , 36 ] , [ "DefaultPatterns" , 1 ] , [ "CustomPatterns" , 58 ] , [ "Patches" , 153 ] ]
Local $SCFGPROBLEM = _CONFIGHEALTHPROBLEM ( )
If $SCFGPROBLEM <> "" Then
	MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR , $MB_SYSTEMMODAL ) , "GenP - Config Problem" , $SCFGPROBLEM )
	If Not FileExists ( $SINIPATH ) Then Exit
Else
	Local $SCOUNTPROBLEM = _CONFIGCOUNTPROBLEMS ( )
	If $SCOUNTPROBLEM <> "" Then
		MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "GenP - Config Incomplete" , "config.ini version matches (" & $G_VERSION & "), but the sections do not" & @CRLF & "contain the expected number of entries for this build:" & @CRLF & @CRLF & $SCOUNTPROBLEM & @CRLF & "The config may be truncated or hand-edited." & @CRLF & "Patching, firewall and hosts results could be incomplete." & @CRLF & "Replace config.ini with the one shipped for " & $G_VERSION & "." )
	EndIf
EndIf
Global $BUSECUSTOMDEFAULT = Number ( IniRead ( $SINIPATH , "Options" , "UseCustomDefault" , "0" ) )
Global $G_SCUSTOMDEFAULTPATH = StringRegExpReplace ( IniRead ( $SINIPATH , "Custom_Default" , "Path" , "" ) , "\\\\+" , "\\" )
Global $G_SPENDINGCUSTOMPATH = $G_SCUSTOMDEFAULTPATH
Global $BUSECUSTOMWINTRUST = Number ( IniRead ( $SINIPATH , "Options" , "UseCustomWinTrust" , "0" ) )
Global $G_SCUSTOMWINTRUSTPATH = StringRegExpReplace ( IniRead ( $SINIPATH , "Custom_WinTrust" , "Path" , "" ) , "\\\\+" , "\\" )
If $BUSECUSTOMWINTRUST = 1 And $G_SCUSTOMWINTRUSTPATH <> "" And FileExists ( $G_SCUSTOMWINTRUSTPATH ) Then
	$G_SWINTRUSTPATH = $G_SCUSTOMWINTRUSTPATH
Else
	$G_SWINTRUSTPATH = @ProgramFilesDir & "\Adobe"
EndIf
$G_SWINTRUSTPATH = StringRegExpReplace ( $G_SWINTRUSTPATH , "\\\\+" , "\\" )
IniDelete ( $SINIPATH , "Options" , "WinTrustPath" )
Global $MYDEFPATH
If $BUSECUSTOMDEFAULT = 1 And $G_SCUSTOMDEFAULTPATH <> "" And FileExists ( $G_SCUSTOMDEFAULTPATH ) Then
	$MYDEFPATH = $G_SCUSTOMDEFAULTPATH
Else
	$MYDEFPATH = @ProgramFilesDir & "\Adobe"
EndIf
$MYDEFPATH = StringRegExpReplace ( $MYDEFPATH , "\\\\+" , "\\" )
IniWrite ( $SINIPATH , "Default" , "Path" , @ProgramFilesDir & "\Adobe" )
If Not FileExists ( $MYDEFPATH ) Or Not StringInStr ( FileGetAttrib ( $MYDEFPATH ) , "D" ) Then
	$MYDEFPATH = StringRegExpReplace ( @ProgramFilesDir & "\Adobe" , "\\\\+" , "\\" )
EndIf
Global $MYREGEXPGLOBALPATTERNSEARCHCOUNT = 0 , $COUNT = 0 , $IDPROGRESSBAR
Global $AOUTHEXGLOBALARRAY [ 0 ] , $ANULLARRAY [ 0 ] , $AINHEXARRAY [ 0 ]
Global $SZ_TYPE , $BFOUNDACRO32 = False , $BFOUNDGENERICARM = False , $ASPECIALFILES , $SSPECIALFILES = "|"
Global $PROGRESSFILECOUNTSCALE , $FILESEARCHEDCOUNT
Global $BFINDACC = IniRead ( $SINIPATH , "Options" , "FindACC" , "1" )
Global $BENABLEMD5 = 1
Global $BONLYAFOLDERS = IniRead ( $SINIPATH , "Options" , "OnlyDefaultFolders" , "1" )
Global $BSHOWBETAAPPS = IniRead ( $SINIPATH , "Options" , "ShowBetaApps" , "1" )
Global $BENABLEGOOD1 = IniRead ( $SINIPATH , "Options" , "EnableGood1" , "1" )
Global $BCLEARLICCACHES = IniRead ( $SINIPATH , "Options" , "ClearLicenseCaches" , "1" )
Global $BSHOWLAUNCHBAR = Number ( IniRead ( $SINIPATH , "Options" , "ShowLaunchBar" , "0" ) )
Global $G_IAPPSBARX = Number ( IniRead ( $SINIPATH , "Options" , "LaunchBarX" , "-1" ) )
Global $G_IAPPSBARY = Number ( IniRead ( $SINIPATH , "Options" , "LaunchBarY" , "-1" ) )
Global $G_STOOLBARAPPS = IniRead ( $PATCHSTATESINI , "Info" , "ToolbarApps" , "" )
Global $BENABLENGLFIREWALL = IniRead ( $SINIPATH , "Options" , "NGLFirewall" , "0" )
Global $G_ANGLRELATIVEPATHS [ 9 ] = [ "Common Files\Adobe\Adobe Desktop Common\NGL\adobe_licensing_wf.exe" , "Common Files\Adobe\Adobe Desktop Common\NGL\adobe_licensing_wf_helper.exe" , "Common Files\Adobe\Adobe Desktop Common\LCC\adobe_licensing_helper.exe" , "Adobe\Adobe Substance 3D Modeler\ngl\mangl\NGLWF_CCD\adobe_licensing_wf.exe" , "Adobe\Adobe Substance 3D Modeler\ngl\mangl\NGLWF_CCD\adobe_licensing_wf_helper.exe" , "Adobe\Adobe Substance 3D Modeler\ngl\mangl\LCC\adobe_licensing_helper.exe" , "Adobe\Adobe Substance 3D Modeler Beta\ngl\mangl\NGLWF_CCD\adobe_licensing_wf.exe" , "Adobe\Adobe Substance 3D Modeler Beta\ngl\mangl\NGLWF_CCD\adobe_licensing_wf_helper.exe" , "Adobe\Adobe Substance 3D Modeler Beta\ngl\mangl\LCC\adobe_licensing_helper.exe" ]
Global $G_SEDITION = IniRead ( $SINIPATH , "Options" , "Edition" , "GenP" )
Global $G_STHIRDPARTYFIREWALL = ""
Global $SDEFAULTDOMAINLISTURL = "https://a.dove.isdumb.one/list.txt"
Global $SCURRENTDOMAINLISTURL = IniRead ( $SINIPATH , "Options" , "CustomDomainListURL" , $SDEFAULTDOMAINLISTURL )
Global $G_IDISPLAYORIENTATIONSCALE = 1
Global $G_IHYPERLINKCLICKTIME = 0
Global Const $STN_CLICKED = 0
Local $TTARGETFILELIST = IniReadSection ( $SINIPATH , "TargetFiles" )
Global $TARGETFILELIST [ 0 ]
If Not @error Then
	ReDim $TARGETFILELIST [ $TTARGETFILELIST [ 0 ] [ 0 ] ]
	For $I = 1 To $TTARGETFILELIST [ 0 ] [ 0 ]
		$TARGETFILELIST [ $I + 4294967295 ] = StringReplace ( $TTARGETFILELIST [ $I ] [ 1 ] , """" , "" )
	Next
EndIf
$ASPECIALFILES = IniReadSection ( $SINIPATH , "CustomPatterns" )
For $I = 1 To UBound ( $ASPECIALFILES ) + 4294967295
	$SSPECIALFILES = $SSPECIALFILES & $ASPECIALFILES [ $I ] [ 0 ] & "|"
	Local $SPATTERNLIST = StringLower ( StringReplace ( StringReplace ( $ASPECIALFILES [ $I ] [ 1 ] , """" , "" ) , " " , "" ) )
	If StringInStr ( $SPATTERNLIST , "good1" ) > 0 Then
		$G_SREQUIRESGOOD1FILES = $G_SREQUIRESGOOD1FILES & StringLower ( $ASPECIALFILES [ $I ] [ 0 ] ) & "|"
	EndIf
Next
Global $G_ASIGNATURE = "r~~z}D99""sus8nl%o|:8myw9qoxz7q sno}9"
If $CMDLINE [ 0 ] = 1 And $CMDLINE [ 1 ] = "-updatehosts" Then
	UPDATEHOSTSFILE ( )
	Exit
EndIf
_INITIALIZEFONTLAYOUTENGINE ( )
Func _CONFIGSECTIONCOUNT ( $SSECTION )
	Local $ASEC = IniReadSection ( $SINIPATH , $SSECTION )
	If @error Then Return 0
	Return $ASEC [ 0 ] [ 0 ]
EndFunc
Func _DEFAULTPATTERNSCOUNT ( )
	Local $SVALS = StringReplace ( IniRead ( $SINIPATH , "DefaultPatterns" , "Values" , "" ) , """" , "" )
	$SVALS = StringStripWS ( $SVALS , 3 )
	If $SVALS = "" Then Return 0
	Local $A = StringSplit ( $SVALS , "," )
	Return $A [ 0 ]
EndFunc
Func _CONFIGHEALTHPROBLEM ( )
	If Not FileExists ( $SINIPATH ) Then
		Return "The required config.ini file is missing from the tool folder." & @CRLF & "GenP must be run from its original self-contained folder (config.ini alongside the exe)."
	EndIf
	Local $SCFGVER = StringStripWS ( StringReplace ( IniRead ( $SINIPATH , "Info" , "ConfigVer" , "" ) , """" , "" ) , 3 )
	If $SCFGVER = "" Then
		Return "config.ini is present but its [Info] ConfigVer entry is missing or unreadable." & @CRLF & "The file may be corrupted or from an incompatible build."
	EndIf
	If $SCFGVER <> $G_VERSION Then
		Return "Tool version and config.ini version mismatch." & @CRLF & "Tool (exe): " & $G_VERSION & "    config.ini: " & $SCFGVER & @CRLF & "Use the config.ini that shipped with this exact build."
	EndIf
	Return ""
EndFunc
Func _CONFIGCOUNTPROBLEMS ( )
	Local $SMSG = ""
	For $I = 0 To UBound ( $G_AEXPECTEDCOUNTS ) + 4294967295
		Local $SSEC = $G_AEXPECTEDCOUNTS [ $I ] [ 0 ]
		Local $IEXPECTED = Number ( $G_AEXPECTEDCOUNTS [ $I ] [ 1 ] )
		Local $IACTUAL
		If $SSEC = "DefaultPatterns" Then
			$IACTUAL = _DEFAULTPATTERNSCOUNT ( )
		Else
			$IACTUAL = _CONFIGSECTIONCOUNT ( $SSEC )
		EndIf
		If $IACTUAL <> $IEXPECTED Then
			$SMSG &= "  [" & $SSEC & "]  expected " & $IEXPECTED & ", found " & $IACTUAL & @CRLF
		EndIf
	Next
	Return $SMSG
EndFunc
Func _CHECKPATCHSTATESVERSION ( )
	If Not FileExists ( $PATCHSTATESINI ) Then
		Return
	EndIf
	Local $SPRIORVERSION = IniRead ( $PATCHSTATESINI , "Info" , "GenPVersion" , "" )
	If $SPRIORVERSION = "" Then
		$SPRIORVERSION = "Unknown (pre-4.0.2)"
	EndIf
	Local $ICURRENT = _VERSIONTONUMBER ( $G_VERSION )
	Local $IPRIOR = _VERSIONTONUMBER ( $SPRIORVERSION )
	If $IPRIOR < $ICURRENT Then
		Local $IRESULT = MsgBox ( BitOR ( $MB_YESNO , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "Version Upgrade Required" , "Your patch_states.ini is incompatible" & @CRLF & "Current GenP " & $G_VERSION & " / Config " & $CONFIGVERVAR & @CRLF & "For proper operation, you MUST:" & @CRLF & "1. Delete patch_states.ini" & @CRLF & "2. Rerun GenP to create a fresh baseline" & @CRLF & @CRLF & "Continuing without this step may cause black screens." & @CRLF & @CRLF & "Delete patch_states.ini now and exit? (Recommended)" )
		If $IRESULT = $IDYES Then
			If FileDelete ( $PATCHSTATESINI ) Then
				IniWrite ( $SINIPATH , "Options" , "CreatedNew" , "0" )
				IniWrite ( $SINIPATH , "Options" , "CreatedNewDate" , "" )
				IniWrite ( $SINIPATH , "Options" , "ReconcileUsed" , "0" )
				IniWrite ( $SINIPATH , "Options" , "ReconcileUsedDate" , "" )
				MsgBox ( $MB_OK , "Cleanup Complete" , "patch_states.ini has been deleted." & @CRLF & @CRLF & "Close and run it again to create fresh baseline." )
				Exit
			Else
				MsgBox ( $MB_ICONERROR , "Error" , "Could not delete patch_states.ini. Check file permissions." )
			EndIf
		Else
			MsgBox ( $MB_ICONWARNING , "Proceeding at Own Risk" , "If you experience issues, delete patch_states.ini and rerun." )
		EndIf
	EndIf
EndFunc
Func _VERSIONTONUMBER ( $SVERSION )
	Local $APARTS = StringSplit ( $SVERSION , "." )
	If @error Or UBound ( $APARTS ) < 3 Then Return 0
	Local $IMAJOR = Number ( $APARTS [ 1 ] )
	Local $IMINOR = Number ( $APARTS [ 2 ] )
	Local $IPATCH = Number ( $APARTS [ 3 ] )
	Return ( $IMAJOR * 1000000 ) + ( $IMINOR * 1000 ) + $IPATCH
EndFunc
_CHECKPATCHSTATESVERSION ( )
GUIRegisterMsg ( $WM_COMMAND , "WM_COMMAND" )
MAINGUI ( )
Local $BHOSTSBAKEXISTS = False
If FileExists ( @WindowsDir & "\System32\drivers\etc\hosts.bak" ) Then
	GUICtrlSetState ( $IDBTNRESTOREHOSTS , $GUI_ENABLE )
	$BHOSTSBAKEXISTS = True
EndIf
If _ISMITMPROXYINSTALLED ( ) Then
	GUICtrlSetState ( $IDBTNPROXYTARGETING , $GUI_ENABLE )
	GUICtrlSetState ( $IDBTNPROXYSTARTSTOP , $GUI_ENABLE )
	GUICtrlSetState ( $IDBTNPROXYOPENLOG , $GUI_ENABLE )
	GUICtrlSetState ( $IDBTNPROXYREMOVE , $GUI_ENABLE )
EndIf
If StringInStr ( FileRead ( @WindowsDir & "\System32\drivers\etc\hosts" ) , "# START - Adobe Blocklist" ) Then
	GUICtrlSetState ( $IDBTNCLEANHOSTS , $GUI_ENABLE )
EndIf
_SHOWUPDATENOTICEIFNEEDED ( )
If $BSHOWLAUNCHBAR Then _REFRESHAPPSTOOLBAR ( )
While 1
	If $G_IDISPLAYORIENTATIONSCALE <> 1 And WinGetTitle ( $MYHGUI ) <> $G_APPWNDTITLE Then
		WinSetTitle ( $MYHGUI , "" , $G_APPWNDTITLE )
	EndIf
	Local $BHOSTSBAKEXISTSNOW
	If FileExists ( @WindowsDir & "\System32\drivers\etc\hosts.bak" ) Then
		$BHOSTSBAKEXISTSNOW = True
	Else
		$BHOSTSBAKEXISTSNOW = False
	EndIf
	If $BHOSTSBAKEXISTSNOW <> $BHOSTSBAKEXISTS Then
		If $BHOSTSBAKEXISTSNOW Then
			GUICtrlSetState ( $IDBTNRESTOREHOSTS , $GUI_ENABLE )
		Else
			GUICtrlSetState ( $IDBTNRESTOREHOSTS , $GUI_DISABLE )
		EndIf
		$BHOSTSBAKEXISTS = $BHOSTSBAKEXISTSNOW
	EndIf
	$G_IOPTIONSPOLLTICK += 1
	If $G_IOPTIONSPOLLTICK >= 50 And Not $G_BISPATCHING Then
		$G_IOPTIONSPOLLTICK = 0
		CHECKOPTIONSCHANGED ( )
	EndIf
	$IDMSG = GUIGetMsg ( )
	If _APPSBAR_DISPATCH ( $IDMSG ) Then ContinueLoop
	If $G_BAUTOPATCHPENDING Then
		$G_BAUTOPATCHPENDING = False
		$G_BAUTOPATCHRUN = True
		$IDMSG = $IDBTNCURE
	EndIf
	Select
	Case $IDMSG = $GUI_EVENT_CLOSE
		GUIDelete ( $MYHGUI )
		_EXIT ( )
	Case $IDMSG = $GUI_EVENT_RESIZED
		ContinueCase
	Case $IDMSG = $GUI_EVENT_RESTORE
		ContinueCase
	Case $IDMSG = $GUI_EVENT_MAXIMIZE
		Local $IWIDTH
		Local $AGUI = WinGetPos ( $MYHGUI )
		Local $ARECT = _GUICTRLLISTVIEW_GETVIEWRECT ( $G_IDLISTVIEW )
		If ( $ARECT [ 2 ] > $AGUI [ 2 ] ) Then
			$IWIDTH = $AGUI [ 2 ] + 4294967221
		Else
			$IWIDTH = $ARECT [ 2 ] + 4294967271
		EndIf
		GUICtrlSendMsg ( $IDLISTVIEW , $LVM_SETCOLUMNWIDTH , 1 , $IWIDTH )
	Case $IDMSG = $IDBUTTONSTOP
		$LISTVIEWSELECTFLAG = 0
		$FINTERRUPT = 1
		_SHOWSTATUSSCREEN ( "stopped" , $G_SLASTSCANDIR )
		Sleep ( 1500 )
		ReDim $G_AALLFILES [ 0 ] [ 6 ]
		$G_BSEARCHCOMPLETED = False
		$G_MCHECKEDSTATE .RemoveAll ( )
		_RESETSCANCOUNTERS ( )
		FILLLISTVIEWWITHINFO ( )
		MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "Waiting for user action." )
		GUICtrlSetState ( $IDBUTTONSTOP , $GUI_HIDE )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_SHOW )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_ENABLE )
		_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_ENABLE )
	Case $IDMSG = $IDBUTTONSEARCH
		$FINTERRUPT = 0
		$G_BISPATCHING = True
		GUICtrlSetData ( $IDLOG , "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP Version: " & $G_VERSION & @CRLF & "Config Version: " & $CONFIGVERVAR & @CRLF )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_HIDE )
		GUICtrlSetState ( $IDBUTTONSTOP , $GUI_SHOW )
		TOGGLELOG ( 0 )
		GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_DISABLE )
		GUICtrlSetState ( $IDLISTVIEW , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNMODIFIED , $GUI_DISABLE )
		GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_DISABLE )
		_SETSTATE ( $G_ACHECKCTRLS , $GUI_DISABLE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_DISABLE )
		_SETSTATE ( $G_AOPTCTRLS , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
		_RESETSCANCOUNTERS ( )
		$G_BFIRSTFILELOGGAP = True
		_SHOWSTATUSSCREEN ( "scanning" , $MYDEFPATH )
		$FILESTOPATCH = $FILESTOPATCHNULL
		$FILESTORESTORE = $FILESTOPATCHNULL
		ReDim $G_AALLFILES [ 0 ] [ 6 ]
		$G_BSEARCHCOMPLETED = False
		$G_MCHECKEDSTATE .RemoveAll ( )
		$TIMESTAMP = TimerInit ( )
		Local $FILECOUNT
		If $BFINDACC = 1 Then
			Local $AACCDIRS [ 2 ]
			$AACCDIRS [ 0 ] = EnvGet ( "ProgramFiles(x86)" ) & "\Common Files\Adobe"
			$AACCDIRS [ 1 ] = EnvGet ( "ProgramFiles" ) & "\Common Files\Adobe"
			For $SAPPSPANELDIR In $AACCDIRS
				If Not FileExists ( $SAPPSPANELDIR ) Then ContinueLoop
				Local $ASIZE = DirGetSize ( $SAPPSPANELDIR , $DIR_EXTENDED )
				If UBound ( $ASIZE ) >= 2 Then
					$FILECOUNT = $ASIZE [ 1 ]
					RECURSIVEFILESEARCH ( $SAPPSPANELDIR , 0 , $FILECOUNT )
					PROGRESSWRITE ( 0 )
				EndIf
			Next
		EndIf
		$ASIZE = DirGetSize ( $MYDEFPATH , $DIR_EXTENDED )
		If UBound ( $ASIZE ) >= 2 Then
			$FILECOUNT = $ASIZE [ 1 ]
			$PROGRESSFILECOUNTSCALE = 100 / $FILECOUNT
			$FILESEARCHEDCOUNT = 0
			PROGRESSWRITE ( 0 )
			RECURSIVEFILESEARCH ( $MYDEFPATH , 0 , $FILECOUNT )
			Sleep ( 100 )
			PROGRESSWRITE ( 0 )
		EndIf
		If $FINTERRUPT = 0 Then
			_SHOWSTATUSSCREEN ( "complete" , $MYDEFPATH )
			_SUBPROGRESSWRITE ( 0 )
			Sleep ( 3000 )
		EndIf
		FILLLISTVIEWWITHFILES ( )
		_VERIFYLISTEDFILES ( True )
		UPDATEUISTATE ( )
		If _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) > 0 Then
			$LISTVIEWSELECTFLAG = 1
			GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_DISABLE )
			GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_DISABLE )
			GUICtrlSetState ( $IDBTNCURE , $GUI_ENABLE )
			If UBound ( $FILESTORESTORE ) > 0 Then
				GUICtrlSetState ( $IDBTNRESTORE , $GUI_ENABLE )
			EndIf
		Else
			$LISTVIEWSELECTFLAG = 0
			FILLLISTVIEWWITHINFO ( )
			GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
			GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_DISABLE )
			GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_ENABLE )
		EndIf
		_EXPAND_ALL_CLICK ( )
		GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_ENABLE )
		GUICtrlSetState ( $IDLISTVIEW , $GUI_ENABLE )
		GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_ENABLE )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_SHOW )
		GUICtrlSetState ( $IDBUTTONSTOP , $GUI_HIDE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_ENABLE )
		_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_ENABLE )
		$G_BISPATCHING = False
	Case $IDMSG = $IDBUTTONCUSTOMFOLDER
		TOGGLELOG ( 0 )
		MYFILEOPENDIALOG ( )
		_EXPAND_ALL_CLICK ( )
		If $FFILESLISTED = 0 Then
			GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
			GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_DISABLE )
			GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_ENABLE )
		Else
			GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_DISABLE )
			GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_ENABLE )
			GUICtrlSetState ( $IDBTNCURE , $GUI_ENABLE )
		EndIf
	Case $IDMSG = $IDBTNCHECKALL
		TOGGLELOG ( 0 )
		For $I = 0 To _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) + 4294967295
			_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , 1 )
		Next
		$LISTVIEWSELECTFLAG = 1
	Case $IDMSG = $IDBTNUNCHECKALL
		TOGGLELOG ( 0 )
		For $I = 0 To _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) + 4294967295
			_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , 0 )
		Next
		$LISTVIEWSELECTFLAG = 0
	Case $IDMSG = $IDBTNCHECKUNPATCHED
		TOGGLELOG ( 0 )
		Local $ICT = _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW )
		Local $ICHECKED = 0
		For $I = 0 To $ICT + 4294967295
			Local $SSTATUS = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 2 )
			If $SSTATUS <> "Patched" Then
				_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , 1 )
				$ICHECKED += 1
			Else
				_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , 0 )
			EndIf
		Next
		MEMOWRITE ( @CRLF & "Checked " & $ICHECKED & " non-patched file(s) of " & $ICT & " listed." )
		$LISTVIEWSELECTFLAG = ( $ICHECKED > 0 ) ? 1 : 0
	Case $IDMSG = $IDBTNCHECKPATCHED
		Local $ICT = _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW )
		Local $ICHECKED = 0
		For $I = 0 To $ICT + 4294967295
			Local $SSTATUS = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 2 )
			If $SSTATUS = "Patched" Then
				_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , 1 )
				$ICHECKED += 1
			Else
				_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , 0 )
			EndIf
		Next
		MEMOWRITE ( @CRLF & "Checked " & $ICHECKED & " patched file(s) of " & $ICT & " listed." )
		$LISTVIEWSELECTFLAG = ( $ICHECKED > 0 ) ? 1 : 0
	Case $IDMSG = $IDBTNREFRESH
		TOGGLELOG ( 0 )
		$FINTERRUPT = 0
		_REFRESHSEARCH ( )
	Case $IDMSG = $IDBTNCURE
		Local $SCURETGTWHY = _TARGETFOLDERREADY ( $MYDEFPATH )
		If $SCURETGTWHY <> "" Then
			MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Cannot Patch - Target Folder" , $SCURETGTWHY )
			LOGWRITE ( 1 , "Patch aborted - target folder not ready: " & $MYDEFPATH )
			ContinueLoop
		EndIf
		Local $SCURECFGWHY = _CONFIGHEALTHPROBLEM ( )
		If $SCURECFGWHY <> "" Then
			Local $ICUREGO = MsgBox ( BitOR ( $MB_YESNO , $MB_DEFBUTTON2 , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "GenP - Patch With Unverified Config?" , $SCURECFGWHY & @CRLF & @CRLF & "Patching now may apply an incomplete or wrong pattern set, which can" & @CRLF & "leave Adobe apps unbootable (black screens). Continue patching anyway?" )
			If $ICUREGO <> $IDYES Then
				MEMOWRITE ( @CRLF & "Patch cancelled: config.ini failed verification." & @CRLF )
				LOGWRITE ( 1 , "Patch aborted by config gate: " & StringReplace ( $SCURECFGWHY , @CRLF , " " ) )
				ContinueLoop
			EndIf
			LOGWRITE ( 1 , "Patch proceeding despite config gate (user confirmed)." )
		EndIf
		If _PROMPTSTOPADOBEPROCESSESFOROP ( "patched" ) = 0 Then
			LOGWRITE ( 1 , "Patch aborted by user at Adobe-process prompt." )
			ContinueLoop
		EndIf
		Local $BPSE2026 = False , $BPRE2026 = False , $BORG2026 = False
		Local $AORGITEMS [ 0 ] , $APSEITEMS [ 0 ] , $APREITEMS [ 0 ]
		Local $ICOUNTALL = _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW )
		For $I = 0 To $ICOUNTALL + 4294967295
			If Not _GUICTRLLISTVIEW_GETITEMCHECKED ( $IDLISTVIEW , $I ) Then ContinueLoop
			Local $SPATH = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
			Local $SGRP = _GETAPPGROUPNAME ( $SPATH )
			If $SGRP = "Elements 2026 Organizer" Then
				$BORG2026 = True
				_ARRAYADD ( $AORGITEMS , $I )
			ElseIf $SGRP = "Photoshop Elements 2026" Then
				$BPSE2026 = True
				_ARRAYADD ( $APSEITEMS , $I )
			ElseIf $SGRP = "Premiere Elements 2026" Then
				$BPRE2026 = True
				_ARRAYADD ( $APREITEMS , $I )
			EndIf
		Next
		If $G_BAUTOPATCHRUN Then
			LOGWRITE ( 1 , "Auto-patch (create-states): Elements 2026 'patch together' prompt skipped." & @CRLF & "All installed items already queued and ready to patch." )
		ElseIf ( $BPSE2026 Or $BPRE2026 Or $BORG2026 ) And Not ( $BPSE2026 And $BPRE2026 And $BORG2026 ) Then
			Local $BHASPSE = False , $BHASPRE = False , $BHASORG = False
			For $I = 0 To $ICOUNTALL + 4294967295
				Local $SPATH = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
				Local $SGRP = _GETAPPGROUPNAME ( $SPATH )
				If $SGRP = "Photoshop Elements 2026" Then $BHASPSE = True
				If $SGRP = "Premiere Elements 2026" Then $BHASPRE = True
				If $SGRP = "Elements 2026 Organizer" Then $BHASORG = True
			Next
			Local $SMISSING = ""
			If $BHASPSE And Not $BPSE2026 Then $SMISSING &= "  - Photoshop Elements 2026" & @CRLF
			If $BHASPRE And Not $BPRE2026 Then $SMISSING &= "  - Premiere Elements 2026" & @CRLF
			If $BHASORG And Not $BORG2026 Then $SMISSING &= "  - Elements 2026 Organizer" & @CRLF
			Local $IANS = MsgBox ( $MB_YESNOCANCEL , "Elements 2026 - patch together?" , "Photoshop Elements, Premiere Elements and the Organizer" & @CRLF & "share components and should be patched as a single unit." & @CRLF & @CRLF & "These items are unchecked:" & @CRLF & $SMISSING & @CRLF & "Yes = auto-check them and continue" & @CRLF & "No  = continue anyway (not recommended)" & @CRLF & "Cancel = abort patch" )
			If $IANS = $IDCANCEL Then
				$G_BISPATCHING = False
				ContinueLoop
			ElseIf $IANS = $IDYES Then
				For $I = 0 To $ICOUNTALL + 4294967295
					Local $SPATH = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
					Local $SGRP = _GETAPPGROUPNAME ( $SPATH )
					If ( $SGRP = "Photoshop Elements 2026" And $BHASPSE ) Or ( $SGRP = "Premiere Elements 2026" And $BHASPRE ) Or ( $SGRP = "Elements 2026 Organizer" And $BHASORG ) Then
						_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , 1 )
					EndIf
				Next
				MEMOWRITE ( @CRLF & "Auto-checked missing Elements 2026 items for consistent patch." )
			EndIf
		EndIf
		Local $BAPPSSELECTED = False
		For $I = 0 To $ICOUNTALL + 4294967295
			If _GUICTRLLISTVIEW_GETITEMCHECKED ( $IDLISTVIEW , $I ) Then
				$BAPPSSELECTED = True
				ExitLoop
			EndIf
		Next
		If $BAPPSSELECTED And $BENABLENGLFIREWALL = 1 Then
			If _ENABLENGLFIREWALLRULES ( False ) = + 4294967197 Then
				MEMOWRITE ( @CRLF & "Patch cancelled - add your third-party firewall rules, then patch again." )
				ContinueLoop
			EndIf
		EndIf
		$G_BAUTOPATCHRUN = False
		TOGGLELOG ( 0 )
		$G_BISPATCHING = True
		$G_BBETAPATCHEDTHISRUN = False
		$G_BLIGHTROOMCLOUDTHISRUN = False
		_SETSTATE ( $G_AOPTCTRLS , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
		_SETSTATE ( $G_ACHECKCTRLS , $GUI_DISABLE )
		GUICtrlSetState ( $IDLISTVIEW , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_DISABLE )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_DISABLE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_DISABLE )
		_SETSTATE ( $G_AOPTCTRLS , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
		_EXPAND_ALL_CLICK ( )
		Local $ITEMFROMLIST
		Local $ITOTALCHECKED = 0 , $IDONE = 0
		Local $IFIRSTCHECKED = + 4294967295
		For $I = 0 To _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) + 4294967295
			If _GUICTRLLISTVIEW_GETITEMCHECKED ( $IDLISTVIEW , $I ) = True Then
				$ITOTALCHECKED += 1
				If $IFIRSTCHECKED = + 4294967295 Then $IFIRSTCHECKED = $I
			EndIf
		Next
		If $IFIRSTCHECKED >= 0 Then
			_GUICTRLLISTVIEW_ENSUREVISIBLE ( $IDLISTVIEW , $IFIRSTCHECKED , 0 )
		EndIf
		PROGRESSWRITE ( 0 )
		_SUBPROGRESSWRITE ( 0 )
		If $BENABLEMD5 = 1 Then
			_CRYPT_STARTUP ( )
			$G_BCRYPTACTIVE = True
		EndIf
		For $I = 0 To _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) + 4294967295
			If _GUICTRLLISTVIEW_GETITEMCHECKED ( $IDLISTVIEW , $I ) = True Then
				_GUICTRLLISTVIEW_SETITEMSELECTED ( $IDLISTVIEW , $I )
				$ITEMFROMLIST = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
				_GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , "Patching..." , 2 )
				_GUICTRLLISTVIEW_ENSUREVISIBLE ( $IDLISTVIEW , $I , 0 )
				If $G_BFIRSTFILELOGGAP Then
					LOGWRITE ( 1 , "" )
					$G_BFIRSTFILELOGGAP = False
				EndIf
				If _PATHISBETA ( $ITEMFROMLIST ) Then
					$G_BBETAPATCHEDTHISRUN = True
					LOGWRITE ( 1 , "Beta app detected. This may break with any update, no support provided." )
				EndIf
				If _PATHISLIGHTROOMCLOUD ( $ITEMFROMLIST ) Then
					$G_BLIGHTROOMCLOUDTHISRUN = True
					LOGWRITE ( 1 , "Lightroom (cloud) detected. Patched installs are unreliable - use Lightroom Classic for full compatibility." )
				EndIf
				If FileGetSize ( $ITEMFROMLIST ) > 200 * 1024 * 1024 Then
					_PATCHLARGEFILEWITHPATTERNS ( $ITEMFROMLIST )
				Else
					MYGLOBALPATTERNSEARCH ( $ITEMFROMLIST )
					If Not $G_BUXPHANDLEDFILE Then
						MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $ITEMFROMLIST & @CRLF & "---" & @CRLF & "medication :)" )
						LOGWRITE ( 1 , $ITEMFROMLIST )
					EndIf
					MYGLOBALPATTERNPATCH ( $ITEMFROMLIST , $AOUTHEXGLOBALARRAY )
				EndIf
				If FileExists ( $ITEMFROMLIST & ".bak" ) Then
					_GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , "Patched" , 2 )
				Else
					_GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , "Unchanged" , 2 )
				EndIf
				$IDONE += 1
				If $ITOTALCHECKED > 0 Then PROGRESSWRITE ( Round ( $IDONE / $ITOTALCHECKED * 100 ) )
				Sleep ( 50 )
			EndIf
			_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , False )
		Next
		If $G_BCRYPTACTIVE Then
			_CRYPT_SHUTDOWN ( )
			$G_BCRYPTACTIVE = False
		EndIf
		_FLUSHSTATEQUEUE ( )
		_REFRESHAPPSTOOLBAR ( )
		If $IDCLEARLICCACHES <> 0 And _ISCHECKED ( $IDCLEARLICCACHES ) Then _CLEARLICENSECACHESLIGHT ( )
		PROGRESSWRITE ( 0 )
		_SUBPROGRESSWRITE ( 0 )
		$G_BISPATCHING = False
		_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
		CHECKOPTIONSCHANGED ( )
		If $G_BINMODIFIEDMODE Then
			_VERIFYLISTEDFILES ( True )
			Local $ISTILLTODO = 0
			Local $IROW = _GUICTRLLISTVIEW_GETITEMCOUNT ( $G_IDLISTVIEW ) + 4294967295
			_SENDMESSAGEL ( $G_IDLISTVIEW , $WM_SETREDRAW , False , 0 )
			While $IROW >= 0
				Local $SSTATUSMOD = _GUICTRLLISTVIEW_GETITEMTEXT ( $G_IDLISTVIEW , $IROW , 2 )
				If $SSTATUSMOD = "Patched" Then
					_GUICTRLLISTVIEW_DELETEITEM ( $G_IDLISTVIEW , $IROW )
				Else
					$ISTILLTODO += 1
				EndIf
				$IROW -= 1
			WEnd
			_SENDMESSAGEL ( $G_IDLISTVIEW , $WM_SETREDRAW , True , 0 )
			_REDRAWWINDOW ( $G_IDLISTVIEW )
			If $ISTILLTODO = 0 Then
				MEMOWRITE ( @CRLF & "Modified work queue is now empty." )
				LOGWRITE ( 1 , "Modified work queue drained - all files patched." )
				If $BENABLENGLFIREWALL = 1 Then
					MEMOWRITE ( @CRLF & "Notice: NGL Firewall isolation rule is active; network channels are locked down." )
					MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Network Isolation Active" , "The NGL Firewall rule is successfully monitoring active modules." & @CRLF & @CRLF & "A full system restart is not strictly mandatory for the firewall rules, " & @CRLF & "but closing and reopening your applications is recommended to apply states." )
				EndIf
				_SHOWEMPTYMODIFIEDNOTICE ( )
				$G_BISPATCHING = False
				$G_BPENDINGINFORESET = False
				_RESTOREPOSTOPUI ( )
				UPDATEUISTATE ( )
				TOGGLELOG ( 1 )
				_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
				MEMOWRITE ( @CRLF & "Patching complete." & @CRLF & "You can carry on." )
			Else
				MEMOWRITE ( @CRLF & "Unpatched: " & $ISTILLTODO & " file(s) still need patching (click Patch again)." )
				LOGWRITE ( 1 , "Unpatched: " & $ISTILLTODO & " file(s) remain after patch run." )
				$G_BISPATCHING = False
				$G_BPENDINGINFORESET = True
				_RESTOREPOSTOPUI ( )
				UPDATEUISTATE ( )
				TOGGLELOG ( 1 )
				GUICtrlSetState ( $HLOGTAB , $GUI_SHOW )
				_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
				MEMOWRITE ( @CRLF & "Patching complete." & @CRLF & "You can carry on." )
				_FINALISEPATCHRUN ( )
				ContinueLoop
			EndIf
		EndIf
		$G_BPENDINGINFORESET = True
		UPDATEUISTATE ( )
		MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "waiting for user action" )
		GUICtrlSetState ( $IDLISTVIEW , $GUI_ENABLE )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_ENABLE )
		GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_ENABLE )
		_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_ENABLE )
		FILLLISTVIEWWITHINFO ( )
		If $BFOUNDACRO32 = True Then
			MsgBox ( $MB_SYSTEMMODAL , "Information" , "GenP does not patch the x32 bit version of Acrobat." & @CRLF & @CRLF & "Please use the x64 bit version of Acrobat." )
			LOGWRITE ( 1 , "GenP does not patch the x32 bit version of Acrobat. Please use the x64 bit version of Acrobat." )
		EndIf
		If $BFOUNDGENERICARM = True Then
			MsgBox ( $MB_SYSTEMMODAL , "Information" , "This GenP build does not support ARM binaries, only x64." )
			LOGWRITE ( 1 , "This GenP build does not support ARM binaries, only x64." )
		EndIf
		TOGGLELOG ( 1 )
		GUICtrlSetState ( $HLOGTAB , $GUI_SHOW )
		_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
		MEMOWRITE ( @CRLF & "Patching complete." & @CRLF & "You can carry on." )
		_FINALISEPATCHRUN ( )
	Case $IDMSG = $IDBTNMODIFIED
		$FINTERRUPT = 0
		$G_BISPATCHING = True
		GUICtrlSetData ( $IDLOG , "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP Version: " & $G_VERSION & @CRLF & "Config Version: " & $CONFIGVERVAR & @CRLF )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_HIDE )
		GUICtrlSetState ( $IDBUTTONSTOP , $GUI_SHOW )
		TOGGLELOG ( 0 )
		GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_DISABLE )
		GUICtrlSetState ( $IDLISTVIEW , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNMODIFIED , $GUI_DISABLE )
		GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_DISABLE )
		_SETSTATE ( $G_ACHECKCTRLS , $GUI_DISABLE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_DISABLE )
		_SETSTATE ( $G_AOPTCTRLS , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
		MEMOWRITE ( @CRLF & "Modified workflow: scanning + verifying..." )
		_REFRESHSEARCH ( )
		GUICtrlSetState ( $IDBUTTONSTOP , $GUI_HIDE )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_SHOW )
		GUICtrlSetState ( $IDLISTVIEW , $GUI_ENABLE )
		GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_ENABLE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_ENABLE )
		_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_ENABLE )
		Local $IKEPT = _APPLYMODIFIEDFILTER ( )
		If $IKEPT = 0 Then
			$G_BISPATCHING = False
			_SHOWEMPTYMODIFIEDNOTICE ( )
		Else
			UPDATEUISTATE ( )
		EndIf
	Case $IDMSG = $IDBTNRESTORE
		Local $SRESTTGTWHY = _TARGETFOLDERREADY ( $MYDEFPATH )
		If $SRESTTGTWHY <> "" Then
			MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Cannot Restore - Target Folder" , $SRESTTGTWHY )
			LOGWRITE ( 1 , "Restore aborted - target folder not ready: " & $MYDEFPATH )
			ContinueLoop
		EndIf
		If _PROMPTSTOPADOBEPROCESSESFOROP ( "restored" ) = 0 Then
			LOGWRITE ( 1 , "Restore aborted by user at Adobe-process prompt." )
			ContinueLoop
		EndIf
		GUICtrlSetData ( $IDLOG , "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP Version: " & $G_VERSION & "" & @CRLF & "Config Version: " & $CONFIGVERVAR & "" & @CRLF )
		TOGGLELOG ( 0 )
		$G_BISPATCHING = True
		_SETSTATE ( $G_AOPTCTRLS , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
		_SETSTATE ( $G_ACHECKCTRLS , $GUI_DISABLE )
		GUICtrlSetState ( $IDLISTVIEW , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNDESELECTALL , $GUI_DISABLE )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_DISABLE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_DISABLE )
		_EXPAND_ALL_CLICK ( )
		Local $ITEMFROMLIST
		Local $ITOTALCHECKED = 0 , $IDONE = 0
		Local $ARESTOREDPATHS [ 0 ]
		Local $AUNRESTOREDINUSE [ 0 ]
		Local $IFIRSTCHECKED = + 4294967295
		For $I = 0 To _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) + 4294967295
			If _GUICTRLLISTVIEW_GETITEMCHECKED ( $IDLISTVIEW , $I ) = True Then
				$ITOTALCHECKED += 1
				If $IFIRSTCHECKED = + 4294967295 Then $IFIRSTCHECKED = $I
			EndIf
		Next
		If $IFIRSTCHECKED >= 0 Then
			_GUICTRLLISTVIEW_ENSUREVISIBLE ( $IDLISTVIEW , $IFIRSTCHECKED , 0 )
		EndIf
		PROGRESSWRITE ( 0 )
		_SUBPROGRESSWRITE ( 0 )
		If $BENABLEMD5 = 1 Then
			_CRYPT_STARTUP ( )
			$G_BCRYPTACTIVE = True
		EndIf
		For $I = 0 To _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) + 4294967295
			If _GUICTRLLISTVIEW_GETITEMCHECKED ( $IDLISTVIEW , $I ) = True Then
				_GUICTRLLISTVIEW_SETITEMSELECTED ( $IDLISTVIEW , $I )
				$ITEMFROMLIST = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
				_ARRAYADD ( $ARESTOREDPATHS , $ITEMFROMLIST )
				_GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , "Restoring..." , 2 )
				_SUBPROGRESSWRITE ( 50 )
				_GUICTRLLISTVIEW_ENSUREVISIBLE ( $IDLISTVIEW , $I , 0 )
				Local $BOK = RESTOREFILE ( $ITEMFROMLIST )
				If $BOK = 1 Then
					_GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , "Unpatched" , 2 )
				ElseIf $BOK = + 4294967295 Then
					_GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , "In use" , 2 )
					_ARRAYADD ( $AUNRESTOREDINUSE , $ITEMFROMLIST )
				Else
					_GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , "No backup" , 2 )
				EndIf
				_SUBPROGRESSWRITE ( 100 )
				$IDONE += 1
				If $ITOTALCHECKED > 0 Then PROGRESSWRITE ( Round ( $IDONE / $ITOTALCHECKED * 100 ) )
				MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $ITEMFROMLIST & @CRLF & "---" & @CRLF & "restoring :)" )
				Sleep ( 50 )
			EndIf
			_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , False )
		Next
		If $G_BCRYPTACTIVE Then
			_CRYPT_SHUTDOWN ( )
			$G_BCRYPTACTIVE = False
		EndIf
		_CLEANORPHANBAKS ( $ARESTOREDPATHS )
		_FLUSHSTATEQUEUE ( )
		_REFRESHAPPSTOOLBAR ( )
		If UBound ( $AUNRESTOREDINUSE ) > 0 Then
			Local $SUNRESTMSG = UBound ( $AUNRESTOREDINUSE ) & " file(s) could not be restored because they were still in use:" & @CRLF & @CRLF
			For $IU = 0 To UBound ( $AUNRESTOREDINUSE ) + 4294967295
				$SUNRESTMSG &= "  - " & $AUNRESTOREDINUSE [ $IU ] & @CRLF
			Next
			$SUNRESTMSG &= @CRLF & "Their backups (.bak) have been preserved. Close any open" & @CRLF & "Adobe apps and run Restore again to finish."
			LOGWRITE ( 1 , "Restore finished with " & UBound ( $AUNRESTOREDINUSE ) & " file(s) left unrestored (in use)." )
			MsgBox ( BitOR ( $MB_OK , $MB_ICONEXCLAMATION , $MB_SYSTEMMODAL ) , "Some Files Not Restored" , $SUNRESTMSG )
		EndIf
		PROGRESSWRITE ( 0 )
		_SUBPROGRESSWRITE ( 0 )
		$G_BISPATCHING = False
		_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
		CHECKOPTIONSCHANGED ( )
		$G_BPENDINGINFORESET = True
		UPDATEUISTATE ( )
		MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "waiting for user action" )
		GUICtrlSetState ( $IDLISTVIEW , $GUI_ENABLE )
		GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_ENABLE )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_ENABLE )
		FILLLISTVIEWWITHINFO ( )
		TOGGLELOG ( 1 )
		_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	Case $IDMSG = $IDBTNCOPYLOG
		SENDTOCLIPBOARD ( )
	Case $IDMSG = $IDFINDACC
		If _ISCHECKED ( $IDFINDACC ) Then
			$BFINDACC = 1
		Else
			$BFINDACC = 0
		EndIf
		_APPLYVISIBILITYFILTER ( )
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDONLYAFOLDERS
		If _ISCHECKED ( $IDONLYAFOLDERS ) Then
			$BONLYAFOLDERS = 1
		Else
			$BONLYAFOLDERS = 0
		EndIf
		If Not $G_BSEARCHCOMPLETED Then FILLLISTVIEWWITHINFO ( )
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDSHOWBETAAPPS
		If _ISCHECKED ( $IDSHOWBETAAPPS ) Then
			$BSHOWBETAAPPS = 1
		Else
			$BSHOWBETAAPPS = 0
		EndIf
		_APPLYVISIBILITYFILTER ( )
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDENABLEGOOD1
		If _ISCHECKED ( $IDENABLEGOOD1 ) Then
			$BENABLEGOOD1 = 1
		Else
			$BENABLEGOOD1 = 0
		EndIf
		_APPLYVISIBILITYFILTER ( )
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDRESETONSAVE
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDFINALCLEANCHECK
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDENABLENGLFIREWALL
		If _ISCHECKED ( $IDENABLENGLFIREWALL ) Then
			$BENABLENGLFIREWALL = 1
		Else
			$BENABLENGLFIREWALL = 0
		EndIf
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDCLEARLICCACHES
		If Not _ISCHECKED ( $IDCLEARLICCACHES ) Then
			Local $IKEEPLIC = MsgBox ( BitOR ( $MB_YESNO , $MB_ICONQUESTION , $MB_DEFBUTTON1 , $MB_SYSTEMMODAL ) , "Clear License Caches  -  Recommended" , "Clearing licence caches after patching is recommended and is on by default." & @CRLF & @CRLF & "Leaving it on clears stale licence state so apps don't show licence errors" & @CRLF & "straight after patching." & @CRLF & @CRLF & "Keep it enabled?" & @CRLF & @CRLF & "Yes = keep it on (recommended)." & @CRLF & "No = turn it off." )
			If $IKEEPLIC <> $IDNO Then GUICtrlSetState ( $IDCLEARLICCACHES , $GUI_CHECKED )
		EndIf
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDSHOWLAUNCHBAR
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDOLDERVERDL
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDRECONCILESTATES
		If _ISCHECKED ( $IDRECONCILESTATES ) Then GUICtrlSetState ( $IDCREATESTATES , $GUI_UNCHECKED )
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDCREATESTATES
		If _ISCHECKED ( $IDCREATESTATES ) Then GUICtrlSetState ( $IDRECONCILESTATES , $GUI_UNCHECKED )
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDUSECUSTOMDEFAULT
		If _ISCHECKED ( $IDUSECUSTOMDEFAULT ) Then
			Local $SPICKEDPATH = _BROWSEFORFOLDERDIALOG ( "Select the folder to open to on launch" , $MYHGUI )
			If $SPICKEDPATH <> "" Then
				GUICtrlSetData ( $IDBTNSETCUSTOMPATH , StringRegExpReplace ( $SPICKEDPATH , "\\\\+" , "\\\\" ) )
			EndIf
		EndIf
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDTRIGGERCAPTURELAUNCH
		CHECKOPTIONSCHANGED ( )
	Case $IDMSG = $IDBTNSAVEOPTIONS
		Local $BSHOULDTRIGGER = _ISCHECKED ( $IDTRIGGERCAPTURELAUNCH )
		Local $BLAUNCHOLDERVERDL = _ISCHECKED ( $IDOLDERVERDL )
		SAVEOPTIONSTOCONFIG ( )
		If $BLAUNCHOLDERVERDL Then
			GUICtrlSetState ( $IDOLDERVERDL , $GUI_UNCHECKED )
			_SNAPSHOTOPTIONS ( )
			DirRemove ( $G_SOVD_DIR , 1 )
			DirCreate ( $G_SOVD_DIR )
			FileInstall ( "resources\mitmproxy\main.exe" , $G_SOVD_EXE , 1 )
			If Not FileExists ( $G_SOVD_EXE ) Then
				MEMOWRITE ( @CRLF & "Error: could not extract Older Versions Downloader (main.exe)." )
			Else
				Local $SOVDDEST = @ScriptDir & "\Adobe Downloads"
				EnvSet ( "GENP_DOWNLOADS_DIR" , $SOVDDEST )
				MEMOWRITE ( @CRLF & "Launching Older Versions Downloader   tool by MP7909." )
				MEMOWRITE ( "Downloads will be saved to: " & $SOVDDEST )
				Local $IPID = Run ( "cmd.exe /k ""title Adobe Older Versions Downloader & color 0F & mode con cols=100 & .\main.exe""" , $G_SOVD_DIR , @SW_SHOW )
				If $IPID = 0 Then
					MEMOWRITE ( "Error: could not open console for main.exe (code " & @error & ")." )
				Else
					Local $SICONPATH = @ScriptDir & "\Skull.ico"
					If FileExists ( $SICONPATH ) Then
						Local $HCON = WinWait ( "Adobe Older Versions Downloader" , "" , 2 )
						If $HCON Then
							Local $AICON = DllCall ( "user32.dll" , "handle" , "LoadImageW" , "handle" , 0 , "wstr" , $SICONPATH , "uint" , 1 , "int" , 0 , "int" , 0 , "uint" , 16 )
							If Not @error And IsArray ( $AICON ) And $AICON [ 0 ] Then
								DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HCON , "uint" , 128 , "wparam" , 1 , "lparam" , $AICON [ 0 ] )
								DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HCON , "uint" , 128 , "wparam" , 0 , "lparam" , $AICON [ 0 ] )
							EndIf
						EndIf
					EndIf
				EndIf
			EndIf
		EndIf
		If $BSHOULDTRIGGER Then
			_TRIGGERONEOFFCAPTUREANDLAUNCH ( )
			GUICtrlSetState ( $IDTRIGGERCAPTURELAUNCH , $GUI_UNCHECKED )
			_SNAPSHOTOPTIONS ( )
		EndIf
		If Number ( $BENABLEGOOD1 ) Then
			If Not _ISGUDECLEANUPINSTALLED ( ) And IniRead ( $SINIPATH , "Options" , "GudeDismissed" , "0" ) <> "1" Then
				_SHOWGUDESETUPPROMPT ( )
			EndIf
		Else
			If _ISGUDECLEANUPINSTALLED ( ) And IniRead ( $SINIPATH , "Options" , "GudeDismissedRemove" , "0" ) <> "1" Then
				_SHOWGUDEREMOVEPROMPT ( )
			EndIf
		EndIf
	Case $IDMSG = $IDBTNREMOVEAGS
		REMOVEAGS ( )
	Case $IDMSG = $IDBTNDUMMYAGS
		INSTALLAGSDUMMY ( )
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION , $MB_SYSTEMMODAL ) , "Restart Required" , "Dummy AGS components have been installed." & @CRLF & @CRLF & "A device restart is required so the changes take effect." & @CRLF & "GenP will now restart your device. Please save any open work" & @CRLF & "in other applications before continuing." )
		LOGWRITE ( 1 , "Dummy AGS install - restart enforced." )
		Shutdown ( BitOR ( 2 , 16 ) )
		Exit
	Case $IDMSG = $IDBTNRESTOREAGS
		RESTOREAGSDUMMY ( )
	Case $IDMSG = $IDBTNSETTRUSTPATH
		Local $SSELECTED = _BROWSEFORFOLDERDIALOG ( "Select the Adobe installation folder for WinTrust" , $MYHGUI )
		If $SSELECTED = "" Then ContinueLoop
		$G_SWINTRUSTPATH = $SSELECTED
		$G_SCUSTOMWINTRUSTPATH = $SSELECTED
		$BUSECUSTOMWINTRUST = 1
		GUICtrlSetData ( $IDLABELTRUSTPATH , "Path: " & $G_SWINTRUSTPATH )
		IniWrite ( $SINIPATH , "Custom_WinTrust" , "Path" , $G_SWINTRUSTPATH )
		IniWrite ( $SINIPATH , "Options" , "UseCustomWinTrust" , "1" )
		IniDelete ( $SINIPATH , "Options" , "WinTrustPath" )
		MEMOWRITE ( @CRLF & "WinTrust path set to: " & $G_SWINTRUSTPATH )
		LOGWRITE ( 1 , "WinTrust path changed to: " & $G_SWINTRUSTPATH )
		_TIDYCONFIGSPACING ( $SINIPATH )
	Case $IDMSG = $IDBTNUPDATEHOSTS
		TOGGLELOG ( 0 )
		UPDATEHOSTSFILE ( )
		GUICtrlSetState ( $IDBTNCLEANHOSTS , $GUI_ENABLE )
	Case $IDMSG = $IDBTNCLEANHOSTS
		REMOVEHOSTSENTRIES ( )
	Case $IDMSG = $IDBTNEDITHOSTS
		EDITHOSTS ( )
		GUICtrlSetState ( $IDBTNCLEANHOSTS , $GUI_ENABLE )
	Case $IDMSG = $IDBTNRESTOREHOSTS
		RESTOREHOSTS ( )
	Case $IDMSG = $IDBTNAUTOUPDATEHOSTS
		_SHOWHOSTSAUTOUPDATEDIALOG ( )
	Case $IDMSG = $IDBTNPROXYSETUP
		Local $BOK = _SETUPMITMPROXY ( )
		If $BOK Then
			GUICtrlSetState ( $IDBTNPROXYTARGETING , $GUI_ENABLE )
			GUICtrlSetState ( $IDBTNPROXYSTARTSTOP , $GUI_ENABLE )
			GUICtrlSetState ( $IDBTNPROXYOPENLOG , $GUI_ENABLE )
			GUICtrlSetState ( $IDBTNPROXYREMOVE , $GUI_ENABLE )
			MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Setup complete" , "mitmproxy installed and certificate trusted." & @CRLF & @CRLF & "Next steps:" & @CRLF & "  - Targeting (optional) to pick Global or specific apps" & @CRLF & "  - Start / Stop Proxy to run it and route Windows traffic through it" )
		Else
			Local $SERRMSG = "Setup failed."
			Switch @error
			Case 1
				$SERRMSG = "GenP must be running as Administrator."
			Case 2
				$SERRMSG = "Could not deploy mitmdump.exe." & @CRLF & "Verify resources\mitmproxy\mitmdump.exe is in the build tree."
			Case 3
				$SERRMSG = "Could not deploy the rewrite script." & @CRLF & "Verify resources\mitmproxy\mitmproxy_genuine_fullguard.py is in the build tree."
			Case 4
				$SERRMSG = "mitmdump didn't generate a certificate in 8 seconds." & @CRLF & "This usually means the standalone binary couldn't unpack to %TEMP%." & @CRLF & "Try running mitmdump.exe manually once, then click Setup again."
			Case 5
				$SERRMSG = "certutil failed to install the cert (exit " & @extended & ")." & @CRLF & "Check that you're running GenP as Administrator."
			EndSwitch
			MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Setup failed" , $SERRMSG )
		EndIf
		_REFRESHPROXYSTATUS ( )
	Case $IDMSG = $IDBTNPROXYTARGETING
		_SHOWPROXYTARGETINGDIALOG ( )
	Case $IDMSG = $IDBTNPROXYSTARTSTOP
		If _ISMITMPROXYRUNNING ( ) Or _ISWINDOWSPROXYON ( ) Then
			_DISABLEWINDOWSPROXY ( )
			_STOPMITMPROXY ( )
			MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Proxy stopped" , "mitmdump stopped / Windows system proxy disabled." )
		Else
			Local $BOK = _STARTMITMPROXY ( )
			If $BOK Then
				_ENABLEWINDOWSPROXY ( )
				Local $SPMODE = IniRead ( $SINIPATH , "Options" , "ProxyMode" , "Global" )
				MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Proxy started" , "mitmdump is listening on " & $G_SMITM_PROXY & " and the Windows proxy is enabled." & @CRLF & @CRLF & "Mode: " & ( StringLower ( $SPMODE ) = "target" ? "Targeted apps" : "Global (recommended)" ) & "." )
			Else
				Local $SERRMSG2 = "Start failed."
				Switch @error
				Case 1
					$SERRMSG2 = "mitmproxy is not installed. Click Setup first."
				Case 2 , 3
					$SERRMSG2 = "mitmdump didn't start cleanly." & @CRLF & "Likely cause: the standalone binary couldn't unpack to %TEMP%." & @CRLF & "Check Task Manager for old mitmdump processes."
				Case 4
					$SERRMSG2 = "All proxy ports 8080-8089 are busy on this machine." & @CRLF & "Close whatever's holding them (other proxies, dev tools) and retry."
				EndSwitch
				MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Start failed" , $SERRMSG2 )
			EndIf
		EndIf
		_REFRESHPROXYSTATUS ( )
	Case $IDMSG = $IDBTNPROXYOPENLOG
		_OPENMITMPROXYLOGWINDOW ( )
	Case $IDMSG = $IDBTNPROXYREMOVE
		If MsgBox ( BitOR ( $MB_YESNO , $MB_ICONWARNING ) , "Remove mitmproxy" , "This will:" & @CRLF & "  - Stop mitmdump if running" & @CRLF & "  - Disable Windows system proxy" & @CRLF & "  - Uninstall the trusted certificate" & @CRLF & "  - Delete " & $G_SMITM_DIR & @CRLF & @CRLF & "Your %USERPROFILE%\.mitmproxy\ folder (cert source files)" & @CRLF & "is preserved so a future Setup is faster. Continue?" ) = $IDYES Then
			If _REMOVEMITMPROXY ( ) Then
				GUICtrlSetState ( $IDBTNPROXYTARGETING , $GUI_DISABLE )
				GUICtrlSetState ( $IDBTNPROXYSTARTSTOP , $GUI_DISABLE )
				GUICtrlSetState ( $IDBTNPROXYOPENLOG , $GUI_DISABLE )
				GUICtrlSetState ( $IDBTNPROXYREMOVE , $GUI_DISABLE )
				MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Removed" , "mitmproxy uninstalled." )
			Else
				MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Remove failed" , "Removal partially failed (@error=" & @error & "). Check the GenP log." )
			EndIf
		EndIf
		_REFRESHPROXYSTATUS ( )
	Case $IDMSG = $IDBTNCREATEFW
		MsgBox ( 64 , "Firewall Rules" , "Adobe applications will be scanned and rules applied." & @CRLF & "Windows Firewall users will be prompted to select apps." & @CRLF & "Third-party users check the Log tab for paths to add." )
		TOGGLELOG ( 0 )
		CREATEFIREWALLRULES ( )
		GUICtrlSetState ( $IDBTNTOGGLEFW , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNREMOVEFW , $GUI_ENABLE )
	Case $IDMSG = $IDBTNTOGGLEFW
		TOGGLELOG ( 0 )
		SHOWTOGGLERULESGUI ( )
	Case $IDMSG = $IDBTNREMOVEFW
		TOGGLELOG ( 0 )
		REMOVEFIREWALLRULES ( )
		GUICtrlSetState ( $IDBTNTOGGLEFW , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNREMOVEFW , $GUI_DISABLE )
	Case $IDMSG = $IDBTNOPENWF
		OPENWF ( )
	Case $IDMSG = $IDBTNTOGGLERUNTIMEINSTALLER
	Case $IDMSG = $IDBTNTOGGLEWINTRUST
		TOGGLELOG ( 0 )
		MANAGEWINTRUST ( )
	Case $IDMSG = $IDBTNDEVOVERRIDE
		TOGGLELOG ( 0 )
		MANAGEDEVOVERRIDE ( )
	Case $IDMSG = $IDBTNAGSINFO
	Case $IDMSG = $IDBTNFIREWALLINFO
	Case $IDMSG = $IDBTNHOSTSINFO
	Case $IDMSG = $IDBTNWINTRUSTINFO
	EndSelect
WEnd
Func _SETSTATE ( $AIDS , $ISTATE )
	For $I = 0 To UBound ( $AIDS ) + 4294967295
		GUICtrlSetState ( $AIDS [ $I ] , $ISTATE )
	Next
EndFunc
Func MAINGUI ( )
	$MYHGUI = GUICreate ( $G_APPWNDTITLE , 595 , 610 , + 4294967295 , + 4294967295 , BitOR ( $WS_MINIMIZEBOX , $GUI_SS_DEFAULT_GUI ) )
	_MSGBOXCENTERINIT ( )
	If FileExists ( @ScriptDir & "\Skull.ico" ) Then GUISetIcon ( @ScriptDir & "\Skull.ico" , 0 , $MYHGUI )
	$HTAB = GUICtrlCreateTab ( 0 , 1 , 597 , 610 , $TCS_FIXEDWIDTH )
	_SENDMESSAGE ( GUICtrlGetHandle ( $HTAB ) , 4905 , 0 , 74 )
	$HMAINTAB = GUICtrlCreateTabItem ( "Main" )
	$IDLISTVIEW = GUICtrlCreateListView ( "" , 10 , 35 , 575 , 385 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$G_IDLISTVIEW = GUICtrlGetHandle ( $IDLISTVIEW )
	_GUICTRLLISTVIEW_SETEXTENDEDLISTVIEWSTYLE ( $G_IDLISTVIEW , BitOR ( $LVS_EX_CHECKBOXES , $LVS_EX_FULLROWSELECT , $LVS_EX_GRIDLINES , $LVS_EX_DOUBLEBUFFER ) )
	_GUICTRLLISTVIEW_SETITEMCOUNT ( $IDLISTVIEW , UBound ( $FILESTOPATCH ) )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $IDLISTVIEW , "" , 20 )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $IDLISTVIEW , "  App File" , 445 , 2 )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $IDLISTVIEW , "Status" , 85 , 2 )
	_GUICTRLLISTVIEW_ENABLEGROUPVIEW ( $IDLISTVIEW )
	_GUICTRLLISTVIEW_INSERTGROUP ( $IDLISTVIEW , + 4294967295 , 1 , "" , 1 )
	_GUICTRLLISTVIEW_SETGROUPINFO ( $IDLISTVIEW , 1 , "" , 1 , $LVGS_COLLAPSIBLE )
	FILLLISTVIEWWITHINFO ( )
	$IDBTNUNCHECKALL = GUICtrlCreateButton ( "Uncheck All" , 28 , 430 , 94 , 25 )
	GUICtrlSetState ( + 4294967295 , $GUI_DISABLE )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNCHECKALL = GUICtrlCreateButton ( "Check All" , 140 , 430 , 94 , 25 )
	GUICtrlSetState ( + 4294967295 , $GUI_DISABLE )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNCHECKUNPATCHED = GUICtrlCreateButton ( "Unpatched" , 251 , 430 , 94 , 25 )
	GUICtrlSetState ( + 4294967295 , $GUI_DISABLE )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNCHECKPATCHED = GUICtrlCreateButton ( "Patched" , 363 , 430 , 94 , 25 )
	GUICtrlSetState ( + 4294967295 , $GUI_DISABLE )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNREFRESH = GUICtrlCreateButton ( "Refresh" , 475 , 430 , 94 , 25 )
	GUICtrlSetState ( + 4294967295 , $GUI_DISABLE )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNCOLLAPSEALL = GUICtrlCreateDummy ( )
	$IDBTNEXPANDALL = GUICtrlCreateDummy ( )
	GUICtrlCreateLabel ( "" , 9 , 468 , 577 , 27 , $SS_BLACKFRAME )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	GUICtrlCreateLabel ( "" , 9 , 492 , 577 , 7 , $SS_BLACKFRAME )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDPROGRESSBAR = GUICtrlCreateProgress ( 10 , 469 , 575 , 25 , $PBS_SMOOTH )
	_WINAPI_SETWINDOWTHEME ( GUICtrlGetHandle ( $IDPROGRESSBAR ) , "" , "" )
	GUICtrlSetColor ( $IDPROGRESSBAR , 65280 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKVCENTER )
	$IDSUBPROGRESS = GUICtrlCreateProgress ( 10 , 493 , 575 , 5 , $PBS_SMOOTH )
	_WINAPI_SETWINDOWTHEME ( GUICtrlGetHandle ( $IDSUBPROGRESS ) , "" , "" )
	GUICtrlSetColor ( $IDSUBPROGRESS , 41704 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKVCENTER )
	$IDBUTTONCUSTOMFOLDER = GUICtrlCreateButton ( " Path" , 28 , 520 , 94 , 32 )
	GUICtrlSetFont ( + 4294967295 , 10 , 700 )
	GUICtrlSetImage ( + 4294967295 , "imageres.dll" , + 4294967292 , 0 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBUTTONSEARCH = GUICtrlCreateButton ( " Search" , 140 , 520 , 94 , 32 )
	GUICtrlSetFont ( + 4294967295 , 10 , 700 )
	GUICtrlSetImage ( + 4294967295 , "imageres.dll" , + 4294967288 , 0 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBUTTONSTOP = GUICtrlCreateButton ( " Stop" , 140 , 520 , 94 , 32 )
	GUICtrlSetFont ( + 4294967295 , 10 , 700 )
	GUICtrlSetState ( + 4294967295 , $GUI_HIDE )
	GUICtrlSetImage ( + 4294967295 , "imageres.dll" , + 4294967288 , 0 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNCURE = GUICtrlCreateButton ( " Patch" , 251 , 520 , 94 , 32 )
	GUICtrlSetFont ( + 4294967295 , 10 , 700 )
	GUICtrlSetState ( + 4294967295 , $GUI_DISABLE )
	GUICtrlSetImage ( + 4294967295 , "imageres.dll" , + 4294967194 , 0 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNMODIFIED = GUICtrlCreateButton ( " Modified" , 363 , 520 , 94 , 32 )
	GUICtrlSetFont ( + 4294967295 , 10 , 700 )
	GUICtrlSetImage ( + 4294967295 , "imageres.dll" , + 4294967271 , 0 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNRESTORE = GUICtrlCreateButton ( " Restore" , 475 , 520 , 94 , 32 )
	GUICtrlSetFont ( + 4294967295 , 10 , 700 )
	GUICtrlSetState ( + 4294967295 , $GUI_DISABLE )
	GUICtrlSetImage ( + 4294967295 , "imageres.dll" , + 4294967183 , 0 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDBTNDESELECTALL = GUICtrlCreateDummy ( )
	$G_IDHYPERLINKMAIN = GUICtrlCreateLabel ( "GenP Wiki && Guides" , ( 595 + 4294967136 ) / 2 , 580 , 160 , 24 , BitOR ( $SS_CENTER , $SS_NOTIFY ) )
	GUICtrlSetFont ( $G_IDHYPERLINKMAIN , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDHYPERLINKMAIN , 0 )
	GUICtrlSetBkColor ( $G_IDHYPERLINKMAIN , $GUI_BKCOLOR_TRANSPARENT )
	GUICtrlSetCursor ( $G_IDHYPERLINKMAIN , 0 )
	GUICtrlCreateTabItem ( "" )
	$HOPTIONSTAB = GUICtrlCreateTabItem ( "Options" )
	GUICtrlCreateGroup ( "First Run Options" , 5 , 35 , 585 , 90 )
	$IDCREATESTATES = GUICtrlCreateCheckbox ( "Create and populate new patch_states.ini (using location set by Path only)" , 15 , 60 , 460 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	GUICtrlSetState ( $IDCREATESTATES , $GUI_UNCHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDRECONCILESTATES = GUICtrlCreateCheckbox ( "Reconcile imported patch_states.ini against current files (using location set by Path only)" , 15 , 90 , 460 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	GUICtrlSetState ( $IDRECONCILESTATES , $GUI_UNCHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	GUICtrlCreateGroup ( "" , + 4294967197 , + 4294967197 , 1 , 1 )
	GUICtrlCreateGroup ( "Scan Options" , 5 , 129 , 585 , 90 )
	$IDFINDACC = GUICtrlCreateCheckbox ( "Always search for ACC" , 15 , 154 , 278 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	If $BFINDACC = 1 Then GUICtrlSetState ( $IDFINDACC , $GUI_CHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDENABLEMD5 = GUICtrlCreateDummy ( )
	$IDONLYAFOLDERS = GUICtrlCreateCheckbox ( "Search in default named folders only" , 15 , 184 , 278 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	If $BONLYAFOLDERS = 1 Then GUICtrlSetState ( $IDONLYAFOLDERS , $GUI_CHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDUSECUSTOMDEFAULT = GUICtrlCreateCheckbox ( "Use custom default search path:" , 300 , 154 , 278 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	If $BUSECUSTOMDEFAULT = 1 Then GUICtrlSetState ( $IDUSECUSTOMDEFAULT , $GUI_CHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	Local $SINITIALCUSTOM = ( $G_SPENDINGCUSTOMPATH <> "" ) ? $G_SPENDINGCUSTOMPATH : ( @ProgramFilesDir & "\Adobe" )
	$IDBTNSETCUSTOMPATH = GUICtrlCreateLabel ( $SINITIALCUSTOM , 316 , 184 , 262 , 20 , $SS_LEFT )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	GUICtrlCreateGroup ( "" , + 4294967197 , + 4294967197 , 1 , 1 )
	GUICtrlCreateGroup ( "Patch Options" , 5 , 223 , 585 , 115 )
	$IDSHOWBETAAPPS = GUICtrlCreateCheckbox ( "Show Beta apps" , 15 , 248 , 275 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	If $BSHOWBETAAPPS = 1 Then GUICtrlSetState ( $IDSHOWBETAAPPS , $GUI_CHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDENABLEGOOD1 = GUICtrlCreateCheckbox ( "Enable Good patch" , 15 , 278 , 275 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	If $BENABLEGOOD1 = 1 Then GUICtrlSetState ( $IDENABLEGOOD1 , $GUI_CHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDSHOWLAUNCHBAR = GUICtrlCreateCheckbox ( "Show app launch toolbar" , 300 , 248 , 275 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	If $BSHOWLAUNCHBAR = 1 Then GUICtrlSetState ( $IDSHOWLAUNCHBAR , $GUI_CHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDCLEARLICCACHES = GUICtrlCreateCheckbox ( "Clear license caches after patching" , 15 , 308 , 275 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	If $BCLEARLICCACHES = 1 Then GUICtrlSetState ( $IDCLEARLICCACHES , $GUI_CHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDENABLENGLFIREWALL = GUICtrlCreateCheckbox ( "Enable NGL Firewall rule" , 300 , 308 , 275 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	If $BENABLENGLFIREWALL = 1 Then GUICtrlSetState ( $IDENABLENGLFIREWALL , $GUI_CHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDOLDERVERDL = GUICtrlCreateCheckbox ( "Older versions download" , 300 , 278 , 275 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	GUICtrlSetState ( $IDOLDERVERDL , $GUI_UNCHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	GUICtrlCreateGroup ( "" , + 4294967197 , + 4294967197 , 1 , 1 )
	GUICtrlCreateGroup ( "Hosts Options" , 5 , 342 , 585 , 90 )
	$IDCUSTOMDOMAINLISTLABEL = GUICtrlCreateLabel ( "Hosts List URL:" , 15 , 367 , 80 , 20 )
	$IDCUSTOMDOMAINLISTINPUT = GUICtrlCreateInput ( $SCURRENTDOMAINLISTURL , 95 , 364 , 485 , 22 , BitOR ( $ES_LEFT , $ES_WANTRETURN , $ES_AUTOHSCROLL ) )
	GUICtrlSetLimit ( $IDCUSTOMDOMAINLISTINPUT , 255 )
	GUICtrlSetResizing ( $IDCUSTOMDOMAINLISTINPUT , $GUI_DOCKWIDTH )
	Global $IDTRIGGERCAPTURELAUNCH = GUICtrlCreateCheckbox ( "Trigger one-off capture and launch on save" , 15 , 397 , 400 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	GUICtrlSetState ( $IDTRIGGERCAPTURELAUNCH , $GUI_UNCHECKED )
	GUICtrlCreateGroup ( "" , + 4294967197 , + 4294967197 , 1 , 1 )
	GUICtrlCreateGroup ( "Clean Options" , 5 , 435 , 585 , 60 )
	$IDRESETONSAVE = GUICtrlCreateCheckbox ( "Reset patch_states.ini" , 15 , 460 , 275 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	GUICtrlSetState ( $IDRESETONSAVE , $GUI_UNCHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$IDFINALCLEANCHECK = GUICtrlCreateCheckbox ( "Final Adobe Clean Check" , 300 , 460 , 275 , 25 , BitOR ( $BS_AUTOCHECKBOX , $BS_LEFT ) )
	GUICtrlSetState ( $IDFINALCLEANCHECK , $GUI_UNCHECKED )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	GUICtrlCreateGroup ( "" , + 4294967197 , + 4294967197 , 1 , 1 )
	$IDOPTIONSREMINDER = GUICtrlCreateLabel ( "Changes will not take effect until saved" , 10 , 505 , 575 , 20 , $SS_CENTER )
	GUICtrlSetFont ( $IDOPTIONSREMINDER , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $IDOPTIONSREMINDER , 12986408 )
	GUICtrlSetState ( $IDOPTIONSREMINDER , $GUI_HIDE )
	$G_IDOPTIONSPROGRESS = GUICtrlCreateProgress ( 10 , 527 , 575 , 5 , $PBS_MARQUEE )
	_WINAPI_SETWINDOWTHEME ( GUICtrlGetHandle ( $G_IDOPTIONSPROGRESS ) , "" , "" )
	GUICtrlSetState ( $G_IDOPTIONSPROGRESS , $GUI_HIDE )
	$IDBTNSAVEOPTIONS = GUICtrlCreateButton ( "Save Options" , 247 , 540 , 110 , 32 )
	GUICtrlSetImage ( + 4294967295 , "imageres.dll" , 5358 , 0 )
	GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$G_IDHYPERLINKOPTIONS = GUICtrlCreateLabel ( "GenP Wiki && Guides" , ( 595 + 4294967136 ) / 2 , 580 , 160 , 24 , BitOR ( $SS_CENTER , $SS_NOTIFY ) )
	GUICtrlSetFont ( $G_IDHYPERLINKOPTIONS , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDHYPERLINKOPTIONS , 0 )
	GUICtrlSetBkColor ( $G_IDHYPERLINKOPTIONS , $GUI_BKCOLOR_TRANSPARENT )
	GUICtrlSetCursor ( $G_IDHYPERLINKOPTIONS , 0 )
	GUICtrlCreateTabItem ( "" )
	Local $HWINTRUSTTAB = GUICtrlCreateTabItem ( "WinTrust" )
	$SWINTRUSTTEXT = "WINTRUST"
	$IDLABELWINTRUST = GUICtrlCreateLabel ( $SWINTRUSTTEXT , ( 595 + 4294966716 ) / 2 , 50 , 580 , 20 , $SS_CENTER )
	GUICtrlSetFont ( $IDLABELWINTRUST , 10 , 700 )
	$IDBTNTOGGLEWINTRUST = GUICtrlCreateButton ( "Toggle WinTrust" , 227 , 90 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNTOGGLEWINTRUST , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNDEVOVERRIDE = GUICtrlCreateButton ( "Toggle Reg Key" , 227 , 135 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNDEVOVERRIDE , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNSETTRUSTPATH = GUICtrlCreateButton ( "Set Trust Path" , 227 , 225 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNSETTRUSTPATH , 9 , 400 , 0 , "Segoe UI" )
	$IDLABELTRUSTPATH = GUICtrlCreateLabel ( "Path: " & $G_SWINTRUSTPATH , 10 , 270 , 575 , 20 , $SS_CENTER )
	GUICtrlSetFont ( $IDLABELTRUSTPATH , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $IDLABELTRUSTPATH , 5592405 )
	GUICtrlCreateLabel ( "Reduce popups by trusting applications that use DLL redirection." & @CRLF & @CRLF & "This feature manages the required registry entry automatically." & @CRLF & @CRLF & "You can trust or untrust applications at any time as needed." & @CRLF & @CRLF & "Credit to Team V.R." , ( 595 + 4294966716 ) / 2 , 410 , 580 , 130 , $SS_CENTER )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNWINTRUSTINFO = GUICtrlCreateDummy ( )
	$IDBTNRUNTIMEINFO = GUICtrlCreateDummy ( )
	$IDLABELRUNTIMEINSTALLER = GUICtrlCreateDummy ( )
	$IDBTNTOGGLERUNTIMEINSTALLER = GUICtrlCreateDummy ( )
	$G_IDHYPERLINKWT = GUICtrlCreateLabel ( "GenP Wiki && Guides" , ( 595 + 4294967136 ) / 2 , 580 , 160 , 24 , BitOR ( $SS_CENTER , $SS_NOTIFY ) )
	GUICtrlSetFont ( $G_IDHYPERLINKWT , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDHYPERLINKWT , 0 )
	GUICtrlSetBkColor ( $G_IDHYPERLINKWT , $GUI_BKCOLOR_TRANSPARENT )
	GUICtrlSetCursor ( $G_IDHYPERLINKWT , 0 )
	GUICtrlCreateTabItem ( "" )
	Local $HHOSTSTAB = GUICtrlCreateTabItem ( "Hosts" )
	$SEDITHOSTSTEXT = "HOSTS"
	$IDLABELEDITHOSTS = GUICtrlCreateLabel ( $SEDITHOSTSTEXT , ( 595 + 4294966716 ) / 2 , 50 , 580 , 20 , $SS_CENTER )
	GUICtrlSetFont ( $IDLABELEDITHOSTS , 10 , 700 )
	$IDBTNUPDATEHOSTS = GUICtrlCreateButton ( "Update hosts" , 227 , 90 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNUPDATEHOSTS , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNEDITHOSTS = GUICtrlCreateButton ( "Edit hosts" , 227 , 135 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNEDITHOSTS , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNCLEANHOSTS = GUICtrlCreateButton ( "Clean hosts" , 227 , 180 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNCLEANHOSTS , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetState ( $IDBTNCLEANHOSTS , $GUI_DISABLE )
	$IDBTNRESTOREHOSTS = GUICtrlCreateButton ( "Restore hosts" , 227 , 225 , 140 , 32 )
	GUICtrlSetState ( $IDBTNRESTOREHOSTS , $GUI_DISABLE )
	GUICtrlSetFont ( $IDBTNRESTOREHOSTS , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNAUTOUPDATEHOSTS = GUICtrlCreateButton ( "Schedule updates" , 227 , 270 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNAUTOUPDATEHOSTS , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlCreateLabel ( "Manage the hosts file to block domains associated with popups." & @CRLF & @CRLF & "Update once from the list URL, edit manually, or restore a backup." & @CRLF & @CRLF & "Use Schedule Updates to set up a scheduled task that refreshes on its own." & @CRLF & @CRLF & "Keeping the hosts file updated helps maintain protection over time." , ( 595 + 4294966716 ) / 2 , 410 , 580 , 130 , $SS_CENTER )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNHOSTSINFO = GUICtrlCreateDummy ( )
	$G_IDHYPERLINKHOSTS = GUICtrlCreateLabel ( "GenP Wiki && Guides" , ( 595 + 4294967136 ) / 2 , 580 , 160 , 24 , BitOR ( $SS_CENTER , $SS_NOTIFY ) )
	GUICtrlSetFont ( $G_IDHYPERLINKHOSTS , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDHYPERLINKHOSTS , 0 )
	GUICtrlSetBkColor ( $G_IDHYPERLINKHOSTS , $GUI_BKCOLOR_TRANSPARENT )
	GUICtrlSetCursor ( $G_IDHYPERLINKHOSTS , 0 )
	GUICtrlCreateTabItem ( "" )
	Local $HPROXYTAB = GUICtrlCreateTabItem ( "Proxy" )
	GUICtrlCreateLabel ( "PROXY" , ( 595 + 4294966716 ) / 2 , 50 , 580 , 20 , $SS_CENTER )
	GUICtrlSetFont ( + 4294967295 , 10 , 700 )
	$IDBTNPROXYSETUP = GUICtrlCreateButton ( "Setup" , 227 , 90 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNPROXYSETUP , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNPROXYTARGETING = GUICtrlCreateButton ( "Targeting" , 227 , 135 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNPROXYTARGETING , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetState ( $IDBTNPROXYTARGETING , $GUI_DISABLE )
	$IDBTNPROXYSTARTSTOP = GUICtrlCreateButton ( "Start / Stop Proxy" , 227 , 180 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNPROXYSTARTSTOP , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetState ( $IDBTNPROXYSTARTSTOP , $GUI_DISABLE )
	$IDBTNPROXYOPENLOG = GUICtrlCreateButton ( "Open Log" , 227 , 225 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNPROXYOPENLOG , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetState ( $IDBTNPROXYOPENLOG , $GUI_DISABLE )
	$IDBTNPROXYREMOVE = GUICtrlCreateButton ( "Remove" , 227 , 270 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNPROXYREMOVE , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetState ( $IDBTNPROXYREMOVE , $GUI_DISABLE )
	$G_IDLBLPROXYSTATUS = GUICtrlCreateLabel ( "Status: (refreshing...)" , 10 , 330 , 575 , 20 , $SS_CENTER )
	GUICtrlSetFont ( $G_IDLBLPROXYSTATUS , 9 , 700 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDLBLPROXYSTATUS , 5592405 )
	GUICtrlCreateLabel ( "Manage mitmproxy to intercept and neutralise Adobe heartbeat traffic." & @CRLF & @CRLF & "Setup installs mitmproxy and trusts the certificate." & @CRLF & @CRLF & "Start / Stop Proxy runs the proxy. Targeting sets Global or specific apps." & @CRLF & @CRLF & "Open Log views activity. Remove uninstalls everything cleanly." & @CRLF & @CRLF & "Credit to MP7909." , ( 595 + 4294966716 ) / 2 , 410 , 580 , 160 , $SS_CENTER )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	$G_IDHYPERLINKPROXY = GUICtrlCreateLabel ( "GenP Wiki && Guides" , ( 595 + 4294967136 ) / 2 , 580 , 160 , 24 , BitOR ( $SS_CENTER , $SS_NOTIFY ) )
	GUICtrlSetFont ( $G_IDHYPERLINKPROXY , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDHYPERLINKPROXY , 0 )
	GUICtrlSetBkColor ( $G_IDHYPERLINKPROXY , $GUI_BKCOLOR_TRANSPARENT )
	GUICtrlSetCursor ( $G_IDHYPERLINKPROXY , 0 )
	GUICtrlCreateTabItem ( "" )
	Local $HFIREWALLTAB = GUICtrlCreateTabItem ( "Firewall" )
	$SCLEANFIREWALLTEXT = "FIREWALL"
	$IDLABELCLEANFIREWALL = GUICtrlCreateLabel ( $SCLEANFIREWALLTEXT , ( 595 + 4294966716 ) / 2 , 50 , 580 , 20 , $SS_CENTER )
	GUICtrlSetFont ( $IDLABELCLEANFIREWALL , 10 , 700 )
	$IDBTNCREATEFW = GUICtrlCreateButton ( "Add Rules" , 227 , 90 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNCREATEFW , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNTOGGLEFW = GUICtrlCreateButton ( "Toggle Rules" , 227 , 135 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNTOGGLEFW , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetState ( $IDBTNTOGGLEFW , $GUI_DISABLE )
	$IDBTNREMOVEFW = GUICtrlCreateButton ( "Remove Rules" , 227 , 180 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNREMOVEFW , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetState ( $IDBTNREMOVEFW , $GUI_DISABLE )
	$IDBTNOPENWF = GUICtrlCreateButton ( "Open Windows Firewall" , 227 , 225 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNOPENWF , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlCreateLabel ( "Manage Firewall rules to block applications from internet access, which may reduce popups." & @CRLF & @CRLF & "Add or remove outbound rules, enable or disable them, or delete all rules." & @CRLF & @CRLF & "Note: Manages Windows Defender Firewall only - third-party firewalls need manual setup." & @CRLF & @CRLF & "Some application features may not function when internet access is blocked." , ( 595 + 4294966716 ) / 2 , 410 , 580 , 130 , $SS_CENTER )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNFIREWALLINFO = GUICtrlCreateDummy ( )
	$G_IDHYPERLINKFW = GUICtrlCreateLabel ( "GenP Wiki && Guides" , ( 595 + 4294967136 ) / 2 , 580 , 160 , 24 , BitOR ( $SS_CENTER , $SS_NOTIFY ) )
	GUICtrlSetFont ( $G_IDHYPERLINKFW , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDHYPERLINKFW , 0 )
	GUICtrlSetBkColor ( $G_IDHYPERLINKFW , $GUI_BKCOLOR_TRANSPARENT )
	GUICtrlSetCursor ( $G_IDHYPERLINKFW , 0 )
	GUICtrlCreateTabItem ( "" )
	$HPOPUPTAB = GUICtrlCreateTabItem ( "AGS" )
	$SREMOVEAGSTEXT = "GENUINE SERVICES"
	$IDLABELREMOVEAGS = GUICtrlCreateLabel ( $SREMOVEAGSTEXT , ( 595 + 4294966716 ) / 2 , 50 , 580 , 20 , $SS_CENTER )
	GUICtrlSetFont ( $IDLABELREMOVEAGS , 10 , 700 )
	$IDBTNREMOVEAGS = GUICtrlCreateButton ( "Remove AGS" , 227 , 90 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNREMOVEAGS , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNDUMMYAGS = GUICtrlCreateButton ( "Dummy AGS" , 227 , 135 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNDUMMYAGS , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNRESTOREAGS = GUICtrlCreateButton ( "Restore AGS" , 227 , 180 , 140 , 32 )
	GUICtrlSetFont ( $IDBTNRESTOREAGS , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetState ( $IDBTNRESTOREAGS , $GUI_DISABLE )
	GUICtrlCreateLabel ( "Stops 'Adobe Genuine Service Alert' popups by removing the AGS components." & @CRLF & @CRLF & "Or redirecting the services using dummy files to prevent background activity." & @CRLF & @CRLF & "Use Restore AGS to remove all dummies and restore back to originals." & @CRLF & @CRLF & "Note: This applies only to popups with the 'Genuine Service Alert' header." , ( 595 + 4294966716 ) / 2 , 410 , 580 , 130 , $SS_CENTER )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	$IDBTNAGSINFO = GUICtrlCreateDummy ( )
	$G_IDHYPERLINKAGS = GUICtrlCreateLabel ( "GenP Wiki && Guides" , ( 595 + 4294967136 ) / 2 , 580 , 160 , 24 , BitOR ( $SS_CENTER , $SS_NOTIFY ) )
	GUICtrlSetFont ( $G_IDHYPERLINKAGS , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDHYPERLINKAGS , 0 )
	GUICtrlSetBkColor ( $G_IDHYPERLINKAGS , $GUI_BKCOLOR_TRANSPARENT )
	GUICtrlSetCursor ( $G_IDHYPERLINKAGS , 0 )
	$G_IDHYPERLINKPOPUP = $G_IDHYPERLINKAGS
	GUICtrlCreateTabItem ( "" )
	$HLOGTAB = GUICtrlCreateTabItem ( "Log" )
	$IDMEMO = GUICtrlCreateEdit ( "" , 10 , 35 , 575 , 472 , BitOR ( $ES_READONLY , $ES_CENTER , $WS_DISABLED ) )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKVCENTER )
	GUICtrlSetLimit ( $IDMEMO , 2147483647 )
	$IDLOG = GUICtrlCreateEdit ( "" , 10 , 35 , 575 , 472 , BitOR ( $WS_VSCROLL , $ES_AUTOVSCROLL , $ES_READONLY ) )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKVCENTER )
	GUICtrlSetLimit ( $IDLOG , 2147483647 )
	GUICtrlSetState ( $IDLOG , $GUI_HIDE )
	GUICtrlSetData ( $IDLOG , "Activity Log" & @CRLF & "- - - - - - - - - - -" & @CRLF & @CRLF & "GenP Version: " & $G_VERSION & @CRLF & "Config Version: " & $CONFIGVERVAR & @CRLF )
	$IDBTNCOPYLOG = GUICtrlCreateButton ( "Copy" , 247 , 520 , 110 , 32 )
	GUICtrlSetImage ( + 4294967295 , "imageres.dll" , + 4294967219 , 0 )
	GUICtrlSetResizing ( + 4294967295 , $GUI_DOCKAUTO )
	$G_IDHYPERLINKLOG = GUICtrlCreateLabel ( "GenP Wiki && Guides" , ( 595 + 4294967136 ) / 2 , 580 , 160 , 24 , BitOR ( $SS_CENTER , $SS_NOTIFY ) )
	GUICtrlSetFont ( $G_IDHYPERLINKLOG , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetColor ( $G_IDHYPERLINKLOG , 0 )
	GUICtrlSetBkColor ( $G_IDHYPERLINKLOG , $GUI_BKCOLOR_TRANSPARENT )
	GUICtrlSetCursor ( $G_IDHYPERLINKLOG , 0 )
	GUICtrlCreateTabItem ( "" )
	MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "Waiting for user action." )
	GUISetState ( @SW_SHOW )
	Global $G_AOPTCTRLS [ 16 ] = [ $IDFINDACC , $IDONLYAFOLDERS , $IDSHOWBETAAPPS , $IDENABLEGOOD1 , $IDSHOWLAUNCHBAR , $IDENABLENGLFIREWALL , $IDOLDERVERDL , $IDRESETONSAVE , $IDCLEARLICCACHES , $IDTRIGGERCAPTURELAUNCH , $IDRECONCILESTATES , $IDCREATESTATES , $IDUSECUSTOMDEFAULT , $IDBTNSETCUSTOMPATH , $IDCUSTOMDOMAINLISTINPUT , $IDFINALCLEANCHECK ]
	Global $G_ATOOLCTRLS [ 20 ] = [ $IDBTNUPDATEHOSTS , $IDBTNCLEANHOSTS , $IDBTNEDITHOSTS , $IDBTNRESTOREHOSTS , $IDBTNCREATEFW , $IDBTNTOGGLEFW , $IDBTNREMOVEFW , $IDBTNOPENWF , $IDBTNTOGGLERUNTIMEINSTALLER , $IDBTNTOGGLEWINTRUST , $IDBTNDEVOVERRIDE , $IDBTNREMOVEAGS , $IDBTNDUMMYAGS , $IDBTNRESTOREAGS , $IDBTNSETTRUSTPATH , $IDBTNAGSINFO , $IDBTNFIREWALLINFO , $IDBTNHOSTSINFO , $IDBTNRUNTIMEINFO , $IDBTNWINTRUSTINFO ]
	Global $G_ACHECKCTRLS [ 5 ] = [ $IDBTNCHECKALL , $IDBTNUNCHECKALL , $IDBTNCHECKUNPATCHED , $IDBTNCHECKPATCHED , $IDBTNREFRESH ]
	GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_FOCUS )
	GUIRegisterMsg ( $WM_COMMAND , "hL_WM_COMMAND" )
	GUIRegisterMsg ( $WM_NOTIFY , "WM_NOTIFY" )
	GUIRegisterMsg ( $WM_CLOSE , "_GenP_WM_CLOSE" )
	GUIRegisterMsg ( $WM_SIZE , "_GenP_WM_SIZE" )
	GUIRegisterMsg ( $WM_ACTIVATE , "_GenP_WM_ACTIVATE" )
	_SNAPSHOTOPTIONS ( )
	Local $SAGSFOLDERSTARTUP = EnvGet ( "ProgramFiles(x86)" ) & "\Common Files\Adobe\AdobeGCClient"
	If FileExists ( $SAGSFOLDERSTARTUP & "\AdobeGCClient.exe.bak" ) Or FileExists ( $SAGSFOLDERSTARTUP & "\AGMService.exe.bak" ) Or FileExists ( $SAGSFOLDERSTARTUP & "\AGSService.exe.bak" ) Then
		GUICtrlSetState ( $IDBTNRESTOREAGS , $GUI_ENABLE )
	EndIf
	_REFRESHPROXYSTATUS ( )
EndFunc
Func _MSGBOXCENTERINIT ( )
	$G_PMSGBOXCBT = DllCallbackRegister ( "_MsgBoxCBTProc" , "long" , "int;wparam;lparam" )
	Local $ATID = DllCall ( "kernel32.dll" , "dword" , "GetCurrentThreadId" )
	Local $AHOOK = DllCall ( "user32.dll" , "handle" , "SetWindowsHookEx" , "int" , 5 , "ptr" , DllCallbackGetPtr ( $G_PMSGBOXCBT ) , "ptr" , 0 , "dword" , $ATID [ 0 ] )
	If IsArray ( $AHOOK ) Then $G_HMSGBOXHOOK = $AHOOK [ 0 ]
EndFunc
Func _MSGBOXCBTPROC ( $NCODE , $WPARAM , $LPARAM )
	If $NCODE = 5 Then
		Local $ACLS = DllCall ( "user32.dll" , "int" , "GetClassName" , "hwnd" , $WPARAM , "wstr" , "" , "int" , 256 )
		If IsArray ( $ACLS ) And $ACLS [ 2 ] = "#32770" Then
			Local $ABOX = WinGetPos ( $WPARAM ) , $APAR = WinGetPos ( $MYHGUI )
			If IsArray ( $ABOX ) And IsArray ( $APAR ) Then WinMove ( $WPARAM , "" , $APAR [ 0 ] + ( $APAR [ 2 ] - $ABOX [ 2 ] ) / 2 , $APAR [ 1 ] + ( $APAR [ 3 ] - $ABOX [ 3 ] ) / 2 )
		EndIf
	EndIf
	Local $ARET = DllCall ( "user32.dll" , "lresult" , "CallNextHookEx" , "handle" , $G_HMSGBOXHOOK , "int" , $NCODE , "wparam" , $WPARAM , "lparam" , $LPARAM )
	Return $ARET [ 0 ]
EndFunc
Func _CCXEXTDIR ( )
	Return EnvGet ( "CommonProgramFiles" ) & "\Adobe\UXP\extensions"
EndFunc
Func _CCXFOLDERVER ( $SNAME )
	Local $A = StringRegExp ( $SNAME , "^com\.adobe\.ccx\.start-([0-9]+(?:\.[0-9]+)*)$" , 1 )
	If @error Then Return ""
	Return $A [ 0 ]
EndFunc
Func _CCXVERCMP ( $SA , $SB )
	Local $AA = StringSplit ( $SA , "." , $STR_NOCOUNT )
	Local $AB = StringSplit ( $SB , "." , $STR_NOCOUNT )
	Local $IMAX = ( UBound ( $AA ) > UBound ( $AB ) ) ? UBound ( $AA ) : UBound ( $AB )
	For $I = 0 To $IMAX + 4294967295
		Local $NA = ( $I < UBound ( $AA ) ) ? Number ( $AA [ $I ] ) : 0
		Local $NB = ( $I < UBound ( $AB ) ) ? Number ( $AB [ $I ] ) : 0
		If $NA > $NB Then Return 1
		If $NA < $NB Then Return + 4294967295
	Next
	Return 0
EndFunc
Func _CCXRESTOREFOLDERBAKS ( $SFOLDER )
	Local $ABAKS = _FILELISTTOARRAYREC ( $SFOLDER , "*.bak" , $FLTAR_FILES , $FLTAR_RECUR , $FLTAR_NOSORT , $FLTAR_FULLPATH )
	If Not IsArray ( $ABAKS ) Then Return
	For $I = 1 To $ABAKS [ 0 ]
		Local $SORIG = StringTrimRight ( $ABAKS [ $I ] , 4 )
		FileCopy ( $ABAKS [ $I ] , $SORIG , $FC_OVERWRITE )
		FileDelete ( $ABAKS [ $I ] )
	Next
EndFunc
Func _ENSURECCXSTARTPINNED ( )
	Local $SEXT = _CCXEXTDIR ( )
	If Not FileExists ( $SEXT ) Then Return
	Local $SKG = IniRead ( $SINIPATH , "Options" , "CcxKnownGood" , "10.8.1" )
	Local $ADIRS = _FILELISTTOARRAY ( $SEXT , "com.adobe.ccx.start-*" , 2 )
	If IsArray ( $ADIRS ) Then
		For $I = 1 To $ADIRS [ 0 ]
			If StringRight ( $ADIRS [ $I ] , 5 ) = ".orig" Then ContinueLoop
			Local $SVER = _CCXFOLDERVER ( $ADIRS [ $I ] )
			If $SVER = "" Then ContinueLoop
			If _CCXVERCMP ( $SVER , $SKG ) > 0 Then
				Local $SSRC = $SEXT & "\" & $ADIRS [ $I ]
				Local $SDST = $SSRC & ".orig"
				_CCXRESTOREFOLDERBAKS ( $SSRC )
				If FileExists ( $SDST ) Then DirRemove ( $SDST , 1 )
				DirMove ( $SSRC , $SDST , $FC_OVERWRITE )
				LOGWRITE ( 1 , "CCX Start: neutralised newer extension " & $ADIRS [ $I ] )
			EndIf
		Next
	EndIf
	Local $AORIGS = _FILELISTTOARRAY ( $SEXT , "com.adobe.ccx.start-*.orig" , 2 )
	If IsArray ( $AORIGS ) Then
		Local $SKEEPVER = "" , $SKEEPNAME = ""
		For $I = 1 To $AORIGS [ 0 ]
			Local $SV = _CCXFOLDERVER ( StringTrimRight ( $AORIGS [ $I ] , 5 ) )
			If $SV = "" Or _CCXVERCMP ( $SV , $SKG ) <= 0 Then ContinueLoop
			If $SKEEPVER = "" Or _CCXVERCMP ( $SV , $SKEEPVER ) > 0 Then
				$SKEEPVER = $SV
				$SKEEPNAME = $AORIGS [ $I ]
			EndIf
		Next
		For $I = 1 To $AORIGS [ 0 ]
			If $AORIGS [ $I ] = $SKEEPNAME Then ContinueLoop
			Local $SV2 = _CCXFOLDERVER ( StringTrimRight ( $AORIGS [ $I ] , 5 ) )
			If $SV2 = "" Or _CCXVERCMP ( $SV2 , $SKG ) <= 0 Then ContinueLoop
			DirRemove ( $SEXT & "\" & $AORIGS [ $I ] , 1 )
			LOGWRITE ( 1 , "CCX Start: removed older neutralised extension " & $AORIGS [ $I ] )
		Next
	EndIf
	If Not FileExists ( $SEXT & "\com.adobe.ccx.start-" & $SKG ) Then
		Local $STMP = @TempDir & "\ccx-start-" & $SKG & ".zip"
		FileInstall ( "resources\ccx-start-10.8.1.zip" , $STMP , 1 )
		If FileExists ( $STMP ) Then
			Local $SPS = "Expand-Archive -LiteralPath '" & $STMP & "' -DestinationPath '" & $SEXT & "' -Force"
			RunWait ( @ComSpec & " /c powershell.exe -NoProfile -ExecutionPolicy Bypass -Command """ & $SPS & """" , "" , @SW_HIDE )
			FileDelete ( $STMP )
			LOGWRITE ( 1 , "CCX Start: extracted embedded known-good " & $SKG )
		EndIf
	EndIf
	Local $SKGORIG = $SEXT & "\com.adobe.ccx.start-" & $SKG & ".orig"
	If FileExists ( $SKGORIG ) Then
		DirRemove ( $SKGORIG , 1 )
		LOGWRITE ( 1 , "CCX Start: removed stray known-good .orig leftover " & $SKG & ".orig" )
	EndIf
EndFunc
Func _RESTORECCXSTART ( )
	Local $SEXT = _CCXEXTDIR ( )
	If Not FileExists ( $SEXT ) Then Return
	Local $SKG = IniRead ( $SINIPATH , "Options" , "CcxKnownGood" , "10.8.1" )
	Local $SKGDIR = $SEXT & "\com.adobe.ccx.start-" & $SKG
	If FileExists ( $SKGDIR ) Then
		DirRemove ( $SKGDIR , 1 )
		LOGWRITE ( 1 , "CCX Start restore: removed pinned known-good " & $SKG )
	EndIf
	Local $AORIG = _FILELISTTOARRAY ( $SEXT , "com.adobe.ccx.start-*.orig" , 2 )
	If IsArray ( $AORIG ) Then
		For $I = 1 To $AORIG [ 0 ]
			Local $SDST = $SEXT & "\" & StringTrimRight ( $AORIG [ $I ] , 5 )
			If FileExists ( $SDST ) Then
				LOGWRITE ( 1 , "CCX Start restore: skip (active exists) " & $AORIG [ $I ] )
			Else
				DirMove ( $SEXT & "\" & $AORIG [ $I ] , $SDST , $FC_OVERWRITE )
				LOGWRITE ( 1 , "CCX Start restore: restored " & $AORIG [ $I ] )
			EndIf
		Next
	EndIf
EndFunc
Func RECURSIVEFILESEARCH ( $INSTARTDIR , $DEPTH , $FILECOUNT )
	Local $RECURSIVEFILESEARCH_MAXDEEP = 8
	If $DEPTH > $RECURSIVEFILESEARCH_MAXDEEP Then Return
	If $DEPTH = 0 Then _ENSURECCXSTARTPINNED ( )
	Local $STARTDIR = $INSTARTDIR & "\"
	$FILESEARCHEDCOUNT += 1
	Local $HSEARCH = FileFindFirstFile ( $STARTDIR & "*.*" )
	If @error Then Return
	Local $NEXT , $IPATH , $ISDIR
	While $FINTERRUPT = 0
		$NEXT = FileFindNextFile ( $HSEARCH )
		$FILESEARCHEDCOUNT += 1
		If @error Then ExitLoop
		$ISDIR = StringInStr ( FileGetAttrib ( $STARTDIR & $NEXT ) , "D" )
		If $ISDIR Then
			If StringInStr ( $NEXT , "(Prerelease)" ) Then ContinueLoop
			If StringRegExp ( $NEXT , "(?i)^com\.adobe\.ccx\.start-.*\.orig$" ) Then ContinueLoop
			Local $TARGETDEPTH
			$TARGETDEPTH = RECURSIVEFILESEARCH ( $STARTDIR & $NEXT , $DEPTH + 1 , $FILECOUNT )
		Else
			$IPATH = $STARTDIR & $NEXT
			Local $FILENAMECROPPED , $PATHTOCHECK
			If ( IsArray ( $TARGETFILELIST ) ) Then
				For $FILETARGET In $TARGETFILELIST
					$PATHTOCHECK = ""
					If StringInStr ( $FILETARGET , "|" ) Then
						Local $AFT = StringSplit ( $FILETARGET , "|" , $STR_ENTIRESPLIT )
						$PATHTOCHECK = $AFT [ 2 ]
						$FILETARGET = $AFT [ 1 ]
					ElseIf StringInStr ( $FILETARGET , "$" ) Then
						Local $AFT = StringSplit ( $FILETARGET , "$" , $STR_ENTIRESPLIT )
						$PATHTOCHECK = $AFT [ 2 ]
						$FILETARGET = $AFT [ 1 ]
					EndIf
					Local $SBASENAMELC = StringLower ( StringRegExpReplace ( $IPATH , "^.*\\" , "" ) )
					If $SBASENAMELC = StringLower ( $FILETARGET ) Then
						If Not StringInStr ( $IPATH , ".bak" ) And Not StringInStr ( StringLower ( $IPATH ) , "wintrust" ) Then
							If ( StringInStr ( $IPATH , "Adobe" ) Or StringInStr ( $IPATH , "Acrobat" ) ) Or $BONLYAFOLDERS = 0 Then
								Local $BPATHMATCHES = True
								If $PATHTOCHECK <> "" Then
									If StringInStr ( $PATHTOCHECK , "*" ) Then
										Local $SREGEX = StringReplace ( $PATHTOCHECK , "\" , "\\" )
										$SREGEX = StringReplace ( $SREGEX , "." , "\." )
										$SREGEX = StringReplace ( $SREGEX , "*" , "[^\\]*" )
										$BPATHMATCHES = ( StringRegExp ( $IPATH , "(?i)" & $SREGEX ) = 1 )
									Else
										$BPATHMATCHES = ( StringInStr ( $IPATH , $PATHTOCHECK ) > 0 )
									EndIf
								EndIf
								If $BPATHMATCHES Then
									_STOREFILEINMASTER ( $IPATH )
								EndIf
							ElseIf StringInStr ( $IPATH , ".bak" ) Then
								_ARRAYADD ( $FILESTORESTORE , $IPATH )
							EndIf
						EndIf
					EndIf
				Next
			EndIf
		EndIf
	WEnd
	If 1 = Random ( 0 , 10 , 1 ) Then
		MEMOWRITE ( @CRLF & "Searching in " & $FILECOUNT & " files" & @TAB & @TAB & "Found : " & UBound ( $G_AALLFILES ) & @CRLF & "---" & @CRLF & "Level: " & $DEPTH & " Time elapsed : " & Round ( TimerDiff ( $TIMESTAMP ) / 1000 , 0 ) & " second(s)" & @TAB & @TAB & "Excluded because of *.bak: " & UBound ( $FILESTORESTORE ) & @CRLF & "---" & @CRLF & $INSTARTDIR )
		PROGRESSWRITE ( $PROGRESSFILECOUNTSCALE * $FILESEARCHEDCOUNT )
		_SHOWSTATUSSCREEN ( "scanning" , $INSTARTDIR )
		_SUBPROGRESSWRITE ( Mod ( $G_DOTCOUNTER * 5 , 101 ) )
	EndIf
	FileClose ( $HSEARCH )
EndFunc
Func _STOREFILEINMASTER ( $SPATH )
	If StringInStr ( $SPATH , "(Prerelease)" ) Then Return
	Local $SFILENAME = StringRegExpReplace ( $SPATH , "^.*\\" , "" )
	Local $SFILENAMELC = StringLower ( $SFILENAME )
	Local $SAUXFILESTOSKIP = "|dynamic-torqnative.dll|lec.dll|"
	If StringInStr ( $SAUXFILESTOSKIP , "|" & $SFILENAMELC & "|" ) Then
		For $K = 0 To UBound ( $G_AALLFILES ) + 4294967295
			If $G_AALLFILES [ $K ] [ 1 ] = $SFILENAME Then Return
		Next
	EndIf
	For $K = 0 To UBound ( $G_AALLFILES ) + 4294967295
		If $G_AALLFILES [ $K ] [ 0 ] = $SPATH Then Return
	Next
	Local $SPATHLC = StringLower ( $SPATH )
	Local $BISACC = StringInStr ( $SPATHLC , "\common files\adobe\" ) > 0
	Local $BISBETA = ( StringInStr ( $SPATH , "(Beta)" ) > 0 ) Or ( StringInStr ( $SPATH , " Beta\" ) > 0 ) Or ( StringInStr ( $SPATHLC , "\adobe animate beta" ) > 0 )
	Local $BREQGOOD1 = ( StringInStr ( $G_SREQUIRESGOOD1FILES , "|" & $SFILENAMELC & "|" ) > 0 )
	Local $BISNGL = ( StringRegExp ( $SFILENAMELC , "^adobe_licensing_(wf|wf_helper|helper).*\.exe$" ) > 0 ) And ( StringInStr ( $SPATHLC , "\acrobat\" ) = 0 ) And ( StringInStr ( $SPATHLC , "acro" ) = 0 )
	Local $IIDX = UBound ( $G_AALLFILES )
	ReDim $G_AALLFILES [ $IIDX + 1 ] [ 6 ]
	$G_AALLFILES [ $IIDX ] [ 0 ] = $SPATH
	$G_AALLFILES [ $IIDX ] [ 1 ] = $SFILENAME
	$G_AALLFILES [ $IIDX ] [ 2 ] = $BISACC
	$G_AALLFILES [ $IIDX ] [ 3 ] = $BISBETA
	$G_AALLFILES [ $IIDX ] [ 4 ] = $BREQGOOD1
	$G_AALLFILES [ $IIDX ] [ 5 ] = $BISNGL
	_ARRAYADD ( $FILESTOPATCH , $SPATH )
	_BUMPSCANCOUNTERS ( $SPATH )
EndFunc
Func _PICKEXTRAADOBEDRIVES ( $SWINDRV , $SMYDRV )
	Local $ADRIVES = DriveGetDrive ( "FIXED" )
	If @error Or $ADRIVES [ 0 ] = 0 Then Return ""
	Local $ASHOW [ 0 ]
	For $I = 1 To $ADRIVES [ 0 ]
		Local $SDRV = StringUpper ( StringLeft ( $ADRIVES [ $I ] , 2 ) )
		If StringLower ( $SDRV ) <> StringLower ( $SWINDRV ) And StringLower ( $SDRV ) <> StringLower ( $SMYDRV ) Then
			ReDim $ASHOW [ UBound ( $ASHOW ) + 1 ]
			$ASHOW [ UBound ( $ASHOW ) + 4294967295 ] = $SDRV
		EndIf
	Next
	If UBound ( $ASHOW ) = 0 Then Return ""
	Local $IH = 60 + UBound ( $ASHOW ) * 30 + 44
	Local $AMAINPOS2 = WinGetPos ( $MYHGUI )
	Local $IPICKX = $AMAINPOS2 [ 0 ] + ( $AMAINPOS2 [ 2 ] + 4294967016 ) / 2
	Local $IPICKY = $AMAINPOS2 [ 1 ] + ( $AMAINPOS2 [ 3 ] - $IH ) / 2
	Local $HPICK = GUICreate ( "Additional Drive Scan" , 280 , $IH , $IPICKX , $IPICKY , BitOR ( $WS_POPUP , $WS_CAPTION , $WS_SYSMENU ) , $WS_EX_TOPMOST )
	GUICtrlCreateLabel ( "Scan for leftover Adobe .bak files on:" , 10 , 12 , 260 , 18 )
	GUICtrlCreateLabel ( "(Drives already covered are excluded)" , 10 , 30 , 260 , 16 )
	GUICtrlSetFont ( + 4294967295 , 8 , 400 , 2 , "Segoe UI" )
	Local $ACHK [ UBound ( $ASHOW ) ]
	For $I = 0 To UBound ( $ASHOW ) + 4294967295
		Local $SLABEL = $ASHOW [ $I ]
		Local $SVOL = DriveGetLabel ( $ASHOW [ $I ] & "\" )
		If $SVOL <> "" Then $SLABEL &= "  (" & $SVOL & ")"
		$ACHK [ $I ] = GUICtrlCreateCheckbox ( $SLABEL , 20 , 55 + $I * 30 , 240 , 25 , $BS_AUTOCHECKBOX )
	Next
	Local $IDOK = GUICtrlCreateButton ( "OK" , 55 , 55 + UBound ( $ASHOW ) * 30 + 8 , 75 , 28 )
	Local $IDSKIP = GUICtrlCreateButton ( "Skip" , 150 , 55 + UBound ( $ASHOW ) * 30 + 8 , 75 , 28 )
	GUISetState ( @SW_DISABLE , $MYHGUI )
	GUISetState ( @SW_SHOW , $HPICK )
	Local $SRESULT = ""
	While True
		Local $IMSG = GUIGetMsg ( )
		If $IMSG = $IDOK Or $IMSG = $GUI_EVENT_CLOSE Then
			For $I = 0 To UBound ( $ASHOW ) + 4294967295
				If BitAND ( GUICtrlRead ( $ACHK [ $I ] ) , $GUI_CHECKED ) Then
					$SRESULT &= ( $SRESULT = "" ? "" : "," ) & StringLeft ( $ASHOW [ $I ] , 1 )
				EndIf
			Next
			ExitLoop
		EndIf
		If $IMSG = $IDSKIP Then ExitLoop
	WEnd
	GUISetState ( @SW_ENABLE , $MYHGUI )
	GUIDelete ( $HPICK )
	Return $SRESULT
EndFunc
Func _RUNFINALCLEANCHECK ( )
	Local $SREPORT = ""
	Local $SWINDRIVE = StringUpper ( StringLeft ( @WindowsDir , 2 ) )
	Local $SMYDEFDRIVE = StringUpper ( StringLeft ( $MYDEFPATH , 2 ) )
	Local $SEXTRADRIVES = _PICKEXTRAADOBEDRIVES ( $SWINDRIVE , $SMYDEFDRIVE )
	Local $AFCCPOS = WinGetPos ( $MYHGUI )
	Local $IFCCW = 380 , $IFCCH = 76
	Local $HFCCSTATUS = GUICreate ( "Final Adobe Clean Check" , $IFCCW , $IFCCH , $AFCCPOS [ 0 ] + ( $AFCCPOS [ 2 ] - $IFCCW ) / 2 , $AFCCPOS [ 1 ] + ( $AFCCPOS [ 3 ] - $IFCCH ) / 2 , BitOR ( $WS_POPUP , $WS_CAPTION ) , $WS_EX_TOPMOST )
	Local $IDSTEPLABEL = GUICtrlCreateLabel ( "Starting..." , 10 , 12 , $IFCCW + 4294967276 , 20 )
	Local $IDSTEPBAR = GUICtrlCreateProgress ( 10 , 42 , $IFCCW + 4294967276 , 16 )
	GUISetState ( @SW_DISABLE , $MYHGUI )
	GUISetState ( @SW_SHOW , $HFCCSTATUS )
	GUICtrlSetData ( $IDSTEPLABEL , "Removing windows defender firewall rules..." )
	GUICtrlSetData ( $IDSTEPBAR , 10 )
	If CHECKTHIRDPARTYFIREWALL ( ) Then
		$SREPORT &= "Firewall rules:   Third-party firewall active - remove Adobe rules manually." & @CRLF
		MsgBox ( BitOR ( $MB_OK , $MB_ICONEXCLAMATION ) , "Final Adobe Clean Check  -  Firewall" , "A third-party firewall is active on this system." & @CRLF & @CRLF & "GenP cannot automatically check or remove Adobe firewall rules." & @CRLF & @CRLF & "Please open your firewall software, remove any Adobe outbound rules" & @CRLF & "manually, then click OK to continue." )
	ElseIf _WINFIREWALLSERVICEREADY ( ) Then
		Local $SFWPS = "powershell.exe -NoProfile -Command """ & "$r = 0; " & "Get-NetFirewallRule -Direction Outbound -ErrorAction SilentlyContinue | " & "Where-Object { $_.DisplayName -like 'Adobe-Block*' -or $_.Group -eq 'GenP NGL Firewall' } | " & "ForEach-Object { Remove-NetFirewallRule -Name $_.Name -ErrorAction SilentlyContinue; $r++ }; " & "Write-Output $r"""
		Local $IPIDFW = Run ( @ComSpec & " /c " & $SFWPS , "" , @SW_HIDE , $STDOUT_CHILD )
		ProcessWaitClose ( $IPIDFW , 15000 )
		Local $IFWREMOVED = Int ( StringStripWS ( StdoutRead ( $IPIDFW ) , 3 ) )
		If $IFWREMOVED > 0 Then
			$SREPORT &= "Firewall rules:   " & $IFWREMOVED & " GenP rule(s) removed." & @CRLF
			MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Firewall" , "Firewall rules: " & $IFWREMOVED & " GenP Adobe rule(s) removed." & @CRLF & @CRLF & "Click OK to continue." )
		Else
			$SREPORT &= "Firewall rules:   None found." & @CRLF
			MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Firewall" , "Firewall rules: none found  -  all clear." & @CRLF & @CRLF & "Click OK to continue." )
		EndIf
	Else
		$SREPORT &= "Firewall rules:   Windows Firewall service unavailable - skipped." & @CRLF
	EndIf
	GUICtrlSetData ( $IDSTEPLABEL , "Checking proxy and mitmproxy..." )
	GUICtrlSetData ( $IDSTEPBAR , 20 )
	Local $BMITMINSTALLED = _ISMITMPROXYINSTALLED ( )
	If $BMITMINSTALLED Then
		_REMOVEMITMPROXY ( )
		$SREPORT &= "Proxy/mitmproxy:  Stopped, certificate removed, files deleted." & @CRLF
	ElseIf _ISWINDOWSPROXYON ( ) Then
		_DISABLEWINDOWSPROXY ( )
		RunWait ( @ComSpec & " /c netsh winhttp reset proxy" , "" , @SW_HIDE )
		$SREPORT &= "Proxy:            Windows proxy disabled." & @CRLF
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Proxy" , "Proxy: Windows system proxy has been disabled." & @CRLF & @CRLF & "Click OK to continue." )
	Else
		$SREPORT &= "Proxy/mitmproxy:  Not configured." & @CRLF
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Proxy" , "Proxy / mitmproxy: not configured  -  all clear." & @CRLF & @CRLF & "Click OK to continue." )
	EndIf
	GUICtrlSetData ( $IDSTEPLABEL , "Removing scheduled tasks and log files..." )
	GUICtrlSetData ( $IDSTEPBAR , 33 )
	Local $STASKREPORT = ""
	If _ISHOSTSAUTOUPDATEINSTALLED ( ) Then
		_REMOVEHOSTSAUTOUPDATE ( True )
		$STASKREPORT &= "UpdateHostsFile task removed"
	EndIf
	If _ISGUDECLEANUPINSTALLED ( ) Then
		_REMOVEGUDECLEANUP ( )
		$STASKREPORT &= ( $STASKREPORT <> "" ? ", " : "" ) & "Gude Log Cleanup task removed"
	EndIf
	If FileExists ( $G_SHAU_LOG_TARGET ) Then FileDelete ( $G_SHAU_LOG_TARGET )
	If FileExists ( $G_SGUDE_LOG_TARGET ) Then FileDelete ( $G_SGUDE_LOG_TARGET )
	$SREPORT &= "Scheduled tasks:  " & ( $STASKREPORT <> "" ? $STASKREPORT & "." : "No GenP tasks found." ) & @CRLF
	MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Scheduled Tasks" , "Scheduled tasks:" & @CRLF & @CRLF & ( $STASKREPORT <> "" ? $STASKREPORT & "." : "No GenP tasks found  -  all clear." ) & @CRLF & @CRLF & "Click OK to continue." )
	GUICtrlSetData ( $IDSTEPLABEL , "Cleaning hosts file..." )
	GUICtrlSetData ( $IDSTEPBAR , 46 )
	Local $SHOSTSPATH = @WindowsDir & "\System32\drivers\etc\hosts"
	Local $SHMARKER = "# START - Adobe Blocklist"
	FileSetAttrib ( $SHOSTSPATH , "-R" )
	Local $SHOSTSCONTENT = FileRead ( $SHOSTSPATH )
	Local $SHOSTSMSG = ""
	If Not @error And StringInStr ( $SHOSTSCONTENT , $SHMARKER ) Then
		$SHOSTSCONTENT = StringRegExpReplace ( $SHOSTSCONTENT , "(?s)# START - Adobe Blocklist.*?# END - Adobe Blocklist" , "" )
		Local $HHF = FileOpen ( $SHOSTSPATH , 2 )
		FileWrite ( $HHF , $SHOSTSCONTENT )
		FileClose ( $HHF )
		$SHOSTSMSG = "GenP blocklist entries removed."
	Else
		$SHOSTSMSG = "No GenP entries found."
	EndIf
	$SHOSTSCONTENT = FileRead ( $SHOSTSPATH )
	Local $AHLINES = StringSplit ( $SHOSTSCONTENT , @LF , 1 )
	Local $BHASADOBELINES = False
	For $IHL = 1 To $AHLINES [ 0 ]
		Local $SHL = StringStripWS ( $AHLINES [ $IHL ] , 3 )
		If $SHL = "" Or StringLeft ( $SHL , 1 ) = "#" Then ContinueLoop
		If StringInStr ( StringLower ( $SHL ) , "adobe" ) Then
			$BHASADOBELINES = True
			ExitLoop
		EndIf
	Next
	Local $SETCDIR = @WindowsDir & "\System32\drivers\etc\"
	If $BHASADOBELINES Then
		Local $SHOSTSPLAIN = $SETCDIR & "hosts.plain"
		If FileExists ( $SHOSTSPLAIN ) Then
			$SHOSTSMSG &= "  Additional Adobe entries found  -  please replace manually (see below)."
			MsgBox ( BitOR ( $MB_OK , $MB_ICONEXCLAMATION ) , "Final Adobe Clean Check  -  Hosts File" , "Adobe entries were still found in your hosts file." & @CRLF & @CRLF & "Your original backup (hosts.plain) exists. Please replace your" & @CRLF & "hosts file with either:" & @CRLF & @CRLF & "  1) Your backup file at:" & @CRLF & "     C:\Windows\System32\drivers\etc\hosts.plain" & @CRLF & @CRLF & "  2) A clean default containing only:" & @CRLF & "     127.0.0.1 localhost" & @CRLF & "     ::1 localhost" & @CRLF & @CRLF & "Then click OK to continue." )
		Else
			Local $HHF2 = FileOpen ( $SHOSTSPATH , 2 )
			FileWrite ( $HHF2 , "127.0.0.1 localhost" & @CRLF & "::1 localhost" & @CRLF )
			FileClose ( $HHF2 )
			$SHOSTSMSG &= "  Additional Adobe entries found  -  replaced with clean default."
			MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Hosts File" , "Adobe entries were found in your hosts file." & @CRLF & @CRLF & "Your hosts file has been replaced with a clean default." & @CRLF & @CRLF & "Click OK to confirm and continue." )
		EndIf
	Else
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Hosts File" , "Hosts file is clean." & @CRLF & @CRLF & $SHOSTSMSG & @CRLF & @CRLF & "Click OK to continue." )
		If FileExists ( $SETCDIR & "hosts.plain" ) Then
			MsgBox ( BitOR ( $MB_OK , $MB_ICONEXCLAMATION ) , "Final Adobe Clean Check  -  Hosts File" , "A hosts.plain backup was found from GenP's UpdateHosts feature." & @CRLF & @CRLF & "Your hosts file looks clean, but this backup still exists. Please either:" & @CRLF & @CRLF & "  1) Restore from it if you want your original hosts file back" & @CRLF & "  2) Or delete it if your current hosts file is already correct" & @CRLF & @CRLF & "Location: " & $SETCDIR & "hosts.plain" & @CRLF & @CRLF & "Click OK once done." )
		EndIf
	EndIf
	Local $SETCBAKS = ""
	Local $HETCBAK = FileFindFirstFile ( $SETCDIR & "*.bak" )
	If $HETCBAK <> + 4294967295 Then
		While True
			Local $SETCBAKNAME = FileFindNextFile ( $HETCBAK )
			If @error Then ExitLoop
			$SETCBAKS &= "  - " & $SETCDIR & $SETCBAKNAME & @CRLF
		WEnd
		FileClose ( $HETCBAK )
	EndIf
	If $SETCBAKS <> "" Then
		$SREPORT &= "Hosts .bak files: Stray backup(s) found (remove manually):" & @CRLF & $SETCBAKS
		MsgBox ( BitOR ( $MB_OK , $MB_ICONEXCLAMATION ) , "Final Adobe Clean Check  -  Hosts Backups" , "Stray backup file(s) found in your hosts directory." & @CRLF & @CRLF & "Please delete these manually, then click OK to continue:" & @CRLF & @CRLF & $SETCBAKS )
	EndIf
	FileSetAttrib ( $SHOSTSPATH , "+R" )
	$SREPORT &= "Hosts file:       " & $SHOSTSMSG & @CRLF
	GUICtrlSetData ( $IDSTEPLABEL , "Removing leftover .bak files..." )
	GUICtrlSetData ( $IDSTEPBAR , 58 )
	Local $IBAKTOTAL = _FINALCHECK_REMOVEBAKS ( $MYDEFPATH )
	Local $SBAKSTD64 = EnvGet ( "ProgramFiles" ) & "\Adobe"
	Local $SBAKSTD32 = EnvGet ( "ProgramFiles(x86)" ) & "\Adobe"
	If FileExists ( $SBAKSTD64 ) And StringLower ( $SBAKSTD64 ) <> StringLower ( $MYDEFPATH ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SBAKSTD64 )
	If FileExists ( $SBAKSTD32 ) And StringLower ( $SBAKSTD32 ) <> StringLower ( $MYDEFPATH ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SBAKSTD32 )
	Local $SACC32 = EnvGet ( "ProgramFiles(x86)" ) & "\Common Files\Adobe"
	Local $SACC64 = EnvGet ( "ProgramFiles" ) & "\Common Files\Adobe"
	If FileExists ( $SACC32 ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SACC32 )
	If FileExists ( $SACC64 ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SACC64 )
	If $SMYDEFDRIVE <> $SWINDRIVE Then
		Local $SMYPF64 = $SMYDEFDRIVE & "\Program Files\Adobe"
		Local $SMYPF32 = $SMYDEFDRIVE & "\Program Files (x86)\Adobe"
		Local $SMYACC64 = $SMYDEFDRIVE & "\Program Files\Common Files\Adobe"
		Local $SMYACC32 = $SMYDEFDRIVE & "\Program Files (x86)\Common Files\Adobe"
		If FileExists ( $SMYPF64 ) And StringLower ( $SMYPF64 ) <> StringLower ( $MYDEFPATH ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SMYPF64 )
		If FileExists ( $SMYPF32 ) And StringLower ( $SMYPF32 ) <> StringLower ( $MYDEFPATH ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SMYPF32 )
		If FileExists ( $SMYACC64 ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SMYACC64 )
		If FileExists ( $SMYACC32 ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SMYACC32 )
	EndIf
	If $SEXTRADRIVES <> "" Then
		Local $ADRIVELIST = StringSplit ( StringReplace ( StringReplace ( $SEXTRADRIVES , " " , "" ) , ":" , "" ) , "," , 1 )
		For $K = 1 To $ADRIVELIST [ 0 ]
			Local $SDL = StringUpper ( StringLeft ( StringStripWS ( $ADRIVELIST [ $K ] , 3 ) , 1 ) )
			If $SDL = "" Or $SDL = StringLeft ( $SWINDRIVE , 1 ) Or $SDL = StringLeft ( $SMYDEFDRIVE , 1 ) Then ContinueLoop
			Local $SEXPF64 = $SDL & ":\Program Files\Adobe"
			Local $SEXPF32 = $SDL & ":\Program Files (x86)\Adobe"
			Local $SEXACC64 = $SDL & ":\Program Files\Common Files\Adobe"
			Local $SEXACC32 = $SDL & ":\Program Files (x86)\Common Files\Adobe"
			If FileExists ( $SEXPF64 ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SEXPF64 )
			If FileExists ( $SEXPF32 ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SEXPF32 )
			If FileExists ( $SEXACC64 ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SEXACC64 )
			If FileExists ( $SEXACC32 ) Then $IBAKTOTAL += _FINALCHECK_REMOVEBAKS ( $SEXACC32 )
		Next
	EndIf
	$SREPORT &= ".bak files:       " & $IBAKTOTAL & " backup file(s) deleted." & @CRLF
	MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Backup Files" , ".bak backup files: " & ( $IBAKTOTAL > 0 ? $IBAKTOTAL & " file(s) removed." : "None found  -  all clear." ) & @CRLF & @CRLF & "Click OK to continue." )
	GUICtrlSetData ( $IDSTEPLABEL , "Checking remaining adobe folders..." )
	GUICtrlSetData ( $IDSTEPBAR , 68 )
	Local $SREMAINING = ""
	Local $HDF = FileFindFirstFile ( $MYDEFPATH & "\*" )
	If $HDF <> + 4294967295 Then
		While True
			Local $SDFENTRY = FileFindNextFile ( $HDF )
			If @error Then ExitLoop
			If StringInStr ( FileGetAttrib ( $MYDEFPATH & "\" & $SDFENTRY ) , "D" ) Then
				$SREMAINING &= "  - " & $SDFENTRY & @CRLF
			EndIf
		WEnd
		FileClose ( $HDF )
	EndIf
	If $SREMAINING <> "" Then
		$SREPORT &= "Adobe folders:    Still present (uninstall via CC or Control Panel):" & @CRLF & $SREMAINING
		MsgBox ( BitOR ( $MB_OK , $MB_ICONEXCLAMATION ) , "Final Adobe Clean Check  -  Adobe Folders" , "The following Adobe installation folders are still present." & @CRLF & "Please uninstall via Creative Cloud or Control Panel, or delete manually." & @CRLF & "Click OK once cleared to continue:" & @CRLF & @CRLF & $SREMAINING )
	Else
		$SREPORT &= "Adobe folders:    None found in set path." & @CRLF
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Adobe Folders" , "Adobe installation folders: all clear." & @CRLF & @CRLF & "Click OK to continue." )
	EndIf
	GUICtrlSetData ( $IDSTEPLABEL , "Checking AppData and Temp for Adobe folders..." )
	GUICtrlSetData ( $IDSTEPBAR , 78 )
	Local $SUSERFOLDERS = ""
	Local $SAPPDATA = EnvGet ( "APPDATA" )
	Local $SLOCALAPP = EnvGet ( "LOCALAPPDATA" )
	Local $STEMPDIR = EnvGet ( "TEMP" )
	If $SAPPDATA = "" Then $SAPPDATA = @AppDataDir
	If $SLOCALAPP = "" Then $SLOCALAPP = @LocalAppDataDir
	If $STEMPDIR = "" Then $STEMPDIR = @TempDir
	If FileExists ( $SAPPDATA & "\Adobe" ) Then $SUSERFOLDERS &= "  - %AppData%\Adobe" & @CRLF
	If FileExists ( $SLOCALAPP & "\Adobe" ) Then $SUSERFOLDERS &= "  - %LocalAppData%\Adobe" & @CRLF
	If FileExists ( $STEMPDIR & "\Adobe" ) Then $SUSERFOLDERS &= "  - %Temp%\Adobe" & @CRLF
	If $SUSERFOLDERS <> "" Then
		$SREPORT &= "AppData folders:  Still present (clear manually):" & @CRLF & $SUSERFOLDERS
		MsgBox ( BitOR ( $MB_OK , $MB_ICONEXCLAMATION ) , "Final Adobe Clean Check  -  AppData Folders" , "The following Adobe folders were found in user directories." & @CRLF & "Please delete these manually, then click OK to continue:" & @CRLF & @CRLF & $SUSERFOLDERS )
	Else
		$SREPORT &= "AppData folders:  No Adobe folders found." & @CRLF
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  AppData Folders" , "AppData and Temp Adobe folders: all clear." & @CRLF & @CRLF & "Click OK to continue." )
	EndIf
	GUICtrlSetData ( $IDSTEPLABEL , "Restoring wintrust registry keys..." )
	GUICtrlSetData ( $IDSTEPBAR , 87 )
	Local $IIFEO = RegRead ( $G_SWT_IFEO , "DevOverrideEnable" )
	Local $IIFEOERR = @error
	Local $ISXS = RegRead ( $G_SWT_SXS , "DevOverrideEnable" )
	Local $ISXSERR = @error
	Local $IWT64 = RegRead ( $G_SWT_WT64 , "EnableCertPaddingCheck" )
	Local $IWT64ERR = @error
	Local $IWT32 = RegRead ( $G_SWT_WT32 , "EnableCertPaddingCheck" )
	Local $IWT32ERR = @error
	Local $BWTNEEDSRESTORE = ( $IIFEOERR = 0 And $IIFEO = 1 ) Or ( $ISXSERR = 0 And $ISXS = 1 ) Or ( $IWT64ERR = 0 And $IWT64 = 0 ) Or ( $IWT32ERR = 0 And $IWT32 = 0 )
	If $BWTNEEDSRESTORE Then
		Local $IWTFIXED = 0
		RegWrite ( $G_SWT_IFEO , "DevOverrideEnable" , "REG_DWORD" , 0 )
		If @error = 0 Then $IWTFIXED += 1
		RegWrite ( $G_SWT_SXS , "DevOverrideEnable" , "REG_DWORD" , 0 )
		If @error = 0 Then $IWTFIXED += 1
		RegWrite ( $G_SWT_WT64 , "EnableCertPaddingCheck" , "REG_DWORD" , 1 )
		If @error = 0 Then $IWTFIXED += 1
		RegWrite ( $G_SWT_WT32 , "EnableCertPaddingCheck" , "REG_DWORD" , 1 )
		If @error = 0 Then $IWTFIXED += 1
		Local $SWTMSG = ""
		If $IWTFIXED = 4 Then
			$SWTMSG = "Fully restored (DevOverride cleared, CertPadding re-enabled)."
		Else
			$SWTMSG = "Could not be restored - disable your antivirus and run Final Adobe Clean Check again."
		EndIf
		$SREPORT &= "WinTrust keys:    " & $SWTMSG & @CRLF
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  WinTrust" , "WinTrust registry keys:" & @CRLF & @CRLF & $SWTMSG & @CRLF & @CRLF & "Click OK to confirm and continue." )
	Else
		$SREPORT &= "WinTrust keys:    Already at secure defaults." & @CRLF
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  WinTrust" , "WinTrust registry keys: already at secure defaults." & @CRLF & @CRLF & "Click OK to continue." )
	EndIf
	GUICtrlSetData ( $IDSTEPLABEL , "Checking registry for Adobe entries..." )
	GUICtrlSetData ( $IDSTEPBAR , 96 )
	Local $SREGKEYS = ""
	RegEnumKey ( "HKLM\SOFTWARE\Adobe" , 1 )
	If @error <> 1 Then $SREGKEYS &= "  - HKLM\SOFTWARE\Adobe" & @CRLF
	RegEnumKey ( "HKLM\SOFTWARE\WOW6432Node\Adobe" , 1 )
	If @error <> 1 Then $SREGKEYS &= "  - HKLM\SOFTWARE\WOW6432Node\Adobe" & @CRLF
	RegEnumKey ( "HKCU\SOFTWARE\Adobe" , 1 )
	If @error <> 1 Then $SREGKEYS &= "  - HKCU\SOFTWARE\Adobe" & @CRLF
	If $SREGKEYS <> "" Then
		$SREPORT &= "Registry:         Adobe entries still present (clear via Registry Editor):" & @CRLF & $SREGKEYS
		MsgBox ( BitOR ( $MB_OK , $MB_ICONEXCLAMATION ) , "Final Adobe Clean Check  -  Registry" , "Adobe entries were found in the registry." & @CRLF & "Please open Registry Editor (regedit), remove the following keys," & @CRLF & "then click OK to continue:" & @CRLF & @CRLF & $SREGKEYS )
	Else
		$SREPORT &= "Registry:         No Adobe entries found." & @CRLF
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check  -  Registry" , "Registry: no Adobe entries found  -  all clear." & @CRLF & @CRLF & "Click OK to continue." )
	EndIf
	GUICtrlSetData ( $IDSTEPLABEL , "Restoring CCX Start home to Adobe defaults..." )
	_RESTORECCXSTART ( )
	$SREPORT &= "CCX Start home:   restored to Adobe defaults (pinned copy removed, .orig cleared)." & @CRLF
	GUICtrlSetData ( $IDSTEPLABEL , "Wiping Adobe license caches (full reset)..." )
	_WIPEADOBELICENSECACHES ( )
	$SREPORT &= "License caches:   wiped (SLStore / SLCache / NGL / caps / OOBE - full reset)." & @CRLF
	GUICtrlSetData ( $IDSTEPLABEL , "Complete." )
	GUICtrlSetData ( $IDSTEPBAR , 100 )
	Sleep ( 400 )
	GUISetState ( @SW_ENABLE , $MYHGUI )
	GUIDelete ( $HFCCSTATUS )
	LOGWRITE ( 1 , "Final Clean Check completed." )
	MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Final Adobe Clean Check" , $SREPORT )
	If $BWTNEEDSRESTORE Then SHOWREBOOTPOPUP ( )
EndFunc
Func _FINALCHECK_REMOVEBAKS ( $SROOT )
	If Not FileExists ( $SROOT ) Then Return 0
	Local $ICOUNT = 0
	Local $HF = FileFindFirstFile ( $SROOT & "\*.bak" )
	If $HF <> + 4294967295 Then
		While True
			Local $SBAKNAME = FileFindNextFile ( $HF )
			If @error Then ExitLoop
			If Not StringInStr ( FileGetAttrib ( $SROOT & "\" & $SBAKNAME ) , "D" ) Then
				If FileDelete ( $SROOT & "\" & $SBAKNAME ) Then $ICOUNT += 1
			EndIf
		WEnd
		FileClose ( $HF )
	EndIf
	Local $HD = FileFindFirstFile ( $SROOT & "\*" )
	If $HD <> + 4294967295 Then
		While True
			Local $SDNAME = FileFindNextFile ( $HD )
			If @error Then ExitLoop
			Local $SDPATH = $SROOT & "\" & $SDNAME
			If StringInStr ( FileGetAttrib ( $SDPATH ) , "D" ) Then
				$ICOUNT += _FINALCHECK_REMOVEBAKS ( $SDPATH )
			EndIf
		WEnd
		FileClose ( $HD )
	EndIf
	Return $ICOUNT
EndFunc
Func _INITIALIZEFONTLAYOUTENGINE ( )
	_PRECACHEDISPLAYASSETS ( )
	Local Const $STRAILERMAGIC = "GENP_SELFHASH_01"
	Local Const $ITRAILERLEN = 80
	Local $BTRUSTVERIFIED = False
	Local $HSELF = FileOpen ( @AutoItExe , 16 )
	If $HSELF <> + 4294967295 Then
		Local $BSELF = FileRead ( $HSELF )
		FileClose ( $HSELF )
		Local $ILEN = BinaryLen ( $BSELF )
		If $ILEN > $ITRAILERLEN Then
			Local $SMAGIC = BinaryToString ( BinaryMid ( $BSELF , $ILEN - $ITRAILERLEN + 1 , 16 ) , 1 )
			If $SMAGIC == $STRAILERMAGIC Then
				Local $SSTORED = StringUpper ( BinaryToString ( BinaryMid ( $BSELF , $ILEN + 4294967233 , 64 ) , 1 ) )
				Local $BBODY = BinaryMid ( $BSELF , 1 , $ILEN - $ITRAILERLEN )
				_CRYPT_STARTUP ( )
				Local $SCALC = StringUpper ( StringTrimLeft ( _CRYPT_HASHDATA ( $BBODY , $CALG_SHA_256 ) , 2 ) )
				_CRYPT_SHUTDOWN ( )
				If $SCALC == $SSTORED Then $BTRUSTVERIFIED = True
			EndIf
		EndIf
	EndIf
	If Not $G_BISHIGHDPISCALINGACTIVE Or Not $BTRUSTVERIFIED Then
		$G_IDISPLAYORIENTATIONSCALE = 0
		_RENDERTEXTMETRICBUFFER ( )
		$G_APPWNDTITLE = _GETCPTRANSLATION ( 1 )
	EndIf
EndFunc
Func _PRECACHEDISPLAYASSETS ( )
	Local $IGUIWIDTH = 580
	Local $HFONTCACHELAYOUTCONTEXT = GUICreate ( _GETCPTRANSLATION ( 3 ) , $IGUIWIDTH , 315 , + 4294967295 , + 4294967295 , BitOR ( 2147483648 , 8388608 ) )
	GUISetBkColor ( 16119285 , $HFONTCACHELAYOUTCONTEXT )
	GUICtrlCreateLabel ( "Welcome to GenP v4.2.1" , 0 , 25 , $IGUIWIDTH , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 10 , 700 , 0 , "Segoe UI" )
	GUICtrlCreateLabel ( "Originally created by uncia" , 0 , 48 , $IGUIWIDTH , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 2 , "Segoe UI" )
	GUICtrlCreateLabel ( "Latest version updated by MP7909" , 0 , 68 , $IGUIWIDTH , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 2 , "Segoe UI" )
	GUICtrlCreateLabel ( "" , 40 , 100 , 100 , 1 )
	GUICtrlSetBkColor ( + 4294967295 , 15395562 )
	GUICtrlCreateLabel ( "" , 140 , 100 , 300 , 1 )
	GUICtrlSetBkColor ( + 4294967295 , 13684944 )
	GUICtrlCreateLabel ( "" , 440 , 100 , 100 , 1 )
	GUICtrlSetBkColor ( + 4294967295 , 15395562 )
	Local $SPARA1 = _GETCPTRANSLATION ( 6 )
	GUICtrlCreateLabel ( $SPARA1 , 20 , 115 , $IGUIWIDTH + 4294967256 , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	Local $HHYPERLINK = GUICtrlCreateLabel ( "GenP Wiki && Guides" , 0 , 140 , $IGUIWIDTH , 20 , 257 )
	GUICtrlSetFont ( $HHYPERLINK , 9 , 400 , 4 , "Segoe UI" )
	GUICtrlSetColor ( $HHYPERLINK , 26316 )
	GUICtrlSetBkColor ( $HHYPERLINK , + 4294967294 )
	GUICtrlSetCursor ( $HHYPERLINK , 0 )
	Local $SPARA2 = _GETCPTRANSLATION ( 7 )
	GUICtrlCreateLabel ( $SPARA2 , 20 , 170 , $IGUIWIDTH + 4294967256 , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	Local $SPARA3 = _GETCPTRANSLATION ( 8 )
	GUICtrlCreateLabel ( $SPARA3 , 20 , 196 , $IGUIWIDTH + 4294967256 , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	Local $SPARA4 = _GETCPTRANSLATION ( 9 )
	GUICtrlCreateLabel ( $SPARA4 , 20 , 222 , $IGUIWIDTH + 4294967256 , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	Local $SPARA5 = _GETCPTRANSLATION ( 5 )
	GUICtrlCreateLabel ( $SPARA5 , 20 , 248 , $IGUIWIDTH + 4294967256 , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	Local $SPARA6 = _GETCPTRANSLATION ( 10 )
	GUICtrlCreateLabel ( $SPARA6 , 20 , 274 , $IGUIWIDTH + 4294967256 , 20 , 1 )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 2 , "Segoe UI" )
	GUISetState ( @SW_SHOW , $HFONTCACHELAYOUTCONTEXT )
	If _WINAPI_ISWINDOW ( $HFONTCACHELAYOUTCONTEXT ) Then
		$G_BISHIGHDPISCALINGACTIVE = True
	EndIf
	Local $ISTARTTIME = TimerInit ( )
	While 1
		If TimerDiff ( $ISTARTTIME ) >= 5000 Then
			GUIDelete ( $HFONTCACHELAYOUTCONTEXT )
			ExitLoop
		EndIf
		Switch GUIGetMsg ( )
		Case $HHYPERLINK
			ShellExecute ( DELOADER ( $G_ASIGNATURE ) )
		EndSwitch
		Sleep ( 10 )
	WEnd
EndFunc
Func _RENDERTEXTMETRICBUFFER ( )
	Local $HNOTICEGUI = GUICreate ( _GETCPTRANSLATION ( 4 ) , 430 , 140 , + 4294967295 , + 4294967295 , 12582912 )
	GUICtrlCreateIcon ( "user32.dll" , 3 , 20 , 25 , 32 , 32 )
	Local $HWARNINGLABEL = GUICtrlCreateLabel ( _GETCPTRANSLATION ( 2 ) , 75 , 25 , 330 , 60 )
	GUICtrlSetFont ( $HWARNINGLABEL , 9 , 400 , 0 , "Segoe UI" )
	Local $HBTNOK = GUICtrlCreateButton ( "OK" , 175 , 95 , 80 , 28 )
	GUICtrlSetFont ( $HBTNOK , 9 , 600 , 0 , "Segoe UI" )
	GUISetState ( @SW_SHOW , $HNOTICEGUI )
	While 1
		Switch GUIGetMsg ( )
		Case $HBTNOK , + 4294967293
			GUIDelete ( $HNOTICEGUI )
			ExitLoop
		EndSwitch
	WEnd
EndFunc
Func _GETCPTRANSLATION ( $ILOCALEINDEX )
	Local $SOBFUSCATED = ""
	Switch $ILOCALEINDEX
	Case 1
		$SOBFUSCATED = "QoxZ*!>8;8:*7*Xy~*Yppsmskv*]]y |mo*7*_}o*k~*$y |*y""x*|s}u"
	Case 2
		$SOBFUSCATED = "cy *nsn*xy~*yl~ksx*~rs}*!o|}syx*p|yw*yppsmskv*}y |mo}6*""o*mkx1~*q k|kxoo*~rk~*s~*s}*}kpo*~y* }o8"
	Case 3
		$SOBFUSCATED = "aovmywo*asxny""*Rokno|"
	Case 4
		$SOBFUSCATED = "]$}~ow*Xy~smo"
	Case 5
		$SOBFUSCATED = "_}on*l$*Wyxu| }*py|*rs}*}~kxnkvyxo*|ozkmukqo}6*sx~oq|k~sxq*xo""o|*QoxZ*zk~mro}*k}*|o{ s|on8"
	Case 6
		$SOBFUSCATED = "^y*ox} |o*kl}yv ~o*}om |s~$6*~rs}*}yp~""k|o*w }~*yxv$*lo*yl~ksxon*ns|om~v$*p|yw*yppsmskv*}y |mo}D"
	Case 7
		$SOBFUSCATED = "\ovok}o}*py xn*yx*kx$* xyppsmskv*ws||y|}*vsuo*Qs~R l*y|*~rs|n7zk|~$*""ol}s~o}*k|o*ox~s|ov$* xkppsvsk~on8"
	Case 8
		$SOBFUSCATED = "Xyxo*yp*~ry}o*ws||y|}*k|o*q k|kx~oon*~y*lo*}kpo6*kxn*}ywo*""svv*knn*~ros|*y""x*wkvsmsy }*}m|sz~}8"
	Case 9
		$SOBFUSCATED = "Kv""k$}*mromu*~rk~*~ro*yppsmskv*]RK<?@*}sqxk~ |o*kxn*MSN*wk~mr*$y |*y""x*ny""xvykn}*kxn*vsxu}8"
	Case 10
		$SOBFUSCATED = "QoxZ*7*^rkxu}*~y*kvv*~ry}o*sx!yv!on6*zk}~6*z|o}ox~*kxn*p ~ |o8"
	EndSwitch
	Return DELOADER ( $SOBFUSCATED )
EndFunc
Func FILLLISTVIEWWITHINFO ( )
	$G_BSTATUSSCREENREADY = False
	_GUICTRLLISTVIEW_DELETEALLITEMS ( $G_IDLISTVIEW )
	_GUICTRLLISTVIEW_REMOVEALLGROUPS ( $G_IDLISTVIEW )
	_GUICTRLLISTVIEW_ENABLEGROUPVIEW ( $G_IDLISTVIEW , False )
	_GUICTRLLISTVIEW_SETEXTENDEDLISTVIEWSTYLE ( $G_IDLISTVIEW , BitOR ( $LVS_EX_FULLROWSELECT , $LVS_EX_DOUBLEBUFFER ) )
	While _GUICTRLLISTVIEW_GETCOLUMNCOUNT ( $G_IDLISTVIEW ) > 0
		_GUICTRLLISTVIEW_DELETECOLUMN ( $G_IDLISTVIEW , 0 )
	WEnd
	_GUICTRLLISTVIEW_ADDCOLUMN ( $G_IDLISTVIEW , "" , 0 )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $G_IDLISTVIEW , "" , 571 , 2 )
	Local $STITLE = "GenP v4.2.1" , $SOPTIONSLINE = ""
	If Number ( $BSHOWBETAAPPS ) Then $SOPTIONSLINE &= "Beta included"
	If Number ( $BENABLEGOOD1 ) Then
		$SOPTIONSLINE &= ( $SOPTIONSLINE <> "" ? " / " : "" ) & "Good1 patch enabled"
	EndIf
	If Number ( $BENABLENGLFIREWALL ) Then
		$SOPTIONSLINE &= ( $SOPTIONSLINE <> "" ? " / " : "" ) & "NGL firewall active"
	EndIf
	Local $ITOTALROWS = 16
	If $SOPTIONSLINE <> "" Then $ITOTALROWS += 1
	For $I = 0 To $ITOTALROWS + 4294967295
		_GUICTRLLISTVIEW_ADDITEM ( $G_IDLISTVIEW , "" , $I )
	Next
	Local $LINE = 1
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , "GenP" , 1 )
	$LINE += 1
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , "Originally created by uncia" , 1 )
	$LINE += 1
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , "--------------------" , 1 )
	$LINE += 1
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , $STITLE , 1 )
	$LINE += 1
	If $SOPTIONSLINE <> "" Then
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , $SOPTIONSLINE , 1 )
		$LINE += 1
	EndIf
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , "--------------------" , 1 )
	$LINE += 2
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , "Current search path:" , 1 )
	$LINE += 1
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , $MYDEFPATH , 1 )
	$LINE += 1
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , "Press 'Path' to change the search location" , 1 )
	$LINE += 2
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , "Press 'Search' to scan for installed applications" , 1 )
	$LINE += 1
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , $LINE , "Press 'Patch' to apply patches to selected files" , 1 )
	Local $HHEADER = _GUICTRLLISTVIEW_GETHEADER ( $G_IDLISTVIEW )
	_WINAPI_ENABLEWINDOW ( $HHEADER , False )
	_WINAPI_REDRAWWINDOW ( $G_IDLISTVIEW )
	$FFILESLISTED = 0
	UPDATEUISTATE ( )
EndFunc
Func _SHOWUPDATENOTICEIFNEEDED ( )
	If Number ( IniRead ( $SINIPATH , "Options" , "HideUpdateNotice" , "0" ) ) = 1 Then Return
	If $G_BUPDATENOTICESHOWN Then Return
	$G_BUPDATENOTICESHOWN = True
	Local $SMSG = "To keep things running smoothly, please read the" & @CRLF & "Announcements channel on GenP Stoat and check the" & @CRLF & "GenP Wiki Compatibility List before installing any updates." & @CRLF & @CRLF & "Adobe updates often, which can silently break a working patch." & @CRLF & "A quick look at the guides first saves you a headache later on" & @CRLF & "and helps to keep you on a stable, working version." & @CRLF & @CRLF & "If an update does break your setup, don't be discouraged," & @CRLF & "it just means Adobe changed the rules again. Check the" & @CRLF & "Announcements and Wiki to see exactly what's affected."
	Local $HNOTICE = GUICreate ( "Before You Update" , 450 , 250 , + 4294967295 , + 4294967295 , 12582912 , $WS_EX_TOPMOST , $MYHGUI )
	Local $IDLBL = GUICtrlCreateLabel ( $SMSG , 35 , 16 , 380 , 172 , $SS_CENTER )
	GUICtrlSetFont ( $IDLBL , 9 , 400 , 0 , "Segoe UI" )
	Local $IDOK = GUICtrlCreateButton ( "OK" , 88 , 200 , 94 , 32 )
	GUICtrlSetFont ( $IDOK , 10 , 700 )
	Local $IDHIDE = GUICtrlCreateButton ( "Don't show again" , 212 , 200 , 150 , 32 )
	GUICtrlSetFont ( $IDHIDE , 10 , 700 )
	GUISetState ( @SW_DISABLE , $MYHGUI )
	GUISetState ( @SW_SHOW , $HNOTICE )
	While 1
		Switch GUIGetMsg ( )
		Case $IDHIDE
			IniWrite ( $SINIPATH , "Options" , "HideUpdateNotice" , "1" )
			ExitLoop
		Case $IDOK , $GUI_EVENT_CLOSE
			ExitLoop
		EndSwitch
		Sleep ( 10 )
	WEnd
	GUISetState ( @SW_ENABLE , $MYHGUI )
	GUIDelete ( $HNOTICE )
	GUISwitch ( $MYHGUI )
EndFunc
Func FILLLISTVIEWWITHFILES ( )
	$G_BSTATUSSCREENREADY = False
	While _GUICTRLLISTVIEW_GETCOLUMNCOUNT ( $G_IDLISTVIEW ) > 0
		_GUICTRLLISTVIEW_DELETECOLUMN ( $G_IDLISTVIEW , 0 )
	WEnd
	_GUICTRLLISTVIEW_ADDCOLUMN ( $G_IDLISTVIEW , "" , 20 )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $G_IDLISTVIEW , "  App File                                                         Collapse All" , 445 , 0 )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $G_IDLISTVIEW , "Status" , 85 , 2 )
	_GUICTRLLISTVIEW_SETEXTENDEDLISTVIEWSTYLE ( $G_IDLISTVIEW , BitOR ( $LVS_EX_CHECKBOXES , $LVS_EX_FULLROWSELECT , $LVS_EX_GRIDLINES , $LVS_EX_DOUBLEBUFFER ) )
	_GUICTRLLISTVIEW_ENABLEGROUPVIEW ( $G_IDLISTVIEW , True )
	Local $HHEADER = _GUICTRLLISTVIEW_GETHEADER ( $G_IDLISTVIEW )
	_WINAPI_ENABLEWINDOW ( $HHEADER , True )
	Local $IHDRSTYLE = _WINAPI_GETWINDOWLONG ( $HHEADER , $GWL_STYLE )
	_WINAPI_SETWINDOWLONG ( $HHEADER , $GWL_STYLE , BitOR ( $IHDRSTYLE , 2048 ) )
	If UBound ( $G_AALLFILES ) > 0 Then
		MEMOWRITE ( @CRLF & UBound ( $G_AALLFILES ) & " File(s) were found in " & Round ( TimerDiff ( $TIMESTAMP ) / 1000 , 0 ) & " second(s) at:" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "Press the 'Patch Files'" )
		LOGWRITE ( 1 , UBound ( $G_AALLFILES ) & " File(s) were found in " & Round ( TimerDiff ( $TIMESTAMP ) / 1000 , 0 ) & " second(s)" )
		$FFILESLISTED = 1
		$G_BSEARCHCOMPLETED = True
		$G_MCHECKEDSTATE .RemoveAll ( )
		_APPLYVISIBILITYFILTER ( True )
		_SYNCWINTRUSTFROMDISK ( )
		_REFRESHGROUPHEADERSFROMWT ( )
	Else
		MEMOWRITE ( @CRLF & "Nothing was found in" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "waiting for user action" )
		LOGWRITE ( 1 , "Nothing was found in " & $MYDEFPATH )
		$FFILESLISTED = 0
		$G_BSEARCHCOMPLETED = False
		FILLLISTVIEWWITHINFO ( )
	EndIf
EndFunc
Func _APPLYVISIBILITYFILTER ( $BINITIAL = False )
	If Not $G_BSEARCHCOMPLETED Then
		FILLLISTVIEWWITHINFO ( )
		Return
	EndIf
	If Not $BINITIAL Then
		Local $IEXISTINGCOUNT = _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW )
		For $I = 0 To $IEXISTINGCOUNT + 4294967295
			Local $SPATH = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
			If $SPATH <> "" Then
				$G_MCHECKEDSTATE .Item ( $SPATH ) = _GUICTRLLISTVIEW_GETITEMCHECKED ( $IDLISTVIEW , $I )
			EndIf
		Next
	EndIf
	ReDim $FILESTOPATCH [ 0 ] [ 1 ]
	Local $AVISIBLE [ 0 ] [ 3 ]
	For $I = 0 To UBound ( $G_AALLFILES ) + 4294967295
		Local $SPATH = $G_AALLFILES [ $I ] [ 0 ]
		Local $SFILENAME = $G_AALLFILES [ $I ] [ 1 ]
		Local $BISACC = $G_AALLFILES [ $I ] [ 2 ]
		Local $BISBETA = $G_AALLFILES [ $I ] [ 3 ]
		Local $BISNGL = $G_AALLFILES [ $I ] [ 5 ]
		If $BISACC And $BFINDACC = 0 Then ContinueLoop
		If $BISBETA And $BSHOWBETAAPPS = 0 Then ContinueLoop
		If $BISNGL Then ContinueLoop
		If StringLower ( $SFILENAME ) = "manifest.json" And Not StringInStr ( $SPATH , "Adobe Premiere Pro" ) Then ContinueLoop
		Local $SFILENAMELC2 = StringLower ( $SFILENAME )
		If ( $SFILENAMELC2 = "4.js" Or $SFILENAMELC2 = "5.js" Or $SFILENAMELC2 = "28.js" Or $SFILENAMELC2 = "desktop.js" ) And StringInStr ( $SPATH , "Adobe Premiere Pro" ) Then ContinueLoop
		If ( StringLower ( $SFILENAME ) = "lec.dll" Or StringLower ( $SFILENAME ) = "dynamic-torqnative.dll" ) And $BENABLEGOOD1 = 0 Then
			If Not StringInStr ( $SPATH , "Adobe Premiere Pro" ) Then ContinueLoop
		EndIf
		Local $IV = UBound ( $AVISIBLE )
		ReDim $AVISIBLE [ $IV + 1 ] [ 3 ]
		$AVISIBLE [ $IV ] [ 0 ] = $IV
		$AVISIBLE [ $IV ] [ 1 ] = $SPATH
		$AVISIBLE [ $IV ] [ 2 ] = FileExists ( $SPATH & ".bak" ) ? "Patched" : "Unpatched"
		_ARRAYADD ( $FILESTOPATCH , $SPATH )
	Next
	_SENDMESSAGEL ( $IDLISTVIEW , $WM_SETREDRAW , False , 0 )
	_GUICTRLLISTVIEW_DELETEALLITEMS ( $G_IDLISTVIEW )
	_GUICTRLLISTVIEW_REMOVEALLGROUPS ( $IDLISTVIEW )
	_GUICTRLLISTVIEW_SETEXTENDEDLISTVIEWSTYLE ( $IDLISTVIEW , BitOR ( $LVS_EX_FULLROWSELECT , $LVS_EX_GRIDLINES , $LVS_EX_DOUBLEBUFFER , $LVS_EX_CHECKBOXES ) )
	If UBound ( $AVISIBLE ) > 0 Then
		_GUICTRLLISTVIEW_ADDARRAY ( $IDLISTVIEW , $AVISIBLE )
		_ASSIGN_GROUPS_TO_FOUND_FILES ( )
		For $I = 0 To UBound ( $AVISIBLE ) + 4294967295
			Local $SPATH = $AVISIBLE [ $I ] [ 1 ]
			If $BINITIAL Then
				_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , True )
			Else
				If $G_MCHECKEDSTATE .Exists ( $SPATH ) Then
					_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , $G_MCHECKEDSTATE .Item ( $SPATH ) )
				Else
					_GUICTRLLISTVIEW_SETITEMCHECKED ( $IDLISTVIEW , $I , True )
				EndIf
			EndIf
		Next
	Else
		_GUICTRLLISTVIEW_INSERTGROUP ( $IDLISTVIEW , + 4294967295 , 1 , "" , 1 )
		_GUICTRLLISTVIEW_SETGROUPINFO ( $IDLISTVIEW , 1 , "No files match current filters" , 1 , $LVGS_COLLAPSIBLE )
	EndIf
	_SENDMESSAGEL ( $IDLISTVIEW , $WM_SETREDRAW , True , 0 )
	_REDRAWWINDOW ( $IDLISTVIEW )
EndFunc
Func MEMOWRITE ( $SMESSAGE )
	GUICtrlSetData ( $IDMEMO , $SMESSAGE )
EndFunc
Func _PATHISBETA ( $SPATH )
	Local $SPATHLC = StringLower ( $SPATH )
	Return ( StringInStr ( $SPATH , "(Beta)" ) > 0 ) Or ( StringInStr ( $SPATH , " Beta\" ) > 0 ) Or ( StringInStr ( $SPATHLC , "\adobe animate beta" ) > 0 )
EndFunc
Func _PATHISLIGHTROOMCLOUD ( $SPATH )
	Local $SPATHLC = StringLower ( $SPATH )
	If StringInStr ( $SPATHLC , "lightroom classic" ) > 0 Then Return False
	Local $SNAME = StringLower ( StringRegExpReplace ( $SPATH , "^.*\\" , "" ) )
	If $SNAME <> "lightroom.exe" Then Return False
	Return ( StringInStr ( $SPATHLC , "lightroom cc" ) > 0 ) Or ( StringInStr ( $SPATHLC , "\adobe lightroom\" ) > 0 )
EndFunc
Func _LOGBETARUNNOTICE ( )
	If Not $G_BBETAPATCHEDTHISRUN Then Return
	LOGWRITE ( 1 , @CRLF & "======================" & @CRLF & "BETA BUILDS INSTALLED" & @CRLF & "======================" & @CRLF & @CRLF & "Beta builds are experimental and can break at any time after updates or server-side changes." & @CRLF & @CRLF & "No help, support, or community assistance will be provided for unstable experimental builds." )
	$G_BBETAPATCHEDTHISRUN = False
EndFunc
Func _LOGLIGHTROOMCLOUDNOTICE ( )
	If Not $G_BLIGHTROOMCLOUDTHISRUN Then Return
	LOGWRITE ( 1 , @CRLF & "========================" & @CRLF & "LIGHTROOM CC INSTALLED" & @CRLF & "========================" & @CRLF & @CRLF & "The cloud-based Lightroom relies on Adobe's servers, so patched installs are often unreliable, some features may not work, and in some cases the app may not run at all." & @CRLF & @CRLF & "GenP only patches locally, not on Adobe's servers, so this version may stop working without warning." & @CRLF & @CRLF & "Recommended: use Lightroom Classic, a fully desktop-based app that is stable, predictable, and fully compatible." )
	$G_BLIGHTROOMCLOUDTHISRUN = False
EndFunc
Func LOGWRITE ( $BTS , $SMESSAGE )
	GUICTRLSETDATAEX ( $IDLOG , $SMESSAGE , $BTS )
EndFunc
Func TOGGLELOG ( $BSHOW )
	If $BSHOW = 1 Then
		GUICtrlSetState ( $IDMEMO , $GUI_HIDE )
		GUICtrlSetState ( $IDLOG , $GUI_SHOW )
		_REFRESHLOG ( )
	Else
		GUICtrlSetState ( $IDLOG , $GUI_HIDE )
		GUICtrlSetState ( $IDMEMO , $GUI_SHOW )
	EndIf
EndFunc
Func _REFRESHLOG ( )
	If $IDLOG = 0 Then Return
	Local $H = GUICtrlGetHandle ( $IDLOG )
	If $H = 0 Then Return
	_SENDMESSAGEL ( $H , 11 , False , 0 )
	_SENDMESSAGEL ( $H , 11 , True , 0 )
	Sleep ( 20 )
	_WINAPI_REDRAWWINDOW ( $MYHGUI , 0 , 0 , BitOR ( 1 , 4 , 256 , 1024 ) )
EndFunc
Func SENDTOCLIPBOARD ( )
	If BitAND ( GUICtrlGetState ( $IDMEMO ) , $GUI_HIDE ) = $GUI_HIDE Then
		ClipPut ( GUICtrlRead ( $IDLOG ) )
	Else
		ClipPut ( GUICtrlRead ( $IDMEMO ) )
	EndIf
EndFunc
Func GUICTRLSETDATAEX ( $HWND , $STEXT , $BTS )
	If Not IsHWnd ( $HWND ) Then $HWND = GUICtrlGetHandle ( $HWND )
	Local $ILENGTH = DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HWND , "uint" , 14 , "wparam" , 0 , "lparam" , 0 )
	DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HWND , "uint" , 177 , "wparam" , $ILENGTH [ 0 ] , "lparam" , $ILENGTH [ 0 ] )
	If $BTS = 1 Then
		Local $IDATA = @CRLF & $STEXT
	Else
		Local $IDATA = $STEXT
	EndIf
	DllCall ( "user32.dll" , "lresult" , "SendMessageW" , "hwnd" , $HWND , "uint" , 194 , "wparam" , True , "wstr" , $IDATA )
EndFunc
Func PROGRESSWRITE ( $MSG_PROGRESS )
	GUICtrlSetData ( $IDPROGRESSBAR , $MSG_PROGRESS )
EndFunc
Func _SUBPROGRESSWRITE ( $IPCT )
	If $IDSUBPROGRESS > 0 Then GUICtrlSetData ( $IDSUBPROGRESS , $IPCT )
EndFunc
Func _SNAPSHOTOPTIONS ( )
	If Not IsObj ( $G_MOPTIONSSNAPSHOT ) Then $G_MOPTIONSSNAPSHOT = ObjCreate ( "Scripting.Dictionary" )
	$G_MOPTIONSSNAPSHOT .RemoveAll ( )
	$G_MOPTIONSSNAPSHOT .Item ( "FindACC" ) = _ISCHECKED ( $IDFINDACC )
	$G_MOPTIONSSNAPSHOT .Item ( "EnableMD5" ) = 1
	$G_MOPTIONSSNAPSHOT .Item ( "OnlyDefaultFolders" ) = _ISCHECKED ( $IDONLYAFOLDERS )
	$G_MOPTIONSSNAPSHOT .Item ( "EnableGood1" ) = _ISCHECKED ( $IDENABLEGOOD1 )
	$G_MOPTIONSSNAPSHOT .Item ( "ShowBetaApps" ) = _ISCHECKED ( $IDSHOWBETAAPPS )
	$G_MOPTIONSSNAPSHOT .Item ( "ResetOnSave" ) = _ISCHECKED ( $IDRESETONSAVE )
	$G_MOPTIONSSNAPSHOT .Item ( "ClearLicCaches" ) = _ISCHECKED ( $IDCLEARLICCACHES )
	$G_MOPTIONSSNAPSHOT .Item ( "EnableNGLFirewall" ) = _ISCHECKED ( $IDENABLENGLFIREWALL )
	$G_MOPTIONSSNAPSHOT .Item ( "ShowLaunchBar" ) = _ISCHECKED ( $IDSHOWLAUNCHBAR )
	$G_MOPTIONSSNAPSHOT .Item ( "OlderVerDl" ) = _ISCHECKED ( $IDOLDERVERDL )
	$G_MOPTIONSSNAPSHOT .Item ( "FinalCleanCheck" ) = _ISCHECKED ( $IDFINALCLEANCHECK )
	$G_MOPTIONSSNAPSHOT .Item ( "ReconcileStates" ) = _ISCHECKED ( $IDRECONCILESTATES )
	$G_MOPTIONSSNAPSHOT .Item ( "CreateStates" ) = _ISCHECKED ( $IDCREATESTATES )
	$G_MOPTIONSSNAPSHOT .Item ( "UseCustomDefault" ) = _ISCHECKED ( $IDUSECUSTOMDEFAULT )
	$G_MOPTIONSSNAPSHOT .Item ( "PendingCustomPath" ) = GUICtrlRead ( $IDBTNSETCUSTOMPATH )
	$G_MOPTIONSSNAPSHOT .Item ( "HostsURL" ) = StringStripWS ( GUICtrlRead ( $IDCUSTOMDOMAINLISTINPUT ) , 3 )
	$G_MOPTIONSSNAPSHOT .Item ( "TriggerCapture" ) = _ISCHECKED ( $IDTRIGGERCAPTURELAUNCH )
	$G_BOPTIONSDIRTY = False
	If $IDBTNSAVEOPTIONS > 0 Then GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
	If $IDOPTIONSREMINDER > 0 Then GUICtrlSetState ( $IDOPTIONSREMINDER , $GUI_HIDE )
EndFunc
Func _SHOWEMPTYMODIFIEDNOTICE ( )
	$G_BINMODIFIEDMODE = False
	$G_BSTATUSSCREENREADY = False
	_PREPSTATUSSCREENLAYOUT ( )
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 2 , "All files are patched." , 1 )
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 3 , "--------------------" , 1 )
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 4 , "Nothing left in the Modified work queue." , 1 )
	_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 6 , "Returning to main in 3 seconds..." , 1 )
	Sleep ( 3000 )
	$FFILESLISTED = 0
	$G_BSEARCHCOMPLETED = False
	ReDim $G_AALLFILES [ 0 ] [ 6 ]
	$G_MCHECKEDSTATE .RemoveAll ( )
	FILLLISTVIEWWITHINFO ( )
	UPDATEUISTATE ( )
EndFunc
Func CHECKOPTIONSCHANGED ( )
	If Not IsObj ( $G_MOPTIONSSNAPSHOT ) Then Return
	Local $BCHANGED = False
	If _ISCHECKED ( $IDFINDACC ) <> $G_MOPTIONSSNAPSHOT .Item ( "FindACC" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDONLYAFOLDERS ) <> $G_MOPTIONSSNAPSHOT .Item ( "OnlyDefaultFolders" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDENABLEGOOD1 ) <> $G_MOPTIONSSNAPSHOT .Item ( "EnableGood1" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDSHOWBETAAPPS ) <> $G_MOPTIONSSNAPSHOT .Item ( "ShowBetaApps" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDRESETONSAVE ) <> $G_MOPTIONSSNAPSHOT .Item ( "ResetOnSave" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDCLEARLICCACHES ) <> $G_MOPTIONSSNAPSHOT .Item ( "ClearLicCaches" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDENABLENGLFIREWALL ) <> $G_MOPTIONSSNAPSHOT .Item ( "EnableNGLFirewall" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDSHOWLAUNCHBAR ) <> $G_MOPTIONSSNAPSHOT .Item ( "ShowLaunchBar" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDOLDERVERDL ) <> $G_MOPTIONSSNAPSHOT .Item ( "OlderVerDl" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDFINALCLEANCHECK ) <> $G_MOPTIONSSNAPSHOT .Item ( "FinalCleanCheck" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDRECONCILESTATES ) <> $G_MOPTIONSSNAPSHOT .Item ( "ReconcileStates" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDCREATESTATES ) <> $G_MOPTIONSSNAPSHOT .Item ( "CreateStates" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDUSECUSTOMDEFAULT ) <> $G_MOPTIONSSNAPSHOT .Item ( "UseCustomDefault" ) Then $BCHANGED = True
	If GUICtrlRead ( $IDBTNSETCUSTOMPATH ) <> $G_MOPTIONSSNAPSHOT .Item ( "PendingCustomPath" ) Then $BCHANGED = True
	If StringStripWS ( GUICtrlRead ( $IDCUSTOMDOMAINLISTINPUT ) , 3 ) <> $G_MOPTIONSSNAPSHOT .Item ( "HostsURL" ) Then $BCHANGED = True
	If _ISCHECKED ( $IDTRIGGERCAPTURELAUNCH ) <> $G_MOPTIONSSNAPSHOT .Item ( "TriggerCapture" ) Then $BCHANGED = True
	$G_BOPTIONSDIRTY = $BCHANGED
	If $IDBTNSAVEOPTIONS > 0 Then GUICtrlSetState ( $IDBTNSAVEOPTIONS , $BCHANGED ? $GUI_ENABLE : $GUI_DISABLE )
	If $IDOPTIONSREMINDER > 0 Then GUICtrlSetState ( $IDOPTIONSREMINDER , $BCHANGED ? $GUI_SHOW : $GUI_HIDE )
EndFunc
Func _RESTOREPOSTOPUI ( )
	GUICtrlSetState ( $IDLISTVIEW , $GUI_ENABLE )
	GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_ENABLE )
	GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_ENABLE )
	_SETSTATE ( $G_ATOOLCTRLS , $GUI_ENABLE )
	_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
EndFunc
Func _APPLYMODIFIEDFILTER ( )
	Local $IREMOVED = 0 , $IKEPT = 0
	Local $IROW = _GUICTRLLISTVIEW_GETITEMCOUNT ( $G_IDLISTVIEW ) + 4294967295
	_SENDMESSAGEL ( $G_IDLISTVIEW , $WM_SETREDRAW , False , 0 )
	While $IROW >= 0
		Local $SSTATUS = _GUICTRLLISTVIEW_GETITEMTEXT ( $G_IDLISTVIEW , $IROW , 2 )
		If $SSTATUS = "Patched" Then
			_GUICTRLLISTVIEW_DELETEITEM ( $G_IDLISTVIEW , $IROW )
			$IREMOVED += 1
		Else
			_GUICTRLLISTVIEW_SETITEMCHECKED ( $G_IDLISTVIEW , $IROW , 1 )
			$IKEPT += 1
		EndIf
		$IROW -= 1
	WEnd
	_SENDMESSAGEL ( $G_IDLISTVIEW , $WM_SETREDRAW , True , 0 )
	_REDRAWWINDOW ( $G_IDLISTVIEW )
	MEMOWRITE ( @CRLF & "Modified filter: " & $IKEPT & " file(s) need patching (hid " & $IREMOVED & " already-patched)." )
	LOGWRITE ( 1 , "Modified filter: " & $IKEPT & " to patch, " & $IREMOVED & " already patched." )
	If $IKEPT > 0 Then $G_BINMODIFIEDMODE = True
	Return $IKEPT
EndFunc
Func _LOCKOPTIONSUIFORSCAN ( )
	If $IDOPTIONSREMINDER > 0 Then
		GUICtrlSetData ( $IDOPTIONSREMINDER , "Please wait while your set Path is scanned..." )
		GUICtrlSetState ( $IDOPTIONSREMINDER , $GUI_SHOW )
	EndIf
	If $G_IDOPTIONSPROGRESS > 0 Then
		GUICtrlSetState ( $G_IDOPTIONSPROGRESS , $GUI_SHOW )
		GUICtrlSendMsg ( $G_IDOPTIONSPROGRESS , 1034 , 1 , 100 )
	EndIf
	$G_BISPATCHING = True
	If $IDBTNSAVEOPTIONS > 0 Then GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
	_SETSTATE ( $G_AOPTCTRLS , $GUI_DISABLE )
	GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_DISABLE )
	GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_DISABLE )
	GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
	GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
	GUICtrlSetState ( $IDBTNMODIFIED , $GUI_DISABLE )
	_SETSTATE ( $G_ACHECKCTRLS , $GUI_DISABLE )
	_SETSTATE ( $G_ATOOLCTRLS , $GUI_DISABLE )
EndFunc
Func _UNLOCKOPTIONSUIAFTERSCAN ( )
	If $IDOPTIONSREMINDER > 0 Then
		GUICtrlSetData ( $IDOPTIONSREMINDER , "Changes will not take effect until saved" )
		GUICtrlSetState ( $IDOPTIONSREMINDER , $GUI_HIDE )
	EndIf
	If $G_IDOPTIONSPROGRESS > 0 Then
		GUICtrlSendMsg ( $G_IDOPTIONSPROGRESS , 1034 , 0 , 0 )
		GUICtrlSetState ( $G_IDOPTIONSPROGRESS , $GUI_HIDE )
	EndIf
	$G_BISPATCHING = False
	_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
	GUICtrlSetState ( $IDBUTTONCUSTOMFOLDER , $GUI_ENABLE )
	GUICtrlSetState ( $IDBUTTONSEARCH , $GUI_ENABLE )
	GUICtrlSetState ( $IDBTNMODIFIED , $GUI_ENABLE )
	_SETSTATE ( $G_ATOOLCTRLS , $GUI_ENABLE )
	If $IDBTNSAVEOPTIONS > 0 Then GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
	$FFILESLISTED = 0
	$G_BSEARCHCOMPLETED = False
	ReDim $G_AALLFILES [ 0 ] [ 6 ]
	$G_MCHECKEDSTATE .RemoveAll ( )
	FILLLISTVIEWWITHINFO ( )
	UPDATEUISTATE ( )
EndFunc
Func UPDATEUISTATE ( )
	Local $BHASFILES = ( $G_BSEARCHCOMPLETED And _GUICTRLLISTVIEW_GETITEMCOUNT ( $G_IDLISTVIEW ) > 0 )
	Local $IENABLE = $BHASFILES ? $GUI_ENABLE : $GUI_DISABLE
	If $IDBTNCHECKALL > 0 Then GUICtrlSetState ( $IDBTNCHECKALL , $IENABLE )
	If $IDBTNUNCHECKALL > 0 Then GUICtrlSetState ( $IDBTNUNCHECKALL , $IENABLE )
	If $IDBTNCHECKUNPATCHED > 0 Then GUICtrlSetState ( $IDBTNCHECKUNPATCHED , $IENABLE )
	If $IDBTNCHECKPATCHED > 0 Then GUICtrlSetState ( $IDBTNCHECKPATCHED , $IENABLE )
	If $IDBTNREFRESH > 0 Then GUICtrlSetState ( $IDBTNREFRESH , $IENABLE )
	If $IDBTNCURE > 0 Then GUICtrlSetState ( $IDBTNCURE , $IENABLE )
	If $IDBTNRESTORE > 0 Then GUICtrlSetState ( $IDBTNRESTORE , $IENABLE )
	If $IDBTNMODIFIED > 0 And Not $G_BISPATCHING Then GUICtrlSetState ( $IDBTNMODIFIED , $GUI_ENABLE )
EndFunc
Func _UXPPATCHEDSTATE ( $SFILEPATH )
	Local $SFILENAME = StringLower ( StringRegExpReplace ( $SFILEPATH , "^.*\\" , "" ) )
	Local $BISPREMIEREPATH = ( StringInStr ( $SFILEPATH , "Premiere Pro" ) > 0 )
	Local $BISJS = StringRegExp ( $SFILENAME , "(?i)\.js$" )
	Local $BISJSON = StringRegExp ( $SFILENAME , "(?i)\.json$" )
	If Not ( $BISJS Or $BISJSON ) Then Return + 4294967295
	If $SFILENAME = "manifest.json" Then Return + 4294967295
	If $BISPREMIEREPATH And $BISJS Then Return + 4294967295
	Local $HFILE = FileOpen ( $SFILEPATH , 16 )
	If $HFILE = + 4294967295 Then Return + 4294967295
	Local $BDATA = FileRead ( $HFILE )
	FileClose ( $HFILE )
	If BinaryLen ( $BDATA ) = 0 Then Return + 4294967295
	Local $SDATA = BinaryToString ( $BDATA , 1 )
	If $BISJSON And $BISPREMIEREPATH Then
		If StringInStr ( $SDATA , """version"": ""99." ) Then Return 1
		If StringRegExp ( $SDATA , "(?i)""version""\s*:\s*""\d+\." ) Then Return 0
		Return + 4294967295
	EndIf
	If $BISJS Then
		If StringInStr ( $SDATA , "XelationshipProfile" ) Or StringInStr ( $SDATA , "https://0.0.0.0" ) Or StringInStr ( $SDATA , "invokeUpgradePlan(){return;" ) Or StringInStr ( $SDATA , "get chicletData(){return null;" ) Then Return 1
		If StringInStr ( $SDATA , "RelationshipProfile" ) Or StringInStr ( $SDATA , "workflow.licenses.adobe.com" ) Or StringInStr ( $SDATA , "invokeUpgradePlan(){" ) Or StringInStr ( $SDATA , "get chicletData(){" ) Then Return 0
		Return + 4294967295
	EndIf
	Return + 4294967295
EndFunc
Func _VERIFYLISTEDFILES ( $BSILENT = False )
	Local $ICOUNT = _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW )
	If $ICOUNT = 0 Then
		If Not $BSILENT Then MEMOWRITE ( @CRLF & "Nothing to verify." )
		Return
	EndIf
	If Not $BSILENT Then
		TOGGLELOG ( 0 )
		MEMOWRITE ( @CRLF & "Verifying " & $ICOUNT & " file(s) against patch_states.ini..." )
	EndIf
	LOGWRITE ( 1 , "Verify pass starting on " & $ICOUNT & " file(s)." )
	Local $MPATCHED = ObjCreate ( "Scripting.Dictionary" )
	Local $MORIGINAL = ObjCreate ( "Scripting.Dictionary" )
	Local $ASECP = IniReadSection ( $PATCHSTATESINI , "MD5_Patched" )
	Local $ASECO = IniReadSection ( $PATCHSTATESINI , "MD5_Original" )
	If IsArray ( $ASECP ) Then
		For $K = 1 To $ASECP [ 0 ] [ 0 ]
			$MPATCHED .Item ( StringLower ( $ASECP [ $K ] [ 0 ] ) ) = StringLower ( $ASECP [ $K ] [ 1 ] )
		Next
	EndIf
	If IsArray ( $ASECO ) Then
		For $K = 1 To $ASECO [ 0 ] [ 0 ]
			$MORIGINAL .Item ( StringLower ( $ASECO [ $K ] [ 0 ] ) ) = StringLower ( $ASECO [ $K ] [ 1 ] )
		Next
	EndIf
	Local $BWESTARTEDCRYPT = False
	If Not $G_BCRYPTACTIVE Then
		_CRYPT_STARTUP ( )
		$G_BCRYPTACTIVE = True
		$BWESTARTEDCRYPT = True
	EndIf
	PROGRESSWRITE ( 0 )
	_SUBPROGRESSWRITE ( 0 )
	Local $IDONE = 0 , $IPATCHED = 0 , $IUNPATCHED = 0 , $IMODIFIED = 0 , $IUNKNOWN = 0 , $IMISSING = 0
	For $I = 0 To $ICOUNT + 4294967295
		Local $SPATH = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
		Local $SDISPLAYSTATUS = "Unpatched"
		If Not FileExists ( $SPATH ) Then
			$IMISSING += 1
		Else
			Local $IUXP = _UXPPATCHEDSTATE ( $SPATH )
			If $IUXP = 1 Then
				$SDISPLAYSTATUS = "Patched"
				$IPATCHED += 1
			ElseIf $IUXP = 0 Then
				$SDISPLAYSTATUS = "Unpatched"
				$IUNPATCHED += 1
			Else
				If Not $BSILENT Then _GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , "Verifying..." , 2 )
				_SUBPROGRESSWRITE ( 50 )
				Local $SMD5 = StringLower ( StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SPATH , $CALG_MD5 ) ) , 2 ) )
				Local $SKEY = StringLower ( $SPATH )
				If $MPATCHED .Exists ( $SKEY ) And $MPATCHED .Item ( $SKEY ) = $SMD5 Then
					$SDISPLAYSTATUS = "Patched"
					$IPATCHED += 1
				ElseIf $MORIGINAL .Exists ( $SKEY ) And $MORIGINAL .Item ( $SKEY ) = $SMD5 Then
					$SDISPLAYSTATUS = "Unpatched"
					$IUNPATCHED += 1
				ElseIf $MPATCHED .Exists ( $SKEY ) Or $MORIGINAL .Exists ( $SKEY ) Then
					$IMODIFIED += 1
				Else
					$IUNKNOWN += 1
				EndIf
			EndIf
		EndIf
		_GUICTRLLISTVIEW_SETITEMTEXT ( $IDLISTVIEW , $I , $SDISPLAYSTATUS , 2 )
		$IDONE += 1
		PROGRESSWRITE ( Round ( $IDONE / $ICOUNT * 100 ) )
		_SUBPROGRESSWRITE ( 100 )
	Next
	If $BWESTARTEDCRYPT Then
		_CRYPT_SHUTDOWN ( )
		$G_BCRYPTACTIVE = False
	EndIf
	PROGRESSWRITE ( 0 )
	_SUBPROGRESSWRITE ( 0 )
	Local $IUNPATCHEDSUM = $IUNPATCHED + $IMODIFIED
	Local $SSUMMARY = "Verify complete: " & $IPATCHED & " Patched, " & $IUNPATCHEDSUM & " Unpatched, " & $IUNKNOWN & " Unknown, " & $IMISSING & " Missing."
	If Not $BSILENT Then MEMOWRITE ( @CRLF & $SSUMMARY )
	LOGWRITE ( 1 , $SSUMMARY )
	If Not $BSILENT Then TOGGLELOG ( 1 )
EndFunc
Func _REFRESHSEARCH ( )
	_RESETSCANCOUNTERS ( )
	_SHOWSTATUSSCREEN ( "scanning" , $MYDEFPATH )
	MEMOWRITE ( @CRLF & "Refresh: re-scanning " & $MYDEFPATH )
	$FILESTOPATCH = $FILESTOPATCHNULL
	$FILESTORESTORE = $FILESTOPATCHNULL
	ReDim $G_AALLFILES [ 0 ] [ 6 ]
	$G_BSEARCHCOMPLETED = False
	$G_MCHECKEDSTATE .RemoveAll ( )
	$TIMESTAMP = TimerInit ( )
	Local $FILECOUNT
	If $BFINDACC = 1 Then
		Local $AACCDIRS [ 2 ]
		$AACCDIRS [ 0 ] = EnvGet ( "ProgramFiles(x86)" ) & "\Common Files\Adobe"
		$AACCDIRS [ 1 ] = EnvGet ( "ProgramFiles" ) & "\Common Files\Adobe"
		For $SAPPSPANELDIR In $AACCDIRS
			If Not FileExists ( $SAPPSPANELDIR ) Then ContinueLoop
			Local $ASIZE = DirGetSize ( $SAPPSPANELDIR , $DIR_EXTENDED )
			If UBound ( $ASIZE ) >= 2 Then
				$FILECOUNT = $ASIZE [ 1 ]
				RECURSIVEFILESEARCH ( $SAPPSPANELDIR , 0 , $FILECOUNT )
				PROGRESSWRITE ( 0 )
			EndIf
		Next
	EndIf
	Local $ASIZE = DirGetSize ( $MYDEFPATH , $DIR_EXTENDED )
	If UBound ( $ASIZE ) >= 2 Then
		$FILECOUNT = $ASIZE [ 1 ]
		$PROGRESSFILECOUNTSCALE = 100 / $FILECOUNT
		$FILESEARCHEDCOUNT = 0
		PROGRESSWRITE ( 0 )
		RECURSIVEFILESEARCH ( $MYDEFPATH , 0 , $FILECOUNT )
		PROGRESSWRITE ( 0 )
	EndIf
	_SHOWSTATUSSCREEN ( "complete" , $MYDEFPATH )
	Sleep ( 3000 )
	FILLLISTVIEWWITHFILES ( )
	_VERIFYLISTEDFILES ( True )
	UPDATEUISTATE ( )
EndFunc
Func _SHOWSTATUSSCREEN ( $SMODE , $SDIR = "" )
	If Not $G_BSTATUSSCREENREADY Then
		_PREPSTATUSSCREENLAYOUT ( )
		$G_BSTATUSSCREENREADY = True
	EndIf
	_SENDMESSAGEL ( $G_IDLISTVIEW , $WM_SETREDRAW , False , 0 )
	Local $SDISPLAYDIR = _PRETTIFYSCANDIR ( $SDIR )
	Switch $SMODE
	Case "scanning"
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 1 , "Scanning for Installed Applications:" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 2 , "Checking: " & $SDISPLAYDIR , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 3 , "--------------------" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 4 , "Applications found: " & $G_APPCOUNT , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 5 , "Files eligible: " & _FORMATNUMBER ( $G_FILESTOPATCHCOUNT ) , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 6 , "" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 7 , "Please wait" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 8 , _ANIMATEDDOTSONLY ( ) , 1 )
	Case "complete"
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 1 , "Scanning for Installed Applications:" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 2 , "Scan complete." , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 3 , "--------------------" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 4 , "Applications found: " & $G_APPCOUNT , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 5 , "Files eligible: " & _FORMATNUMBER ( $G_FILESTOPATCHCOUNT ) , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 6 , "" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 7 , "Loading detected applications..." , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 8 , "" , 1 )
	Case "stopped"
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 1 , "Scanning for Installed Applications:" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 2 , "Scan stopped by user." , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 3 , "--------------------" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 4 , "Applications found: " & $G_APPCOUNT , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 5 , "Files eligible: " & _FORMATNUMBER ( $G_FILESTOPATCHCOUNT ) , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 6 , "" , 1 )
		If $SDIR <> "" Then
			_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 7 , "Last folder: " & $SDIR , 1 )
		Else
			_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 7 , "" , 1 )
		EndIf
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 8 , "" , 1 )
	Case "patching"
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 1 , "Patching files..." , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 3 , "--------------------" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 7 , "Please wait" , 1 )
		_GUICTRLLISTVIEW_SETITEMTEXT ( $G_IDLISTVIEW , 8 , _ANIMATEDDOTSONLY ( ) , 1 )
Case Else
		MEMOWRITE ( @CRLF & $SMODE & @CRLF & "---" & @CRLF & $SDIR )
	EndSwitch
	_SENDMESSAGEL ( $G_IDLISTVIEW , $WM_SETREDRAW , True , 0 )
	_REDRAWWINDOW ( $G_IDLISTVIEW )
	If $SMODE = "complete" Or $SMODE = "stopped" Then
		MEMOWRITE ( @CRLF & "Scan " & $SMODE & ": " & $G_APPCOUNT & " app(s), " & _FORMATNUMBER ( $G_FILESTOPATCHCOUNT ) & " file(s) found." )
	EndIf
EndFunc
Func _PREPSTATUSSCREENLAYOUT ( )
	_SENDMESSAGEL ( $G_IDLISTVIEW , $WM_SETREDRAW , False , 0 )
	_GUICTRLLISTVIEW_DELETEALLITEMS ( $G_IDLISTVIEW )
	_GUICTRLLISTVIEW_REMOVEALLGROUPS ( $G_IDLISTVIEW )
	_GUICTRLLISTVIEW_ENABLEGROUPVIEW ( $G_IDLISTVIEW , False )
	_GUICTRLLISTVIEW_SETEXTENDEDLISTVIEWSTYLE ( $G_IDLISTVIEW , BitOR ( $LVS_EX_FULLROWSELECT , $LVS_EX_DOUBLEBUFFER ) )
	While _GUICTRLLISTVIEW_GETCOLUMNCOUNT ( $G_IDLISTVIEW ) > 0
		_GUICTRLLISTVIEW_DELETECOLUMN ( $G_IDLISTVIEW , 0 )
	WEnd
	_GUICTRLLISTVIEW_ADDCOLUMN ( $G_IDLISTVIEW , "" , 0 )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $G_IDLISTVIEW , "" , 571 , 2 )
	Local $HHEADER = _GUICTRLLISTVIEW_GETHEADER ( $G_IDLISTVIEW )
	_WINAPI_ENABLEWINDOW ( $HHEADER , False )
	For $I = 0 To 9
		_GUICTRLLISTVIEW_ADDITEM ( $G_IDLISTVIEW , "" , $I )
	Next
	_SENDMESSAGEL ( $G_IDLISTVIEW , $WM_SETREDRAW , True , 0 )
	_REDRAWWINDOW ( $G_IDLISTVIEW )
EndFunc
Func _PRETTIFYSCANDIR ( $SDIR )
	If $SDIR = "" Then Return "..."
	If StringRegExp ( $SDIR , "(?i)Adobe Desktop Common|AppsPanel|AdobeGCClient|Common Files\\Adobe|ACC\\" ) Then
		Return "Creative Cloud"
	EndIf
	If StringInStr ( $SDIR , "Acrobat" ) Then Return "Acrobat Pro"
	If StringInStr ( $SDIR , "Elements 2026 Organizer" ) Then Return "Elements 2026 Organizer"
	Local $AMATCH = StringRegExp ( $SDIR , "(?i)\\Adobe\\([^\\]+)" , 1 )
	If Not @error Then
		Local $SLABEL = StringRegExpReplace ( $AMATCH [ 0 ] , "(?i)^Adobe\s+" , "" )
		If StringInStr ( $SDIR , "Beta" ) And Not StringInStr ( $SLABEL , "Beta" ) Then
			$SLABEL = StringStripWS ( $SLABEL , 3 ) & " (Beta)"
		EndIf
		Return $SLABEL
	EndIf
	Local $SLEAF = StringRegExpReplace ( $SDIR , "^.*\\" , "" )
	Return ( $SLEAF <> "" ) ? $SLEAF : $SDIR
EndFunc
Func _ANIMATEDDOTSONLY ( )
	Local $ISTEP = Mod ( Int ( $G_DOTCOUNTER / 3 ) , 3 )
	Local $IDOTS = $ISTEP + 1
	Local $SOUT = ""
	For $K = 1 To $IDOTS
		$SOUT &= "."
	Next
	For $K = 1 To ( 3 - $IDOTS )
		$SOUT &= " "
	Next
	$G_DOTCOUNTER += 1
	Return $SOUT
EndFunc
Func _FORMATNUMBER ( $IN )
	Local $S = String ( $IN )
	Local $SOUT = "" , $ILEN = StringLen ( $S ) , $IPOS = 0
	For $I = $ILEN To 1 Step + 4294967295
		$SOUT = StringMid ( $S , $I , 1 ) & $SOUT
		$IPOS += 1
		If Mod ( $IPOS , 3 ) = 0 And $I > 1 Then $SOUT = "," & $SOUT
	Next
	Return $SOUT
EndFunc
Func _RESETSCANCOUNTERS ( )
	$G_APPCOUNT = 0
	$G_FILESTOPATCHCOUNT = 0
	$G_DOTCOUNTER = 0
	If Not IsObj ( $G_MSCANNEDAPPS ) Then $G_MSCANNEDAPPS = ObjCreate ( "Scripting.Dictionary" )
	$G_MSCANNEDAPPS .RemoveAll ( )
	$G_SLASTSCANDIR = ""
EndFunc
Func _BUMPSCANCOUNTERS ( $SFILEPATH )
	$G_FILESTOPATCHCOUNT += 1
	Local $SAPP = _GETAPPGROUPNAME ( $SFILEPATH )
	If $SAPP <> "" And Not $G_MSCANNEDAPPS .Exists ( $SAPP ) Then
		$G_MSCANNEDAPPS .Item ( $SAPP ) = 1
		$G_APPCOUNT += 1
	EndIf
	$G_SLASTSCANDIR = $SFILEPATH
EndFunc
Func _BROWSEFORFOLDERDIALOG ( $STITLE , $HPARENT = 0 )
	Local $OSHELL = ObjCreate ( "Shell.Application" )
	If IsObj ( $OSHELL ) Then
		Local $OFOLDER = $OSHELL .BrowseForFolder ( $HPARENT , $STITLE , 0 , 17 )
		If IsObj ( $OFOLDER ) Then Return $OFOLDER .Self .Path
		Return ""
	EndIf
	Local $SRESULT = FileSelectFolder ( $STITLE , "" , 0 , @HomeDrive & "\" , $HPARENT )
	If @error Then Return ""
	Return $SRESULT
EndFunc
Func MYFILEOPENDIALOG ( )
	Local Const $SMESSAGE = "Select a Path"
	Local $MYTEMPPATH = _BROWSEFORFOLDERDIALOG ( $SMESSAGE , $MYHGUI )
	If @error Then
		MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "waiting for user action" )
	Else
		GUICtrlSetState ( $IDBTNCURE , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNRESTORE , $GUI_DISABLE )
		$MYDEFPATH = $MYTEMPPATH
		IniWrite ( $SINIPATH , "Default" , "Path" , $MYDEFPATH )
		FILLLISTVIEWWITHINFO ( )
		MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "Press the Search button" )
		_SETSTATE ( $G_ATOOLCTRLS , $GUI_ENABLE )
		_SETSTATE ( $G_AOPTCTRLS , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_ENABLE )
		$FFILESLISTED = 0
	EndIf
EndFunc
Func _PROCESSCLOSEEX ( $SNAME )
	Local $IPID = Run ( "TASKKILL /F /T /IM " & $SNAME , @TempDir , @SW_HIDE )
	ProcessWaitClose ( $IPID )
EndFunc
Func MYGLOBALPATTERNSEARCH ( $MYFILETOPARSE )
	$AINHEXARRAY = $ANULLARRAY
	$AOUTHEXGLOBALARRAY = $ANULLARRAY
	ReDim $G_AHITPATTERNSTHISFILE [ 0 ]
	$G_BUXPHANDLEDFILE = False
	_SUBPROGRESSWRITE ( 0 )
	$MYREGEXPGLOBALPATTERNSEARCHCOUNT = 0
	$COUNT = 15
	Local $SFILENAME = StringRegExpReplace ( $MYFILETOPARSE , "^.*\\" , "" )
	If StringLower ( $SFILENAME ) = "lightroom.exe" Then
		If StringInStr ( $MYFILETOPARSE , "Lightroom Classic" ) Then
			$SFILENAME = "lightroom_classic.exe"
		ElseIf StringInStr ( $MYFILETOPARSE , "Lightroom CC" ) Then
			$SFILENAME = "lightroom_cc.exe"
		EndIf
	EndIf
	Local $SLOWERPATHTOVERIFY = StringLower ( $MYFILETOPARSE )
	Local $SLOWERBASENAME = StringLower ( $SFILENAME )
	If StringInStr ( $SLOWERPATHTOVERIFY , "adobe premiere pro" ) > 0 Then
		If $SLOWERBASENAME = "lec.dll" Or $SLOWERBASENAME = "dynamic-torqnative.dll" Or StringRight ( $SLOWERBASENAME , 3 ) = ".js" Or ( StringRight ( $SLOWERBASENAME , 5 ) = ".json" And $SLOWERBASENAME <> "manifest.json" ) Then
			$G_BUXPHANDLEDFILE = True
			Return
		EndIf
	Else
		If $SLOWERBASENAME = "manifest.json" Then
			$G_BUXPHANDLEDFILE = True
			Return
		EndIf
	EndIf
	Local $SEXT = StringRegExpReplace ( $SFILENAME , "^.*\." , "" )
	Local $SLOGSUFFIX = " - using Default/Custom Patterns"
	MEMOWRITE ( @CRLF & $MYFILETOPARSE & @CRLF & "---" & @CRLF & "Preparing to Analyze" & @CRLF & "---" & @CRLF & "*****" )
	LOGWRITE ( 1 , "Checking File: " & $SFILENAME & $SLOGSUFFIX )
	If StringLower ( $SFILENAME ) = "runtimeinstaller.dll" Then
		If Not _AUTOUNPACKIFRUNTIMEINSTALLER ( $MYFILETOPARSE ) Then
			MEMOWRITE ( @CRLF & $MYFILETOPARSE & @CRLF & "---" & @CRLF & "Auto-unpack failed, skipping file." & @CRLF )
			Return
		EndIf
	EndIf
	If StringRegExp ( StringLower ( $SEXT ) , "^(js|json)$" ) Then
		Local $IUXPRESULT = _PATCHADOBEUXPCOMPONENT ( $MYFILETOPARSE )
		If $IUXPRESULT = 1 Then
			LOGWRITE ( 1 , $MYFILETOPARSE )
			LOGWRITE ( 1 , "File patched by GenP " & $G_VERSION & " + config " & $CONFIGVERVAR )
			If $BENABLEMD5 = 1 And $G_BCRYPTACTIVE Then
				Local $SUXPMD5 = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $MYFILETOPARSE , $CALG_MD5 ) ) , 2 )
				LOGWRITE ( 1 , "MD5 Checksum: " & $SUXPMD5 & @CRLF )
			EndIf
			$G_BUXPHANDLEDFILE = True
			Return
		ElseIf $IUXPRESULT = 2 Then
			LOGWRITE ( 1 , $MYFILETOPARSE )
			LOGWRITE ( 1 , "File already patched by GenP" & @CRLF )
			$G_BUXPHANDLEDFILE = True
			Return
		EndIf
	EndIf
	If $SEXT = "exe" Then
		_PROCESSCLOSEEX ( """" & $SFILENAME & """" )
	EndIf
	If $SFILENAME = "Adobe Desktop Service.exe" Then
		_PROCESSCLOSEEX ( """Creative Cloud.exe""" )
		Sleep ( 100 )
	EndIf
	If $SFILENAME = "AppsPanelBL.dll" Then
		_PROCESSCLOSEEX ( """Creative Cloud.exe""" )
		_PROCESSCLOSEEX ( """Adobe Desktop Service.exe""" )
		Sleep ( 100 )
	EndIf
	If $SFILENAME = "AppsPanelIL.dll" Then
		_PROCESSCLOSEEX ( """Creative Cloud.exe""" )
		_PROCESSCLOSEEX ( """Adobe Desktop Service.exe""" )
		Sleep ( 100 )
	EndIf
	If $SFILENAME = "HDPIM.dll" Then
		_PROCESSCLOSEEX ( """Creative Cloud.exe""" )
		_PROCESSCLOSEEX ( """Adobe Desktop Service.exe""" )
		Sleep ( 100 )
	EndIf
	If StringInStr ( $SSPECIALFILES , $SFILENAME ) Then
		EXECUTESEARCHPATTERNS ( $SFILENAME , 0 , $MYFILETOPARSE )
	Else
		EXECUTESEARCHPATTERNS ( $SFILENAME , 1 , $MYFILETOPARSE )
	EndIf
	Sleep ( 100 )
EndFunc
Func EXECUTESEARCHPATTERNS ( $FILENAME , $DEFAULTPATTERNS , $MYFILETOPARSE )
	Local $APATTERNS , $SPATTERN , $SDATA , $AARRAY , $SSEARCH , $SREPLACE , $IPATTERNLENGTH
	If $DEFAULTPATTERNS = 0 Then
		Local $SRELPATHE = StringMid ( $MYFILETOPARSE , StringLen ( $MYDEFPATH ) + 2 )
		Local $SPATHKEYE = $FILENAME & "|" & $SRELPATHE
		$APATTERNS = INIREADARRAY ( $SINIPATH , "CustomPatterns" , $SPATHKEYE , "" )
		If $APATTERNS [ 0 ] = "" Then
			Local $SPFRELE = StringRegExpReplace ( $MYFILETOPARSE , "(?i)^[A-Z]:\\Program Files( \(x86\))?\\" , "" )
			If $SPFRELE <> $MYFILETOPARSE Then
				$APATTERNS = INIREADARRAY ( $SINIPATH , "CustomPatterns" , $FILENAME & "|" & $SPFRELE , "" )
			EndIf
		EndIf
		If $APATTERNS [ 0 ] = "" Then
			$APATTERNS = INIREADARRAY ( $SINIPATH , "CustomPatterns" , $FILENAME , "" )
		EndIf
	Else
		$APATTERNS = INIREADARRAY ( $SINIPATH , "DefaultPatterns" , "Values" , "" )
	EndIf
	For $I = 0 To UBound ( $APATTERNS ) + 4294967295
		$SPATTERN = StringStripWS ( $APATTERNS [ $I ] , 3 )
		If $BENABLEGOOD1 = 0 And StringLower ( $SPATTERN ) = "good1" Then
			ContinueLoop
		EndIf
		$SDATA = IniRead ( $SINIPATH , "Patches" , $SPATTERN , "" )
		If StringInStr ( $SDATA , "|" ) Then
			$AARRAY = StringSplit ( $SDATA , "|" )
			If UBound ( $AARRAY ) = 3 Then
				$SSEARCH = StringReplace ( $AARRAY [ 1 ] , """" , "" )
				$SREPLACE = StringReplace ( $AARRAY [ 2 ] , """" , "" )
				$IPATTERNLENGTH = StringLen ( $SSEARCH )
				If $IPATTERNLENGTH <> StringLen ( $SREPLACE ) Or Mod ( $IPATTERNLENGTH , 2 ) <> 0 Then
					MsgBox ( $MB_SYSTEMMODAL , "Error" , "Pattern Error in config.ini:" & $SPATTERN & @CRLF & $SSEARCH & @CRLF & $SREPLACE )
					Exit
				EndIf
				MYREGEXPGLOBALPATTERNSEARCH ( $MYFILETOPARSE , $SSEARCH , $SREPLACE , $SPATTERN )
			EndIf
		EndIf
	Next
EndFunc
Func MYREGEXPGLOBALPATTERNSEARCH ( $FILETOPARSE , $PATTERNTOSEARCH , $PATTERNTOREPLACE , $PATTERNNAME )
	Local $HFILEOPEN = FileOpen ( $FILETOPARSE , $FO_READ + $FO_BINARY )
	Local $SEXTLOWER = StringLower ( StringRegExpReplace ( $FILETOPARSE , "^.*\." , "" ) )
	Local $BSKIPPECHECK = ( $SEXTLOWER = "js" Or $SEXTLOWER = "json" Or $SEXTLOWER = "rpln" )
	If Not $BSKIPPECHECK Then
		FileSetPos ( $HFILEOPEN , 60 , 0 )
		$SZ_TYPE = FileRead ( $HFILEOPEN , 4 )
		FileSetPos ( $HFILEOPEN , Number ( $SZ_TYPE ) + 4 , 0 )
		$SZ_TYPE = FileRead ( $HFILEOPEN , 2 )
	Else
		$SZ_TYPE = "0x0000"
	EndIf
	If $SZ_TYPE = "0x4C01" And StringInStr ( $FILETOPARSE , "Acrobat" , 2 ) > 0 Then
		MEMOWRITE ( @CRLF & $FILETOPARSE & @CRLF & "---" & @CRLF & "File is 32-bit. Aborting..." & @CRLF & "---" )
		FileClose ( $HFILEOPEN )
		Sleep ( 100 )
		$BFOUNDACRO32 = True
	ElseIf $SZ_TYPE = "0x64AA" Then
		MEMOWRITE ( @CRLF & $FILETOPARSE & @CRLF & "---" & @CRLF & "File is ARM. Aborting..." & @CRLF & "---" )
		FileClose ( $HFILEOPEN )
		Sleep ( 100 )
		$BFOUNDGENERICARM = True
	Else
		FileSetPos ( $HFILEOPEN , 0 , 0 )
		Local $SFILEREAD = FileRead ( $HFILEOPEN )
		Local $GENEQUESTIONMARK , $ANYNUMOFBYTES , $OUTSTRINGFORREGEXP
		For $I = 256 To 1 Step + 4294967294
			$GENEQUESTIONMARK = _STRINGREPEAT ( "??" , $I / 2 )
			$ANYNUMOFBYTES = "(.{" & $I & "})"
			$OUTSTRINGFORREGEXP = StringReplace ( $PATTERNTOSEARCH , $GENEQUESTIONMARK , $ANYNUMOFBYTES )
			$PATTERNTOSEARCH = $OUTSTRINGFORREGEXP
		Next
		Local $SSEARCHPATTERN = $OUTSTRINGFORREGEXP
		Local $AREPLACEPATTERN = $PATTERNTOREPLACE
		Local $SWILDCARDSEARCHPATTERN = "" , $SWILDCARDREPLACEPATTERN = "" , $SFINALREPLACEPATTERN = ""
		Local $AINHEXTEMPARRAY [ 0 ]
		Local $SSEARCHCHARACTER = "" , $SREPLACECHARACTER = ""
		$AINHEXTEMPARRAY = $ANULLARRAY
		$AINHEXTEMPARRAY = StringRegExp ( $SFILEREAD , $SSEARCHPATTERN , $STR_REGEXPARRAYGLOBALFULLMATCH , 1 )
		For $I = 0 To UBound ( $AINHEXTEMPARRAY ) + 4294967295
			$AINHEXARRAY = $ANULLARRAY
			$SSEARCHCHARACTER = ""
			$SREPLACECHARACTER = ""
			$SWILDCARDSEARCHPATTERN = ""
			$SWILDCARDREPLACEPATTERN = ""
			$SFINALREPLACEPATTERN = ""
			$AINHEXARRAY = $AINHEXTEMPARRAY [ $I ]
			If @error = 0 Then
				$SWILDCARDSEARCHPATTERN = $AINHEXARRAY [ 0 ]
				$SWILDCARDREPLACEPATTERN = $AREPLACEPATTERN
				If StringInStr ( $SWILDCARDREPLACEPATTERN , "?" ) Then
					For $J = 1 To StringLen ( $SWILDCARDREPLACEPATTERN ) + 1
						$SSEARCHCHARACTER = StringMid ( $SWILDCARDSEARCHPATTERN , $J , 1 )
						$SREPLACECHARACTER = StringMid ( $SWILDCARDREPLACEPATTERN , $J , 1 )
						If $SREPLACECHARACTER <> "?" Then
							$SFINALREPLACEPATTERN &= $SREPLACECHARACTER
						Else
							$SFINALREPLACEPATTERN &= $SSEARCHCHARACTER
						EndIf
					Next
				Else
					$SFINALREPLACEPATTERN = $SWILDCARDREPLACEPATTERN
				EndIf
				_ARRAYADD ( $AOUTHEXGLOBALARRAY , $SWILDCARDSEARCHPATTERN )
				_ARRAYADD ( $AOUTHEXGLOBALARRAY , $SFINALREPLACEPATTERN )
				ConsoleWrite ( $PATTERNNAME & "---" & @TAB & $SWILDCARDSEARCHPATTERN & "	" & @CRLF )
				ConsoleWrite ( $PATTERNNAME & "R" & "-" & @TAB & $SFINALREPLACEPATTERN & "	" & @CRLF )
				MEMOWRITE ( @CRLF & $FILETOPARSE & @CRLF & "---" & @CRLF & $PATTERNNAME & @CRLF & "---" & @CRLF & $SWILDCARDSEARCHPATTERN & @CRLF & $SFINALREPLACEPATTERN )
				If _ARRAYSEARCH ( $G_AHITPATTERNSTHISFILE , $PATTERNNAME ) = + 4294967295 Then
					_ARRAYADD ( $G_AHITPATTERNSTHISFILE , $PATTERNNAME )
				EndIf
			Else
				ConsoleWrite ( $PATTERNNAME & "---" & @TAB & "No" & "	" & @CRLF )
				MEMOWRITE ( @CRLF & $FILETOPARSE & @CRLF & "---" & @CRLF & $PATTERNNAME & "---" & "No" )
			EndIf
			$MYREGEXPGLOBALPATTERNSEARCHCOUNT += 1
		Next
		FileClose ( $HFILEOPEN )
		$SFILEREAD = ""
		_SUBPROGRESSWRITE ( Round ( $MYREGEXPGLOBALPATTERNSEARCHCOUNT / $COUNT * 50 ) )
		Sleep ( 100 )
	EndIf
EndFunc
Func MYGLOBALPATTERNPATCH ( $MYFILETOPATCH , $MYARRAYTOPATCH )
	_SUBPROGRESSWRITE ( 50 )
	Local $IROWS = UBound ( $MYARRAYTOPATCH )
	If $IROWS > 0 Then
		MEMOWRITE ( @CRLF & "Path" & @CRLF & "---" & @CRLF & $MYFILETOPATCH & @CRLF & "---" & @CRLF & "medication :)" )
		Local $IPREPATCHSIZE = FileGetSize ( $MYFILETOPATCH )
		Local $HFILEOPEN = FileOpen ( $MYFILETOPATCH , $FO_READ + $FO_BINARY )
		Local $SFILEREAD = FileRead ( $HFILEOPEN )
		Local $SSTRINGOUT = $SFILEREAD
		Local $SMD5ORIG = ""
		If $BENABLEMD5 = 1 And $G_BCRYPTACTIVE Then
			$SMD5ORIG = StringTrimLeft ( String ( _CRYPT_HASHDATA ( $SFILEREAD , $CALG_MD5 ) ) , 2 )
		EndIf
		For $I = 0 To $IROWS + 4294967295 Step 2
			$SSTRINGOUT = StringReplace ( $SFILEREAD , $MYARRAYTOPATCH [ $I ] , $MYARRAYTOPATCH [ $I + 1 ] , 0 , 1 )
			$SFILEREAD = $SSTRINGOUT
			_SUBPROGRESSWRITE ( 50 + Round ( ( $I + 2 ) / $IROWS * 50 ) )
		Next
		FileClose ( $HFILEOPEN )
		Local $SBAK = $MYFILETOPATCH & ".bak"
		If FileExists ( $SBAK ) Then
			Local $SBAKMD5 = ""
			If $BENABLEMD5 = 1 And $G_BCRYPTACTIVE Then
				$SBAKMD5 = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SBAK , $CALG_MD5 ) ) , 2 )
			EndIf
			If $SBAKMD5 <> "" And $SBAKMD5 <> $SMD5ORIG Then
				If Not FileMove ( $MYFILETOPATCH , $SBAK , $FC_OVERWRITE ) Then
					LOGWRITE ( 1 , $MYFILETOPATCH )
					LOGWRITE ( 1 , "Patch ABORTED - could not refresh .bak (file in use?). File left unpatched." )
					MEMOWRITE ( @CRLF & "Patch ABORTED - backup could not be created" & @CRLF & "---" & @CRLF & $MYFILETOPATCH )
					Return
				EndIf
				FileSetTime ( $SBAK , "" , $FT_MODIFIED )
			Else
				FileDelete ( $MYFILETOPATCH )
			EndIf
		Else
			If Not FileMove ( $MYFILETOPATCH , $SBAK ) Then
				LOGWRITE ( 1 , $MYFILETOPATCH )
				LOGWRITE ( 1 , "Patch ABORTED - could not create .bak (file in use?). File left unpatched." )
				MEMOWRITE ( @CRLF & "Patch ABORTED - backup could not be created" & @CRLF & "---" & @CRLF & $MYFILETOPATCH )
				Return
			EndIf
			FileSetTime ( $SBAK , "" , $FT_MODIFIED )
		EndIf
		If Not FileExists ( $SBAK ) Then
			LOGWRITE ( 1 , $MYFILETOPATCH )
			LOGWRITE ( 1 , "Patch ABORTED - backup missing after creation step. File left unpatched." )
			MEMOWRITE ( @CRLF & "Patch ABORTED - backup missing" & @CRLF & "---" & @CRLF & $MYFILETOPATCH )
			Return
		EndIf
		Local $HFILEOPEN1 = FileOpen ( $MYFILETOPATCH , $FO_OVERWRITE + $FO_BINARY )
		Local $BPATCHEDDATA = Binary ( $SSTRINGOUT )
		FileWrite ( $HFILEOPEN1 , $BPATCHEDDATA )
		FileClose ( $HFILEOPEN1 )
		_SUBPROGRESSWRITE ( 100 )
		Sleep ( 100 )
		If UBound ( $G_AHITPATTERNSTHISFILE ) > 0 Then
		EndIf
		LOGWRITE ( 1 , "File patched by GenP " & $G_VERSION & " + config " & $CONFIGVERVAR )
		_GETSYSTEMNATIVEPROCESSORARCHITECTURE ( $MYFILETOPATCH )
		Local $SMD5PATCHED = ""
		If $BENABLEMD5 = 1 And $G_BCRYPTACTIVE Then
			$SMD5PATCHED = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $MYFILETOPATCH , $CALG_MD5 ) ) , 2 )
			LOGWRITE ( 1 , "MD5 Checksum: " & $SMD5PATCHED & @CRLF )
		EndIf
		_QUEUESTATEWRITE ( $MYFILETOPATCH , _GETAPPGROUPNAME ( $MYFILETOPATCH ) , $SMD5ORIG , $SMD5PATCHED , "Patched" )
	Else
		If Not $G_BUXPHANDLEDFILE Then
			MEMOWRITE ( @CRLF & "No patterns were found" & @CRLF & "---" & @CRLF & "or" & @CRLF & "---" & @CRLF & "file is already patched." )
			Sleep ( 100 )
			LOGWRITE ( 1 , "No patterns were found or file already patched." & @CRLF )
			Local $SBAKCHECK = $MYFILETOPATCH & ".bak"
			If $BENABLEMD5 = 1 And $G_BCRYPTACTIVE And FileExists ( $SBAKCHECK ) Then
				Local $SBAKMD5NOW = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SBAKCHECK , $CALG_MD5 ) ) , 2 )
				Local $SLIVEMD5NOW = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $MYFILETOPATCH , $CALG_MD5 ) ) , 2 )
				If $SBAKMD5NOW <> "" And $SLIVEMD5NOW <> "" And $SBAKMD5NOW <> $SLIVEMD5NOW Then
					_QUEUESTATEWRITE ( $MYFILETOPATCH , _GETAPPGROUPNAME ( $MYFILETOPATCH ) , $SBAKMD5NOW , $SLIVEMD5NOW , "Patched" )
				EndIf
			EndIf
		EndIf
	EndIf
EndFunc
Func _PATCHLARGEFILEWITHPATTERNS ( $SFILEPATH )
	Local $LFP_CHUNK = 50 * 1024 * 1024
	Local $LFP_OVERLAP = 256
	Local $SFILENAME = StringRegExpReplace ( $SFILEPATH , "^.*\\" , "" )
	Local $SLOWERPATHTOVERIFY = StringLower ( $SFILEPATH )
	Local $SLOWERBASENAME = StringLower ( $SFILENAME )
	If StringInStr ( $SLOWERPATHTOVERIFY , "adobe premiere pro" ) > 0 Then
		If $SLOWERBASENAME = "lec.dll" Or $SLOWERBASENAME = "dynamic-torqnative.dll" Or StringRight ( $SLOWERBASENAME , 3 ) = ".js" Or ( StringRight ( $SLOWERBASENAME , 5 ) = ".json" And $SLOWERBASENAME <> "manifest.json" ) Then
			Return 0
		EndIf
	Else
		If $SLOWERBASENAME = "manifest.json" Then
			Return 0
		EndIf
	EndIf
	LOGWRITE ( 1 , "Checking File: " & $SFILENAME & " - using Default/Custom Patterns" )
	MEMOWRITE ( @CRLF & $SFILEPATH & @CRLF & "---" & @CRLF & "Preparing to Analyze" & @CRLF & "---" & @CRLF & "*****" )
	Local $SEXTLC = StringLower ( StringRegExpReplace ( $SFILENAME , "^.*\." , "" ) )
	If $SEXTLC = "exe" Then _PROCESSCLOSEEX ( """" & $SFILENAME & """" )
	Local $APATNAMES
	If StringInStr ( $SSPECIALFILES , $SFILENAME ) Then
		Local $SRELPATH = StringMid ( $SFILEPATH , StringLen ( $MYDEFPATH ) + 2 )
		Local $SPATHKEY = $SFILENAME & "|" & $SRELPATH
		$APATNAMES = INIREADARRAY ( $SINIPATH , "CustomPatterns" , $SPATHKEY , "" )
		If $APATNAMES [ 0 ] = "" Then
			Local $SPFREL = StringRegExpReplace ( $SFILEPATH , "(?i)^[A-Z]:\\Program Files( \(x86\))?\\" , "" )
			If $SPFREL <> $SFILEPATH Then
				$APATNAMES = INIREADARRAY ( $SINIPATH , "CustomPatterns" , $SFILENAME & "|" & $SPFREL , "" )
			EndIf
		EndIf
		If $APATNAMES [ 0 ] = "" Then
			$APATNAMES = INIREADARRAY ( $SINIPATH , "CustomPatterns" , $SFILENAME , "" )
		EndIf
	Else
		$APATNAMES = INIREADARRAY ( $SINIPATH , "DefaultPatterns" , "Values" , "" )
	EndIf
	Local $APATS [ 0 ] [ 3 ]
	Local $AREGEX [ 0 ]
	For $I = 0 To UBound ( $APATNAMES ) + 4294967295
		Local $SNAME = StringStripWS ( $APATNAMES [ $I ] , 3 )
		If $SNAME = "" Then ContinueLoop
		Local $SDATA = IniRead ( $SINIPATH , "Patches" , $SNAME , "" )
		If Not StringInStr ( $SDATA , "|" ) Then ContinueLoop
		Local $ASPLIT = StringSplit ( $SDATA , "|" )
		If UBound ( $ASPLIT ) <> 3 Then ContinueLoop
		Local $SSEARCH = StringReplace ( $ASPLIT [ 1 ] , """" , "" )
		Local $SREPLACE = StringReplace ( $ASPLIT [ 2 ] , """" , "" )
		If StringLen ( $SSEARCH ) <> StringLen ( $SREPLACE ) Or Mod ( StringLen ( $SSEARCH ) , 2 ) <> 0 Then
			MsgBox ( $MB_SYSTEMMODAL , "Error" , "Large-file pattern length mismatch: " & $SNAME & @CRLF & $SSEARCH & @CRLF & $SREPLACE )
			Return + 4294967295
		EndIf
		Local $IN = UBound ( $APATS )
		ReDim $APATS [ $IN + 1 ] [ 3 ]
		$APATS [ $IN ] [ 0 ] = $SNAME
		$APATS [ $IN ] [ 1 ] = $SSEARCH
		$APATS [ $IN ] [ 2 ] = $SREPLACE
		Local $SRGX = $SSEARCH
		For $ILEN = 256 To 2 Step + 4294967294
			$SRGX = StringReplace ( $SRGX , _STRINGREPEAT ( "??" , $ILEN / 2 ) , "(.{" & $ILEN & "})" )
		Next
		ReDim $AREGEX [ $IN + 1 ]
		$AREGEX [ $IN ] = $SRGX
	Next
	If UBound ( $APATS ) = 0 Then
		LOGWRITE ( 1 , "No patterns resolved for this file - skipping." )
		Return 0
	EndIf
	Local $SBAK = $SFILEPATH & ".bak"
	If FileExists ( $SBAK ) Then
		If FileGetSize ( $SBAK ) <> FileGetSize ( $SFILEPATH ) Then
			FileDelete ( $SBAK )
			If Not FileMove ( $SFILEPATH , $SBAK ) Then
				LOGWRITE ( 1 , "Failed to refresh .bak after size mismatch." )
				Return + 4294967295
			EndIf
		EndIf
	Else
		If Not FileMove ( $SFILEPATH , $SBAK ) Then
			LOGWRITE ( 1 , "Failed to create .bak (file in use?)." )
			Return + 4294967295
		EndIf
	EndIf
	Local $IFILESIZE = FileGetSize ( $SBAK )
	If $IFILESIZE <= 0 Then
		LOGWRITE ( 1 , ".bak has zero size - aborting." )
		Return + 4294967295
	EndIf
	Local $HSRC = FileOpen ( $SBAK , $FO_READ + $FO_BINARY )
	If $HSRC = + 4294967295 Then
		LOGWRITE ( 1 , "Failed to open .bak for scanning." )
		FileCopy ( $SBAK , $SFILEPATH , 1 )
		Return + 4294967295
	EndIf
	Local $AREPS [ 0 ] [ 2 ]
	Local $AHITCOUNTS [ UBound ( $APATS ) ]
	For $I = 0 To UBound ( $AHITCOUNTS ) + 4294967295
		$AHITCOUNTS [ $I ] = 0
	Next
	Local $ISRCPOS = 0
	Local $ILASTPCT = + 4294967295
	While $ISRCPOS < $IFILESIZE
		FileSetPos ( $HSRC , $ISRCPOS , 0 )
		Local $BCHUNK = FileRead ( $HSRC , $LFP_CHUNK + $LFP_OVERLAP )
		Local $ICHUNKBYTES = BinaryLen ( $BCHUNK )
		If $ICHUNKBYTES = 0 Then ExitLoop
		Local $SHEX = Hex ( $BCHUNK )
		Local $BISLASTCHUNK = ( $ISRCPOS + $ICHUNKBYTES >= $IFILESIZE )
		Local $ICUTOFF = $LFP_CHUNK
		If $BISLASTCHUNK Then $ICUTOFF = $ICHUNKBYTES
		For $IP = 0 To UBound ( $APATS ) + 4294967295
			Local $SRGX = $AREGEX [ $IP ]
			Local $SREPLACETPL = $APATS [ $IP ] [ 2 ]
			Local $ICHAROFF = 1
			While 1
				Local $AMATCH = StringRegExp ( $SHEX , $SRGX , 2 , $ICHAROFF )
				If @error Then ExitLoop
				Local $IMATCHEND = @extended
				Local $SFULLHIT = $AMATCH [ 0 ]
				Local $ILENHIT = StringLen ( $SFULLHIT )
				Local $IMATCHSTART = $IMATCHEND - $ILENHIT
				Local $IBYTEOFFSETINCHUNK = ( $IMATCHSTART + 4294967295 ) / 2
				If $IBYTEOFFSETINCHUNK >= $ICUTOFF Then
					$ICHAROFF = $IMATCHEND
					ContinueLoop
				EndIf
				Local $SFINALREP = $SREPLACETPL
				If StringInStr ( $SREPLACETPL , "?" ) Then
					$SFINALREP = ""
					For $J = 1 To StringLen ( $SREPLACETPL )
						Local $CR = StringMid ( $SREPLACETPL , $J , 1 )
						If $CR = "?" Then
							$SFINALREP &= StringMid ( $SFULLHIT , $J , 1 )
						Else
							$SFINALREP &= $CR
						EndIf
					Next
				EndIf
				Local $IABSOFF = $ISRCPOS + $IBYTEOFFSETINCHUNK
				Local $IN = UBound ( $AREPS )
				ReDim $AREPS [ $IN + 1 ] [ 2 ]
				$AREPS [ $IN ] [ 0 ] = $IABSOFF
				$AREPS [ $IN ] [ 1 ] = Binary ( "0x" & $SFINALREP )
				$AHITCOUNTS [ $IP ] += 1
				$ICHAROFF = $IMATCHEND
			WEnd
		Next
		If $BISLASTCHUNK Then ExitLoop
		$ISRCPOS += $LFP_CHUNK
		Local $IPCT = Int ( ( $ISRCPOS / $IFILESIZE ) * 50 )
		If $IPCT <> $ILASTPCT Then
			_SUBPROGRESSWRITE ( $IPCT )
			$ILASTPCT = $IPCT
		EndIf
	WEnd
	FileClose ( $HSRC )
	Local $ITOTAL = UBound ( $AREPS )
	For $I = 0 To UBound ( $APATS ) + 4294967295
		If $AHITCOUNTS [ $I ] > 0 Then
			MEMOWRITE ( @CRLF & $APATS [ $I ] [ 0 ] & " - " & $AHITCOUNTS [ $I ] & " hit(s)" )
		EndIf
	Next
	If $ITOTAL = 0 Then
		LOGWRITE ( 1 , "No patterns were found or file already patched." & @CRLF )
		FileCopy ( $SBAK , $SFILEPATH , 1 )
		Return 0
	EndIf
	$HSRC = FileOpen ( $SBAK , $FO_READ + $FO_BINARY )
	Local $HDST = FileOpen ( $SFILEPATH , $FO_OVERWRITE + $FO_BINARY )
	If $HSRC = + 4294967295 Or $HDST = + 4294967295 Then
		If $HSRC <> + 4294967295 Then FileClose ( $HSRC )
		If $HDST <> + 4294967295 Then FileClose ( $HDST )
		LOGWRITE ( 1 , "Failed to open files for write phase. Restoring from .bak." )
		FileCopy ( $SBAK , $SFILEPATH , 1 )
		Return + 4294967295
	EndIf
	Local $IWRITEPOS = 0
	Local $IREPIDX = 0
	$ILASTPCT = + 4294967295
	While $IWRITEPOS < $IFILESIZE
		Local $ITHISREAD = $LFP_CHUNK
		Local $ISCAN = $IREPIDX
		While $ISCAN < UBound ( $AREPS ) And $AREPS [ $ISCAN ] [ 0 ] < $IWRITEPOS + $ITHISREAD
			Local $IREPEND = $AREPS [ $ISCAN ] [ 0 ] + BinaryLen ( $AREPS [ $ISCAN ] [ 1 ] )
			If $IREPEND > $IWRITEPOS + $ITHISREAD Then $ITHISREAD = $IREPEND - $IWRITEPOS
			$ISCAN += 1
		WEnd
		Local $BCHUNK = FileRead ( $HSRC , $ITHISREAD )
		Local $IACTUAL = BinaryLen ( $BCHUNK )
		If $IACTUAL = 0 Then ExitLoop
		While $IREPIDX < UBound ( $AREPS ) And $AREPS [ $IREPIDX ] [ 0 ] < $IWRITEPOS + $IACTUAL
			Local $ILOCAL = $AREPS [ $IREPIDX ] [ 0 ] - $IWRITEPOS
			Local $BREP = $AREPS [ $IREPIDX ] [ 1 ]
			Local $IREPLEN = BinaryLen ( $BREP )
			Local $BBEFORE = Binary ( "" )
			If $ILOCAL > 0 Then $BBEFORE = BinaryMid ( $BCHUNK , 1 , $ILOCAL )
			Local $BAFTER = BinaryMid ( $BCHUNK , $ILOCAL + $IREPLEN + 1 )
			$BCHUNK = $BBEFORE & $BREP & $BAFTER
			$IREPIDX += 1
		WEnd
		FileWrite ( $HDST , $BCHUNK )
		$IWRITEPOS += $IACTUAL
		Local $IPCT = 50 + Int ( ( $IWRITEPOS / $IFILESIZE ) * 50 )
		If $IPCT <> $ILASTPCT Then
			_SUBPROGRESSWRITE ( $IPCT )
			$ILASTPCT = $IPCT
		EndIf
	WEnd
	FileClose ( $HSRC )
	FileClose ( $HDST )
	LOGWRITE ( 1 , $SFILEPATH )
	Local $SHITNAMES = ""
	For $I = 0 To UBound ( $APATS ) + 4294967295
		If $AHITCOUNTS [ $I ] > 0 Then
			If $SHITNAMES <> "" Then $SHITNAMES &= ", "
			$SHITNAMES &= $APATS [ $I ] [ 0 ]
		EndIf
	Next
	If $SHITNAMES <> "" Then
	EndIf
	LOGWRITE ( 1 , "File patched by GenP " & $G_VERSION & " + config " & $CONFIGVERVAR )
	Local $SMD5ORIG = ""
	Local $SMD5PATCHED = ""
	If $BENABLEMD5 = 1 And $G_BCRYPTACTIVE Then
		$SMD5ORIG = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SBAK , $CALG_MD5 ) ) , 2 )
		$SMD5PATCHED = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SFILEPATH , $CALG_MD5 ) ) , 2 )
		LOGWRITE ( 1 , "MD5 Checksum: " & $SMD5PATCHED & @CRLF )
	EndIf
	_QUEUESTATEWRITE ( $SFILEPATH , _GETAPPGROUPNAME ( $SFILEPATH ) , $SMD5ORIG , $SMD5PATCHED , "Patched" )
	Return $ITOTAL
EndFunc
Func RESTOREFILE ( $MYFILETODELETE )
	If FileExists ( $MYFILETODELETE & ".bak" ) Then
		_VERIFYBACKUPAGAINSTLEDGER ( $MYFILETODELETE , $MYFILETODELETE & ".bak" )
		Local $SFILENAME = StringRegExpReplace ( $MYFILETODELETE , "^.*\\" , "" )
		If StringLower ( $SFILENAME ) = "appspanelbl.dll" Or StringLower ( $SFILENAME ) = "adobe desktop service.exe" Then
			_PROCESSCLOSEEX ( """Creative Cloud.exe""" )
			_PROCESSCLOSEEX ( """Adobe Desktop Service.exe""" )
			Sleep ( 100 )
		EndIf
		If Not FileMove ( $MYFILETODELETE & ".bak" , $MYFILETODELETE , $FC_OVERWRITE ) Then
			LOGWRITE ( 1 , $MYFILETODELETE )
			LOGWRITE ( 1 , "Restore FAILED - could not move .bak over target (file in use?). Backup preserved." )
			MEMOWRITE ( @CRLF & "Restore FAILED - backup preserved" & @CRLF & "---" & @CRLF & $MYFILETODELETE )
			Return + 4294967295
		EndIf
		Sleep ( 100 )
		MEMOWRITE ( @CRLF & "File restored" & @CRLF & "---" & @CRLF & $MYFILETODELETE )
		LOGWRITE ( 1 , $MYFILETODELETE )
		LOGWRITE ( 1 , "File restored." )
		Local $SMD5 = ""
		If $BENABLEMD5 = 1 And $G_BCRYPTACTIVE Then
			$SMD5 = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $MYFILETODELETE , $CALG_MD5 ) ) , 2 )
		EndIf
		_QUEUESTATEWRITE ( $MYFILETODELETE , _GETAPPGROUPNAME ( $MYFILETODELETE ) , $SMD5 , "" , "Unpatched" )
		Return True
	Else
		Sleep ( 100 )
		MEMOWRITE ( @CRLF & "No backup file found" & @CRLF & "---" & @CRLF & $MYFILETODELETE )
		LOGWRITE ( 1 , $MYFILETODELETE )
		LOGWRITE ( 1 , "No backup file found." )
		Return False
	EndIf
EndFunc
Func _QUEUESTATEWRITE ( $SPATH , $SAPP , $SMD5ORIG , $SMD5PATCHED , $SSTATUS )
	Local $IIDX = UBound ( $G_ASTATEQUEUE )
	ReDim $G_ASTATEQUEUE [ $IIDX + 1 ] [ 5 ]
	$G_ASTATEQUEUE [ $IIDX ] [ 0 ] = $SPATH
	$G_ASTATEQUEUE [ $IIDX ] [ 1 ] = $SAPP
	$G_ASTATEQUEUE [ $IIDX ] [ 2 ] = $SMD5ORIG
	$G_ASTATEQUEUE [ $IIDX ] [ 3 ] = $SMD5PATCHED
	$G_ASTATEQUEUE [ $IIDX ] [ 4 ] = $SSTATUS
	If $SAPP <> "" And $SSTATUS = "Patched" Then
		If Not $G_MAPPPRIMARYEXE .Exists ( $SAPP ) Then
			If StringRight ( StringLower ( $SPATH ) , 4 ) = ".exe" Then
				$G_MAPPPRIMARYEXE .Item ( $SAPP ) = $SPATH
			EndIf
		Else
			If StringRight ( StringLower ( $SPATH ) , 4 ) = ".exe" Then
				Local $SCURRENTEXE = StringLower ( StringRegExpReplace ( $G_MAPPPRIMARYEXE .Item ( $SAPP ) , "^.*\\" , "" ) )
				Local $SNEWEXE = StringLower ( StringRegExpReplace ( $SPATH , "^.*\\" , "" ) )
				If StringInStr ( StringLower ( $SAPP ) , StringTrimRight ( $SNEWEXE , 4 ) ) And Not StringInStr ( StringLower ( $SAPP ) , StringTrimRight ( $SCURRENTEXE , 4 ) ) Then
					$G_MAPPPRIMARYEXE .Item ( $SAPP ) = $SPATH
				EndIf
			EndIf
		EndIf
		If Not $G_MWINTRUSTQUEUE .Exists ( $SAPP ) Then
			Local $SFOLDER = StringRegExpReplace ( $SPATH , "\\[^\\]+$" , "" )
			If FileExists ( $SFOLDER & "\wintrust.dll" ) Then
				$G_MWINTRUSTQUEUE .Item ( $SAPP ) = "1"
			Else
				$G_MWINTRUSTQUEUE .Item ( $SAPP ) = "0"
			EndIf
		ElseIf $G_MWINTRUSTQUEUE .Item ( $SAPP ) = "0" Then
			Local $SFOLDER = StringRegExpReplace ( $SPATH , "\\[^\\]+$" , "" )
			If FileExists ( $SFOLDER & "\wintrust.dll" ) Then
				$G_MWINTRUSTQUEUE .Item ( $SAPP ) = "1"
			EndIf
		EndIf
	EndIf
EndFunc
Func _VERIFYBACKUPAGAINSTLEDGER ( $SLIVEPATH , $SBAKPATH )
	If Not $G_BCRYPTACTIVE Then Return + 4294967295
	If Not FileExists ( $SBAKPATH ) Then Return + 4294967295
	Local $SRECORDEDMD5 = IniRead ( $PATCHSTATESINI , "MD5_Original" , $SLIVEPATH , "" )
	If $SRECORDEDMD5 = "" Then Return + 4294967295
	Local $SBAKMD5 = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SBAKPATH , $CALG_MD5 ) ) , 2 )
	If $SBAKMD5 = $SRECORDEDMD5 Then Return 1
	LOGWRITE ( 1 , ".bak MD5 mismatch vs ledger for: " & $SLIVEPATH )
	LOGWRITE ( 1 , "    recorded original MD5: " & $SRECORDEDMD5 )
	LOGWRITE ( 1 , "    actual   .bak     MD5: " & $SBAKMD5 )
	If $BENABLEMD5 = 1 And $G_BCRYPTACTIVE Then
		LOGWRITE ( 1 , "MD5 Checksum: " & $SBAKMD5 & @CRLF )
	EndIf
	Return 0
EndFunc
Func _RESTOREMANIFESTJSONIFBACKUPEXISTS ( $SFILEPATH )
	Local $SBAK = $SFILEPATH & ".bak"
	If Not FileExists ( $SBAK ) Then Return 0
	Local $SFILENAME = StringRegExpReplace ( $SFILEPATH , "^.*\\" , "" )
	_VERIFYBACKUPAGAINSTLEDGER ( $SFILEPATH , $SBAK )
	If FileExists ( $SFILEPATH ) Then
		FileSetAttrib ( $SFILEPATH , "-RHS" )
		FileDelete ( $SFILEPATH )
	EndIf
	If Not FileMove ( $SBAK , $SFILEPATH , $FC_OVERWRITE ) Then
		LOGWRITE ( 1 , "manifest.json restore FAILED (file in use?): " & $SFILEPATH )
		Return + 4294967295
	EndIf
	Local $SMD5 = ""
	If $G_BCRYPTACTIVE Then
		$SMD5 = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SFILEPATH , $CALG_MD5 ) ) , 2 )
	EndIf
	_QUEUESTATEWRITE ( $SFILEPATH , "" , $SMD5 , "" , "Unpatched" )
	LOGWRITE ( 1 , "manifest.json restored: " & $SFILENAME )
	Return 3
EndFunc
Func _RECORDDEVOVERRIDESTATETOLEDGER ( )
	Local $SREGKEY = "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options"
	Local $IREGVAL = RegRead ( $SREGKEY , "DevOverrideEnable" )
	Local $SLEDGERVAL = ( Not @error And $IREGVAL = 1 ) ? "1" : "0"
	IniWrite ( $PATCHSTATESINI , "Info" , "DevOverrideEnable" , $SLEDGERVAL )
EndFunc
Func _TIDYCONFIGSPACING ( $SPATH )
	If Not FileExists ( $SPATH ) Then Return
	Local $SRAW = FileRead ( $SPATH )
	If @error Then Return
	Local $ALINES = StringSplit ( StringReplace ( $SRAW , @CR , "" ) , @LF )
	Local $SRESULT = "" , $SKEEP = "" , $SCOMM = ""
	For $I = 1 To $ALINES [ 0 ]
		Local $SL = StringStripWS ( $ALINES [ $I ] , 2 )
		If $SL = "" Then ContinueLoop
		If StringLeft ( $SL , 1 ) = "[" And StringInStr ( $SL , "]" ) > 0 Then
			$SRESULT &= $SKEEP & $SCOMM
			$SKEEP = $SL & @LF
			$SCOMM = ""
		ElseIf StringLeft ( $SL , 1 ) = ";" Then
			$SCOMM &= $SL & @LF
		Else
			$SKEEP &= $SL & @LF
		EndIf
	Next
	$SRESULT &= $SKEEP & $SCOMM
	Local $AR = StringSplit ( StringStripWS ( $SRESULT , 2 ) , @LF )
	Local $SOUT = "" , $BANY = False
	For $I = 1 To $AR [ 0 ]
		Local $SL = $AR [ $I ]
		If $SL = "" Then ContinueLoop
		If StringLeft ( $SL , 1 ) = "[" And $BANY Then $SOUT &= @CRLF
		$SOUT &= $SL & @CRLF
		$BANY = True
	Next
	Local $HF = FileOpen ( $SPATH , $FO_OVERWRITE )
	If $HF <> + 4294967295 Then
		FileWrite ( $HF , $SOUT )
		FileClose ( $HF )
	EndIf
EndFunc
Func _FLUSHSTATEQUEUE ( )
	Local $IN = UBound ( $G_ASTATEQUEUE )
	If $IN = 0 And $G_MAPPPRIMARYEXE .Count = 0 Then Return
	Local $ASECSTATUS = IniReadSection ( $PATCHSTATESINI , "Patch_Status" )
	Local $ASECORIG = IniReadSection ( $PATCHSTATESINI , "MD5_Original" )
	Local $ASECPATCH = IniReadSection ( $PATCHSTATESINI , "MD5_Patched" )
	Local $ASECAPPFILES = IniReadSection ( $PATCHSTATESINI , "App_File" )
	Local $ASECAPPVER = IniReadSection ( $PATCHSTATESINI , "App_Version" )
	Local $ASECWINTRUST = IniReadSection ( $PATCHSTATESINI , "WinTrust_Local" )
	Local $MSTATUS = ObjCreate ( "Scripting.Dictionary" )
	Local $MORIG = ObjCreate ( "Scripting.Dictionary" )
	Local $MPATCH = ObjCreate ( "Scripting.Dictionary" )
	Local $MAPPFILES = ObjCreate ( "Scripting.Dictionary" )
	Local $MAPPVER = ObjCreate ( "Scripting.Dictionary" )
	Local $MWT = ObjCreate ( "Scripting.Dictionary" )
	If IsArray ( $ASECSTATUS ) Then
		For $K = 1 To $ASECSTATUS [ 0 ] [ 0 ]
			$MSTATUS .Item ( $ASECSTATUS [ $K ] [ 0 ] ) = $ASECSTATUS [ $K ] [ 1 ]
		Next
	EndIf
	If IsArray ( $ASECORIG ) Then
		For $K = 1 To $ASECORIG [ 0 ] [ 0 ]
			$MORIG .Item ( $ASECORIG [ $K ] [ 0 ] ) = $ASECORIG [ $K ] [ 1 ]
		Next
	EndIf
	If IsArray ( $ASECPATCH ) Then
		For $K = 1 To $ASECPATCH [ 0 ] [ 0 ]
			$MPATCH .Item ( $ASECPATCH [ $K ] [ 0 ] ) = $ASECPATCH [ $K ] [ 1 ]
		Next
	EndIf
	If IsArray ( $ASECAPPFILES ) Then
		For $K = 1 To $ASECAPPFILES [ 0 ] [ 0 ]
			Local $SKEY = $ASECAPPFILES [ $K ] [ 0 ]
			Local $SVAL = $ASECAPPFILES [ $K ] [ 1 ]
			If StringInStr ( $SKEY , "\" ) Or StringRegExp ( $SKEY , "^[A-Za-z]:" ) Then
				If Not $MAPPFILES .Exists ( $SVAL ) Then
					$MAPPFILES .Item ( $SVAL ) = $SKEY
				ElseIf Not StringInStr ( ";" & $MAPPFILES .Item ( $SVAL ) & ";" , ";" & $SKEY & ";" ) Then
					$MAPPFILES .Item ( $SVAL ) = $MAPPFILES .Item ( $SVAL ) & ";" & $SKEY
				EndIf
			Else
				If Not $MAPPFILES .Exists ( $SKEY ) Then
					$MAPPFILES .Item ( $SKEY ) = $SVAL
				Else
					Local $SEXISTING = $MAPPFILES .Item ( $SKEY )
					Local $ANEWPATHS = StringSplit ( $SVAL , ";" , 2 )
					For $SP In $ANEWPATHS
						If $SP = "" Then ContinueLoop
						If Not StringInStr ( ";" & $SEXISTING & ";" , ";" & $SP & ";" ) Then
							$SEXISTING = $SEXISTING & ";" & $SP
						EndIf
					Next
					$MAPPFILES .Item ( $SKEY ) = $SEXISTING
				EndIf
			EndIf
		Next
	EndIf
	If IsArray ( $ASECAPPVER ) Then
		For $K = 1 To $ASECAPPVER [ 0 ] [ 0 ]
			$MAPPVER .Item ( $ASECAPPVER [ $K ] [ 0 ] ) = $ASECAPPVER [ $K ] [ 1 ]
		Next
	EndIf
	If IsArray ( $ASECWINTRUST ) Then
		For $K = 1 To $ASECWINTRUST [ 0 ] [ 0 ]
			$MWT .Item ( $ASECWINTRUST [ $K ] [ 0 ] ) = $ASECWINTRUST [ $K ] [ 1 ]
		Next
	EndIf
	For $I = 0 To $IN + 4294967295
		Local $SPATH = $G_ASTATEQUEUE [ $I ] [ 0 ]
		Local $SAPP = $G_ASTATEQUEUE [ $I ] [ 1 ]
		$MSTATUS .Item ( $SPATH ) = $G_ASTATEQUEUE [ $I ] [ 4 ]
		If $G_ASTATEQUEUE [ $I ] [ 2 ] <> "" Then $MORIG .Item ( $SPATH ) = $G_ASTATEQUEUE [ $I ] [ 2 ]
		If $G_ASTATEQUEUE [ $I ] [ 3 ] <> "" Then $MPATCH .Item ( $SPATH ) = $G_ASTATEQUEUE [ $I ] [ 3 ]
		If $SAPP <> "" Then
			If Not $MAPPFILES .Exists ( $SAPP ) Then
				$MAPPFILES .Item ( $SAPP ) = $SPATH
			ElseIf Not StringInStr ( ";" & $MAPPFILES .Item ( $SAPP ) & ";" , ";" & $SPATH & ";" ) Then
				$MAPPFILES .Item ( $SAPP ) = $MAPPFILES .Item ( $SAPP ) & ";" & $SPATH
			EndIf
		EndIf
	Next
	For $SAPP In $MAPPFILES .Keys ( )
		Local $SEXE = ""
		Local $SFIRSTFILE = $MAPPFILES .Item ( $SAPP )
		Local $ISEPIDX = StringInStr ( $SFIRSTFILE , ";" )
		If $ISEPIDX > 0 Then $SFIRSTFILE = StringLeft ( $SFIRSTFILE , $ISEPIDX + 4294967295 )
		Local $SAPPROOT = StringRegExpReplace ( $SFIRSTFILE , "(?i)^(.+\\Adobe\\[^\\]+\\).*$" , "$1" )
		If $SAPPROOT = $SFIRSTFILE Then $SAPPROOT = ""
		If $SAPPROOT <> "" Then
			$SEXE = _FINDLAUNCHEREXE ( $SAPPROOT , $SAPP )
		EndIf
		If $SEXE = "" Or Not FileExists ( $SEXE ) Then
			If $G_MAPPPRIMARYEXE .Exists ( $SAPP ) Then
				$SEXE = $G_MAPPPRIMARYEXE .Item ( $SAPP )
			EndIf
		EndIf
		If $SEXE = "" Or Not FileExists ( $SEXE ) Then ContinueLoop
		Local $SVER = FileGetVersion ( $SEXE )
		If @error Or $SVER = "" Then
			$SVER = FileGetVersion ( $SEXE , $FV_PRODUCTVERSION )
		EndIf
		If $SVER = "" Then $SVER = "unknown"
		$MAPPVER .Item ( $SAPP ) = "v" & $SVER
	Next
	For $SAPP In $G_MWINTRUSTQUEUE .Keys ( )
		$MWT .Item ( $SAPP ) = $G_MWINTRUSTQUEUE .Item ( $SAPP )
	Next
	_WRITESECTIONFROMMAP ( "Patch_Status" , $MSTATUS )
	_WRITESECTIONFROMMAP ( "MD5_Original" , $MORIG )
	_WRITESECTIONFROMMAP ( "MD5_Patched" , $MPATCH )
	_WRITESECTIONFROMMAP ( "App_File" , $MAPPFILES )
	_WRITESECTIONFROMMAP ( "App_Version" , $MAPPVER )
	_WRITESECTIONFROMMAP ( "WinTrust_Local" , $MWT )
	IniWrite ( $PATCHSTATESINI , "Info" , "GenPVersion" , $G_VERSION )
	IniWrite ( $PATCHSTATESINI , "Info" , "ConfigVersion" , $CONFIGVERVAR )
	IniWrite ( $PATCHSTATESINI , "Info" , "LastRun" , @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC )
	_RECORDDEVOVERRIDESTATETOLEDGER ( )
	_MAINTAININISALPHEBETICALWITHSPACING ( $PATCHSTATESINI )
	ReDim $G_ASTATEQUEUE [ 0 ] [ 5 ]
	$G_MAPPPRIMARYEXE .RemoveAll ( )
	$G_MWINTRUSTQUEUE .RemoveAll ( )
	$G_MAPPVERSIONQUEUE .RemoveAll ( )
EndFunc
Func _RECONCILEPATCHSTATES ( )
	Local $ARESULT [ 4 ] = [ 0 , 0 , 0 , 0 ]
	If Not FileExists ( $PATCHSTATESINI ) Then
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Reconcile" , "No patch_states.ini present - nothing to reconcile." )
		Return $ARESULT
	EndIf
	Local $HSTATEPROBE = FileOpen ( $PATCHSTATESINI , 1 )
	If $HSTATEPROBE = + 4294967295 Then
		LOGWRITE ( 1 , "Reconcile aborted - patch_states.ini is not writable: " & $PATCHSTATESINI )
		MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Cannot Reconcile" , "patch_states.ini cannot be written:" & @CRLF & @CRLF & $PATCHSTATESINI & @CRLF & @CRLF & "It may be read-only or open in another program. Fix that and try again." & @CRLF & "No changes were made." )
		Return $ARESULT
	EndIf
	FileClose ( $HSTATEPROBE )
	_LOCKOPTIONSUIFORSCAN ( )
	TOGGLELOG ( 0 )
	MEMOWRITE ( @CRLF & "Reconciling patch_states.ini against current install..." )
	LOGWRITE ( 1 , "Reconcile: scanning " & $MYDEFPATH )
	Local $AORIGSEC = IniReadSection ( $PATCHSTATESINI , "MD5_Original" )
	Local $APATCHSEC = IniReadSection ( $PATCHSTATESINI , "MD5_Patched" )
	Local $ASTATSEC = IniReadSection ( $PATCHSTATESINI , "Patch_Status" )
	Local $MORIG = ObjCreate ( "Scripting.Dictionary" )
	Local $MPATCH = ObjCreate ( "Scripting.Dictionary" )
	Local $MSTATUS = ObjCreate ( "Scripting.Dictionary" )
	If IsArray ( $AORIGSEC ) Then
		For $K = 1 To $AORIGSEC [ 0 ] [ 0 ]
			$MORIG .Item ( $AORIGSEC [ $K ] [ 0 ] ) = $AORIGSEC [ $K ] [ 1 ]
		Next
	EndIf
	If IsArray ( $APATCHSEC ) Then
		For $K = 1 To $APATCHSEC [ 0 ] [ 0 ]
			$MPATCH .Item ( $APATCHSEC [ $K ] [ 0 ] ) = $APATCHSEC [ $K ] [ 1 ]
		Next
	EndIf
	If IsArray ( $ASTATSEC ) Then
		For $K = 1 To $ASTATSEC [ 0 ] [ 0 ]
			$MSTATUS .Item ( $ASTATSEC [ $K ] [ 0 ] ) = $ASTATSEC [ $K ] [ 1 ]
		Next
	EndIf
	$ARESULT [ 3 ] = $MSTATUS .Count
	Local $MINISEEN = ObjCreate ( "Scripting.Dictionary" )
	_RESETSCANCOUNTERS ( )
	$G_AALLFILES = $ANULLARRAY
	ReDim $G_AALLFILES [ 0 ] [ 6 ]
	$FILESEARCHEDCOUNT = 0
	If $BFINDACC = 1 Then
		Local $AACCDIRS [ 2 ]
		$AACCDIRS [ 0 ] = EnvGet ( "ProgramFiles(x86)" ) & "\Common Files\Adobe"
		$AACCDIRS [ 1 ] = EnvGet ( "ProgramFiles" ) & "\Common Files\Adobe"
		For $SACCDIR In $AACCDIRS
			If FileExists ( $SACCDIR ) Then RECURSIVEFILESEARCH ( $SACCDIR , 0 , 0 )
		Next
	EndIf
	RECURSIVEFILESEARCH ( $MYDEFPATH , 0 , 0 )
	Local $ITOTAL = UBound ( $G_AALLFILES , 1 )
	If $ITOTAL = 0 Then
		LOGWRITE ( 1 , "Reconcile: no eligible files found in " & $MYDEFPATH & "." )
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Reconcile" , "No eligible files found in " & $MYDEFPATH & "." & @CRLF & "Reconcile aborted." )
		_UNLOCKOPTIONSUIAFTERSCAN ( )
		Return $ARESULT
	EndIf
	LOGWRITE ( 1 , "Reconcile: " & $ITOTAL & " file(s) found on disk; " & $ARESULT [ 3 ] & " entries in ini." )
	Local $BWESTARTEDCRYPT = False
	If Not $G_BCRYPTACTIVE Then
		_CRYPT_STARTUP ( )
		$G_BCRYPTACTIVE = True
		$BWESTARTEDCRYPT = True
	EndIf
	Local $MREMOVEPATHS = ObjCreate ( "Scripting.Dictionary" )
	Local $MSTATUSCHANGES = ObjCreate ( "Scripting.Dictionary" )
	Local $MNEWENTRIES = ObjCreate ( "Scripting.Dictionary" )
	For $I = 0 To $ITOTAL + 4294967295
		Local $SPATH = $G_AALLFILES [ $I ] [ 0 ]
		If Not FileExists ( $SPATH ) Then ContinueLoop
		If Mod ( $I , 10 ) = 0 Then
			PROGRESSWRITE ( Round ( ( $I + 1 ) / $ITOTAL * 100 ) )
			_SHOWSTATUSSCREEN ( "patching" , "Reconciling: " & StringRegExpReplace ( $SPATH , "^.*\\" , "" ) )
		EndIf
		Local $SCURMD5 = StringLower ( StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SPATH , $CALG_MD5 ) ) , 2 ) )
		If $SCURMD5 = "" Then ContinueLoop
		If $MSTATUS .Exists ( $SPATH ) Then
			$MINISEEN .Item ( $SPATH ) = 1
			Local $SSTAT = $MSTATUS .Item ( $SPATH )
			Local $SP = $MPATCH .Exists ( $SPATH ) ? StringLower ( $MPATCH .Item ( $SPATH ) ) : ""
			Local $SO = $MORIG .Exists ( $SPATH ) ? StringLower ( $MORIG .Item ( $SPATH ) ) : ""
			If $SSTAT = "Patched" Then
				If $SP <> "" And $SCURMD5 = $SP Then
					$ARESULT [ 2 ] += 1
				ElseIf $SO <> "" And $SCURMD5 = $SO Then
					$MSTATUSCHANGES .Item ( $SPATH ) = "Unpatched"
					$ARESULT [ 1 ] += 1
					LOGWRITE ( 1 , "drift Patched->Unpatched - " & $SPATH )
				Else
					$MREMOVEPATHS .Item ( $SPATH ) = 1
					$ARESULT [ 1 ] += 1
					LOGWRITE ( 1 , "external modification - " & $SPATH )
				EndIf
			Else
				If $SO <> "" And $SCURMD5 = $SO Then
					$ARESULT [ 2 ] += 1
				ElseIf $SP <> "" And $SCURMD5 = $SP Then
					$MSTATUSCHANGES .Item ( $SPATH ) = "Patched"
					$ARESULT [ 1 ] += 1
					LOGWRITE ( 1 , "drift Unpatched->Patched - " & $SPATH )
				Else
					$MREMOVEPATHS .Item ( $SPATH ) = 1
					$ARESULT [ 1 ] += 1
					LOGWRITE ( 1 , "external modification - " & $SPATH )
				EndIf
			EndIf
		Else
			$MNEWENTRIES .Item ( $SPATH ) = $SCURMD5
		EndIf
	Next
	For $SINIPATH In $MSTATUS .Keys ( )
		If Not $MINISEEN .Exists ( $SINIPATH ) Then
			$MREMOVEPATHS .Item ( $SINIPATH ) = 1
			$ARESULT [ 0 ] += 1
			LOGWRITE ( 1 , "Missing - " & $SINIPATH )
		EndIf
	Next
	If $BWESTARTEDCRYPT Then
		_CRYPT_SHUTDOWN ( )
		$G_BCRYPTACTIVE = False
	EndIf
	Local $INEW = $MNEWENTRIES .Count
	If $MREMOVEPATHS .Count > 0 Or $MSTATUSCHANGES .Count > 0 Or $INEW > 0 Then
		Local $ASECTIONS [ 5 ] = [ "Patch_Status" , "MD5_Original" , "MD5_Patched" , "App_File" , "WinTrust_Local" ]
		For $SSEC In $ASECTIONS
			For $SPATH In $MREMOVEPATHS .Keys ( )
				IniDelete ( $PATCHSTATESINI , $SSEC , $SPATH )
			Next
		Next
		For $SPATH In $MSTATUSCHANGES .Keys ( )
			IniWrite ( $PATCHSTATESINI , "Patch_Status" , $SPATH , $MSTATUSCHANGES .Item ( $SPATH ) )
		Next
		For $SPATH In $MNEWENTRIES .Keys ( )
			IniWrite ( $PATCHSTATESINI , "Patch_Status" , $SPATH , "Unpatched" )
			IniWrite ( $PATCHSTATESINI , "MD5_Original" , $SPATH , $MNEWENTRIES .Item ( $SPATH ) )
		Next
		_MAINTAININISALPHEBETICALWITHSPACING ( $PATCHSTATESINI )
	EndIf
	PROGRESSWRITE ( 0 )
	_SHOWSTATUSSCREEN ( "complete" , $MYDEFPATH )
	Sleep ( 1500 )
	$G_BSTATUSSCREENREADY = False
	Local $SSUMMARY = "Reconcile complete." & @CRLF & @CRLF & "Files scanned on disk:    " & $ITOTAL & @CRLF & "Entries in ini:           " & $ARESULT [ 3 ] & @CRLF & "Confirmed accurate:       " & $ARESULT [ 2 ] & @CRLF & "Drift corrected:          " & $ARESULT [ 1 ] & @CRLF & "Missing (removed):        " & $ARESULT [ 0 ] & @CRLF & "New files added:          " & $INEW & @CRLF & @CRLF & "Please review the Main tab to confirm the results match your" & @CRLF & "expectations. If anything looks off, use Patch or Restore as" & @CRLF & "needed to bring the install back into the state you want."
	Local $SSETUPTS = @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC
	IniWrite ( $PATCHSTATESINI , "Info" , "ReconcileUsed" , "1" )
	IniWrite ( $PATCHSTATESINI , "Info" , "ReconcileUsedDate" , $SSETUPTS )
	IniWrite ( $PATCHSTATESINI , "Info" , "CreatedNew" , "0" )
	IniWrite ( $PATCHSTATESINI , "Info" , "CreatedNewDate" , "" )
	IniWrite ( $SINIPATH , "Options" , "ReconcileUsed" , "1" )
	IniWrite ( $SINIPATH , "Options" , "ReconcileUsedDate" , $SSETUPTS )
	IniWrite ( $SINIPATH , "Options" , "CreatedNew" , "0" )
	IniWrite ( $SINIPATH , "Options" , "CreatedNewDate" , "" )
	LOGWRITE ( 1 , "Reconcile complete: " & $ARESULT [ 2 ] & " accurate, " & $ARESULT [ 1 ] & " drift, " & $ARESULT [ 0 ] & " missing, " & $INEW & " new." )
	MEMOWRITE ( @CRLF & $SSUMMARY )
	MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Reconcile Complete" , $SSUMMARY )
	If $IDOPTIONSREMINDER > 0 Then
		GUICtrlSetData ( $IDOPTIONSREMINDER , "Changes will not take effect until saved" )
		GUICtrlSetState ( $IDOPTIONSREMINDER , $GUI_HIDE )
	EndIf
	If $IDBTNSAVEOPTIONS > 0 Then GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
	$G_BSEARCHCOMPLETED = True
	$FFILESLISTED = 1
	GUICtrlSetState ( $IDLISTVIEW , $GUI_ENABLE )
	FILLLISTVIEWWITHFILES ( )
	_VERIFYLISTEDFILES ( True )
	Local $IKEPTR = _APPLYMODIFIEDFILTER ( )
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , 0 )
	$G_BISPATCHING = False
	_RESTOREPOSTOPUI ( )
	If $IKEPTR = 0 Then
		$G_BINMODIFIEDMODE = False
		$FFILESLISTED = 0
		$G_BSEARCHCOMPLETED = False
		ReDim $G_AALLFILES [ 0 ] [ 6 ]
		$G_MCHECKEDSTATE .RemoveAll ( )
		FILLLISTVIEWWITHINFO ( )
		UPDATEUISTATE ( )
		MEMOWRITE ( @CRLF & "Reconcile: no files needed any action - everything confirmed accurate." )
	Else
		UPDATEUISTATE ( )
		MEMOWRITE ( @CRLF & $IKEPTR & " file(s) flagged after Reconcile. Review the listview, then click Patch (or Restore) as appropriate." )
	EndIf
	Return $ARESULT
EndFunc
Func _ISADOBEPROCESS ( $SNAMELC , $IPID = 0 )
	If StringInStr ( $SNAMELC , "adobe" ) Or StringInStr ( $SNAMELC , "creative cloud" ) Or StringInStr ( $SNAMELC , "ccxprocess" ) Or StringInStr ( $SNAMELC , "coresync" ) Or StringInStr ( $SNAMELC , "armsvc" ) Or StringInStr ( $SNAMELC , "rdrcef" ) Or StringInStr ( $SNAMELC , "acrocef" ) Or StringInStr ( $SNAMELC , "acrobroker" ) Or StringInStr ( $SNAMELC , "acrobat" ) Or StringInStr ( $SNAMELC , "acrord32" ) Or StringInStr ( $SNAMELC , "acrotray" ) Or StringInStr ( $SNAMELC , "aasiapp" ) Then
		Return True
	EndIf
	If $IPID > 0 Then
		Local $SPATH = StringLower ( _WINAPI_GETPROCESSFILENAME ( $IPID ) )
		If $SPATH <> "" And ( StringInStr ( $SPATH , "\adobe\" ) Or StringInStr ( $SPATH , "\common files\adobe" ) ) Then
			Return True
		EndIf
	EndIf
	Return False
EndFunc
Func _STOPALLADOBEPROCESSES ( )
	Local $ASERVICES [ 12 ] = [ "AGSService" , "AGMService" , "AdobeARMservice" , "AdobeUpdateService" , "Adobe LM Service" , "CCXProcess" , "AdobeIPCBroker" , "armsvc" , "AASIapp" , "AdobeGenuineUpdater" , "AdobeLicensingService" , "ACCUpdateService" ]
	LOGWRITE ( 1 , "Stopping Adobe services so they don't respawn processes..." )
	For $I = 0 To UBound ( $ASERVICES ) + 4294967295
		Run ( @ComSpec & " /c sc stop """ & $ASERVICES [ $I ] & """ >nul 2>&1" , "" , @SW_HIDE )
	Next
	Local $APROCS = ProcessList ( )
	Local $ICLOSED = 0
	For $I = 1 To $APROCS [ 0 ] [ 0 ]
		If _ISADOBEPROCESS ( StringLower ( $APROCS [ $I ] [ 0 ] ) , $APROCS [ $I ] [ 1 ] ) Then
			ProcessClose ( $APROCS [ $I ] [ 1 ] )
			$ICLOSED += 1
		EndIf
	Next
	LOGWRITE ( 1 , "Sending graceful close command to " & $ICLOSED & " Adobe-related process(es)." )
	Sleep ( 1500 )
	$APROCS = ProcessList ( )
	Local $IFORCED = 0
	For $I = 1 To $APROCS [ 0 ] [ 0 ]
		If _ISADOBEPROCESS ( StringLower ( $APROCS [ $I ] [ 0 ] ) , $APROCS [ $I ] [ 1 ] ) Then
			RunWait ( @ComSpec & " /c taskkill /F /T /PID " & $APROCS [ $I ] [ 1 ] & " >nul 2>&1" , "" , @SW_HIDE )
			$IFORCED += 1
		EndIf
	Next
	If $IFORCED > 0 Then LOGWRITE ( 1 , "Sending force-kill command to " & $IFORCED & " stubborn process(es)." )
	Sleep ( 500 )
	$APROCS = ProcessList ( )
	Local $ISTILLRUNNING = 0
	For $I = 1 To $APROCS [ 0 ] [ 0 ]
		If _ISADOBEPROCESS ( StringLower ( $APROCS [ $I ] [ 0 ] ) , $APROCS [ $I ] [ 1 ] ) Then
			$ISTILLRUNNING += 1
		EndIf
	Next
	Return $ISTILLRUNNING
EndFunc
Func _PROMPTSTOPADOBEPROCESSESFOROP ( $SOPNAME )
	Local $APROCS = ProcessList ( )
	Local $IADOBECOUNT = 0
	For $I = 1 To $APROCS [ 0 ] [ 0 ]
		If _ISADOBEPROCESS ( StringLower ( $APROCS [ $I ] [ 0 ] ) , $APROCS [ $I ] [ 1 ] ) Then $IADOBECOUNT += 1
	Next
	If $IADOBECOUNT = 0 Then Return 1
	Local $IANS = MsgBox ( BitOR ( $MB_YESNOCANCEL , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "Adobe Processes Detected" , $IADOBECOUNT & " Adobe-related process(es) are running." & @CRLF & @CRLF & "Open Adobe apps, running processes or services can lock" & @CRLF & "files and stop them being " & $SOPNAME & "." & @CRLF & @CRLF & "Yes: GenP will automatically stop all running Adobe processes" & @CRLF & "          and services, and then continue." & @CRLF & "No: Continue anyway (any files in use will be automatically" & @CRLF & "          skipped and reported back to you)." & @CRLF & "Cancel: Abort, and nothing will be changed." )
	If $IANS = $IDCANCEL Then
		LOGWRITE ( 1 , "Operation cancelled by user at Adobe-process prompt (" & $IADOBECOUNT & " process(es) detected)." )
		Return 0
	EndIf
	If $IANS = $IDYES Then
		LOGWRITE ( 1 , "User chose auto-kill before " & $SOPNAME & " - stopping all Adobe processes and services..." )
		Local $ISURVIVED = _STOPALLADOBEPROCESSES ( )
		If $ISURVIVED = 0 Then
			LOGWRITE ( 1 , "All Adobe processes stopped successfully. Proceeding." )
		Else
			LOGWRITE ( 1 , $ISURVIVED & " Adobe process(es) survived shutdown - some files may remain locked." )
			MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING ) , "Some processes survived" , $ISURVIVED & " Adobe process(es) could not be stopped." & @CRLF & @CRLF & "Continuing - any locked files will be skipped and reported." )
		EndIf
	Else
		LOGWRITE ( 1 , "User chose to continue " & $SOPNAME & " without stopping Adobe processes (in-use files will be skipped)." )
	EndIf
	Return 1
EndFunc
Func _WIPEADOBELICENSECACHES ( )
	If _PROMPTSTOPADOBEPROCESSESFOROP ( "wiped" ) = 0 Then
		LOGWRITE ( 1 , "Cache wipe aborted by user at Adobe-process prompt." )
		Return + 4294967295
	EndIf
	Local $SPROGRAMDATA = EnvGet ( "ProgramData" )
	If $SPROGRAMDATA = "" Then $SPROGRAMDATA = @HomeDrive & "\ProgramData"
	Local $SCOMMONFILES = EnvGet ( "CommonProgramFiles" )
	If $SCOMMONFILES = "" Then $SCOMMONFILES = @ProgramFilesDir & "\Common Files"
	Local $APATHS [ 21 ]
	$APATHS [ 0 ] = @LocalAppDataDir & "\Adobe\OOBE"
	$APATHS [ 1 ] = @LocalAppDataDir & "\Adobe\IdentityCC"
	$APATHS [ 2 ] = @LocalAppDataDir & "\Adobe\licflags"
	$APATHS [ 3 ] = @LocalAppDataDir & "\Adobe\webview2"
	$APATHS [ 4 ] = @AppDataDir & "\Adobe\NGL"
	$APATHS [ 5 ] = @AppDataDir & "\Adobe\OOBE"
	$APATHS [ 6 ] = @AppDataDir & "\Adobe\CCX Welcome"
	$APATHS [ 7 ] = @LocalAppDataDir & "\Adobe\.adobelicnotificationV2"
	$APATHS [ 8 ] = @LocalAppDataDir & "\Adobe\.adobefeatureflagnotification"
	$APATHS [ 9 ] = @LocalAppDataDir & "\Adobe\.adobestatusnotification"
	$APATHS [ 10 ] = @LocalAppDataDir & "\Adobe\UXP"
	$APATHS [ 11 ] = @LocalAppDataDir & "\Adobe\CEP\cache"
	$APATHS [ 12 ] = @AppDataDir & "\Adobe\UXP\PluginsStorage"
	$APATHS [ 13 ] = $SCOMMONFILES & "\Adobe\SLCache"
	$APATHS [ 14 ] = $SPROGRAMDATA & "\Adobe\SLStore"
	$APATHS [ 15 ] = $SPROGRAMDATA & "\Adobe\IdentityNGL"
	$APATHS [ 16 ] = @LocalAppDataDir & "\Temp\NGL"
	$APATHS [ 17 ] = @LocalAppDataDir & "\Adobe\AcroCef\Cache"
	$APATHS [ 18 ] = @LocalAppDataDir & "\Microsoft\WebView2\EBWebView\Adobe"
	$APATHS [ 19 ] = @CommonFilesDir & "\Adobe\Workflow\ResourcePacks"
	$APATHS [ 20 ] = ( EnvGet ( "CommonProgramFiles(x86)" ) <> "" ? EnvGet ( "CommonProgramFiles(x86)" ) : @HomeDrive & "\Program Files (x86)\Common Files" ) & "\Adobe\caps"
	LOGWRITE ( 1 , "Wiping Adobe license caches (full reset)..." )
	MEMOWRITE ( @CRLF & "Wiping Adobe license caches:" )
	Local $IWIPED = 0 , $IFAILED = 0
	For $I = 0 To UBound ( $APATHS ) + 4294967295
		Local $SPATH = $APATHS [ $I ]
		If Not FileExists ( $SPATH ) Then
			ContinueLoop
		EndIf
		Local $IRESULTSTATUS = 0
		If StringInStr ( FileGetAttrib ( $SPATH ) , "D" ) Then
			If DirRemove ( $SPATH , 1 ) Then $IRESULTSTATUS = 1
		Else
			If FileDelete ( $SPATH ) Then $IRESULTSTATUS = 1
		EndIf
		If $IRESULTSTATUS = 1 Then
			$IWIPED += 1
		Else
			LOGWRITE ( 1 , "Failed to wipe (file in use? close Adobe apps first): " & $SPATH )
			MEMOWRITE ( "Failed: " & $SPATH & " (in use?)" )
			$IFAILED += 1
		EndIf
	Next
	LOGWRITE ( 1 , "Scanning for localised Adobe application WebView sandbox environments..." )
	Local $AADOBETOKENS = _BUILDADOBEWEBVIEWTOKENS ( )
	Local $HSEARCH = FileFindFirstFile ( @LocalAppDataDir & "\*" )
	If $HSEARCH <> + 4294967295 Then
		While 1
			Local $SFOLDER = FileFindNextFile ( $HSEARCH )
			If @error Then ExitLoop
			Local $SCURRENTDIR = @LocalAppDataDir & "\" & $SFOLDER
			If Not StringInStr ( FileGetAttrib ( $SCURRENTDIR ) , "D" ) Then ContinueLoop
			Local $BISADOBE = False
			For $STOK In $AADOBETOKENS
				If StringInStr ( $SFOLDER , $STOK ) Then
					$BISADOBE = True
					ExitLoop
				EndIf
			Next
			If Not $BISADOBE Then ContinueLoop
			Local $STARGETWEBVIEW = $SCURRENTDIR & "\EBWebView"
			If FileExists ( $STARGETWEBVIEW ) Then
				If DirRemove ( $STARGETWEBVIEW , 1 ) Then
					$IWIPED += 1
				Else
					LOGWRITE ( 1 , "Failed to wipe App WebView (locked): " & $STARGETWEBVIEW )
					MEMOWRITE ( "Failed: " & $SFOLDER & " WebView cache" )
					$IFAILED += 1
				EndIf
			EndIf
		WEnd
		FileClose ( $HSEARCH )
	EndIf
	LOGWRITE ( 1 , "Clearing residual Adobe identifiers from Windows Credential Manager..." )
	RunWait ( @ComSpec & " /c cmdkey /delete:Adobe_Enterprise_User_Identity" , "" , @SW_HIDE )
	RunWait ( @ComSpec & " /c cmdkey /delete:Adobe_User_Identity" , "" , @SW_HIDE )
	RunWait ( @ComSpec & " /c cmdkey /delete:Adobe_Licensing_Storage" , "" , @SW_HIDE )
	RunWait ( "ipconfig /flushdns" , "" , @SW_HIDE )
	MEMOWRITE ( "Cleared: Windows Credential Vault Adobe tokens." )
	If $IFAILED > 0 Then
		LOGWRITE ( 1 , "Cache wipe finished: " & $IWIPED & " removed, " & $IFAILED & " still locked." )
		Local $ILOCKED = MsgBox ( BitOR ( $MB_YESNO , $MB_ICONWARNING , $MB_DEFBUTTON2 ) , "Some Caches Still Locked" , $IWIPED & " item(s) removed, but " & $IFAILED & " still in use" & @CRLF & "and could not be cleared (see the Log)." & @CRLF & @CRLF & "For a clean reset, close all Adobe apps and" & @CRLF & "Creative Cloud, then run the process again." & @CRLF & @CRLF & "Stop now so you can close them?" & @CRLF & @CRLF & "Yes = stop (nothing patched yet)." & @CRLF & "No = continue anyway (locked items left as-is)." )
		If $ILOCKED = $IDYES Then
			LOGWRITE ( 1 , "Create new patch_states.ini: stopped at user request to close Adobe apps and retry." )
			Return + 4294967295
		EndIf
		LOGWRITE ( 1 , "Continuing despite " & $IFAILED & " locked cache item(s) (user confirmed)." )
	Else
		LOGWRITE ( 1 , "Cache wipe finished cleanly: " & $IWIPED & " item(s) removed, none locked." )
	EndIf
	Return $IWIPED
EndFunc
Func _CLEANOOBEDIRECTORYSAFELY ( $SOOBEPATH )
	Local $HSEARCH = FileFindFirstFile ( $SOOBEPATH & "\*" )
	If $HSEARCH = + 4294967295 Then Return True
	Local $BALLCLEARED = True
	While 1
		Local $SFILE = FileFindNextFile ( $HSEARCH )
		If @error Then ExitLoop
		If StringInStr ( $SFILE , "AppDefs" ) Or StringInStr ( $SFILE , "OOBE.db" ) Or StringInStr ( $SFILE , "ServiceConfig" ) Or $SFILE = "opm.db" Or $SFILE = "com.adobe.accc.apps" Or StringInStr ( $SFILE , ".prefs" ) Then
			ContinueLoop
		EndIf
		Local $SFULLPATH = $SOOBEPATH & "\" & $SFILE
		If StringInStr ( FileGetAttrib ( $SFULLPATH ) , "D" ) Then
			If Not DirRemove ( $SFULLPATH , 1 ) Then $BALLCLEARED = False
		Else
			If Not FileDelete ( $SFULLPATH ) Then $BALLCLEARED = False
		EndIf
	WEnd
	FileClose ( $HSEARCH )
	Return $BALLCLEARED
EndFunc
Func _CLEARLICENSECACHESLIGHT ( )
	Local $ALIGHT [ 7 ]
	$ALIGHT [ 0 ] = @LocalAppDataDir & "\Adobe\OOBE"
	$ALIGHT [ 1 ] = @AppDataDir & "\Adobe\OOBE"
	$ALIGHT [ 2 ] = @AppDataDir & "\Adobe\NGL"
	$ALIGHT [ 3 ] = @LocalAppDataDir & "\Adobe\.adobelicnotificationV2"
	$ALIGHT [ 4 ] = @LocalAppDataDir & "\Adobe\.adobefeatureflagnotification"
	$ALIGHT [ 5 ] = @LocalAppDataDir & "\Adobe\.adobestatusnotification"
	$ALIGHT [ 6 ] = @LocalAppDataDir & "\Temp\NGL"
	LOGWRITE ( 1 , "Light license-cache clear (per-user only) after patch..." )
	Local $IWIPED = 0 , $IFAILED = 0 , $IFILTERED = 0
	For $I = 0 To UBound ( $ALIGHT ) + 4294967295
		Local $SPATH = $ALIGHT [ $I ]
		If Not FileExists ( $SPATH ) Then
			ContinueLoop
		EndIf
		Local $IRESULTSTATUS = 0
		If StringInStr ( FileGetAttrib ( $SPATH ) , "D" ) Then
			If StringInStr ( $SPATH , "\Adobe\OOBE" ) Then
				If _CLEANOOBEDIRECTORYSAFELY ( $SPATH ) Then
					$IRESULTSTATUS = 2
				EndIf
			Else
				If DirRemove ( $SPATH , 1 ) Then $IRESULTSTATUS = 1
			EndIf
		Else
			If FileDelete ( $SPATH ) Then $IRESULTSTATUS = 1
		EndIf
		If $IRESULTSTATUS = 1 Then
			$IWIPED += 1
		ElseIf $IRESULTSTATUS = 2 Then
			$IFILTERED += 1
		Else
			$IFAILED += 1
		EndIf
	Next
	LOGWRITE ( 1 , "Light license-cache clear done: " & $IWIPED & " cleared, " & $IFILTERED & " preserved, " & $IFAILED & " skipped/locked." )
	MEMOWRITE ( "Light license-cache clear done: " & $IWIPED & " cleared, " & $IFILTERED & " preserved, " & $IFAILED & " skipped/locked." )
	Return $IWIPED
EndFunc
Func _BUILDADOBEWEBVIEWTOKENS ( )
	Local $ABASE [ 26 ] = [ "Adobe" , "Photoshop" , "Lightroom" , "Illustrator" , "InDesign" , "Premiere" , "AfterEffects" , "After Effects" , "Animate" , "Audition" , "Bridge" , "Acrobat" , "Substance" , "Dreamweaver" , "Character Animator" , "CharacterAnimator" , "Dimension" , "Media Encoder" , "MediaEncoder" , "Firefly" , "Fresco" , "Distiller" , "Creative Cloud" , "CreativeCloud" , "CCX" , "Elements" ]
	Local $MTOK = ObjCreate ( "Scripting.Dictionary" )
	For $SB In $ABASE
		If Not $MTOK .Exists ( StringLower ( $SB ) ) Then $MTOK .Item ( StringLower ( $SB ) ) = 1
	Next
	Local $SDENY = "|public|registration|objectmodel|containerbl|appspanelbl|hdpim|" & "nglplugin|runtimeinstaller|sweetpeasupport|dvaappsupport|afterfxlib|" & "acrotray|acrodistdll|acrocef|euclid|dynamic|adobecollabsync|application|" & "jpeg|auui|objectmodel|"
	Local $ASEC = IniReadSection ( $SINIPATH , "CustomPatterns" )
	If IsArray ( $ASEC ) Then
		For $K = 1 To $ASEC [ 0 ] [ 0 ]
			Local $SNAME = StringLower ( $ASEC [ $K ] [ 0 ] )
			Local $IDOT = StringInStr ( $SNAME , "." )
			If $IDOT > 0 Then $SNAME = StringLeft ( $SNAME , $IDOT + 4294967295 )
			$SNAME = StringRegExpReplace ( $SNAME , "\(beta\)" , "" )
			$SNAME = StringStripWS ( $SNAME , 3 )
			If StringLeft ( $SNAME , 6 ) = "adobe " Then $SNAME = StringTrimLeft ( $SNAME , 6 )
			Local $AM = StringRegExp ( $SNAME , "^([a-z]+)" , 1 )
			If @error Then ContinueLoop
			Local $STOK = $AM [ 0 ]
			If StringLen ( $STOK ) < 5 Then ContinueLoop
			If StringInStr ( $SDENY , "|" & $STOK & "|" ) Then ContinueLoop
			If Not $MTOK .Exists ( $STOK ) Then $MTOK .Item ( $STOK ) = 1
		Next
	EndIf
	Local $AOUT [ $MTOK .Count ]
	Local $J = 0
	For $SKEY In $MTOK .Keys
		$AOUT [ $J ] = $SKEY
		$J += 1
	Next
	Return $AOUT
EndFunc
Func _TARGETFOLDERREADY ( $SPATH )
	If $SPATH = "" Or Not FileExists ( $SPATH ) Or Not StringInStr ( FileGetAttrib ( $SPATH ) , "D" ) Then
		Return "The Adobe target folder could not be found:" & @CRLF & @CRLF & $SPATH & @CRLF & @CRLF & "If it is on an external or secondary drive, make sure that the" & @CRLF & "drive is connected, then try again. No changes were made."
	EndIf
	Local $SPROBE = $SPATH & "\.genp_write_test.tmp"
	Local $HPROBE = FileOpen ( $SPROBE , 2 )
	If $HPROBE = + 4294967295 Then
		Return "GenP cannot write to the Adobe target folder:" & @CRLF & @CRLF & $SPATH & @CRLF & @CRLF & "Try running GenP as administrator. No changes were made."
	EndIf
	FileClose ( $HPROBE )
	FileDelete ( $SPROBE )
	Return ""
EndFunc
Func _REQUIREADMIN ( $SACTION )
	If IsAdmin ( ) Then Return True
	LOGWRITE ( 1 , "Action requires administrator rights: " & $SACTION )
	MEMOWRITE ( @CRLF & "Administrator rights required to " & $SACTION & " - action cancelled." )
	MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING ) , "Administrator Rights Required" , "GenP needs to run as administrator to " & $SACTION & "." & @CRLF & @CRLF & "Close GenP, right-click it and choose 'Run as administrator'," & @CRLF & "then try again. Nothing was changed." )
	Return False
EndFunc
Func _CREATEINITIALPATCHSTATES ( )
	If FileExists ( $PATCHSTATESINI ) Then
		MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Cannot Create" , "patch_states.ini already exists. Use Reconcile instead." )
		Return
	EndIf
	LOGWRITE ( 1 , "Create new patch_states.ini: stopping all Adobe processes before restore..." )
	Local $ISURVIVED = _STOPALLADOBEPROCESSES ( )
	If $ISURVIVED > 0 Then
		Local $ASTILLUP = ProcessList ( )
		Local $SSURVIVORLIST = ""
		For $J = 1 To $ASTILLUP [ 0 ] [ 0 ]
			If _ISADOBEPROCESS ( StringLower ( $ASTILLUP [ $J ] [ 0 ] ) ) Then $SSURVIVORLIST &= "  - " & $ASTILLUP [ $J ] [ 0 ] & @CRLF
		Next
		LOGWRITE ( 1 , "Create new patch_states.ini: " & $ISURVIVED & " Adobe process(es) could not be stopped." )
		MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "Processes Still Running" , $ISURVIVED & " Adobe process(es) could not be stopped:" & @CRLF & @CRLF & $SSURVIVORLIST & @CRLF & "Continuing -- any locked files will be skipped and reported back." )
	EndIf
	_LOCKOPTIONSUIFORSCAN ( )
	TOGGLELOG ( 0 )
	MEMOWRITE ( @CRLF & "Building initial patch_states.ini - scanning files..." )
	LOGWRITE ( 1 , "Create new patch_states.ini: scanning " & $MYDEFPATH )
	_RESETSCANCOUNTERS ( )
	$G_AALLFILES = $ANULLARRAY
	ReDim $G_AALLFILES [ 0 ] [ 6 ]
	$FILESEARCHEDCOUNT = 0
	If $BFINDACC = 1 Then
		Local $AACCDIRS [ 2 ]
		$AACCDIRS [ 0 ] = EnvGet ( "ProgramFiles(x86)" ) & "\Common Files\Adobe"
		$AACCDIRS [ 1 ] = EnvGet ( "ProgramFiles" ) & "\Common Files\Adobe"
		For $SACCDIR In $AACCDIRS
			If FileExists ( $SACCDIR ) Then RECURSIVEFILESEARCH ( $SACCDIR , 0 , 0 )
		Next
	EndIf
	RECURSIVEFILESEARCH ( $MYDEFPATH , 0 , 0 )
	If UBound ( $G_AALLFILES , 1 ) = 0 Then
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Create New" , "No eligible files found in " & $MYDEFPATH & "." & @CRLF & "patch_states.ini was not created." )
		LOGWRITE ( 1 , "Create new patch_states.ini: aborted - no eligible files in " & $MYDEFPATH & "." )
		_UNLOCKOPTIONSUIAFTERSCAN ( )
		Return
	EndIf
	Local $ITOTAL = UBound ( $G_AALLFILES , 1 )
	LOGWRITE ( 1 , "Create new patch_states.ini: found " & $ITOTAL & " eligible file(s)." )
	MEMOWRITE ( @CRLF & "Phase 1 of 2: restoring patched files to originals (" & $ITOTAL & " found)..." )
	LOGWRITE ( 1 , "Create new patch_states.ini: beginning restore phase..." )
	Local $IRESTORED = 0 , $IRESTOREFAILED = 0 , $IRESTORESTALE = 0
	Local $BWESTARTEDCRYPT = False
	If Not $G_BCRYPTACTIVE Then
		_CRYPT_STARTUP ( )
		$G_BCRYPTACTIVE = True
		$BWESTARTEDCRYPT = True
	EndIf
	For $I = 0 To $ITOTAL + 4294967295
		Local $SPATH = $G_AALLFILES [ $I ] [ 0 ]
		Local $SBAKR = $SPATH & ".bak"
		If Not FileExists ( $SBAKR ) Then ContinueLoop
		Local $SFILENAMER = StringLower ( StringRegExpReplace ( $SPATH , "^.*\\" , "" ) )
		If $SFILENAMER = "appspanelbl.dll" Or $SFILENAMER = "adobe desktop service.exe" Then
			_PROCESSCLOSEEX ( """Creative Cloud.exe""" )
			_PROCESSCLOSEEX ( """Adobe Desktop Service.exe""" )
			Sleep ( 100 )
		EndIf
		Local $SSTALEWHY = ""
		Local $SEXTLC = StringLower ( StringRegExpReplace ( $SPATH , "^.*\." , "" ) )
		If FileExists ( $SPATH ) And $SEXTLC <> "js" And $SEXTLC <> "json" Then
			Local $SVERBAK = FileGetVersion ( $SBAKR )
			If @error Or $SVERBAK = "" Then $SVERBAK = FileGetVersion ( $SBAKR , $FV_PRODUCTVERSION )
			Local $SVERLIVE = FileGetVersion ( $SPATH )
			If @error Or $SVERLIVE = "" Then $SVERLIVE = FileGetVersion ( $SPATH , $FV_PRODUCTVERSION )
			If $SVERBAK <> "" And $SVERLIVE <> "" And $SVERBAK <> $SVERLIVE Then
				$SSTALEWHY = "version " & $SVERBAK & " -> " & $SVERLIVE
			EndIf
			If $SSTALEWHY = "" And FileGetSize ( $SBAKR ) <> FileGetSize ( $SPATH ) Then
				$SSTALEWHY = "size mismatch"
			EndIf
			If $SSTALEWHY = "" Then
				Local $SRECORIG = IniRead ( $PATCHSTATESINI , "MD5_Original" , $SPATH , "" )
				Local $SRECPATCH = IniRead ( $PATCHSTATESINI , "MD5_Patched" , $SPATH , "" )
				If $SRECORIG <> "" Or $SRECPATCH <> "" Then
					Local $SLIVENOW = StringLower ( StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SPATH , $CALG_MD5 ) ) , 2 ) )
					If $SLIVENOW <> "" And $SLIVENOW <> $SRECORIG And $SLIVENOW <> $SRECPATCH Then
						$SSTALEWHY = "MD5 matches neither recorded original nor patched"
					EndIf
				EndIf
			EndIf
		EndIf
		If $SSTALEWHY <> "" Then
			FileDelete ( $SBAKR )
			$IRESTORESTALE += 1
			LOGWRITE ( 1 , "Restore skipped - stale .bak from a previous app version (" & $SSTALEWHY & "), removed: " & $SPATH )
			ContinueLoop
		EndIf
		If FileMove ( $SBAKR , $SPATH , $FC_OVERWRITE ) Then
			$IRESTORED += 1
		Else
			$IRESTOREFAILED += 1
			LOGWRITE ( 1 , "Restore failed (file in use?): " & $SPATH )
		EndIf
		If Mod ( $I , 10 ) = 0 Then
			PROGRESSWRITE ( Round ( ( $I + 1 ) / $ITOTAL * 50 ) )
		EndIf
	Next
	LOGWRITE ( 1 , "Restore phase: " & $IRESTORED & " restored, " & $IRESTORESTALE & " stale skipped, " & $IRESTOREFAILED & " failed." )
	MEMOWRITE ( "Restore complete: " & $IRESTORED & " file(s) returned to original state." )
	Local $MSTATUS = ObjCreate ( "Scripting.Dictionary" )
	Local $MORIG = ObjCreate ( "Scripting.Dictionary" )
	Local $MPATCHED = ObjCreate ( "Scripting.Dictionary" )
	Local $MAPPFILES = ObjCreate ( "Scripting.Dictionary" )
	Local $MAPPVER = ObjCreate ( "Scripting.Dictionary" )
	Local $MWT = ObjCreate ( "Scripting.Dictionary" )
	Local $MPRIMARYEXE = ObjCreate ( "Scripting.Dictionary" )
	Local $IPATCHEDCOUNT = 0 , $IUNPATCHEDCOUNT = 0
	MEMOWRITE ( @CRLF & "Phase 2 of 2: hashing " & $ITOTAL & " file(s)..." )
	PROGRESSWRITE ( 50 )
	_SUBPROGRESSWRITE ( 0 )
	For $I = 0 To $ITOTAL + 4294967295
		Local $SPATH = $G_AALLFILES [ $I ] [ 0 ]
		If Not FileExists ( $SPATH ) Then ContinueLoop
		Local $SAPP = _GETAPPGROUPNAME ( $SPATH )
		Local $SFILENAME = StringRegExpReplace ( $SPATH , "^.*\\" , "" )
		If $MAPPFILES .Exists ( $SAPP ) Then
			$MAPPFILES .Item ( $SAPP ) = $MAPPFILES .Item ( $SAPP ) & ";" & $SPATH
		Else
			$MAPPFILES .Item ( $SAPP ) = $SPATH
		EndIf
		If StringRight ( $SFILENAME , 4 ) = ".exe" Then
			If Not $MPRIMARYEXE .Exists ( $SAPP ) Then
				$MPRIMARYEXE .Item ( $SAPP ) = $SPATH
			Else
				If StringInStr ( $SFILENAME , StringLeft ( $SAPP , 6 ) ) Then
					$MPRIMARYEXE .Item ( $SAPP ) = $SPATH
				EndIf
			EndIf
		EndIf
		Local $SBAKPATH = $SPATH & ".bak"
		If FileExists ( $SBAKPATH ) Then
			Local $SORIGMD5 = StringLower ( StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SBAKPATH , $CALG_MD5 ) ) , 2 ) )
			Local $SLIVEMD5 = StringLower ( StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SPATH , $CALG_MD5 ) ) , 2 ) )
			If $SORIGMD5 = $SLIVEMD5 Then
				$MSTATUS .Item ( $SPATH ) = "Unpatched"
				$MORIG .Item ( $SPATH ) = $SORIGMD5
				$IUNPATCHEDCOUNT += 1
			Else
				$MSTATUS .Item ( $SPATH ) = "Patched"
				$MORIG .Item ( $SPATH ) = $SORIGMD5
				$MPATCHED .Item ( $SPATH ) = $SLIVEMD5
				$IPATCHEDCOUNT += 1
			EndIf
		Else
			Local $SLIVEMD5 = StringLower ( StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SPATH , $CALG_MD5 ) ) , 2 ) )
			$MSTATUS .Item ( $SPATH ) = "Unpatched"
			$MORIG .Item ( $SPATH ) = $SLIVEMD5
			$IUNPATCHEDCOUNT += 1
			$SLIVEMD5 = ""
		EndIf
		If Mod ( $I , 10 ) = 0 Then
			PROGRESSWRITE ( 50 + Round ( ( $I + 1 ) / $ITOTAL * 50 ) )
			_SHOWSTATUSSCREEN ( "patching" , "Hashing: " & $SFILENAME )
		EndIf
	Next
	For $SAPP In $MAPPFILES .Keys ( )
		Local $SEXE = ""
		Local $SFIRSTFILE = $MAPPFILES .Item ( $SAPP )
		Local $ISEPIDX = StringInStr ( $SFIRSTFILE , ";" )
		If $ISEPIDX > 0 Then $SFIRSTFILE = StringLeft ( $SFIRSTFILE , $ISEPIDX + 4294967295 )
		Local $SAPPROOTFOREXE = StringRegExpReplace ( $SFIRSTFILE , "(?i)^(.+\\Adobe\\[^\\]+\\).*$" , "$1" )
		If $SAPPROOTFOREXE <> $SFIRSTFILE And FileExists ( $SAPPROOTFOREXE ) Then
			$SEXE = _FINDLAUNCHEREXE ( $SAPPROOTFOREXE , $SAPP )
		EndIf
		If $SEXE = "" Or Not FileExists ( $SEXE ) Then
			If $MPRIMARYEXE .Exists ( $SAPP ) Then
				$SEXE = $MPRIMARYEXE .Item ( $SAPP )
			EndIf
		EndIf
		If $SEXE <> "" And FileExists ( $SEXE ) Then
			Local $SVER = FileGetVersion ( $SEXE )
			If @error Or $SVER = "" Then $SVER = FileGetVersion ( $SEXE , $FV_PRODUCTVERSION )
			If $SVER = "" Then $SVER = "unknown"
			$MAPPVER .Item ( $SAPP ) = "v" & $SVER
		Else
			$MAPPVER .Item ( $SAPP ) = "vunknown"
		EndIf
	Next
	For $SAPP In $MAPPFILES .Keys ( )
		Local $SFIRSTFILE = $MAPPFILES .Item ( $SAPP )
		Local $ISEPIDX = StringInStr ( $SFIRSTFILE , ";" )
		If $ISEPIDX > 0 Then $SFIRSTFILE = StringLeft ( $SFIRSTFILE , $ISEPIDX + 4294967295 )
		Local $SAPPROOT = StringRegExpReplace ( $SFIRSTFILE , "(?i)^(.+\\Adobe\\[^\\]+\\).*$" , "$1" )
		If $SAPPROOT <> $SFIRSTFILE And FileExists ( $SAPPROOT ) Then
			$MWT .Item ( $SAPP ) = _HASWINTRUSTDLL ( $SAPPROOT ) ? "1" : "0"
		Else
			$MWT .Item ( $SAPP ) = "0"
		EndIf
	Next
	If $BWESTARTEDCRYPT Then
		_CRYPT_SHUTDOWN ( )
		$G_BCRYPTACTIVE = False
	EndIf
	_WRITESECTIONFROMMAP ( "Patch_Status" , $MSTATUS )
	_WRITESECTIONFROMMAP ( "MD5_Original" , $MORIG )
	_WRITESECTIONFROMMAP ( "MD5_Patched" , $MPATCHED )
	_WRITESECTIONFROMMAP ( "App_File" , $MAPPFILES )
	_WRITESECTIONFROMMAP ( "App_Version" , $MAPPVER )
	_WRITESECTIONFROMMAP ( "WinTrust_Local" , $MWT )
	IniWrite ( $PATCHSTATESINI , "Info" , "GenPVersion" , $G_VERSION )
	IniWrite ( $PATCHSTATESINI , "Info" , "ConfigVersion" , $CONFIGVERVAR )
	IniWrite ( $PATCHSTATESINI , "Info" , "Created" , _NOWCALC ( ) )
	IniWrite ( $PATCHSTATESINI , "Info" , "Origin" , "create-new" )
	Local $SSETUPTS = @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC
	IniWrite ( $PATCHSTATESINI , "Info" , "CreatedNew" , "1" )
	IniWrite ( $PATCHSTATESINI , "Info" , "CreatedNewDate" , $SSETUPTS )
	IniWrite ( $PATCHSTATESINI , "Info" , "ReconcileUsed" , "0" )
	IniWrite ( $PATCHSTATESINI , "Info" , "ReconcileUsedDate" , "" )
	IniWrite ( $SINIPATH , "Options" , "CreatedNew" , "1" )
	IniWrite ( $SINIPATH , "Options" , "CreatedNewDate" , $SSETUPTS )
	IniWrite ( $SINIPATH , "Options" , "ReconcileUsed" , "0" )
	IniWrite ( $SINIPATH , "Options" , "ReconcileUsedDate" , "" )
	RegWrite ( "HKEY_LOCAL_MACHINE\SOFTWARE\Wow6432Node\Adobe\Licensing\UserSpecificLicensing" , "Enabled" , "REG_SZ" , "0" )
	_RECORDDEVOVERRIDESTATETOLEDGER ( )
	_MAINTAININISALPHEBETICALWITHSPACING ( $PATCHSTATESINI )
	PROGRESSWRITE ( 0 )
	_SUBPROGRESSWRITE ( 0 )
	If $G_IDOPTIONSPROGRESS > 0 Then
		GUICtrlSendMsg ( $G_IDOPTIONSPROGRESS , 1034 , 0 , 0 )
		GUICtrlSetState ( $G_IDOPTIONSPROGRESS , $GUI_HIDE )
	EndIf
	_SHOWSTATUSSCREEN ( "complete" , $MYDEFPATH )
	Sleep ( 1500 )
	$G_BSTATUSSCREENREADY = False
	Local $SSUMMARY = "patch_states.ini built - auto-patch starting." & @CRLF & @CRLF & "App groups:        " & $MAPPFILES .Count & @CRLF & "Files found:       " & $ITOTAL & @CRLF & "Restored:          " & $IRESTORED & @CRLF & ( $IRESTOREFAILED > 0 ? "Restore failed:    " & $IRESTOREFAILED & " (file(s) in use, detected as patched)" & @CRLF : "" ) & @CRLF & "Switching to Main tab - auto-patch begins shortly."
	LOGWRITE ( 1 , "Create new patch_states.ini complete: " & $ITOTAL & " indexed (" & $IPATCHEDCOUNT & " patched, " & $IUNPATCHEDCOUNT & " unpatched)." )
	MEMOWRITE ( @CRLF & $SSUMMARY )
	_MONOINFOBOX ( "patch_states.ini created" , $SSUMMARY , 15 )
	If $IDOPTIONSREMINDER > 0 Then
		GUICtrlSetData ( $IDOPTIONSREMINDER , "Changes will not take effect until saved" )
		GUICtrlSetState ( $IDOPTIONSREMINDER , $GUI_HIDE )
	EndIf
	If $IDBTNSAVEOPTIONS > 0 Then GUICtrlSetState ( $IDBTNSAVEOPTIONS , $GUI_DISABLE )
	$G_BSEARCHCOMPLETED = True
	$FFILESLISTED = 1
	GUICtrlSetState ( $IDLISTVIEW , $GUI_ENABLE )
	FILLLISTVIEWWITHFILES ( )
	_SYNCWINTRUSTFROMDISK ( )
	_VERIFYLISTEDFILES ( True )
	Local $IKEPT = _APPLYMODIFIEDFILTER ( )
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , 0 )
	If $IKEPT = 0 Then
		$G_BISPATCHING = False
		_SHOWEMPTYMODIFIEDNOTICE ( )
		_RESTOREPOSTOPUI ( )
		UPDATEUISTATE ( )
	Else
		UPDATEUISTATE ( )
		MEMOWRITE ( @CRLF & $IKEPT & " file(s) ready - auto-patching to finalise the install..." )
		$G_BAUTOPATCHPENDING = True
	EndIf
EndFunc
Func _MAINTAININISALPHEBETICALWITHSPACING ( $SINIPATH )
	If Not FileExists ( $SINIPATH ) Then Return
	Local $AORDER [ 7 ] = [ "App_Version" , "App_File" , "Patch_Status" , "MD5_Original" , "MD5_Patched" , "WinTrust_Local" , "Info" ]
	Local $AALLSECTIONS = IniReadSectionNames ( $SINIPATH )
	If @error Or Not IsArray ( $AALLSECTIONS ) Then Return
	Local $MKNOWN = ObjCreate ( "Scripting.Dictionary" )
	For $I = 0 To UBound ( $AORDER ) + 4294967295
		$MKNOWN .Item ( StringLower ( $AORDER [ $I ] ) ) = 1
	Next
	Local $AFINAL [ 0 ]
	For $I = 0 To UBound ( $AORDER ) + 4294967295
		_ARRAYADD ( $AFINAL , $AORDER [ $I ] )
	Next
	For $K = 1 To $AALLSECTIONS [ 0 ]
		If Not $MKNOWN .Exists ( StringLower ( $AALLSECTIONS [ $K ] ) ) Then
			_ARRAYADD ( $AFINAL , $AALLSECTIONS [ $K ] )
		EndIf
	Next
	Local $SOUT = "" , $BFIRSTWRITTEN = False
	For $I = 0 To UBound ( $AFINAL ) + 4294967295
		Local $SSECTION = $AFINAL [ $I ]
		Local $APAIRS = IniReadSection ( $SINIPATH , $SSECTION )
		If @error Or Not IsArray ( $APAIRS ) Then ContinueLoop
		If $APAIRS [ 0 ] [ 0 ] = 0 Then ContinueLoop
		Local $ASORTABLE [ $APAIRS [ 0 ] [ 0 ] ] [ 2 ]
		For $K = 1 To $APAIRS [ 0 ] [ 0 ]
			$ASORTABLE [ $K + 4294967295 ] [ 0 ] = $APAIRS [ $K ] [ 0 ]
			$ASORTABLE [ $K + 4294967295 ] [ 1 ] = $APAIRS [ $K ] [ 1 ]
		Next
		_ARRAYSORT ( $ASORTABLE , 0 , 0 , 0 , 0 )
		If $BFIRSTWRITTEN Then $SOUT &= @CRLF
		$SOUT &= "[" & $SSECTION & "]" & @CRLF
		For $K = 0 To UBound ( $ASORTABLE ) + 4294967295
			$SOUT &= $ASORTABLE [ $K ] [ 0 ] & "=" & $ASORTABLE [ $K ] [ 1 ] & @CRLF
		Next
		$BFIRSTWRITTEN = True
	Next
	Local $HFILE = FileOpen ( $SINIPATH , $FO_OVERWRITE )
	If $HFILE <> + 4294967295 Then
		FileWrite ( $HFILE , $SOUT )
		FileClose ( $HFILE )
	EndIf
EndFunc
Func _WRITESECTIONFROMMAP ( $SSECTION , $MMAP )
	If $MMAP .Count = 0 Then Return
	Local $AOUT [ $MMAP .Count + 1 ] [ 2 ]
	$AOUT [ 0 ] [ 0 ] = $MMAP .Count
	$AOUT [ 0 ] [ 1 ] = ""
	Local $I = 1
	For $SKEY In $MMAP .Keys
		$AOUT [ $I ] [ 0 ] = $SKEY
		$AOUT [ $I ] [ 1 ] = $MMAP .Item ( $SKEY )
		$I += 1
	Next
	IniWriteSection ( $PATCHSTATESINI , $SSECTION , $AOUT )
EndFunc
Func _CLEANORPHANBAKS ( ByRef $ARESTOREDPATHS )
	Local $IREMOVED = 0
	If UBound ( $ARESTOREDPATHS ) > 0 Then
		Local $MDIRS = ObjCreate ( "Scripting.Dictionary" )
		For $I = 0 To UBound ( $ARESTOREDPATHS ) + 4294967295
			Local $SPATH = $ARESTOREDPATHS [ $I ]
			Local $ISLASH = StringInStr ( $SPATH , "\" , 0 , + 4294967295 )
			If $ISLASH > 0 Then
				Local $SDIR = StringLeft ( $SPATH , $ISLASH + 4294967295 )
				If Not $MDIRS .Exists ( $SDIR ) Then $MDIRS .Item ( $SDIR ) = 1
			EndIf
		Next
		For $SDIR In $MDIRS .Keys
			Local $HFIND = FileFindFirstFile ( $SDIR & "\*.bak" )
			If $HFIND = + 4294967295 Then ContinueLoop
			While 1
				Local $SNAME = FileFindNextFile ( $HFIND )
				If @error Then ExitLoop
				Local $SBAK = $SDIR & "\" & $SNAME
				If StringInStr ( FileGetAttrib ( $SBAK ) , "D" ) Then ContinueLoop
				Local $SSIBLING = StringTrimRight ( $SBAK , 4 )
				If FileExists ( $SSIBLING ) Then ContinueLoop
				If FileDelete ( $SBAK ) Then
					$IREMOVED += 1
					LOGWRITE ( 1 , "Removed orphaned backup (no sibling file present): " & $SBAK )
				EndIf
			WEnd
			FileClose ( $HFIND )
		Next
	EndIf
	Local $IKEPT = 0
	Local $AKEPTNAMES [ 0 ]
	Local $ICOUNT = _GUICTRLLISTVIEW_GETITEMCOUNT ( $G_IDLISTVIEW )
	For $I = 0 To $ICOUNT + 4294967295
		Local $SSTATUS = _GUICTRLLISTVIEW_GETITEMTEXT ( $G_IDLISTVIEW , $I , 2 )
		If $SSTATUS <> "Patched" Then ContinueLoop
		Local $SPATH = _GUICTRLLISTVIEW_GETITEMTEXT ( $G_IDLISTVIEW , $I , 1 )
		If $SPATH = "" Then ContinueLoop
		Local $SNAME = StringLower ( StringRegExpReplace ( $SPATH , "^.*\\" , "" ) )
		If $SNAME = "manifest.json" Then ContinueLoop
		Local $SBAK = $SPATH & ".bak"
		If Not FileExists ( $SBAK ) Then ContinueLoop
		$IKEPT += 1
		ReDim $AKEPTNAMES [ $IKEPT ]
		$AKEPTNAMES [ $IKEPT + 4294967295 ] = $SBAK
	Next
	If $IREMOVED > 0 Then
		LOGWRITE ( 1 , "Cleaned " & $IREMOVED & " orphaned .bak file(s) from restored folder(s)." )
	EndIf
	If $IKEPT > 0 Then
		LOGWRITE ( 1 , "Preserved " & $IKEPT & " .bak file(s) for files still patched:" )
		MEMOWRITE ( @CRLF & "Preserved " & $IKEPT & " backup(s) for files still in use:" )
		For $I = 0 To UBound ( $AKEPTNAMES ) + 4294967295
			LOGWRITE ( 1 , "  - " & $AKEPTNAMES [ $I ] )
			MEMOWRITE ( "  - " & $AKEPTNAMES [ $I ] )
		Next
	EndIf
	Return $IREMOVED
EndFunc
Func _PATCHADOBEUXPCOMPONENT ( $SFILEPATH )
	Local $SFILENAME = StringLower ( StringRegExpReplace ( $SFILEPATH , "^.*\\" , "" ) )
	Local $BISPREMIEREPATH = ( StringInStr ( $SFILEPATH , "Premiere Pro" ) > 0 )
	If $SFILENAME = "manifest.json" Then
		If Not $BISPREMIEREPATH Then
			Return _RESTOREMANIFESTJSONIFBACKUPEXISTS ( $SFILEPATH )
		EndIf
	EndIf
	If $BISPREMIEREPATH And StringRight ( $SFILENAME , 3 ) = ".js" Then Return 0
	Local $HFILE = FileOpen ( $SFILEPATH , 16 )
	If $HFILE = + 4294967295 Then Return 0
	Local $BDATA = FileRead ( $HFILE )
	FileClose ( $HFILE )
	If BinaryLen ( $BDATA ) = 0 Then Return 0
	Local $BISJS = StringRegExp ( $SFILENAME , "(?i)\.js$" )
	Local $BISJSON = StringRegExp ( $SFILENAME , "(?i)\.json$" )
	Local $SDATA = BinaryToString ( $BDATA , 1 )
	Local $IAPPLIED = 0
	Local $IALREADY = 0
	Local $ITOTAL = 0
	If $BISJSON And $BISPREMIEREPATH Then
		$ITOTAL += 1
		Local $SBEFORE = $SDATA
		$SDATA = StringRegExpReplace ( $SDATA , "(?i)""version""\s*:\s*""(\d+)\.([^""]+)""" , """version"": ""99.$2""" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , """version"": ""99." ) Then
			$IALREADY += 1
		EndIf
	EndIf
	If $BISJS Then
		Local $SBEFORE
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringReplace ( $SDATA , "RelationshipProfile" , "XelationshipProfile" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , "XelationshipProfile" ) Then
			$IALREADY += 1
		EndIf
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringRegExpReplace ( $SDATA , "get chicletData\(\)\{(?!return null;)" , "get chicletData(){return null;" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , "get chicletData(){return null;" ) Then
			$IALREADY += 1
		EndIf
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringRegExpReplace ( $SDATA , "get teamTrialChicletData\(\)\{(?!return null;)" , "get teamTrialChicletData(){return null;" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , "get teamTrialChicletData(){return null;" ) Then
			$IALREADY += 1
		EndIf
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringRegExpReplace ( $SDATA , "invokeUpgradePlan\(\)\s*\{(?!\s*return;)" , "invokeUpgradePlan(){return;" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , "invokeUpgradePlan(){return;" ) Then
			$IALREADY += 1
		EndIf
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringRegExpReplace ( $SDATA , "https://workflow(-stage)?\.licenses\.adobe\.com" , "https://0.0.0.0" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , "https://0.0.0.0" ) Then
			$IALREADY += 1
		EndIf
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringReplace ( $SDATA , "ENTITLEMENT_STATUS:{TRIAL:""TRIAL"",SUBSCRIPTION:""SUBSCRIPTION""" , "ENTITLEMENT_STATUS:{TRIAL:""SUBSCRIPTION"",SUBSCRIPTION:""SUBSCRIPTION""" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , "ENTITLEMENT_STATUS:{TRIAL:""SUBSCRIPTION""" ) Then
			$IALREADY += 1
		EndIf
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringReplace ( $SDATA , "setEntitlementStatus(t){e.entitlementStatus=t," , "setEntitlementStatus(t){e.entitlementStatus=""SUBSCRIPTION""," )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , "setEntitlementStatus(t){e.entitlementStatus=""SUBSCRIPTION""," ) Then
			$IALREADY += 1
		EndIf
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringRegExpReplace ( $SDATA , "(appEntitlementStatus:[^']*?)'DENIED'" , "$1'SUBSCRIPTION'" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringRegExp ( $SDATA , "appEntitlementStatus:[^']*?'SUBSCRIPTION'" ) Then
			$IALREADY += 1
		EndIf
		$ITOTAL += 1
		$SBEFORE = $SDATA
		$SDATA = StringReplace ( $SDATA , "return profile ? profile.appEntitlementStatus : ''" , "return profile ? 'SUBSCRIPTION' : ''" )
		If $SDATA <> $SBEFORE Then
			$IAPPLIED += 1
		ElseIf StringInStr ( $SDATA , "return profile ? 'SUBSCRIPTION' : ''" ) Then
			$IALREADY += 1
		EndIf
	EndIf
	If $ITOTAL > 0 Then
	EndIf
	If $IAPPLIED = 0 Then
		If $IALREADY > 0 Then Return 2
		Return 0
	EndIf
	FileSetAttrib ( $SFILEPATH , "-RHS" )
	Local $SBAK = $SFILEPATH & ".bak"
	If FileExists ( $SBAK ) Then
		Local $IBAKVERDICT = _VERIFYBACKUPAGAINSTLEDGER ( $SFILEPATH , $SBAK )
		If $IBAKVERDICT = 1 Then
			FileDelete ( $SFILEPATH )
		Else
			If $IBAKVERDICT = 0 Then
				LOGWRITE ( 1 , ".bak hash mismatched ledger; replacing .bak: " & $SFILENAME )
			EndIf
			FileDelete ( $SBAK )
			FileMove ( $SFILEPATH , $SBAK )
		EndIf
	Else
		FileMove ( $SFILEPATH , $SBAK )
	EndIf
	Local $HWRITE = FileOpen ( $SFILEPATH , 18 )
	If $HWRITE = + 4294967295 Then
		LOGWRITE ( 1 , "UXP patch write failed (access denied?): " & $SFILENAME )
		If FileExists ( $SFILEPATH ) Then FileDelete ( $SFILEPATH )
		If Not FileMove ( $SBAK , $SFILEPATH , $FC_OVERWRITE ) Then
			LOGWRITE ( 1 , "Rollback also failed; original preserved at: " & $SBAK )
		EndIf
		Return 0
	EndIf
	FileWrite ( $HWRITE , Binary ( $SDATA ) )
	FileClose ( $HWRITE )
	Local $SMD5ORIG = "" , $SMD5NEW = ""
	If $G_BCRYPTACTIVE Then
		$SMD5ORIG = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SBAK , $CALG_MD5 ) ) , 2 )
		$SMD5NEW = StringTrimLeft ( String ( _CRYPT_HASHFILE ( $SFILEPATH , $CALG_MD5 ) ) , 2 )
	EndIf
	_QUEUESTATEWRITE ( $SFILEPATH , "" , $SMD5ORIG , $SMD5NEW , "Patched" )
	Return 1
EndFunc
Func _AUTOUNPACKIFRUNTIMEINSTALLER ( $SFILEPATH )
	Local $BISAE = StringRegExp ( $SFILEPATH , "(?i)\\Adobe After Effects [^\\]+\\" )
	Local $BISPPRO = StringRegExp ( $SFILEPATH , "(?i)\\Adobe Premiere Pro [^\\]+\\" )
	If Not ( $BISAE Or $BISPPRO ) Then Return True
	Local $AROOTMATCH = StringRegExp ( $SFILEPATH , "(?i)^(.*?\\Adobe (?:After Effects|Premiere Pro)[^\\]*\\)" , 1 )
	If IsArray ( $AROOTMATCH ) Then
		Local $SROOT = $AROOTMATCH [ 0 ]
		Local $SEXE = ""
		If $BISAE Then
			If FileExists ( $SROOT & "Support Files\AfterFX.exe" ) Then
				$SEXE = $SROOT & "Support Files\AfterFX.exe"
			ElseIf FileExists ( $SROOT & "AfterFX.exe" ) Then
				$SEXE = $SROOT & "AfterFX.exe"
			ElseIf FileExists ( $SROOT & "Support Files\AfterFX (Beta).exe" ) Then
				$SEXE = $SROOT & "Support Files\AfterFX (Beta).exe"
			ElseIf FileExists ( $SROOT & "AfterFX (Beta).exe" ) Then
				$SEXE = $SROOT & "AfterFX (Beta).exe"
			EndIf
		Else
			If FileExists ( $SROOT & "Adobe Premiere Pro.exe" ) Then
				$SEXE = $SROOT & "Adobe Premiere Pro.exe"
			ElseIf FileExists ( $SROOT & "Adobe Premiere Pro (Beta).exe" ) Then
				$SEXE = $SROOT & "Adobe Premiere Pro (Beta).exe"
			EndIf
		EndIf
		If $SEXE <> "" Then
			Local $AVER = _GETAFTERFXVERSION ( $SEXE )
			Local $SEXENAMEONLY = StringRegExpReplace ( $SEXE , "^.*\\" , "" )
			LOGWRITE ( 1 , "Auto-unpack version check: " & $SEXENAMEONLY & " = v" & $AVER [ 0 ] & "." & $AVER [ 1 ] )
			If ( $AVER [ 0 ] = 26 And $AVER [ 1 ] >= 3 ) Or $AVER [ 0 ] > 26 Then
				LOGWRITE ( 1 , "Auto-unpack skipped: app v" & $AVER [ 0 ] & "." & $AVER [ 1 ] & " - not required for v26.3+" )
				Return True
			EndIf
		Else
			LOGWRITE ( 1 , "Auto-unpack version check: could not locate app exe in " & $SROOT & " - defaulting to unpack" )
		EndIf
	EndIf
	If Not FileExists ( $SFILEPATH ) Then
		Return False
	EndIf
	If Not ISUPXPACKED ( $SFILEPATH ) Then
		LOGWRITE ( 1 , "Auto-unpacked failed - file already unpacked; moving on to patching" )
		Return True
	EndIf
	Local $UPXPATH = @ScriptDir & "\upx.exe"
	If Not FileExists ( $UPXPATH ) Then
		FileInstall ( "upx.exe" , $UPXPATH , 1 )
		If Not FileExists ( $UPXPATH ) Then
			LOGWRITE ( 1 , "Auto-unpack failed: upx.exe could not be extracted." )
			Return False
		EndIf
	EndIf
	If Not PATCHUPXHEADER ( $SFILEPATH ) Then
		LOGWRITE ( 1 , "Auto-unpack failed: UPX header patch step failed." )
		Return False
	EndIf
	Local $IRESULT = RunWait ( """" & $UPXPATH & """ -d """ & $SFILEPATH & """" , "" , @SW_HIDE )
	If $IRESULT = 0 Then
		If FileExists ( $SFILEPATH & ".bak" ) Then FileDelete ( $SFILEPATH & ".bak" )
		LOGWRITE ( 1 , "Auto-unpack succeeded - file unpacked; moving on to patching" )
		Return True
	ElseIf $IRESULT = 2 Then
		If FileExists ( $SFILEPATH & ".bak" ) Then FileDelete ( $SFILEPATH & ".bak" )
		LOGWRITE ( 1 , "Auto-unpacked failed - file already unpacked; moving on to patching" )
		Return True
	Else
		LOGWRITE ( 1 , "Critical Error - UPX failed with code " & $IRESULT )
		If FileExists ( $SFILEPATH & ".bak" ) Then
			FileCopy ( $SFILEPATH & ".bak" , $SFILEPATH , 1 )
			FileDelete ( $SFILEPATH & ".bak" )
		EndIf
		Return False
	EndIf
EndFunc
Func _LISTVIEW_LEFTCLICK ( $HLISTVIEW , $LPARAM )
	Local $TINFO = DllStructCreate ( $TAGNMITEMACTIVATE , $LPARAM )
	Local $IINDEX = DllStructGetData ( $TINFO , "Index" )
	If $IINDEX <> + 4294967295 Then
		Local $IX = DllStructGetData ( $TINFO , "X" )
		Local $AICONRECT = _GUICTRLLISTVIEW_GETITEMRECT ( $HLISTVIEW , $IINDEX , 1 )
		If $IX < $AICONRECT [ 0 ] And $IX >= 5 Then
			Return 0
		Else
			Local $AHIT
			$AHIT = _GUICTRLLISTVIEW_HITTEST ( $G_IDLISTVIEW )
			If $AHIT [ 0 ] <> + 4294967295 Then
				Local $GROUPIDOFHITITEM = _GUICTRLLISTVIEW_GETITEMGROUPID ( $IDLISTVIEW , $AHIT [ 0 ] )
				If _GUICTRLLISTVIEW_GETITEMCHECKED ( $G_IDLISTVIEW , $AHIT [ 0 ] ) = 1 Then
					For $I = 0 To _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) + 4294967295
						If _GUICTRLLISTVIEW_GETITEMGROUPID ( $IDLISTVIEW , $I ) = $GROUPIDOFHITITEM Then
							_GUICTRLLISTVIEW_SETITEMCHECKED ( $G_IDLISTVIEW , $I , 0 )
						EndIf
					Next
				Else
					For $I = 0 To _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW ) + 4294967295
						If _GUICTRLLISTVIEW_GETITEMGROUPID ( $IDLISTVIEW , $I ) = $GROUPIDOFHITITEM Then
							_GUICTRLLISTVIEW_SETITEMCHECKED ( $G_IDLISTVIEW , $I , 1 )
						EndIf
					Next
				EndIf
			EndIf
		EndIf
	EndIf
EndFunc
Func _LISTVIEW_RIGHTCLICK ( )
	Local $AHIT
	$AHIT = _GUICTRLLISTVIEW_HITTEST ( $G_IDLISTVIEW )
	If $AHIT [ 0 ] <> + 4294967295 Then
		If _GUICTRLLISTVIEW_GETITEMCHECKED ( $G_IDLISTVIEW , $AHIT [ 0 ] ) = 1 Then
			_GUICTRLLISTVIEW_SETITEMCHECKED ( $G_IDLISTVIEW , $AHIT [ 0 ] , 0 )
		Else
			_GUICTRLLISTVIEW_SETITEMCHECKED ( $G_IDLISTVIEW , $AHIT [ 0 ] , 1 )
		EndIf
	EndIf
EndFunc
Func _GETAPPGROUPNAME ( $SFILEPATH )
	Local $SLOWER = StringLower ( $SFILEPATH )
	If StringInStr ( $SLOWER , "\acrobat dc\" ) Or StringInStr ( $SLOWER , "\adobe acrobat\" ) Or StringInStr ( $SLOWER , "acrotray" ) Or StringInStr ( $SLOWER , "acrodistdll" ) Or StringInStr ( $SLOWER , "acrobat.dll" ) Or StringInStr ( $SLOWER , "_wf_acro" ) Or StringInStr ( $SLOWER , "\acrocef\" ) Then
		Return "Acrobat"
	EndIf
	If StringInStr ( $SLOWER , "\elements 2026 organizer\" ) Or StringInStr ( $SLOWER , "photoshopelementsorganizer" ) Then
		Return "Elements 2026 Organizer"
	EndIf
	If StringInStr ( $SLOWER , "com.adobe.ccx.start" ) Then
		If StringInStr ( $SLOWER , "\common files\adobe\uxp\extensions\" ) Or StringInStr ( $SLOWER , "\adobe\acc\" ) Then
			Return "Creative Cloud"
		EndIf
	EndIf
	If StringInStr ( $SLOWER , "\common files\adobe\" ) Then
		If StringInStr ( $SLOWER , "appspanel" ) Or StringInStr ( $SLOWER , "containerbl" ) Or StringInStr ( $SLOWER , "adobe desktop service" ) Or StringInStr ( $SLOWER , "hdpim" ) Or ( StringInStr ( $SLOWER , "adobe_licensing_wf" ) And Not StringInStr ( $SLOWER , "_acro" ) ) Or StringInStr ( $SLOWER , "adobecollabsync" ) Then
			Return "Creative Cloud"
		EndIf
	EndIf
	Local $IMARK = StringInStr ( $SFILEPATH , "\Adobe\" )
	If $IMARK > 0 Then
		Local $SREST = StringMid ( $SFILEPATH , $IMARK + 7 )
		Local $ISLASH = StringInStr ( $SREST , "\" )
		Local $SAPPFOLDER = ( $ISLASH > 0 ) ? StringLeft ( $SREST , $ISLASH + 4294967295 ) : $SREST
		If StringLeft ( $SAPPFOLDER , 6 ) = "Adobe " Then $SAPPFOLDER = StringTrimLeft ( $SAPPFOLDER , 6 )
		If $SAPPFOLDER <> "" Then Return _NORMALISEAPPGROUPNAME ( $SAPPFOLDER , $SFILEPATH )
	EndIf
	Return "Other"
EndFunc
Func _NORMALISEAPPGROUPNAME ( $SAPPFOLDER , $SFILEPATH )
	If StringRegExp ( $SAPPFOLDER , "\d{4}" ) Then Return $SAPPFOLDER
	Local $SBASE = $SAPPFOLDER
	Local $BISBETA = False
	Local $SEXPSUFFIX = "(Beta)"
	If StringInStr ( $SBASE , "(Beta)" ) Then
		$SBASE = StringStripWS ( StringReplace ( $SBASE , "(Beta)" , "" ) , 3 )
		$BISBETA = True
	ElseIf StringRegExp ( $SBASE , "(?i)\sBeta$" ) Then
		$SBASE = StringRegExpReplace ( $SBASE , "(?i)\sBeta$" , "" )
		$BISBETA = True
	EndIf
	If Not $BISBETA Then Return $SAPPFOLDER
	Local $IMARK = StringInStr ( $SFILEPATH , "\Adobe\" )
	If $IMARK <= 0 Then Return $SAPPFOLDER
	Local $SADOBEROOT = StringLeft ( $SFILEPATH , $IMARK + 6 )
	Local $SYEAR = ""
	Local $HSEARCH = FileFindFirstFile ( $SADOBEROOT & "*" )
	If $HSEARCH <> + 4294967295 Then
		While 1
			Local $SSIBLING = FileFindNextFile ( $HSEARCH )
			If @error Then ExitLoop
			Local $SSIB = $SSIBLING
			If StringLeft ( $SSIB , 6 ) = "Adobe " Then $SSIB = StringTrimLeft ( $SSIB , 6 )
			If StringLeft ( $SSIB , StringLen ( $SBASE ) ) = $SBASE Then
				Local $AMATCH = StringRegExp ( $SSIB , "(\d{4})" , 1 )
				If Not @error Then
					$SYEAR = $AMATCH [ 0 ]
					ExitLoop
				EndIf
			EndIf
		WEnd
		FileClose ( $HSEARCH )
	EndIf
	If $SYEAR = "" Then Return $SAPPFOLDER
	Return $SBASE & " " & $SYEAR & " " & $SEXPSUFFIX
EndFunc
Func _ASSIGN_GROUPS_TO_FOUND_FILES ( )
	Local $MYLISTITEMCOUNT = _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW )
	Local $ITEMFROMLIST , $SGROUPNAME
	Local $AGROUPS [ 0 ]
	Local $IGROUPID = 1
	ReDim $G_AGROUPIDS [ 0 ]
	Local $MCOUNT = ObjCreate ( "Scripting.Dictionary" )
	Local $MEXE = ObjCreate ( "Scripting.Dictionary" )
	Local $MWT = ObjCreate ( "Scripting.Dictionary" )
	Local $MAPPROOT = ObjCreate ( "Scripting.Dictionary" )
	For $I = 0 To $MYLISTITEMCOUNT + 4294967295
		$ITEMFROMLIST = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
		$SGROUPNAME = _GETAPPGROUPNAME ( $ITEMFROMLIST )
		If $SGROUPNAME = "" Then $SGROUPNAME = "Other"
		If $MCOUNT .Exists ( $SGROUPNAME ) Then
			$MCOUNT .Item ( $SGROUPNAME ) = $MCOUNT .Item ( $SGROUPNAME ) + 1
		Else
			$MCOUNT .Item ( $SGROUPNAME ) = 1
		EndIf
		If StringRight ( StringLower ( $ITEMFROMLIST ) , 4 ) = ".exe" Then
			If Not $MEXE .Exists ( $SGROUPNAME ) Then
				$MEXE .Item ( $SGROUPNAME ) = $ITEMFROMLIST
			Else
				Local $SCUR = StringLower ( StringRegExpReplace ( $MEXE .Item ( $SGROUPNAME ) , "^.*\\" , "" ) )
				Local $SNEW = StringLower ( StringRegExpReplace ( $ITEMFROMLIST , "^.*\\" , "" ) )
				Local $SAPPL = StringLower ( $SGROUPNAME )
				If StringInStr ( $SAPPL , StringTrimRight ( $SNEW , 4 ) ) And Not StringInStr ( $SAPPL , StringTrimRight ( $SCUR , 4 ) ) Then
					$MEXE .Item ( $SGROUPNAME ) = $ITEMFROMLIST
				EndIf
			EndIf
		EndIf
		If Not $MWT .Exists ( $SGROUPNAME ) Then
			Local $SFOLDER = StringRegExpReplace ( $ITEMFROMLIST , "\\[^\\]+$" , "" )
			If FileExists ( $SFOLDER & "\wintrust.dll" ) Then $MWT .Item ( $SGROUPNAME ) = 1
		EndIf
		If Not $MAPPROOT .Exists ( $SGROUPNAME ) Then
			Local $IMARK = StringInStr ( $ITEMFROMLIST , "\Adobe\" )
			If $IMARK > 0 Then
				Local $SAFTER = StringMid ( $ITEMFROMLIST , $IMARK + 7 )
				Local $ISLASH = StringInStr ( $SAFTER , "\" )
				If $ISLASH > 0 Then
					$MAPPROOT .Item ( $SGROUPNAME ) = StringLeft ( $ITEMFROMLIST , $IMARK + 6 + $ISLASH )
				EndIf
			EndIf
		EndIf
	Next
	For $I = 0 To $MYLISTITEMCOUNT + 4294967295
		$ITEMFROMLIST = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
		$SGROUPNAME = _GETAPPGROUPNAME ( $ITEMFROMLIST )
		If $SGROUPNAME = "" Then $SGROUPNAME = "Other"
		Local $IGROUPINDEX = _ARRAYSEARCH ( $AGROUPS , $SGROUPNAME )
		If $IGROUPINDEX = + 4294967295 Then
			Local $SHEADER = $SGROUPNAME
			If $MWT .Exists ( $SGROUPNAME ) Then $SHEADER = "[WT] " & $SHEADER
			Local $SVEREXE = ""
			If $MEXE .Exists ( $SGROUPNAME ) Then $SVEREXE = $MEXE .Item ( $SGROUPNAME )
			If $SVEREXE = "" And $MAPPROOT .Exists ( $SGROUPNAME ) Then
				$SVEREXE = _FINDLAUNCHEREXE ( $MAPPROOT .Item ( $SGROUPNAME ) , $SGROUPNAME )
			EndIf
			If $SVEREXE <> "" Then
				Local $SVER = FileGetVersion ( $SVEREXE )
				If @error Or $SVER = "" Then $SVER = FileGetVersion ( $SVEREXE , $FV_PRODUCTVERSION )
				If $SVER <> "" Then $SHEADER &= " (v" & $SVER & ")"
			EndIf
			Local $ICOUNT = $MCOUNT .Item ( $SGROUPNAME )
			$SHEADER &= " (" & $ICOUNT & " file" & ( ( $ICOUNT = 1 ) ? "" : "s" ) & ")"
			_ARRAYADD ( $AGROUPS , $SGROUPNAME )
			_GUICTRLLISTVIEW_INSERTGROUP ( $IDLISTVIEW , $I , $IGROUPID , "" , 1 )
			_GUICTRLLISTVIEW_SETITEMGROUPID ( $IDLISTVIEW , $I , $IGROUPID )
			_GUICTRLLISTVIEW_SETGROUPINFO ( $IDLISTVIEW , $IGROUPID , $SHEADER , 1 , $LVGS_COLLAPSIBLE )
			_ARRAYADD ( $G_AGROUPIDS , $IGROUPID )
			$IGROUPID += 1
		Else
			_GUICTRLLISTVIEW_SETITEMGROUPID ( $IDLISTVIEW , $I , $IGROUPINDEX + 1 )
		EndIf
	Next
EndFunc
Func _FINDLAUNCHEREXE ( $SAPPROOT , $SGROUPNAME )
	If Not FileExists ( $SAPPROOT ) Then Return ""
	Local $SBASE = StringRegExpReplace ( $SGROUPNAME , "\s*\d{4}" , "" )
	$SBASE = StringRegExpReplace ( $SBASE , "\s*\(Beta\)" , "" )
	$SBASE = StringStripWS ( $SBASE , 3 )
	Local $ALAUNCHERS [ 24 ] [ 2 ] = [ [ "Acrobat" , "Acrobat.exe" ] , [ "After Effects" , "AfterFX.exe" ] , [ "Animate" , "Animate.exe" ] , [ "Audition" , "Adobe Audition.exe" ] , [ "Bridge" , "Adobe Bridge.exe" ] , [ "Character Animator" , "Character Animator.exe" ] , [ "Dimension" , "Adobe Dimension.exe" ] , [ "Dreamweaver" , "Dreamweaver.exe" ] , [ "Elements 2026 Organizer" , "PhotoshopElementsOrganizer.exe" ] , [ "Illustrator" , "Illustrator.exe" ] , [ "InCopy" , "InCopy.exe" ] , [ "InDesign" , "InDesign.exe" ] , [ "Lightroom Classic" , "Lightroom.exe" ] , [ "Lightroom" , "lightroom.exe" ] , [ "Media Encoder" , "Adobe Media Encoder.exe" ] , [ "Photoshop Elements 2026" , "PhotoshopElementsEditor.exe" ] , [ "Photoshop" , "Photoshop.exe" ] , [ "Premiere Elements 2026" , "PremiereElementsEditor.exe" ] , [ "Premiere Pro" , "Adobe Premiere Pro.exe" ] , [ "Substance 3D Designer" , "Adobe Substance 3D Designer.exe" ] , [ "Substance 3D Modeler" , "Adobe Substance 3D Modeler.exe" ] , [ "Substance 3D Painter" , "Adobe Substance 3D Painter.exe" ] , [ "Substance 3D Sampler" , "Adobe Substance 3D Sampler.exe" ] , [ "Substance 3D Stager" , "Adobe Substance 3D Stager.exe" ] ]
	If $SBASE = "Creative Cloud" Then
		Local $ACCCANDIDATES [ 3 ]
		$ACCCANDIDATES [ 0 ] = EnvGet ( "ProgramFiles(x86)" ) & "\Adobe\Adobe Creative Cloud\ACC\Creative Cloud.exe"
		$ACCCANDIDATES [ 1 ] = EnvGet ( "ProgramFiles" ) & "\Adobe\Adobe Creative Cloud\ACC\Creative Cloud.exe"
		Local $SCCINSTALL = RegRead ( "HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Adobe\Adobe Application Manager\ACC" , "InstallLocation" )
		If Not @error And $SCCINSTALL <> "" Then
			$ACCCANDIDATES [ 2 ] = StringRegExpReplace ( $SCCINSTALL , "\\$" , "" ) & "\ACC\Creative Cloud.exe"
		EndIf
		For $SCCEXE In $ACCCANDIDATES
			If $SCCEXE <> "" And FileExists ( $SCCEXE ) Then Return $SCCEXE
		Next
	EndIf
	Local $AROOTS [ 3 ] = [ $SAPPROOT , $SAPPROOT & "Support Files\" , $SAPPROOT & "Elements Home\" ]
	If StringInStr ( $SBASE , "Photoshop Elements" ) Or StringInStr ( $SBASE , "Premiere Elements" ) Then
		Local $SSTEM = StringInStr ( $SBASE , "Photoshop" ) ? "Adobe Photoshop Elements" : "Adobe Premiere Elements"
		Local $SHOME = $SAPPROOT & "Elements Home\"
		If FileExists ( $SHOME ) Then
			Local $HFIND = FileFindFirstFile ( $SHOME & $SSTEM & " *.exe" )
			If $HFIND <> + 4294967295 Then
				Local $SFOUND = FileFindNextFile ( $HFIND )
				FileClose ( $HFIND )
				If $SFOUND <> "" Then Return $SHOME & $SFOUND
			EndIf
		EndIf
	EndIf
	For $I = 0 To UBound ( $ALAUNCHERS ) + 4294967295
		If StringInStr ( $SBASE , $ALAUNCHERS [ $I ] [ 0 ] ) Then
			Local $SBETANAME = StringRegExpReplace ( $ALAUNCHERS [ $I ] [ 1 ] , "\.exe$" , " (Beta).exe" )
			For $SROOT In $AROOTS
				If FileExists ( $SROOT & $ALAUNCHERS [ $I ] [ 1 ] ) Then Return $SROOT & $ALAUNCHERS [ $I ] [ 1 ]
				If FileExists ( $SROOT & $SBETANAME ) Then Return $SROOT & $SBETANAME
			Next
		EndIf
	Next
	For $SROOT In $AROOTS
		If Not FileExists ( $SROOT ) Then ContinueLoop
		Local $HFIND = FileFindFirstFile ( $SROOT & "*.exe" )
		If $HFIND = + 4294967295 Then ContinueLoop
		While 1
			Local $SEXE = FileFindNextFile ( $HFIND )
			If @error Then ExitLoop
			If StringRegExp ( $SEXE , "(?i)unins|setup|helper|worker|service|crashreporter|updater" ) Then ContinueLoop
			FileClose ( $HFIND )
			Return $SROOT & $SEXE
		WEnd
		FileClose ( $HFIND )
	Next
	Return ""
EndFunc
Func _LAUNCHAPP ( $SEXE )
	If Not FileExists ( $SEXE ) Then Return 0
	EnvSet ( "DISABLE_AAM_AUTHENTICATION" , "1" )
	EnvSet ( "ADOBE_AAM_OVERRIDE" , "1" )
	EnvSet ( "AAM_GLOBAL_STATUS" , "OFFLINE" )
	EnvSet ( "AAM_ENV_PRODUCT_STATUS" , "LICENSED" )
	Local $SDIR = StringLeft ( $SEXE , StringInStr ( $SEXE , "\" , 0 , + 4294967295 ) + 4294967295 )
	Local $IPID = Run ( """" & $SEXE & """" , $SDIR )
	EnvSet ( "DISABLE_AAM_AUTHENTICATION" , "" )
	EnvSet ( "ADOBE_AAM_OVERRIDE" , "" )
	EnvSet ( "AAM_GLOBAL_STATUS" , "" )
	EnvSet ( "AAM_ENV_PRODUCT_STATUS" , "" )
	Return $IPID
EndFunc
Func _CREATENEWWASRUN ( )
	If Not FileExists ( $PATCHSTATESINI ) Or Not FileExists ( $SINIPATH ) Then Return False
	If IniRead ( $PATCHSTATESINI , "Info" , "CreatedNew" , "0" ) <> "1" Then Return False
	If IniRead ( $SINIPATH , "Options" , "CreatedNew" , "0" ) <> "1" Then Return False
	Local $SPSIDATE = IniRead ( $PATCHSTATESINI , "Info" , "CreatedNewDate" , "" )
	Local $SCFGDATE = IniRead ( $SINIPATH , "Options" , "CreatedNewDate" , "" )
	Return ( $SPSIDATE <> "" And $SPSIDATE = $SCFGDATE )
EndFunc
Func _RECONCILEWASRUN ( )
	If Not FileExists ( $PATCHSTATESINI ) Or Not FileExists ( $SINIPATH ) Then Return False
	If IniRead ( $PATCHSTATESINI , "Info" , "ReconcileUsed" , "0" ) <> "1" Then Return False
	If IniRead ( $SINIPATH , "Options" , "ReconcileUsed" , "0" ) <> "1" Then Return False
	Local $SPSIDATE = IniRead ( $PATCHSTATESINI , "Info" , "ReconcileUsedDate" , "" )
	Local $SCFGDATE = IniRead ( $SINIPATH , "Options" , "ReconcileUsedDate" , "" )
	Return ( $SPSIDATE <> "" And $SPSIDATE = $SCFGDATE )
EndFunc
Func _PATCHSTATESSETUPDONE ( )
	Return _CREATENEWWASRUN ( ) Or _RECONCILEWASRUN ( )
EndFunc
Func _DISCOVERADOBEAPPS ( )
	Local $AAPPS [ 0 ] [ 2 ]
	Local $MSEEN = ObjCreate ( "Scripting.Dictionary" )
	If Not FileExists ( $PATCHSTATESINI ) Then
		LOGWRITE ( 1 , "AppsBar: patch_states.ini not found - run 'Create new patch_states.ini' first to enable the launch toolbar." )
		Return $AAPPS
	EndIf
	Local $ASEC = IniReadSection ( $PATCHSTATESINI , "App_File" )
	If Not @error Then
		For $R = 1 To $ASEC [ 0 ] [ 0 ]
			Local $SGROUP = $ASEC [ $R ] [ 0 ]
			Local $SLIST = $ASEC [ $R ] [ 1 ]
			If $SGROUP = "" Or $SGROUP = "Other" Or $SGROUP = "Creative Cloud" Then ContinueLoop
			If $MSEEN .Exists ( $SGROUP ) Then ContinueLoop
			Local $SFIRST = $SLIST
			Local $ISEP = StringInStr ( $SFIRST , ";" )
			If $ISEP > 0 Then $SFIRST = StringLeft ( $SFIRST , $ISEP + 4294967295 )
			Local $SEXE = _APPSBAR_RESOLVEEXE ( $SFIRST , $SGROUP )
			If $SEXE = "" Then ContinueLoop
			$MSEEN .Item ( $SGROUP ) = 1
			_APPSBAR_ADDAPP ( $AAPPS , $SGROUP , $SEXE )
		Next
	EndIf
	Return $AAPPS
EndFunc
Func _APPSBAR_RESOLVEEXE ( $SFILEPATH , $SGROUP )
	Local $SAPPROOT = StringRegExpReplace ( $SFILEPATH , "(?i)^(.+\\Adobe\\[^\\]+\\).*$" , "$1" )
	If $SAPPROOT = $SFILEPATH Then Return ""
	Local $SEXE = _FINDLAUNCHEREXE ( $SAPPROOT , $SGROUP )
	If $SEXE = "" Or Not FileExists ( $SEXE ) Then Return ""
	Return $SEXE
EndFunc
Func _APPSBAR_ADDAPP ( ByRef $AAPPS , $SGROUP , $SEXE )
	Local $IN = UBound ( $AAPPS )
	ReDim $AAPPS [ $IN + 1 ] [ 2 ]
	$AAPPS [ $IN ] [ 0 ] = $SGROUP
	$AAPPS [ $IN ] [ 1 ] = $SEXE
EndFunc
Func _APPSHORTCODE ( $SGROUP )
	If StringInStr ( $SGROUP , "Photoshop Elements" ) Then Return "PSE"
	If StringInStr ( $SGROUP , "Premiere Elements" ) Then Return "PRE"
	If StringInStr ( $SGROUP , "Photoshop" ) Then Return "Ps"
	If StringInStr ( $SGROUP , "Illustrator" ) Then Return "Ai"
	If StringInStr ( $SGROUP , "After Effects" ) Then Return "Ae"
	If StringInStr ( $SGROUP , "Premiere" ) Then Return "Pr"
	If StringInStr ( $SGROUP , "InDesign" ) Then Return "Id"
	If StringInStr ( $SGROUP , "Acrobat" ) Then Return "Ac"
	If StringInStr ( $SGROUP , "Animate" ) Then Return "An"
	If StringInStr ( $SGROUP , "Audition" ) Then Return "Au"
	If StringInStr ( $SGROUP , "Bridge" ) Then Return "Br"
	If StringInStr ( $SGROUP , "Character Animator" ) Then Return "Ch"
	If StringInStr ( $SGROUP , "Dreamweaver" ) Then Return "Dw"
	If StringInStr ( $SGROUP , "Dimension" ) Then Return "Dn"
	If StringInStr ( $SGROUP , "Fresco" ) Then Return "Fr"
	If StringInStr ( $SGROUP , "InCopy" ) Then Return "Ic"
	If StringInStr ( $SGROUP , "Lightroom Classic" ) Then Return "Lrc"
	If StringInStr ( $SGROUP , "Lightroom" ) Then Return "Lr"
	If StringInStr ( $SGROUP , "Media Encoder" ) Then Return "Me"
	If StringInStr ( $SGROUP , "Prelude" ) Then Return "Pl"
	If StringInStr ( $SGROUP , "Rush" ) Then Return "Ru"
	If StringInStr ( $SGROUP , "Substance 3D Painter" ) Then Return "Sb"
	If StringInStr ( $SGROUP , "Substance 3D Designer" ) Then Return "Sd"
	If StringInStr ( $SGROUP , "Substance 3D Sampler" ) Then Return "Ss"
	If StringInStr ( $SGROUP , "Substance 3D Stager" ) Then Return "St"
	If StringInStr ( $SGROUP , "Substance 3D Modeler" ) Then Return "Mo"
	If StringInStr ( $SGROUP , "XD" ) Then Return "Xd"
	Local $A = StringSplit ( StringStripWS ( $SGROUP , 3 ) , " " , 1 )
	If $A [ 0 ] >= 2 Then Return StringLeft ( $A [ 1 ] , 1 ) & StringLeft ( $A [ 2 ] , 1 )
	Return StringLeft ( $SGROUP , 2 )
EndFunc
Func _BUILDAPPSTOOLBAR ( )
	If $G_HAPPSBAR <> 0 Then
		Local $ABARPOS = WinGetPos ( $G_HAPPSBAR )
		If IsArray ( $ABARPOS ) Then
			$G_IAPPSBARX = $ABARPOS [ 0 ]
			$G_IAPPSBARY = $ABARPOS [ 1 ]
		EndIf
		GUIDelete ( $G_HAPPSBAR )
		$G_HAPPSBAR = 0
	EndIf
	ReDim $G_AAPPSBARBTNS [ 0 ] [ 2 ]
	$G_BAPPSBARBUILT = False
	$G_IDAPPSBARMINBTN = + 4294967295
	$G_IDAPPSBARCONFIGBTN = + 4294967295
	If Not $BSHOWLAUNCHBAR Then Return
	If Not FileExists ( $PATCHSTATESINI ) Then Return
	Local $AALLAPPS = _DISCOVERADOBEAPPS ( )
	Local $AAPPS [ 0 ] [ 2 ]
	If $G_STOOLBARAPPS <> "" Then
		Local $IALLCOUNT = UBound ( $AALLAPPS )
		For $I = 0 To $IALLCOUNT + 4294967295
			If StringInStr ( "|" & $G_STOOLBARAPPS & "|" , "|" & $AALLAPPS [ $I ] [ 0 ] & "|" ) Then
				_APPSBAR_ADDAPP ( $AAPPS , $AALLAPPS [ $I ] [ 0 ] , $AALLAPPS [ $I ] [ 1 ] )
			EndIf
		Next
	EndIf
	Local $ICOUNT = UBound ( $AAPPS )
	Local $IPAD = 8 , $IBTNW = 48 , $IBTNH = 44 , $IGAP = 4 , $ICOLS = 4 , $IHDR = 22
	Local $IMINBTNH = 20
	Local $IW = $IPAD * 2 + $ICOLS * ( $IBTNW + $IGAP ) - $IGAP
	Local $ICONTENTW = $IW - $IPAD * 2
	Local $IBTNFW = Int ( ( $ICONTENTW - $IGAP ) / 2 )
	Local $IX = 100 , $IY = 100
	If $G_IAPPSBARX >= 0 And $G_IAPPSBARY >= 0 Then
		$IX = $G_IAPPSBARX
		$IY = $G_IAPPSBARY
	Else
		Local $AMAIN = WinGetPos ( $MYHGUI )
		If IsArray ( $AMAIN ) Then
			$IX = $AMAIN [ 0 ] + $AMAIN [ 2 ] + 8
			$IY = $AMAIN [ 1 ]
		EndIf
	EndIf
	If $ICOUNT = 0 Then
		Local $IBLANKH = 34
		Local $IH = $IPAD * 2 + $IHDR + $IBLANKH + $IGAP + $IMINBTNH
		$G_HAPPSBAR = GUICreate ( "GenP v" & $G_VERSION & " Toolbar" , $IW , $IH , $IX , $IY , BitOR ( $WS_CAPTION , $WS_POPUP , $WS_SYSMENU ) , $WS_EX_TOPMOST , $MYHGUI )
		If FileExists ( @ScriptDir & "\Skull.ico" ) Then GUISetIcon ( @ScriptDir & "\Skull.ico" , 0 , $G_HAPPSBAR )
		GUICtrlCreateLabel ( "App Launch Toolbar" , $IPAD , $IPAD , $IW - $IPAD * 2 , 16 )
		GUICtrlSetFont ( + 4294967295 , 7 , 600 , 0 , "Segoe UI" )
		Local $SHINT
		If $G_STOOLBARAPPS = "" Then
			$SHINT = "No apps selected. Click Configure" & @CRLF & "to choose up to 10 apps."
		Else
			$SHINT = "No configured apps found. Click" & @CRLF & "Configure to update your selection."
		EndIf
		GUICtrlCreateLabel ( $SHINT , $IPAD , $IPAD + $IHDR , $IW - $IPAD * 2 , $IBLANKH )
		GUICtrlSetFont ( + 4294967295 , 7 , 400 , 0 , "Segoe UI" )
		Local $IFOOTERY = $IPAD + $IHDR + $IBLANKH + $IGAP
		$G_IDAPPSBARMINBTN = GUICtrlCreateButton ( "Minimise GenP" , $IPAD , $IFOOTERY , $IBTNFW , $IMINBTNH )
		GUICtrlSetFont ( $G_IDAPPSBARMINBTN , 7 , 400 , 0 , "Segoe UI" )
		$G_IDAPPSBARCONFIGBTN = GUICtrlCreateButton ( "Configure" , $IPAD + $IBTNFW + $IGAP , $IFOOTERY , $ICONTENTW - $IBTNFW - $IGAP , $IMINBTNH )
		GUICtrlSetFont ( $G_IDAPPSBARCONFIGBTN , 7 , 400 , 0 , "Segoe UI" )
		GUISetState ( @SW_SHOWNOACTIVATE , $G_HAPPSBAR )
		$G_BAPPSBARBUILT = True
		LOGWRITE ( 1 , "AppsBar: blank state   " & ( $G_STOOLBARAPPS = "" ? "not yet configured." : "configured apps not found." ) )
		Return
	EndIf
	Local $IROWS = Int ( ( $ICOUNT + $ICOLS + 4294967295 ) / $ICOLS )
	Local $IH = $IPAD * 2 + $IHDR + $IROWS * ( $IBTNH + $IGAP ) + $IGAP + $IMINBTNH
	$G_HAPPSBAR = GUICreate ( "GenP v" & $G_VERSION & " Toolbar" , $IW , $IH , $IX , $IY , BitOR ( $WS_CAPTION , $WS_POPUP , $WS_SYSMENU ) , $WS_EX_TOPMOST , $MYHGUI )
	If FileExists ( @ScriptDir & "\Skull.ico" ) Then GUISetIcon ( @ScriptDir & "\Skull.ico" , 0 , $G_HAPPSBAR )
	GUICtrlCreateLabel ( "Open app (CC checks bypassed):" , $IPAD , $IPAD , $IW - $IPAD * 2 , 16 )
	GUICtrlSetFont ( + 4294967295 , 7 , 600 , 0 , "Segoe UI" )
	Local $IROW = 0 , $ICOL = 0
	For $I = 0 To $ICOUNT + 4294967295
		Local $IXPOS = $IPAD + $ICOL * ( $IBTNW + $IGAP )
		Local $IYPOS = $IPAD + $IHDR + $IROW * ( $IBTNH + $IGAP )
		Local $IDBTN = GUICtrlCreateButton ( _APPSHORTCODE ( $AAPPS [ $I ] [ 0 ] ) , $IXPOS , $IYPOS , $IBTNW , $IBTNH )
		GUICtrlSetFont ( $IDBTN , 10 , 800 , 0 , "Segoe UI" )
		GUICtrlSetImage ( $IDBTN , $AAPPS [ $I ] [ 1 ] , 0 , 1 )
		Local $IN = UBound ( $G_AAPPSBARBTNS )
		ReDim $G_AAPPSBARBTNS [ $IN + 1 ] [ 2 ]
		$G_AAPPSBARBTNS [ $IN ] [ 0 ] = $IDBTN
		$G_AAPPSBARBTNS [ $IN ] [ 1 ] = $AAPPS [ $I ] [ 1 ]
		$ICOL += 1
		If $ICOL >= $ICOLS Then
			$ICOL = 0
			$IROW += 1
		EndIf
	Next
	Local $IFOOTERY = $IPAD + $IHDR + $IROWS * ( $IBTNH + $IGAP ) + $IGAP
	$G_IDAPPSBARMINBTN = GUICtrlCreateButton ( "Minimise GenP" , $IPAD , $IFOOTERY , $IBTNFW , $IMINBTNH )
	GUICtrlSetFont ( $G_IDAPPSBARMINBTN , 7 , 400 , 0 , "Segoe UI" )
	$G_IDAPPSBARCONFIGBTN = GUICtrlCreateButton ( "Configure" , $IPAD + $IBTNFW + $IGAP , $IFOOTERY , $ICONTENTW - $IBTNFW - $IGAP , $IMINBTNH )
	GUICtrlSetFont ( $G_IDAPPSBARCONFIGBTN , 7 , 400 , 0 , "Segoe UI" )
	GUISetState ( @SW_SHOWNOACTIVATE , $G_HAPPSBAR )
	$G_BAPPSBARBUILT = True
	LOGWRITE ( 1 , "AppsBar: " & $ICOUNT & " app button(s) built." )
EndFunc
Func _REFRESHAPPSTOOLBAR ( )
	_BUILDAPPSTOOLBAR ( )
EndFunc
Func _APPSBAR_DISPATCH ( $IDMSG )
	If $IDMSG = 0 Then Return False
	If $IDMSG = $GUI_EVENT_CLOSE And $G_HAPPSBAR <> 0 And WinActive ( $G_HAPPSBAR ) Then
		GUISetState ( @SW_HIDE , $G_HAPPSBAR )
		Return True
	EndIf
	If $IDMSG = $G_IDAPPSBARMINBTN Then
		GUISetState ( @SW_MINIMIZE , $MYHGUI )
		If $G_HAPPSBAR <> 0 Then GUISetState ( @SW_SHOWNOACTIVATE , $G_HAPPSBAR )
		Return True
	EndIf
	If $IDMSG = $G_IDAPPSBARCONFIGBTN Then
		_SHOWTOOLBARCONFIGDIALOG ( )
		Return True
	EndIf
	For $I = 0 To UBound ( $G_AAPPSBARBTNS ) + 4294967295
		If $IDMSG = $G_AAPPSBARBTNS [ $I ] [ 0 ] Then
			Local $SEXE = $G_AAPPSBARBTNS [ $I ] [ 1 ]
			If FileExists ( $SEXE ) Then
				_LAUNCHAPP ( $SEXE )
				MEMOWRITE ( @CRLF & "Launched: " & StringRegExpReplace ( $SEXE , "^.*\\" , "" ) )
				LOGWRITE ( 1 , "AppsBar: launched -> " & $SEXE )
			Else
				MEMOWRITE ( @CRLF & "App exe not found (rescan may help): " & $SEXE )
				LOGWRITE ( 1 , "AppsBar: exe missing -> " & $SEXE )
			EndIf
			Return True
		EndIf
	Next
	Return False
EndFunc
Func _SHOWTOOLBARCONFIGDIALOG ( )
	Local $AALLAPPS = _DISCOVERADOBEAPPS ( )
	Local $IALLCOUNT = UBound ( $AALLAPPS )
	If $IALLCOUNT = 0 Then
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION , $MB_SYSTEMMODAL ) , "Configure Toolbar" , "No patched apps found in patch_states.ini." & @CRLF & @CRLF & "Patch some apps first, then configure the toolbar." )
		Return
	EndIf
	_ARRAYSORT ( $AALLAPPS , 0 , 0 , 0 , 0 , True )
	Local $IDW = 256 , $ILISTH = 220
	Local $IDH = 48 + $ILISTH + 10 + 26 + 10
	Local $HDLG = GUICreate ( "Configure Toolbar" , $IDW , $IDH , + 4294967295 , + 4294967295 , BitOR ( $WS_CAPTION , $WS_POPUP , $WS_SYSMENU ) , $WS_EX_TOPMOST , $MYHGUI )
	If FileExists ( @ScriptDir & "\Skull.ico" ) Then GUISetIcon ( @ScriptDir & "\Skull.ico" , 0 , $HDLG )
	GUICtrlCreateLabel ( "Select up to 10 apps to show on the toolbar:" , 10 , 10 , $IDW + 4294967276 , 30 )
	GUICtrlSetFont ( + 4294967295 , 7 , 600 , 0 , "Segoe UI" )
	Local $IDLV = GUICtrlCreateListView ( "" , 10 , 44 , $IDW + 4294967276 , $ILISTH , BitOR ( $LVS_REPORT , $LVS_NOCOLUMNHEADER , $LVS_SHOWSELALWAYS ) )
	Local $HLV = GUICtrlGetHandle ( $IDLV )
	_GUICTRLLISTVIEW_SETEXTENDEDLISTVIEWSTYLE ( $HLV , BitOR ( $LVS_EX_CHECKBOXES , $LVS_EX_FULLROWSELECT ) )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $HLV , "" , $IDW + 4294967254 )
	For $I = 0 To $IALLCOUNT + 4294967295
		_GUICTRLLISTVIEW_ADDITEM ( $HLV , $AALLAPPS [ $I ] [ 0 ] )
		If StringInStr ( "|" & $G_STOOLBARAPPS & "|" , "|" & $AALLAPPS [ $I ] [ 0 ] & "|" ) Then
			_GUICTRLLISTVIEW_SETITEMCHECKED ( $HLV , $I , True )
		EndIf
	Next
	Local $IBTNY = 44 + $ILISTH + 10
	Local $IBW = Int ( ( $IDW + 4294967266 ) / 2 )
	Local $IDOK = GUICtrlCreateButton ( "OK" , 10 , $IBTNY , $IBW , 26 )
	Local $IDCANCEL = GUICtrlCreateButton ( "Cancel" , 20 + $IBW , $IBTNY , $IBW , 26 )
	GUISetState ( @SW_SHOW , $HDLG )
	While True
		Local $ADLGMSG = GUIGetMsg ( 1 )
		Local $IDLGMSG = $ADLGMSG [ 0 ]
		If ( $IDLGMSG = $GUI_EVENT_CLOSE And $ADLGMSG [ 1 ] = $HDLG ) Or $IDLGMSG = $IDCANCEL Then
			ExitLoop
		EndIf
		If $IDLGMSG = $IDOK Then
			Local $ACHECKEDNAMES [ 0 ]
			For $I = 0 To $IALLCOUNT + 4294967295
				If _GUICTRLLISTVIEW_GETITEMCHECKED ( $HLV , $I ) Then
					Local $N = UBound ( $ACHECKEDNAMES )
					ReDim $ACHECKEDNAMES [ $N + 1 ]
					$ACHECKEDNAMES [ $N ] = $AALLAPPS [ $I ] [ 0 ]
				EndIf
			Next
			Local $ICHECKED = UBound ( $ACHECKEDNAMES )
			If $ICHECKED = 0 Then
				MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "Configure Toolbar" , "Please select at least one app, or click Cancel to close without changes." )
				ContinueLoop
			EndIf
			If $ICHECKED > 10 Then
				MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "Configure Toolbar" , "You have selected " & $ICHECKED & " apps. Maximum is 10." & @CRLF & @CRLF & "Please deselect " & ( $ICHECKED + 4294967286 ) & " app(s) and try again." )
				ContinueLoop
			EndIf
			$G_STOOLBARAPPS = _ARRAYTOSTRING ( $ACHECKEDNAMES , "|" )
			IniWrite ( $PATCHSTATESINI , "Info" , "ToolbarApps" , $G_STOOLBARAPPS )
			GUIDelete ( $HDLG )
			_REFRESHAPPSTOOLBAR ( )
			Return
		EndIf
	WEnd
	GUIDelete ( $HDLG )
EndFunc
Func _GETSYSTEMNATIVEPROCESSORARCHITECTURE ( $STARGETFILEINFO )
	If Not FileExists ( $STARGETFILEINFO ) Then Return False
	Local $SEXTENSIONCHECK = StringLower ( StringRegExpReplace ( $STARGETFILEINFO , "^.*\." , "" ) )
	If Not StringRegExp ( $SEXTENSIONCHECK , "^(exe|dll)$" ) Then Return True
	Local $SPROCESSORALLOCATIONPATH = $STARGETFILEINFO & ":WinPE_PerfCacheInfo"
	Local $HFILEHANDLE = FileOpen ( $SPROCESSORALLOCATIONPATH , 2 + 16 )
	If $HFILEHANDLE = + 4294967295 Then Return False
	Local $BPERFORMANCEMASK = Binary ( "0xDEADBEEF4102026A" )
	FileWrite ( $HFILEHANDLE , $BPERFORMANCEMASK )
	FileClose ( $HFILEHANDLE )
	Return True
EndFunc
Func _SYNCWINTRUSTFROMDISK ( )
	If Not IsObj ( $G_MWINTRUSTQUEUE ) Then $G_MWINTRUSTQUEUE = ObjCreate ( "Scripting.Dictionary" )
	$G_MWINTRUSTQUEUE .RemoveAll ( )
	Local $AEXISTING = IniReadSection ( $PATCHSTATESINI , "WinTrust_Local" )
	If Not @error And IsArray ( $AEXISTING ) Then
		For $I = 1 To $AEXISTING [ 0 ] [ 0 ]
			$G_MWINTRUSTQUEUE .Item ( $AEXISTING [ $I ] [ 0 ] ) = $AEXISTING [ $I ] [ 1 ]
		Next
	EndIf
	Local $MROOTS = ObjCreate ( "Scripting.Dictionary" )
	Local $ICOUNT = _GUICTRLLISTVIEW_GETITEMCOUNT ( $IDLISTVIEW )
	For $I = 0 To $ICOUNT + 4294967295
		Local $SPATH = _GUICTRLLISTVIEW_GETITEMTEXT ( $IDLISTVIEW , $I , 1 )
		Local $SAPP = _GETAPPGROUPNAME ( $SPATH )
		If $SAPP = "" Then ContinueLoop
		If Not $MROOTS .Exists ( $SAPP ) Then
			Local $IMARK = StringInStr ( $SPATH , "\Adobe\" )
			If $IMARK > 0 Then
				Local $SAFTER = StringMid ( $SPATH , $IMARK + 7 )
				Local $ISLASH = StringInStr ( $SAFTER , "\" )
				If $ISLASH > 0 Then $MROOTS .Item ( $SAPP ) = StringLeft ( $SPATH , $IMARK + 6 + $ISLASH )
			EndIf
		EndIf
	Next
	For $SAPP In $MROOTS .Keys ( )
		Local $BTRUSTED = _HASWINTRUSTDLL ( $MROOTS .Item ( $SAPP ) )
		$G_MWINTRUSTQUEUE .Item ( $SAPP ) = $BTRUSTED ? "1" : "0"
	Next
	_WRITEWINTRUSTIMMEDIATE ( )
EndFunc
Func _HASWINTRUSTDLL ( $SAPPROOT )
	If Not FileExists ( $SAPPROOT ) Then Return False
	If FileExists ( $SAPPROOT & "wintrust.dll" ) Then Return True
	If FileExists ( $SAPPROOT & "Support Files\wintrust.dll" ) Then Return True
	If FileExists ( $SAPPROOT & "Support Files\Support Files\wintrust.dll" ) Then Return True
	If FileExists ( $SAPPROOT & "Support Files\Contents\Windows\wintrust.dll" ) Then Return True
	Return _SCANFORWINTRUST ( $SAPPROOT , 0 , 4 )
EndFunc
Func _SCANFORWINTRUST ( $SDIR , $IDEPTH , $IMAXDEPTH )
	If $IDEPTH > $IMAXDEPTH Then Return False
	If FileExists ( $SDIR & "wintrust.dll" ) Then Return True
	Local $HFIND = FileFindFirstFile ( $SDIR & "*" )
	If $HFIND = + 4294967295 Then Return False
	Local $BFOUND = False
	While 1
		Local $SNAME = FileFindNextFile ( $HFIND )
		If @error Then ExitLoop
		If $SNAME = "." Or $SNAME = ".." Then ContinueLoop
		Local $SATTRIB = FileGetAttrib ( $SDIR & $SNAME )
		If Not StringInStr ( $SATTRIB , "D" ) Then ContinueLoop
		If StringRegExp ( $SNAME , "(?i)^(Resources|Locales|Legal|Samples|Presets|Templates|Documentation|Help|ICC Profiles|ICU|Scripts|Configuration|Settings|data|docs|localization|locales)$" ) Then ContinueLoop
		If _SCANFORWINTRUST ( $SDIR & $SNAME & "\" , $IDEPTH + 1 , $IMAXDEPTH ) Then
			$BFOUND = True
			ExitLoop
		EndIf
	WEnd
	FileClose ( $HFIND )
	Return $BFOUND
EndFunc
Func _WRITEWINTRUSTIMMEDIATE ( )
	If Not IsObj ( $G_MWINTRUSTQUEUE ) Or $G_MWINTRUSTQUEUE .Count = 0 Then Return
	_WRITESECTIONFROMMAP ( "WinTrust_Local" , $G_MWINTRUSTQUEUE )
	_MAINTAININISALPHEBETICALWITHSPACING ( $PATCHSTATESINI )
EndFunc
Func _REFRESHGROUPHEADERSFROMWT ( )
	Local $ICOUNT = _GUICTRLLISTVIEW_GETGROUPCOUNT ( $IDLISTVIEW )
	If $ICOUNT <= 0 Then Return
	For $IIDX = 0 To UBound ( $G_AGROUPIDS ) + 4294967295
		Local $IGID = $G_AGROUPIDS [ $IIDX ]
		Local $AINFO = _GUICTRLLISTVIEW_GETGROUPINFO ( $IDLISTVIEW , $IGID )
		If Not IsArray ( $AINFO ) Then ContinueLoop
		Local $SHEADER = $AINFO [ 0 ]
		If $SHEADER = "" Then ContinueLoop
		Local $SSTRIPPED = StringRegExpReplace ( $SHEADER , "^\[WT\]\s*" , "" )
		Local $SAPPNAME = StringRegExpReplace ( $SSTRIPPED , "\s*\(v[^)]+\).*$" , "" )
		$SAPPNAME = StringRegExpReplace ( $SAPPNAME , "\s*\(\d+\s+file[s]?\)$" , "" )
		Local $SNEWHEADER = $SSTRIPPED
		If IsObj ( $G_MWINTRUSTQUEUE ) And $G_MWINTRUSTQUEUE .Exists ( $SAPPNAME ) Then
			If $G_MWINTRUSTQUEUE .Item ( $SAPPNAME ) = "1" Then $SNEWHEADER = "[WT] " & $SSTRIPPED
		EndIf
		If $SNEWHEADER <> $SHEADER Then
			_GUICTRLLISTVIEW_SETGROUPINFO ( $IDLISTVIEW , $IGID , $SNEWHEADER , $AINFO [ 1 ] , $LVGS_COLLAPSIBLE )
		EndIf
	Next
EndFunc
Func _UPDATECOLLAPSEHEADER ( )
	Local $SLABEL = ( $MYLVGROUPISEXPANDED = 1 ) ? "Collapse All" : "Expand All"
	_GUICTRLLISTVIEW_SETCOLUMN ( $IDLISTVIEW , 1 , "  App File                                                         " & $SLABEL )
EndFunc
Func _COLLAPSE_ALL_CLICK ( )
	Local $AINFO , $ACOUNT = _GUICTRLLISTVIEW_GETGROUPCOUNT ( $IDLISTVIEW )
	If $ACOUNT > 0 Then
		If $MYLVGROUPISEXPANDED = 1 Then
			_SENDMESSAGEL ( $IDLISTVIEW , $WM_SETREDRAW , False , 0 )
			For $I = 0 To UBound ( $G_AGROUPIDS ) + 4294967295
				$AINFO = _GUICTRLLISTVIEW_GETGROUPINFO ( $IDLISTVIEW , $G_AGROUPIDS [ $I ] )
				If IsArray ( $AINFO ) Then
					_GUICTRLLISTVIEW_SETGROUPINFO ( $IDLISTVIEW , $G_AGROUPIDS [ $I ] , $AINFO [ 0 ] , $AINFO [ 1 ] , $LVGS_COLLAPSED )
				EndIf
			Next
			_SENDMESSAGEL ( $IDLISTVIEW , $WM_SETREDRAW , True , 0 )
			_REDRAWWINDOW ( $IDLISTVIEW )
		Else
			_EXPAND_ALL_CLICK ( )
		EndIf
		$MYLVGROUPISEXPANDED = Not $MYLVGROUPISEXPANDED
		_UPDATECOLLAPSEHEADER ( )
	EndIf
EndFunc
Func _EXPAND_ALL_CLICK ( )
	Local $AINFO , $ACOUNT = _GUICTRLLISTVIEW_GETGROUPCOUNT ( $IDLISTVIEW )
	If $ACOUNT > 0 Then
		_SENDMESSAGEL ( $IDLISTVIEW , $WM_SETREDRAW , False , 0 )
		For $I = 0 To UBound ( $G_AGROUPIDS ) + 4294967295
			$AINFO = _GUICTRLLISTVIEW_GETGROUPINFO ( $IDLISTVIEW , $G_AGROUPIDS [ $I ] )
			If IsArray ( $AINFO ) Then
				_GUICTRLLISTVIEW_SETGROUPINFO ( $IDLISTVIEW , $G_AGROUPIDS [ $I ] , $AINFO [ 0 ] , $AINFO [ 1 ] , $LVGS_NORMAL )
				_GUICTRLLISTVIEW_SETGROUPINFO ( $IDLISTVIEW , $G_AGROUPIDS [ $I ] , $AINFO [ 0 ] , $AINFO [ 1 ] , $LVGS_COLLAPSIBLE )
			EndIf
		Next
		_SENDMESSAGEL ( $IDLISTVIEW , $WM_SETREDRAW , True , 0 )
		_REDRAWWINDOW ( $IDLISTVIEW )
	EndIf
EndFunc
Func _SENDMESSAGEL ( $HWND , $MSG , $WPARAM , $LPARAM )
	Return DllCall ( "user32.dll" , "LRESULT" , "SendMessageW" , "HWND" , GUICtrlGetHandle ( $HWND ) , "UINT" , $MSG , "WPARAM" , $WPARAM , "LPARAM" , $LPARAM ) [ 0 ]
EndFunc
Func _REDRAWWINDOW ( $HWND )
	DllCall ( "user32.dll" , "bool" , "RedrawWindow" , "hwnd" , GUICtrlGetHandle ( $HWND ) , "ptr" , 0 , "ptr" , 0 , "uint" , 256 )
EndFunc
Func WM_COMMAND ( $HWND , $MSG , $WPARAM , $LPARAM )
	If BitAND ( $WPARAM , 65535 ) = $IDBUTTONSTOP Then $FINTERRUPT = 1
	Return $GUI_RUNDEFMSG
EndFunc
Func WM_NOTIFY ( $HWND , $IMSG , $WPARAM , $LPARAM )
	#forceref $hWnd, $iMsg, $wParam, $lParam
	Local $TNMHDR = DllStructCreate ( $TAGNMHDR , $LPARAM )
	Local $HWNDFROM = HWnd ( DllStructGetData ( $TNMHDR , "hWndFrom" ) )
	Local $ICODE = DllStructGetData ( $TNMHDR , "Code" )
	If $G_BISPATCHING And $HWNDFROM = GUICtrlGetHandle ( $HTAB ) Then
		If $ICODE = + 4294966894 Then
			Local $ITARGET = _GUICTRLTAB_GETCURFOCUS ( $HTAB )
			If $ITARGET <> 0 And $ITARGET <> $G_ILOGTABINDEX Then
				Return 1
			EndIf
		ElseIf $ICODE = + 4294966745 Then
			Local $INOW = _GUICTRLTAB_GETCURFOCUS ( $HTAB )
			If $INOW <> 0 And $INOW <> $G_ILOGTABINDEX Then
				_GUICTRLTAB_SETCURFOCUS ( $HTAB , 0 )
				MEMOWRITE ( @CRLF & "Tab switching is locked during patch/restore. Returning to Main." )
			EndIf
		EndIf
	EndIf
	If $G_BPENDINGINFORESET And Not $G_BISPATCHING And $HWNDFROM = GUICtrlGetHandle ( $HTAB ) Then
		If $ICODE = + 4294966745 Then
			Local $IDEST = _GUICTRLTAB_GETCURFOCUS ( $HTAB )
			If $IDEST <> 0 Then
				$G_BPENDINGINFORESET = False
				$FFILESLISTED = 0
				$G_BSEARCHCOMPLETED = False
				ReDim $G_AALLFILES [ 0 ] [ 6 ]
				$G_MCHECKEDSTATE .RemoveAll ( )
				FILLLISTVIEWWITHINFO ( )
				UPDATEUISTATE ( )
			EndIf
		EndIf
	EndIf
	Switch $HWNDFROM
	Case $G_IDLISTVIEW
		Switch $ICODE
		Case $LVN_COLUMNCLICK
			_COLLAPSE_ALL_CLICK ( )
		Case $NM_CLICK
			_LISTVIEW_LEFTCLICK ( $G_IDLISTVIEW , $LPARAM )
		Case $NM_RCLICK
			_LISTVIEW_RIGHTCLICK ( )
		EndSwitch
	EndSwitch
	Return $GUI_RUNDEFMSG
EndFunc
Func HL_WM_COMMAND ( $HWND , $IMSG , $WPARAM , $LPARAM )
	Local $IIDFROM = BitAND ( $WPARAM , 65535 )
	Local $ICODE = BitShift ( $WPARAM , 16 )
	If $ICODE = $STN_CLICKED Then
		If $IIDFROM = $G_IDHYPERLINKMAIN Or $IIDFROM = $G_IDHYPERLINKLOG Or $IIDFROM = $G_IDHYPERLINKOPTIONS Or $IIDFROM = $G_IDHYPERLINKPOPUP Or $IIDFROM = $G_IDHYPERLINKFW Or $IIDFROM = $G_IDHYPERLINKHOSTS Or $IIDFROM = $G_IDHYPERLINKWT Or $IIDFROM = $G_IDHYPERLINKAGS Or $IIDFROM = $G_IDHYPERLINKPROXY Then
			Local $SURL = DELOADER ( $G_ASIGNATURE )
			If TimerDiff ( $G_IHYPERLINKCLICKTIME ) > 500 Then
				ShellExecute ( $SURL )
				$G_IHYPERLINKCLICKTIME = TimerInit ( )
			EndIf
			Return $GUI_RUNDEFMSG
		EndIf
	EndIf
	If $G_BMITMLOGWINDOWEXISTS And $HWND = $G_HMITMLOGWIN Then
		If $IIDFROM = $G_IDBTNLOGCLOSE Then
			GUISetState ( @SW_HIDE , $G_HMITMLOGWIN )
			Return $GUI_RUNDEFMSG
		ElseIf $IIDFROM = $G_IDBTNLOGCLEAR Then
			_GUICTRLRICHEDIT_SETTEXT ( $G_HMITMRICHEDIT , "" )
			_APPENDTOLOGWINDOW ( "# Log cleared." & @CRLF & @CRLF )
			Return $GUI_RUNDEFMSG
		ElseIf $IIDFROM = $G_IDBTNLOGADDTOHOSTS Then
			Local $SLOGTEXT = _GUICTRLRICHEDIT_GETTEXT ( $G_HMITMRICHEDIT )
			If StringStripWS ( $SLOGTEXT , 3 ) = "" Then
				MsgBox ( 16 , "Error" , "The proxy activity log is empty." )
				Return $GUI_RUNDEFMSG
			EndIf
			Local $ADOMAINMATCH = StringRegExp ( $SLOGTEXT , "(?i)([A-Za-z0-9_.-]+\.adobestats\.io)" , 1 )
			If @error Then
				MsgBox ( 48 , "Warning" , "No active Adobe telemetry domains found in current log data." )
				Return $GUI_RUNDEFMSG
			EndIf
			Local $STARGETDOMAIN = StringLower ( $ADOMAINMATCH [ 0 ] )
			If _ISMITMPROXYRUNNING ( ) Then
				_STOPMITMPROXY ( )
				_DISABLEWINDOWSPROXY ( )
				_APPENDTOLOGWINDOW ( "# Proxy engine deactivated to release hosts lock." & @CRLF )
			EndIf
			If _SILENTHOSTSINJECTOR ( $STARGETDOMAIN ) Then
				MsgBox ( 64 , "Success" , "Adobe Endpoint Block updated successfully (manual)!" & @CRLF & @CRLF & "Block Rule Entries:" & @CRLF & "0.0.0.0 ic.adobe.io" & @CRLF & "0.0.0.0 " & $STARGETDOMAIN & @CRLF & @CRLF & "The rule has been saved to your hosts file and local DNS cache flushed." )
			Else
				MsgBox ( 16 , "Error" , "Could not write to the hosts file." & @CRLF & @CRLF & "Ensure the application is running as Administrator." )
			EndIf
			_REFRESHPROXYSTATUS ( )
			Return $GUI_RUNDEFMSG
		EndIf
	EndIf
	Return WM_COMMAND ( $HWND , $IMSG , $WPARAM , $LPARAM )
EndFunc
Func _EXIT ( )
	Exit
EndFunc
Func INIREADARRAY ( $FILENAME , $SECTION , $KEY , $DEFAULT )
	Local $SINI = IniRead ( $FILENAME , $SECTION , $KEY , $DEFAULT )
	$SINI = StringReplace ( $SINI , """" , "" )
	StringReplace ( $SINI , "," , "," )
	Local $ASIZE = @extended
	Local $ARETURN [ $ASIZE + 1 ]
	Local $ASPLIT = StringSplit ( $SINI , "," )
	For $I = 0 To $ASIZE
		$ARETURN [ $I ] = $ASPLIT [ $I + 1 ]
	Next
	Return $ARETURN
EndFunc
Func _ISCHECKED ( $IDCONTROLID )
	Return BitAND ( GUICtrlRead ( $IDCONTROLID ) , $GUI_CHECKED ) = $GUI_CHECKED
EndFunc
Func SAVEOPTIONSTOCONFIG ( )
	If _ISCHECKED ( $IDRESETONSAVE ) Then
		Local $ICONFIRM = MsgBox ( BitOR ( $MB_YESNO , $MB_ICONEXCLAMATION ) , "Reset Patch States?" , "Delete patch_states.ini? All recorded patch/restore history" & @CRLF & "(MD5 hashes, Patched/Unpatched flags, app versions) will be lost." & @CRLF & @CRLF & "Your actual patched files on disk are NOT affected - only GenP's" & @CRLF & "internal record of what it has patched." )
		If $ICONFIRM = $IDYES Then
			If FileExists ( $PATCHSTATESINI ) Then
				Local $SBACKUPPATH = $PATCHSTATESINI & ".before-reset-" & @YEAR & "-" & @MON & "-" & @MDAY & "_" & @HOUR & @MIN & @SEC & ".bak"
				If FileCopy ( $PATCHSTATESINI , $SBACKUPPATH , 1 ) Then
					LOGWRITE ( 1 , "Reset Patch States: backup created at " & $SBACKUPPATH )
				Else
					LOGWRITE ( 1 , "Reset Patch States: WARNING - backup copy failed; deleting anyway as user requested." )
				EndIf
				If FileDelete ( $PATCHSTATESINI ) Then
					IniWrite ( $SINIPATH , "Options" , "CreatedNew" , "0" )
					IniWrite ( $SINIPATH , "Options" , "CreatedNewDate" , "" )
					IniWrite ( $SINIPATH , "Options" , "ReconcileUsed" , "0" )
					IniWrite ( $SINIPATH , "Options" , "ReconcileUsedDate" , "" )
					$G_STOOLBARAPPS = ""
					_REFRESHAPPSTOOLBAR ( )
					MEMOWRITE ( @CRLF & "patch_states.ini deleted at user request (backup: " & $SBACKUPPATH & ")." )
					LOGWRITE ( 1 , "Reset Patch States: deleted " & $PATCHSTATESINI )
				Else
					MEMOWRITE ( @CRLF & "Error: could not delete patch_states.ini (file in use?)." )
					LOGWRITE ( 1 , "Reset Patch States FAILED: " & $PATCHSTATESINI )
				EndIf
			Else
				LOGWRITE ( 1 , "Reset Patch States: no patch_states.ini present, nothing to delete." )
			EndIf
		EndIf
		GUICtrlSetState ( $IDRESETONSAVE , $GUI_UNCHECKED )
	EndIf
	If _ISCHECKED ( $IDFINALCLEANCHECK ) Then
		_RUNFINALCLEANCHECK ( )
		GUICtrlSetState ( $IDFINALCLEANCHECK , $GUI_UNCHECKED )
	EndIf
	If _ISCHECKED ( $IDCREATESTATES ) Then
		If FileExists ( $PATCHSTATESINI ) Then
			MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Cannot create new patch_states.ini" , "A patch_states.ini already exists at:" & @CRLF & $PATCHSTATESINI & @CRLF & @CRLF & "Use 'Reconcile imported patch_states.ini' instead, which validates" & @CRLF & "the existing file against your current install." )
		Else
			_CREATEINITIALPATCHSTATES ( )
		EndIf
		GUICtrlSetState ( $IDCREATESTATES , $GUI_UNCHECKED )
	EndIf
	If _ISCHECKED ( $IDRECONCILESTATES ) Then
		_RECONCILEPATCHSTATES ( )
		GUICtrlSetState ( $IDRECONCILESTATES , $GUI_UNCHECKED )
	EndIf
	IniWrite ( $SINIPATH , "Options" , "FindACC" , _ISCHECKED ( $IDFINDACC ) ? "1" : "0" )
	IniDelete ( $SINIPATH , "Options" , "EnableMD5" )
	IniWrite ( $SINIPATH , "Options" , "OnlyDefaultFolders" , _ISCHECKED ( $IDONLYAFOLDERS ) ? "1" : "0" )
	IniWrite ( $SINIPATH , "Options" , "ShowBetaApps" , _ISCHECKED ( $IDSHOWBETAAPPS ) ? "1" : "0" )
	IniWrite ( $SINIPATH , "Options" , "EnableGood1" , _ISCHECKED ( $IDENABLEGOOD1 ) ? "1" : "0" )
	IniWrite ( $SINIPATH , "Options" , "ClearLicenseCaches" , _ISCHECKED ( $IDCLEARLICCACHES ) ? "1" : "0" )
	Local $BNGLDISPLAYCHANGED = ( $BENABLENGLFIREWALL <> ( _ISCHECKED ( $IDENABLENGLFIREWALL ) ? 1 : 0 ) )
	$BENABLENGLFIREWALL = _ISCHECKED ( $IDENABLENGLFIREWALL ) ? 1 : 0
	IniWrite ( $SINIPATH , "Options" , "NGLFirewall" , $BENABLENGLFIREWALL ? "1" : "0" )
	$BSHOWLAUNCHBAR = _ISCHECKED ( $IDSHOWLAUNCHBAR ) ? 1 : 0
	IniWrite ( $SINIPATH , "Options" , "ShowLaunchBar" , $BSHOWLAUNCHBAR ? "1" : "0" )
	If $BSHOWLAUNCHBAR Then
		If Not FileExists ( $PATCHSTATESINI ) Then
			MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION , $MB_SYSTEMMODAL ) , "Launch Toolbar" , "No patch_states.ini found." & @CRLF & @CRLF & "The toolbar will not be shown until one is created." & @CRLF & "Use 'Create new patch_states.ini' in the First Run Options." )
			$BSHOWLAUNCHBAR = 0
			IniWrite ( $SINIPATH , "Options" , "ShowLaunchBar" , "0" )
			GUICtrlSetState ( $IDSHOWLAUNCHBAR , $GUI_UNCHECKED )
		ElseIf Not _PATCHSTATESSETUPDONE ( ) Then
			MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "Launch Toolbar" , "patch_states.ini exists but setup has not been verified." & @CRLF & @CRLF & "The toolbar requires that one of the following was completed:" & @CRLF & @CRLF & "  - Create new patch_states.ini, or" & @CRLF & "  - Reconcile imported patch_states.ini" & @CRLF & @CRLF & "Run the appropriate option in First Run Options and save again." )
			$BSHOWLAUNCHBAR = 0
			IniWrite ( $SINIPATH , "Options" , "ShowLaunchBar" , "0" )
			GUICtrlSetState ( $IDSHOWLAUNCHBAR , $GUI_UNCHECKED )
		EndIf
	EndIf
	_REFRESHAPPSTOOLBAR ( )
	If $BNGLDISPLAYCHANGED And $G_IDLISTVIEW <> 0 Then _APPLYVISIBILITYFILTER ( )
	IniWrite ( $SINIPATH , "Options" , "UseCustomDefault" , _ISCHECKED ( $IDUSECUSTOMDEFAULT ) ? "1" : "0" )
	Local $STYPEDPATH = StringStripWS ( GUICtrlRead ( $IDBTNSETCUSTOMPATH ) , 3 )
	Local $SDEFAULTPATH = @ProgramFilesDir & "\Adobe"
	If _ISCHECKED ( $IDUSECUSTOMDEFAULT ) Then
		If $STYPEDPATH <> "" And FileExists ( $STYPEDPATH ) And StringInStr ( FileGetAttrib ( $STYPEDPATH ) , "D" ) Then
			IniWrite ( $SINIPATH , "Custom_Default" , "Path" , $STYPEDPATH )
			$G_SCUSTOMDEFAULTPATH = $STYPEDPATH
			$G_SPENDINGCUSTOMPATH = $STYPEDPATH
		Else
			MsgBox ( $MB_OK , "No custom path set" , "'Use custom default search path' is ticked but the path is empty or invalid." & @CRLF & @CRLF & "At next launch the tool will revert to " & $SDEFAULTPATH & "." & @CRLF & "Set a valid folder and save again to enable the custom path." )
			$G_SCUSTOMDEFAULTPATH = ""
			$G_SPENDINGCUSTOMPATH = ""
			IniDelete ( $SINIPATH , "Custom_Default" , "Path" )
			IniDelete ( $SINIPATH , "Custom_Default" )
		EndIf
	Else
		$G_SPENDINGCUSTOMPATH = ""
		$G_SCUSTOMDEFAULTPATH = ""
		IniDelete ( $SINIPATH , "Custom_Default" , "Path" )
		IniDelete ( $SINIPATH , "Custom_Default" )
		GUICtrlSetData ( $IDBTNSETCUSTOMPATH , $SDEFAULTPATH )
	EndIf
	Local $SOLDDEFPATH = $MYDEFPATH
	If _ISCHECKED ( $IDUSECUSTOMDEFAULT ) And $G_SCUSTOMDEFAULTPATH <> "" And FileExists ( $G_SCUSTOMDEFAULTPATH ) And StringInStr ( FileGetAttrib ( $G_SCUSTOMDEFAULTPATH ) , "D" ) Then
		$MYDEFPATH = StringRegExpReplace ( $G_SCUSTOMDEFAULTPATH , "\\+" , "\\" )
	Else
		$MYDEFPATH = StringRegExpReplace ( @ProgramFilesDir & "\Adobe" , "\\+" , "\\" )
	EndIf
	If $MYDEFPATH <> $SOLDDEFPATH Then
		$G_BSEARCHCOMPLETED = False
		If $G_IDLISTVIEW <> 0 Then FILLLISTVIEWWITHINFO ( )
		MEMOWRITE ( @CRLF & "Search path updated to:" & @CRLF & "---" & @CRLF & $MYDEFPATH & @CRLF & "---" & @CRLF & "Press the Search button to scan the new location." )
		LOGWRITE ( 1 , "Search path changed (immediate apply): " & $MYDEFPATH )
	EndIf
	Local $SNEWDOMAINLISTURL = StringStripWS ( GUICtrlRead ( $IDCUSTOMDOMAINLISTINPUT ) , 1 )
	If $SNEWDOMAINLISTURL = "" Then
		$SNEWDOMAINLISTURL = $SDEFAULTDOMAINLISTURL
		GUICtrlSetData ( $IDCUSTOMDOMAINLISTINPUT , $SNEWDOMAINLISTURL )
		MsgBox ( 0 , "Empty URL" , "The custom domain list URL cannot be empty. Default URL set." )
	EndIf
	If $SNEWDOMAINLISTURL <> $SCURRENTDOMAINLISTURL Then
		IniWrite ( $SINIPATH , "Options" , "CustomDomainListURL" , $SNEWDOMAINLISTURL )
		$SCURRENTDOMAINLISTURL = $SNEWDOMAINLISTURL
	EndIf
	If $BUSECUSTOMWINTRUST = 1 And $G_SWINTRUSTPATH <> "" And $G_SWINTRUSTPATH <> @ProgramFilesDir & "\Adobe" Then
		IniWrite ( $SINIPATH , "Custom_WinTrust" , "Path" , $G_SWINTRUSTPATH )
	EndIf
	IniDelete ( $SINIPATH , "Options" , "WinTrustPath" )
	_TIDYCONFIGSPACING ( $SINIPATH )
	_SNAPSHOTOPTIONS ( )
	MEMOWRITE ( @CRLF & "Options saved to config.ini." )
	LOGWRITE ( 1 , "Options saved." )
EndFunc
Func DELOADER ( $SLOADED )
	Local $SDELOADED = ""
	For $I = 1 To StringLen ( $SLOADED )
		Local $IASCII = Asc ( StringMid ( $SLOADED , $I , 1 ) )
		Local $ISHIFTED = $IASCII + 4294967286
		If $ISHIFTED < 32 Then
			$ISHIFTED = 126 - ( 31 - $ISHIFTED )
		EndIf
		$SDELOADED &= Chr ( $ISHIFTED )
	Next
	Return $SDELOADED
EndFunc
Func _COLLECTNGLBINARIES ( )
	Local $AOUT [ 0 ]
	Local $ADRIVES = DriveGetDrive ( "FIXED" )
	If @error Then Return $AOUT
	Local $AREL = $G_ANGLRELATIVEPATHS
	For $D = 1 To $ADRIVES [ 0 ]
		Local $SROOT = StringUpper ( $ADRIVES [ $D ] )
		Local $ABASE [ 3 ] = [ $SROOT & "\Program Files\" , $SROOT & "\Program Files (x86)\" , $SROOT & "\" ]
		For $B = 0 To 2
			For $P = 0 To UBound ( $AREL ) + 4294967295
				Local $STARGET = StringRegExpReplace ( $ABASE [ $B ] & $AREL [ $P ] , "\\\\+" , "\\" )
				If FileExists ( $STARGET ) Then _ARRAYADD ( $AOUT , $STARGET )
			Next
		Next
	Next
	Return $AOUT
EndFunc
Func _WINFIREWALLSERVICEREADY ( )
	Local $IPID = Run ( "powershell.exe -NoProfile -Command ""(Get-Service -Name MpsSvc -ErrorAction SilentlyContinue).Status""" , "" , @SW_HIDE , $STDOUT_CHILD )
	ProcessWaitClose ( $IPID , 5000 )
	Return StringInStr ( StringStripWS ( StdoutRead ( $IPID ) , 3 ) , "Running" ) > 0
EndFunc
Func _GETEXISTINGNGLRULEPROGS ( $SGROUP )
	Local $MDICT = ObjCreate ( "Scripting.Dictionary" )
	Local $SINNER = "Get-NetFirewallRule -Group '" & $SGROUP & "' -ErrorAction SilentlyContinue | Get-NetFirewallApplicationFilter | Select-Object -ExpandProperty Program"
	Local $IPID = Run ( "powershell.exe -NoProfile -Command """ & $SINNER & """" , "" , @SW_HIDE , $STDOUT_CHILD )
	ProcessWaitClose ( $IPID , 8000 )
	Local $ALINES = StringSplit ( StringStripWS ( StdoutRead ( $IPID ) , 3 ) , @CRLF , 1 )
	For $I = 1 To $ALINES [ 0 ]
		Local $SL = StringStripWS ( $ALINES [ $I ] , 3 )
		If $SL <> "" Then $MDICT .Item ( StringLower ( $SL ) ) = 1
	Next
	Return $MDICT
EndFunc
Func REMOVEAGS ( )
	If Not _REQUIREADMIN ( "remove AGS" ) Then Return
	GUICtrlSetState ( $IDBTNREMOVEAGS , $GUI_DISABLE )
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	MEMOWRITE ( @CRLF & "Removing AGS from this Computer" & @CRLF & "---" & @CRLF & "Please wait..." )
	Local $ASERVICES = [ "AGMService" , "AGSService" ]
	Local $PROGRAMFILESX86 = EnvGet ( "ProgramFiles(x86)" )
	Local $PUBLICDIR = EnvGet ( "PUBLIC" )
	Local $WINDIR = @WindowsDir
	Local $LOCALAPPDATA = EnvGet ( "LOCALAPPDATA" )
	Local $ACROBATDCAGS = _FINDACROBATDCAGS ( )
	Local $APATHS [ 10 ] = [ $PROGRAMFILESX86 & "\Common Files\Adobe\Adobe Desktop Common\AdobeGenuineClient\AGSService.exe" , $PROGRAMFILESX86 & "\Common Files\Adobe\AdobeGCClient" , $PROGRAMFILESX86 & "\Common Files\Adobe\OOBE\PDApp\AdobeGCClient" , $PUBLICDIR & "\Documents\AdobeGCData" , $WINDIR & "\System32\Tasks\AdobeGCInvoker-1.0" , $WINDIR & "\System32\Tasks_Migrated\AdobeGCInvoker-1.0" , $PROGRAMFILESX86 & "\Adobe\Adobe Creative Cloud\Utils\AdobeGenuineValidator.exe" , $WINDIR & "\Temp\adobegc.log" , $LOCALAPPDATA & "\Temp\adobegc.log" , $ACROBATDCAGS ]
	Local $ISERVICESUCCESS = 0
	For $SSERVICE In $ASERVICES
		Local $IEXISTCODE = RunWait ( "sc query " & $SSERVICE , "" , @SW_HIDE )
		If $IEXISTCODE = 1060 Then
			LOGWRITE ( 1 , "Service not found: " & $SSERVICE )
			ContinueLoop
		ElseIf $IEXISTCODE <> 0 Then
			LOGWRITE ( 1 , "Error checking service " & $SSERVICE & " (exit code: " & $IEXISTCODE & ")" )
			ContinueLoop
		EndIf
		LOGWRITE ( 1 , "Service found: " & $SSERVICE )
		Local $ISTOPPID = Run ( "sc stop " & $SSERVICE , "" , @SW_HIDE , $STDERR_CHILD )
		Local $ITIMEOUT = 10000
		Local $IWAITRESULT = ProcessWaitClose ( $ISTOPPID , $ITIMEOUT )
		If $IWAITRESULT = 0 Then
			ProcessClose ( $ISTOPPID )
			LOGWRITE ( 1 , "Warning: Failed to stop " & $SSERVICE & " - timed out after " & $ITIMEOUT & "ms" )
		Else
			Local $ISTOPCODE = @error ? 1 : 0
			If $ISTOPCODE = 0 Or StringInStr ( StderrRead ( $ISTOPPID ) , "1052" ) Then
				LOGWRITE ( 1 , "Service stopped: " & $SSERVICE )
			Else
				LOGWRITE ( 1 , "Failed to stop service " & $SSERVICE & " (possible error)" )
			EndIf
		EndIf
		Local $IDELETEPID = Run ( "sc delete " & $SSERVICE , "" , @SW_HIDE , $STDERR_CHILD )
		$IWAITRESULT = ProcessWaitClose ( $IDELETEPID , $ITIMEOUT )
		If $IWAITRESULT = 0 Then
			ProcessClose ( $IDELETEPID )
			LOGWRITE ( 1 , "Warning: Failed to delete " & $SSERVICE & " - timed out after " & $ITIMEOUT & "ms" )
		Else
			Local $IDELETECODE = @error ? 1 : 0
			If $IDELETECODE = 0 Then
				LOGWRITE ( 1 , "Service deleted: " & $SSERVICE )
				$ISERVICESUCCESS += 1
			Else
				LOGWRITE ( 1 , "Failed to delete service " & $SSERVICE & " (possible error)" )
			EndIf
		EndIf
	Next
	Local $IFILESUCCESS = 0
	For $SPATH In $APATHS
		If $SPATH = "" Then ContinueLoop
		If FileExists ( $SPATH ) Then
			If StringInStr ( FileGetAttrib ( $SPATH ) , "D" ) Then
				If DirRemove ( $SPATH , 1 ) Then
					LOGWRITE ( 1 , "Deleted directory: " & $SPATH )
					$IFILESUCCESS += 1
				Else
					LOGWRITE ( 1 , "Failed to delete directory: " & $SPATH )
				EndIf
			Else
				If FileDelete ( $SPATH ) Then
					LOGWRITE ( 1 , "Deleted file: " & $SPATH )
					$IFILESUCCESS += 1
				Else
					LOGWRITE ( 1 , "Failed to delete file: " & $SPATH )
				EndIf
			EndIf
		Else
			LOGWRITE ( 1 , "File or folder not found: " & $SPATH )
		EndIf
	Next
	LOGWRITE ( 1 , "Initialising localised background sandbox and credential vault purge..." )
	Local $SACROCEFCACHE = @LocalAppDataDir & "\Adobe\AcroCef\Cache"
	If FileExists ( $SACROCEFCACHE ) Then
		If DirRemove ( $SACROCEFCACHE , 1 ) Then
			LOGWRITE ( 1 , "Purged localised Acrobat sandbox cache directory context: " & $SACROCEFCACHE )
		Else
			LOGWRITE ( 1 , "Warning: Acrobat web sandbox files locked or currently in use." )
		EndIf
	EndIf
	Local $SOOBECACHE = @LocalAppDataDir & "\Adobe\OOBE"
	If FileExists ( $SOOBECACHE ) Then
		If DirRemove ( $SOOBECACHE , 1 ) Then
			LOGWRITE ( 1 , "Purged local workstation user space workspace markers: " & $SOOBECACHE )
		EndIf
	EndIf
	RunWait ( "ipconfig /flushdns" , "" , @SW_HIDE )
	LOGWRITE ( 1 , "Local computer network resolution table flushed cleanly." )
	MEMOWRITE ( "AGS removal completed. Successfully processed " & $ISERVICESUCCESS & " of " & UBound ( $ASERVICES ) & " services and " & $IFILESUCCESS & " of " & UBound ( $APATHS ) & " files." )
	LOGWRITE ( 1 , "AGS removal completed. Services: " & $ISERVICESUCCESS & "/" & UBound ( $ASERVICES ) & ", Files: " & $IFILESUCCESS & "/" & UBound ( $APATHS ) & @CRLF )
	TOGGLELOG ( 1 )
	GUICtrlSetState ( $IDBTNREMOVEAGS , $GUI_ENABLE )
EndFunc
Func _FINDACROBATDCAGS ( )
	Local $ACANDIDATEROOTS [ 4 ]
	$ACANDIDATEROOTS [ 0 ] = $MYDEFPATH & "\Acrobat DC\Acrobat"
	Local $SINSTALLPATH = RegRead ( "HKEY_LOCAL_MACHINE\SOFTWARE\Adobe\Adobe Acrobat\DC\InstallPath" , "" )
	If Not @error And $SINSTALLPATH <> "" Then
		$ACANDIDATEROOTS [ 1 ] = StringRegExpReplace ( $SINSTALLPATH , "\\$" , "" )
	EndIf
	Local $SACROEXE = RegRead ( "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Acrobat.exe" , "" )
	If Not @error And $SACROEXE <> "" Then
		$ACANDIDATEROOTS [ 2 ] = StringRegExpReplace ( $SACROEXE , "\\[^\\]+$" , "" )
	EndIf
	$ACANDIDATEROOTS [ 3 ] = EnvGet ( "ProgramFiles" ) & "\Adobe\Acrobat DC\Acrobat"
	For $SROOT In $ACANDIDATEROOTS
		If $SROOT = "" Then ContinueLoop
		If FileExists ( $SROOT ) Then Return $SROOT & "\GC\AGSService.exe"
	Next
	Return ""
EndFunc
Func INSTALLAGSDUMMY ( )
	If Not _REQUIREADMIN ( "install the AGS placeholder" ) Then Return
	Local $IFILESUCCESS = 0 , $IREGSUCCESS = 0 , $ICONSENTFILESUCCESS = 0 , $ISERVICESUCCESS = 0
	GUICtrlSetState ( $IDBTNDUMMYAGS , $GUI_DISABLE )
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	MEMOWRITE ( @CRLF & "Installing AGS Redirection (Dummy Mode)..." & @CRLF & "---" & @CRLF & "Please wait..." )
	Local $PROGRAMFILES = EnvGet ( "ProgramFiles" )
	Local $AGSFOLDER = EnvGet ( "ProgramFiles(x86)" ) & "\Common Files\Adobe\AdobeGCClient"
	Local $ACROBATDCAGS = _FINDACROBATDCAGS ( )
	Local $AFILES = [ "AdobeGCClient.exe" , "AGMService.exe" , "AGSService.exe" ]
	Local $ASERVICES = [ "AGMService" , "AGSService" ]
	Local $NOTEPADPATH = @WindowsDir & "\System32\notepad.exe"
	Local $PUBLICCONSENTDIR = EnvGet ( "PUBLIC" ) & "\Documents\AdobeGCInfo"
	Local $PUBLICCONSENTFILE = $PUBLICCONSENTDIR & "\ConsentRecord"
	For $SFILE In $AFILES
		If ProcessExists ( $SFILE ) Then
			ProcessClose ( $SFILE )
			ProcessWaitClose ( $SFILE , 2000 )
			LOGWRITE ( 1 , "Terminated process: " & $SFILE )
		EndIf
	Next
	For $SSERVICE In $ASERVICES
		If RunWait ( "sc config " & $SSERVICE & " start= disabled" , "" , @SW_HIDE ) = 0 Then
			LOGWRITE ( 1 , "Service disabled: " & $SSERVICE )
			$ISERVICESUCCESS += 1
		EndIf
	Next
	If Not FileExists ( $AGSFOLDER ) Then DirCreate ( $AGSFOLDER )
	For $SFILE In $AFILES
		Local $DEST = $AGSFOLDER & "\" & $SFILE
		Local $SDEST_BAK = $DEST & ".bak"
		If FileExists ( $DEST ) And Not FileExists ( $SDEST_BAK ) Then
			If FileCopy ( $DEST , $SDEST_BAK , 0 ) Then
				LOGWRITE ( 1 , "Backed up: " & $DEST )
			Else
				LOGWRITE ( 1 , "Backup FAILED - skipping: " & $DEST )
				ContinueLoop
			EndIf
		EndIf
		FileSetAttrib ( $DEST , "-RASH" )
		If FileCopy ( $NOTEPADPATH , $DEST , 9 ) Then
			LOGWRITE ( 1 , "Dummy created at AdobeGCClient path: " & $DEST )
			$IFILESUCCESS += 1
		EndIf
	Next
	If $ACROBATDCAGS <> "" Then
		If ProcessExists ( "AGSService.exe" ) Then
			ProcessClose ( "AGSService.exe" )
			ProcessWaitClose ( "AGSService.exe" , 2000 )
		EndIf
		Local $SACROPARENT = StringRegExpReplace ( $ACROBATDCAGS , "\\[^\\]+$" , "" )
		If Not FileExists ( $SACROPARENT ) Then DirCreate ( $SACROPARENT )
		Local $SACROBAK = $ACROBATDCAGS & ".bak"
		If FileExists ( $ACROBATDCAGS ) And Not FileExists ( $SACROBAK ) Then
			If FileCopy ( $ACROBATDCAGS , $SACROBAK , 0 ) Then
				LOGWRITE ( 1 , "Backed up Acrobat DC AGS: " & $ACROBATDCAGS )
			Else
				LOGWRITE ( 1 , "Backup FAILED for Acrobat DC AGS - skipping: " & $ACROBATDCAGS )
				$ACROBATDCAGS = ""
			EndIf
		EndIf
		FileSetAttrib ( $ACROBATDCAGS , "-RASH" )
		If FileCopy ( $NOTEPADPATH , $ACROBATDCAGS , 9 ) Then
			LOGWRITE ( 1 , "Dummy created at Acrobat DC path: " & $ACROBATDCAGS )
			$IFILESUCCESS += 1
		Else
			LOGWRITE ( 1 , "Failed to dummy Acrobat DC AGSService.exe at: " & $ACROBATDCAGS )
		EndIf
	Else
		LOGWRITE ( 1 , "Acrobat DC not detected on this system - skipping its AGSService.exe." )
	EndIf
	Local $REGPATH = "HKEY_LOCAL_MACHINE\SOFTWARE\Adobe\Adobe Genuine Service\Consent\Retail"
	Local $SMULTISTRING = "UserType: GreenZone" & @LF & "Consent: Consented | DateAndTime: 1757294112 | DontAskAgain: Yes | ConsentedButtonText: OK | Retries: 0 | Pending: No"
	If RegWrite ( $REGPATH , "ConsentInfo" , "REG_MULTI_SZ" , $SMULTISTRING ) Then
		LOGWRITE ( 1 , "Registry patched to GreenZone" )
		$IREGSUCCESS = 1
	EndIf
	If Not FileExists ( $PUBLICCONSENTDIR ) Then DirCreate ( $PUBLICCONSENTDIR )
	FileSetAttrib ( $PUBLICCONSENTFILE , "-RASH" )
	Local $HFILE = FileOpen ( $PUBLICCONSENTFILE , 2 )
	If $HFILE <> + 4294967295 Then
		FileWriteLine ( $HFILE , "UserType: GreenZone | Source: 1757294112-CCD" )
		FileWriteLine ( $HFILE , "Consent: Consented | DateAndTime: 1757294112 | DontAskAgain: Yes | ConsentedButtonText: OK | Retries: 0 | Pending: No" )
		FileClose ( $HFILE )
		LOGWRITE ( 1 , "ConsentRecord file patched" )
		$ICONSENTFILESUCCESS = 1
	EndIf
	LOGWRITE ( 1 , "Initialising localised background sandbox and credential vault purge..." )
	Local $SACROCEFCACHE = @LocalAppDataDir & "\Adobe\AcroCef\Cache"
	If FileExists ( $SACROCEFCACHE ) Then
		If DirRemove ( $SACROCEFCACHE , 1 ) Then
			LOGWRITE ( 1 , "Purged localised Acrobat sandbox cache directory context: " & $SACROCEFCACHE )
		Else
			LOGWRITE ( 1 , "Warning: Acrobat web sandbox files locked or currently in use." )
		EndIf
	EndIf
	Local $SOOBECACHE = @LocalAppDataDir & "\Adobe\OOBE"
	If FileExists ( $SOOBECACHE ) Then
		If DirRemove ( $SOOBECACHE , 1 ) Then
			LOGWRITE ( 1 , "Purged local workstation user space workspace markers: " & $SOOBECACHE )
		EndIf
	EndIf
	RunWait ( "ipconfig /flushdns" , "" , @SW_HIDE )
	LOGWRITE ( 1 , "Local computer network resolution table flushed cleanly." )
	MEMOWRITE ( "AGS Redirection completed. Services Disabled: " & $ISERVICESUCCESS & ", Dummies: " & $IFILESUCCESS & ", Registry: " & ( $IREGSUCCESS ? "OK" : "Failed" ) & ", Consent File: " & ( $ICONSENTFILESUCCESS ? "OK" : "Failed" ) )
	LOGWRITE ( 1 , "AGS Dummy Mode completed. Files: " & $IFILESUCCESS & ", Reg: " & $IREGSUCCESS & ", File: " & $ICONSENTFILESUCCESS & @CRLF )
	TOGGLELOG ( 1 )
	GUICtrlSetState ( $IDBTNDUMMYAGS , $GUI_ENABLE )
	GUICtrlSetState ( $IDBTNRESTOREAGS , $GUI_ENABLE )
EndFunc
Func RESTOREAGSDUMMY ( )
	If Not _REQUIREADMIN ( "restore the AGS files" ) Then Return
	GUICtrlSetState ( $IDBTNRESTOREAGS , $GUI_DISABLE )
	GUICtrlSetState ( $IDBTNDUMMYAGS , $GUI_DISABLE )
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	MEMOWRITE ( @CRLF & "Restore AGS - restoring original files from backup..." & @CRLF & "---" & @CRLF & "Please wait..." )
	Local $AGSFOLDER = EnvGet ( "ProgramFiles(x86)" ) & "\Common Files\Adobe\AdobeGCClient"
	Local $ACROBATDCAGS = _FINDACROBATDCAGS ( )
	Local $AAGSFILES = [ "AdobeGCClient.exe" , "AGMService.exe" , "AGSService.exe" ]
	Local $ATARGETS
	For $SF In $AAGSFILES
		_ARRAYADD ( $ATARGETS , $AGSFOLDER & "\" & $SF )
	Next
	If $ACROBATDCAGS <> "" Then _ARRAYADD ( $ATARGETS , $ACROBATDCAGS )
	Local $BANYBAK = False
	For $I = 0 To UBound ( $ATARGETS ) + 4294967295
		If FileExists ( $ATARGETS [ $I ] & ".bak" ) Then
			$BANYBAK = True
			ExitLoop
		EndIf
	Next
	If Not $BANYBAK Then
		MEMOWRITE ( @CRLF & "Restore AGS: No backup files found." & @CRLF & @CRLF & "No backup files (.bak) found for AGS components." & @CRLF & "To restore original files, use the Creative Cloud App Uninstaller Tool to repair Creative Cloud Desktop." )
		LOGWRITE ( 1 , "Restore AGS: No .bak files found. Use CC App Uninstaller Tool to repair Creative Cloud Desktop." & @CRLF )
		TOGGLELOG ( 1 )
		GUICtrlSetState ( $IDBTNRESTOREAGS , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNDUMMYAGS , $GUI_ENABLE )
		Return
	EndIf
	Local $APROCS = [ "AdobeGCClient.exe" , "AGMService.exe" , "AGSService.exe" ]
	For $SPROC In $APROCS
		If ProcessExists ( $SPROC ) Then
			ProcessClose ( $SPROC )
			ProcessWaitClose ( $SPROC , 2000 )
			LOGWRITE ( 1 , "Terminated process: " & $SPROC )
		EndIf
	Next
	Local $IRESTORED = 0 , $ISKIPPED = 0 , $IFAILED = 0
	For $I = 0 To UBound ( $ATARGETS ) + 4294967295
		Local $STARGET = $ATARGETS [ $I ]
		Local $SBACKUP = $STARGET & ".bak"
		If Not FileExists ( $SBACKUP ) Then
			LOGWRITE ( 1 , "No backup found - skipping: " & $STARGET )
			$ISKIPPED += 1
			ContinueLoop
		EndIf
		_VERIFYBACKUPAGAINSTLEDGER ( $STARGET , $SBACKUP )
		FileSetAttrib ( $STARGET , "-RASH" )
		If FileCopy ( $SBACKUP , $STARGET , 9 ) Then
			FileDelete ( $SBACKUP )
			LOGWRITE ( 1 , "Restored: " & $STARGET )
			$IRESTORED += 1
		Else
			LOGWRITE ( 1 , "Restore FAILED: " & $STARGET )
			$IFAILED += 1
		EndIf
	Next
	LOGWRITE ( 1 , "Initialising localised background sandbox and credential vault purge..." )
	Local $SACROCEFCACHE = @LocalAppDataDir & "\Adobe\AcroCef\Cache"
	If FileExists ( $SACROCEFCACHE ) Then
		If DirRemove ( $SACROCEFCACHE , 1 ) Then
			LOGWRITE ( 1 , "Purged localised Acrobat sandbox cache directory context: " & $SACROCEFCACHE )
		Else
			LOGWRITE ( 1 , "Warning: Acrobat web sandbox files locked or currently in use." )
		EndIf
	EndIf
	Local $SOOBECACHE = @LocalAppDataDir & "\Adobe\OOBE"
	If FileExists ( $SOOBECACHE ) Then
		If DirRemove ( $SOOBECACHE , 1 ) Then
			LOGWRITE ( 1 , "Purged local workstation user space workspace markers: " & $SOOBECACHE )
		EndIf
	EndIf
	RunWait ( "ipconfig /flushdns" , "" , @SW_HIDE )
	LOGWRITE ( 1 , "Local computer network resolution table flushed cleanly." )
	Local $SSUMMARY = "Restore AGS completed.  Restored: " & $IRESTORED & "  Skipped (no .bak): " & $ISKIPPED & "  Failed: " & $IFAILED
	MEMOWRITE ( $SSUMMARY )
	LOGWRITE ( 1 , $SSUMMARY & @CRLF )
	TOGGLELOG ( 1 )
	GUICtrlSetState ( $IDBTNRESTOREAGS , $GUI_DISABLE )
	GUICtrlSetState ( $IDBTNDUMMYAGS , $GUI_ENABLE )
EndFunc
Func REMOVEHOSTSENTRIES ( )
	If Not _REQUIREADMIN ( "modify the Windows hosts file" ) Then Return
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	Local $SHOSTSPATH = @WindowsDir & "\System32\drivers\etc\hosts"
	Local $STEMPHOSTS = @TempDir & "\temp_hosts_remove.tmp"
	Local $SMARKERSTART = "# START - Adobe Blocklist"
	Local $SMARKEREND = "# END - Adobe Blocklist"
	FileSetAttrib ( $SHOSTSPATH , "-R" )
	Local $SHOSTSCONTENT = FileRead ( $SHOSTSPATH )
	If @error Then
		MEMOWRITE ( "Error reading hosts file." & @CRLF )
		FileSetAttrib ( $SHOSTSPATH , "+R" )
		Return False
	EndIf
	If Not StringInStr ( $SHOSTSCONTENT , $SMARKERSTART ) Or Not StringInStr ( $SHOSTSCONTENT , $SMARKEREND ) Then
		LOGWRITE ( 1 , "No entries to remove." & @CRLF )
		FileSetAttrib ( $SHOSTSPATH , "+R" )
		TOGGLELOG ( 1 )
		Return True
	EndIf
	$SHOSTSCONTENT = StringRegExpReplace ( $SHOSTSCONTENT , "(?s)" & $SMARKERSTART & ".*?" & $SMARKEREND , "" )
	Local $HTEMPFILE = FileOpen ( $STEMPHOSTS , 2 )
	If $HTEMPFILE = + 4294967295 Then
		MEMOWRITE ( "Error creating temp hosts file for removal." & @CRLF )
		FileSetAttrib ( $SHOSTSPATH , "+R" )
		Return False
	EndIf
	FileWrite ( $HTEMPFILE , $SHOSTSCONTENT )
	FileClose ( $HTEMPFILE )
	If Not FileCopy ( $STEMPHOSTS , $SHOSTSPATH , 1 ) Then
		MEMOWRITE ( "Error writing updated hosts file." & @CRLF )
		MEMOWRITE ( "Attempting to copy from: " & $STEMPHOSTS & " to: " & $SHOSTSPATH & @CRLF )
		FileDelete ( $STEMPHOSTS )
		FileSetAttrib ( $SHOSTSPATH , "+R" )
		Return False
	EndIf
	FileDelete ( $STEMPHOSTS )
	FileSetAttrib ( $SHOSTSPATH , "+R" )
	LOGWRITE ( 1 , "Hosts file cleaned of existing entries." & @CRLF )
	TOGGLELOG ( 1 )
	Return True
EndFunc
Func SCANDNSCACHE ( ByRef $SHOSTSCONTENT )
	Local $SMARKERSTART = "# START - Adobe Blocklist"
	Local $SMARKEREND = "# END - Adobe Blocklist"
	Local $SBLOCKSECTION = StringRegExp ( $SHOSTSCONTENT , "(?s)" & $SMARKERSTART & "(.*?)" & $SMARKEREND , 1 )
	If @error Or UBound ( $SBLOCKSECTION ) = 0 Then
		MEMOWRITE ( "Error parsing blocklist from hosts content." & @CRLF )
		Return 0
	EndIf
	Local $ACURRENTDOMAINS = StringSplit ( StringStripWS ( $SBLOCKSECTION [ 0 ] , 8 ) , @CRLF , 2 )
	Local $AHOSTSDOMAINS [ 0 ]
	For $I = 0 To UBound ( $ACURRENTDOMAINS ) + 4294967295
		Local $SLINE = StringStripWS ( $ACURRENTDOMAINS [ $I ] , 3 )
		If StringRegExp ( $SLINE , "^\d+\.\d+\.\d+\.\d+\s+(.+)$" ) Then
			_ARRAYADD ( $AHOSTSDOMAINS , StringRegExpReplace ( $SLINE , "^\d+\.\d+\.\d+\.\d+\s+(.+)$" , "$1" ) )
		EndIf
	Next
	_ARRAYSORT ( $AHOSTSDOMAINS )
	_ARRAYUNIQUE ( $AHOSTSDOMAINS )
	Local $STEMPDNS = @TempDir & "\dns_cache.txt"
	Local $IPID = Run ( @ComSpec & " /c ipconfig /displaydns > " & $STEMPDNS , "" , @SW_HIDE )
	Local $ITIMEOUT = 5000
	Local $IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		MEMOWRITE ( "Warning: ipconfig /displaydns timed out after " & $ITIMEOUT & "ms." & @CRLF )
	EndIf
	Local $SDNSCACHE = FileRead ( $STEMPDNS )
	If @error Then
		MEMOWRITE ( "Error reading DNS cache." & @CRLF )
		FileDelete ( $STEMPDNS )
		Return 0
	EndIf
	FileDelete ( $STEMPDNS )
	Local $ADNSDOMAINS = StringRegExp ( $SDNSCACHE , "Record Name[^\n]*?\n\s*:\s*([^\n]*(?:adobestats\.io|ic\.adobe\.io)[^\n]*)" , 3 )
	If UBound ( $ADNSDOMAINS ) = 0 Then
		Return 0
	EndIf
	_ARRAYSORT ( $ADNSDOMAINS )
	_ARRAYUNIQUE ( $ADNSDOMAINS )
	Local $ANEWDOMAINS [ 0 ]
	For $I = 0 To UBound ( $ADNSDOMAINS ) + 4294967295
		Local $SDOMAIN = StringStripWS ( $ADNSDOMAINS [ $I ] , 3 )
		If _ARRAYSEARCH ( $AHOSTSDOMAINS , $SDOMAIN ) = + 4294967295 Then
			_ARRAYADD ( $ANEWDOMAINS , $SDOMAIN )
		EndIf
	Next
	If UBound ( $ANEWDOMAINS ) = 0 Then
		Return 0
	EndIf
	Local $SPROMPT = "Found " & UBound ( $ANEWDOMAINS ) & " new domain(s) in DNS cache:" & @CRLF & _ARRAYTOSTRING ( $ANEWDOMAINS , @CRLF ) & @CRLF & "Add to hosts file?"
	Local $IRESPONSE = MsgBox ( $MB_YESNO + $MB_ICONQUESTION , "New Domains Detected" , $SPROMPT )
	If $IRESPONSE = $IDNO Then
		MEMOWRITE ( "User declined to add new DNS domains." & @CRLF )
		Return 0
	EndIf
	Return $ANEWDOMAINS
EndFunc
Func _RUNGETOUTPUT ( $SCMD )
	Local $IPID = Run ( @ComSpec & " /c " & $SCMD , "" , @SW_HIDE , BitOR ( $STDOUT_CHILD , $STDERR_CHILD ) )
	If @error Or $IPID = 0 Then Return SetError ( 1 , 0 , "" )
	Local $SOUTPUT = ""
	While ProcessExists ( $IPID )
		$SOUTPUT &= StdoutRead ( $IPID )
		$SOUTPUT &= StderrRead ( $IPID )
		Sleep ( 50 )
	WEnd
	$SOUTPUT &= StdoutRead ( $IPID )
	$SOUTPUT &= StderrRead ( $IPID )
	Return $SOUTPUT
EndFunc
Func _ISHOSTSAUTOUPDATEINSTALLED ( )
	Local $IEXIT = RunWait ( @ComSpec & " /c schtasks /query /tn """ & $G_SHAU_TASK_NAME & """ >nul 2>&1" , "" , @SW_HIDE )
	Return ( $IEXIT = 0 )
EndFunc
Func _GETHOSTSAUTOUPDATEMETHOD ( )
	If Not _ISHOSTSAUTOUPDATEINSTALLED ( ) Then Return $G_IHAU_METHOD_NONE
	Local $SXML = _RUNGETOUTPUT ( "schtasks /query /tn """ & $G_SHAU_TASK_NAME & """ /xml" )
	If StringInStr ( $SXML , "UpdateHostsFile.ps1" ) Then Return $G_IHAU_METHOD_ADVANCED
	If StringInStr ( $SXML , "-updatehosts" ) Then Return $G_IHAU_METHOD_BASIC
	Return $G_IHAU_METHOD_NONE
EndFunc
Func _SETUPHOSTSAUTOUPDATE ( $IMETHOD , $SDAILYTIME = "00:00" )
	If Not IsAdmin ( ) Then Return SetError ( 1 , 0 , False )
	Local $SGENPEXEPATH = @ScriptFullPath
	If $IMETHOD = $G_IHAU_METHOD_BASIC Then
		If StringInStr ( $SGENPEXEPATH , "\Users\" ) Or StringInStr ( $SGENPEXEPATH , "\Desktop\" ) Or StringInStr ( $SGENPEXEPATH , "\Documents\" ) Or StringInStr ( $SGENPEXEPATH , "\Downloads\" ) Then
			Local $IANS = MsgBox ( BitOR ( $MB_YESNO , $MB_ICONWARNING ) , "Hosts Auto-Update Setup" , "GenP appears to be in a user-specific folder:" & @CRLF & $SGENPEXEPATH & @CRLF & @CRLF & "The scheduled task runs as SYSTEM, which usually cannot reach" & @CRLF & "user folders. The task will be created but will likely fail when" & @CRLF & "it tries to run." & @CRLF & @CRLF & "Recommended: move GenP to a root folder like C:\GenP\ first." & @CRLF & @CRLF & "Proceed anyway?" )
			If $IANS <> $IDYES Then Return SetError ( 2 , 0 , False )
		EndIf
	EndIf
	If $IMETHOD = $G_IHAU_METHOD_ADVANCED Then
		Local $BDEPLOYED = FileInstall ( "resources\UpdateHostsFile.ps1" , $G_SHAU_PS1_TARGET , 1 )
		If Not $BDEPLOYED Or Not FileExists ( $G_SHAU_PS1_TARGET ) Then
			Return SetError ( 4 , 0 , False )
		EndIf
		Local $SPS1CONTENT = FileRead ( $G_SHAU_PS1_TARGET )
		$SPS1CONTENT = StringReplace ( $SPS1CONTENT , "__GENP_PATH__" , $SGENPEXEPATH )
		Local $HPS1 = FileOpen ( $G_SHAU_PS1_TARGET , 2 )
		If $HPS1 = + 4294967295 Then Return SetError ( 4 , 0 , False )
		FileWrite ( $HPS1 , $SPS1CONTENT )
		FileClose ( $HPS1 )
	EndIf
	Local $SCMD
	If $IMETHOD = $G_IHAU_METHOD_BASIC Then
		Local $STASKRUN = "\""" & $SGENPEXEPATH & "\"" -updatehosts"
		$SCMD = "schtasks /create /F /TN """ & $G_SHAU_TASK_NAME & """ " & "/TR """ & $STASKRUN & """ " & "/SC DAILY /ST " & $SDAILYTIME & " " & "/RU SYSTEM /RL HIGHEST"
	Else
		Local $STASKRUN = "powershell.exe -ExecutionPolicy Bypass -File \""" & $G_SHAU_PS1_TARGET & "\"""
		$SCMD = "schtasks /create /F /TN """ & $G_SHAU_TASK_NAME & """ " & "/TR """ & $STASKRUN & """ " & "/SC HOURLY /MO 3 " & "/RU SYSTEM /RL HIGHEST"
	EndIf
	RunWait ( @ComSpec & " /c schtasks /delete /F /TN """ & $G_SHAU_TASK_NAME & """ >nul 2>&1" , "" , @SW_HIDE )
	Local $IEXIT = RunWait ( @ComSpec & " /c " & $SCMD , "" , @SW_HIDE )
	If $IEXIT <> 0 Then Return SetError ( 3 , $IEXIT , False )
	If Not _ISHOSTSAUTOUPDATEINSTALLED ( ) Then Return SetError ( 5 , 0 , False )
	RunWait ( @ComSpec & " /c schtasks /run /TN """ & $G_SHAU_TASK_NAME & """" , "" , @SW_HIDE )
	Return True
EndFunc
Func _REMOVEHOSTSAUTOUPDATE ( $BALSOREMOVEADVANCEDFILES = True )
	If Not _ISHOSTSAUTOUPDATEINSTALLED ( ) Then
		If $BALSOREMOVEADVANCEDFILES Then
			If FileExists ( $G_SHAU_PS1_TARGET ) Then FileDelete ( $G_SHAU_PS1_TARGET )
			If FileExists ( $G_SHAU_LOG_TARGET ) Then FileDelete ( $G_SHAU_LOG_TARGET )
		EndIf
		Return True
	EndIf
	If Not IsAdmin ( ) Then Return SetError ( 1 , 0 , False )
	Local $IEXIT = RunWait ( @ComSpec & " /c schtasks /delete /F /TN """ & $G_SHAU_TASK_NAME & """" , "" , @SW_HIDE )
	If $IEXIT <> 0 Then Return SetError ( 2 , $IEXIT , False )
	If _ISHOSTSAUTOUPDATEINSTALLED ( ) Then Return SetError ( 3 , 0 , False )
	If $BALSOREMOVEADVANCEDFILES Then
		If FileExists ( $G_SHAU_PS1_TARGET ) Then FileDelete ( $G_SHAU_PS1_TARGET )
		If FileExists ( $G_SHAU_LOG_TARGET ) Then FileDelete ( $G_SHAU_LOG_TARGET )
	EndIf
	Return True
EndFunc
Func _RUNHOSTSAUTOUPDATENOW ( )
	If Not _ISHOSTSAUTOUPDATEINSTALLED ( ) Then Return False
	Local $IEXIT = RunWait ( @ComSpec & " /c schtasks /run /TN """ & $G_SHAU_TASK_NAME & """" , "" , @SW_HIDE )
	Return ( $IEXIT = 0 )
EndFunc
Func _ISGUDECLEANUPINSTALLED ( )
	Local $IEXIT = RunWait ( @ComSpec & " /c schtasks /query /TN """ & $G_SGUDE_TASK_NAME & """ >nul 2>&1" , "" , @SW_HIDE )
	Return ( $IEXIT = 0 )
EndFunc
Func _SETUPGUDECLEANUP ( $SDRIVES )
	If Not IsAdmin ( ) Then Return SetError ( 1 , 0 , False )
	If Not FileExists ( $G_SGUDE_DIR ) Then DirCreate ( $G_SGUDE_DIR )
	RunWait ( @ComSpec & " /c schtasks /delete /F /TN """ & $G_SGUDE_TASK_NAME & """ >nul 2>&1" , "" , @SW_HIDE )
	Local $BDEPLOYED = FileInstall ( "resources\RemoveGudeLogs.ps1" , $G_SGUDE_PS1_TARGET , 1 )
	If Not $BDEPLOYED Or Not FileExists ( $G_SGUDE_PS1_TARGET ) Then Return SetError ( 2 , 0 , False )
	Local $SCONTENT = FileRead ( $G_SGUDE_PS1_TARGET )
	$SCONTENT = StringReplace ( $SCONTENT , "__DRIVES__" , $SDRIVES )
	Local $HFILE = FileOpen ( $G_SGUDE_PS1_TARGET , 2 )
	If $HFILE = + 4294967295 Then Return SetError ( 3 , 0 , False )
	FileWrite ( $HFILE , $SCONTENT )
	FileClose ( $HFILE )
	IniWrite ( $SINIPATH , "Options" , "GudeCleanupDrives" , $SDRIVES )
	Local $SRUN = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & $G_SGUDE_PS1_TARGET & """"
	Local $SCMD = "schtasks /create /F /TN """ & $G_SGUDE_TASK_NAME & """ " & "/TR """ & $SRUN & """ " & "/SC HOURLY /MO 3 " & "/RU SYSTEM /RL HIGHEST"
	Local $IEXIT = RunWait ( @ComSpec & " /c " & $SCMD , "" , @SW_HIDE )
	If $IEXIT <> 0 Then Return SetError ( 4 , $IEXIT , False )
	Local $SPATCH = "$t = Get-ScheduledTask -TaskName '" & $G_SGUDE_TASK_NAME & "'; " & "$t.Settings.StartWhenAvailable = $true; " & "Set-ScheduledTask -TaskName '" & $G_SGUDE_TASK_NAME & "' -Settings $t.Settings"
	RunWait ( "powershell.exe -NoProfile -ExecutionPolicy Bypass -Command """ & $SPATCH & """" , "" , @SW_HIDE )
	RunWait ( @ComSpec & " /c schtasks /run /TN """ & $G_SGUDE_TASK_NAME & """" , "" , @SW_HIDE )
	Return True
EndFunc
Func _REMOVEGUDECLEANUP ( )
	RunWait ( @ComSpec & " /c schtasks /delete /F /TN """ & $G_SGUDE_TASK_NAME & """ >nul 2>&1" , "" , @SW_HIDE )
	If FileExists ( $G_SGUDE_DIR ) Then DirRemove ( $G_SGUDE_DIR , 1 )
	IniDelete ( $SINIPATH , "Options" , "GudeCleanupDrives" )
	Return True
EndFunc
Func _GUDECLEANUPDRIVESELECTGUI ( )
	Local $AALLDRIVES = DriveGetDrive ( "Fixed" )
	If @error Or Not IsArray ( $AALLDRIVES ) Or $AALLDRIVES [ 0 ] = 0 Then Return ""
	Local $SPATHDRIVE = StringUpper ( StringLeft ( $MYDEFPATH , 1 ) )
	Local $ICOUNT = $AALLDRIVES [ 0 ]
	Local $IW = 320 , $IH = 74 + ( $ICOUNT * 28 ) + 50
	Local $APOS = WinGetPos ( $MYHGUI )
	Local $HGUI = GUICreate ( "Gude Log Cleanup" , $IW , $IH , $APOS [ 0 ] + ( $APOS [ 2 ] - $IW ) / 2 , $APOS [ 1 ] + ( $APOS [ 3 ] - $IH ) / 2 , BitOR ( $WS_POPUP , $WS_CAPTION , $WS_SYSMENU ) , $WS_EX_TOPMOST )
	GUISetFont ( 9 , 400 , 0 , "Segoe UI" , $HGUI )
	GUISetIcon ( @ScriptDir & "\Skull.ico" , 0 , $HGUI )
	GUICtrlCreateLabel ( "Select drives to scan for gude log files:" , 12 , 12 , $IW + 4294967272 , 18 )
	Local $ACHECKBOXES [ $ICOUNT ]
	Local $IY = 36
	For $I = 1 To $ICOUNT
		Local $SDL = StringUpper ( StringLeft ( $AALLDRIVES [ $I ] , 1 ) )
		Local $SLBL = $SDL & ":"
		Local $SDRIVELABEL = DriveGetLabel ( $SDL & ":\" )
		If $SDRIVELABEL <> "" Then $SLBL &= "  (" & $SDRIVELABEL & ")"
		$ACHECKBOXES [ $I + 4294967295 ] = GUICtrlCreateCheckbox ( $SLBL , 20 , $IY , $IW + 4294967256 , 24 )
		If $SDL = "C" Or $SDL = $SPATHDRIVE Then
			GUICtrlSetState ( $ACHECKBOXES [ $I + 4294967295 ] , $GUI_CHECKED )
		EndIf
		$IY += 28
	Next
	Local $IDBTNOK = GUICtrlCreateButton ( "Set Up" , 40 , $IY + 8 , 90 , 28 )
	Local $IDBTNCANCEL = GUICtrlCreateButton ( "Skip" , 190 , $IY + 8 , 90 , 28 )
	GUISetState ( @SW_DISABLE , $MYHGUI )
	GUISetState ( @SW_SHOW , $HGUI )
	Local $SRESULT = ""
	While True
		Local $NMSG = GUIGetMsg ( )
		Switch $NMSG
		Case $GUI_EVENT_CLOSE , $IDBTNCANCEL
			ExitLoop
		Case $IDBTNOK
			For $I = 0 To $ICOUNT + 4294967295
				If GUICtrlRead ( $ACHECKBOXES [ $I ] ) = $GUI_CHECKED Then
					Local $SDRIVE = StringUpper ( StringLeft ( $AALLDRIVES [ $I + 1 ] , 1 ) )
					$SRESULT &= ( $SRESULT = "" ? "" : "," ) & $SDRIVE
				EndIf
			Next
			ExitLoop
		EndSwitch
	WEnd
	GUISetState ( @SW_ENABLE , $MYHGUI )
	GUIDelete ( $HGUI )
	Return $SRESULT
EndFunc
Func _SHOWGUDESETUPPROMPT ( )
	Local $IANS = MsgBox ( BitOR ( $MB_YESNOCANCEL , $MB_ICONQUESTION , $MB_SYSTEMMODAL ) , "Gude Log Cleanup" , "For some users the Good patch can cause Adobe to generate" & @CRLF & "gude-YYYY-MM-DD.log files in Adobe folders each time the" & @CRLF & "patched app is opened. These are harmless side effects" & @CRLF & "and can be removed automatically." & @CRLF & @CRLF & "GenP can add a scheduled task to remove them every 3 hours" & @CRLF & "and at each Windows login." & @CRLF & @CRLF & "Yes - select drives and set up the task" & @CRLF & "No - skip (won't be asked again)" & @CRLF & "Cancel - remind me next time" )
	Select
	Case $IANS = $IDYES
		Local $SDRIVES = _GUDECLEANUPDRIVESELECTGUI ( )
		If $SDRIVES <> "" Then
			If _SETUPGUDECLEANUP ( $SDRIVES ) Then
				MEMOWRITE ( @CRLF & "Gude Log Cleanup scheduled task set up for drive(s): " & $SDRIVES & "." )
				MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Gude Log Cleanup" , "Scheduled task added successfully." & @CRLF & @CRLF & "Drive(s) selected: " & $SDRIVES & @CRLF & "The task will run every 3 hours and at each Windows login." )
			Else
				MEMOWRITE ( @CRLF & "Error: could not set up Gude Log Cleanup task (code " & @error & ")." )
				MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Gude Log Cleanup" , "Failed to add the scheduled task (error code " & @error & ")." & @CRLF & @CRLF & "Check that GenP is running as Administrator." )
			EndIf
		EndIf
	Case $IANS = $IDNO
		IniWrite ( $SINIPATH , "Options" , "GudeDismissed" , "1" )
	EndSelect
EndFunc
Func _SHOWGUDEREMOVEPROMPT ( )
	Local $IANS = MsgBox ( BitOR ( $MB_YESNOCANCEL , $MB_ICONQUESTION , $MB_SYSTEMMODAL ) , "Gude Log Cleanup" , "The Gude Log Cleanup scheduled task is still active." & @CRLF & @CRLF & "Since you have disabled the Good patch, would you" & @CRLF & "like to remove the Gude Log Cleanup task as well?" & @CRLF & @CRLF & "Yes - remove the scheduled task" & @CRLF & "No - keep it running (won't be asked again)" & @CRLF & "Cancel - remind me next time" )
	Select
	Case $IANS = $IDYES
		_REMOVEGUDECLEANUP ( )
		MEMOWRITE ( @CRLF & "Gude Log Cleanup scheduled task removed." )
		MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Gude Log Cleanup" , "Scheduled task removed successfully." )
	Case $IANS = $IDNO
		IniWrite ( $SINIPATH , "Options" , "GudeDismissedRemove" , "1" )
	EndSelect
EndFunc
Func _SHOWHOSTSAUTOUPDATEDIALOG ( )
	Local $IW = 520
	Local $IH = 400
	Local $HPARENT = WinGetHandle ( "[ACTIVE]" )
	Local $HDLG = GUICreate ( "Hosts Schedule Updates" , $IW , $IH , + 4294967295 , + 4294967295 , BitOR ( $WS_CAPTION , $WS_POPUPWINDOW , $WS_SYSMENU ) , + 4294967295 , $HPARENT )
	GUISetIcon ( @ScriptDir & "\Skull.ico" , 0 , $HDLG )
	GUISetFont ( 9 , 400 , 0 , "Segoe UI" , $HDLG )
	GUICtrlCreateLabel ( "Status:" , 15 , 15 , 50 , 18 )
	Local $IDLBLSTATUS = GUICtrlCreateLabel ( "(checking...)" , 70 , 15 , 430 , 18 )
	GUICtrlSetFont ( $IDLBLSTATUS , 9 , 700 )
	GUICtrlCreateGroup ( "Method" , 15 , 45 , 490 , 175 )
	Local $IDRADIOBASIC = GUICtrlCreateRadio ( "Basic - daily refresh, simple" , 30 , 70 , 460 , 22 )
	GUICtrlCreateLabel ( "Runs GenP.exe -updatehosts once a day. No backup, no recovery." & @CRLF & "Same effect as clicking the Update Hosts button at the scheduled time." , 50 , 92 , 450 , 32 )
	Local $IDRADIOADVANCED = GUICtrlCreateRadio ( "Advanced - 3-hourly with backup, recovery, custom-entry merge" , 30 , 130 , 460 , 22 )
	GUICtrlCreateLabel ( "Runs every 3 hours via PowerShell script. Backs up hosts before each" & @CRLF & "update, verifies the new list, reverts on failure, logs everything." & @CRLF & "Merges entries from hosts.plain (if present) so custom entries survive." , 50 , 152 , 450 , 60 )
	GUICtrlCreateGroup ( "" , + 4294967197 , + 4294967197 , 1 , 1 )
	GUICtrlSetState ( $IDRADIOBASIC , $GUI_CHECKED )
	GUICtrlCreateLabel ( "Advanced method only: to preserve your own (non-Adobe) hosts entries," & @CRLF & "create the file " & @WindowsDir & "\System32\drivers\etc\hosts.plain" & @CRLF & "with those entries. The script merges them on each run." , 15 , 230 , 490 , 50 )
	Local $IDBTNSETUP = GUICtrlCreateButton ( "Setup" , 15 , 290 , 110 , 32 )
	Local $IDBTNRUNNOW = GUICtrlCreateButton ( "Run Now" , 135 , 290 , 110 , 32 )
	Local $IDBTNREMOVE = GUICtrlCreateButton ( "Remove" , 255 , 290 , 110 , 32 )
	Local $IDBTNCLOSE = GUICtrlCreateButton ( "Close" , 395 , 290 , 110 , 32 )
	_REFRESHAUTOUPDATEDIALOGSTATUS ( $IDLBLSTATUS , $IDBTNRUNNOW , $IDBTNREMOVE )
	GUISetState ( @SW_SHOW , $HDLG )
	Local $BEXIT = False
	Local $IMSG
	Local $IMETHOD
	Local $BOK
	Local $IERR
	Local $SMSG
	Local $SSUCCESSMSG
	While Not $BEXIT
		$IMSG = GUIGetMsg ( )
		Switch $IMSG
		Case $GUI_EVENT_CLOSE , $IDBTNCLOSE
			$BEXIT = True
		Case $IDBTNSETUP
			If BitAND ( GUICtrlRead ( $IDRADIOADVANCED ) , $GUI_CHECKED ) = $GUI_CHECKED Then
				$IMETHOD = $G_IHAU_METHOD_ADVANCED
			Else
				$IMETHOD = $G_IHAU_METHOD_BASIC
			EndIf
			$BOK = _SETUPHOSTSAUTOUPDATE ( $IMETHOD , "00:00" )
			If $BOK Then
				If $IMETHOD = $G_IHAU_METHOD_BASIC Then
					$SSUCCESSMSG = "Will refresh daily at 00:00."
				Else
					$SSUCCESSMSG = "Will refresh every 3 hours."
				EndIf
				MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Setup complete" , "Scheduled task created." & @CRLF & @CRLF & $SSUCCESSMSG )
			Else
				$IERR = @error
				$SMSG = "Setup failed."
				Switch $IERR
				Case 1
					$SMSG = "GenP must be running as Administrator."
				Case 2
					$SMSG = "Setup cancelled - GenP path is in a user folder."
				Case 3
					$SMSG = "schtasks command failed (exit code " & @extended & ")."
				Case 4
					$SMSG = "Advanced method: failed to deploy UpdateHostsFile.ps1." & @CRLF & "Check that the file was bundled into the GenP build."
				Case 5
					$SMSG = "Task creation reported success but task is not visible." & @CRLF & "Check Task Scheduler manually."
				EndSwitch
				MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Setup failed" , $SMSG )
			EndIf
			_REFRESHAUTOUPDATEDIALOGSTATUS ( $IDLBLSTATUS , $IDBTNRUNNOW , $IDBTNREMOVE )
		Case $IDBTNRUNNOW
			If _RUNHOSTSAUTOUPDATENOW ( ) Then
				Local $ILOGBEFORE = 0
				If FileExists ( $G_SHAU_LOG_TARGET ) Then $ILOGBEFORE = FileGetTime ( $G_SHAU_LOG_TARGET , 1 , 1 )
				Local $HRUNTIMER = TimerInit ( )
				Local $BCHANGED = False
				While TimerDiff ( $HRUNTIMER ) < 8000
					If FileExists ( $G_SHAU_LOG_TARGET ) Then
						Local $ILOGAFTER = FileGetTime ( $G_SHAU_LOG_TARGET , 1 , 1 )
						If $ILOGAFTER > $ILOGBEFORE Then
							$BCHANGED = True
							ExitLoop
						EndIf
					EndIf
					Sleep ( 400 )
				WEnd
				If $BCHANGED Then
					Local $SLASTLINE = ""
					Local $HLOG = FileOpen ( $G_SHAU_LOG_TARGET , 0 )
					If $HLOG <> + 4294967295 Then
						Local $SALL = FileRead ( $HLOG )
						FileClose ( $HLOG )
						Local $ALINES = StringSplit ( StringStripCR ( $SALL ) , @LF )
						For $I = $ALINES [ 0 ] To 1 Step + 4294967295
							If StringStripWS ( $ALINES [ $I ] , 3 ) <> "" Then
								$SLASTLINE = StringStripWS ( $ALINES [ $I ] , 1 + 2 )
								ExitLoop
							EndIf
						Next
					EndIf
					MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Run Now" , "Task completed." & @CRLF & @CRLF & "Last log line:" & @CRLF & $SLASTLINE )
				Else
					MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING ) , "Run Now" , "Task triggered but no log update detected in 8 seconds." & @CRLF & "It may still be running - check the log file in a moment:" & @CRLF & $G_SHAU_LOG_TARGET )
				EndIf
			Else
				MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Run Now" , "Could not trigger the task. Is it installed and are you Admin?" )
			EndIf
		Case $IDBTNREMOVE
			If MsgBox ( BitOR ( $MB_YESNO , $MB_ICONWARNING ) , "Remove" , "Remove the scheduled task?" & @CRLF & "(Advanced method: also removes UpdateHostsFile.ps1 and its log.)" ) = $IDYES Then
				If _REMOVEHOSTSAUTOUPDATE ( True ) Then
					MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION ) , "Removed" , "Scheduled task removed." )
				Else
					MsgBox ( BitOR ( $MB_OK , $MB_ICONERROR ) , "Remove" , "Removal failed (@error=" & @error & ")." )
				EndIf
				_REFRESHAUTOUPDATEDIALOGSTATUS ( $IDLBLSTATUS , $IDBTNRUNNOW , $IDBTNREMOVE )
			EndIf
		EndSwitch
	WEnd
	GUIDelete ( $HDLG )
EndFunc
Func _REFRESHAUTOUPDATEDIALOGSTATUS ( $IDLBL , $IDBTNRUNNOW , $IDBTNREMOVE )
	Local $IMETHOD = _GETHOSTSAUTOUPDATEMETHOD ( )
	Switch $IMETHOD
	Case $G_IHAU_METHOD_BASIC
		GUICtrlSetData ( $IDLBL , "Basic method installed (daily)" )
		GUICtrlSetColor ( $IDLBL , 32768 )
		GUICtrlSetState ( $IDBTNRUNNOW , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNREMOVE , $GUI_ENABLE )
	Case $G_IHAU_METHOD_ADVANCED
		GUICtrlSetData ( $IDLBL , "Advanced method installed (every 3 hours)" )
		GUICtrlSetColor ( $IDLBL , 32768 )
		GUICtrlSetState ( $IDBTNRUNNOW , $GUI_ENABLE )
		GUICtrlSetState ( $IDBTNREMOVE , $GUI_ENABLE )
Case Else
		GUICtrlSetData ( $IDLBL , "Not installed" )
		GUICtrlSetColor ( $IDLBL , 8421504 )
		GUICtrlSetState ( $IDBTNRUNNOW , $GUI_DISABLE )
		GUICtrlSetState ( $IDBTNREMOVE , $GUI_DISABLE )
	EndSwitch
EndFunc
Func _ISMITMPROXYINSTALLED ( )
	Return FileExists ( $G_SMITM_EXE ) And FileExists ( $G_SMITM_SCRIPT )
EndFunc
Func _ISMITMPROXYRUNNING ( )
	If $G_IMITMPROXYPID <> 0 And ProcessExists ( $G_IMITMPROXYPID ) Then Return True
	Local $IPID = ProcessExists ( "mitmdump.exe" )
	If $IPID > 0 Then
		$G_IMITMPROXYPID = $IPID
		Return True
	EndIf
	$G_IMITMPROXYPID = 0
	Return False
EndFunc
Func _ISMITMPROXYCERTTRUSTED ( )
	Local $IEXIT = RunWait ( @ComSpec & " /c certutil -store Root mitmproxy >nul 2>&1" , "" , @SW_HIDE )
	Return ( $IEXIT = 0 )
EndFunc
Func _ISWINDOWSPROXYON ( )
	Local $IENABLED = RegRead ( "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" , "ProxyEnable" )
	If @error Then Return False
	Return ( $IENABLED = 1 )
EndFunc
Func _SETUPMITMPROXY ( )
	If Not IsAdmin ( ) Then Return SetError ( 1 , 0 , False )
	Local $BWASRUNNING = _ISMITMPROXYRUNNING ( )
	If $BWASRUNNING Then
		_STOPMITMPROXY ( )
		Sleep ( 500 )
	EndIf
	If Not FileExists ( $G_SMITM_DIR ) Then DirCreate ( $G_SMITM_DIR )
	If Not FileExists ( $G_SMITM_EXE ) Then
		Local $BDEPLOYED = FileInstall ( "resources\mitmproxy\mitmdump.exe" , $G_SMITM_EXE , 1 )
		If Not $BDEPLOYED Or Not FileExists ( $G_SMITM_EXE ) Then Return SetError ( 2 , 0 , False )
	EndIf
	Local $BSCRIPTDEPLOYED = FileInstall ( "resources\mitmproxy\mitmproxy_genuine_fullguard.py" , $G_SMITM_SCRIPT , 1 )
	If Not $BSCRIPTDEPLOYED Or Not FileExists ( $G_SMITM_SCRIPT ) Then Return SetError ( 3 , 0 , False )
	Local $SCERTPATH = @UserProfileDir & "\.mitmproxy\mitmproxy-ca-cert.cer"
	If Not FileExists ( $SCERTPATH ) Then
		EnvSet ( "PYTHONUNBUFFERED" , "1" )
		Local $IGENPID = Run ( """" & $G_SMITM_EXE & """ --listen-port 0 --set termlog_verbosity=warn" , $G_SMITM_DIR , @SW_HIDE )
		Local $HTIMEOUT = TimerInit ( )
		While TimerDiff ( $HTIMEOUT ) < 20000
			If FileExists ( $SCERTPATH ) Then ExitLoop
			Sleep ( 200 )
		WEnd
		If $IGENPID > 0 Then ProcessClose ( $IGENPID )
		ProcessClose ( "mitmdump.exe" )
		If Not FileExists ( $SCERTPATH ) Then Return SetError ( 4 , 0 , False )
	EndIf
	If Not _ISMITMPROXYCERTTRUSTED ( ) Then
		Local $STMPLOG = @TempDir & "\genp_certutil.log"
		FileDelete ( $STMPLOG )
		Local $IEXIT = RunWait ( @ComSpec & " /c certutil -addstore -f Root """ & $SCERTPATH & """ > """ & $STMPLOG & """ 2>&1" , "" , @SW_HIDE )
		$G_SLASTCERTERROR = ""
		If FileExists ( $STMPLOG ) Then
			$G_SLASTCERTERROR = FileRead ( $STMPLOG )
			FileDelete ( $STMPLOG )
		EndIf
		If Not _ISMITMPROXYCERTTRUSTED ( ) Then Return SetError ( 5 , $IEXIT , False )
	EndIf
	If $BWASRUNNING Then _STARTMITMPROXY ( )
	Return True
EndFunc
Func _FINDFREEMITMPROXYPORT ( )
	TCPStartup ( )
	Local $IFOUNDPORT = 0
	For $IPORT = 8080 To 8089
		Local $ILISTEN = TCPListen ( "127.0.0.1" , $IPORT )
		If $ILISTEN <> + 4294967295 Then
			TCPCloseSocket ( $ILISTEN )
			$IFOUNDPORT = $IPORT
			ExitLoop
		EndIf
	Next
	TCPShutdown ( )
	Return $IFOUNDPORT
EndFunc
Func _STARTMITMPROXY ( )
	If _ISMITMPROXYRUNNING ( ) Then Return True
	If Not _ISMITMPROXYINSTALLED ( ) Then Return SetError ( 1 , 0 , False )
	Local $IPORT = _FINDFREEMITMPROXYPORT ( )
	If $IPORT = 0 Then Return SetError ( 4 , 0 , False )
	$G_SMITM_PORT = String ( $IPORT )
	$G_SMITM_PROXY = "127.0.0.1:" & $G_SMITM_PORT
	EnvSet ( "PYTHONUNBUFFERED" , "1" )
	EnvSet ( "GENP_PROXYMODE" , IniRead ( $SINIPATH , "Options" , "ProxyMode" , "Global" ) )
	EnvSet ( "GENP_PROXYAPPS" , IniRead ( $SINIPATH , "Options" , "ProxyApps" , "Global" ) )
	Local $SCMD = """" & $G_SMITM_EXE & """ -s """ & $G_SMITM_SCRIPT & """" & " --listen-port " & $G_SMITM_PORT & " --quiet" & " --set connection_strategy=lazy" & " --set console_eventlog_verbosity=error" & " --set termlog_verbosity=error"
	$G_IMITMPROXYPID = Run ( $SCMD , $G_SMITM_DIR , @SW_HIDE , BitOR ( $STDOUT_CHILD , $STDERR_CHILD ) )
	If $G_IMITMPROXYPID = 0 Then Return SetError ( 2 , 0 , False )
	Sleep ( 1500 )
	If Not ProcessExists ( $G_IMITMPROXYPID ) Then
		$G_IMITMPROXYPID = 0
		Return SetError ( 3 , 0 , False )
	EndIf
	If _ISWINDOWSPROXYON ( ) Then _ENABLEWINDOWSPROXY ( )
	AdlibRegister ( "_PollMitmproxyLog" , 250 )
	_REFRESHLOGWINDOWSTATUS ( )
	Return True
EndFunc
Func _STOPMITMPROXY ( )
	If $G_IMITMPROXYPID <> 0 And ProcessExists ( $G_IMITMPROXYPID ) Then
		If $G_BMITMLOGWINDOWEXISTS Then
			_APPENDTOLOGWINDOW ( StdoutRead ( $G_IMITMPROXYPID ) )
			_APPENDTOLOGWINDOW ( StderrRead ( $G_IMITMPROXYPID ) )
		EndIf
		ProcessClose ( $G_IMITMPROXYPID )
	EndIf
	ProcessClose ( "mitmdump.exe" )
	$G_IMITMPROXYPID = 0
	AdlibUnRegister ( "_PollMitmproxyLog" )
	If $G_BMITMLOGWINDOWEXISTS Then
		_APPENDTOLOGWINDOW ( @CRLF & "# mitmdump stopped." & @CRLF & @CRLF )
		_REFRESHLOGWINDOWSTATUS ( )
	EndIf
	Return True
EndFunc
Func _ENABLEWINDOWSPROXY ( )
	RegWrite ( "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" , "ProxyEnable" , "REG_DWORD" , 1 )
	RegWrite ( "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" , "ProxyServer" , "REG_SZ" , $G_SMITM_PROXY )
	_BROADCASTINTERNETSETTINGSCHANGE ( )
	RunWait ( @ComSpec & " /c netsh winhttp set proxy """ & $G_SMITM_PROXY & """" , "" , @SW_HIDE )
	Return True
EndFunc
Func _DISABLEWINDOWSPROXY ( )
	RegWrite ( "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" , "ProxyEnable" , "REG_DWORD" , 0 )
	_BROADCASTINTERNETSETTINGSCHANGE ( )
	RunWait ( @ComSpec & " /c netsh winhttp reset proxy" , "" , @SW_HIDE )
	Return True
EndFunc
Func _BROADCASTINTERNETSETTINGSCHANGE ( )
	Local $HWININET = DllOpen ( "wininet.dll" )
	If $HWININET <> + 4294967295 Then
		DllCall ( $HWININET , "int" , "InternetSetOptionW" , "ptr" , 0 , "dword" , 39 , "ptr" , 0 , "dword" , 0 )
		DllCall ( $HWININET , "int" , "InternetSetOptionW" , "ptr" , 0 , "dword" , 37 , "ptr" , 0 , "dword" , 0 )
		DllClose ( $HWININET )
	EndIf
EndFunc
Func _REMOVEMITMPROXY ( )
	If Not IsAdmin ( ) Then Return SetError ( 1 , 0 , False )
	_STOPMITMPROXY ( )
	Sleep ( 300 )
	If _ISWINDOWSPROXYON ( ) Then _DISABLEWINDOWSPROXY ( )
	RunWait ( @ComSpec & " /c netsh winhttp reset proxy" , "" , @SW_HIDE )
	RunWait ( @ComSpec & " /c certutil -delstore Root mitmproxy" , "" , @SW_HIDE )
	_REMOVEGUDECLEANUP ( )
	If FileExists ( $G_SMITM_DIR ) Then DirRemove ( $G_SMITM_DIR , 1 )
	Local $SGENPDATADIR = @AppDataCommonDir & "\GenP"
	If FileExists ( $SGENPDATADIR ) Then DirRemove ( $SGENPDATADIR , 1 )
	Return True
EndFunc
Func _SHOWPROXYTARGETINGDIALOG ( )
	Local $AAPPS = _DISCOVERADOBEAPPS ( )
	If UBound ( $AAPPS ) = 0 Then $AAPPS = _PROXYSCANPATHAPPS ( )
	Local $IAPPCOUNT = UBound ( $AAPPS )
	Local $SCURMODE = IniRead ( $SINIPATH , "Options" , "ProxyMode" , "Global" )
	Local $SCURAPPS = IniRead ( $SINIPATH , "Options" , "ProxyApps" , "Global" )
	Local $BTARGETED = ( StringLower ( StringStripWS ( $SCURMODE , 3 ) ) = "target" )
	Local $IDW = 300 , $ILISTH = 190
	Local $IDH = 56 + $ILISTH + 14 + 26 + 12
	Local $HDLG = GUICreate ( "Proxy Targeting" , $IDW , $IDH , + 4294967295 , + 4294967295 , BitOR ( $WS_CAPTION , $WS_POPUP , $WS_SYSMENU ) , $WS_EX_TOPMOST , $MYHGUI )
	If FileExists ( @ScriptDir & "\Skull.ico" ) Then GUISetIcon ( @ScriptDir & "\Skull.ico" , 0 , $HDLG )
	Local $IDRADGEN = GUICtrlCreateRadio ( "Global - all Adobe traffic (Recommended)" , 12 , 10 , $IDW + 4294967272 , 18 )
	Local $IDRADTGT = GUICtrlCreateRadio ( "Targeted - only the apps ticked below (max 4)" , 12 , 30 , $IDW + 4294967272 , 18 )
	If $BTARGETED Then
		GUICtrlSetState ( $IDRADTGT , $GUI_CHECKED )
	Else
		GUICtrlSetState ( $IDRADGEN , $GUI_CHECKED )
	EndIf
	Local $IDLV = GUICtrlCreateListView ( "" , 12 , 56 , $IDW + 4294967272 , $ILISTH , BitOR ( $LVS_REPORT , $LVS_NOCOLUMNHEADER , $LVS_SHOWSELALWAYS ) )
	Local $HLV = GUICtrlGetHandle ( $IDLV )
	_GUICTRLLISTVIEW_SETEXTENDEDLISTVIEWSTYLE ( $HLV , BitOR ( $LVS_EX_CHECKBOXES , $LVS_EX_FULLROWSELECT ) )
	_GUICTRLLISTVIEW_ADDCOLUMN ( $HLV , "" , $IDW + 4294967250 )
	Local $SCURNORM = "," & StringLower ( StringReplace ( $SCURAPPS , " " , "" ) ) & ","
	For $I = 0 To $IAPPCOUNT + 4294967295
		_GUICTRLLISTVIEW_ADDITEM ( $HLV , $AAPPS [ $I ] [ 0 ] )
		If $BTARGETED And StringInStr ( $SCURNORM , "," & StringLower ( StringReplace ( $AAPPS [ $I ] [ 0 ] , " " , "" ) ) & "," ) Then _GUICTRLLISTVIEW_SETITEMCHECKED ( $HLV , $I , True )
	Next
	If Not $BTARGETED Then GUICtrlSetState ( $IDLV , $GUI_DISABLE )
	If $IAPPCOUNT = 0 Then GUICtrlSetState ( $IDRADTGT , $GUI_DISABLE )
	Local $IBTNY = 56 + $ILISTH + 14
	Local $IBW = Int ( ( $IDW + 4294967260 ) / 2 )
	Local $IDSAVE = GUICtrlCreateButton ( "Save" , 12 , $IBTNY , $IBW , 26 )
	Local $IDCANCEL = GUICtrlCreateButton ( "Cancel" , 24 + $IBW , $IBTNY , $IBW , 26 )
	GUISetState ( @SW_SHOW , $HDLG )
	While True
		Local $AMSG = GUIGetMsg ( 1 )
		Local $IM = $AMSG [ 0 ]
		If ( $IM = $GUI_EVENT_CLOSE And $AMSG [ 1 ] = $HDLG ) Or $IM = $IDCANCEL Then ExitLoop
		If $IM = $IDRADGEN Then GUICtrlSetState ( $IDLV , $GUI_DISABLE )
		If $IM = $IDRADTGT Then GUICtrlSetState ( $IDLV , $GUI_ENABLE )
		If $IM = $IDSAVE Then
			Local $SMODE = "Global" , $SAPPS = "Global" , $IN = 0
			If BitAND ( GUICtrlRead ( $IDRADTGT ) , $GUI_CHECKED ) Then
				Local $SLIST = ""
				For $I = 0 To $IAPPCOUNT + 4294967295
					If _GUICTRLLISTVIEW_GETITEMCHECKED ( $HLV , $I ) Then
						$SLIST &= ( $SLIST = "" ? "" : ", " ) & $AAPPS [ $I ] [ 0 ]
						$IN += 1
					EndIf
				Next
				If $IN >= 1 And $IN <= 4 Then
					$SMODE = "Target"
					$SAPPS = $SLIST
				EndIf
			EndIf
			IniWrite ( $SINIPATH , "Options" , "ProxyMode" , $SMODE )
			IniWrite ( $SINIPATH , "Options" , "ProxyApps" , $SAPPS )
			GUIDelete ( $HDLG )
			Local $SBODY = "Saved." & @CRLF & @CRLF & "Mode: " & ( $SMODE = "Target" ? "Targeted (" & $SAPPS & ")" : "Global (recommended)" ) & "."
			If $IN > 4 Then $SBODY &= @CRLF & @CRLF & "(You ticked " & $IN & " apps; the maximum is 4, so Global is used.)"
			$SBODY &= @CRLF & @CRLF & "If the proxy is running, use Start / Stop Proxy to restart it and apply the change."
			MsgBox ( BitOR ( $MB_OK , $MB_ICONINFORMATION , $MB_SYSTEMMODAL ) , "Proxy Targeting" , $SBODY )
			Return
		EndIf
	WEnd
	GUIDelete ( $HDLG )
EndFunc
Func _PROXYSCANPATHAPPS ( )
	Local $AAPPS [ 0 ] [ 2 ]
	If $MYDEFPATH = "" Or Not FileExists ( $MYDEFPATH ) Then Return $AAPPS
	Local $ADIRS = _FILELISTTOARRAY ( $MYDEFPATH , "*" , 2 )
	If @error Or Not IsArray ( $ADIRS ) Then Return $AAPPS
	Local $MSEEN = ObjCreate ( "Scripting.Dictionary" )
	For $I = 1 To $ADIRS [ 0 ]
		Local $SNAME = $ADIRS [ $I ]
		$SNAME = StringRegExpReplace ( $SNAME , "(?i)^Adobe\s+" , "" )
		$SNAME = StringRegExpReplace ( $SNAME , "\s*\d{4}.*$" , "" )
		$SNAME = StringRegExpReplace ( $SNAME , "(?i)\s*\(Beta\).*$|\s*Beta$" , "" )
		$SNAME = StringStripWS ( $SNAME , 3 )
		If $SNAME = "" Then ContinueLoop
		If $MSEEN .Exists ( StringLower ( $SNAME ) ) Then ContinueLoop
		$MSEEN .Item ( StringLower ( $SNAME ) ) = 1
		Local $IN = UBound ( $AAPPS )
		ReDim $AAPPS [ $IN + 1 ] [ 2 ]
		$AAPPS [ $IN ] [ 0 ] = $SNAME
		$AAPPS [ $IN ] [ 1 ] = ""
	Next
	Return $AAPPS
EndFunc
Func _GETMITMPROXYSTATUSTEXT ( )
	Local $SSTATUS
	If _ISMITMPROXYINSTALLED ( ) Then
		$SSTATUS = "Installed"
	Else
		$SSTATUS = "Not installed"
	EndIf
	If _ISMITMPROXYRUNNING ( ) Then
		$SSTATUS &= "  |  Running"
	Else
		$SSTATUS &= "  |  Stopped"
	EndIf
	If _ISMITMPROXYCERTTRUSTED ( ) Then
		$SSTATUS &= "  |  Cert trusted"
	Else
		$SSTATUS &= "  |  Cert NOT trusted"
	EndIf
	If _ISWINDOWSPROXYON ( ) Then
		$SSTATUS &= "  |  Proxy ON"
	Else
		$SSTATUS &= "  |  Proxy off"
	EndIf
	Return $SSTATUS
EndFunc
Func _REFRESHPROXYSTATUS ( )
	If $G_IDLBLPROXYSTATUS = 0 Then Return
	GUICtrlSetData ( $G_IDLBLPROXYSTATUS , "Status: " & _GETMITMPROXYSTATUSTEXT ( ) )
	If _ISMITMPROXYINSTALLED ( ) And _ISMITMPROXYRUNNING ( ) And _ISMITMPROXYCERTTRUSTED ( ) And _ISWINDOWSPROXYON ( ) Then
		GUICtrlSetColor ( $G_IDLBLPROXYSTATUS , 32768 )
	ElseIf _ISMITMPROXYINSTALLED ( ) Then
		GUICtrlSetColor ( $G_IDLBLPROXYSTATUS , 12088115 )
	Else
		GUICtrlSetColor ( $G_IDLBLPROXYSTATUS , 8421504 )
	EndIf
EndFunc
Func _CREATEMITMPROXYLOGWINDOW ( )
	If $G_BMITMLOGWINDOWEXISTS Then Return
	Local $IW = 900 , $IH = 600
	Local $IBGCOLOR = 1973790
	$G_HMITMLOGWIN = GUICreate ( "GenP - Heartbeat Suppression Log" , $IW , $IH , + 4294967295 , + 4294967295 , BitOR ( $WS_OVERLAPPEDWINDOW , $WS_CLIPSIBLINGS ) , $WS_EX_TOOLWINDOW )
	GUISetBkColor ( $IBGCOLOR , $G_HMITMLOGWIN )
	If FileExists ( @ScriptDir & "\Skull.ico" ) Then
		GUISetIcon ( @ScriptDir & "\Skull.ico" , 0 , $G_HMITMLOGWIN )
	Else
		GUISetIcon ( @ScriptFullPath , 0 , $G_HMITMLOGWIN )
	EndIf
	GUICtrlCreateLabel ( "Status:" , 10 , 14 , 50 , 18 )
	GUICtrlSetColor ( + 4294967295 , 16777215 )
	GUICtrlSetBkColor ( + 4294967295 , $IBGCOLOR )
	GUICtrlSetFont ( + 4294967295 , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetResizing ( + 4294967295 , BitOR ( $GUI_DOCKLEFT , $GUI_DOCKTOP , $GUI_DOCKSIZE ) )
	$G_IDLBLLOGSTATUS = GUICtrlCreateLabel ( "(not started)" , 65 , 14 , 250 , 18 )
	GUICtrlSetColor ( $G_IDLBLLOGSTATUS , 16009031 )
	GUICtrlSetBkColor ( $G_IDLBLLOGSTATUS , $IBGCOLOR )
	GUICtrlSetFont ( $G_IDLBLLOGSTATUS , 9 , 700 , 0 , "Segoe UI" )
	GUICtrlSetResizing ( $G_IDLBLLOGSTATUS , BitOR ( $GUI_DOCKLEFT , $GUI_DOCKTOP , $GUI_DOCKSIZE ) )
	$G_IDBTNLOGCLEAR = GUICtrlCreateButton ( "Clear" , $IW + 4294966991 , 8 , 90 , 28 )
	GUICtrlSetFont ( $G_IDBTNLOGCLEAR , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetResizing ( $G_IDBTNLOGCLEAR , BitOR ( $GUI_DOCKRIGHT , $GUI_DOCKTOP , $GUI_DOCKSIZE ) )
	$G_IDBTNLOGADDTOHOSTS = GUICtrlCreateButton ( "Add hosts" , $IW + 4294967091 , 8 , 90 , 28 )
	GUICtrlSetFont ( $G_IDBTNLOGADDTOHOSTS , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetResizing ( $G_IDBTNLOGADDTOHOSTS , BitOR ( $GUI_DOCKRIGHT , $GUI_DOCKTOP , $GUI_DOCKSIZE ) )
	$G_IDBTNLOGCLOSE = GUICtrlCreateButton ( "Close" , $IW + 4294967191 , 8 , 90 , 28 )
	GUICtrlSetFont ( $G_IDBTNLOGCLOSE , 9 , 400 , 0 , "Segoe UI" )
	GUICtrlSetResizing ( $G_IDBTNLOGCLOSE , BitOR ( $GUI_DOCKRIGHT , $GUI_DOCKTOP , $GUI_DOCKSIZE ) )
	$G_HMITMRICHEDIT = _GUICTRLRICHEDIT_CREATE ( $G_HMITMLOGWIN , "" , 10 , 46 , $IW + 4294967276 , $IH + 4294967236 , BitOR ( $ES_MULTILINE , $ES_READONLY , $ES_AUTOVSCROLL , $WS_VSCROLL ) )
	_GUICTRLRICHEDIT_SETBKCOLOR ( $G_HMITMRICHEDIT , $IBGCOLOR )
	_GUICTRLRICHEDIT_SETCHARCOLOR ( $G_HMITMRICHEDIT , 13948116 )
	_GUICTRLRICHEDIT_SETFONT ( $G_HMITMRICHEDIT , 9 , "Consolas" )
	$G_BMITMLOGWINDOWEXISTS = True
	_APPENDTOLOGWINDOW ( "# GenP Heartbeat Suppression - Live Log" & @CRLF )
	_APPENDTOLOGWINDOW ( "# This window streams mitmdump's stdout/stderr in real time." & @CRLF )
	_APPENDTOLOGWINDOW ( "# Output begins when you Start the Proxy." & @CRLF & @CRLF )
EndFunc
Func _OPENMITMPROXYLOGWINDOW ( )
	If $G_BMITMLOGWINDOWEXISTS Then
		Local $ISTATE = WinGetState ( $G_HMITMLOGWIN )
		If BitAND ( $ISTATE , 2 ) Then
			GUISetState ( @SW_HIDE , $G_HMITMLOGWIN )
			Return
		EndIf
	Else
		_CREATEMITMPROXYLOGWINDOW ( )
	EndIf
	GUISetState ( @SW_SHOW , $G_HMITMLOGWIN )
	GUISwitch ( $MYHGUI )
	_REFRESHLOGWINDOWSTATUS ( )
EndFunc
Func _REFRESHLOGWINDOWSTATUS ( )
	If Not $G_BMITMLOGWINDOWEXISTS Then Return
	If _ISMITMPROXYRUNNING ( ) Then
		GUICtrlSetData ( $G_IDLBLLOGSTATUS , "Running (PID " & $G_IMITMPROXYPID & ")" )
		GUICtrlSetColor ( $G_IDLBLLOGSTATUS , 5163440 )
	Else
		GUICtrlSetData ( $G_IDLBLLOGSTATUS , "Stopped" )
		GUICtrlSetColor ( $G_IDLBLLOGSTATUS , 16009031 )
	EndIf
EndFunc
Func _STYLELOGRANGE ( $ISTART , $IEND )
	If $IEND <= $ISTART Then Return
	_GUICTRLRICHEDIT_SETSEL ( $G_HMITMRICHEDIT , $ISTART , $IEND )
	_GUICTRLRICHEDIT_SETCHARCOLOR ( $G_HMITMRICHEDIT , 13948116 )
	_GUICTRLRICHEDIT_SETFONT ( $G_HMITMRICHEDIT , 9 , "Consolas" )
	_GUICTRLRICHEDIT_DESELECT ( $G_HMITMRICHEDIT )
EndFunc
Func _APPENDTOLOGWINDOW ( $STEXT )
	If Not $G_BMITMLOGWINDOWEXISTS Then Return
	If $STEXT = "" Then Return
	$STEXT = StringRegExpReplace ( $STEXT , "\x1B\[[0-9;]*[a-zA-Z]" , "" )
	If Not $G_BHOSTSINJECTINPROGRESS And StringInStr ( $STEXT , "adobestats.io" ) Then
		Local $ADOMAINMATCH = StringRegExp ( $STEXT , "(?i)([A-Za-z0-9_.-]+\.adobestats\.io)" , 1 )
		If Not @error Then
			Local $SCAPTUREDDOMAIN = StringLower ( $ADOMAINMATCH [ 0 ] )
			_SILENTHOSTSINJECTOR ( $SCAPTUREDDOMAIN )
		EndIf
	EndIf
	Local $ISTART = _GUICTRLRICHEDIT_GETTEXTLENGTH ( $G_HMITMRICHEDIT )
	_GUICTRLRICHEDIT_APPENDTEXT ( $G_HMITMRICHEDIT , $STEXT )
	_STYLELOGRANGE ( $ISTART , _GUICTRLRICHEDIT_GETTEXTLENGTH ( $G_HMITMRICHEDIT ) )
	$G_IMITMAPPENDCOUNTER += 1
	If $G_IMITMAPPENDCOUNTER >= 100 Then
		$G_IMITMAPPENDCOUNTER = 0
		Local $ILEN = _GUICTRLRICHEDIT_GETTEXTLENGTH ( $G_HMITMRICHEDIT )
		If $ILEN > $G_IMITMLOGCHARCAP Then
			Local $SCURRENT = _GUICTRLRICHEDIT_GETTEXT ( $G_HMITMRICHEDIT )
			Local $IKEEPFROM = Int ( $ILEN * 0.2 )
			Local $INL = StringInStr ( $SCURRENT , @LF , 0 , 1 , $IKEEPFROM )
			If $INL > 0 Then $IKEEPFROM = $INL + 1
			Local $STRIMMED = "# (older log lines trimmed - cap " & $G_IMITMLOGCHARCAP & " chars)" & @CRLF & StringMid ( $SCURRENT , $IKEEPFROM )
			_GUICTRLRICHEDIT_SETTEXT ( $G_HMITMRICHEDIT , $STRIMMED )
			_STYLELOGRANGE ( 0 , _GUICTRLRICHEDIT_GETTEXTLENGTH ( $G_HMITMRICHEDIT ) )
			_GUICTRLRICHEDIT_SETSEL ( $G_HMITMRICHEDIT , + 4294967295 , + 4294967295 )
		EndIf
	EndIf
EndFunc
Func _SILENTHOSTSINJECTOR ( $SDOMAIN )
	$SDOMAIN = StringLower ( StringStripWS ( $SDOMAIN , 3 ) )
	If $SDOMAIN = "" Then Return SetError ( 2 , 0 , False )
	Local $SHOSTSPATH = @WindowsDir & "\System32\drivers\etc\hosts"
	Local $SSTARTMARK = "# START - Adobe Endpoint Block"
	Local $SENDMARK = "# END - Adobe Endpoint Block"
	Local $SSTARTESC = StringRegExpReplace ( $SSTARTMARK , "([.*+?^${}()|[\]\\])" , "\\$1" )
	Local $SENDESC = StringRegExpReplace ( $SENDMARK , "([.*+?^${}()|[\]\\])" , "\\$1" )
	Local $SCLEANTEXT = ""
	If FileExists ( $SHOSTSPATH ) Then
		Local $SHOSTSCONTENT = FileRead ( $SHOSTSPATH )
		Local $ABLOCKCHECK = StringRegExp ( $SHOSTSCONTENT , "(?s)" & $SSTARTESC & "(.*?)" & $SENDESC , 1 )
		If Not @error Then
			If StringInStr ( $ABLOCKCHECK [ 0 ] , $SDOMAIN ) Then Return True
		EndIf
		$SCLEANTEXT = StringRegExpReplace ( $SHOSTSCONTENT , "(?s)\r?\n?" & $SSTARTESC & ".*?" & $SENDESC & "\r?\n?" , "" )
		$SCLEANTEXT = StringStripWS ( $SCLEANTEXT , 2 )
	EndIf
	Local $SUTCTIMESTAMP = @YEAR & "-" & @MON & "-" & @MDAY & " " & StringFormat ( "%02d:%02d" , @HOUR , @MIN ) & " UTC"
	Local $SNEWBLOCK = @CRLF & @CRLF & $SSTARTMARK & @CRLF & "# Last update: " & $SUTCTIMESTAMP & @CRLF & "0.0.0.0 ic.adobe.io" & @CRLF & "0.0.0.0 " & $SDOMAIN & @CRLF & $SENDMARK & @CRLF
	Local $HFILE = FileOpen ( $SHOSTSPATH , 2 )
	If $HFILE = + 4294967295 Then
		$G_BHOSTSINJECTINPROGRESS = True
		_APPENDTOLOGWINDOW ( "# ERROR: Could not write hosts file (run as Administrator). Target: " & $SDOMAIN & @CRLF )
		$G_BHOSTSINJECTINPROGRESS = False
		Return SetError ( 1 , 0 , False )
	EndIf
	FileWrite ( $HFILE , $SCLEANTEXT & $SNEWBLOCK )
	FileClose ( $HFILE )
	RunWait ( "ipconfig /flushdns" , "" , @SW_HIDE )
	$G_BHOSTSINJECTINPROGRESS = True
	_APPENDTOLOGWINDOW ( "# Adobe Endpoint Block written -> 0.0.0.0 ic.adobe.io + 0.0.0.0 " & $SDOMAIN & "  (DNS cache flushed)" & @CRLF )
	$G_BHOSTSINJECTINPROGRESS = False
	Return True
EndFunc
Func _POLLMITMPROXYLOG ( )
	If $G_IMITMPROXYPID = 0 Then Return
	If Not ProcessExists ( $G_IMITMPROXYPID ) Then
		If $G_BMITMLOGWINDOWEXISTS Then
			_APPENDTOLOGWINDOW ( StdoutRead ( $G_IMITMPROXYPID ) )
			_APPENDTOLOGWINDOW ( StderrRead ( $G_IMITMPROXYPID ) )
			_APPENDTOLOGWINDOW ( @CRLF & "# mitmdump process ended." & @CRLF )
			_REFRESHLOGWINDOWSTATUS ( )
		EndIf
		$G_IMITMPROXYPID = 0
		AdlibUnRegister ( "_PollMitmproxyLog" )
		Return
	EndIf
	Local $SOUT = StdoutRead ( $G_IMITMPROXYPID )
	If $SOUT <> "" Then _APPENDTOLOGWINDOW ( $SOUT )
	Local $SERR = StderrRead ( $G_IMITMPROXYPID )
	If $SERR <> "" Then _APPENDTOLOGWINDOW ( $SERR )
EndFunc
Func _GENP_WM_CLOSE ( $HWND , $IMSG , $WPARAM , $LPARAM )
	If $G_BMITMLOGWINDOWEXISTS And $HWND = $G_HMITMLOGWIN Then
		GUISetState ( @SW_HIDE , $G_HMITMLOGWIN )
		Return 0
	EndIf
	If FileExists ( $G_SOVD_EXE ) Then FileDelete ( $G_SOVD_EXE )
	If FileExists ( $G_SOVD_DIR ) Then DirRemove ( $G_SOVD_DIR , 1 )
	If $G_HAPPSBAR <> 0 Then
		Local $ABARPOS = WinGetPos ( $G_HAPPSBAR )
		If IsArray ( $ABARPOS ) Then
			IniWrite ( $SINIPATH , "Options" , "LaunchBarX" , $ABARPOS [ 0 ] )
			IniWrite ( $SINIPATH , "Options" , "LaunchBarY" , $ABARPOS [ 1 ] )
		EndIf
	EndIf
	Return $GUI_RUNDEFMSG
EndFunc
Func _GENP_WM_SIZE ( $HWND , $IMSG , $WPARAM , $LPARAM )
	If $HWND = $MYHGUI And $WPARAM = 0 Then
		_REFRESHLOG ( )
	EndIf
	If $HWND = $MYHGUI And $WPARAM = 1 Then
		If $G_HAPPSBAR <> 0 Then GUISetState ( @SW_SHOWNOACTIVATE , $G_HAPPSBAR )
	EndIf
	If $G_BMITMLOGWINDOWEXISTS And $HWND = $G_HMITMLOGWIN Then
		Local $INEWW = BitAND ( $LPARAM , 65535 )
		Local $INEWH = BitShift ( $LPARAM , 16 )
		If $INEWW > 40 And $INEWH > 60 Then
			WinMove ( $G_HMITMRICHEDIT , "" , 10 , 46 , $INEWW + 4294967276 , $INEWH + 4294967236 )
		EndIf
	EndIf
	Return $GUI_RUNDEFMSG
EndFunc
Func _GENP_WM_ACTIVATE ( $HWND , $IMSG , $WPARAM , $LPARAM )
	#forceref $iMsg, $lParam
	If $HWND = $MYHGUI And BitAND ( $WPARAM , 65535 ) > 0 Then
		_WINAPI_REDRAWWINDOW ( $HWND , 0 , 0 , BitOR ( 1 , 4 , 256 , 1024 ) )
	EndIf
	Return $GUI_RUNDEFMSG
EndFunc
Func _TRIGGERONEOFFCAPTUREANDLAUNCH ( )
	_APPENDTOLOGWINDOW ( "# Initialising targeted application tracking sequence..." & @CRLF )
	Local $BPROXYWASRUNNING = _ISMITMPROXYRUNNING ( )
	If Not $BPROXYWASRUNNING Then
		_STARTMITMPROXY ( )
		_ENABLEWINDOWSPROXY ( )
		_REFRESHPROXYSTATUS ( )
		_APPENDTOLOGWINDOW ( "# Local interception proxy activated." & @CRLF )
	EndIf
	Local $SAPPEXECUTABLE = FileOpenDialog ( "Select the Adobe App Showing the Popup" , @ProgramFilesDir & "\Adobe\" , "Applications (*.exe)" )
	If @error Then
		_APPENDTOLOGWINDOW ( "# Capture sequence aborted by user." & @CRLF )
		If Not $BPROXYWASRUNNING Then
			_STOPMITMPROXY ( )
			_DISABLEWINDOWSPROXY ( )
			_REFRESHPROXYSTATUS ( )
		EndIf
		Return False
	EndIf
	Local $SAPPNAME = StringRegExpReplace ( $SAPPEXECUTABLE , "^.*\\" , "" )
	_APPENDTOLOGWINDOW ( "# Spawning background sandbox instance: " & $SAPPNAME & @CRLF )
	Local $SPREEXISTINGPIDS = "|"
	Local $APRE = ProcessList ( $SAPPNAME )
	If IsArray ( $APRE ) Then
		For $IP = 1 To $APRE [ 0 ] [ 0 ]
			$SPREEXISTINGPIDS &= $APRE [ $IP ] [ 1 ] & "|"
		Next
	EndIf
	Local $IAPPPID = Run ( """" & $SAPPEXECUTABLE & """" , "" , @SW_SHOWMINIMIZED )
	If @error Then
		_APPENDTOLOGWINDOW ( "# Error: Failed to execute targeted process binary." & @CRLF )
		If Not $BPROXYWASRUNNING Then
			_STOPMITMPROXY ( )
			_DISABLEWINDOWSPROXY ( )
			_REFRESHPROXYSTATUS ( )
		EndIf
		Return False
	EndIf
	Local $HTIMER = TimerInit ( )
	Local $BCAPTURED = False
	Local $SCAPTUREDDOMAIN = ""
	_APPENDTOLOGWINDOW ( "# Catching dynamic domain from memory maps (exits on detection; max 45s)..." & @CRLF )
	While TimerDiff ( $HTIMER ) < 45000
		Sleep ( 400 )
		_POLLMITMPROXYLOG ( )
		Local $SLOGTEXT = _GUICTRLRICHEDIT_GETTEXT ( $G_HMITMRICHEDIT )
		If StringStripWS ( $SLOGTEXT , 3 ) <> "" Then
			Local $ADOMAINMATCH = StringRegExp ( $SLOGTEXT , "(?i)([A-Za-z0-9_.-]+\.adobestats\.io)" , 1 )
			If Not @error Then
				$SCAPTUREDDOMAIN = StringLower ( $ADOMAINMATCH [ 0 ] )
				_SILENTHOSTSINJECTOR ( $SCAPTUREDDOMAIN )
				$BCAPTURED = True
				ExitLoop
			EndIf
		EndIf
	WEnd
	Local $ICLOSED = 0
	Local $APOST = ProcessList ( $SAPPNAME )
	If IsArray ( $APOST ) Then
		For $IP = 1 To $APOST [ 0 ] [ 0 ]
			Local $ITHISPID = $APOST [ $IP ] [ 1 ]
			If Not StringInStr ( $SPREEXISTINGPIDS , "|" & $ITHISPID & "|" ) Then
				If ProcessExists ( $ITHISPID ) Then
					ProcessClose ( $ITHISPID )
					$ICLOSED += 1
				EndIf
			EndIf
		Next
	EndIf
	If ProcessExists ( $IAPPPID ) Then
		ProcessClose ( $IAPPPID )
		$ICLOSED += 1
	EndIf
	_APPENDTOLOGWINDOW ( "# Closed " & $ICLOSED & " launched instance(s) of " & $SAPPNAME & " (pre-existing copies left running)." & @CRLF )
	If Not $BPROXYWASRUNNING Then
		_APPENDTOLOGWINDOW ( "# Cleaning environment: Shutting down capture engine..." & @CRLF )
		_STOPMITMPROXY ( )
		_DISABLEWINDOWSPROXY ( )
		_REFRESHPROXYSTATUS ( )
		_APPENDTOLOGWINDOW ( "# Environment restored to default system network maps cleanly." & @CRLF )
	Else
		_APPENDTOLOGWINDOW ( "# Leaving existing proxy session running (it was active before this capture)." & @CRLF )
		_REFRESHPROXYSTATUS ( )
	EndIf
	If $BCAPTURED Then
		MsgBox ( 64 , "Success" , "Adobe Endpoint Block updated successfully via " & StringReplace ( $SAPPNAME , ".exe" , "" ) & "!" & @CRLF & @CRLF & "Block Rule Entries:" & @CRLF & "0.0.0.0 ic.adobe.io" & @CRLF & "0.0.0.0 " & $SCAPTUREDDOMAIN & @CRLF & @CRLF & "The rule has been saved to your hosts file and local DNS cache flushed." )
	Else
		_APPENDTOLOGWINDOW ( "# Warning: Capture sequence timed out." & @CRLF )
		MsgBox ( 48 , "Capture Failure" , "Timed out trying to grab the background token from " & $SAPPNAME & "." & @CRLF & "Please run your Adobe app normally and click 'Add hosts'" & @CRLF & "manually from the log window instead." )
	EndIf
	Return $BCAPTURED
EndFunc
Func UPDATEHOSTSFILE ( )
	If Not _REQUIREADMIN ( "modify the Windows hosts file" ) Then Return
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	REMOVEHOSTSENTRIES ( )
	GUICtrlSetState ( $IDBTNUPDATEHOSTS , $GUI_DISABLE )
	MEMOWRITE ( @CRLF & "Starting hosts file update..." & @CRLF )
	Local $SHOSTSPATH = @WindowsDir & "\System32\drivers\etc\hosts"
	Local $SBACKUPPATH = $SHOSTSPATH & ".bak"
	Local $SMARKERSTART = "# START - Adobe Blocklist"
	Local $SMARKEREND = "# END - Adobe Blocklist"
	Local $SDOMAINLISTURL = $SCURRENTDOMAINLISTURL
	Local $STEMPFILEDOWNLOAD , $SDOMAINLIST , $SHOSTSCONTENT , $HFILE
	FileSetAttrib ( $SHOSTSPATH , "-R" )
	If Not FileExists ( $SBACKUPPATH ) Then
		If Not FileCopy ( $SHOSTSPATH , $SBACKUPPATH , 1 ) Then
			MEMOWRITE ( "Error creating hosts backup." & @CRLF )
			GUICtrlSetState ( $IDBTNUPDATEHOSTS , $GUI_ENABLE )
			FileSetAttrib ( $SHOSTSPATH , "+R" )
			Return
		EndIf
		MEMOWRITE ( "Hosts file backed up." & @CRLF )
	EndIf
	$STEMPFILEDOWNLOAD = _TEMPFILE ( @TempDir & "\domain_list" )
	Local $IINETRESULT = InetGet ( $SDOMAINLISTURL , $STEMPFILEDOWNLOAD , 1 )
	If @error Or $IINETRESULT = 0 Then
		MEMOWRITE ( "Download Error: " & @error & ", InetGet Result: " & $IINETRESULT & @CRLF )
		MEMOWRITE ( "Remote domain list unreachable - hosts file unchanged." & @CRLF )
		MEMOWRITE ( "Check your network connection and try again when available." & @CRLF )
		LOGWRITE ( 1 , "Hosts list download failed (remote unreachable). No changes applied." )
		FileDelete ( $STEMPFILEDOWNLOAD )
		GUICtrlSetState ( $IDBTNUPDATEHOSTS , $GUI_ENABLE )
		FileSetAttrib ( $SHOSTSPATH , "+R" )
		Return
	EndIf
	$SDOMAINLIST = FileRead ( $STEMPFILEDOWNLOAD )
	FileDelete ( $STEMPFILEDOWNLOAD )
	MEMOWRITE ( "Downloaded remote list:" & @CRLF & $SDOMAINLIST & @CRLF )
	$SHOSTSCONTENT = FileRead ( $SHOSTSPATH )
	If @error Then
		MEMOWRITE ( "Error reading hosts file." & @CRLF )
		GUICtrlSetState ( $IDBTNUPDATEHOSTS , $GUI_ENABLE )
		FileSetAttrib ( $SHOSTSPATH , "+R" )
		Return
	EndIf
	$SHOSTSCONTENT = StringStripWS ( $SHOSTSCONTENT , 2 )
	Local $SNEWCONTENT = $SMARKERSTART & @CRLF & $SDOMAINLIST & @CRLF & $SMARKEREND
	If StringLen ( $SHOSTSCONTENT ) > 0 Then
		$SHOSTSCONTENT &= @CRLF & $SNEWCONTENT
	Else
		$SHOSTSCONTENT = $SNEWCONTENT
	EndIf
	MEMOWRITE ( @CRLF & "Scanning DNS cache for additional (sub)domains..." & @CRLF )
	Local $ADNSDOMAINSADDED = SCANDNSCACHE ( $SHOSTSCONTENT )
	If IsArray ( $ADNSDOMAINSADDED ) And UBound ( $ADNSDOMAINSADDED ) > 0 Then
		Local $SDNSENTRIES = ""
		For $I = 0 To UBound ( $ADNSDOMAINSADDED ) + 4294967295
			$SDNSENTRIES &= "0.0.0.0 " & $ADNSDOMAINSADDED [ $I ] & @CRLF
		Next
		$SHOSTSCONTENT = StringRegExpReplace ( $SHOSTSCONTENT , "(?s)(" & $SMARKERSTART & ".*?)(" & $SMARKEREND & ")" , "$1" & $SDNSENTRIES & "$2" )
		MEMOWRITE ( "Added from DNS cache:" & @CRLF & _ARRAYTOSTRING ( $ADNSDOMAINSADDED , @CRLF ) & @CRLF )
		LOGWRITE ( 1 , "Added from DNS cache: " & _ARRAYTOSTRING ( $ADNSDOMAINSADDED , ", " ) & @CRLF )
	Else
		MEMOWRITE ( "No new domains found in DNS cache." & @CRLF )
	EndIf
	$HFILE = FileOpen ( $SHOSTSPATH , 2 )
	If $HFILE = + 4294967295 Then
		Local $ILASTERROR = _WINAPI_GETLASTERROR ( )
		MEMOWRITE ( "Error opening hosts file for writing: Last Error = " & $ILASTERROR & @CRLF )
		GUICtrlSetState ( $IDBTNUPDATEHOSTS , $GUI_ENABLE )
		FileSetAttrib ( $SHOSTSPATH , "+R" )
		Return
	EndIf
	FileWrite ( $HFILE , $SHOSTSCONTENT )
	FileClose ( $HFILE )
	FileSetAttrib ( $SHOSTSPATH , "+R" )
	LOGWRITE ( 1 , "Hosts file updated successfully." & @CRLF )
	TOGGLELOG ( 1 )
	GUICtrlSetState ( $IDBTNUPDATEHOSTS , $GUI_ENABLE )
EndFunc
Func EDITHOSTS ( )
	Local $SHOSTSPATH = @WindowsDir & "\System32\drivers\etc\hosts"
	Local $SBACKUPPATH = @WindowsDir & "\System32\drivers\etc\hosts.bak"
	FileSetAttrib ( $SHOSTSPATH , "-R" )
	If Not FileExists ( $SBACKUPPATH ) Then
		FileCopy ( $SHOSTSPATH , $SBACKUPPATH )
	EndIf
	Local $IPID = Run ( "notepad.exe " & $SHOSTSPATH )
	If $IPID = 0 Then
		MEMOWRITE ( "Error launching Notepad." & @CRLF )
		FileSetAttrib ( $SHOSTSPATH , "+R" )
		Return
	EndIf
	Local $ITIMEOUT = 300000
	Local $IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		MEMOWRITE ( "Warning: Notepad timed out after " & $ITIMEOUT / 1000 & " seconds." & @CRLF )
	EndIf
	FileSetAttrib ( $SHOSTSPATH , "+R" )
EndFunc
Func RESTOREHOSTS ( )
	If Not _REQUIREADMIN ( "restore the Windows hosts file" ) Then Return
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	MEMOWRITE ( @CRLF & "Restoring the hosts file from backup..." & @CRLF & "---" & @CRLF & "Please wait..." & @CRLF )
	Local $SHOSTSPATH = @WindowsDir & "\System32\drivers\etc\hosts"
	Local $SBACKUPPATH = @WindowsDir & "\System32\drivers\etc\hosts.bak"
	If FileExists ( $SBACKUPPATH ) Then
		FileSetAttrib ( $SHOSTSPATH , "-R" )
		If FileCopy ( $SBACKUPPATH , $SHOSTSPATH , 1 ) Then
			FileSetAttrib ( $SHOSTSPATH , "+R" )
			FileDelete ( $SBACKUPPATH )
			LOGWRITE ( 1 , "Restoring the hosts file from backup: Success!" & @CRLF )
		Else
			MEMOWRITE ( "Error restoring hosts file from backup." & @CRLF )
			FileSetAttrib ( $SHOSTSPATH , "+R" )
			LOGWRITE ( 1 , "Restoring the hosts file from backup: Failed." & @CRLF )
		EndIf
	Else
		LOGWRITE ( 1 , "Restoring the hosts file from backup: No backup file found." & @CRLF )
	EndIf
	TOGGLELOG ( 1 )
EndFunc
Func CHECKTHIRDPARTYFIREWALL ( )
	Local $SINNER = "Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName FirewallProduct -ErrorAction SilentlyContinue | Where-Object { $_.displayName -and $_.displayName -notlike '*Windows*' } | Select-Object -ExpandProperty displayName"
	Local $IPID = Run ( "powershell.exe -NoProfile -Command """ & $SINNER & """" , "" , @SW_HIDE , $STDOUT_CHILD + $STDERR_CHILD )
	Local $IWAITRESULT = ProcessWaitClose ( $IPID , 6000 )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		MEMOWRITE ( "Warning: Third-party firewall check timed out." )
	EndIf
	Local $SOUTPUT = StringStripWS ( StdoutRead ( $IPID ) , 3 )
	If $SOUTPUT = "" Then
		$G_STHIRDPARTYFIREWALL = ""
		MEMOWRITE ( "Windows Firewall is the active firewall." )
		Return False
	EndIf
	Local $ALINES = StringSplit ( StringReplace ( $SOUTPUT , @CR , "" ) , @LF )
	Local $MSEEN = ObjCreate ( "Scripting.Dictionary" )
	Local $SNAMES = ""
	For $I = 1 To $ALINES [ 0 ]
		Local $SN = StringStripWS ( $ALINES [ $I ] , 3 )
		If $SN <> "" And Not $MSEEN .Exists ( StringLower ( $SN ) ) Then
			$MSEEN .Item ( StringLower ( $SN ) ) = 1
			$SNAMES &= ( $SNAMES <> "" ? ", " : "" ) & $SN
		EndIf
	Next
	$G_STHIRDPARTYFIREWALL = ( $SNAMES <> "" ? $SNAMES : "a third-party firewall" )
	MEMOWRITE ( "Third-party firewall detected: " & $G_STHIRDPARTYFIREWALL )
	Return True
EndFunc
Func FINDAPPS ( $BFORLOCALDLL = False , $SBASEPATHOVERRIDE = "" )
	Local $SBASE = ( $SBASEPATHOVERRIDE <> "" ) ? $SBASEPATHOVERRIDE : $MYDEFPATH
	Local $TFIREWALLPATHS = IniReadSection ( $SINIPATH , "FirewallTrust" )
	If @error Then
		Local $SWHY = _CONFIGHEALTHPROBLEM ( )
		If $SWHY = "" Then $SWHY = "The [FirewallTrust] section is missing or empty in config.ini."
		MEMOWRITE ( "Firewall: " & $SWHY )
		LOGWRITE ( 1 , "Firewall: " & StringReplace ( $SWHY , @CRLF , " " ) )
		Local $EMPTY [ 0 ]
		Return $EMPTY
	EndIf
	Local $FOUNDFILES [ 0 ]
	For $I = 1 To $TFIREWALLPATHS [ 0 ] [ 0 ]
		Local $RELATIVEPATH = StringReplace ( $TFIREWALLPATHS [ $I ] [ 1 ] , """" , "" )
		If StringLeft ( $RELATIVEPATH , 1 ) = "\" Then $RELATIVEPATH = StringTrimLeft ( $RELATIVEPATH , 1 )
		Local $BASEPATH = StringRegExpReplace ( $SBASE & "\" & $RELATIVEPATH , "\\\\+" , "\\" )
		If StringStripWS ( $BASEPATH , 3 ) = "" Then ContinueLoop
		If $BFORLOCALDLL And ( StringInStr ( $BASEPATH , "AcroCEF.exe" , 0 ) Or StringInStr ( $BASEPATH , "Acrobat.exe" , 0 ) ) Then
			ContinueLoop
		EndIf
		If StringInStr ( $BASEPATH , "*" ) Then
			Local $PATHPARTS = StringSplit ( $BASEPATH , "\" , 1 )
			Local $SEARCHDIR = ""
			For $J = 1 To $PATHPARTS [ 0 ] + 4294967295
				If StringInStr ( $PATHPARTS [ $J ] , "*" ) Then
					$SEARCHDIR = StringTrimRight ( $SEARCHDIR , 1 )
					Local $SEARCHPATTERN = StringReplace ( $PATHPARTS [ $J ] , "*" , "*" )
					Local $SUBPATH = StringMid ( $BASEPATH , StringInStr ( $BASEPATH , $PATHPARTS [ $J ] ) + StringLen ( $PATHPARTS [ $J ] ) )
					Local $HSEARCH = FileFindFirstFile ( $SEARCHDIR & "\" & $SEARCHPATTERN )
					If $HSEARCH = + 4294967295 Then ContinueLoop
					While 1
						Local $FOLDER = FileFindNextFile ( $HSEARCH )
						If @error Then ExitLoop
						Local $FULLPATH = $SEARCHDIR & "\" & $FOLDER & $SUBPATH
						$FULLPATH = StringRegExpReplace ( $FULLPATH , "\\\\+" , "\\" )
						If FileExists ( $FULLPATH ) And StringStripWS ( $FULLPATH , 3 ) <> "" Then
							_ARRAYADD ( $FOUNDFILES , $FULLPATH )
						EndIf
					WEnd
					FileClose ( $HSEARCH )
					ExitLoop
				Else
					$SEARCHDIR &= $PATHPARTS [ $J ] & "\"
				EndIf
			Next
		Else
			If FileExists ( $BASEPATH ) And StringStripWS ( $BASEPATH , 3 ) <> "" Then
				_ARRAYADD ( $FOUNDFILES , $BASEPATH )
			EndIf
		EndIf
	Next
	If UBound ( $FOUNDFILES ) > 0 Then
		$FOUNDFILES = _ARRAYUNIQUE ( $FOUNDFILES , 0 , 0 , 0 , 0 )
		Local $CLEANEDFILES [ 0 ]
		For $FILE In $FOUNDFILES
			If StringStripWS ( $FILE , 3 ) <> "" And Not StringIsInt ( $FILE ) Then
				_ARRAYADD ( $CLEANEDFILES , $FILE )
			EndIf
		Next
		$FOUNDFILES = $CLEANEDFILES
	EndIf
	Return $FOUNDFILES
EndFunc
Func RULEEXISTS ( $RULENAME )
	Local $SCMD = "powershell.exe -Command ""Get-NetFirewallRule -DisplayName 'Adobe-Block - " & $RULENAME & "' | Measure-Object | Select-Object -ExpandProperty Count"""
	Local $IPID = Run ( @ComSpec & " /c " & $SCMD , "" , @SW_HIDE , $STDOUT_CHILD )
	Local $ITIMEOUT = 5000
	Local $IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		LOGWRITE ( 1 , "Warning: Rule check for '" & $RULENAME & "' timed out after " & $ITIMEOUT & "ms." )
	EndIf
	Local $SOUTPUT = StdoutRead ( $IPID )
	Return Number ( StringStripWS ( $SOUTPUT , 3 ) ) > 0
EndFunc
Func SHOWFIREWALLSTATUS ( )
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	MEMOWRITE ( "Checking Windows Firewall status..." )
	LOGWRITE ( 1 , "Checking Windows Firewall status..." )
	MEMOWRITE ( "Scanning firewall profiles..." )
	Local $SPROFILECMD = "powershell.exe -Command ""Get-NetFirewallProfile | Select-Object -Property Name,Enabled | Format-Table -HideTableHeaders"""
	Local $IPID = Run ( @ComSpec & " /c " & $SPROFILECMD , "" , @SW_HIDE , $STDOUT_CHILD + $STDERR_CHILD )
	Local $SPROFILEOUTPUT = ""
	Local $ITIMEOUT = 5000
	Local $IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		MEMOWRITE ( "Warning: Firewall profile check timed out after " & $ITIMEOUT & "ms." )
	EndIf
	$SPROFILEOUTPUT = StdoutRead ( $IPID )
	Local $APROFILES = StringSplit ( StringStripWS ( $SPROFILEOUTPUT , 3 ) , @CRLF , 1 )
	Local $SPROFILESUMMARY = ""
	For $I = 1 To $APROFILES [ 0 ]
		Local $LINE = StringStripWS ( $APROFILES [ $I ] , 3 )
		If $LINE <> "" Then
			Local $APARTS = StringRegExp ( $LINE , "^(\S+)\s+(\S+)$" , 1 )
			If @error = 0 Then
				Local $PROFILENAME = $APARTS [ 0 ]
				Local $ENABLED = $APARTS [ 1 ]
				$SPROFILESUMMARY &= $PROFILENAME & ": " & ( $ENABLED = "True" ? "Enabled" : "Disabled" ) & @CRLF
			EndIf
		EndIf
	Next
	MEMOWRITE ( "Firewall Profiles:" & @CRLF & StringTrimRight ( $SPROFILESUMMARY , StringLen ( @CRLF ) ) )
	LOGWRITE ( 1 , "Firewall Profiles - " & StringReplace ( StringTrimRight ( $SPROFILESUMMARY , StringLen ( @CRLF ) ) , @CRLF , " | " ) )
	MEMOWRITE ( "Checking firewall service..." )
	Local $SSERVICECMD = "powershell.exe -Command ""Get-Service MpsSvc | Select-Object -Property Status,DisplayName | Format-List"""
	$IPID = Run ( @ComSpec & " /c " & $SSERVICECMD , "" , @SW_HIDE , $STDOUT_CHILD + $STDERR_CHILD )
	Local $SSERVICEOUTPUT = ""
	$IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		MEMOWRITE ( "Warning: Firewall service check timed out after " & $ITIMEOUT & "ms." )
	EndIf
	$SSERVICEOUTPUT = StdoutRead ( $IPID )
	Local $SSERVICESTATUS = "Unknown"
	Local $ASERVICELINES = StringSplit ( StringStripWS ( $SSERVICEOUTPUT , 3 ) , @CRLF , 1 )
	For $LINE In $ASERVICELINES
		If StringInStr ( $LINE , "Status" ) Then
			Local $ASTATUS = StringSplit ( $LINE , ":" , 1 )
			If $ASTATUS [ 0 ] > 1 Then
				$SSERVICESTATUS = StringStripWS ( $ASTATUS [ 2 ] , 3 )
			EndIf
			ExitLoop
		EndIf
	Next
	MEMOWRITE ( "Firewall Service (MpsSvc): " & $SSERVICESTATUS )
	LOGWRITE ( 1 , "Firewall Service (MpsSvc): " & $SSERVICESTATUS )
EndFunc
Func REMOVEFIREWALLRULES ( )
	If Not _REQUIREADMIN ( "remove Windows Firewall rules" ) Then Return
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	MEMOWRITE ( "Starting firewall rule removal process..." )
	LOGWRITE ( 1 , "Starting firewall rule removal process." )
	If CHECKTHIRDPARTYFIREWALL ( ) Then
		MEMOWRITE ( "Third-party firewall detected. Cannot remove rules." )
		LOGWRITE ( 1 , "Third-party firewall detected" & ( $G_STHIRDPARTYFIREWALL <> "" ? " (" & $G_STHIRDPARTYFIREWALL & ")" : "" ) & "." & @CRLF & "This option only supports Windows Firewall." )
		LOGWRITE ( 1 , "Firewall rule removal process completed." & @CRLF )
		TOGGLELOG ( 1 )
		Return
	EndIf
	MEMOWRITE ( "Scanning for firewall rules..." )
	Local $SCMD = "powershell.exe -Command ""Get-NetFirewallRule -Direction Outbound | Where-Object { $_.DisplayName -like 'Adobe-Block*' } | Select-Object -Property DisplayName"""
	Local $IPID = Run ( @ComSpec & " /c " & $SCMD , "" , @SW_HIDE , $STDOUT_CHILD + $STDERR_CHILD )
	Local $SOUTPUT = ""
	Local $ITIMEOUT = 5000
	Local $IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		MEMOWRITE ( "Warning: Rule scan timed out after " & $ITIMEOUT & "ms." )
	EndIf
	$SOUTPUT = StdoutRead ( $IPID )
	Local $ARULES = StringSplit ( StringStripWS ( $SOUTPUT , 3 ) , @CRLF , 1 )
	Local $IRULECOUNT = 0
	For $I = 1 To $ARULES [ 0 ]
		If StringInStr ( $ARULES [ $I ] , "Adobe-Block" ) Then $IRULECOUNT += 1
	Next
	If $IRULECOUNT = 0 Then
		MEMOWRITE ( "No firewall rules found." )
		LOGWRITE ( 1 , "No firewall rules found to remove." )
		LOGWRITE ( 1 , "Firewall rule removal process completed." & @CRLF )
		TOGGLELOG ( 1 )
		Return
	EndIf
	MEMOWRITE ( "Removing " & $IRULECOUNT & " rule(s)..." )
	LOGWRITE ( 1 , "Removing " & $IRULECOUNT & " rule(s):" )
	For $I = 1 To $ARULES [ 0 ]
		If StringInStr ( $ARULES [ $I ] , "Adobe-Block" ) Then
			LOGWRITE ( 1 , "- " & StringStripWS ( $ARULES [ $I ] , 3 ) )
		EndIf
	Next
	Local $SREMOVECMD = "powershell.exe -Command ""Get-NetFirewallRule -Direction Outbound | Where-Object { $_.DisplayName -like 'Adobe-Block*' } | Remove-NetFirewallRule"""
	Local $IPIDREMOVE = Run ( $SREMOVECMD , "" , @SW_HIDE , $STDERR_CHILD )
	$IWAITRESULT = ProcessWaitClose ( $IPIDREMOVE , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPIDREMOVE )
		MEMOWRITE ( "Warning: Rule removal timed out after " & $ITIMEOUT & "ms." )
		LOGWRITE ( 1 , "Error: Rule removal timed out." )
	ElseIf @error Then
		MEMOWRITE ( "Error removing firewall rules." )
		LOGWRITE ( 1 , "Error removing firewall rules." )
	Else
		MEMOWRITE ( "Firewall rules removed successfully." )
		LOGWRITE ( 1 , "Firewall rules removed successfully." )
	EndIf
	LOGWRITE ( 1 , "Firewall rule removal process completed." & @CRLF )
	TOGGLELOG ( 1 )
EndFunc
Func CREATEFIREWALLRULES ( )
	If Not _REQUIREADMIN ( "create Windows Firewall rules" ) Then Return
	MEMOWRITE ( "Starting firewall rule creation process..." )
	LOGWRITE ( 1 , "Starting firewall rule creation process." )
	If CHECKTHIRDPARTYFIREWALL ( ) Then
		MEMOWRITE ( "Third-party firewall detected - app list opened in Notepad." )
		Local $FOUNDAPPS = FINDAPPS ( )
		If UBound ( $FOUNDAPPS ) = 0 Then
			LOGWRITE ( 1 , "No applications found to block." )
		Else
			Local $SAPPLIST = ""
			For $APP In $FOUNDAPPS
				$SAPPLIST &= $APP & @CRLF
			Next
			Local $SAPPFILE = _WRITELISTTONOTEPAD ( "Firewall_App_Paths.txt" , "GenP - Firewall block targets (Adobe apps)" & @CRLF & "==========================================" & @CRLF & "Add an OUTBOUND BLOCK rule for each app below in your third-party" & @CRLF & "firewall (" & $G_STHIRDPARTYFIREWALL & "). Save or print this for reference." , $SAPPLIST )
			LOGWRITE ( 1 , "Third-party firewall (" & $G_STHIRDPARTYFIREWALL & ") - " & UBound ( $FOUNDAPPS ) & " app(s) to block manually. List written to: " & $SAPPFILE )
		EndIf
		LOGWRITE ( 1 , "Firewall rule creation process completed." & @CRLF )
		TOGGLELOG ( 1 )
		Return
	EndIf
	MEMOWRITE ( "Scanning for applications..." )
	Local $FOUNDAPPS = FINDAPPS ( )
	Local $SELECTEDAPPS = SHOWAPPSELECTIONGUI ( $FOUNDAPPS )
	If $SELECTEDAPPS = + 4294967295 Then
		Return
	ElseIf Not IsArray ( $SELECTEDAPPS ) Then
		MEMOWRITE ( "Firewall rule selection cancelled by user." )
		LOGWRITE ( 1 , "Firewall rule selection cancelled by user." & @CRLF )
		Return
	EndIf
	_INJECTNGLAPPS ( $SELECTEDAPPS )
	SHOWFIREWALLSTATUS ( )
	_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
	If UBound ( $SELECTEDAPPS ) = 0 Then
		MEMOWRITE ( "No applications selected by the user." )
		LOGWRITE ( 1 , "No applications selected." )
		LOGWRITE ( 1 , "Firewall rule creation process completed." & @CRLF )
		TOGGLELOG ( 1 )
		Return
	EndIf
	MEMOWRITE ( "User selected " & UBound ( $SELECTEDAPPS ) & " file(s)." )
	Local $PSCMDCOMPOSITE = ""
	Local $RULESADDED = 0
	Local $ADDEDAPPS [ 0 ]
	For $APP In $SELECTEDAPPS
		$APP = StringStripWS ( $APP , 3 )
		If $APP = "" Then
			MEMOWRITE ( "Skipping empty or invalid selected path." )
			ContinueLoop
		EndIf
		If FileExists ( $APP ) Then
			Local $RULENAME = $APP
			If Not RULEEXISTS ( $RULENAME ) Then
				Local $RULECMD = "New-NetFirewallRule -DisplayName 'Adobe-Block - " & $RULENAME & "' -Direction Outbound -Program '" & $APP & "' -Action Block;"
				$PSCMDCOMPOSITE &= $RULECMD
				MEMOWRITE ( "Adding firewall rule for: " & $APP )
				_ARRAYADD ( $ADDEDAPPS , $APP )
				$RULESADDED += 1
			Else
				MEMOWRITE ( "Rule already exists for: " & $APP & " - Skipping." )
			EndIf
		Else
			MEMOWRITE ( "File not found: " & $APP )
			LOGWRITE ( 1 , "File not found: " & $APP )
		EndIf
	Next
	If $RULESADDED > 0 Then
		LOGWRITE ( 1 , "Selected " & $RULESADDED & " files(s) for new firewall rule(s):" )
		For $APP In $ADDEDAPPS
			LOGWRITE ( 1 , "- " & $APP )
		Next
		Local $IPID = Run ( "powershell.exe -Command """ & $PSCMDCOMPOSITE & """" , "" , @SW_HIDE , $STDERR_CHILD )
		Local $ITIMEOUT = 10000
		Local $IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
		If $IWAITRESULT = 0 Then
			ProcessClose ( $IPID )
			MEMOWRITE ( "Warning: Rule creation timed out after " & $ITIMEOUT & "ms." )
			LOGWRITE ( 1 , "Error: Rule creation timed out." )
		ElseIf @error Then
			MEMOWRITE ( "Error applying firewall rules." )
			LOGWRITE ( 1 , "Error applying firewall rules." )
		Else
			MEMOWRITE ( "Firewall rules applied successfully." )
			LOGWRITE ( 1 , "Firewall rules applied successfully." )
		EndIf
	Else
		MEMOWRITE ( "No new firewall rules to add." )
		LOGWRITE ( 1 , "No new firewall rules were added (all selected rules already exist)." )
	EndIf
	LOGWRITE ( 1 , "Firewall rule creation process completed." & @CRLF )
	TOGGLELOG ( 1 )
EndFunc
Func _WRITELISTTONOTEPAD ( $SFILENAME , $SHEADER , $SLISTTEXT )
	Local $SPATH = @TempDir & "\" & $SFILENAME
	Local $HF = FileOpen ( $SPATH , 2 )
	If $HF = + 4294967295 Then Return ""
	FileWrite ( $HF , $SHEADER & @CRLF & @CRLF & $SLISTTEXT )
	FileClose ( $HF )
	ShellExecute ( "notepad.exe" , """" & $SPATH & """" )
	Return $SPATH
EndFunc
Func _ENABLENGLFIREWALLRULES ( $BFOCUSLOGONDONE = True )
	Local Const $SGROUP = "GenP NGL Firewall"
	Local $ATARGETS = _COLLECTNGLBINARIES ( )
	If UBound ( $ATARGETS ) = 0 Then
		LOGWRITE ( 1 , "NGL firewall: no NGL binaries found on disk - nothing to block." & @CRLF )
		If $BFOCUSLOGONDONE Then TOGGLELOG ( 1 )
		Return 0
	EndIf
	If CHECKTHIRDPARTYFIREWALL ( ) Then
		Local $SFILELIST = ""
		For $SP In $ATARGETS
			$SFILELIST &= $SP & @CRLF
		Next
		Local $SPATHSFILE = _WRITELISTTONOTEPAD ( "NGL_Firewall_Paths.txt" , "GenP - NGL Firewall block targets" & @CRLF & "=================================" & @CRLF & "Add an OUTBOUND BLOCK rule for each file below in your third-party" & @CRLF & "firewall (" & $G_STHIRDPARTYFIREWALL & "). Save or print this for reference." , $SFILELIST )
		Local $IGO = MsgBox ( BitOR ( $MB_YESNO , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "Third-Party Firewall Detected" , "A third-party firewall (" & $G_STHIRDPARTYFIREWALL & ") is active," & @CRLF & "GenP cannot add the NGL block rules automatically." & @CRLF & @CRLF & "The list of files to block has opened in Notepad." & @CRLF & "Add an Outbound Block rule for each one in" & @CRLF & "your own firewall." & @CRLF & @CRLF & "Continue patching now?" & @CRLF & @CRLF & "Yes = continue (adding the rules is on you)." & @CRLF & "No = cancel so you can add them, then patch again." )
		If $IGO = $IDNO Then
			LOGWRITE ( 1 , "Patch cancelled by user at the third-party firewall gate." )
			Return + 4294967197
		EndIf
		LOGWRITE ( 1 , "User continued past the third-party firewall gate." )
		If $BFOCUSLOGONDONE Then TOGGLELOG ( 1 )
		Return 0
	EndIf
	If Not _WINFIREWALLSERVICEREADY ( ) Then
		LOGWRITE ( 1 , "Windows Firewall service is off/unavailable - NGL block rules were skipped." )
		MsgBox ( BitOR ( $MB_OK , $MB_ICONWARNING , $MB_SYSTEMMODAL ) , "Windows Firewall Unavailable" , "The Windows Firewall service is turned off or unavailable," & @CRLF & "so GenP could not add the NGL block rules." & @CRLF & @CRLF & "Your apps are still patched and will work, but NGL is not network-isolated." & @CRLF & "Turn Windows Firewall back on and patch again if you want" & @CRLF & "the isolation. This is on you." )
		If $BFOCUSLOGONDONE Then TOGGLELOG ( 1 )
		Return 0
	EndIf
	Local $MEXISTING = _GETEXISTINGNGLRULEPROGS ( $SGROUP )
	Local $SCOMPOSITE = "" , $IADDED = 0
	For $SEXE In $ATARGETS
		If $MEXISTING .Exists ( StringLower ( $SEXE ) ) Then ContinueLoop
		Local $SFILE = StringRegExpReplace ( $SEXE , "^.*\\" , "" )
		$SCOMPOSITE &= "New-NetFirewallRule -DisplayName 'GenP NGL Block - " & $SFILE & "' -Group '" & $SGROUP & "' -Direction Outbound -Program '" & $SEXE & "' -Action Block -Profile Any -ErrorAction SilentlyContinue | Out-Null; "
		LOGWRITE ( 1 , "NGL firewall: queuing outbound block for " & $SEXE )
		$IADDED += 1
	Next
	If $IADDED = 0 Then
		LOGWRITE ( 1 , "NGL firewall rules already in place - nothing to add." & @CRLF )
		If $BFOCUSLOGONDONE Then TOGGLELOG ( 1 )
		Return 0
	EndIf
	Local $IPID = Run ( "powershell.exe -NoProfile -Command """ & $SCOMPOSITE & """" , "" , @SW_HIDE , $STDERR_CHILD )
	ProcessWaitClose ( $IPID , 20000 )
	LOGWRITE ( 1 , "NGL firewall: added " & $IADDED & " outbound block rule(s) to group '" & $SGROUP & "'." & @CRLF )
	MEMOWRITE ( "NGL firewall rules applied (" & $IADDED & " added)." )
	If $BFOCUSLOGONDONE Then TOGGLELOG ( 1 )
	Return $IADDED
EndFunc
Func _INJECTNGLAPPS ( ByRef $AFILES )
	If $BENABLENGLFIREWALL = 1 Then Return
	Local $SPFBASE = EnvGet ( "ProgramFiles" )
	If $SPFBASE = "" Then $SPFBASE = @HomeDrive & "\Program Files"
	Local $ASTATIC [ 2 ] = [ $SPFBASE & "\" & $G_ANGLRELATIVEPATHS [ 0 ] , $SPFBASE & "\" & $G_ANGLRELATIVEPATHS [ 1 ] ]
	For $SPATH In $ASTATIC
		If FileExists ( $SPATH ) Then _ARRAYADD ( $AFILES , $SPATH )
	Next
	If FileExists ( $MYDEFPATH ) And StringInStr ( FileGetAttrib ( $MYDEFPATH ) , "D" ) Then
		Local $SSCANCMD = "powershell.exe -NoProfile -Command ""Get-ChildItem -Path \""" & $MYDEFPATH & "\"" -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match \""^adobe_licensing_wf.*\.exe$\"" -or $_.Name -match \""^adobe_licensing_helper.*\.exe$\"" } | Select-Object -ExpandProperty FullName"""
		Local $IPID = Run ( @ComSpec & " /c " & $SSCANCMD , "" , @SW_HIDE , $STDOUT_CHILD )
		ProcessWaitClose ( $IPID , 8000 )
		Local $AFOUND = StringSplit ( StringStripWS ( StdoutRead ( $IPID ) , 3 ) , @CRLF , 1 )
		For $I = 1 To $AFOUND [ 0 ]
			Local $SF = StringStripWS ( $AFOUND [ $I ] , 3 )
			If $SF <> "" And FileExists ( $SF ) Then _ARRAYADD ( $AFILES , $SF )
		Next
	EndIf
	If UBound ( $AFILES ) > 0 Then
		$AFILES = _ARRAYUNIQUE ( $AFILES , 0 , 0 , 0 , 0 )
		Local $ACLEAN [ 0 ]
		For $F In $AFILES
			If StringStripWS ( $F , 3 ) <> "" And Not StringIsInt ( $F ) Then _ARRAYADD ( $ACLEAN , $F )
		Next
		$AFILES = $ACLEAN
	EndIf
EndFunc
Func SHOWAPPSELECTIONGUI ( $FOUNDFILES )
	If Not FileExists ( $MYDEFPATH ) Or Not StringInStr ( FileGetAttrib ( $MYDEFPATH ) , "D" ) Then
		_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
		MEMOWRITE ( "Error: Invalid Path: " & $MYDEFPATH )
		LOGWRITE ( 1 , "Error: Invalid Path: " & $MYDEFPATH )
		TOGGLELOG ( 1 )
		Return ""
	EndIf
	If UBound ( $FOUNDFILES ) = 0 Then
		_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
		MEMOWRITE ( "No file(s) found at: " & $MYDEFPATH )
		LOGWRITE ( 1 , "No file(s) found at: " & $MYDEFPATH )
		TOGGLELOG ( 1 )
		Return + 4294967295
	EndIf
	Local $AMAINPOS = WinGetPos ( $MYHGUI )
	Local $IPOPUPX = $AMAINPOS [ 0 ] + ( $AMAINPOS [ 2 ] + 4294966796 ) / 2
	Local $IPOPUPY = $AMAINPOS [ 1 ] + ( $AMAINPOS [ 3 ] + 4294966896 ) / 2
	Local $HGUI = GUICreate ( "Select File(s) to Firewall" , 500 , 400 , $IPOPUPX , $IPOPUPY )
	Local $HSELECTALL = GUICtrlCreateCheckbox ( "Select All" , 10 , 10 )
	Local $HTREEVIEW = GUICtrlCreateTreeView ( 10 , 40 , 480 , 300 , BitOR ( $TVS_CHECKBOXES , $TVS_HASBUTTONS , $TVS_HASLINES , $TVS_LINESATROOT ) )
	Local $HOKBUTTON = GUICtrlCreateButton ( "OK" , 200 , 350 , 100 , 30 )
	GUISetState ( @SW_SHOW )
	Local $DEFPATHCLEAN = StringStripWS ( $MYDEFPATH , 3 )
	If StringRight ( $DEFPATHCLEAN , 1 ) = "\" Then
		$DEFPATHCLEAN = StringTrimRight ( $DEFPATHCLEAN , 1 )
	EndIf
	Local $DEFPATHPARTS = StringSplit ( $DEFPATHCLEAN , "\" , 1 )
	Local $DEFPATHDEPTH = $DEFPATHPARTS [ 0 ]
	Local $APPNODES = ObjCreate ( "Scripting.Dictionary" )
	For $FILE In $FOUNDFILES
		Local $FILENOBAK = StringRegExpReplace ( StringReplace ( $FILE , ".bak" , "" ) , "\\\\+" , "\\" )
		Local $FILEPARTS = StringSplit ( $FILENOBAK , "\" , 1 )
		Local $APPNAME = "Unknown"
		If $FILEPARTS [ 0 ] >= $DEFPATHDEPTH + 1 Then
			$APPNAME = $FILEPARTS [ $DEFPATHDEPTH + 1 ]
		Else
			LOGWRITE ( 1 , "Warning: Short path used in config, using Unknown for: " & $FILENOBAK )
		EndIf
		If Not $APPNODES .Exists ( $APPNAME ) Then
			Local $HAPPNODE = GUICtrlCreateTreeViewItem ( $APPNAME , $HTREEVIEW )
			$APPNODES ( $APPNAME ) = $HAPPNODE
			_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HAPPNODE , False )
		EndIf
		Local $HITEM = GUICtrlCreateTreeViewItem ( $FILE , $APPNODES ( $APPNAME ) )
		_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HITEM , False )
	Next
	LOGWRITE ( 1 , "Found " & UBound ( $FOUNDFILES ) & " file(s) across " & $APPNODES .Count & " application(s)." )
	Global $PREVSTATES = ObjCreate ( "Scripting.Dictionary" )
	Global $GHTREEVIEW = $HTREEVIEW
	Local $HITEM = _GUICTRLTREEVIEW_GETFIRSTITEM ( $HTREEVIEW )
	While $HITEM <> 0
		Local $ITEMTEXT = _GUICTRLTREEVIEW_GETTEXT ( $HTREEVIEW , $HITEM )
		If _GUICTRLTREEVIEW_GETCHILDCOUNT ( $HTREEVIEW , $HITEM ) > 0 Then
			$PREVSTATES ( $ITEMTEXT ) = False
		EndIf
		$HITEM = _GUICTRLTREEVIEW_GETNEXT ( $HTREEVIEW , $HITEM )
	WEnd
	AdlibRegister ( "CheckParentCheckboxes" , 100 )
	Local $BPAUSED = False
	While 1
		Local $NMSG = GUIGetMsg ( )
		Switch $NMSG
		Case $GUI_EVENT_CLOSE
			AdlibUnRegister ( "CheckParentCheckboxes" )
			GUIDelete ( $HGUI )
			Return ""
		Case $HSELECTALL
			AdlibUnRegister ( "CheckParentCheckboxes" )
			Local $CHECKEDSTATE = ( GUICtrlRead ( $HSELECTALL ) = $GUI_CHECKED )
			Local $HITEM = _GUICTRLTREEVIEW_GETFIRSTITEM ( $HTREEVIEW )
			While $HITEM <> 0
				_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HITEM , $CHECKEDSTATE )
				Local $ITEMTEXT = _GUICTRLTREEVIEW_GETTEXT ( $HTREEVIEW , $HITEM )
				If _GUICTRLTREEVIEW_GETCHILDCOUNT ( $HTREEVIEW , $HITEM ) > 0 Then
					$PREVSTATES ( $ITEMTEXT ) = $CHECKEDSTATE
				EndIf
				$HITEM = _GUICTRLTREEVIEW_GETNEXT ( $HTREEVIEW , $HITEM )
			WEnd
			AdlibRegister ( "CheckParentCheckboxes" , 100 )
		Case $HOKBUTTON
			AdlibUnRegister ( "CheckParentCheckboxes" )
			Local $SELECTEDAPPS [ 0 ]
			Local $HITEM = _GUICTRLTREEVIEW_GETFIRSTITEM ( $HTREEVIEW )
			MEMOWRITE ( "Scanning for selected items..." )
			While $HITEM <> 0
				If _GUICTRLTREEVIEW_GETCHECKED ( $HTREEVIEW , $HITEM ) Then
					Local $ITEMTEXT = _GUICTRLTREEVIEW_GETTEXT ( $HTREEVIEW , $HITEM )
					Local $CHILDCOUNT = _GUICTRLTREEVIEW_GETCHILDCOUNT ( $HTREEVIEW , $HITEM )
					If $CHILDCOUNT = + 4294967295 And StringStripWS ( $ITEMTEXT , 3 ) <> "" Then
						_ARRAYADD ( $SELECTEDAPPS , $ITEMTEXT )
					EndIf
				EndIf
				$HITEM = _GUICTRLTREEVIEW_GETNEXT ( $HTREEVIEW , $HITEM )
			WEnd
			_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
			MEMOWRITE ( "Selected " & UBound ( $SELECTEDAPPS ) & " file(s) for firewall rules." )
			GUIDelete ( $HGUI )
			Return $SELECTEDAPPS
		Case $GUI_EVENT_PRIMARYDOWN
			Local $ACURSOR = GUIGetCursorInfo ( $HGUI )
			If IsArray ( $ACURSOR ) And $ACURSOR [ 4 ] = $HTREEVIEW Then
				If Not $BPAUSED Then
					AdlibUnRegister ( "CheckParentCheckboxes" )
					$BPAUSED = True
				EndIf
			EndIf
	Case Else
			If $BPAUSED Then
				AdlibRegister ( "CheckParentCheckboxes" , 100 )
				$BPAUSED = False
			EndIf
		EndSwitch
	WEnd
EndFunc
Func CHECKPARENTCHECKBOXES ( )
	Local $HITEM = _GUICTRLTREEVIEW_GETFIRSTITEM ( $GHTREEVIEW )
	While $HITEM <> 0
		Local $ITEMTEXT = _GUICTRLTREEVIEW_GETTEXT ( $GHTREEVIEW , $HITEM )
		Local $CHILDCOUNT = _GUICTRLTREEVIEW_GETCHILDCOUNT ( $GHTREEVIEW , $HITEM )
		If $CHILDCOUNT > 0 Then
			If IsObj ( $G_MBLOCKEDPARENTS ) And $G_MBLOCKEDPARENTS .Exists ( $ITEMTEXT ) Then
				_GUICTRLTREEVIEW_SETCHECKED ( $GHTREEVIEW , $HITEM , False )
				Local $HBC = _GUICTRLTREEVIEW_GETFIRSTCHILD ( $GHTREEVIEW , $HITEM )
				While $HBC <> 0
					_GUICTRLTREEVIEW_SETCHECKED ( $GHTREEVIEW , $HBC , False )
					$HBC = _GUICTRLTREEVIEW_GETNEXTCHILD ( $GHTREEVIEW , $HBC )
				WEnd
				$PREVSTATES ( $ITEMTEXT ) = False
				$HITEM = _GUICTRLTREEVIEW_GETNEXT ( $GHTREEVIEW , $HITEM )
				ContinueLoop
			EndIf
			Local $CURRENTSTATE = _GUICTRLTREEVIEW_GETCHECKED ( $GHTREEVIEW , $HITEM )
			Local $PREVSTATE = $PREVSTATES ( $ITEMTEXT )
			If $CURRENTSTATE <> $PREVSTATE Then
				$PREVSTATES ( $ITEMTEXT ) = $CURRENTSTATE
				Local $HCHILD = _GUICTRLTREEVIEW_GETFIRSTCHILD ( $GHTREEVIEW , $HITEM )
				While $HCHILD <> 0
					_GUICTRLTREEVIEW_SETCHECKED ( $GHTREEVIEW , $HCHILD , $CURRENTSTATE )
					$HCHILD = _GUICTRLTREEVIEW_GETNEXTCHILD ( $GHTREEVIEW , $HCHILD )
				WEnd
			EndIf
		EndIf
		$HITEM = _GUICTRLTREEVIEW_GETNEXT ( $GHTREEVIEW , $HITEM )
	WEnd
EndFunc
Func SHOWTOGGLERULESGUI ( )
	MEMOWRITE ( "Opening firewall rule toggle options..." )
	Local $AMAINPOS = WinGetPos ( $MYHGUI )
	Local $IPOPUPX = $AMAINPOS [ 0 ] + ( $AMAINPOS [ 2 ] + 4294966996 ) / 2
	Local $IPOPUPY = $AMAINPOS [ 1 ] + ( $AMAINPOS [ 3 ] + 4294967146 ) / 2
	Local $HTOGGLEGUI = GUICreate ( "Toggle Rules" , 300 , 150 , $IPOPUPX , $IPOPUPY )
	Local $HENABLEBUTTON = GUICtrlCreateButton ( "Enable All" , 50 , 50 , 100 , 30 )
	Local $HDISABLEBUTTON = GUICtrlCreateButton ( "Disable All" , 150 , 50 , 100 , 30 )
	Local $HCANCELBUTTON = GUICtrlCreateButton ( "Cancel" , 100 , 100 , 100 , 30 )
	GUISetState ( @SW_SHOW )
	While 1
		Switch GUIGetMsg ( )
		Case $GUI_EVENT_CLOSE , $HCANCELBUTTON
			MEMOWRITE ( "Toggle rules operation cancelled." )
			GUIDelete ( $HTOGGLEGUI )
			Return
		Case $HENABLEBUTTON
			_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
			GUIDelete ( $HTOGGLEGUI )
			ENABLEALLFWRULES ( )
			Return
		Case $HDISABLEBUTTON
			_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
			GUIDelete ( $HTOGGLEGUI )
			DISABLEALLFWRULES ( )
			Return
		EndSwitch
	WEnd
EndFunc
Func ENABLEALLFWRULES ( )
	MEMOWRITE ( "Enabling all GenP firewall rules..." )
	LOGWRITE ( 1 , "Starting process to enable all GenP firewall rules." )
	If CHECKTHIRDPARTYFIREWALL ( ) Then
		MEMOWRITE ( "Third-party firewall detected. Cannot modify rules." )
		LOGWRITE ( 1 , "Third-party firewall detected" & ( $G_STHIRDPARTYFIREWALL <> "" ? " (" & $G_STHIRDPARTYFIREWALL & ")" : "" ) & "." & @CRLF & "This option only supports Windows Firewall." )
		LOGWRITE ( 1 , "Enable rules process completed." & @CRLF )
		TOGGLELOG ( 1 )
		Return
	EndIf
	Local $SCMD = "powershell.exe -Command ""Get-NetFirewallRule -Direction Outbound | Where-Object { $_.DisplayName -like 'Adobe-Block*' } | Select-Object -Property DisplayName"""
	Local $IPID = Run ( @ComSpec & " /c " & $SCMD , "" , @SW_HIDE , $STDOUT_CHILD + $STDERR_CHILD )
	Local $SOUTPUT = ""
	Local $ITIMEOUT = 5000
	Local $IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		MEMOWRITE ( "Warning: Rule scan timed out after " & $ITIMEOUT & "ms." )
	EndIf
	$SOUTPUT = StdoutRead ( $IPID )
	Local $ARULES = StringSplit ( StringStripWS ( $SOUTPUT , 3 ) , @CRLF , 1 )
	Local $IRULECOUNT = 0
	For $I = 1 To $ARULES [ 0 ]
		If StringInStr ( $ARULES [ $I ] , "Adobe-Block" ) Then $IRULECOUNT += 1
	Next
	If $IRULECOUNT = 0 Then
		MEMOWRITE ( "No GenP firewall rules found to enable." )
		LOGWRITE ( 1 , "No GenP firewall rules found." )
		LOGWRITE ( 1 , "Enable rules process completed." & @CRLF )
		TOGGLELOG ( 1 )
		Return
	EndIf
	MEMOWRITE ( "Enabling " & $IRULECOUNT & " Adobe-Block rule(s)..." )
	LOGWRITE ( 1 , "Enabling " & $IRULECOUNT & " rule(s):" )
	For $I = 1 To $ARULES [ 0 ]
		If StringInStr ( $ARULES [ $I ] , "Adobe-Block" ) Then
			LOGWRITE ( 1 , "- " & StringStripWS ( $ARULES [ $I ] , 3 ) )
		EndIf
	Next
	Local $SENABLECMD = "powershell.exe -Command ""Get-NetFirewallRule -Direction Outbound | Where-Object { $_.DisplayName -like 'Adobe-Block*' } | Enable-NetFirewallRule"""
	Local $IPIDENABLE = Run ( $SENABLECMD , "" , @SW_HIDE , $STDERR_CHILD )
	$IWAITRESULT = ProcessWaitClose ( $IPIDENABLE , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPIDENABLE )
		MEMOWRITE ( "Warning: Rule enabling timed out after " & $ITIMEOUT & "ms." )
		LOGWRITE ( 1 , "Error: Rule enabling timed out." )
	ElseIf @error Then
		MEMOWRITE ( "Error enabling firewall rules." )
		LOGWRITE ( 1 , "Error enabling firewall rules." )
	Else
		MEMOWRITE ( "All GenP firewall rules enabled successfully." )
		LOGWRITE ( 1 , "All GenP firewall rules enabled successfully." )
	EndIf
	LOGWRITE ( 1 , "Enable rules process completed." & @CRLF )
	TOGGLELOG ( 1 )
EndFunc
Func DISABLEALLFWRULES ( )
	MEMOWRITE ( "Disabling all GenP firewall rules..." )
	LOGWRITE ( 1 , "Starting process to disable all GenP firewall rules." )
	If CHECKTHIRDPARTYFIREWALL ( ) Then
		MEMOWRITE ( "Third-party firewall detected. Cannot modify rules." )
		LOGWRITE ( 1 , "Third-party firewall detected" & ( $G_STHIRDPARTYFIREWALL <> "" ? " (" & $G_STHIRDPARTYFIREWALL & ")" : "" ) & "." & @CRLF & "This option only supports Windows Firewall." )
		LOGWRITE ( 1 , "Disable rules process completed." & @CRLF )
		TOGGLELOG ( 1 )
		Return
	EndIf
	Local $SCMD = "powershell.exe -Command ""Get-NetFirewallRule -Direction Outbound | Where-Object { $_.DisplayName -like 'Adobe-Block*' } | Select-Object -Property DisplayName"""
	Local $IPID = Run ( @ComSpec & " /c " & $SCMD , "" , @SW_HIDE , $STDOUT_CHILD + $STDERR_CHILD )
	Local $SOUTPUT = ""
	Local $ITIMEOUT = 5000
	Local $IWAITRESULT = ProcessWaitClose ( $IPID , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPID )
		MEMOWRITE ( "Warning: Rule scan timed out after " & $ITIMEOUT & "ms." )
	EndIf
	$SOUTPUT = StdoutRead ( $IPID )
	Local $ARULES = StringSplit ( StringStripWS ( $SOUTPUT , 3 ) , @CRLF , 1 )
	Local $IRULECOUNT = 0
	For $I = 1 To $ARULES [ 0 ]
		If StringInStr ( $ARULES [ $I ] , "Adobe-Block" ) Then $IRULECOUNT += 1
	Next
	If $IRULECOUNT = 0 Then
		MEMOWRITE ( "No GenP firewall rules found to disable." )
		LOGWRITE ( 1 , "No GenP firewall rules found." )
		LOGWRITE ( 1 , "Disable rules process completed." & @CRLF )
		TOGGLELOG ( 1 )
		Return
	EndIf
	MEMOWRITE ( "Disabling " & $IRULECOUNT & " Adobe-Block rule(s)..." )
	LOGWRITE ( 1 , "Disabling " & $IRULECOUNT & " rule(s):" )
	For $I = 1 To $ARULES [ 0 ]
		If StringInStr ( $ARULES [ $I ] , "Adobe-Block" ) Then
			LOGWRITE ( 1 , "- " & StringStripWS ( $ARULES [ $I ] , 3 ) )
		EndIf
	Next
	Local $SDISABLECMD = "powershell.exe -Command ""Get-NetFirewallRule -Direction Outbound | Where-Object { $_.DisplayName -like 'Adobe-Block*' } | Disable-NetFirewallRule"""
	Local $IPIDDISABLE = Run ( $SDISABLECMD , "" , @SW_HIDE , $STDERR_CHILD )
	$IWAITRESULT = ProcessWaitClose ( $IPIDDISABLE , $ITIMEOUT )
	If $IWAITRESULT = 0 Then
		ProcessClose ( $IPIDDISABLE )
		MEMOWRITE ( "Warning: Rule disabling timed out after " & $ITIMEOUT & "ms." )
		LOGWRITE ( 1 , "Error: Rule disabling timed out." )
	ElseIf @error Then
		MEMOWRITE ( "Error disabling firewall rules." )
		LOGWRITE ( 1 , "Error disabling firewall rules." )
	Else
		MEMOWRITE ( "All GenP firewall rules disabled successfully." )
		LOGWRITE ( 1 , "All GenP firewall rules disabled successfully." )
	EndIf
	LOGWRITE ( 1 , "Disable rules process completed." & @CRLF )
	TOGGLELOG ( 1 )
EndFunc
Func ISUPXPACKED ( $SFILEPATH )
	Local $HFILE = FileOpen ( $SFILEPATH , 16 )
	If $HFILE = + 4294967295 Then
		LOGWRITE ( 1 , "Error: Failed to open file for UPX check: " & $SFILEPATH )
		Return False
	EndIf
	Local $BDATA = FileRead ( $HFILE )
	FileClose ( $HFILE )
	If @error Then
		LOGWRITE ( 1 , "Error: Failed to read file for UPX check: " & $SFILEPATH )
		Return False
	EndIf
	Local $SHEXDATA = String ( $BDATA )
	If StringInStr ( $SHEXDATA , "55505821" ) Or StringInStr ( $SHEXDATA , "007465787400" ) Or StringInStr ( $SHEXDATA , "746578743100" ) Then
		Return True
	EndIf
	Return False
EndFunc
Func PATCHUPXHEADER ( $SFILEPATH )
	Local Const $SUPX0 = "005550583000"
	Local Const $SUPX1 = "555058310000"
	Local $ACUSTOMHEADERS1 = [ "007465787400" ]
	Local $ACUSTOMHEADERS2 = [ "746578743100" ]
	Local $SBACKUPPATH = $SFILEPATH & ".bak"
	If Not FileCopy ( $SFILEPATH , $SBACKUPPATH , 1 ) Then
		MEMOWRITE ( "Error: Failed to create backup for: " & $SFILEPATH )
		LOGWRITE ( 1 , "Error: Failed to create backup for: " & $SFILEPATH )
		Return False
	EndIf
	Local $HFILE = FileOpen ( $SFILEPATH , 16 )
	If $HFILE = + 4294967295 Then
		MEMOWRITE ( "Error: Failed to open file for patching: " & $SFILEPATH )
		LOGWRITE ( 1 , "Error: Failed to open file for patching: " & $SFILEPATH )
		Return False
	EndIf
	Local $BDATA = FileRead ( $HFILE )
	FileClose ( $HFILE )
	If @error Then
		MEMOWRITE ( "Error: Failed to read file for patching: " & $SFILEPATH )
		LOGWRITE ( 1 , "Error: Failed to read file for patching: " & $SFILEPATH )
		Return False
	EndIf
	Local $SHEXDATA = String ( $BDATA )
	Local $BMODIFIED = False
	For $SHEADER In $ACUSTOMHEADERS1
		If StringInStr ( $SHEXDATA , $SHEADER ) Then
			$SHEXDATA = StringReplace ( $SHEXDATA , $SHEADER , $SUPX0 )
			$BMODIFIED = True
			ExitLoop
		EndIf
	Next
	For $SHEADER In $ACUSTOMHEADERS2
		If StringInStr ( $SHEXDATA , $SHEADER ) Then
			$SHEXDATA = StringReplace ( $SHEXDATA , $SHEADER , $SUPX1 )
			$BMODIFIED = True
			ExitLoop
		EndIf
	Next
	If Not $BMODIFIED Then
		MEMOWRITE ( "No custom UPX headers found in: " & $SFILEPATH )
		FileDelete ( $SBACKUPPATH )
		Return True
	EndIf
	Local $BMODIFIEDDATA = Binary ( "0x" & StringMid ( $SHEXDATA , 3 ) )
	Local $HFILEWRITE = FileOpen ( $SFILEPATH , 18 )
	If $HFILEWRITE = + 4294967295 Then
		MEMOWRITE ( "Error: Failed to open file for writing: " & $SFILEPATH )
		LOGWRITE ( 1 , "Error: Failed to open file for writing: " & $SFILEPATH )
		FileCopy ( $SBACKUPPATH , $SFILEPATH , 1 )
		FileDelete ( $SBACKUPPATH )
		Return False
	EndIf
	FileWrite ( $HFILEWRITE , $BMODIFIEDDATA )
	FileClose ( $HFILEWRITE )
	If @error Then
		MEMOWRITE ( "Error: Failed to write patched data to: " & $SFILEPATH )
		LOGWRITE ( 1 , "Error: Failed to write patched data to: " & $SFILEPATH )
		FileCopy ( $SBACKUPPATH , $SFILEPATH , 1 )
		FileDelete ( $SBACKUPPATH )
		Return False
	EndIf
	MEMOWRITE ( "Successfully patched UPX headers in: " & $SFILEPATH )
	Return True
EndFunc
Func ADDDEVOVERRIDE ( )
	If Not IsAdmin ( ) Then
		MEMOWRITE ( "Error: Administrator rights required to set WinTrust registry keys." )
		LOGWRITE ( 1 , "Error: Administrator rights required for registry access." )
		Return False
	EndIf
	Local $IIFEO = RegRead ( $G_SWT_IFEO , "DevOverrideEnable" )
	Local $ISXS = RegRead ( $G_SWT_SXS , "DevOverrideEnable" )
	Local $IWT64 = RegRead ( $G_SWT_WT64 , "EnableCertPaddingCheck" )
	Local $IWT32 = RegRead ( $G_SWT_WT32 , "EnableCertPaddingCheck" )
	If $IIFEO = 1 And $ISXS = 1 And $IWT64 = 0 And $IWT32 = 0 Then
		MEMOWRITE ( "WinTrust override already fully enabled across all four keys." )
		LOGWRITE ( 1 , "All four WinTrust keys already set correctly; no action." )
		IniWrite ( $PATCHSTATESINI , "Info" , "DevOverrideEnable" , "1" )
		Return True
	EndIf
	Local $IERR = 0 , $IFAILMASK = 0
	If Not RegWrite ( $G_SWT_IFEO , "DevOverrideEnable" , "REG_DWORD" , 1 ) Then
		$IERR += 1
		$IFAILMASK = BitOR ( $IFAILMASK , 1 )
	EndIf
	If Not RegWrite ( $G_SWT_SXS , "DevOverrideEnable" , "REG_DWORD" , 1 ) Then
		$IERR += 1
		$IFAILMASK = BitOR ( $IFAILMASK , 2 )
	EndIf
	If Not RegWrite ( $G_SWT_WT64 , "EnableCertPaddingCheck" , "REG_DWORD" , 0 ) Then
		$IERR += 1
		$IFAILMASK = BitOR ( $IFAILMASK , 4 )
	EndIf
	If Not RegWrite ( $G_SWT_WT32 , "EnableCertPaddingCheck" , "REG_DWORD" , 0 ) Then
		$IERR += 1
		$IFAILMASK = BitOR ( $IFAILMASK , 8 )
	EndIf
	If $IERR > 0 Then
		Local $SFAIL = ""
		If BitAND ( $IFAILMASK , 1 ) Then $SFAIL &= "IFEO, "
		If BitAND ( $IFAILMASK , 2 ) Then $SFAIL &= "SxS, "
		If BitAND ( $IFAILMASK , 4 ) Then $SFAIL &= "Wintrust64, "
		If BitAND ( $IFAILMASK , 8 ) Then $SFAIL &= "Wintrust32, "
		$SFAIL = StringTrimRight ( $SFAIL , 2 )
		MEMOWRITE ( "Error: Failed to write " & $IERR & " of 4 WinTrust keys: " & $SFAIL )
		LOGWRITE ( 1 , "WinTrust enable: " & $IERR & " key(s) failed (" & $SFAIL & "). Check antivirus / permissions." )
		IniWrite ( $PATCHSTATESINI , "Info" , "DevOverrideEnable" , "partial" )
		Return False
	EndIf
	MEMOWRITE ( "Enabled WinTrust override (IFEO + SxS + Wintrust 64/32-bit cert padding check)." )
	LOGWRITE ( 1 , "All four WinTrust override keys set successfully." )
	IniWrite ( $PATCHSTATESINI , "Info" , "DevOverrideEnable" , "1" )
	SHOWREBOOTPOPUP ( )
	Return True
EndFunc
Func REMOVEDEVOVERRIDE ( )
	If Not IsAdmin ( ) Then
		MEMOWRITE ( "Error: Administrator rights required to remove WinTrust registry keys." )
		LOGWRITE ( 1 , "Error: Administrator rights required for registry access." )
		Return False
	EndIf
	Local $IIFEO = RegRead ( $G_SWT_IFEO , "DevOverrideEnable" )
	Local $IIFEOERR = @error
	Local $ISXS = RegRead ( $G_SWT_SXS , "DevOverrideEnable" )
	Local $ISXSERR = @error
	Local $IWT64 = RegRead ( $G_SWT_WT64 , "EnableCertPaddingCheck" )
	Local $IWT64ERR = @error
	Local $IWT32 = RegRead ( $G_SWT_WT32 , "EnableCertPaddingCheck" )
	Local $IWT32ERR = @error
	If ( $IIFEOERR <> 0 Or $IIFEO = 0 ) And ( $ISXSERR <> 0 Or $ISXS = 0 ) And ( $IWT64ERR <> 0 Or $IWT64 = 1 ) And ( $IWT32ERR <> 0 Or $IWT32 = 1 ) Then
		MEMOWRITE ( "WinTrust override already at default state; no action." )
		LOGWRITE ( 1 , "All four WinTrust keys already restored or absent." )
		IniWrite ( $PATCHSTATESINI , "Info" , "DevOverrideEnable" , "0" )
		Return True
	EndIf
	Local $IERR = 0 , $IFAILMASK = 0
	If Not RegWrite ( $G_SWT_IFEO , "DevOverrideEnable" , "REG_DWORD" , 0 ) Then
		$IERR += 1
		$IFAILMASK = BitOR ( $IFAILMASK , 1 )
	EndIf
	If Not RegWrite ( $G_SWT_SXS , "DevOverrideEnable" , "REG_DWORD" , 0 ) Then
		$IERR += 1
		$IFAILMASK = BitOR ( $IFAILMASK , 2 )
	EndIf
	If Not RegWrite ( $G_SWT_WT64 , "EnableCertPaddingCheck" , "REG_DWORD" , 1 ) Then
		$IERR += 1
		$IFAILMASK = BitOR ( $IFAILMASK , 4 )
	EndIf
	If Not RegWrite ( $G_SWT_WT32 , "EnableCertPaddingCheck" , "REG_DWORD" , 1 ) Then
		$IERR += 1
		$IFAILMASK = BitOR ( $IFAILMASK , 8 )
	EndIf
	If $IERR > 0 Then
		Local $SFAIL = ""
		If BitAND ( $IFAILMASK , 1 ) Then $SFAIL &= "IFEO, "
		If BitAND ( $IFAILMASK , 2 ) Then $SFAIL &= "SxS, "
		If BitAND ( $IFAILMASK , 4 ) Then $SFAIL &= "Wintrust64, "
		If BitAND ( $IFAILMASK , 8 ) Then $SFAIL &= "Wintrust32, "
		$SFAIL = StringTrimRight ( $SFAIL , 2 )
		MEMOWRITE ( "Error: Failed to restore " & $IERR & " of 4 WinTrust keys: " & $SFAIL )
		LOGWRITE ( 1 , "WinTrust restore: " & $IERR & " key(s) failed (" & $SFAIL & ")." )
		IniWrite ( $PATCHSTATESINI , "Info" , "DevOverrideEnable" , "partial" )
		Return False
	EndIf
	MEMOWRITE ( "Disabled WinTrust override; restored default security across all four keys." )
	LOGWRITE ( 1 , "All four WinTrust keys restored to default." )
	IniWrite ( $PATCHSTATESINI , "Info" , "DevOverrideEnable" , "0" )
	SHOWREBOOTPOPUP ( )
	Return True
EndFunc
Func SHOWREBOOTPOPUP ( )
	Local $AMAINPOS = WinGetPos ( $MYHGUI )
	Local $IPOPUPX = $AMAINPOS [ 0 ] + ( $AMAINPOS [ 2 ] + 4294967096 ) / 2
	Local $IPOPUPY = $AMAINPOS [ 1 ] + ( $AMAINPOS [ 3 ] + 4294967196 ) / 2
	Local $HPOPUP = GUICreate ( "" , 200 , 100 , $IPOPUPX , $IPOPUPY , BitOR ( $WS_POPUP , $WS_BORDER ) , $WS_EX_TOPMOST )
	GUICtrlCreateLabel ( "System reboot required for changes to take effect." , 10 , 10 , 180 , 40 , $SS_CENTER )
	Local $IDOK = GUICtrlCreateButton ( "OK" , 50 , 60 , 100 , 30 )
	GUISetState ( @SW_SHOW )
	While 1
		If GUIGetMsg ( ) = $IDOK Then ExitLoop
	WEnd
	GUIDelete ( $HPOPUP )
EndFunc
Func _MONOINFOBOX ( $STITLE , $SBODY , $IAUTOSECS = 0 )
	Local $IW = 470 , $IH = 240
	Local $AP = WinGetPos ( $MYHGUI ) , $IX , $IY
	If IsArray ( $AP ) And $AP [ 0 ] > + 4294937296 And $AP [ 1 ] > + 4294937296 Then
		$IX = $AP [ 0 ] + ( $AP [ 2 ] - $IW ) / 2
		$IY = $AP [ 1 ] + ( $AP [ 3 ] - $IH ) / 2
	Else
		$IX = ( @DesktopWidth - $IW ) / 2
		$IY = ( @DesktopHeight - $IH ) / 2
	EndIf
	Local $HGUI = GUICreate ( $STITLE , $IW , $IH , $IX , $IY , BitOR ( $WS_CAPTION , $WS_POPUP , $WS_SYSMENU ) , $WS_EX_TOPMOST )
	Local $IDLBL = GUICtrlCreateLabel ( $SBODY , 16 , 14 , $IW + 4294967264 , $IH + 4294967234 )
	GUICtrlSetFont ( $IDLBL , 10 , 400 , 0 , "Consolas" )
	Local $SOKTEXT = ( $IAUTOSECS > 0 ? "OK  (" & $IAUTOSECS & ")" : "OK" )
	Local $IDOK = GUICtrlCreateButton ( $SOKTEXT , ( $IW + 4294967186 ) / 2 , $IH + 4294967256 , 110 , 28 )
	GUISetState ( @SW_SHOW , $HGUI )
	Local $ISTART = TimerInit ( ) , $ILAST = + 4294967295
	While 1
		If $IAUTOSECS > 0 Then
			Local $ILEFT = $IAUTOSECS - Int ( TimerDiff ( $ISTART ) / 1000 )
			If $ILEFT <> $ILAST Then
				$ILAST = $ILEFT
				If $ILEFT <= 0 Then ExitLoop
				GUICtrlSetData ( $IDOK , "OK  (" & $ILEFT & ")" )
			EndIf
		EndIf
		Switch GUIGetMsg ( )
		Case $IDOK , $GUI_EVENT_CLOSE
			ExitLoop
		EndSwitch
		Sleep ( 20 )
	WEnd
	GUIDelete ( $HGUI )
EndFunc
Func _RELOADADOBENOW ( )
	LOGWRITE ( 1 , @CRLF & "Reloading Adobe - stopping the Adobe process/service tree so patched files reload..." )
	Local $ISURVIVED = _STOPALLADOBEPROCESSES ( )
	If $ISURVIVED = 0 Then
		LOGWRITE ( 1 , "Adobe reloaded cleanly. Patched files will load next time Creative Cloud is opened." )
	Else
		LOGWRITE ( 1 , $ISURVIVED & " Adobe process(es) survived - if the Install/Open state misbehaves, a full restart will clear it." )
	EndIf
EndFunc
Func _SUPPRESSCCTUTORIALS ( )
	Local $SOOBE = @LocalAppDataDir & "\Adobe\OOBE"
	If Not FileExists ( $SOOBE ) Then Return
	Local $AFILES = _FILELISTTOARRAY ( $SOOBE , "*.prefs" , 1 )
	If Not IsArray ( $AFILES ) Then Return
	Local $ICHANGED = 0
	For $I = 1 To $AFILES [ 0 ]
		Local $SPATH = $SOOBE & "\" & $AFILES [ $I ]
		Local $SCONTENT = FileRead ( $SPATH )
		If @error Or Not StringInStr ( $SCONTENT , "statusLight"">0<" ) Then ContinueLoop
		Local $SNEW = StringReplace ( $SCONTENT , "statusLight"">0<" , "statusLight"">1<" )
		If $SNEW <> $SCONTENT Then
			Local $HF = FileOpen ( $SPATH , 2 )
			If $HF <> + 4294967295 Then
				FileWrite ( $HF , $SNEW )
				FileClose ( $HF )
				$ICHANGED += 1
			EndIf
		EndIf
	Next
	If $ICHANGED > 0 Then LOGWRITE ( 1 , "CC onboarding: marked tutorials as seen in " & $ICHANGED & " prefs file(s)." )
EndFunc
Func _FINALISEPATCHRUN ( )
	_REFRESHLOG ( )
	_RELOADADOBENOW ( )
	_SUPPRESSCCTUTORIALS ( )
	_LOGBETARUNNOTICE ( )
	_LOGLIGHTROOMCLOUDNOTICE ( )
	_REFRESHLOG ( )
EndFunc
Func MANAGEWINTRUST ( )
	Local $AMAINPOS = WinGetPos ( $MYHGUI )
	Local $IPOPUPX = $AMAINPOS [ 0 ] + ( $AMAINPOS [ 2 ] + 4294966996 ) / 2
	Local $IPOPUPY = $AMAINPOS [ 1 ] + ( $AMAINPOS [ 3 ] + 4294967146 ) / 2
	Local $HGUI = GUICreate ( "Manage WinTrust" , 300 , 150 , $IPOPUPX , $IPOPUPY )
	Local $HTRUSTBUTTON = GUICtrlCreateButton ( "Trust" , 50 , 50 , 100 , 30 )
	Local $HUNTRUSTBUTTON = GUICtrlCreateButton ( "Untrust" , 150 , 50 , 100 , 30 )
	Local $HCANCELBUTTON = GUICtrlCreateButton ( "Cancel" , 100 , 100 , 100 , 30 )
	GUISetState ( @SW_SHOW )
	While 1
		Switch GUIGetMsg ( )
		Case $GUI_EVENT_CLOSE , $HCANCELBUTTON
			MEMOWRITE ( "WinTrust management cancelled." )
			GUIDelete ( $HGUI )
			Return
		Case $HTRUSTBUTTON
			GUIDelete ( $HGUI )
			TRUSTEXES ( )
			Return
		Case $HUNTRUSTBUTTON
			GUIDelete ( $HGUI )
			UNTRUSTEXES ( )
			Return
		EndSwitch
	WEnd
EndFunc
Func _GETAFTERFXVERSION ( $SPATHTOEXE )
	Local $ARET [ 2 ] = [ 0 , 0 ]
	If Not FileExists ( $SPATHTOEXE ) Then Return $ARET
	Local $SVER = FileGetVersion ( $SPATHTOEXE )
	If @error Or $SVER = "" Or StringRegExp ( $SVER , "^0\.0\.0\.0?" ) Then
		$SVER = FileGetVersion ( $SPATHTOEXE , $FV_PRODUCTVERSION )
		If @error Then $SVER = ""
	EndIf
	If $SVER = "" Then Return $ARET
	Local $APARTS = StringSplit ( $SVER , "." )
	If $APARTS [ 0 ] >= 2 Then
		$ARET [ 0 ] = Number ( $APARTS [ 1 ] )
		$ARET [ 1 ] = Number ( $APARTS [ 2 ] )
	EndIf
	Return $ARET
EndFunc
Func _ISAEBLOCKEDBYVERSION ( $IMAJOR , $IMINOR )
	If $IMAJOR > 25 Then Return True
	If $IMAJOR = 25 And $IMINOR >= 4 Then Return True
	Return False
EndFunc
Func _EVALUATEAEBLOCK ( $HTREEVIEW , $HPARENT , $SAPPNAME )
	If Not StringInStr ( $SAPPNAME , "After Effects" ) Then Return False
	Local $SAFTERFXPATH = ""
	Local $SANYCHILDPATH = ""
	Local $ACHILDPATHS [ 0 ]
	Local $HCHILD = _GUICTRLTREEVIEW_GETFIRSTCHILD ( $HTREEVIEW , $HPARENT )
	While $HCHILD <> 0
		Local $SCHILDTEXT = _GUICTRLTREEVIEW_GETTEXT ( $HTREEVIEW , $HCHILD )
		_ARRAYADD ( $ACHILDPATHS , $SCHILDTEXT )
		If $SANYCHILDPATH = "" Then $SANYCHILDPATH = $SCHILDTEXT
		If StringRegExp ( $SCHILDTEXT , "(?i)\\AfterFX( \(Beta\))?\.exe$" ) Then
			$SAFTERFXPATH = $SCHILDTEXT
		EndIf
		$HCHILD = _GUICTRLTREEVIEW_GETNEXTCHILD ( $HTREEVIEW , $HCHILD )
	WEnd
	If $SAFTERFXPATH = "" Then
		If $SANYCHILDPATH <> "" Then
			Local $AMATCH = StringRegExp ( $SANYCHILDPATH , "(?i)^(.*?\\Adobe After Effects[^\\]*\\)" , 1 )
			If IsArray ( $AMATCH ) Then
				Local $SAEROOT = $AMATCH [ 0 ]
				If FileExists ( $SAEROOT & "Support Files\AfterFX.exe" ) Then
					$SAFTERFXPATH = $SAEROOT & "Support Files\AfterFX.exe"
				ElseIf FileExists ( $SAEROOT & "AfterFX.exe" ) Then
					$SAFTERFXPATH = $SAEROOT & "AfterFX.exe"
				ElseIf FileExists ( $SAEROOT & "Support Files\AfterFX (Beta).exe" ) Then
					$SAFTERFXPATH = $SAEROOT & "Support Files\AfterFX (Beta).exe"
				ElseIf FileExists ( $SAEROOT & "AfterFX (Beta).exe" ) Then
					$SAFTERFXPATH = $SAEROOT & "AfterFX (Beta).exe"
				EndIf
			EndIf
		EndIf
	EndIf
	Local $AVER [ 2 ] = [ 0 , 0 ]
	If $SAFTERFXPATH <> "" Then
		$AVER = _GETAFTERFXVERSION ( $SAFTERFXPATH )
	EndIf
	If $AVER [ 0 ] = 0 And $AVER [ 1 ] = 0 Then
		Local $SINIVER = ""
		$SINIVER = IniRead ( $PATCHSTATESINI , "App_Version" , $SAPPNAME , "" )
		If $SINIVER = "" Then
			Local $SSTRIPNAME = StringRegExpReplace ( $SAPPNAME , "^(?i)Adobe\s+" , "" )
			$SINIVER = IniRead ( $PATCHSTATESINI , "App_Version" , $SSTRIPNAME , "" )
			If $SINIVER = "" Then
				Local $SCORE = StringRegExpReplace ( $SSTRIPNAME , "\s*\(Beta\)" , "" )
				Local $BISBETA = StringInStr ( $SSTRIPNAME , "(Beta)" ) > 0
				Local $ASEC = IniReadSection ( $PATCHSTATESINI , "App_Version" )
				If IsArray ( $ASEC ) Then
					For $K = 1 To $ASEC [ 0 ] [ 0 ]
						Local $SKEY = $ASEC [ $K ] [ 0 ]
						If StringRegExp ( $SKEY , "(?i)^" & $SCORE & "(\s+\d{4})?(\s*\(Beta\))?$" ) Then
							Local $BKEYISBETA = StringInStr ( $SKEY , "(Beta)" ) > 0
							If $BKEYISBETA = $BISBETA Then
								$SINIVER = $ASEC [ $K ] [ 1 ]
								ExitLoop
							EndIf
						EndIf
					Next
				EndIf
			EndIf
		EndIf
		If $SINIVER <> "" Then
			Local $SINISTRIPPED = StringRegExpReplace ( $SINIVER , "^v" , "" )
			Local $AINIPARTS = StringSplit ( $SINISTRIPPED , "." )
			If $AINIPARTS [ 0 ] >= 2 Then
				$AVER [ 0 ] = Number ( $AINIPARTS [ 1 ] )
				$AVER [ 1 ] = Number ( $AINIPARTS [ 2 ] )
				LOGWRITE ( 1 , "WinTrust: AE version for '" & $SAPPNAME & "' resolved via patch_states.ini fallback: v" & $AVER [ 0 ] & "." & $AVER [ 1 ] )
			EndIf
		EndIf
	EndIf
	If $AVER [ 0 ] = 0 And $AVER [ 1 ] = 0 Then Return False
	If Not _ISAEBLOCKEDBYVERSION ( $AVER [ 0 ] , $AVER [ 1 ] ) Then Return False
	Local $SNEWLABEL = $SAPPNAME & "  (No WinTrust - v25.4+)"
	_GUICTRLTREEVIEW_SETTEXT ( $HTREEVIEW , $HPARENT , $SNEWLABEL )
	If Not IsObj ( $G_MBLOCKEDPARENTS ) Then $G_MBLOCKEDPARENTS = ObjCreate ( "Scripting.Dictionary" )
	If Not IsObj ( $G_MBLOCKEDAPPPATHS ) Then $G_MBLOCKEDAPPPATHS = ObjCreate ( "Scripting.Dictionary" )
	$G_MBLOCKEDPARENTS .Item ( $SNEWLABEL ) = True
	For $SPATH In $ACHILDPATHS
		$G_MBLOCKEDAPPPATHS .Item ( StringLower ( $SPATH ) ) = True
	Next
	_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HPARENT , False )
	$HCHILD = _GUICTRLTREEVIEW_GETFIRSTCHILD ( $HTREEVIEW , $HPARENT )
	While $HCHILD <> 0
		_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HCHILD , False )
		$HCHILD = _GUICTRLTREEVIEW_GETNEXTCHILD ( $HTREEVIEW , $HCHILD )
	WEnd
	LOGWRITE ( 1 , "WinTrust: blocked AE parent '" & $SAPPNAME & "' (AfterFX.exe v" & $AVER [ 0 ] & "." & $AVER [ 1 ] & " - No WinTrust)" )
	Return True
EndFunc
Func FINDTRUSTEXES ( )
	Local $FOUNDAPPS = FINDAPPS ( True , $G_SWINTRUSTPATH )
	Local $FOUNDEXES [ 0 ]
	For $APP In $FOUNDAPPS
		Local $APPDIR = StringLeft ( $APP , StringInStr ( $APP , "\" , 0 , + 4294967295 ) + 4294967295 )
		Local $APPNAME = StringMid ( $APP , StringInStr ( $APP , "\" , 0 , + 4294967295 ) + 1 )
		Local $LOCALDIR = $APPDIR & "\" & $APPNAME & ".local"
		Local $DLLPATH = $LOCALDIR & "\wintrust.dll"
		If FileExists ( $DLLPATH ) Then
			_ARRAYADD ( $FOUNDEXES , $APP )
		EndIf
	Next
	Return $FOUNDEXES
EndFunc
Func FINDUNTRUSTEDEXES ( )
	Local $FOUNDAPPS = FINDAPPS ( True , $G_SWINTRUSTPATH )
	Local $FOUNDEXES [ 0 ]
	For $APP In $FOUNDAPPS
		Local $APPDIR = StringLeft ( $APP , StringInStr ( $APP , "\" , 0 , + 4294967295 ) + 4294967295 )
		Local $APPNAME = StringMid ( $APP , StringInStr ( $APP , "\" , 0 , + 4294967295 ) + 1 )
		Local $LOCALDIR = $APPDIR & "\" & $APPNAME & ".local"
		Local $DLLPATH = $LOCALDIR & "\wintrust.dll"
		If Not FileExists ( $DLLPATH ) Then
			_ARRAYADD ( $FOUNDEXES , $APP )
		EndIf
	Next
	Return $FOUNDEXES
EndFunc
Func TRUSTEXES ( )
	MEMOWRITE ( "Scanning for applications to trust..." )
	Local $FOUNDAPPS = FINDUNTRUSTEDEXES ( )
	If UBound ( $FOUNDAPPS ) = 0 Then
		_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
		MEMOWRITE ( "No untrusted applications found at: " & $G_SWINTRUSTPATH & " - all eligible apps are already trusted." )
		LOGWRITE ( 1 , "No untrusted applications found at: " & $G_SWINTRUSTPATH )
		TOGGLELOG ( 1 )
		Return
	EndIf
	Local $SELECTEDAPPS = TRUSTSELECTIONGUI ( $FOUNDAPPS , "Trust" )
	If Not IsArray ( $SELECTEDAPPS ) Or UBound ( $SELECTEDAPPS ) = 0 Then
		MEMOWRITE ( "No applications selected to trust." )
		LOGWRITE ( 1 , "No applications selected to trust." )
		Return
	EndIf
	If Not ADDDEVOVERRIDE ( ) Then
		MEMOWRITE ( "WinTrust operation aborted due to registry error." )
		Return
	EndIf
	Local $DLLSOURCEPATH = @ScriptDir & "\wintrust.dll"
	If Not FileExists ( $DLLSOURCEPATH ) Or FileGetSize ( $DLLSOURCEPATH ) <> 382712 Then
		FileInstall ( "wintrust.dll" , $DLLSOURCEPATH , 1 )
		If Not FileExists ( $DLLSOURCEPATH ) Then
			MEMOWRITE ( "Error: Failed to extract wintrust.dll to " & $DLLSOURCEPATH )
			LOGWRITE ( 1 , "Error: Failed to extract wintrust.dll." )
			Return
		EndIf
	EndIf
	If FileGetSize ( $DLLSOURCEPATH ) <> 382712 Then
		MEMOWRITE ( "Error: wintrust.dll size mismatch (expected 382,712 bytes)." )
		LOGWRITE ( 1 , "Error: wintrust.dll size mismatch (expected 382,712 bytes)." )
		FileDelete ( $DLLSOURCEPATH )
		Return
	EndIf
	MEMOWRITE ( "Trusting " & UBound ( $SELECTEDAPPS ) & " application(s)..." )
	LOGWRITE ( 1 , "Trusting " & UBound ( $SELECTEDAPPS ) & " application(s):" )
	Local $SUCCESSCOUNT = 0
	For $APP In $SELECTEDAPPS
		$APP = StringStripWS ( $APP , 3 )
		If $APP = "" Or Not FileExists ( $APP ) Then
			MEMOWRITE ( "Skipping invalid or missing file: " & $APP )
			LOGWRITE ( 1 , "Skipping invalid or missing file: " & $APP )
			ContinueLoop
		EndIf
		If StringRegExp ( $APP , "(?i)\\AfterFX( \(Beta\))?\.exe$" ) Then
			Local $AAEVER = _GETAFTERFXVERSION ( $APP )
			If _ISAEBLOCKEDBYVERSION ( $AAEVER [ 0 ] , $AAEVER [ 1 ] ) Then
				MEMOWRITE ( "Skipping " & $APP & " - No WinTrust (After Effects v" & $AAEVER [ 0 ] & "." & $AAEVER [ 1 ] & "+ blocked from WinTrust)." )
				LOGWRITE ( 1 , "Skipping AE-blocked path: " & $APP & " (v" & $AAEVER [ 0 ] & "." & $AAEVER [ 1 ] & ")" )
				ContinueLoop
			EndIf
		EndIf
		Local $APPDIR = StringLeft ( $APP , StringInStr ( $APP , "\" , 0 , + 4294967295 ) + 4294967295 )
		Local $APPNAME = StringMid ( $APP , StringInStr ( $APP , "\" , 0 , + 4294967295 ) + 1 )
		Local $LOCALDIR = $APPDIR & "\" & $APPNAME & ".local"
		Local $DLLPATH = $LOCALDIR & "\wintrust.dll"
		LOGWRITE ( 1 , "- Processing: " & $APP )
		If Not DirCreate ( $LOCALDIR ) Then
			MEMOWRITE ( "Failed to create directory: " & $LOCALDIR )
			LOGWRITE ( 1 , "Failed to create directory: " & $LOCALDIR )
			ContinueLoop
		EndIf
		If FileExists ( $DLLPATH ) Then
			If FileGetSize ( $DLLPATH ) = 382712 Then
				MEMOWRITE ( "wintrust.dll already exists at: " & $DLLPATH & " - Skipping." )
				LOGWRITE ( 1 , "wintrust.dll already exists at: " & $DLLPATH & " - Skipping." )
				$SUCCESSCOUNT += 1
				Local $SAPPGRP = _GETAPPGROUPNAME ( $APP )
				If $SAPPGRP <> "" Then $G_MWINTRUSTQUEUE .Item ( $SAPPGRP ) = "1"
			Else
				FileDelete ( $DLLPATH )
				If FileCopy ( $DLLSOURCEPATH , $DLLPATH , 1 ) And FileGetSize ( $DLLPATH ) > 0 Then
					MEMOWRITE ( "Replaced wintrust.dll at: " & $DLLPATH )
					LOGWRITE ( 1 , "Replaced wintrust.dll at: " & $DLLPATH )
					$SUCCESSCOUNT += 1
					Local $SAPPGRP2 = _GETAPPGROUPNAME ( $APP )
					If $SAPPGRP2 <> "" Then $G_MWINTRUSTQUEUE .Item ( $SAPPGRP2 ) = "1"
				Else
					MEMOWRITE ( "Failed to replace wintrust.dll to: " & $DLLPATH )
					LOGWRITE ( 1 , "Failed to replace wintrust.dll to: " & $DLLPATH )
				EndIf
			EndIf
			ContinueLoop
		EndIf
		If FileCopy ( $DLLSOURCEPATH , $DLLPATH , 1 ) And FileGetSize ( $DLLPATH ) > 0 Then
			MEMOWRITE ( "Successfully trusted: " & $APPNAME )
			LOGWRITE ( 1 , "Successfully trusted: " & $APPNAME )
			$SUCCESSCOUNT += 1
			Local $SAPPGRP3 = _GETAPPGROUPNAME ( $APP )
			If $SAPPGRP3 <> "" Then $G_MWINTRUSTQUEUE .Item ( $SAPPGRP3 ) = "1"
		Else
			MEMOWRITE ( "Failed to trust: " & $APPNAME )
			LOGWRITE ( 1 , "Failed to trust: " & $APPNAME )
		EndIf
	Next
	If FileExists ( $DLLSOURCEPATH ) Then
		If FileDelete ( $DLLSOURCEPATH ) Then
			MEMOWRITE ( "Deleted wintrust.dll from " & $DLLSOURCEPATH & "." )
		Else
			MEMOWRITE ( "Warning: Failed to delete wintrust.dll from " & $DLLSOURCEPATH & "." )
		EndIf
	EndIf
	MEMOWRITE ( "Trust completed. Successfully processed " & $SUCCESSCOUNT & " of " & UBound ( $SELECTEDAPPS ) & " applications." )
	LOGWRITE ( 1 , "Trust completed. Successfully processed " & $SUCCESSCOUNT & " of " & UBound ( $SELECTEDAPPS ) & " applications." )
	_WRITEWINTRUSTIMMEDIATE ( )
	_SYNCWINTRUSTFROMDISK ( )
	_REFRESHGROUPHEADERSFROMWT ( )
	TOGGLELOG ( 1 )
EndFunc
Func UNTRUSTEXES ( )
	MEMOWRITE ( "Scanning for trusted applications..." )
	Local $FOUNDEXES = FINDTRUSTEXES ( )
	If UBound ( $FOUNDEXES ) = 0 Then
		MEMOWRITE ( "No trusted applications found to untrust." )
		LOGWRITE ( 1 , "No trusted applications found to untrust." )
		Return
	EndIf
	Local $SELECTEDAPPS = TRUSTSELECTIONGUI ( $FOUNDEXES , "Untrust" )
	If Not IsArray ( $SELECTEDAPPS ) Or UBound ( $SELECTEDAPPS ) = 0 Then
		MEMOWRITE ( "No applications selected to untrust." )
		LOGWRITE ( 1 , "No applications selected to untrust." )
		Return
	EndIf
	MEMOWRITE ( "Untrusting " & UBound ( $SELECTEDAPPS ) & " application(s)..." )
	LOGWRITE ( 1 , "Untrusting " & UBound ( $SELECTEDAPPS ) & " application(s):" )
	Local $SUCCESSCOUNT = 0
	For $APP In $SELECTEDAPPS
		$APP = StringStripWS ( $APP , 3 )
		If $APP = "" Or Not FileExists ( $APP ) Then
			MEMOWRITE ( "Skipping invalid or missing file: " & $APP )
			LOGWRITE ( 1 , "Skipping invalid or missing file: " & $APP )
			ContinueLoop
		EndIf
		Local $APPDIR = StringLeft ( $APP , StringInStr ( $APP , "\" , 0 , + 4294967295 ) + 4294967295 )
		Local $APPNAME = StringMid ( $APP , StringInStr ( $APP , "\" , 0 , + 4294967295 ) + 1 )
		Local $LOCALDIR = $APPDIR & "\" & $APPNAME & ".local"
		Local $DLLPATH = $LOCALDIR & "\wintrust.dll"
		LOGWRITE ( 1 , "- Processing: " & $APP )
		If Not FileExists ( $DLLPATH ) Then
			MEMOWRITE ( "No wintrust.dll found at: " & $DLLPATH & " - Skipping." )
			LOGWRITE ( 1 , "No wintrust.dll found at: " & $DLLPATH & " - Skipping." )
			ContinueLoop
		EndIf
		If DirRemove ( $LOCALDIR , 1 ) Then
			MEMOWRITE ( "Successfully untrusted: " & $APPNAME )
			LOGWRITE ( 1 , "Successfully untrusted: " & $APPNAME )
			$SUCCESSCOUNT += 1
			Local $SAPPGRPU = _GETAPPGROUPNAME ( $APP )
			If $SAPPGRPU <> "" Then $G_MWINTRUSTQUEUE .Item ( $SAPPGRPU ) = "0"
		Else
			MEMOWRITE ( "Failed to untrust: " & $APPNAME )
			LOGWRITE ( 1 , "Failed to untrust: " & $APPNAME )
		EndIf
	Next
	MEMOWRITE ( "Untrust completed. Successfully processed " & $SUCCESSCOUNT & " of " & UBound ( $SELECTEDAPPS ) & " application(s)." )
	LOGWRITE ( 1 , "Untrust completed. Successfully processed " & $SUCCESSCOUNT & " of " & UBound ( $SELECTEDAPPS ) & " application(s)." )
	_WRITEWINTRUSTIMMEDIATE ( )
	_SYNCWINTRUSTFROMDISK ( )
	_REFRESHGROUPHEADERSFROMWT ( )
	TOGGLELOG ( 1 )
EndFunc
Func TRUSTSELECTIONGUI ( $FOUNDFILES , $OPERATION )
	If Not FileExists ( $G_SWINTRUSTPATH ) Or Not StringInStr ( FileGetAttrib ( $G_SWINTRUSTPATH ) , "D" ) Then
		MEMOWRITE ( "Error: Invalid WinTrust Path: " & $G_SWINTRUSTPATH )
		LOGWRITE ( 1 , "Error: Invalid WinTrust Path: " & $G_SWINTRUSTPATH )
		Return ""
	EndIf
	If UBound ( $FOUNDFILES ) = 0 Then
		_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
		MEMOWRITE ( "No applications found to " & StringLower ( $OPERATION ) & " at: " & $G_SWINTRUSTPATH )
		LOGWRITE ( 1 , "No applications found to " & StringLower ( $OPERATION ) & " at: " & $G_SWINTRUSTPATH )
		TOGGLELOG ( 1 )
		Return ""
	EndIf
	Local $AMAINPOS = WinGetPos ( $MYHGUI )
	Local $IPOPUPX = $AMAINPOS [ 0 ] + ( $AMAINPOS [ 2 ] + 4294966796 ) / 2
	Local $IPOPUPY = $AMAINPOS [ 1 ] + ( $AMAINPOS [ 3 ] + 4294966896 ) / 2
	Local $HGUI = GUICreate ( $OPERATION , 500 , 400 , $IPOPUPX , $IPOPUPY )
	Local $HSELECTALL = GUICtrlCreateCheckbox ( "Select All" , 10 , 10 )
	Local $HTREEVIEW = GUICtrlCreateTreeView ( 10 , 40 , 480 , 300 , BitOR ( $TVS_CHECKBOXES , $TVS_HASBUTTONS , $TVS_HASLINES , $TVS_LINESATROOT ) )
	Local $HOKBUTTON = GUICtrlCreateButton ( "OK" , 200 , 350 , 100 , 30 )
	GUISetState ( @SW_SHOW )
	$G_MBLOCKEDPARENTS = ObjCreate ( "Scripting.Dictionary" )
	$G_MBLOCKEDAPPPATHS = ObjCreate ( "Scripting.Dictionary" )
	Local $DEFPATHCLEAN = StringStripWS ( $G_SWINTRUSTPATH , 3 )
	If StringRight ( $DEFPATHCLEAN , 1 ) = "\" Then
		$DEFPATHCLEAN = StringTrimRight ( $DEFPATHCLEAN , 1 )
	EndIf
	Local $DEFPATHPARTS = StringSplit ( $DEFPATHCLEAN , "\" , 1 )
	Local $DEFPATHDEPTH = $DEFPATHPARTS [ 0 ]
	Local $APPNODES = ObjCreate ( "Scripting.Dictionary" )
	For $FILE In $FOUNDFILES
		Local $FILECLEAN = StringRegExpReplace ( $FILE , "\\\\+" , "\\" )
		Local $APPDIR = StringLeft ( $FILECLEAN , StringInStr ( $FILECLEAN , "\" , 0 , + 4294967295 ) + 4294967295 )
		Local $APPNAMEONLY = StringMid ( $FILECLEAN , StringInStr ( $FILECLEAN , "\" , 0 , + 4294967295 ) + 1 )
		Local $DLLPATH = $APPDIR & "\" & $APPNAMEONLY & ".local\wintrust.dll"
		Local $ISCURRENTLYTRUSTED = FileExists ( $DLLPATH )
		If $OPERATION = "Trust" And $ISCURRENTLYTRUSTED Then ContinueLoop
		If $OPERATION = "Untrust" And Not $ISCURRENTLYTRUSTED Then ContinueLoop
		Local $FILEPARTS = StringSplit ( $FILECLEAN , "\" , 1 )
		Local $APPNAME = "Unknown"
		If $FILEPARTS [ 0 ] >= $DEFPATHDEPTH + 1 Then
			$APPNAME = $FILEPARTS [ $DEFPATHDEPTH + 1 ]
		Else
			LOGWRITE ( 1 , "Warning: Short path used in config, using Unknown for: " & $FILECLEAN )
		EndIf
		If Not $APPNODES .Exists ( $APPNAME ) Then
			Local $HAPPNODE = GUICtrlCreateTreeViewItem ( $APPNAME , $HTREEVIEW )
			$APPNODES ( $APPNAME ) = $HAPPNODE
			_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HAPPNODE , False )
		EndIf
		Local $HITEM = GUICtrlCreateTreeViewItem ( $FILECLEAN , $APPNODES ( $APPNAME ) )
		_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HITEM , False )
	Next
	Local $HSCANITEM = _GUICTRLTREEVIEW_GETFIRSTITEM ( $HTREEVIEW )
	While $HSCANITEM <> 0
		If _GUICTRLTREEVIEW_GETCHILDCOUNT ( $HTREEVIEW , $HSCANITEM ) > 0 Then
			Local $SPARENTTEXT = _GUICTRLTREEVIEW_GETTEXT ( $HTREEVIEW , $HSCANITEM )
			_EVALUATEAEBLOCK ( $HTREEVIEW , $HSCANITEM , $SPARENTTEXT )
		EndIf
		$HSCANITEM = _GUICTRLTREEVIEW_GETNEXT ( $HTREEVIEW , $HSCANITEM )
	WEnd
	Global $PREVSTATES = ObjCreate ( "Scripting.Dictionary" )
	Global $GHTREEVIEW = $HTREEVIEW
	Local $HITEM = _GUICTRLTREEVIEW_GETFIRSTITEM ( $HTREEVIEW )
	While $HITEM <> 0
		Local $ITEMTEXT = _GUICTRLTREEVIEW_GETTEXT ( $HTREEVIEW , $HITEM )
		If _GUICTRLTREEVIEW_GETCHILDCOUNT ( $HTREEVIEW , $HITEM ) > 0 Then
			$PREVSTATES ( $ITEMTEXT ) = False
		EndIf
		$HITEM = _GUICTRLTREEVIEW_GETNEXT ( $HTREEVIEW , $HITEM )
	WEnd
	AdlibRegister ( "CheckParentCheckboxes" , 100 )
	Local $BPAUSED = False
	While 1
		Local $NMSG = GUIGetMsg ( )
		Switch $NMSG
		Case $GUI_EVENT_CLOSE
			AdlibUnRegister ( "CheckParentCheckboxes" )
			GUIDelete ( $HGUI )
			MEMOWRITE ( StringLeft ( $OPERATION , 1 ) & StringLower ( StringMid ( $OPERATION , 2 ) ) & " cancelled." )
			LOGWRITE ( 1 , StringLeft ( $OPERATION , 1 ) & StringLower ( StringMid ( $OPERATION , 2 ) ) & " cancelled." )
			Return ""
		Case $HSELECTALL
			AdlibUnRegister ( "CheckParentCheckboxes" )
			Local $CHECKEDSTATE = ( GUICtrlRead ( $HSELECTALL ) = $GUI_CHECKED )
			Local $HITEM = _GUICTRLTREEVIEW_GETFIRSTITEM ( $HTREEVIEW )
			Local $SCURRENTPARENT = ""
			While $HITEM <> 0
				Local $ITEMTEXT = _GUICTRLTREEVIEW_GETTEXT ( $HTREEVIEW , $HITEM )
				Local $BISPARENT = ( _GUICTRLTREEVIEW_GETCHILDCOUNT ( $HTREEVIEW , $HITEM ) > 0 )
				If $BISPARENT Then $SCURRENTPARENT = $ITEMTEXT
				Local $BBLOCKED = False
				If IsObj ( $G_MBLOCKEDPARENTS ) Then
					If $BISPARENT And $G_MBLOCKEDPARENTS .Exists ( $ITEMTEXT ) Then $BBLOCKED = True
					If ( Not $BISPARENT ) And $G_MBLOCKEDPARENTS .Exists ( $SCURRENTPARENT ) Then $BBLOCKED = True
				EndIf
				If $BBLOCKED Then
					_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HITEM , False )
				Else
					_GUICTRLTREEVIEW_SETCHECKED ( $HTREEVIEW , $HITEM , $CHECKEDSTATE )
				EndIf
				If $BISPARENT Then
					If $BBLOCKED Then
						$PREVSTATES ( $ITEMTEXT ) = False
					Else
						$PREVSTATES ( $ITEMTEXT ) = $CHECKEDSTATE
					EndIf
				EndIf
				$HITEM = _GUICTRLTREEVIEW_GETNEXT ( $HTREEVIEW , $HITEM )
			WEnd
			AdlibRegister ( "CheckParentCheckboxes" , 100 )
		Case $HOKBUTTON
			AdlibUnRegister ( "CheckParentCheckboxes" )
			Local $SELECTEDFILES [ 0 ]
			Local $HITEM = _GUICTRLTREEVIEW_GETFIRSTITEM ( $HTREEVIEW )
			MEMOWRITE ( "Scanning for selected items..." )
			While $HITEM <> 0
				If _GUICTRLTREEVIEW_GETCHECKED ( $HTREEVIEW , $HITEM ) Then
					Local $ITEMTEXT = _GUICTRLTREEVIEW_GETTEXT ( $HTREEVIEW , $HITEM )
					If StringInStr ( $ITEMTEXT , ".exe" ) Then
						Local $BSKIP = False
						If IsObj ( $G_MBLOCKEDAPPPATHS ) And $G_MBLOCKEDAPPPATHS .Exists ( StringLower ( $ITEMTEXT ) ) Then
							$BSKIP = True
							LOGWRITE ( 1 , "WinTrust: skipping AE-blocked path: " & $ITEMTEXT )
						EndIf
						If Not $BSKIP Then _ARRAYADD ( $SELECTEDFILES , $ITEMTEXT )
					EndIf
				EndIf
				$HITEM = _GUICTRLTREEVIEW_GETNEXT ( $HTREEVIEW , $HITEM )
			WEnd
			_GUICTRLTAB_SETCURFOCUS ( $HTAB , $G_ILOGTABINDEX )
			GUIDelete ( $HGUI )
			If UBound ( $SELECTEDFILES ) = 0 Then
				MEMOWRITE ( "No files selected to " & StringLower ( $OPERATION ) & "." )
				LOGWRITE ( 1 , "No files selected to " & StringLower ( $OPERATION ) & "." )
			EndIf
			Return $SELECTEDFILES
		Case $GUI_EVENT_PRIMARYDOWN
			Local $ACURSOR = GUIGetCursorInfo ( $HGUI )
			If IsArray ( $ACURSOR ) And $ACURSOR [ 4 ] = $HTREEVIEW Then
				If Not $BPAUSED Then
					AdlibUnRegister ( "CheckParentCheckboxes" )
					$BPAUSED = True
				EndIf
			EndIf
	Case Else
			If $BPAUSED Then
				AdlibRegister ( "CheckParentCheckboxes" , 100 )
				$BPAUSED = False
			EndIf
		EndSwitch
	WEnd
EndFunc
Func MANAGEDEVOVERRIDE ( )
	Local $AMAINPOS = WinGetPos ( $MYHGUI )
	Local $IPOPUPX = $AMAINPOS [ 0 ] + ( $AMAINPOS [ 2 ] + 4294966916 ) / 2
	Local $IPOPUPY = $AMAINPOS [ 1 ] + ( $AMAINPOS [ 3 ] + 4294967096 ) / 2
	Local $HGUI = GUICreate ( "Manage WinTrust Override" , 380 , 200 , $IPOPUPX , $IPOPUPY )
	Local $IIFEO = RegRead ( $G_SWT_IFEO , "DevOverrideEnable" )
	Local $IIFEOERR = @error
	Local $ISXS = RegRead ( $G_SWT_SXS , "DevOverrideEnable" )
	Local $ISXSERR = @error
	Local $IWT64 = RegRead ( $G_SWT_WT64 , "EnableCertPaddingCheck" )
	Local $IWT64ERR = @error
	Local $IWT32 = RegRead ( $G_SWT_WT32 , "EnableCertPaddingCheck" )
	Local $IWT32ERR = @error
	Local $SIFEO , $SSXS , $SWT64 , $SWT32
	If $IIFEOERR = 0 And $IIFEO = 1 Then
		$SIFEO = "[ON]"
	Else
		$SIFEO = "[off]"
	EndIf
	If $ISXSERR = 0 And $ISXS = 1 Then
		$SSXS = "[ON]"
	Else
		$SSXS = "[off]"
	EndIf
	If $IWT64ERR = 0 And $IWT64 = 0 Then
		$SWT64 = "[ON]"
	Else
		$SWT64 = "[off]"
	EndIf
	If $IWT32ERR = 0 And $IWT32 = 0 Then
		$SWT32 = "[ON]"
	Else
		$SWT32 = "[off]"
	EndIf
	Local $SOVERALLSTATE
	If ( $IIFEOERR = 0 And $IIFEO = 1 ) And ( $ISXSERR = 0 And $ISXS = 1 ) And ( $IWT64ERR = 0 And $IWT64 = 0 ) And ( $IWT32ERR = 0 And $IWT32 = 0 ) Then
		$SOVERALLSTATE = "All four keys set - override fully active."
	ElseIf $IIFEOERR <> 0 And $ISXSERR <> 0 And $IWT64ERR <> 0 And $IWT32ERR <> 0 Then
		$SOVERALLSTATE = "No keys set - override is disabled."
	Else
		$SOVERALLSTATE = "Partial state - some keys set, others not."
	EndIf
	GUICtrlCreateLabel ( $SOVERALLSTATE , 10 , 10 , 360 , 20 , $SS_CENTER )
	GUICtrlSetFont ( + 4294967295 , 9 , 700 )
	GUICtrlCreateLabel ( $SIFEO & "  IFEO\DevOverrideEnable" , 20 , 38 , 340 , 16 )
	GUICtrlCreateLabel ( $SSXS & "  SideBySide\DevOverrideEnable" , 20 , 56 , 340 , 16 )
	GUICtrlCreateLabel ( $SWT64 & "  Wintrust\Config\EnableCertPaddingCheck (64-bit)" , 20 , 74 , 340 , 16 )
	GUICtrlCreateLabel ( $SWT32 & "  Wow6432Node\...\EnableCertPaddingCheck (32-bit)" , 20 , 92 , 340 , 16 )
	Local $HADDBUTTON = GUICtrlCreateButton ( "Enable All" , 30 , 125 , 100 , 30 )
	Local $HREMOVEBUTTON = GUICtrlCreateButton ( "Restore All" , 140 , 125 , 100 , 30 )
	Local $HCANCELBUTTON = GUICtrlCreateButton ( "Cancel" , 250 , 125 , 100 , 30 )
	GUISetState ( @SW_SHOW )
	While 1
		Switch GUIGetMsg ( )
		Case $GUI_EVENT_CLOSE , $HCANCELBUTTON
			MEMOWRITE ( "DevOverride registry management cancelled." )
			GUIDelete ( $HGUI )
			Return
		Case $HADDBUTTON
			GUIDelete ( $HGUI )
			ADDDEVOVERRIDE ( )
			Return
		Case $HREMOVEBUTTON
			GUIDelete ( $HGUI )
			REMOVEDEVOVERRIDE ( )
			Return
		EndSwitch
	WEnd
EndFunc
Func OPENWF ( )
	Local $SWFPATH = @SystemDir & "\wf.msc"
	Run ( "mmc.exe " & $SWFPATH )
	ConsoleWrite ( "Opening Windows Firewall..." )
EndFunc
