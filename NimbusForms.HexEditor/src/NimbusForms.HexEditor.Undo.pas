unit NimbusForms.HexEditor.Undo;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  NimbusForms.HexEditor.DataSource;

type
  TEditKind = (ekOverwrite, ekInsert, ekDelete, ekReplace);

  TEditCommand = class
  private
    FKind: TEditKind;
    FOffset: Int64;
    FOldData: TBytes;
    FNewData: TBytes;
    FGroupId: Integer;
  public
    constructor Create(const AKind: TEditKind; const AOffset: Int64;
      const AOldData, ANewData: TBytes);
    property Kind: TEditKind read FKind;
    property Offset: Int64 read FOffset;
    property OldData: TBytes read FOldData;
    property NewData: TBytes read FNewData;
    // commands recorded between BeginGroup and EndGroup share a number (0: a single command)
    property GroupId: Integer read FGroupId write FGroupId;
  end;

  TUndoManager = class
  private
    FUndo: TObjectList<TEditCommand>;
    FRedo: TObjectList<TEditCommand>;
    FGroupDepth: Integer;
    FGroupCounter: Integer;
    FCurrentGroup: Integer;
    function GetCanUndo: Boolean;
    function GetCanRedo: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Push(const ACommand: TEditCommand);
    // Everything pushed between BeginGroup and the matching EndGroup is undone and redone as one step (calls can be nested).
    procedure BeginGroup;
    procedure EndGroup;
    function TopUndoGroup: Integer;
    function TopRedoGroup: Integer;
    function UndoCommands: TArray<TEditCommand>;
    function RedoCommands: TArray<TEditCommand>;
    procedure PushUndo(const ACommand: TEditCommand);
    procedure Restore(const AUndo, ARedo: TArray<TEditCommand>);
    function PopUndo: TEditCommand;
    function PopRedo: TEditCommand;
    procedure PushRedo(const ACommand: TEditCommand);
    procedure Clear;
    property CanUndo: Boolean read GetCanUndo;
    property CanRedo: Boolean read GetCanRedo;
  end;

implementation

constructor TEditCommand.Create(const AKind: TEditKind; const AOffset: Int64;
  const AOldData, ANewData: TBytes);
begin
  inherited Create;
  FKind := AKind;
  FOffset := AOffset;
  FOldData := Copy(AOldData, 0, Length(AOldData));
  FNewData := Copy(ANewData, 0, Length(ANewData));
end;

constructor TUndoManager.Create;
begin
  inherited Create;
  FUndo := TObjectList<TEditCommand>.Create(True);
  FRedo := TObjectList<TEditCommand>.Create(True);
end;

destructor TUndoManager.Destroy;
begin
  FUndo.Free;
  FRedo.Free;
  inherited Destroy;
end;

function TUndoManager.GetCanUndo: Boolean;
begin
  Result := FUndo.Count > 0;
end;

function TUndoManager.GetCanRedo: Boolean;
begin
  Result := FRedo.Count > 0;
end;

procedure TUndoManager.BeginGroup;
begin
  if FGroupDepth = 0 then
  begin
    Inc(FGroupCounter);
    FCurrentGroup := FGroupCounter;
  end;
  Inc(FGroupDepth);
end;

procedure TUndoManager.EndGroup;
begin
  if FGroupDepth > 0 then
    Dec(FGroupDepth);
end;

function TUndoManager.TopUndoGroup: Integer;
begin
  if FUndo.Count = 0 then
    Result := 0
  else
    Result := FUndo.Last.GroupId;
end;

function TUndoManager.TopRedoGroup: Integer;
begin
  if FRedo.Count = 0 then
    Result := 0
  else
    Result := FRedo.Last.GroupId;
end;

procedure TUndoManager.Push(const ACommand: TEditCommand);
begin
  if FGroupDepth > 0 then
    ACommand.GroupId := FCurrentGroup
  else
    ACommand.GroupId := 0;
  FUndo.Add(ACommand);
  FRedo.Clear;
end;

function TUndoManager.UndoCommands: TArray<TEditCommand>;
begin
  Result := FUndo.ToArray;
end;

function TUndoManager.RedoCommands: TArray<TEditCommand>;
begin
  Result := FRedo.ToArray;
end;

procedure TUndoManager.PushUndo(const ACommand: TEditCommand);
begin
  FUndo.Add(ACommand);
end;

procedure TUndoManager.Restore(const AUndo, ARedo: TArray<TEditCommand>);
var
  LUndo, LRedo, LOld: TObjectList<TEditCommand>;
  LCommand: TEditCommand;
begin
  LUndo := TObjectList<TEditCommand>.Create(True);
  LRedo := TObjectList<TEditCommand>.Create(True);
  try
    for LCommand in AUndo do
    begin
      LUndo.Add(TEditCommand.Create(LCommand.Kind, LCommand.Offset, LCommand.OldData, LCommand.NewData));
      LUndo.Last.GroupId := LCommand.GroupId;
    end;
    for LCommand in ARedo do
    begin
      LRedo.Add(TEditCommand.Create(LCommand.Kind, LCommand.Offset, LCommand.OldData, LCommand.NewData));
      LRedo.Last.GroupId := LCommand.GroupId;
    end;
    LOld := FUndo;
    FUndo := LUndo;
    LUndo := LOld;
    LOld := FRedo;
    FRedo := LRedo;
    LRedo := LOld;
  finally
    LRedo.Free;
    LUndo.Free;
  end;
end;

function TUndoManager.PopUndo: TEditCommand;
begin
  if FUndo.Count = 0 then
    Exit(nil);
  Result := FUndo.Extract(FUndo.Last);
end;

function TUndoManager.PopRedo: TEditCommand;
begin
  if FRedo.Count = 0 then
    Exit(nil);
  Result := FRedo.Extract(FRedo.Last);
end;

procedure TUndoManager.PushRedo(const ACommand: TEditCommand);
begin
  FRedo.Add(ACommand);
end;

procedure TUndoManager.Clear;
begin
  FUndo.Clear;
  FRedo.Clear;
end;

end.
