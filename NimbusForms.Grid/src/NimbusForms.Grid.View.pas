unit NimbusForms.Grid.View;

{$SCOPEDENUMS ON}

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  Winapi.oleacc,
  System.Classes,
  System.Types,
  System.Math,
  System.Generics.Collections,
  Vcl.Controls,
  NimbusForms.Theming.Accessibility,
  NimbusForms.Grid.Types,
  NimbusForms.Grid.Column,
  NimbusForms.Grid.Cell,
  NimbusForms.Grid.ViewRow,
  NimbusForms.Grid.HitInfo,
  NimbusForms.Grid.DataControllerIntf,
  NimbusForms.Grid.ControlMasterDetail;

type
  TThemedGridView = class(TThemedGridControlMasterDetail, INimbusAccessibleSource)
  private
    FAccessible: IAccessible;
    function GetController: IThemedGridDataController;
    function AccessibleRowText(const ARowIndex: Integer; out AName, AValue: string): Boolean;
    procedure WMGetObject(var Message: TMessage); message WM_GETOBJECT;
  protected
    procedure DestroyWnd; override;
    procedure DoCurrentCellChanged(const AOldCell, ANewCell: TThemedGridCell); override;
    function GetAccessibleName: string;
    function GetAccessibleValue: string;
    function GetAccessibleRole: Integer;
    function GetAccessibleState: Integer;
    function GetAccessibleDefaultAction: string;
    function DoAccessibleDefaultAction: Boolean;
    function GetAccessibleChildCount: Integer;
    function GetAccessibleChildName(const AIndex: Integer): string;
    function GetAccessibleChildValue(const AIndex: Integer): string;
    function GetAccessibleChildRole(const AIndex: Integer): Integer;
    function GetAccessibleChildState(const AIndex: Integer): Integer;
    function GetAccessibleChildRect(const AIndex: Integer): TRect;
    function GetAccessibleChildDefaultAction(const AIndex: Integer): string;
    function DoAccessibleChildDefaultAction(const AIndex: Integer): Boolean;
    function GetAccessibleChildAt(const APoint: TPoint): Integer;
    function GetAccessibleFocusedChild: Integer;
    procedure SelectAccessibleChild(const AIndex: Integer);
  public
    destructor Destroy; override;
    procedure GroupBy(const AColumnName: string);
    procedure ClearGrouping;
    property Controller: IThemedGridDataController read GetController;
  published
    property Align;
    property Anchors;
    property Enabled;
    property Font;
    property TabOrder;
    property TabStop default True;
    property Visible;
  end;

implementation

destructor TThemedGridView.Destroy;
begin
  if FAccessible <> nil then (FAccessible as TNimbusAccessible).Detach;
  FAccessible := nil;
  inherited Destroy;
end;

procedure TThemedGridView.DestroyWnd;
begin
  if FAccessible <> nil then (FAccessible as TNimbusAccessible).Detach;
  FAccessible := nil;
  inherited DestroyWnd;
end;

procedure TThemedGridView.WMGetObject(var Message: TMessage);
begin
  if (DWORD(Message.LParam) = DWORD(OBJID_CLIENT)) and not (csDesigning in ComponentState) and HandleAllocated then
  begin
    if FAccessible = nil then FAccessible := TNimbusAccessible.Obtain(Handle, Self);
    if FAccessible <> nil then
    begin
      Message.Result := LresultFromObject(IID_IAccessible, Message.WParam, FAccessible);
      Exit;
    end;
  end;
  inherited;
end;

procedure TThemedGridView.DoCurrentCellChanged(const AOldCell, ANewCell: TThemedGridCell);
begin
  inherited DoCurrentCellChanged(AOldCell, ANewCell);
  if HandleAllocated and not (csDesigning in ComponentState) then
  begin
    NotifyWinEvent(EVENT_OBJECT_FOCUS, Handle, OBJID_CLIENT, CurrentRowIndex + 1);
    NotifyWinEvent(EVENT_OBJECT_SELECTION, Handle, OBJID_CLIENT, CurrentRowIndex + 1);
  end;
end;

function TThemedGridView.AccessibleRowText(const ARowIndex: Integer; out AName, AValue: string): Boolean;
var
  LViewRow: TThemedGridViewRow;
  LColumns: TList<TThemedGridColumn>;
  LCell: TThemedGridCell;
  LText: string;
  I: Integer;
begin
  AName := '';
  AValue := '';
  LViewRow := RowView.GetRow(ARowIndex);
  Result := LViewRow <> nil;
  if not Result then Exit;
  case LViewRow.Kind of
    TThemedGridViewRowKind.GroupHeader, TThemedGridViewRowKind.GroupFooter: AName := LViewRow.DisplayText;
    TThemedGridViewRowKind.Detail: AName := 'Details';
  else
    LColumns := GetVisibleColumns;
    for I := 0 to LColumns.Count - 1 do
    begin
      LCell := GetCell(ARowIndex, I);
      if LCell = nil then Continue;
      try
        if LCell.DisplayText <> '' then LText := LCell.DisplayText
        else if not LCell.DisplayValue.IsEmpty then LText := LCell.DisplayValue.ToString
        else if not LCell.Value.IsEmpty then LText := LCell.Value.ToString
        else LText := '';
      finally
        LCell.Free;
      end;
      if LText = '' then Continue;
      if AName = '' then AName := LText
      else
      begin
        if AValue <> '' then AValue := AValue + ', ';
        AValue := AValue + LText;
      end;
    end;
  end;
end;

function TThemedGridView.GetAccessibleName: string;
begin
  Result := GetShortHint(Hint);
end;

function TThemedGridView.GetAccessibleValue: string;
begin
  Result := '';
end;

function TThemedGridView.GetAccessibleRole: Integer;
begin
  Result := ROLE_SYSTEM_TABLE;
end;

function TThemedGridView.GetAccessibleState: Integer;
begin
  Result := 0;
  if TabStop and Enabled then Result := STATE_SYSTEM_FOCUSABLE;
  if SelectionMode <> TThemedGridSelectionMode.Cell then Result := Result or STATE_SYSTEM_MULTISELECTABLE;
end;

function TThemedGridView.GetAccessibleDefaultAction: string;
begin
  Result := '';
end;

function TThemedGridView.DoAccessibleDefaultAction: Boolean;
begin
  Result := False;
end;

function TThemedGridView.GetAccessibleChildCount: Integer;
begin
  Result := RowCount;
end;

function TThemedGridView.GetAccessibleChildName(const AIndex: Integer): string;
var
  LValue: string;
begin
  AccessibleRowText(AIndex, Result, LValue);
end;

function TThemedGridView.GetAccessibleChildValue(const AIndex: Integer): string;
var
  LName: string;
begin
  AccessibleRowText(AIndex, LName, Result);
end;

function TThemedGridView.GetAccessibleChildRole(const AIndex: Integer): Integer;
begin
  Result := ROLE_SYSTEM_ROW;
end;

function TThemedGridView.GetAccessibleChildState(const AIndex: Integer): Integer;
var
  LViewRow: TThemedGridViewRow;
begin
  Result := STATE_SYSTEM_SELECTABLE or STATE_SYSTEM_FOCUSABLE;
  if IsRowSelected(AIndex) then Result := Result or STATE_SYSTEM_SELECTED;
  if Focused and (AIndex = CurrentRowIndex) then Result := Result or STATE_SYSTEM_FOCUSED;
  if GetAccessibleChildRect(AIndex).IsEmpty then Result := Result or STATE_SYSTEM_OFFSCREEN;
  LViewRow := RowView.GetRow(AIndex);
  if (LViewRow <> nil) and (LViewRow.Kind = TThemedGridViewRowKind.GroupHeader) then
    if LViewRow.Expanded then Result := Result or STATE_SYSTEM_EXPANDED else Result := Result or STATE_SYSTEM_COLLAPSED;
end;

function TThemedGridView.GetAccessibleChildRect(const AIndex: Integer): TRect;
begin
  Result := TRect.Empty;
  if (AIndex < 0) or (AIndex >= RowCount) then Exit;
  Result := TRect.Intersect(GetRowBounds(AIndex), ClientRect);
end;

function TThemedGridView.GetAccessibleChildDefaultAction(const AIndex: Integer): string;
begin
  Result := 'Select';
end;

function TThemedGridView.DoAccessibleChildDefaultAction(const AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < RowCount);
  if Result then SelectAccessibleChild(AIndex);
end;

function TThemedGridView.GetAccessibleChildAt(const APoint: TPoint): Integer;
var
  LHit: TThemedGridHitInfo;
begin
  Result := -1;
  LHit := HitTest(APoint);
  try
    if (LHit.RowIndex >= 0) and (LHit.RowIndex < RowCount) then Result := LHit.RowIndex;
  finally
    LHit.Free;
  end;
end;

function TThemedGridView.GetAccessibleFocusedChild: Integer;
begin
  if (CurrentRowIndex >= 0) and (CurrentRowIndex < RowCount) then Result := CurrentRowIndex else Result := -1;
end;

procedure TThemedGridView.SelectAccessibleChild(const AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < RowCount) then SetCurrentCell(AIndex, Max(0, CurrentColumnIndex));
end;

function TThemedGridView.GetController: IThemedGridDataController;
begin
  Result := DataController;
end;

procedure TThemedGridView.GroupBy(const AColumnName: string);
begin
  Groups.BeginUpdate;
  try
    Groups.Clear;
    Groups.Add(AColumnName);
  finally
    Groups.EndUpdate;
  end;
  Reload;
end;

procedure TThemedGridView.ClearGrouping;
begin
  Groups.Clear;
  Reload;
end;

end.
