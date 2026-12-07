# Hex editor options

`TThemedHexEditor` keeps hexadecimal display, byte navigation, selection, editing,
clipboard formats and undo/redo as its defaults. The options below are local to
each editor. The HexEditor Workspace demo exposes them through its View and
Search menus.

## Data display

Set `Editor.Options.DataFormat`; the editor refreshes its layout automatically.

| Value | Display |
| --- | --- |
| `hdfHex` | Two hexadecimal digits per byte, the default. |
| `hdfHexII` | Blank for `00`, `##` for `FF`, `.A` for printable ASCII `A`, hexadecimal for other bytes. |
| `hdfBinary` | Eight binary digits per byte. |
| `hdfDecimal` | Unsigned decimal bytes from 0 to 255. |
| `hdfFloat32` | IEEE 754 Single values in groups of four bytes. |
| `hdfFloat64` | IEEE 754 Double values in groups of eight bytes. |

`DisplayBigEndian` selects the byte order for float display; the default is little
endian. Float groups start at the beginning of each row. An incomplete group at a
row or file boundary displays `-`. `NaN`, `Inf` and `-Inf` have explicit labels.
Choose a multiple of four or eight for `BytesPerRow` to display complete groups.

These are display options: cursor positions, selection, hit testing, bookmarks,
copying raw bytes, hexadecimal keyboard input and undo remain byte based. The
text column remains available in every display mode. Switch back to `hdfHex` for
the original two-digit view and nibble caret.

## Byte color rules

`Options.ColorRules` holds ordered byte rules. The first matching rule wins. A
rule matches an inclusive byte-value range after applying `Mask`, optionally
restricted to `[StartOffset, EndOffset)`. `EndOffset = -1` means no upper limit.
Use `UseBackground` and `UseForeground` to choose which colors it supplies.

```pascal
var Rule: THexByteColorRule;
begin
  Rule := Editor.Options.ColorRules.Add;
  Rule.Minimum := $00;
  Rule.Maximum := $1F;
  Rule.Background := $FF304860;
  Rule.UseBackground := True;
  Rule.Apply;
end;
```

Call `Rule.Apply` after changing its fields. Adding, removing or clearing rules
also refreshes the editor. Rules affect both data and text columns. Selection,
search matches, modified bytes and hover highlighting retain priority. Existing
offset color ranges remain available. No custom rules are installed by default.

## Custom character tables

`SetCustomTextTable(Name, Table)` accepts a copied array of exactly 256 strings,
indexed by byte value. Entries may contain up to 16 printable UTF-16 code units;
an empty entry displays a dot. Mappings apply to all bytes, including values
below 128. Cell widths grow to accommodate the longest entry.

`HexTextTableFromText` imports UTF-8 table text with one `HH=text` mapping per
line. Empty lines and lines beginning with `#` or `;` are ignored. Duplicate byte
keys and invalid byte keys are rejected; unspecified bytes have empty entries.

```text
00=Z
41=X
80=alpha
```

Single-character input in the text column writes the uniquely mapped byte.
Unmapped or ambiguous input is ignored. Text copy/export uses the table. Pasting
text in that column uses the longest matching entry and rejects unmapped or
ambiguous text before editing. Raw byte clipboard data retains priority.
`HexTableEncode` and `HexTableDecode` expose these conversions separately.

Set `TextColumnEncoding := 'ASCII'` or select a built-in encoding to leave the
custom table. The custom display table does not replace `EncodingName`, which
continues to control the existing text search codecs.

## Numeric search and alignment

The native search provider accepts `hsmNumericRange`. Set `NumericType`,
`MinimumValue`, `MaximumValue` and `BigEndian` on `THexSearchQuery`.

Supported types are signed and unsigned 8-, 16-, 24-, 32-, 48- and 64-bit integers,
plus `hntFloat32` and `hntFloat64`. Bounds are inclusive and use strings so that
UInt64 endpoints retain their full precision. Floating-point bounds use a decimal
point independent of the Windows locale. Non-finite float values are excluded
from range results. Invalid bounds and reversed ranges raise an argument error.

```pascal
var Query: THexSearchQuery;
    Matches: TObjectList<THexSearchMatch>;
begin
  Query := THexSearchQuery.Create;
  try
    Query.Mode := hsmNumericRange;
    Query.NumericType := hntInt24;
    Query.MinimumValue := '-100';
    Query.MaximumValue := '100';
    Query.Alignment := 3;
    Matches := Editor.SearchWithProvider('Native', Query);
    try
      Editor.SetAdvancedSearchMatches(Matches);
    finally
      Matches.Free;
    end;
  finally
    Query.Free;
  end;
end;
```

For native text, hex, pattern, approximate and numeric searches, `Alignment`
defaults to 1. Matches must satisfy `Offset mod Alignment = AlignmentOffset`.
The remainder defaults to 0 and must be smaller than the positive alignment.
Offsets are absolute document offsets; `StartOffset` is inclusive and `EndOffset`
is exclusive, with -1 meaning the document end. Alignment is applied before
`MaxResults`. Searches handle values spanning internal read blocks.

## Inspector types

`Inspector.Options.ExtendedIntegers := True` adds Int24, UInt24, Int48 and UInt48
rows to `TThemedHexInspector`. `Editor.InspectorOptions.ExtendedIntegers` does the
same for `Editor.InspectSelection`. These rows are disabled by default, preserving
the original inspector rows and order. The inspector scrolls with the mouse wheel
when additional rows exceed its height.

Register numeric aliases with `Options.RegisterNumber(Name, NumericType)` or
custom formatters with `Options.RegisterType(Name, ByteCount, Formatter)`:

```pascal
Inspector.Options.RegisterType('RGB', 3,
  function(const Bytes: TBytes; const BigEndian: Boolean): string
  begin
    Result := Format('#%.2x%.2x%.2x', [Bytes[0], Bytes[1], Bytes[2]]);
  end);
```

The formatter receives a copy of the bytes in file order and the selected byte
order flag. It runs only when the complete value is available; otherwise its row
shows `-`. Byte counts range from 1 to 65536. Duplicate custom type names are
rejected. `RemoveType` and `ClearTypes` remove registrations. Keep custom
formatters free of changes to the inspector or its registrations while running.

Display modes, custom rules/tables and inspector registrations are runtime
configuration. Applications reapply them after creating an editor; the existing
version 1 session/project formats retain their original fields.

## Feature checks

`test/HexBatch1Checks.pas` is part of `test/HexFeatureTests.pas`. It covers numeric
boundaries, byte order, block boundaries, alignment, custom tables, inspector
formatters, renderer output and unchanged editing/undo across display modes.

```powershell
./NimbusForms.HexEditor/test/build_features.ps1
./NimbusForms.HexEditor/test/build_features.ps1 -Platform Win64
```
