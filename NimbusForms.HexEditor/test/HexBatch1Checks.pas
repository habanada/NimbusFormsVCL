unit HexBatch1Checks;

interface

procedure RunHexBatch1Checks;

implementation

uses System.SysUtils, System.Classes, System.Types, System.Math, System.Generics.Collections,
  Vcl.Graphics, Vcl.Controls, NimbusForms.Theming.Types,
  NimbusForms.HexEditor.Types, NimbusForms.HexEditor.Numeric, NimbusForms.HexEditor.Options,
  NimbusForms.HexEditor.TextColumn, NimbusForms.HexEditor.DataSource, NimbusForms.HexEditor.Control,
  NimbusForms.HexEditor.Inspector, NimbusForms.HexEditor.Search, NimbusForms.HexEditor.SearchProviders,
  NimbusForms.HexEditor.Theme, NimbusForms.HexEditor.RenderSurface, NimbusForms.HexEditor.RenderContext,
  NimbusForms.HexEditor.Renderers;

type
  TEditorProbe = class(TThemedHexEditor)
  public
    procedure TypeChar(const AChar: Char);
  end;

  TSurfaceProbe = class(TInterfacedObject, IHexRenderSurface)
  public
    Texts: TStringList;
    Colors: TList<TThemeColor>;
    constructor Create;
    destructor Destroy; override;
    procedure BeginRender(const ACanvas: TCanvas);
    procedure EndRender;
    procedure SetFont(const AFont: TFont);
    function MeasureText(const AText: string): TSize;
    procedure FillRectangle(const AColor: TThemeColor; const ARect: TRect);
    procedure DrawRectangle(const AColor: TThemeColor; const ARect: TRect);
    procedure DrawLine(const AColor: TThemeColor; const AX1, AY1, AX2, AY2: Integer);
    procedure DrawText(const AText: string; const ARect: TRect; const AColor: TThemeColor; const AFlags: THexTextFlags);
    procedure FillTriangle(const AColor: TThemeColor; const AP1, AP2, AP3: TPoint);
    procedure FillRoundedRectangle(const AColor: TThemeColor; const ARect: TRect; const ARadius: Integer);
    procedure PushClip(const ARect: TRect);
    procedure PopClip;
  end;

procedure Check(const Value: Boolean; const Text: string);
begin
  if not Value then raise Exception.Create('Batch 1: ' + Text);
end;

procedure TEditorProbe.TypeChar(const AChar: Char);
var Key: Char;
begin
  Key := AChar;
  KeyPress(Key);
end;

constructor TSurfaceProbe.Create;
begin
  inherited;
  Texts := TStringList.Create;
  Colors := TList<TThemeColor>.Create;
end;

destructor TSurfaceProbe.Destroy;
begin
  Colors.Free;
  Texts.Free;
  inherited;
end;

procedure TSurfaceProbe.BeginRender(const ACanvas: TCanvas);
begin
end;

procedure TSurfaceProbe.EndRender;
begin
end;

procedure TSurfaceProbe.SetFont(const AFont: TFont);
begin
end;

function TSurfaceProbe.MeasureText(const AText: string): TSize;
begin
  Result := TSize.Create(Length(AText) * 8, 14);
end;

procedure TSurfaceProbe.FillRectangle(const AColor: TThemeColor; const ARect: TRect);
begin
  Colors.Add(AColor);
end;

procedure TSurfaceProbe.DrawRectangle(const AColor: TThemeColor; const ARect: TRect);
begin
end;

procedure TSurfaceProbe.DrawLine(const AColor: TThemeColor; const AX1, AY1, AX2, AY2: Integer);
begin
end;

procedure TSurfaceProbe.DrawText(const AText: string; const ARect: TRect; const AColor: TThemeColor; const AFlags: THexTextFlags);
begin
  Texts.Add(AText);
end;

procedure TSurfaceProbe.FillTriangle(const AColor: TThemeColor; const AP1, AP2, AP3: TPoint);
begin
end;

procedure TSurfaceProbe.FillRoundedRectangle(const AColor: TThemeColor; const ARect: TRect; const ARadius: Integer);
begin
end;

procedure TSurfaceProbe.PushClip(const ARect: TRect);
begin
end;

procedure TSurfaceProbe.PopClip;
begin
end;

procedure NumericChecks;
var Value: THexNumericValue;
begin
  Check(HexDecodeNumber(TBytes.Create($00, $00, $80), 0, hntInt24, False, Value) and
    (Value.SignedValue = -8388608), 'Int24 sign extension');
  Check(HexDecodeNumber(TBytes.Create($7F, $FF, $FF), 0, hntInt24, True, Value) and
    (Value.SignedValue = 8388607), 'big-endian Int24 maximum');
  Check(HexDecodeNumber(TBytes.Create($FF, $FF, $FF), 0, hntUInt24, False, Value) and
    (Value.UnsignedValue = 16777215), 'UInt24 maximum');
  Check(HexDecodeNumber(TBytes.Create(0, 0, 0, 0, 0, $80), 0, hntInt48, False, Value) and
    (Value.SignedValue = -140737488355328), 'Int48 minimum');
  Check(HexDecodeNumber(TBytes.Create($FF, $FF, $FF, $FF, $FF, $FF), 0, hntUInt48, True, Value) and
    (Value.UnsignedValue = UInt64(281474976710655)), 'UInt48 maximum');
  Check(HexParseNumber('18446744073709551615', hntUInt64, Value) and
    (Value.UnsignedValue = High(UInt64)), 'UInt64 range endpoint must retain precision');
  Check(not HexParseNumber('8388608', hntInt24, Value), 'out-of-range Int24 rejected');
  Check(not HexParseNumber('-1', hntUInt64, Value), 'negative unsigned bound rejected');
  Check(not HexDecodeNumber(TBytes.Create(0, 0), 0, hntFloat32, False, Value), 'incomplete numeric cell');
  Check(HexDecodeNumber(TBytes.Create(0, 0, $80, $3F), 0, hntFloat32, False, Value) and
    (Value.FloatValue = 1), 'Float32 decoding');
  Check(HexDecodeNumber(TBytes.Create($7F, $80, 0, 1), 0, hntFloat32, True, Value) and
    IsNan(Value.FloatValue), 'signaling NaN handled without arithmetic');
end;

procedure SearchChecks;
var Provider: IHexSearchProvider; Query, CopyQuery: THexSearchQuery; Source: IHexDataSource;
  Matches: TObjectList<THexSearchMatch>; Bytes: TBytes; Mode: THexSearchMode; Raised: Boolean;
begin
  Provider := THexNativeSearchProvider.Create;
  Query := THexSearchQuery.Create;
  try
    Source := TBytesHexDataSource.Create(TBytes.Create($AA, $AA, $AA, $AA, $AA, $AA, $AA, $AA));
    Query.Text := 'AA'; Query.StartOffset := 1; Query.Alignment := 4; Query.MaxResults := 1;
    for Mode in [hsmHex, hsmPattern, hsmApproximate] do
    begin
      Query.Mode := Mode;
      if Mode = hsmApproximate then Query.RawBytes := TBytes.Create($AA) else Query.RawBytes := nil;
      Matches := Provider.Search(Source, Query);
      try Check((Matches.Count = 1) and (Matches[0].Offset = 4), 'alignment before result cap');
      finally Matches.Free; end;
    end;
    Query.Mode := hsmText; Query.RawBytes := nil; Query.Text := 'A';
    Query.AlignmentOffset := 1; Query.StartOffset := 0;
    Source := TBytesHexDataSource.Create(TEncoding.ASCII.GetBytes('AAAAAA'));
    Matches := Provider.Search(Source, Query);
    try Check((Matches.Count = 1) and (Matches[0].Offset = 1), 'alignment remainder');
    finally Matches.Free; end;

    Query.Mode := hsmNumericRange; Query.NumericType := hntInt24;
    Query.MinimumValue := '-8388608'; Query.MaximumValue := '-1';
    Query.Alignment := 3; Query.AlignmentOffset := 0; Query.MaxResults := 0;
    Source := TBytesHexDataSource.Create(TBytes.Create($FF, $FF, $FF, 0, 0, $80));
    Matches := Provider.Search(Source, Query);
    try Check((Matches.Count = 2) and (Matches[0].Offset = 0) and (Matches[1].Offset = 3), 'signed numeric range');
    finally Matches.Free; end;
    Query.NumericType := hntUInt64; Query.Alignment := 1;
    Query.MinimumValue := '18446744073709551615'; Query.MaximumValue := Query.MinimumValue;
    Source := TBytesHexDataSource.Create(TBytes.Create($FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF));
    Matches := Provider.Search(Source, Query);
    try Check((Matches.Count = 1) and (Matches[0].Length = 8), 'exact UInt64 maximum search');
    finally Matches.Free; end;

    Query.NumericType := hntFloat32; Query.MinimumValue := '0.5'; Query.MaximumValue := '1.5';
    Query.Alignment := 4;
    Source := TBytesHexDataSource.Create(TBytes.Create(0, 0, $80, $3F, 1, 0, $80, $7F, 0, 0, $80, $7F));
    Matches := Provider.Search(Source, Query);
    try Check((Matches.Count = 1) and (Matches[0].Offset = 0), 'float range excludes NaN and infinity');
    finally Matches.Free; end;
    Query.MinimumValue := '2'; Query.MaximumValue := '1';
    Raised := False;
    try Matches := Provider.Search(Source, Query); Matches.Free;
    except on EArgumentException do Raised := True; end;
    Check(Raised, 'reversed numeric bounds rejected');

    SetLength(Bytes, 65540);
    Bytes[65535] := $12; Bytes[65536] := $34; Bytes[65537] := $56;
    Source := TBytesHexDataSource.Create(Bytes);
    Query.NumericType := hntUInt24; Query.BigEndian := True; Query.Alignment := 1;
    Query.MinimumValue := '1193046'; Query.MaximumValue := Query.MinimumValue;
    Matches := Provider.Search(Source, Query);
    try Check((Matches.Count = 1) and (Matches[0].Offset = 65535), 'numeric match across chunk boundary');
    finally Matches.Free; end;
    Query.EndOffset := 65537;
    Matches := Provider.Search(Source, Query);
    try Check(Matches.Count = 0, 'numeric search must respect exclusive end');
    finally Matches.Free; end;
    CopyQuery := Query.Clone;
    try
      Check((CopyQuery.NumericType = Query.NumericType) and CopyQuery.BigEndian and
        (CopyQuery.MinimumValue = Query.MinimumValue) and (CopyQuery.Alignment = Query.Alignment), 'query cloning');
    finally CopyQuery.Free; end;
    Query.Alignment := 0;
    Raised := False;
    try Matches := Provider.Search(Source, Query); Matches.Free;
    except on EArgumentOutOfRangeException do Raised := True; end;
    Check(Raised, 'zero alignment rejected');
  finally Query.Free; end;
end;

procedure InspectorChecks;
var Options: THexInspectorOptions; Source: IHexDataSource; Rows: TArray<TInspectorRow>;
  Row: TInspectorRow; Seen, Called: Boolean;
begin
  Source := TBytesHexDataSource.Create(TBytes.Create($FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF));
  Rows := THexDataInspector.Inspect(Source, 0, False);
  Check(Length(Rows) = 12, 'default inspector rows preserved');
  Options := THexInspectorOptions.Create;
  try
    Options.ExtendedIntegers := True;
    Options.RegisterNumber('Custom signed 24', hntInt24);
    Called := False;
    Options.RegisterType('Pair', 2,
      function(const ABytes: TBytes; const ABigEndian: Boolean): string
      begin
        Called := True;
        Result := IntToStr(Length(ABytes));
      end);
    Rows := THexDataInspector.Inspect(Source, 0, True, Options);
    Check((Length(Rows) = 18) and Called, 'custom inspector callbacks and extended rows');
    Seen := False;
    for Row in Rows do
      if Row.Name = 'Custom signed 24' then Seen := Row.Value = '-1';
    Check(Seen, 'registered numeric inspector type');
    Called := False;
    Rows := THexDataInspector.Inspect(Source, 7, False, Options);
    Check(not Called, 'incomplete custom values must not call formatter');
    Check(Options.RemoveType('Pair'), 'custom type removal');
    Check(not Options.RemoveType('Pair'), 'missing custom type removal');
  finally Options.Free; end;
end;

procedure ViewChecks;
var Editor: TEditorProbe; Mode: THexDataFormat; Table: TArray<string>; Column: THexTextColumn;
  Value: Byte; Text: string; Bytes: TBytes;
begin
  Check(HexByteText(0, hdfHexII) = '  ', 'HexII null byte');
  Check(HexByteText(255, hdfHexII) = '##', 'HexII FF byte');
  Check(HexByteText(65, hdfHexII) = '.A', 'HexII printable byte');
  Check(HexByteText(9, hdfHexII) = '09', 'HexII non-printable byte');
  Check(HexByteText(129, hdfBinary) = '10000001', 'binary byte text');
  Check(HexByteText(255, hdfDecimal) = '255', 'decimal byte text');
  Column := HexTextTableFromText('Test', '00=Z' + #10 + '41=X');
  Check(HexTextColumnCell(Column, TBytes.Create(0), 0, 1, 0, Text) and (Text = 'Z'), 'custom low-byte mapping');
  Check(HexCustomTextByte(Column, 'X', Value) and (Value = 65), 'reverse table mapping');
  Bytes := HexTableEncode(Column, 'ZX');
  Check((Length(Bytes) = 2) and (Bytes[0] = 0) and (Bytes[1] = 65), 'custom table text encoding');
  Check(HexTableDecode(Column, Bytes) = 'ZX', 'custom table text decoding');
  Table := Copy(Column.Table); Table[66] := 'X';
  Column := HexCustomTextColumn('Duplicate', Table);
  Check(not HexCustomTextByte(Column, 'X', Value), 'ambiguous table input rejected');
  Editor := TEditorProbe.Create(nil);
  try
    Check((Editor.Options.DataFormat = hdfHex) and not Editor.Options.DisplayBigEndian and
      (Editor.Options.ColorRules.Count = 0), 'default display preserved');
    for Mode := Low(THexDataFormat) to High(THexDataFormat) do
    begin
      Editor.LoadBytes(TBytes.Create(0, 1, 2, 3, 4, 5, 6, 7));
      Editor.SelectRange(2, 3);
      Editor.Options.DataFormat := Mode;
      Check((Editor.Selection.Start = 2) and (Editor.Selection.Length = 3) and
        not Editor.CanUndo and not Editor.Modified, 'view switching must not edit data or history');
      Editor.ClearSelection; Editor.GotoOffset(0); Editor.InsertMode := False;
      Editor.TypeChar('A'); Editor.TypeChar('5');
      Bytes := Editor.ReadBytes(0, 1);
      Check(Bytes[0] = $A5, 'hexadecimal byte input preserved in every view');
      Editor.Undo; Editor.Undo;
      Bytes := Editor.ReadBytes(0, 1);
      Check(Bytes[0] = 0, 'undo preserved in every view');
    end;
    Table := Copy(Column.Table); Table[66] := '';
    Editor.SetCustomTextTable('Test', Table);
    Check(Editor.ExportRange(0, 2, 'ascii') = 'Z.', 'custom text export');
    Editor.ActiveEditArea := hhaAsciiCell; Editor.GotoOffset(0);
    Editor.TypeChar('X');
    Bytes := Editor.ReadBytes(0, 1);
    Check(Bytes[0] = 65, 'custom table editing writes mapped byte');
    Editor.TextColumnEncoding := 'ASCII';
    Check(Editor.TextColumnEncoding = 'ASCII', 'custom table can be switched off');
  finally Editor.Free; end;
end;

procedure RendererChecks;
const RuleColor = TThemeColor($FF123456);
var Context: THexRenderContext; Renderer: THexRenderer; Surface: TSurfaceProbe;
  Metrics: THexRenderMetrics; Rule: THexByteColorRule; Width: Integer;
begin
  Context := THexRenderContext.Create;
  Renderer := THexRenderer.Create;
  Metrics := THexRenderMetrics.Create;
  Surface := TSurfaceProbe.Create;
  Context.Surface := Surface;
  Context.Options := THexEditorOptions.Create;
  Context.Theme := THexTheme.FromPalette(nil);
  Context.Selection := THexSelection.Create;
  try
    Context.Bounds := Rect(0, 0, 2000, 100);
    Context.Options.ShowHeader := False; Context.Options.ShowGutter := False; Context.Options.ShowAscii := False;
    Context.DataSource := TBytesHexDataSource.Create(TBytes.Create(0, 0, $80, $3F));
    Renderer.Measure(Context, Metrics); Width := Metrics.CellWidth;
    Context.Options.DataFormat := hdfBinary;
    Renderer.Measure(Context, Metrics);
    Check(Metrics.CellWidth > Width, 'binary view must widen shared hit-test metrics');
    Renderer.Render(Context, Metrics);
    Check(Surface.Texts.IndexOf('10000000') >= 0, 'binary renderer integration');
    Context.Options.DataFormat := hdfFloat32;
    Surface.Texts.Clear;
    Renderer.Render(Context);
    Check(Surface.Texts.IndexOf('1') >= 0, 'float grid renderer integration');
    Context.Options.DataFormat := hdfFloat64;
    Context.Options.DisplayBigEndian := True;
    Context.DataSource := TBytesHexDataSource.Create(TBytes.Create($3F, $F0, 0, 0, 0, 0, 0, 0));
    Surface.Texts.Clear; Renderer.Render(Context);
    Check(Surface.Texts.IndexOf('1') >= 0, 'big-endian Float64 renderer integration');
    Context.Options.DataFormat := hdfFloat32;
    Context.DataSource := TBytesHexDataSource.Create(TBytes.Create(0, 0, $80));
    Surface.Texts.Clear; Renderer.Render(Context);
    Check(Surface.Texts.IndexOf('-') >= 0, 'incomplete float group placeholder');
    Context.Options.DataFormat := hdfHex;
    Rule := Context.Options.ColorRules.Add;
    Rule.Minimum := 0; Rule.Maximum := 0; Rule.Background := RuleColor; Rule.UseBackground := True;
    Surface.Colors.Clear; Renderer.Render(Context);
    Check(Surface.Colors.Contains(RuleColor), 'color rule used by renderer');
    Context.Selection.SetRange(0, 3);
    Rule.Minimum := 0; Rule.Maximum := 255;
    Surface.Colors.Clear; Renderer.Render(Context);
    Check(not Surface.Colors.Contains(RuleColor), 'selection colors must take precedence');
    Rule.StartOffset := 1; Rule.EndOffset := 2; Rule.Mask := $F0; Rule.Minimum := $80; Rule.Maximum := $80;
    Check(Rule.Matches(1, $8F) and not Rule.Matches(2, $8F) and not Rule.Matches(1, $70), 'masked offset-limited color rule');
  finally
    Context.Selection.Free; Context.Theme.Free; Context.Options.Free;
    Metrics.Free; Renderer.Free; Context.Free;
  end;
end;

procedure RunHexBatch1Checks;
begin
  NumericChecks;
  SearchChecks;
  InspectorChecks;
  ViewChecks;
  RendererChecks;
end;

end.
