{
  SPDX-FileCopyrightText: 2026 Selahattin Erkoc
  SPDX-License-Identifier: MIT

  This file is part of NimbusForms.
  See LICENSE and THIRD-PARTY-NOTICES.md in the repository root.
}

unit NimbusForms.Controls.Accessibility;

interface

uses
  Winapi.Windows,
  Winapi.oleacc;

type
  INimbusAccessibleSource = interface
    ['{5D6B7C2A-3E41-4B8F-9A57-1C0F6E2D8B34}']
    function GetAccessibleName: string;
    function GetAccessibleValue: string;
    function GetAccessibleRole: Integer;
    function GetAccessibleState: Integer;
    function GetAccessibleDefaultAction: string;
    function DoAccessibleDefaultAction: Boolean;
  end;

  TNimbusAccessible = class(TInterfacedObject, IDispatch, IAccessible)
  private
    FInner: IAccessible;
    FSource: INimbusAccessibleSource;
    function IsSelf(const AChild: OleVariant): Boolean;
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
    constructor Create(const AInner: IAccessible; const ASource: INimbusAccessibleSource);
    procedure Detach;
    class function Obtain(const AHandle: HWND; const ASource: INimbusAccessibleSource): IAccessible;
  end;

implementation

uses
  System.Variants;

constructor TNimbusAccessible.Create(const AInner: IAccessible; const ASource: INimbusAccessibleSource);
begin
  inherited Create;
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
  Result := TNimbusAccessible.Create(LInner, ASource);
end;

procedure TNimbusAccessible.Detach;
begin
  FSource := nil;
end;

function TNimbusAccessible.IsSelf(const AChild: OleVariant): Boolean;
begin
  Result := (FSource <> nil) and (VarType(AChild) = varInteger) and (Integer(AChild) = CHILDID_SELF);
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
  Result := FInner.Get_accChildCount(pcountChildren);
end;

function TNimbusAccessible.Get_accChild(varChild: OleVariant; out ppdispChild: IDispatch): HResult;
begin
  Result := FInner.Get_accChild(varChild, ppdispChild);
end;

function TNimbusAccessible.Get_accName(varChild: OleVariant; out pszName: WideString): HResult;
var
  LName: string;
begin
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
begin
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
begin
  Result := FInner.Get_accDescription(varChild, pszDescription);
end;

function TNimbusAccessible.Get_accRole(varChild: OleVariant; out pvarRole: OleVariant): HResult;
var
  LRole: Integer;
begin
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
begin
  Result := FInner.Get_accState(varChild, pvarState);
  if Failed(Result) or not IsSelf(varChild) then Exit;
  LState := pvarState;
  if VarIsOrdinal(LState) then pvarState := Integer(LState) or FSource.GetAccessibleState;
end;

function TNimbusAccessible.Get_accHelp(varChild: OleVariant; out pszHelp: WideString): HResult;
begin
  Result := FInner.Get_accHelp(varChild, pszHelp);
end;

function TNimbusAccessible.Get_accHelpTopic(out pszHelpFile: WideString; varChild: OleVariant; out pidTopic: Integer): HResult;
begin
  Result := FInner.Get_accHelpTopic(pszHelpFile, varChild, pidTopic);
end;

function TNimbusAccessible.Get_accKeyboardShortcut(varChild: OleVariant; out pszKeyboardShortcut: WideString): HResult;
begin
  Result := FInner.Get_accKeyboardShortcut(varChild, pszKeyboardShortcut);
end;

function TNimbusAccessible.Get_accFocus(out pvarChild: OleVariant): HResult;
begin
  Result := FInner.Get_accFocus(pvarChild);
end;

function TNimbusAccessible.Get_accSelection(out pvarChildren: OleVariant): HResult;
begin
  Result := FInner.Get_accSelection(pvarChildren);
end;

function TNimbusAccessible.Get_accDefaultAction(varChild: OleVariant; out pszDefaultAction: WideString): HResult;
var
  LAction: string;
begin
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
begin
  Result := FInner.accSelect(flagsSelect, varChild);
end;

function TNimbusAccessible.accLocation(out pxLeft: Integer; out pyTop: Integer; out pcxWidth: Integer; out pcyHeight: Integer; varChild: OleVariant): HResult;
begin
  Result := FInner.accLocation(pxLeft, pyTop, pcxWidth, pcyHeight, varChild);
end;

function TNimbusAccessible.accNavigate(navDir: Integer; varStart: OleVariant; out pvarEndUpAt: OleVariant): HResult;
begin
  Result := FInner.accNavigate(navDir, varStart, pvarEndUpAt);
end;

function TNimbusAccessible.accHitTest(xLeft: Integer; yTop: Integer; out pvarChild: OleVariant): HResult;
begin
  Result := FInner.accHitTest(xLeft, yTop, pvarChild);
end;

function TNimbusAccessible.accDoDefaultAction(varChild: OleVariant): HResult;
begin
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
