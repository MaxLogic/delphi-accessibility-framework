unit MaxLogic.Accessibility.AgentBridge.DBGrid;

interface

uses
  Data.DB, Vcl.DBGrids;

type
  TDBGridFieldMaskPolicy = function(aGrid: TCustomDBGrid; aColumn: TColumn; aField: TField): Boolean;

  TAccessibilityDBGridBridge = record
  public
    class procedure RegisterFieldMaskPolicy(aPolicy: TDBGridFieldMaskPolicy); static;
  end;

implementation

uses
  System.Classes, System.SysUtils,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Scanner;

type
  TDBGridBridgeAccess = class(TCustomDBGrid);

var
  gFieldMaskPolicy: TDBGridFieldMaskPolicy;

procedure AppendSanitizedTabField(aBuilder: TStringBuilder; const aText: string);
var
  lChar: PChar;
  lEnd: PChar;
  lRunStart: PChar;
begin
  if aText = '' then
  begin
    Exit;
  end;

  lChar := PChar(aText);
  lEnd := lChar + Length(aText);
  lRunStart := lChar;
  while lChar < lEnd do
  begin
    if (lChar^ = #13) or (lChar^ = #10) or (lChar^ = #9) then
    begin
      if lChar > lRunStart then
      begin
        aBuilder.Append(lRunStart, 0, lChar - lRunStart);
      end;
      aBuilder.Append(' ');
      if (lChar^ = #13) and ((lChar + 1) < lEnd) and ((lChar + 1)^ = #10) then
      begin
        Inc(lChar);
      end;
      Inc(lChar);
      lRunStart := lChar;
    end else begin
      Inc(lChar);
    end;
  end;
  if lChar > lRunStart then
  begin
    aBuilder.Append(lRunStart, 0, lChar - lRunStart);
  end;
end;

procedure AppendTabRow(aBuilder: TStringBuilder; const aFields: TArray<string>);
var
  i: Integer;
begin
  for i := 0 to High(aFields) do
  begin
    if i > 0 then
    begin
      aBuilder.Append(#9);
    end;
    AppendSanitizedTabField(aBuilder, aFields[i]);
  end;
end;

function IsProtectedDBGridField(aGrid: TCustomDBGrid; aGridMasked: Boolean; aColumn: TColumn;
  aField: TField): Boolean;
begin
  if aGridMasked then
  begin
    Exit(True);
  end;

  if (aField <> nil) and (aField.EditMask <> '') then
  begin
    Exit(True);
  end;

  Result := Assigned(gFieldMaskPolicy) and gFieldMaskPolicy(aGrid, aColumn, aField);
end;

function ReadDBGridSnapshot(aControl: TObject; aIncludeMaskedText: Boolean;
  out aSnapshot: TAgentBridgeGridSnapshot): Boolean;
var
  c: Integer;
  i: Integer;
  lAllowMasked: Boolean;
  lBuilder: TStringBuilder;
  lCellText: string;
  lCol: TColumn;
  lColCount: Integer;
  lDataLink: TGridDataLink;
  lDataSet: TDataSet;
  lField: TField;
  lFields: TArray<TField>;
  lGrid: TCustomDBGrid;
  lGridAccess: TDBGridBridgeAccess;
  lGridMasked: Boolean;
  lMaskedCols: TArray<Boolean>;
  lOldActive: Integer;
  lRow: Integer;
  lRowCount: Integer;
  lTitle: string;
  lVisibleCols: TArray<TColumn>;
begin
  Result := False;
  if not (aControl is TCustomDBGrid) then
  begin
    aSnapshot := Default(TAgentBridgeGridSnapshot);
    Exit;
  end;

  aSnapshot := Default(TAgentBridgeGridSnapshot);
  lGrid := TCustomDBGrid(aControl);
  lGridAccess := TDBGridBridgeAccess(lGrid);
  aSnapshot.CurrentRow := -1;
  lAllowMasked := TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText);
  lGridMasked := TAccessibilityEditProtection.IsMasked(lGrid);

  lColCount := 0;
  SetLength(lVisibleCols, lGridAccess.Columns.Count);
  for i := 0 to Pred(lGridAccess.Columns.Count) do
  begin
    lCol := lGridAccess.Columns[i];
    if lCol.Visible then
    begin
      lVisibleCols[lColCount] := lCol;
      Inc(lColCount);
    end;
  end;

  SetLength(aSnapshot.Columns, lColCount);
  SetLength(lFields, lColCount);
  SetLength(lMaskedCols, lColCount);
  for c := 0 to Pred(lColCount) do
  begin
    lCol := lVisibleCols[c];
    lField := lCol.Field;
    lFields[c] := lField;
    lTitle := lCol.Title.Caption;
    if (lTitle = '') and (lField <> nil) then
    begin
      lTitle := lField.DisplayLabel;
    end;
    if lTitle = '' then
    begin
      lTitle := lCol.FieldName;
    end;
    aSnapshot.Columns[c] := lTitle;
    lMaskedCols[c] := IsProtectedDBGridField(lGrid, lGridMasked, lCol, lField);
    if lMaskedCols[c] then
    begin
      aSnapshot.HasMaskedCells := True;
    end;
  end;

  lDataLink := lGridAccess.DataLink;
  if (lDataLink <> nil) and lDataLink.Active then
  begin
    lDataSet := lDataLink.DataSet;
    if (lDataSet <> nil) and lDataSet.Active then
    begin
      lRowCount := lDataLink.RecordCount;
      if lRowCount > lDataLink.BufferCount then
      begin
        lRowCount := lDataLink.BufferCount;
      end;
      if lRowCount > 0 then
      begin
        lOldActive := lDataLink.ActiveRecord;
        if (lOldActive >= 0) and (lOldActive < lRowCount) then
        begin
          aSnapshot.CurrentRow := lOldActive;
        end;

        SetLength(aSnapshot.Rows, lRowCount);
        try
          for lRow := 0 to Pred(lRowCount) do
          begin
            lDataLink.ActiveRecord := lRow;
            SetLength(aSnapshot.Rows[lRow], lColCount);
            for c := 0 to Pred(lColCount) do
            begin
              lField := lFields[c];
              if lField <> nil then
              begin
                lCellText := lField.DisplayText;
              end else begin
                lCellText := '';
              end;

              if lMaskedCols[c] and not lAllowMasked then
              begin
                lCellText := TAccessibilityEditProtection.ProtectText(lGrid, lCellText, True, False);
              end;
              aSnapshot.Rows[lRow][c] := lCellText;
            end;
          end;
        finally
          lDataLink.ActiveRecord := lOldActive;
        end;
      end;
    end;
  end;

  if Length(aSnapshot.Rows) > 0 then
  begin
    lBuilder := TStringBuilder.Create((Length(aSnapshot.Rows) + 1) * (lColCount * 16 + 2));
    try
      AppendTabRow(lBuilder, aSnapshot.Columns);
      for lRow := 0 to High(aSnapshot.Rows) do
      begin
        lBuilder.Append(#10);
        AppendTabRow(lBuilder, aSnapshot.Rows[lRow]);
      end;
      aSnapshot.TabText := lBuilder.ToString;
    finally
      lBuilder.Free;
    end;
  end else begin
    aSnapshot.TabText := '';
  end;

  Result := True;
end;

class procedure TAccessibilityDBGridBridge.RegisterFieldMaskPolicy(aPolicy: TDBGridFieldMaskPolicy);
begin
  gFieldMaskPolicy := aPolicy;
end;

initialization
  TAccessibilityAgentBridge.RegisterGridReader(ReadDBGridSnapshot);

finalization
  TAccessibilityDBGridBridge.RegisterFieldMaskPolicy(nil);
  TAccessibilityAgentBridge.UnregisterGridReader(ReadDBGridSnapshot);

end.
