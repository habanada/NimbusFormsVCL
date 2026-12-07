unit NimbusForms.HexEditor.Options;

interface

uses
  System.Classes,
  System.SysUtils,
  NimbusForms.Theming.Types,
  NimbusForms.HexEditor.Types;

type
  THexByteColorRule = class(TCollectionItem)
  private
    FEnabled, FUseForeground, FUseBackground: Boolean;
    FMinimum, FMaximum, FMask: Byte;
    FStartOffset, FEndOffset: Int64;
    FForeground, FBackground: TThemeColor;
  public
    constructor Create(Collection: TCollection); override;
    function Matches(const AOffset: Int64; const AValue: Byte): Boolean;
    procedure Apply;
    property Enabled: Boolean read FEnabled write FEnabled;
    property Minimum: Byte read FMinimum write FMinimum;
    property Maximum: Byte read FMaximum write FMaximum;
    property Mask: Byte read FMask write FMask;
    property StartOffset: Int64 read FStartOffset write FStartOffset;
    property EndOffset: Int64 read FEndOffset write FEndOffset;
    property UseForeground: Boolean read FUseForeground write FUseForeground;
    property UseBackground: Boolean read FUseBackground write FUseBackground;
    property Foreground: TThemeColor read FForeground write FForeground;
    property Background: TThemeColor read FBackground write FBackground;
  end;

  THexByteColorRules = class(TCollection)
  private
    FOnChange: TNotifyEvent;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create;
    function Add: THexByteColorRule;
    function Match(const AOffset: Int64; const AValue: Byte): THexByteColorRule;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  THexEditorOptions = class
  private
    FDataFormat: THexDataFormat;
    FDisplayBigEndian: Boolean;
    FColorRules: THexByteColorRules;
    FOnChange: TNotifyEvent;
    FBytesPerRow: Integer;
    FByteGroupSize: Integer;
    FShowHeader: Boolean;
    FShowGutter: Boolean;
    FShowAscii: Boolean;
    FShowGridLines: Boolean;
    FShowBookmarks: Boolean;
    FShowByteGroups: Boolean;
    FShowAlternateRows: Boolean;
    FShowCursorRowHighlight: Boolean;
    FShowActiveColumnHighlight: Boolean;
    FShowActiveHeaderHighlight: Boolean;
    FShowEofShade: Boolean;
    FHighlightTabs: Boolean;
    FHighlightSpaces: Boolean;
    FHighlightNullBytes: Boolean;
    FHighlightControlByteBackground: Boolean;
    FShowModifiedByteHighlight: Boolean;
    FHighlightLineBreaks: Boolean;
    FShowSpecialByteLabels: Boolean;
    FShowHoverHighlight: Boolean;
    FShowByteToolTip: Boolean;
    FReadOnly: Boolean;
    FOffsetFormat: THexOffsetFormat;
    procedure SetDataFormat(const AValue: THexDataFormat);
    procedure SetDisplayBigEndian(const AValue: Boolean);
    procedure Changed(Sender: TObject);
    procedure SetBytesPerRow(const AValue: Integer);
    procedure SetByteGroupSize(const AValue: Integer);
  public
    constructor Create;
    destructor Destroy; override;
    property DataFormat: THexDataFormat read FDataFormat write SetDataFormat;
    property DisplayBigEndian: Boolean read FDisplayBigEndian write SetDisplayBigEndian;
    property ColorRules: THexByteColorRules read FColorRules;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property BytesPerRow: Integer read FBytesPerRow write SetBytesPerRow;
    property ByteGroupSize: Integer read FByteGroupSize write SetByteGroupSize;
    property ShowByteGroups: Boolean read FShowByteGroups write FShowByteGroups;
    property OffsetFormat: THexOffsetFormat read FOffsetFormat write FOffsetFormat;
    property ShowHeader: Boolean read FShowHeader write FShowHeader;
    property ShowGutter: Boolean read FShowGutter write FShowGutter;
    property ShowAscii: Boolean read FShowAscii write FShowAscii;
    property ShowGridLines: Boolean read FShowGridLines write FShowGridLines;
    property ShowBookmarks: Boolean read FShowBookmarks write FShowBookmarks;
    property ShowAlternateRows: Boolean read FShowAlternateRows write FShowAlternateRows;
    property ShowCursorRowHighlight: Boolean read FShowCursorRowHighlight write FShowCursorRowHighlight;
    property ShowActiveColumnHighlight: Boolean read FShowActiveColumnHighlight write FShowActiveColumnHighlight;
    property ShowActiveHeaderHighlight: Boolean read FShowActiveHeaderHighlight write FShowActiveHeaderHighlight;
    property ShowEofShade: Boolean read FShowEofShade write FShowEofShade;
    property HighlightTabs: Boolean read FHighlightTabs write FHighlightTabs;
    property HighlightSpaces: Boolean read FHighlightSpaces write FHighlightSpaces;
    property HighlightNullBytes: Boolean read FHighlightNullBytes write FHighlightNullBytes;
    property HighlightControlByteBackground: Boolean read FHighlightControlByteBackground write FHighlightControlByteBackground;
    property ShowModifiedByteHighlight: Boolean read FShowModifiedByteHighlight write FShowModifiedByteHighlight;
    property HighlightLineBreaks: Boolean read FHighlightLineBreaks write FHighlightLineBreaks;
    property ShowSpecialByteLabels: Boolean read FShowSpecialByteLabels write FShowSpecialByteLabels;
    property ShowHoverHighlight: Boolean read FShowHoverHighlight write FShowHoverHighlight;
    property ShowByteToolTip: Boolean read FShowByteToolTip write FShowByteToolTip;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
  end;

implementation

constructor THexByteColorRule.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FEnabled := True;
  FMaximum := 255;
  FMask := 255;
  FEndOffset := -1;
end;

function THexByteColorRule.Matches(const AOffset: Int64; const AValue: Byte): Boolean;
var V: Byte;
begin
  V := AValue and FMask;
  Result := FEnabled and (AOffset >= FStartOffset) and ((FEndOffset < 0) or (AOffset < FEndOffset)) and
    (V >= FMinimum) and (V <= FMaximum);
end;

procedure THexByteColorRule.Apply;
begin
  Changed(False);
end;

constructor THexByteColorRules.Create;
begin
  inherited Create(THexByteColorRule);
end;

function THexByteColorRules.Add: THexByteColorRule;
begin
  Result := THexByteColorRule(inherited Add);
end;

procedure THexByteColorRules.Update(Item: TCollectionItem);
begin
  inherited;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function THexByteColorRules.Match(const AOffset: Int64; const AValue: Byte): THexByteColorRule;
var I: Integer;
begin
  for I := 0 to Count - 1 do
    if THexByteColorRule(Items[I]).Matches(AOffset, AValue) then Exit(THexByteColorRule(Items[I]));
  Result := nil;
end;

destructor THexEditorOptions.Destroy;
begin
  if FColorRules <> nil then FColorRules.OnChange := nil;
  FColorRules.Free;
  inherited;
end;

procedure THexEditorOptions.Changed(Sender: TObject);
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure THexEditorOptions.SetDataFormat(const AValue: THexDataFormat);
begin
  if FDataFormat = AValue then Exit;
  FDataFormat := AValue;
  Changed(Self);
end;

procedure THexEditorOptions.SetDisplayBigEndian(const AValue: Boolean);
begin
  if FDisplayBigEndian = AValue then Exit;
  FDisplayBigEndian := AValue;
  Changed(Self);
end;

constructor THexEditorOptions.Create;
begin
  inherited Create;
  FColorRules := THexByteColorRules.Create;
  FColorRules.OnChange := Changed;
  FBytesPerRow := 16;
  FByteGroupSize := 4;
  FShowHeader := True;
  FShowGutter := True;
  FShowAscii := True;
  FShowGridLines := True;
  FShowBookmarks := True;
  FShowByteGroups := True;
  FShowAlternateRows := True;
  FShowCursorRowHighlight := True;
  FShowActiveColumnHighlight := True;
  FShowActiveHeaderHighlight := True;
  FShowEofShade := True;
  FHighlightTabs := True;
  FHighlightSpaces := True;
  FHighlightNullBytes := True;
  FHighlightControlByteBackground := True;
  FShowModifiedByteHighlight := True;
  FHighlightLineBreaks := True;
  // off: bytes without a character are shown as a dot, as hex editors usually do (on: 0, CR, LF ... in wider cells)
  FShowSpecialByteLabels := False;
  FShowHoverHighlight := True;
  FShowByteToolTip := True;
  FOffsetFormat := hofHex8;
end;

procedure THexEditorOptions.SetBytesPerRow(const AValue: Integer);
begin
  if (AValue < 1) or (AValue > 64) then
    raise EArgumentOutOfRangeException.Create('BytesPerRow');
  FBytesPerRow := AValue;
  if FByteGroupSize > FBytesPerRow then
    FByteGroupSize := FBytesPerRow;
end;

procedure THexEditorOptions.SetByteGroupSize(const AValue: Integer);
begin
  if (AValue < 1) or (AValue > 16) then
    raise EArgumentOutOfRangeException.Create('ByteGroupSize');
  FByteGroupSize := AValue;
end;

end.
