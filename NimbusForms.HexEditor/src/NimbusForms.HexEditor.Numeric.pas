unit NimbusForms.HexEditor.Numeric;

interface

uses System.SysUtils, System.Math, NimbusForms.HexEditor.DataSource, NimbusForms.HexEditor.Types;

type
  THexNumericType = (hntInt8, hntUInt8, hntInt16, hntUInt16, hntInt24, hntUInt24,
    hntInt32, hntUInt32, hntInt48, hntUInt48, hntInt64, hntUInt64, hntFloat32, hntFloat64);

  THexNumericValue = record
    SignedValue: Int64;
    UnsignedValue: UInt64;
    FloatValue: Double;
  end;

function HexNumericSize(const AType: THexNumericType): Integer;
function HexByteText(const AValue: Byte; const AFormat: THexDataFormat): string;
function HexNumericName(const AType: THexNumericType): string;
function HexNumericSigned(const AType: THexNumericType): Boolean;
function HexNumericFloat(const AType: THexNumericType): Boolean;
function HexDecodeNumber(const ABytes: TBytes; const AIndex: Integer; const AType: THexNumericType;
  const ABigEndian: Boolean; out AValue: THexNumericValue): Boolean;
function HexParseNumber(const AText: string; const AType: THexNumericType; out AValue: THexNumericValue): Boolean;
function HexCompareNumber(const ALeft, ARight: THexNumericValue; const AType: THexNumericType): Integer;
function HexNumberText(const AValue: THexNumericValue; const AType: THexNumericType): string;
function HexReadNumber(const ASource: IHexDataSource; const AOffset: Int64; const AType: THexNumericType;
  const ABigEndian: Boolean; out AValue: THexNumericValue): Boolean;

implementation

function HexByteText(const AValue: Byte; const AFormat: THexDataFormat): string;
var I: Integer;
begin
  case AFormat of
    hdfHexII:
      begin
        if AValue = 0 then Exit('  ');
        if AValue = 255 then Exit('##');
        if (AValue >= 32) and (AValue <= 126) then Exit('.' + Char(AValue));
      end;
    hdfBinary:
      begin
        SetLength(Result, 8);
        for I := 0 to 7 do Result[I + 1] := Char(Ord('0') + ((AValue shr (7 - I)) and 1));
        Exit;
      end;
    hdfDecimal: Exit(IntToStr(AValue));
  end;
  Result := IntToHex(AValue, 2);
end;

function HexNumericSize(const AType: THexNumericType): Integer;
const Sizes: array[THexNumericType] of Integer = (1, 1, 2, 2, 3, 3, 4, 4, 6, 6, 8, 8, 4, 8);
begin
  Result := Sizes[AType];
end;

function HexNumericName(const AType: THexNumericType): string;
const Names: array[THexNumericType] of string = ('Int8', 'UInt8', 'Int16', 'UInt16', 'Int24', 'UInt24',
  'Int32', 'UInt32', 'Int48', 'UInt48', 'Int64', 'UInt64', 'Float32', 'Float64');
begin
  Result := Names[AType];
end;

function HexNumericSigned(const AType: THexNumericType): Boolean;
begin
  Result := AType in [hntInt8, hntInt16, hntInt24, hntInt32, hntInt48, hntInt64];
end;

function HexNumericFloat(const AType: THexNumericType): Boolean;
begin
  Result := AType in [hntFloat32, hntFloat64];
end;

function HexDecodeNumber(const ABytes: TBytes; const AIndex: Integer; const AType: THexNumericType;
  const ABigEndian: Boolean; out AValue: THexNumericValue): Boolean;
var I, N, Bits: Integer; U: UInt64; S: Single;
begin
  AValue := Default(THexNumericValue);
  N := HexNumericSize(AType);
  Result := (AIndex >= 0) and (AIndex <= Length(ABytes)) and (N <= Length(ABytes) - AIndex);
  if not Result then Exit;
  U := 0;
  for I := 0 to N - 1 do
    if ABigEndian then U := (U shl 8) or ABytes[AIndex + I]
    else U := U or (UInt64(ABytes[AIndex + I]) shl (I * 8));
  AValue.UnsignedValue := U;
  if HexNumericFloat(AType) then
  begin
    if AType = hntFloat32 then
    begin
      if (U and $7F800000) = $7F800000 then
      begin
        if (U and $007FFFFF) <> 0 then AValue.FloatValue := NaN
        else if (U and $80000000) <> 0 then AValue.FloatValue := NegInfinity
        else AValue.FloatValue := Infinity;
      end
      else
      begin
        Move(U, S, 4);
        AValue.FloatValue := S;
      end;
    end
    else if (U and UInt64($7FF0000000000000)) = UInt64($7FF0000000000000) then
    begin
      if (U and UInt64($000FFFFFFFFFFFFF)) <> 0 then AValue.FloatValue := NaN
      else if (U and UInt64($8000000000000000)) <> 0 then AValue.FloatValue := NegInfinity
      else AValue.FloatValue := Infinity;
    end
    else Move(U, AValue.FloatValue, 8);
  end
  else
  begin
    Bits := N * 8;
    if HexNumericSigned(AType) and (Bits < 64) and ((U and (UInt64(1) shl (Bits - 1))) <> 0) then
      U := U or (High(UInt64) shl Bits);
    Move(U, AValue.SignedValue, 8);
  end;
end;

function HexParseNumber(const AText: string; const AType: THexNumericType; out AValue: THexNumericValue): Boolean;
var Bits: Integer; Limit: Int64; ULimit: UInt64;
begin
  AValue := Default(THexNumericValue);
  if HexNumericFloat(AType) then
    Exit(TryStrToFloat(AText, AValue.FloatValue, TFormatSettings.Invariant) and
      not IsNan(AValue.FloatValue) and not IsInfinite(AValue.FloatValue));
  Bits := HexNumericSize(AType) * 8;
  if HexNumericSigned(AType) then
  begin
    Result := TryStrToInt64(AText, AValue.SignedValue);
    if Result and (Bits < 64) then
    begin
      Limit := Int64(1) shl (Bits - 1);
      Result := (AValue.SignedValue >= -Limit) and (AValue.SignedValue < Limit);
    end;
  end
  else
  begin
    Result := TryStrToUInt64(AText, AValue.UnsignedValue) and not Trim(AText).StartsWith('-');
    if Result and (Bits < 64) then
    begin
      ULimit := UInt64(1) shl Bits;
      Result := AValue.UnsignedValue < ULimit;
    end;
  end;
end;

function HexCompareNumber(const ALeft, ARight: THexNumericValue; const AType: THexNumericType): Integer;
begin
  Result := 0;
  if HexNumericFloat(AType) then
  begin
    if ALeft.FloatValue < ARight.FloatValue then Result := -1
    else if ALeft.FloatValue > ARight.FloatValue then Result := 1;
  end
  else if HexNumericSigned(AType) then
  begin
    if ALeft.SignedValue < ARight.SignedValue then Result := -1
    else if ALeft.SignedValue > ARight.SignedValue then Result := 1;
  end
  else
  begin
    if ALeft.UnsignedValue < ARight.UnsignedValue then Result := -1
    else if ALeft.UnsignedValue > ARight.UnsignedValue then Result := 1;
  end;
end;

function HexNumberText(const AValue: THexNumericValue; const AType: THexNumericType): string;
var Precision: Integer;
begin
  if HexNumericFloat(AType) then
  begin
    if IsNan(AValue.FloatValue) then Exit('NaN');
    if IsInfinite(AValue.FloatValue) then
    begin
      if AValue.FloatValue < 0 then Exit('-Inf') else Exit('Inf');
    end;
    if AType = hntFloat32 then Precision := 9 else Precision := 17;
    Result := FloatToStrF(AValue.FloatValue, ffGeneral, Precision, 0, TFormatSettings.Invariant);
  end
  else if HexNumericSigned(AType) then Result := IntToStr(AValue.SignedValue)
  else Result := UIntToStr(AValue.UnsignedValue);
end;

function HexReadNumber(const ASource: IHexDataSource; const AOffset: Int64; const AType: THexNumericType;
  const ABigEndian: Boolean; out AValue: THexNumericValue): Boolean;
var Bytes, Chunk: TBytes; N, Done, ReadCount: Integer;
begin
  AValue := Default(THexNumericValue);
  N := HexNumericSize(AType);
  Result := False;
  if (ASource = nil) or (AOffset < 0) then Exit;
  if (AOffset > ASource.Length) or (N > ASource.Length - AOffset) then Exit;
  SetLength(Bytes, N);
  Done := 0;
  while Done < N do
  begin
    SetLength(Chunk, N - Done);
    ReadCount := ASource.Read(AOffset + Done, Chunk, N - Done);
    if (ReadCount <= 0) or (ReadCount > N - Done) or (Length(Chunk) < ReadCount) then Exit;
    Move(Chunk[0], Bytes[Done], ReadCount);
    Inc(Done, ReadCount);
  end;
  Result := HexDecodeNumber(Bytes, 0, AType, ABigEndian, AValue);
end;

end.
