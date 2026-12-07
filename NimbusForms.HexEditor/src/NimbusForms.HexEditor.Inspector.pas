unit NimbusForms.HexEditor.Inspector;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Generics.Collections,
  NimbusForms.HexEditor.Numeric,
  NimbusForms.HexEditor.DataSource;

type
  TInspectorRow = record
    Name: string;
    Value: string;
  end;

  THexInspectorFormatter = reference to function(const ABytes: TBytes; const ABigEndian: Boolean): string;

  THexInspectorType = class
  private
    FName: string;
    FByteCount: Integer;
    FFormatter: THexInspectorFormatter;
  public
    property Name: string read FName;
    property ByteCount: Integer read FByteCount;
    property Formatter: THexInspectorFormatter read FFormatter;
  end;

  THexInspectorOptions = class
  private
    FExtendedIntegers: Boolean;
    FTypes: TObjectList<THexInspectorType>;
    FOnChange: TNotifyEvent;
    procedure SetExtendedIntegers(const AValue: Boolean);
    procedure Changed;
  public
    constructor Create;
    destructor Destroy; override;
    procedure RegisterType(const AName: string; const AByteCount: Integer; const AFormatter: THexInspectorFormatter);
    procedure RegisterNumber(const AName: string; const AType: THexNumericType);
    function RemoveType(const AName: string): Boolean;
    function HasType(const AName: string): Boolean;
    procedure ClearTypes;
    property ExtendedIntegers: Boolean read FExtendedIntegers write SetExtendedIntegers;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  THexDataInspector = class
  public
    class function Inspect(const ADataSource: IHexDataSource; const AOffset: Int64;
      const ABigEndian: Boolean; const AOptions: THexInspectorOptions = nil): TArray<TInspectorRow>; static;
  end;

implementation

uses System.Math;

constructor THexInspectorOptions.Create;
begin
  inherited;
  FTypes := TObjectList<THexInspectorType>.Create(True);
end;

destructor THexInspectorOptions.Destroy;
begin
  FTypes.Free;
  inherited;
end;

procedure THexInspectorOptions.Changed;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure THexInspectorOptions.SetExtendedIntegers(const AValue: Boolean);
begin
  if FExtendedIntegers = AValue then Exit;
  FExtendedIntegers := AValue;
  Changed;
end;

procedure THexInspectorOptions.RegisterType(const AName: string; const AByteCount: Integer; const AFormatter: THexInspectorFormatter);
var Item: THexInspectorType;
begin
  if Trim(AName) = '' then raise EArgumentException.Create('An inspector type name is required');
  if (AByteCount < 1) or (AByteCount > 65536) then raise EArgumentOutOfRangeException.Create('ByteCount');
  if not Assigned(AFormatter) then raise EArgumentNilException.Create('AFormatter');
  for Item in FTypes do
    if SameText(Item.Name, AName) then raise EArgumentException.Create('Inspector type already registered');
  Item := THexInspectorType.Create;
  Item.FName := AName;
  Item.FByteCount := AByteCount;
  Item.FFormatter := AFormatter;
  FTypes.Add(Item);
  Changed;
end;

procedure THexInspectorOptions.RegisterNumber(const AName: string; const AType: THexNumericType);
begin
  RegisterType(AName, HexNumericSize(AType),
    function(const ABytes: TBytes; const ABigEndian: Boolean): string
    var Value: THexNumericValue;
    begin
      if HexDecodeNumber(ABytes, 0, AType, ABigEndian, Value) then Result := HexNumberText(Value, AType)
      else Result := '-';
    end);
end;

function THexInspectorOptions.RemoveType(const AName: string): Boolean;
var I: Integer;
begin
  for I := 0 to FTypes.Count - 1 do
    if SameText(FTypes[I].Name, AName) then
    begin
      FTypes.Delete(I);
      Changed;
      Exit(True);
    end;
  Result := False;
end;

procedure THexInspectorOptions.ClearTypes;
begin
  FTypes.Clear;
  Changed;
end;

function THexInspectorOptions.HasType(const AName: string): Boolean;
var Item: THexInspectorType;
begin
  for Item in FTypes do
    if SameText(Item.Name, AName) then Exit(True);
  Result := False;
end;

const
  CInspectorStrings: array[0..11] of string = (
    'Int8', 'UInt8', 'Int16', 'UInt16', 'Int32', 'UInt32',
    'Int64', 'UInt64', 'Float32', 'Float64', 'Char', 'Binary');

function ReadBytes(const ADataSource: IHexDataSource; const AOffset: Int64;
  const ACount: Integer; const ABigEndian: Boolean; out ABytes: TBytes): Boolean;
var
  I, Done, Got: Integer;
  Chunk: TBytes;
  LTemp: Byte;
begin
  SetLength(ABytes, ACount);
  if (ADataSource = nil) or (AOffset < 0) then
    Exit(False);
  if (AOffset > ADataSource.Length) or (ACount > ADataSource.Length - AOffset) then Exit(False);
  Done := 0;
  while Done < ACount do
  begin
    SetLength(Chunk, ACount - Done);
    Got := ADataSource.Read(AOffset + Done, Chunk, ACount - Done);
    if (Got <= 0) or (Got > ACount - Done) or (Length(Chunk) < Got) then Exit(False);
    Move(Chunk[0], ABytes[Done], Got);
    Inc(Done, Got);
  end;
  if ABigEndian then
    for I := 0 to (ACount div 2) - 1 do
    begin
      LTemp := ABytes[I];
      ABytes[I] := ABytes[ACount - 1 - I];
      ABytes[ACount - 1 - I] := LTemp;
    end;
  Result := True;
end;

function BinaryString(const AValue: Byte): string;
var
  I: Integer;
begin
  Result := '';
  for I := 7 downto 0 do
    if (AValue shr I) and 1 = 1 then
      Result := Result + '1'
    else
      Result := Result + '0';
end;

class function THexDataInspector.Inspect(const ADataSource: IHexDataSource;
  const AOffset: Int64; const ABigEndian: Boolean; const AOptions: THexInspectorOptions): TArray<TInspectorRow>;
var
  LRows: TList<TInspectorRow>;
  LBytes: TBytes;

  procedure AddRow(const AName, AValue: string);
  var
    LRow: TInspectorRow;
  begin
    LRow.Name := AName;
    LRow.Value := AValue;
    LRows.Add(LRow);
  end;

var
  LI8: Int8;
  LU8: UInt8;
  LI16: Int16;
  LU16: UInt16;
  LI32: Int32;
  LU32: UInt32;
  LI64: Int64;
  LU64: UInt64;
  LType: THexNumericType;
  LValue: THexNumericValue;
  LCustom: THexInspectorType;
begin
  LRows := TList<TInspectorRow>.Create;
  try
    if ReadBytes(ADataSource, AOffset, 1, ABigEndian, LBytes) then
    begin
      LI8 := Int8(LBytes[0]);
      LU8 := LBytes[0];
      AddRow(CInspectorStrings[0], IntToStr(LI8));
      AddRow(CInspectorStrings[1], IntToStr(LU8));
      if (LBytes[0] >= 32) and (LBytes[0] <= 126) then
        AddRow(CInspectorStrings[10], Char(LBytes[0]))
      else
        AddRow(CInspectorStrings[10], '.');
      AddRow(CInspectorStrings[11], BinaryString(LBytes[0]));
    end
    else
    begin
      AddRow(CInspectorStrings[0], '-');
      AddRow(CInspectorStrings[1], '-');
      AddRow(CInspectorStrings[10], '-');
      AddRow(CInspectorStrings[11], '-');
    end;

    if ReadBytes(ADataSource, AOffset, 2, ABigEndian, LBytes) then
    begin
      Move(LBytes[0], LI16, 2);
      Move(LBytes[0], LU16, 2);
      AddRow(CInspectorStrings[2], IntToStr(LI16));
      AddRow(CInspectorStrings[3], IntToStr(LU16));
    end
    else
    begin
      AddRow(CInspectorStrings[2], '-');
      AddRow(CInspectorStrings[3], '-');
    end;

    if ReadBytes(ADataSource, AOffset, 4, ABigEndian, LBytes) then
    begin
      Move(LBytes[0], LI32, 4);
      Move(LBytes[0], LU32, 4);
      AddRow(CInspectorStrings[4], IntToStr(LI32));
      AddRow(CInspectorStrings[5], UIntToStr(LU32));
      HexDecodeNumber(LBytes, 0, hntFloat32, False, LValue);
      if IsNan(LValue.FloatValue) or IsInfinite(LValue.FloatValue) then
        AddRow(CInspectorStrings[8], HexNumberText(LValue, hntFloat32))
      else AddRow(CInspectorStrings[8], FloatToStrF(LValue.FloatValue, ffGeneral, 7, 0));
    end
    else
    begin
      AddRow(CInspectorStrings[4], '-');
      AddRow(CInspectorStrings[5], '-');
      AddRow(CInspectorStrings[8], '-');
    end;

    if ReadBytes(ADataSource, AOffset, 8, ABigEndian, LBytes) then
    begin
      Move(LBytes[0], LI64, 8);
      Move(LBytes[0], LU64, 8);
      AddRow(CInspectorStrings[6], IntToStr(LI64));
      AddRow(CInspectorStrings[7], UIntToStr(LU64));
      HexDecodeNumber(LBytes, 0, hntFloat64, False, LValue);
      if IsNan(LValue.FloatValue) or IsInfinite(LValue.FloatValue) then
        AddRow(CInspectorStrings[9], HexNumberText(LValue, hntFloat64))
      else AddRow(CInspectorStrings[9], FloatToStrF(LValue.FloatValue, ffGeneral, 15, 0));
    end
    else
    begin
      AddRow(CInspectorStrings[6], '-');
      AddRow(CInspectorStrings[7], '-');
      AddRow(CInspectorStrings[9], '-');
    end;

    if AOptions <> nil then
    begin
      if AOptions.ExtendedIntegers then
        for LType in [hntInt24, hntUInt24, hntInt48, hntUInt48] do
          if HexReadNumber(ADataSource, AOffset, LType, ABigEndian, LValue) then
            AddRow(HexNumericName(LType), HexNumberText(LValue, LType))
          else AddRow(HexNumericName(LType), '-');
      for LCustom in AOptions.FTypes do
        if ReadBytes(ADataSource, AOffset, LCustom.ByteCount, False, LBytes) then
          AddRow(LCustom.Name, LCustom.Formatter(LBytes, ABigEndian))
        else AddRow(LCustom.Name, '-');
    end;
    Result := LRows.ToArray;
  finally
    LRows.Free;
  end;
end;

end.
