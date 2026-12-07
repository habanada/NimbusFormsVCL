unit NimbusForms.HexEditor.InspectorControl;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  Winapi.oleacc,
  System.Classes,
  System.SysUtils,
  System.Types,
  Vcl.Controls,
  Vcl.Graphics,
  NimbusForms.Theming.Types,
  NimbusForms.Theming.Palette,
  NimbusForms.HexEditor.Types,
  NimbusForms.HexEditor.Theme,
  NimbusForms.HexEditor.DataSource,
  NimbusForms.HexEditor.Inspector,
  NimbusForms.HexEditor.RenderSurface;

type
  TCustomThemedHexInspector = class(TCustomControl, IThemeAware)
  private
    FAccessible: IAccessible;
    FTheme: THexTheme;
    FRenderSurface: IHexRenderSurface;
    FRows: TArray<TInspectorRow>;
    FDataSource: IHexDataSource;
    FOffset: Int64;
    FBigEndian: Boolean;
    FOptions: THexInspectorOptions;
    FHoverRow: Integer;
    FTopRow: Integer;
    FNameColumnWidth: Integer;
    FShowHeader: Boolean;
    procedure OptionsChanged(Sender: TObject);
    function HeaderHeight: Integer;
    function RowHeight: Integer;
    function RowAt(const AY: Integer): Integer;
    function ToggleRect: TRect;
    procedure Rebuild;
    procedure SetBigEndian(const AValue: Boolean);
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMGetObject(var Message: TMessage); message WM_GETOBJECT;
  protected
    procedure DestroyWnd; override;
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    property NameColumnWidth: Integer read FNameColumnWidth write FNameColumnWidth;
    property ShowHeader: Boolean read FShowHeader write FShowHeader;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ApplyTheme(const APalette: TThemePalette);
    procedure ShowOffset(const ADataSource: IHexDataSource; const AOffset: Int64);
    procedure Clear;
    property BigEndian: Boolean read FBigEndian write SetBigEndian;
    property Options: THexInspectorOptions read FOptions;
  end;

  TThemedHexInspector = class(TCustomThemedHexInspector)
  published
    property Align;
    property Anchors;
    property Enabled;
    property Font;
    property Visible;
    property BigEndian;
    property NameColumnWidth;
    property ShowHeader;
  end;

implementation

uses
  NimbusForms.Theming.Accessibility,
  System.Math,
  NimbusForms.Theming.Manager;

const
  CHeaderLabel = 'Inspector';
  CEndianLittle = 'LE';
  CEndianBig = 'BE';
  CHorizontalPadding = 8;

constructor TCustomThemedHexInspector.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FOptions := THexInspectorOptions.Create;
  FOptions.OnChange := OptionsChanged;
  ControlStyle := [csCaptureMouse, csClickEvents, csOpaque];
  Width := 220;
  Height := 320;
  DoubleBuffered := True;
  FTheme := THexTheme.FromPalette(ThemeManager.CurrentTheme);
  FRenderSurface := TGdiPlusHexRenderSurface.Create;
  FOffset := -1;
  FHoverRow := -1;
  FNameColumnWidth := 90;
  FShowHeader := True;
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  ThemeManager.RegisterAware(Self);
end;

procedure TCustomThemedHexInspector.WMGetObject(var Message: TMessage);
begin
  if not TNimbusAccessible.Answer(Self, ROLE_SYSTEM_TABLE, FAccessible, Message) then inherited;
end;

procedure TCustomThemedHexInspector.DestroyWnd;
begin
  TNimbusAccessible.Release(FAccessible);
  inherited DestroyWnd;
end;

destructor TCustomThemedHexInspector.Destroy;
begin
  TNimbusAccessible.Release(FAccessible);
  ThemeManager.UnregisterAware(Self);
  if FRenderSurface <> nil then FRenderSurface.EndRender;
  FRenderSurface := nil;
  FTheme.Free;
  FOptions.Free;
  inherited Destroy;
end;

procedure TCustomThemedHexInspector.ApplyTheme(const APalette: TThemePalette);
begin
  FTheme.Free;
  FTheme := THexTheme.FromPalette(APalette);
  Invalidate;
end;

procedure TCustomThemedHexInspector.ShowOffset(const ADataSource: IHexDataSource;
  const AOffset: Int64);
begin
  FDataSource := ADataSource;
  FOffset := AOffset;
  Rebuild;
  Invalidate;
end;

procedure TCustomThemedHexInspector.Clear;
begin
  FDataSource := nil;
  FOffset := -1;
  SetLength(FRows, 0);
  Invalidate;
end;

procedure TCustomThemedHexInspector.Rebuild;
begin
  if (FDataSource = nil) or (FOffset < 0) then
    SetLength(FRows, 0)
  else
    FRows := THexDataInspector.Inspect(FDataSource, FOffset, FBigEndian, FOptions);
  FTopRow := EnsureRange(FTopRow, 0, Max(0, Length(FRows) - Max(1, (Height - HeaderHeight) div RowHeight)));
end;

procedure TCustomThemedHexInspector.OptionsChanged(Sender: TObject);
begin
  Rebuild;
  Invalidate;
end;

procedure TCustomThemedHexInspector.SetBigEndian(const AValue: Boolean);
begin
  if FBigEndian = AValue then
    Exit;
  FBigEndian := AValue;
  Rebuild;
  Invalidate;
end;

function TCustomThemedHexInspector.HeaderHeight: Integer;
begin
  if FShowHeader then
    Result := RowHeight + 4
  else
    Result := 0;
end;

function TCustomThemedHexInspector.RowHeight: Integer;
begin
  Result := Max(18, Abs(Font.Height) + 10);
end;

function TCustomThemedHexInspector.RowAt(const AY: Integer): Integer;
begin
  if AY < HeaderHeight then
    Exit(-1);
  Result := FTopRow + (AY - HeaderHeight) div RowHeight;
  if (Result < 0) or (Result >= Length(FRows)) then
    Result := -1;
end;

function TCustomThemedHexInspector.ToggleRect: TRect;
var
  LWidth: Integer;
begin
  LWidth := 34;
  Result := Rect(ClientWidth - LWidth - CHorizontalPadding, 2,
    ClientWidth - CHorizontalPadding, HeaderHeight - 2);
end;

procedure TCustomThemedHexInspector.Paint;
var
  LHeader, LRowRect, LNameRect, LValueRect, LToggle: TRect;
  I, LY: Integer;
  LBack: TThemeColor;
begin
  FRenderSurface.BeginRender(Canvas);
  try
    FRenderSurface.SetFont(Font);
    FRenderSurface.FillRectangle(FTheme.BackColor, ClientRect);

    if FShowHeader then
    begin
      LHeader := Rect(0, 0, ClientWidth, HeaderHeight);
      FRenderSurface.FillRectangle(FTheme.HeaderBackColor, LHeader);
      FRenderSurface.DrawLine(FTheme.GridLineColor, 0, LHeader.Bottom - 1, ClientWidth, LHeader.Bottom - 1);
      FRenderSurface.DrawText(CHeaderLabel, Rect(CHorizontalPadding, 0, ClientWidth, HeaderHeight),
        FTheme.HeaderForeColor, [htfVCenter, htfLeft, htfNoPadding]);
      LToggle := ToggleRect;
      FRenderSurface.FillRoundedRectangle(FTheme.ActiveColumnBackColor, LToggle, 3);
      if FBigEndian then
        FRenderSurface.DrawText(CEndianBig, LToggle, FTheme.HeaderForeColor, [htfVCenter, htfHCenter, htfNoPadding])
      else
        FRenderSurface.DrawText(CEndianLittle, LToggle, FTheme.HeaderForeColor, [htfVCenter, htfHCenter, htfNoPadding]);
    end;

    for I := FTopRow to Min(High(FRows), FTopRow + Max(0, (ClientHeight - HeaderHeight) div RowHeight)) do
    begin
      LY := HeaderHeight + (I - FTopRow) * RowHeight;
      LRowRect := Rect(0, LY, ClientWidth, LY + RowHeight);
      if I = FHoverRow then
        LBack := FTheme.CursorRowBackColor
      else if (I and 1) = 1 then
        LBack := FTheme.AlternateRowBackColor
      else
        LBack := FTheme.BackColor;
      FRenderSurface.FillRectangle(LBack, LRowRect);

      LNameRect := Rect(CHorizontalPadding, LY, FNameColumnWidth, LY + RowHeight);
      LValueRect := Rect(FNameColumnWidth + CHorizontalPadding, LY,
        ClientWidth - CHorizontalPadding, LY + RowHeight);
      FRenderSurface.DrawText(FRows[I].Name, LNameRect, FTheme.GutterForeColor, [htfVCenter, htfLeft, htfNoPadding]);
      FRenderSurface.DrawText(FRows[I].Value, LValueRect, FTheme.CellForeColor, [htfVCenter, htfLeft, htfNoPadding]);
      FRenderSurface.DrawLine(FTheme.GridLineColor, FNameColumnWidth, LY, FNameColumnWidth, LY + RowHeight);
    end;

    FRenderSurface.DrawRectangle(FTheme.BorderColor, Rect(0, 0, ClientWidth - 1, ClientHeight - 1));
  finally
    FRenderSurface.EndRender;
  end;
end;

procedure TCustomThemedHexInspector.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  LRow: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  LRow := RowAt(Y);
  if LRow <> FHoverRow then
  begin
    FHoverRow := LRow;
    Invalidate;
  end;
end;

procedure TCustomThemedHexInspector.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button = mbLeft) and FShowHeader and PtInRect(ToggleRect, Point(X, Y)) then
    SetBigEndian(not FBigEndian);
end;

procedure TCustomThemedHexInspector.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  if FHoverRow <> -1 then
  begin
    FHoverRow := -1;
    Invalidate;
  end;
end;

function TCustomThemedHexInspector.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
var NewTop, Step: Integer;
begin
  Step := 0;
  if WheelDelta > 0 then Step := -3 else if WheelDelta < 0 then Step := 3;
  NewTop := EnsureRange(FTopRow + Step, 0, Max(0, Length(FRows) - Max(1, (ClientHeight - HeaderHeight) div RowHeight)));
  Result := NewTop <> FTopRow;
  if Result then
  begin
    FTopRow := NewTop;
    FHoverRow := -1;
    Invalidate;
  end
  else Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
end;

procedure TCustomThemedHexInspector.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

end.
