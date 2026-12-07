unit NimbusForms.HexEditor.TextColumn;

{$IFDEF FPC}{$MODE DELPHIUNICODE}{$ENDIF}

// What the text column of the hex editor shows for a byte. ASCII (the default) shows the character of the byte; a code page (Windows-1252, DOS 437, KOI8-R ...) shows the
// character of that table for the bytes from 128 on; UTF-8 shows a character that is made of several bytes in the cell of its first byte (the other bytes of it show a
// dot in the middle); UTF-16 does the same for the pair of bytes (a pair starts at an even offset). The unit has no window code, so it can be tested without a window.

interface

uses
  Classes, SysUtils;

type
  THexTextColumnMode = (tcmAscii, tcmTable, tcmUtf8, tcmUtf16LE, tcmUtf16BE, tcmCustom);

  THexTextColumn = record
    Mode: THexTextColumnMode;
    Name: string;
    // for tcmTable: the text of every byte value (one character; empty for the values below 128, they keep their usual text)
    Table: TArray<string>;
  end;

// The names that HexTextColumnFor knows: ASCII, UTF-8, UTF-16LE, UTF-16BE, ISO-8859-1, ISO-8859-2, CP437, CP850, CP866, CP1250, CP1251, CP1252, CP1253, CP1254, KOI8-R
function HexTextColumnNames: TArray<string>;

// A line of words for a menu ("Windows-1251 (Cyrillic)")
function HexTextColumnTitle(const AName: string): string;

// The column for a name (not case sensitive); an unknown name gives ASCII
function HexTextColumnFor(const AName: string): THexTextColumn;
function HexCustomTextColumn(const AName: string; const ATable: TArray<string>): THexTextColumn;
function HexTextTableFromText(const AName, AText: string): THexTextColumn;
function HexCustomTextByte(const AColumn: THexTextColumn; const AText: string; out AByte: Byte): Boolean;
function HexTableDecode(const AColumn: THexTextColumn; const ABytes: TBytes): string;
function HexTableEncode(const AColumn: THexTextColumn; const AText: string): TBytes;

// The text of the cell of the byte at AIndex of a row of ACount bytes (AOffset is the offset of that byte in the data). True if the cell shows another text than the usual
// one, which is then in AText.
function HexTextColumnCell(const AColumn: THexTextColumn; const ARow: TBytes; const AIndex, ACount: Integer; const AOffset: Int64; out AText: string): Boolean;

implementation

function HexTableDecode(const AColumn: THexTextColumn; const ABytes: TBytes): string;
var Builder: TStringBuilder; Value: Byte;
begin
  if (AColumn.Mode <> tcmCustom) or (Length(AColumn.Table) <> 256) then
    raise EArgumentException.Create('A custom character table is required');
  Builder := TStringBuilder.Create;
  try
    for Value in ABytes do
      if AColumn.Table[Value] = '' then Builder.Append('.') else Builder.Append(AColumn.Table[Value]);
    Result := Builder.ToString;
  finally Builder.Free; end;
end;

function HexTableEncode(const AColumn: THexTextColumn; const AText: string): TBytes;
var Position, Count, I, Best, BestLength, N: Integer; Duplicate: Boolean;
begin
  if (AColumn.Mode <> tcmCustom) or (Length(AColumn.Table) <> 256) then
    raise EArgumentException.Create('A custom character table is required');
  SetLength(Result, Length(AText));
  Position := 1;
  Count := 0;
  while Position <= Length(AText) do
  begin
    Best := -1; BestLength := 0; Duplicate := False;
    for I := 0 to 255 do
    begin
      N := Length(AColumn.Table[I]);
      if (N > 0) and (N >= BestLength) and (Copy(AText, Position, N) = AColumn.Table[I]) then
      begin
        if N = BestLength then Duplicate := True
        else begin Best := I; BestLength := N; Duplicate := False; end;
      end;
    end;
    if (Best < 0) or Duplicate then raise EConvertError.CreateFmt('No unique table mapping at text position %d', [Position]);
    Result[Count] := Byte(Best);
    Inc(Count);
    Inc(Position, BestLength);
  end;
  SetLength(Result, Count);
end;

function HexTextTableFromText(const AName, AText: string): THexTextColumn;
var Lines: TStringList; Table: TArray<string>; Seen: array[0..255] of Boolean;
  Line, LStart: string; Value, I, N: Integer;
begin
  SetLength(Table, 256);
  FillChar(Seen, SizeOf(Seen), 0);
  // a string list splits the lines the same way in Delphi and Free Pascal (the unit is also checked without a window)
  Lines := TStringList.Create;
  try
  Lines.Text := AText;
  for N := 0 to Lines.Count - 1 do
  begin
    Line := Lines[N];
    LStart := Copy(Trim(Line), 1, 1);
    if (LStart = '') or (LStart = '#') or (LStart = ';') then Continue;
    if (Length(Line) < 3) or (Line[3] <> '=') then raise EConvertError.Create('Expected a two-digit byte followed by = and text');
    for I := 1 to 2 do
      if not CharInSet(Line[I], ['0'..'9', 'a'..'f', 'A'..'F']) then raise EConvertError.Create('Invalid table byte');
    Value := StrToInt('$' + Copy(Line, 1, 2));
    if Seen[Value] then raise EConvertError.Create('Duplicate table byte');
    Seen[Value] := True;
    Table[Value] := Copy(Line, 4, MaxInt);
  end;
  finally
    Lines.Free;
  end;
  Result := HexCustomTextColumn(AName, Table);
end;

function HexCustomTextColumn(const AName: string; const ATable: TArray<string>): THexTextColumn;
var S: string; I: Integer;
begin
  if Trim(AName) = '' then raise EArgumentException.Create('A table name is required');
  if Length(ATable) <> 256 then raise EArgumentException.Create('A character table requires exactly 256 entries');
  for S in ATable do
  begin
    if Length(S) > 16 then raise EArgumentException.Create('A table entry must not exceed 16 UTF-16 code units');
    for I := 1 to Length(S) do
      if (Ord(S[I]) < 32) or ((Ord(S[I]) >= 127) and (Ord(S[I]) <= 159)) then
        raise EArgumentException.Create('A table entry must contain printable text');
  end;
  Result.Mode := tcmCustom;
  Result.Name := AName;
  Result.Table := Copy(ATable);
end;

function HexCustomTextByte(const AColumn: THexTextColumn; const AText: string; out AByte: Byte): Boolean;
var I: Integer;
begin
  AByte := 0;
  Result := False;
  if (AColumn.Mode <> tcmCustom) or (AText = '') then Exit;
  for I := 0 to High(AColumn.Table) do
    if AColumn.Table[I] = AText then
    begin
      if Result then Exit(False);
      AByte := Byte(I);
      Result := True;
    end;
end;

const
  Dot = '.';
  Middle = #$00B7;

type
  TPage = record
    Name: string;
    CodePage: Integer;
    Title: string;
  end;

const
  Pages: array[0..10] of TPage = (
    (Name: 'ISO-8859-1'; CodePage: 28591; Title: 'ISO-8859-1 (Latin 1)'),
    (Name: 'ISO-8859-2'; CodePage: 28592; Title: 'ISO-8859-2 (Latin 2)'),
    (Name: 'CP437'; CodePage: 437; Title: 'DOS 437 (US)'),
    (Name: 'CP850'; CodePage: 850; Title: 'DOS 850 (Western)'),
    (Name: 'CP866'; CodePage: 866; Title: 'DOS 866 (Cyrillic)'),
    (Name: 'CP1250'; CodePage: 1250; Title: 'Windows-1250 (Central European)'),
    (Name: 'CP1251'; CodePage: 1251; Title: 'Windows-1251 (Cyrillic)'),
    (Name: 'CP1252'; CodePage: 1252; Title: 'Windows-1252 (Western)'),
    (Name: 'CP1253'; CodePage: 1253; Title: 'Windows-1253 (Greek)'),
    (Name: 'CP1254'; CodePage: 1254; Title: 'Windows-1254 (Turkish)'),
    (Name: 'KOI8-R'; CodePage: 20866; Title: 'KOI8-R (Cyrillic)'));

function HexTextColumnNames: TArray<string>;
var
  I: Integer;
begin
  SetLength(Result, 4 + Length(Pages));
  Result[0] := 'ASCII';
  Result[1] := 'UTF-8';
  Result[2] := 'UTF-16LE';
  Result[3] := 'UTF-16BE';
  for I := 0 to High(Pages) do
    Result[4 + I] := Pages[I].Name;
end;

function HexTextColumnTitle(const AName: string): string;
var
  I: Integer;
begin
  if SameText(AName, 'ASCII') then
    Exit('ASCII (7 bit)');
  if SameText(AName, 'UTF-8') then
    Exit('UTF-8');
  if SameText(AName, 'UTF-16LE') then
    Exit('UTF-16 little endian');
  if SameText(AName, 'UTF-16BE') then
    Exit('UTF-16 big endian');
  for I := 0 to High(Pages) do
    if SameText(AName, Pages[I].Name) then
      Exit(Pages[I].Title);
  Result := AName;
end;

// is this character one that is shown (not a control character, not a replacement character, not a surrogate or a character of the private use area: Windows maps the bytes that
// a code page does not use to such characters)
function Shown(const ACode: Cardinal): Boolean;
begin
  Result := (ACode >= 32) and ((ACode < 127) or (ACode > 159)) and (ACode <> $FFFD) and (ACode <> $FFFE) and (ACode <> $FFFF) and ((ACode < $D800) or (ACode > $F8FF));
end;

// is this text one character that is shown (a character from outside of the first plane is two code units: a pair of surrogates)
function TextShown(const AText: string): Boolean;
begin
  if Length(AText) = 2 then
    Result := (Ord(AText[1]) >= $D800) and (Ord(AText[1]) <= $DBFF) and (Ord(AText[2]) >= $DC00) and (Ord(AText[2]) <= $DFFF)
  else
    Result := (Length(AText) = 1) and Shown(Ord(AText[1]));
end;

function BuildTable(const ACodePage: Integer; out ATable: TArray<string>): Boolean;
var
  LEncoding: TEncoding;
  LBytes: TBytes;
  LText: string;
  I: Integer;
begin
  Result := False;
  SetLength(ATable, 256);
  try
    LEncoding := TEncoding.GetEncoding(ACodePage);
  except
    Exit;
  end;
  try
    SetLength(LBytes, 1);
    for I := 128 to 255 do
    begin
      LBytes[0] := Byte(I);
      LText := LEncoding.GetString(LBytes);
      if (Length(LText) = 1) and Shown(Ord(LText[1])) then
        ATable[I] := LText
      else
        ATable[I] := Dot;
    end;
    Result := True;
  finally
    LEncoding.Free;
  end;
end;

function HexTextColumnFor(const AName: string): THexTextColumn;
var
  I: Integer;
begin
  Result.Mode := tcmAscii;
  Result.Name := 'ASCII';
  Result.Table := nil;
  if SameText(AName, 'UTF-8') then
  begin
    Result.Mode := tcmUtf8;
    Result.Name := 'UTF-8';
  end
  else if SameText(AName, 'UTF-16LE') then
  begin
    Result.Mode := tcmUtf16LE;
    Result.Name := 'UTF-16LE';
  end
  else if SameText(AName, 'UTF-16BE') then
  begin
    Result.Mode := tcmUtf16BE;
    Result.Name := 'UTF-16BE';
  end
  else
    for I := 0 to High(Pages) do
      if SameText(AName, Pages[I].Name) then
      begin
        if BuildTable(Pages[I].CodePage, Result.Table) then
        begin
          Result.Mode := tcmTable;
          Result.Name := Pages[I].Name;
        end
        else
          Result.Table := nil;
        Break;
      end;
end;

// the length of the UTF-8 sequence that a lead byte starts (0: this is not a lead byte)
function Utf8Length(const AByte: Byte): Integer;
begin
  if (AByte >= $C2) and (AByte <= $DF) then
    Result := 2
  else if (AByte >= $E0) and (AByte <= $EF) then
    Result := 3
  else if (AByte >= $F0) and (AByte <= $F4) then
    Result := 4
  else
    Result := 0;
end;

function Utf8Cell(const ARow: TBytes; const AIndex, ACount: Integer; out AText: string): Boolean;
var
  LByte: Byte;
  LLength, J, K: Integer;
  LBytes: TBytes;
  LText: string;
  LValid: Boolean;
begin
  Result := False;
  LByte := ARow[AIndex];
  if LByte < $80 then
    Exit;
  Result := True;
  AText := Dot;
  if LByte < $C0 then
  begin
    // a byte inside of a character: a dot in the middle when a lead byte in front of it (in this row) holds it
    for J := 1 to 3 do
      if AIndex - J >= 0 then
      begin
        LLength := Utf8Length(ARow[AIndex - J]);
        if LLength > J then
        begin
          LValid := True;
          for K := 1 to J do
            if (ARow[AIndex - J + K] and $C0) <> $80 then
              LValid := False;
          if LValid and (AIndex - J + LLength <= ACount) then
          begin
            // the whole sequence must be valid for the dot
            SetLength(LBytes, LLength);
            Move(ARow[AIndex - J], LBytes[0], LLength);
            LText := TEncoding.UTF8.GetString(LBytes);
            if TextShown(LText) then
              AText := Middle;
          end;
          Break;
        end;
      end;
    Exit;
  end;
  LLength := Utf8Length(LByte);
  if (LLength = 0) or (AIndex + LLength > ACount) then
    Exit;
  for K := 1 to LLength - 1 do
    if (ARow[AIndex + K] and $C0) <> $80 then
      Exit;
  SetLength(LBytes, LLength);
  Move(ARow[AIndex], LBytes[0], LLength);
  LText := TEncoding.UTF8.GetString(LBytes);
  if TextShown(LText) then
    AText := LText;
end;

function Utf16Cell(const ARow: TBytes; const AIndex, ACount: Integer; const AOffset: Int64; const ABigEndian: Boolean; out AText: string): Boolean;
var
  LCode: Cardinal;
begin
  Result := True;
  if (AOffset and 1) <> 0 then
  begin
    // the second byte of a pair
    AText := Middle;
    Exit;
  end;
  AText := Dot;
  if AIndex + 1 >= ACount then
    Exit;
  if ABigEndian then
    LCode := (Cardinal(ARow[AIndex]) shl 8) or ARow[AIndex + 1]
  else
    LCode := (Cardinal(ARow[AIndex + 1]) shl 8) or ARow[AIndex];
  if Shown(LCode) then
    AText := Char(LCode);
end;

function HexTextColumnCell(const AColumn: THexTextColumn; const ARow: TBytes; const AIndex, ACount: Integer; const AOffset: Int64; out AText: string): Boolean;
begin
  AText := '';
  Result := False;
  if (AIndex < 0) or (AIndex >= ACount) or (AIndex >= Length(ARow)) then
    Exit;
  case AColumn.Mode of
    tcmCustom:
      if Length(AColumn.Table) = 256 then
      begin
        AText := AColumn.Table[ARow[AIndex]];
        if AText = '' then AText := Dot;
        Result := True;
      end;
    tcmTable:
      if (ARow[AIndex] >= 128) and (Length(AColumn.Table) = 256) then
      begin
        AText := AColumn.Table[ARow[AIndex]];
        Result := AText <> '';
      end;
    tcmUtf8:
      Result := Utf8Cell(ARow, AIndex, ACount, AText);
    tcmUtf16LE:
      Result := Utf16Cell(ARow, AIndex, ACount, AOffset, False, AText);
    tcmUtf16BE:
      Result := Utf16Cell(ARow, AIndex, ACount, AOffset, True, AText);
  end;
end;

end.
