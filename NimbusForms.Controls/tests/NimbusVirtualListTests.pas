{
  SPDX-FileCopyrightText: 2026 Selahattin Erkoc
  SPDX-License-Identifier: MIT

  This file is part of NimbusForms.
  See LICENSE and THIRD-PARTY-NOTICES.md in the repository root.
}

program NimbusVirtualListTests;

{$APPTYPE CONSOLE}

uses
  Winapi.Windows, System.SysUtils, System.Types, Vcl.Forms, Vcl.Controls,
  NimbusForms.VirtualList.Layout, NimbusForms.Controls.VirtualList;

procedure Check(Value: Boolean; const Name: string);
begin
  if not Value then raise Exception.Create('VIRTUAL LIST FAIL: ' + Name);
end;

procedure LayoutChecks;
var
  Layout: TVirtualListLayout;
  Count, CaptionCount, I: Integer;
  Provider: TVirtualListLayoutProvider;
begin
  Layout := TVirtualListLayout.Create;
  try
    Count := 4;
    CaptionCount := 2;
    Provider := procedure(Index: Integer; var Row: TVirtualListLayoutRow)
      begin
        Row.GroupKey := IntToStr(Index div 2);
        Row.GroupText := Row.GroupKey + ' (' + IntToStr(CaptionCount) + ')';
        Row.Height := 20 + Index;
        if Index = 0 then Row.DetailsHeight := 30;
      end;
    Layout.Build(Count, 16, True, Provider);
    Check((Layout.GroupCount = 2) and (Layout.VisibleCount = 4), 'expanded group counts');
    Check(Layout.TotalHeight = 148, 'headers, variable rows and details contribute to height');
    Check(Layout.Entries[Layout.EntryAt(15)].Kind = vllGroup, 'last header pixel');
    Check(Layout.Entries[Layout.EntryAt(16)].SourceIndex = 0, 'first row pixel');
    Check(Layout.Entries[Layout.EntryAt(36)].Kind = vllDetails, 'details pixel');
    Check(Layout.EntryAt(Layout.TotalHeight) = -1, 'past final pixel');
    Check(Layout.EntryAt(-1) = -1, 'negative pixel');
    Layout.SetExpanded('0', False);
    Layout.Build(Count, 16, True, Provider);
    Check(Layout.TotalHeight = 77, 'collapse removes rows and details from height');
    Check((Layout.RowEntry(0) = -1) and (Layout.RowEntry(1) = -1), 'collapsed rows have no visual entry');
    Check(Layout.SourceGroup(0) = 0, 'collapsed source retains group identity');
    Check(Layout.Entries[Layout.EntryAt(16)].Kind = vllGroup, 'next header immediately follows collapsed header');
    CaptionCount := 3;
    Count := 5;
    Layout.Build(Count, 16, True, Provider);
    Check(not Layout.Groups[0].Expanded, 'caption and count changes retain collapsed state');
    Layout.Build(0, 16, True, Provider);
    Check((Layout.EntryCount = 0) and (Layout.TotalHeight = 0), 'empty filtered view');
    Layout.Build(Count, 16, True, Provider);
    Check(not Layout.Groups[0].Expanded, 'temporary empty view retains state');
    Layout.SetAllExpanded(False);
    Count := 7;
    Layout.Build(Count, 16, True, Provider);
    Check((Layout.VisibleCount = 0) and (Layout.EntryCount = 4), 'collapse all also covers arriving groups');
    Layout.SetExpanded('1', True);
    Layout.Build(Count, 16, True, Provider);
    Check(Layout.VisibleCount = 2, 'one group expands independently');
    Layout.Build(Count, 16, False, Provider);
    Check(Layout.VisibleCount = Count, 'disabled collapsing shows every row');
    Layout.ResetGroups;
    Layout.Build(Count, 16, True, Provider);
    Check(Layout.VisibleCount = Count, 'reset expands every group');
    for I := 0 to Layout.EntryCount - 1 do
      Check(Layout.EntryAt(Layout.Entries[I].Top) = I, 'binary lookup agrees with every entry boundary');
    Layout.Build(3, 16, True,
      procedure(Index: Integer; var Row: TVirtualListLayoutRow)
      begin Row.GroupKey := 'large'; Row.GroupText := 'Large'; Row.Height := High(Integer); end);
    Check(Layout.TotalHeight > High(Integer), 'layout arithmetic uses Int64');
    Check(Layout.EntryAt(Int64(High(Integer)) + 20) = 2, 'lookup beyond 2 GiB');
  finally
    Layout.Free;
  end;
end;

type
  TListProbe = class(TThemedVirtualList)
  public
    function Pixel(Value: Integer): Integer;
    procedure Press(Key: Word);
    procedure ClickAt(X, Y: Integer);
  end;
  TProvider = class
  public
    Changes: Integer;
    procedure Item(Sender: TObject; Index: Integer; var Data: TThemedVirtualListItemData);
    procedure GroupKey(Sender: TObject; Index: Integer; const Data: TThemedVirtualListItemData; var Text: string);
    procedure GroupText(Sender: TObject; Index: Integer; const Data: TThemedVirtualListItemData; var Text: string);
    procedure Expanded(Sender: TObject; const Key: string; Value: Boolean);
  end;

function TListProbe.Pixel(Value: Integer): Integer;
begin Result := ScaleValue(Value); end;
procedure TListProbe.Press(Key: Word);
begin KeyDown(Key, []); end;
procedure TListProbe.ClickAt(X, Y: Integer);
begin MouseDown(mbLeft, [], X, Y); MouseUp(mbLeft, [], X, Y); end;
procedure TProvider.Item(Sender: TObject; Index: Integer; var Data: TThemedVirtualListItemData);
begin Data.Enabled := True; Data.Text := IntToStr(Index); Data.DetailText := 'Details'; end;
procedure TProvider.GroupKey(Sender: TObject; Index: Integer; const Data: TThemedVirtualListItemData; var Text: string);
begin Text := IntToStr(Index div 2); end;
procedure TProvider.GroupText(Sender: TObject; Index: Integer; const Data: TThemedVirtualListItemData; var Text: string);
begin Text := 'Group ' + IntToStr(Index div 2); end;
procedure TProvider.Expanded(Sender: TObject; const Key: string; Value: Boolean);
begin Inc(Changes); end;

procedure ControlChecks;
var
  Host: TForm;
  List: TListProbe;
  Provider: TProvider;
  Header, Row: Integer;
begin
  Host := TForm.CreateNew(nil);
  Provider := TProvider.Create;
  try
    List := TListProbe.Create(Host);
    List.Parent := Host;
    List.SetBounds(0, 0, 400, 160);
    List.Columns.Add.HeaderText := 'Value';
    List.ShowHeader := False;
    List.ShowSubtitles := False;
    List.ShowDetails := False;
    List.ShowGroupHeaders := True;
    List.AllowGroupCollapse := True;
    List.ItemHeight := 20;
    List.GroupHeaderHeight := 20;
    List.OnGetItem := Provider.Item;
    List.OnGetGroupKey := Provider.GroupKey;
    List.OnGetGroupText := Provider.GroupText;
    List.OnGroupExpandedChanged := Provider.Expanded;
    List.ItemCount := 4;
    Header := List.Pixel(20);
    Row := List.Pixel(20);
    Check(List.ItemAtPos(Point(10, Header div 2)) = -1, 'header is not a selectable row');
    Check(List.GroupKeyAtPos(Point(10, Header div 2)) = '0', 'group header exposes its stable context key');
    Check(List.GroupKeyAtPos(Point(10, Header + Row div 2)) = '', 'data rows are not group headers');
    List.AllowGroupCollapse := False;
    Check(List.GroupKeyAtPos(Point(10, Header div 2)) = '0', 'passive group headers expose context too');
    List.AllowGroupCollapse := True;
    Check(List.ItemAtPos(Point(10, Header + Row div 2)) = 0, 'expanded hit testing');
    List.SelectedIndex := 0;
    List.SetGroupExpanded('0', False);
    Check((List.VisibleItemCount = 2) and (List.SelectedCount = 0), 'collapse removes hidden selection');
    Check(not List.IsItemVisible(0), 'collapsed row visibility');
    Check(List.ItemAtPos(Point(10, Header * 2 + Row div 2)) = 2, 'hit testing after collapse');
    List.SelectAll;
    Check(List.SelectedCount = 2, 'select all skips collapsed rows');
    List.CollapseAllGroups;
    Check((List.VisibleItemCount = 0) and (List.SelectedCount = 0), 'collapse all selection');
    List.ClickAt(10, Header div 2);
    Check(List.FocusedGroupKey = '0', 'clicked header exposes keyboard context');
    Check(List.IsGroupExpanded('0') and (List.VisibleItemCount = 2), 'header click expands group');
    List.Press(VK_LEFT);
    Check(not List.IsGroupExpanded('0'), 'left arrow collapses focused group');
    List.Press(VK_RIGHT);
    Check(List.IsGroupExpanded('0'), 'right arrow expands focused group');
    List.Press(VK_RIGHT);
    Check(List.SelectedIndex = 0, 'right arrow enters expanded group');
    List.Press(VK_END);
    List.Press(VK_RIGHT);
    Check(List.IsGroupExpanded('1'), 'end and right reach another collapsed group');
    List.ExpandAllGroups;
    List.ItemCount := 0;
    List.ItemCount := 100;
    List.CollapseAllGroups;
    List.ItemCount := 102;
    Check(List.VisibleItemCount = 0, 'new source rows inherit collapse-all state');
    List.SetGroupExpanded('50', True);
    List.ScrollToIndex(100);
    Check((List.ScrollOffset > 0) and
      (List.ItemAtPos(Point(10, List.Height - Row div 2)) = 101), 'last rows remain reachable after scrolling collapsed groups');
    List.RefreshData;
    Check(List.IsGroupExpanded('50') and not List.IsGroupExpanded('0'), 'refresh retains independent states');
    List.ResetGroupState;
    Check(List.VisibleItemCount = 102, 'reset state after new search');
    Check(Provider.Changes >= 6, 'group change events are delivered');
  finally
    Host.Free;
    Provider.Free;
  end;
end;

begin
  ReportMemoryLeaksOnShutdown := True;
  Application.Initialize;
  try
    LayoutChecks;
    ControlChecks;
    Writeln('Nimbus virtual list tests: PASS');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName + ': ' + E.Message);
      System.ExitCode := 1;
    end;
  end;
end.
