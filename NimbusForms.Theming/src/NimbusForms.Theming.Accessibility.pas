{
  SPDX-FileCopyrightText: 2026 Selahattin Erkoc
  SPDX-License-Identifier: MIT

  This file is part of NimbusForms.
  See LICENSE and THIRD-PARTY-NOTICES.md in the repository root.
}

unit NimbusForms.Theming.Accessibility;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  Winapi.oleacc,
  System.Classes,
  System.Types,
  Vcl.Controls;

type
  INimbusAccessibleSource = interface
    ['{5D6B7C2A-3E41-4B8F-9A57-1C0F6E2D8B34}']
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
  end;

  TNimbusSimpleSource = class(TInterfacedObject, INimbusAccessibleSource)
  private
    FControl: TWinControl;
    FRole: Integer;
  public
    constructor Create(const AControl: TWinControl; const ARole: Integer);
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
  end;

  TNimbusAccessible = class(TInterfacedObject, IDispatch, IAccessible)
  private
    FInner: IAccessible;
    FSource: INimbusAccessibleSource;
    FHandle: HWND;
    function IsSelf(const AChild: OleVariant): Boolean;
    function IsChild(const AChild: OleVariant; out AIndex: Integer): Boolean;
    function HasChildren: Boolean;
    function GetTypeInfoCount(out Count: Integer): HResult; stdcall;
    function GetTypeInfo(Index, LocaleID: Integer; out TypeInfo): HResult; stdcall;
    function GetIDsOfNames(const IID: TGUID; Names: Pointer; NameCount, LocaleID: Integer; DispIDs: Pointer): HResult; stdcall;
    function Invoke(DispID: Integer; const IID: TGUID; LocaleID: Integer; Flags: Word; var Params; VarResult, ExcepInfo, ArgErr: Pointer): HResult; stdcall;
    function Get_accParent(out ppdispParent: IDispatch): HResult; stdcall;
    function Get_accChildCount(out pcountChildren: Integer): HResult; stdcall;
    function Get_accChild(varChild: OleVariant; out ppdispChild: IDispatch): HResult; stdcall;
    function Get_accName(varChild: OleVariant; out pszName: WideString): HResult; stdcall;
    function Get_accValue(varChild: OleVariant; out pszValue: WideString): HResult; stdcall;
    function Get_accDescription(varChild: OleVariant; out pszDescription: WideString): HResult; stdcall;
    function Get_accRole(varChild: OleVariant; out pvarRole: OleVariant): HResult; stdcall;
    function Get_accState(varChild: OleVariant; out pvarState: OleVariant): HResult; stdcall;
    function Get_accHelp(varChild: OleVariant; out pszHelp: WideString): HResult; stdcall;
    function Get_accHelpTopic(out pszHelpFile: WideString; varChild: OleVariant; out pidTopic: Integer): HResult; stdcall;
    function Get_accKeyboardShortcut(varChild: OleVariant; out pszKeyboardShortcut: WideString): HResult; stdcall;
    function Get_accFocus(out pvarChild: OleVariant): HResult; stdcall;
    function Get_accSelection(out pvarChildren: OleVariant): HResult; stdcall;
    function Get_accDefaultAction(varChild: OleVariant; out pszDefaultAction: WideString): HResult; stdcall;
    function accSelect(flagsSelect: Integer; varChild: OleVariant): HResult; stdcall;
    function accLocation(out pxLeft: Integer; out pyTop: Integer; out pcxWidth: Integer; out pcyHeight: Integer; varChild: OleVariant): HResult; stdcall;
    function accNavigate(navDir: Integer; varStart: OleVariant; out pvarEndUpAt: OleVariant): HResult; stdcall;
    function accHitTest(xLeft: Integer; yTop: Integer; out pvarChild: OleVariant): HResult; stdcall;
    function accDoDefaultAction(varChild: OleVariant): HResult; stdcall;
    function Set_accName(varChild: OleVariant; const pszName: WideString): HResult; stdcall;
    function Set_accValue(varChild: OleVariant; const pszValue: WideString): HResult; stdcall;
  public
    constructor Create(const AHandle: HWND; const AInner: IAccessible; const ASource: INimbusAccessibleSource);
    procedure Detach;
    class function Obtain(const AHandle: HWND; const ASource: INimbusAccessibleSource): IAccessible;
    class function Answer(const AControl: TWinControl; const ARole: Integer; var AAccessible: IAccessible; var AMessage: TMessage): Boolean;
    class procedure Release(var AAccessible: IAccessible);
  end;

implementation

uses
  System.Variants;

constructor TNimbusSimpleSource.Create(const AControl: TWinControl; const ARole: Integer);
begin
  inherited Create;
  FControl := AControl;
  FRole := ARole;
end;

function TNimbusSimpleSource.GetAccessibleName: string;
begin
  Result := GetShortHint(FControl.Hint);
end;

function TNimbusSimpleSource.GetAccessibleValue: string;
begin
  Result := '';
end;

function TNimbusSimpleSource.GetAccessibleRole: Integer;
begin
  Result := FRole;
end;

function TNimbusSimpleSource.GetAccessibleState: Integer;
begin
  Result := 0;
  if FControl.TabStop and FControl.Enabled then Result := STATE_SYSTEM_FOCUSABLE;
end;

function TNimbusSimpleSource.GetAccessibleDefaultAction: string;
begin
  Result := '';
end;

function TNimbusSimpleSource.DoAccessibleDefaultAction: Boolean;
begin
  Result := False;
end;

function TNimbusSimpleSource.GetAccessibleChildCount: Integer;
begin
  Result := 0;
end;

function TNimbusSimpleSource.GetAccessibleChildName(const AIndex: Integer): string;
begin
  Result := '';
end;

function TNimbusSimpleSource.GetAccessibleChildValue(const AIndex: Integer): string;
begin
  Result := '';
end;

function TNimbusSimpleSource.GetAccessibleChildRole(const AIndex: Integer): Integer;
begin
  Result := ROLE_SYSTEM_LISTITEM;
end;

function TNimbusSimpleSource.GetAccessibleChildState(const AIndex: Integer): Integer;
begin
  Result := 0;
end;

function TNimbusSimpleSource.GetAccessibleChildRect(const AIndex: Integer): TRect;
begin
  Result := TRect.Empty;
end;

function TNimbusSimpleSource.GetAccessibleChildDefaultAction(const AIndex: Integer): string;
begin
  Result := '';
end;

function TNimbusSimpleSource.DoAccessibleChildDefaultAction(const AIndex: Integer): Boolean;
begin
  Result := False;
end;

function TNimbusSimpleSource.GetAccessibleChildAt(const APoint: TPoint): Integer;
begin
  Result := -1;
end;

function TNimbusSimpleSource.GetAccessibleFocusedChild: Integer;
begin
  Result := -1;
end;

procedure TNimbusSimpleSource.SelectAccessibleChild(const AIndex: Integer);
begin
end;

constructor TNimbusAccessible.Create(const AHandle: HWND; const AInner: IAccessible; const ASource: INimbusAccessibleSource);
begin
  inherited Create;
  FHandle := AHandle;
  FInner := AInner;
  FSource := ASource;
end;

class function TNimbusAccessible.Obtain(const AHandle: HWND; const ASource: INimbusAccessibleSource): IAccessible;
var
  LRaw: Pointer;
  LInner: IAccessible;
begin
  Result := nil;
  LRaw := nil;
  if Failed(CreateStdAccessibleObject(AHandle, Longint(OBJID_CLIENT), IID_IAccessible, LRaw)) or (LRaw = nil) then Exit;
  Pointer(LInner) := LRaw;
  Result := TNimbusAccessible.Create(AHandle, LInner, ASource);
end;

class function TNimbusAccessible.Answer(const AControl: TWinControl; const ARole: Integer; var AAccessible: IAccessible; var AMessage: TMessage): Boolean;
begin
  Result := False;
  if (DWORD(AMessage.LParam) <> DWORD(OBJID_CLIENT)) or (csDesigning in AControl.ComponentState) or not AControl.HandleAllocated then Exit;
  if AAccessible = nil then AAccessible := Obtain(AControl.Handle, TNimbusSimpleSource.Create(AControl, ARole));
  if AAccessible = nil then Exit;
  AMessage.Result := LresultFromObject(IID_IAccessible, AMessage.WParam, AAccessible);
  Result := True;
end;

class procedure TNimbusAccessible.Release(var AAccessible: IAccessible);
begin
  if AAccessible <> nil then (AAccessible as TNimbusAccessible).Detach;
  AAccessible := nil;
end;

procedure TNimbusAccessible.Detach;

begin
  FSource := nil;
end;

function TNimbusAccessible.IsSelf(const AChild: OleVariant): Boolean;
begin
  Result := (FSource <> nil) and (VarType(AChild) = varInteger) and (Integer(AChild) = CHILDID_SELF);
end;

function TNimbusAccessible.IsChild(const AChild: OleVariant; out AIndex: Integer): Boolean;
begin
  AIndex := -1;
  Result := False;
  if (FSource = nil) or (VarType(AChild) <> varInteger) then Exit;
  AIndex := Integer(AChild) - 1;
  Result := (AIndex >= 0) and (AIndex < FSource.GetAccessibleChildCount);
end;

function TNimbusAccessible.HasChildren: Boolean;
begin
  Result := (FSource <> nil) and (FSource.GetAccessibleChildCount > 0);
end;

function TNimbusAccessible.GetTypeInfoCount(out Count: Integer): HResult;
begin
  Result := (FInner as IDispatch).GetTypeInfoCount(Count);
end;

function TNimbusAccessible.GetTypeInfo(Index, LocaleID: Integer; out TypeInfo): HResult;
begin
  Result := (FInner as IDispatch).GetTypeInfo(Index, LocaleID, TypeInfo);
end;

function TNimbusAccessible.GetIDsOfNames(const IID: TGUID; Names: Pointer; NameCount, LocaleID: Integer; DispIDs: Pointer): HResult;
begin
  Result := (FInner as IDispatch).GetIDsOfNames(IID, Names, NameCount, LocaleID, DispIDs);
end;

function TNimbusAccessible.Invoke(DispID: Integer; const IID: TGUID; LocaleID: Integer; Flags: Word; var Params; VarResult, ExcepInfo, ArgErr: Pointer): HResult;
begin
  Result := (FInner as IDispatch).Invoke(DispID, IID, LocaleID, Flags, Params, VarResult, ExcepInfo, ArgErr);
end;

function TNimbusAccessible.Get_accParent(out ppdispParent: IDispatch): HResult;
begin
  Result := FInner.Get_accParent(ppdispParent);
end;

function TNimbusAccessible.Get_accChildCount(out pcountChildren: Integer): HResult;
begin
  if HasChildren then
  begin
    pcountChildren := FSource.GetAccessibleChildCount;
    Exit(S_OK);
  end;
  Result := FInner.Get_accChildCount(pcountChildren);
end;

function TNimbusAccessible.Get_accChild(varChild: OleVariant; out ppdispChild: IDispatch): HResult;
var
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    ppdispChild := nil;
    Exit(S_FALSE);
  end;
  Result := FInner.Get_accChild(varChild, ppdispChild);
end;

function TNimbusAccessible.Get_accName(varChild: OleVariant; out pszName: WideString): HResult;
var
  LName: string;
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    LName := FSource.GetAccessibleChildName(LIndex);
    pszName := LName;
    if LName = '' then Exit(S_FALSE);
    Exit(S_OK);
  end;
  if IsSelf(varChild) then
  begin
    LName := FSource.GetAccessibleName;
    if LName <> '' then
    begin
      pszName := LName;
      Exit(S_OK);
    end;
  end;
  Result := FInner.Get_accName(varChild, pszName);
end;

function TNimbusAccessible.Get_accValue(varChild: OleVariant; out pszValue: WideString): HResult;
var
  LValue: string;
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    LValue := FSource.GetAccessibleChildValue(LIndex);
    pszValue := LValue;
    if LValue = '' then Exit(S_FALSE);
    Exit(S_OK);
  end;
  if IsSelf(varChild) then
  begin
    LValue := FSource.GetAccessibleValue;
    if LValue <> '' then
    begin
      pszValue := LValue;
      Exit(S_OK);
    end;
  end;
  Result := FInner.Get_accValue(varChild, pszValue);
end;

function TNimbusAccessible.Get_accDescription(varChild: OleVariant; out pszDescription: WideString): HResult;
var
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    pszDescription := '';
    Exit(S_FALSE);
  end;
  Result := FInner.Get_accDescription(varChild, pszDescription);
end;

function TNimbusAccessible.Get_accRole(varChild: OleVariant; out pvarRole: OleVariant): HResult;
var
  LRole, LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    pvarRole := FSource.GetAccessibleChildRole(LIndex);
    Exit(S_OK);
  end;
  if IsSelf(varChild) then
  begin
    LRole := FSource.GetAccessibleRole;
    if LRole >= 0 then
    begin
      pvarRole := LRole;
      Exit(S_OK);
    end;
  end;
  Result := FInner.Get_accRole(varChild, pvarRole);
end;

function TNimbusAccessible.Get_accState(varChild: OleVariant; out pvarState: OleVariant): HResult;
var
  LState: OleVariant;
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    pvarState := FSource.GetAccessibleChildState(LIndex);
    Exit(S_OK);
  end;
  Result := FInner.Get_accState(varChild, pvarState);
  if Failed(Result) or not IsSelf(varChild) then Exit;
  LState := pvarState;
  if VarIsOrdinal(LState) then pvarState := Integer(LState) or FSource.GetAccessibleState;
end;

function TNimbusAccessible.Get_accHelp(varChild: OleVariant; out pszHelp: WideString): HResult;
var
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    pszHelp := '';
    Exit(S_FALSE);
  end;
  Result := FInner.Get_accHelp(varChild, pszHelp);
end;

function TNimbusAccessible.Get_accHelpTopic(out pszHelpFile: WideString; varChild: OleVariant; out pidTopic: Integer): HResult;
var
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then Exit(S_FALSE);
  Result := FInner.Get_accHelpTopic(pszHelpFile, varChild, pidTopic);
end;

function TNimbusAccessible.Get_accKeyboardShortcut(varChild: OleVariant; out pszKeyboardShortcut: WideString): HResult;
var
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    pszKeyboardShortcut := '';
    Exit(S_FALSE);
  end;
  Result := FInner.Get_accKeyboardShortcut(varChild, pszKeyboardShortcut);
end;

function TNimbusAccessible.Get_accFocus(out pvarChild: OleVariant): HResult;
var
  LIndex: Integer;
begin
  Result := FInner.Get_accFocus(pvarChild);
  if Failed(Result) or not HasChildren then Exit;
  if (VarType(pvarChild) = varInteger) and (Integer(pvarChild) = CHILDID_SELF) then
  begin
    LIndex := FSource.GetAccessibleFocusedChild;
    if LIndex >= 0 then pvarChild := LIndex + 1;
  end;
end;

function TNimbusAccessible.Get_accSelection(out pvarChildren: OleVariant): HResult;
var
  LIndex: Integer;
begin
  if HasChildren then
  begin
    LIndex := FSource.GetAccessibleFocusedChild;
    if (LIndex >= 0) and ((FSource.GetAccessibleChildState(LIndex) and STATE_SYSTEM_SELECTED) <> 0) then pvarChildren := LIndex + 1
    else pvarChildren := Unassigned;
    Exit(S_OK);
  end;
  Result := FInner.Get_accSelection(pvarChildren);
end;

function TNimbusAccessible.Get_accDefaultAction(varChild: OleVariant; out pszDefaultAction: WideString): HResult;
var
  LAction: string;
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    LAction := FSource.GetAccessibleChildDefaultAction(LIndex);
    pszDefaultAction := LAction;
    if LAction = '' then Exit(S_FALSE);
    Exit(S_OK);
  end;
  if IsSelf(varChild) then
  begin
    LAction := FSource.GetAccessibleDefaultAction;
    if LAction <> '' then
    begin
      pszDefaultAction := LAction;
      Exit(S_OK);
    end;
  end;
  Result := FInner.Get_accDefaultAction(varChild, pszDefaultAction);
end;

function TNimbusAccessible.accSelect(flagsSelect: Integer; varChild: OleVariant): HResult;
var
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    if (flagsSelect and (SELFLAG_TAKESELECTION or SELFLAG_TAKEFOCUS)) <> 0 then FSource.SelectAccessibleChild(LIndex);
    Exit(S_OK);
  end;
  Result := FInner.accSelect(flagsSelect, varChild);
end;

function TNimbusAccessible.accLocation(out pxLeft: Integer; out pyTop: Integer; out pcxWidth: Integer; out pcyHeight: Integer; varChild: OleVariant): HResult;
var
  LIndex: Integer;
  LRect: TRect;
  LPoint: TPoint;
begin
  if IsChild(varChild, LIndex) then
  begin
    LRect := FSource.GetAccessibleChildRect(LIndex);
    if LRect.IsEmpty then Exit(S_FALSE);
    LPoint := LRect.TopLeft;
    ClientToScreen(FHandle, LPoint);
    pxLeft := LPoint.X;
    pyTop := LPoint.Y;
    pcxWidth := LRect.Width;
    pcyHeight := LRect.Height;
    Exit(S_OK);
  end;
  Result := FInner.accLocation(pxLeft, pyTop, pcxWidth, pcyHeight, varChild);
end;

function TNimbusAccessible.accNavigate(navDir: Integer; varStart: OleVariant; out pvarEndUpAt: OleVariant): HResult;
var
  LIndex, LCount, LTarget: Integer;
begin
  if not HasChildren then Exit(FInner.accNavigate(navDir, varStart, pvarEndUpAt));
  LCount := FSource.GetAccessibleChildCount;
  LTarget := -1;
  if IsSelf(varStart) then
  begin
    case navDir of
      NAVDIR_FIRSTCHILD: LTarget := 0;
      NAVDIR_LASTCHILD: LTarget := LCount - 1;
    else
      Exit(FInner.accNavigate(navDir, varStart, pvarEndUpAt));
    end;
  end
  else if IsChild(varStart, LIndex) then
  begin
    case navDir of
      NAVDIR_NEXT, NAVDIR_DOWN, NAVDIR_RIGHT: LTarget := LIndex + 1;
      NAVDIR_PREVIOUS, NAVDIR_UP, NAVDIR_LEFT: LTarget := LIndex - 1;
    end;
  end
  else
    Exit(FInner.accNavigate(navDir, varStart, pvarEndUpAt));
  if (LTarget >= 0) and (LTarget < LCount) then
  begin
    pvarEndUpAt := LTarget + 1;
    Exit(S_OK);
  end;
  pvarEndUpAt := Unassigned;
  Result := S_FALSE;
end;

function TNimbusAccessible.accHitTest(xLeft: Integer; yTop: Integer; out pvarChild: OleVariant): HResult;
var
  LPoint: TPoint;
  LIndex: Integer;
begin
  if HasChildren then
  begin
    LPoint := Point(xLeft, yTop);
    ScreenToClient(FHandle, LPoint);
    LIndex := FSource.GetAccessibleChildAt(LPoint);
    if LIndex >= 0 then
    begin
      pvarChild := LIndex + 1;
      Exit(S_OK);
    end;
  end;
  Result := FInner.accHitTest(xLeft, yTop, pvarChild);
end;

function TNimbusAccessible.accDoDefaultAction(varChild: OleVariant): HResult;
var
  LIndex: Integer;
begin
  if IsChild(varChild, LIndex) then
  begin
    if FSource.DoAccessibleChildDefaultAction(LIndex) then Exit(S_OK);
    Exit(S_FALSE);
  end;
  if IsSelf(varChild) and FSource.DoAccessibleDefaultAction then Exit(S_OK);
  Result := FInner.accDoDefaultAction(varChild);
end;

function TNimbusAccessible.Set_accName(varChild: OleVariant; const pszName: WideString): HResult;
begin
  Result := FInner.Set_accName(varChild, pszName);
end;

function TNimbusAccessible.Set_accValue(varChild: OleVariant; const pszValue: WideString): HResult;
begin
  Result := FInner.Set_accValue(varChild, pszValue);
end;

end.
