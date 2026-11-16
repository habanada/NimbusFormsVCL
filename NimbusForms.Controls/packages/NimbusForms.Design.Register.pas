{
  SPDX-FileCopyrightText: 2026 Selahattin Erkoc
  SPDX-License-Identifier: MIT

  This file is part of NimbusForms.
  See LICENSE and THIRD-PARTY-NOTICES.md in the repository root.
}

unit NimbusForms.Design.Register;

interface

procedure Register;

implementation

uses System.Classes, System.TypInfo, System.Rtti, DesignIntf, DesignEditors, ColnEdit,
  NimbusForms.Controls.ThemeManager, NimbusForms.Theming.Presets,
  NimbusForms.Controls.LogViewer,
  NimbusForms.Controls.NotificationBar,
  NimbusForms.Controls.Chart,
  NimbusForms.Controls.FinancialBusinessChart,
  NimbusForms.Controls.Sparkline,
  NimbusForms.Controls.MicroChart,
  NimbusForms.Controls.DashboardWidgets,
  NimbusForms.Controls.Button,
  NimbusForms.Controls.ToolButton,
  NimbusForms.Controls.ToolBar,
  NimbusForms.Controls.MenuBar,
  NimbusForms.Controls.IdeStatusBar,
  NimbusForms.Controls.TagInput,
  NimbusForms.Controls.StepIndicator,
  NimbusForms.Controls.Avatar,
  NimbusForms.Controls.BadgeLabel,
  NimbusForms.Controls.SplitContainer,
  NimbusForms.Controls.Splitter,
  NimbusForms.Controls.SplitButton,
  NimbusForms.Controls.Panel,
  NimbusForms.Controls.CheckBox,
  NimbusForms.Controls.ToggleBox,
  NimbusForms.Controls.ThemedLabel,
  NimbusForms.Controls.StyledLabel,
  NimbusForms.Controls.RadioButton,
  NimbusForms.Controls.ProgressBar,
  NimbusForms.Controls.RichEdit,
  NimbusForms.Controls.ComboBox,
  NimbusForms.Controls.ListBox,
  NimbusForms.Controls.VirtualList,
  NimbusForms.Controls.PropertyGrid,
  NimbusForms.Controls.GroupBox,
  NimbusForms.Controls.TrackBar,
  NimbusForms.Controls.Separator,
  NimbusForms.Controls.TextBox,
  NimbusForms.Controls.NumericUpDown,
  NimbusForms.Controls.RangeTrackBar,
  NimbusForms.Controls.HScrollBar,
  NimbusForms.Controls.VScrollBar,
  NimbusForms.Controls.IDEScrollBar,
  NimbusForms.Controls.CodeEditor,
  NimbusForms.Controls.Dropdown,
  NimbusForms.Controls.Rating,
  NimbusForms.Controls.TabControl,
  NimbusForms.Controls.TreeView,
  NimbusForms.Controls.DatePicker,
  NimbusForms.Controls.DateRange,
  NimbusForms.Controls.IdeColorPicker,
  NimbusForms.Controls.IdeDateRange,
  NimbusForms.Controls.ToolTip,
  NimbusForms.Menus.PopupMenu,
  NimbusForms.Grid.View,
  NimbusForms.HexEditor.Control,
  NimbusForms.Controls.BreadcrumbBar,
  NimbusForms.HexEditor.InspectorControl,
  NimbusForms.HexEditor.BookmarkList;

type
  TThemeNameProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

type
  TNimbusCollectionEditor = class(TComponentEditor)
  private
    function CollectionProperties: TArray<TRttiProperty>;
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
    procedure Edit; override;
  end;

function TNimbusCollectionEditor.CollectionProperties: TArray<TRttiProperty>;
var
  LContext: TRttiContext;
  LProp: TRttiProperty;
  LList: TArray<TRttiProperty>;
begin
  LList := nil;
  for LProp in LContext.GetType(Component.ClassType).GetProperties do
    if (LProp.Visibility = mvPublished) and LProp.PropertyType.IsInstance and
      LProp.PropertyType.AsInstance.MetaclassType.InheritsFrom(TCollection) then
      LList := LList + [LProp];
  Result := LList;
end;

function TNimbusCollectionEditor.GetVerbCount: Integer;
begin
  Result := Length(CollectionProperties);
end;

function TNimbusCollectionEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Edit ' + CollectionProperties[Index].Name + '...';
end;

procedure TNimbusCollectionEditor.ExecuteVerb(Index: Integer);
var
  LProp: TRttiProperty;
begin
  LProp := CollectionProperties[Index];
  ShowCollectionEditor(Designer, Component, TCollection(LProp.GetValue(Component).AsObject), LProp.Name);
end;

procedure TNimbusCollectionEditor.Edit;
begin
  if GetVerbCount > 0 then ExecuteVerb(0);
end;

function TThemeNameProperty.GetAttributes: TPropertyAttributes;
begin Result := [paValueList, paSortList, paMultiSelect]; end;

procedure TThemeNameProperty.GetValues(Proc: TGetStrProc);
var Name: string;
begin for Name in TThemePresets.GetNames do Proc(Name); end;

procedure Register;
begin
  RegisterPropertyEditor(TypeInfo(string), TThemedThemeManager, 'ThemeName', TThemeNameProperty);
  RegisterComponentEditor(TThemedMenuBar, TNimbusCollectionEditor);
  RegisterComponentEditor(TThemedIdeStatusBar, TNimbusCollectionEditor);
  RegisterComponentEditor(TThemedStepIndicator, TNimbusCollectionEditor);
  RegisterComponentEditor(TThemedDropdown, TNimbusCollectionEditor);
  RegisterComponentEditor(TThemedBreadcrumbBar, TNimbusCollectionEditor);
  RegisterComponentEditor(TThemedIDEScrollBar, TNimbusCollectionEditor);
  RegisterComponentEditor(TThemedAvatar, TNimbusCollectionEditor);
  RegisterComponentEditor(TThemedVirtualList, TNimbusCollectionEditor);
  RegisterComponentEditor(TThemedIdeNotificationBar, TNimbusCollectionEditor);
  RegisterComponents('NimbusForms', [TThemedThemeManager, TThemedIdeNotificationBar, TThemedButton, TThemedToolButton, TThemedToolBar, TThemedMenuBar, TThemedIdeStatusBar, TThemedTagInput, TThemedStepIndicator, TThemedAvatar, TThemedBadgeLabel, TThemedSplitContainer, TThemedSplitter, TThemedSplitButton, TThemedPanel, TThemedCheckBox, TThemedToggleBox, TThemedLabel, TThemedStyledLabel, TThemedRadioButton, TThemedProgressBar, TThemedComboBox, TThemedListBox, TThemedVirtualList, TThemedGroupBox, TThemedTrackBar, TThemedSeparator, TThemedTextBox, TThemedNumericUpDown, TThemedRangeTrackBar, TThemedHScrollBar, TThemedVScrollBar, TThemedIDEScrollBar, TThemedDropdown, TThemedRatingControl, TThemedTabControl, TThemedTreeView, TThemedDatePicker, TThemedDateRangePicker, TThemedIdeColorPicker, TThemedIdeDateRangePicker, TThemedToolTip, TThemedPopupMenu, TThemedToolBarSpacer, TThemedBreadcrumbBar, TThemedIdeColorPickerButton]);
  RegisterComponents('NimbusForms Editors', [TThemedLogViewer, TThemedRichEdit, TThemedPropertyGrid, TThemedCodeEditor, TThemedGridView, TThemedHexEditor, TThemedHexInspector, TThemedHexBookmarkList]);
  RegisterComponents('NimbusForms Charts', [TThemedChart, TThemedFinancialBusinessChart, TThemedSparkline, TThemedMicroChart, TThemedKpiTile, TThemedDeltaTile, TThemedProgressMeter, TThemedSegmentMeter, TThemedStatusMatrix, TThemedTrendArrow, TThemedComparisonBars, TThemedRadialScore, TThemedActivityDots, TThemedCapacityBars]);
end;

end.
