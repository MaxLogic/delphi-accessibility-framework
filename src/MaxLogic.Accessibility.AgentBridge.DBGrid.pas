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
  System.Classes, System.Generics.Collections, System.SysUtils,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Scanner;

type
  TDBGridBridgeAccess = class(TCustomDBGrid);

var
  gFieldMaskPolicy: TDBGridFieldMaskPolicy;

function SanitizeTabField(const aText: string): string;
begin
  Result := StringReplace(aText, #13#10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #13, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #9, ' ', [rfReplaceAll]);
end;

function JoinTabFields(const aFields: TArray<string>): string;
var
  i: Integer;
  lBuilder: TStringBuilder;
begin
  if Length(aFields) = 0 then
  begin
    Exit('');
  end;

  lBuilder := TStringBuilder.Create;
  try
    for i := 0 to High(aFields) do
    begin
      if i > 0 then
      begin
        lBuilder.Append(#9);
      end;
      lBuilder.Append(SanitizeTabField(aFields[i]));
    end;
    Result := lBuilder.ToString;
  finally
    lBuilder.Free;
  end;
end;

function IsProtectedDBGridField(aGrid: TCustomDBGrid; aColumn: TColumn; aField: TField): Boolean;
begin
  Result := False;
  if TAccessibilityEditProtection.IsMasked(aGrid) then
  begin
    Exit(True);
  end;

  if (aField <> nil) and (aField.EditMask <> '') then
  begin
    Exit(True);
  end;

  if Assigned(gFieldMaskPolicy) and gFieldMaskPolicy(aGrid, aColumn, aField) then
  begin
    Exit(True);
  end;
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
  lDataLink: TGridDataLink;
  lDataSet: TDataSet;
  lField: TField;
  lGrid: TCustomDBGrid;
  lGridAccess: TDBGridBridgeAccess;
  lMaskedCols: TArray<Boolean>;
  lOldActive: Integer;
  lRow: Integer;
  lRowCount: Integer;
  lTitle: string;
  lVisibleCols: TList<TColumn>;
begin
  Result := False;
  aSnapshot := Default(TAgentBridgeGridSnapshot);
  if not (aControl is TCustomDBGrid) then
  begin
    Exit;
  end;

  lGrid := TCustomDBGrid(aControl);
  lGridAccess := TDBGridBridgeAccess(lGrid);
  aSnapshot.CurrentRow := -1;
  lAllowMasked := TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText);

  lVisibleCols := TList<TColumn>.Create;
  try
    for i := 0 to Pred(lGridAccess.Columns.Count) do
    begin
      lCol := lGridAccess.Columns[i];
      if lCol.Visible then
      begin
        lVisibleCols.Add(lCol);
      end;
    end;

    SetLength(aSnapshot.Columns, lVisibleCols.Count);
    SetLength(lMaskedCols, lVisibleCols.Count);
    for c := 0 to Pred(lVisibleCols.Count) do
    begin
      lCol := lVisibleCols[c];
      lTitle := lCol.Title.Caption;
      if (lTitle = '') and (lCol.Field <> nil) then
      begin
        lTitle := lCol.Field.DisplayLabel;
      end;
      if lTitle = '' then
      begin
        lTitle := lCol.FieldName;
      end;
      aSnapshot.Columns[c] := lTitle;
      lMaskedCols[c] := IsProtectedDBGridField(lGrid, lCol, lCol.Field);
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
              SetLength(aSnapshot.Rows[lRow], lVisibleCols.Count);
              for c := 0 to Pred(lVisibleCols.Count) do
              begin
                lCol := lVisibleCols[c];
                lField := lCol.Field;
                if lField <> nil then
                begin
                  lCellText := lField.DisplayText;
                end else begin
                  lCellText := '';
                end;

                if lMaskedCols[c] and (not lAllowMasked) then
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
      lBuilder := TStringBuilder.Create;
      try
        lBuilder.Append(JoinTabFields(aSnapshot.Columns));
        for lRow := 0 to High(aSnapshot.Rows) do
        begin
          lBuilder.Append(#10);
          lBuilder.Append(JoinTabFields(aSnapshot.Rows[lRow]));
        end;
        aSnapshot.TabText := lBuilder.ToString;
      finally
        lBuilder.Free;
      end;
    end else begin
      aSnapshot.TabText := '';
    end;

    Result := True;
  finally
    lVisibleCols.Free;
  end;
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
