{
  SPDX-FileCopyrightText: 2026 Selahattin Erkoc
  SPDX-License-Identifier: MIT

  This file is part of NimbusForms.
  See LICENSE and THIRD-PARTY-NOTICES.md in the repository root.
}

unit NimbusForms.VirtualList.Layout;

interface

uses
  System.SysUtils, System.Generics.Collections;

type
  TVirtualListLayoutKind = (vllGroup, vllRow, vllDetails);
  TVirtualListLayoutRow = record
    Height: Integer;
    DetailsHeight: Integer;
    GroupKey: string;
    GroupText: string;
  end;
  TVirtualListLayoutProvider = reference to procedure(Index: Integer; var Row: TVirtualListLayoutRow);
  TVirtualListLayoutEntry = record
    Kind: TVirtualListLayoutKind;
    SourceIndex: Integer;
    GroupIndex: Integer;
    Top: Int64;
    Height: Integer;
  end;
  TVirtualListLayoutGroup = record
    Key: string;
    Text: string;
    FirstSource: Integer;
    HeaderEntry: Integer;
    Expanded: Boolean;
  end;

  TVirtualListLayout = class sealed
  private
    FEntries: TList<TVirtualListLayoutEntry>;
    FGroups: TList<TVirtualListLayoutGroup>;
    FRowEntries: TArray<Integer>;
    FSourceGroups: TArray<Integer>;
    FOverrides: TDictionary<string, Boolean>;
    FDefaultExpanded: Boolean;
    FTotalHeight: Int64;
    FVisibleCount: Integer;
    function GetEntryCount: Integer;
    function GetGroupCount: Integer;
    function GetEntry(Index: Integer): TVirtualListLayoutEntry;
    function GetGroup(Index: Integer): TVirtualListLayoutGroup;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Build(Count, HeaderHeight: Integer; Collapsible: Boolean; const Provider: TVirtualListLayoutProvider);
    function EntryAt(Y: Int64): Integer;
    function RowEntry(Source: Integer): Integer;
    function SourceGroup(Source: Integer): Integer;
    function FindGroup(const Key: string): Integer;
    function IsExpanded(const Key: string): Boolean;
    procedure SetExpanded(const Key: string; Value: Boolean);
    procedure SetAllExpanded(Value: Boolean);
    procedure ResetGroups;
    property Entries[Index: Integer]: TVirtualListLayoutEntry read GetEntry;
    property Groups[Index: Integer]: TVirtualListLayoutGroup read GetGroup;
    property EntryCount: Integer read GetEntryCount;
    property GroupCount: Integer read GetGroupCount;
    property VisibleCount: Integer read FVisibleCount;
    property TotalHeight: Int64 read FTotalHeight;
  end;

implementation

constructor TVirtualListLayout.Create;
begin
  inherited Create;
  FEntries := TList<TVirtualListLayoutEntry>.Create;
  FGroups := TList<TVirtualListLayoutGroup>.Create;
  FOverrides := TDictionary<string, Boolean>.Create;
  FDefaultExpanded := True;
end;

destructor TVirtualListLayout.Destroy;
begin
  FOverrides.Free;
  FGroups.Free;
  FEntries.Free;
  inherited;
end;

function TVirtualListLayout.GetEntryCount: Integer;
begin Result := FEntries.Count; end;
function TVirtualListLayout.GetGroupCount: Integer;
begin Result := FGroups.Count; end;
function TVirtualListLayout.GetEntry(Index: Integer): TVirtualListLayoutEntry;
begin Result := FEntries[Index]; end;
function TVirtualListLayout.GetGroup(Index: Integer): TVirtualListLayoutGroup;
begin Result := FGroups[Index]; end;

function TVirtualListLayout.IsExpanded(const Key: string): Boolean;
begin
  if not FOverrides.TryGetValue(Key, Result) then Result := FDefaultExpanded;
end;

procedure TVirtualListLayout.SetExpanded(const Key: string; Value: Boolean);
begin
  FOverrides.AddOrSetValue(Key, Value);
end;

procedure TVirtualListLayout.SetAllExpanded(Value: Boolean);
begin
  FOverrides.Clear;
  FDefaultExpanded := Value;
end;

procedure TVirtualListLayout.ResetGroups;
begin SetAllExpanded(True); end;

procedure TVirtualListLayout.Build(Count, HeaderHeight: Integer; Collapsible: Boolean;
  const Provider: TVirtualListLayoutProvider);
var
  I, GroupIndex: Integer;
  Row: TVirtualListLayoutRow;
  Group: TVirtualListLayoutGroup;
  LastKey: string;

  procedure Add(Kind: TVirtualListLayoutKind; Height: Integer);
  var
    Entry: TVirtualListLayoutEntry;
  begin
    Entry.Kind := Kind;
    Entry.SourceIndex := I;
    Entry.GroupIndex := GroupIndex;
    Entry.Top := FTotalHeight;
    Entry.Height := Height;
    if FTotalHeight > High(Int64) - Height then
      raise EArgumentOutOfRangeException.Create('Virtual list layout exceeds Int64 pixel range');
    FEntries.Add(Entry);
    Inc(FTotalHeight, Height);
  end;

begin
  if Count < 0 then raise EArgumentOutOfRangeException.Create('Negative row count');
  if HeaderHeight < 1 then raise EArgumentOutOfRangeException.Create('Invalid group height');
  if not Assigned(Provider) then raise EArgumentNilException.Create('Provider');
  FEntries.Clear;
  FGroups.Clear;
  SetLength(FRowEntries, Count);
  SetLength(FSourceGroups, Count);
  FTotalHeight := 0;
  FVisibleCount := 0;
  LastKey := '';
  GroupIndex := -1;
  Group := Default(TVirtualListLayoutGroup);
  for I := 0 to Count - 1 do
  begin
    Row := Default(TVirtualListLayoutRow);
    Provider(I, Row);
    if (Row.Height < 1) or (Row.DetailsHeight < 0) then
      raise EArgumentOutOfRangeException.Create('Invalid row height');
    FRowEntries[I] := -1;
    if (GroupIndex < 0) or (LastKey <> Row.GroupKey) then
    begin
      Group.Key := Row.GroupKey;
      Group.Text := Row.GroupText;
      Group.FirstSource := I;
      Group.HeaderEntry := FEntries.Count;
      Group.Expanded := not Collapsible or IsExpanded(Group.Key);
      GroupIndex := FGroups.Add(Group);
      Add(vllGroup, HeaderHeight);
      LastKey := Row.GroupKey;
    end;
    FSourceGroups[I] := GroupIndex;
    if not Group.Expanded then Continue;
    FRowEntries[I] := FEntries.Count;
    Add(vllRow, Row.Height);
    Inc(FVisibleCount);
    if Row.DetailsHeight > 0 then Add(vllDetails, Row.DetailsHeight);
  end;
end;

function TVirtualListLayout.EntryAt(Y: Int64): Integer;
var
  Low, High, Mid: Integer;
  Entry: TVirtualListLayoutEntry;
begin
  Result := -1;
  if (Y < 0) or (Y >= FTotalHeight) then Exit;
  Low := 0;
  High := FEntries.Count - 1;
  while Low <= High do
  begin
    Mid := Low + (High - Low) div 2;
    Entry := FEntries[Mid];
    if Y < Entry.Top then High := Mid - 1
    else if Y >= Entry.Top + Entry.Height then Low := Mid + 1
    else Exit(Mid);
  end;
end;

function TVirtualListLayout.RowEntry(Source: Integer): Integer;
begin
  if (Source < 0) or (Source >= Length(FRowEntries)) then Exit(-1);
  Result := FRowEntries[Source];
end;

function TVirtualListLayout.SourceGroup(Source: Integer): Integer;
begin
  if (Source < 0) or (Source >= Length(FSourceGroups)) then Exit(-1);
  Result := FSourceGroups[Source];
end;

function TVirtualListLayout.FindGroup(const Key: string): Integer;
var I: Integer;
begin
  for I := 0 to FGroups.Count - 1 do
    if FGroups[I].Key = Key then Exit(I);
  Result := -1;
end;

end.
