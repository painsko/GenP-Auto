// Shared with the installer to keep user settings across in-place updates.
// Included inside the [Code] section of GenP-Auto.iss.

procedure MergeIniSection(const SourceIni, TargetIni, Section: String);
var
  Lines: TArrayOfString;
  I, P: Integer;
  Line, Key, Value: String;
  InSection: Boolean;
begin
  if not LoadStringsFromFile(SourceIni, Lines) then
    Exit;
  InSection := False;
  for I := 0 to GetArrayLength(Lines) - 1 do
  begin
    Line := Trim(Lines[I]);
    if (Length(Line) > 0) and (Copy(Line, 1, 1) = '[') then
      InSection := SameText(Line, '[' + Section + ']')
    else if InSection and (Length(Line) > 0) and (Copy(Line, 1, 1) <> ';') then
    begin
      P := Pos('=', Line);
      if P > 1 then
      begin
        Key := Trim(Copy(Line, 1, P - 1));
        Value := Trim(Copy(Line, P + 1, Length(Line)));
        SetIniString(Section, Key, Value, TargetIni);
      end;
    end;
  end;
end;

procedure MergeUserSettings(const BackupIni, ConfigIni: String);
begin
  if FileExists(BackupIni) and FileExists(ConfigIni) then
  begin
    MergeIniSection(BackupIni, ConfigIni, 'Options');
    MergeIniSection(BackupIni, ConfigIni, 'Custom_Default');
    MergeIniSection(BackupIni, ConfigIni, 'Custom_WinTrust');
  end;
end;
