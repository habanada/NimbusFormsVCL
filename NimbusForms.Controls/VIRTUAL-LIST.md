# Collapsible virtual-list groups

In table mode, set `ShowGroupHeaders=True` and `AllowGroupCollapse=True` to enable collapsible groups. The default for `AllowGroupCollapse` is false, preserving passive group headers for existing applications.

Supply a stable identifier through `OnGetGroupKey`. Use `OnGetGroupText` for the display caption, including a count if needed. Rows belonging to a group should be contiguous. Keys are case sensitive and should not contain changing counts, row indices or temporary display values. Without a key callback, the display text serves as the key. For asynchronous providers, keys must remain available for unloaded rows too, for example from an index-based metadata table.

```pascal
procedure TForm1.GroupKey(Sender: TObject; ARowIndex: Integer;
  const AItem: TThemedVirtualListItemData; var AText: string);
begin
  AText := SourceGroupIds[ARowIndex];
end;
```

Click a header to toggle it. Up/Down, Home/End and Page Up/Page Down navigate visible headers and enabled rows. Left collapses the current group and focuses its header. Right expands a focused header, then enters its first enabled row on another press. Enter or Space toggles a focused header. Ctrl and Shift selection gestures on rows continue to work and skip collapsed rows.

## Programmatic control

- `SetGroupExpanded(Key, Expanded)` and `ToggleGroup(Key)` change one group.
- `IsGroupExpanded(Key)` returns its remembered expansion state.
- `CollapseAllGroups` and `ExpandAllGroups` set the default for current and subsequently arriving groups.
- `ResetGroupState` clears remembered states and expands all groups. Call it when starting an unrelated data session.
- `OnGroupExpandedChanged` reports changes. An empty key denotes a bulk operation.
- `IsItemVisible(Index)` reports whether a source row is outside collapsed groups, independently of viewport scrolling.
- `VisibleItemCount` counts those source rows. `ItemCount` and source indices remain unchanged.
- `GroupKeyAtPos(Point)` returns the key of a header at client coordinates, or an empty string for data rows and empty space. It also works for passive headers when collapsing is disabled.
- `FocusedGroupKey` exposes the focused header for keyboard context menus. A header can have file or folder actions even when its child rows are collapsed and unselected. Applications should capture context when the popup is invoked and keep it separate from row selection.

Collapsing a group cancels cell editing and removes hidden rows from selection. Check states and expanded row-detail states are retained. Programmatic selection of a collapsed row is ignored; expand its group first. `MakeVisible`, `ScrollTo` and `TopIndex` scroll to the header when their source row is collapsed, without implicitly expanding it.

Expansion state survives `RefreshData`, changing captions, item-count updates and temporarily empty filtered data. Turning grouping or collapsing off shows the rows without discarding the remembered state. Call `RefreshData` or `RefreshItem` after changing grouping metadata or custom row heights.

## Layout and tests

Grouped tables share a cached layout for headers, source rows and expanded details. It supplies scrolling, drawing, hit testing and navigation, using Int64 pixel offsets internally and binary lookup for viewport entries. Rebuilding the layout walks the source metadata once; subsequent scroll and paint operations visit visible entries. Existing non-grouped lists keep their layout path.

`NimbusForms.Controls/tests/NimbusVirtualListTests.dproj` provides a console runner for layout boundaries, variable row/detail heights, state retention, large offsets, mouse/keyboard interaction, selection pruning and reaching final rows after collapsing groups. Build Win64 Debug and Release and run the resulting `NimbusVirtualListTests.exe` from `NimbusForms.Controls/build/virtual-list-tests/Win64/<Config>`.
