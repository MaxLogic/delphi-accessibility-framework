program MaxLogicAccessibilityFramework.NoTmsAdapter.Tests;

{$R *.res}
{$APPTYPE CONSOLE}

uses
  System.JSON, System.SysUtils, System.Variants,
  Winapi.ActiveX, Winapi.Messages, Winapi.OleAcc, Winapi.Windows,
  Vcl.Controls, Vcl.Forms, Vcl.Grids,
  AdvGrid, AdvObj,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.UIAutomationCore, MaxLogic.Accessibility.VclAdapters;

type
  TAdvStringGridAccess = class(TAdvStringGrid)
  public
    procedure MarkPasswordHeader(aSender: TObject; aRow, aCol: Integer; var aMasked: Boolean);
  end;

procedure TAdvStringGridAccess.MarkPasswordHeader(aSender: TObject; aRow, aCol: Integer; var aMasked: Boolean);
begin
  aMasked := (aRow = 0) and (aCol = 1);
end;

procedure Check(aCondition: Boolean; const aMessage: string);
begin
  if not aCondition then
  begin
    raise Exception.Create(aMessage);
  end;
end;

function GridPatternOf(const aRoot: IAccessibilityProviderNode): IGridProvider;
var
  lChild: IRawElementProviderFragment;
  lPattern: IUnknown;
  lSimple: IRawElementProviderSimple;
begin
  Check(aRoot.FragmentProvider.Navigate(NavigateDirection_FirstChild, lChild) = S_OK, 'Grid navigation failed.');
  Check(Supports(lChild, IRawElementProviderSimple, lSimple), 'Grid simple provider is missing.');
  Check(lSimple.GetPatternProvider(UIA_GridPatternId, lPattern) = S_OK, 'Grid pattern query failed.');
  Check(Supports(lPattern, IGridProvider, Result), 'Grid pattern is missing.');
end;

procedure CheckCell(const aGrid: IGridProvider; aRow, aCol: Integer; const aExpectedName: string;
  aExpectedPassword: Boolean = False);
var
  lAccessible: IAccessible;
  lCell: IRawElementProviderSimple;
  lContext: string;
  lExpectedNameResult: HResult;
  lName: WideString;
  lPattern: IUnknown;
  lValue: OleVariant;
begin
  lContext := Format('Row %d, column %d, expected %s. ', [aRow, aCol, aExpectedName]);
  Check((aGrid.GetItem(aRow, aCol, lCell) = S_OK) and (lCell <> nil), lContext + 'Missing cell.');
  Check((lCell.GetPropertyValue(UIA_NamePropertyId, lValue) = S_OK) and (VarToStr(lValue) = aExpectedName),
    lContext + 'Unexpected UIA name.');
  Check((lCell.GetPropertyValue(UIA_IsPasswordPropertyId, lValue) = S_OK) and (lValue = aExpectedPassword),
    lContext + 'Unexpected IsPassword.');
  Check((lCell.GetPatternProvider(UIA_ValuePatternId, lPattern) = S_OK) and (lPattern = nil),
    lContext + 'Unexpected Value pattern.');
  Check((lCell.GetPropertyValue(UIA_ValueValuePropertyId, lValue) = S_OK) and (VarToStr(lValue) = ''),
    lContext + 'Unexpected UIA value.');
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lCell);
  lExpectedNameResult := S_OK;
  if aExpectedName = '' then
  begin
    lExpectedNameResult := S_FALSE;
  end;
  Check((lAccessible.Get_accName(CHILDID_SELF, lName) = lExpectedNameResult) and (lName = aExpectedName),
    lContext + 'Unexpected MSAA name.');
  Check((lAccessible.Get_accValue(CHILDID_SELF, lName) = S_FALSE) and (lName = ''),
    lContext + 'Unexpected MSAA value.');
end;

procedure CheckGridWithoutTmsAdapter(aEditor: TEditorType);
const
  cHeaderText = 'Protected declared header';
var
  lAccessible: IAccessible;
  lCell: IRawElementProviderSimple;
  lExpected: string;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lEditor: TInplaceEdit;
  lMap: string;
  lReadback: string;
  lReadbackEnabled: Boolean;
  lRoot: IAccessibilityProviderNode;
  lGridPattern: IGridProvider;
  lControl: TJSONValue;
  lJson: TJSONValue;
  lTarget: string;
  lText: WideString;
  lUnknown: IUnknown;
  lValue: IValueProvider;
  lProperty: OleVariant;
begin
  lReadback := System.SysUtils.GetEnvironmentVariable('MAXLOGIC_A11Y_EXPOSE_MASKED_TEXT');
  lReadbackEnabled := (lReadback = '1') or SameText(lReadback, 'true');
  lForm := TForm.Create(nil);
  try
    lGrid := TAdvStringGridAccess.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Name := 'BridgeGrid';
    lGrid.Align := alClient;
    lGrid.ColCount := 3;
    lGrid.RowCount := 3;
    lGrid.DefaultEditor := aEditor;
    lGrid.Cells[1, 0] := 'Name';
    lGrid.Cells[0, 1] := '1';
    lGrid.Cells[1, 1] := 'Alice';
    lGrid.Cells[2, 1] := 'Notes text';
    lGrid.Cells[1, 2] := 'Bob';
    lGrid.Col := 1;
    lGrid.Row := 1;
    lGrid.HandleNeeded;

    // These cell, row and header properties match 39c121a for each editor configuration.
    lGrid.Options := lGrid.Options - [goRowSelect];
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    CheckCell(GridPatternOf(lRoot), 0, 1, 'Name');
    CheckCell(GridPatternOf(lRoot), 1, 0, '1');
    CheckCell(GridPatternOf(lRoot), 1, 1, 'Alice');
    CheckCell(GridPatternOf(lRoot), 1, 2, 'Notes text');
    CheckCell(GridPatternOf(lRoot), 2, 1, 'Bob');
    lRoot := nil;
    lGrid.Options := lGrid.Options + [goRowSelect];
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    CheckCell(GridPatternOf(lRoot), 1, 1, 'Alice');
    lRoot := nil;

    lGrid.Options := lGrid.Options - [goRowSelect];
    Check(TAccessibilityGridText.IsTmsGrid(lGrid) and not TAccessibilityGridText.UsesTmsMaskPolicy(lGrid),
      'The compatibility project must exercise a TMS grid without the TMS cell policy.');
    lTarget := '","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle)) + '}';
    lMap := TAccessibilityAgentBridge.Execute('{"cmd":"provider.map' + lTarget);
    Check(lMap.Contains('"ok":true') and lMap.Contains('Alice') and lMap.Contains('Notes text'),
      'provider.map omitted the grid cell text.');
    lJson := TJSONObject.ParseJSONValue(TAccessibilityAgentBridge.Execute('{"cmd":"form.map' + lTarget));
    try
      Check((lJson <> nil) and lJson.GetValue<Boolean>('ok'), 'form.map failed.');
      lControl := nil;
      for var lItem in lJson.GetValue<TJSONArray>('controls') do
      begin
        if lItem.GetValue<string>('name') = lGrid.Name then
        begin
          lControl := lItem;
          Break;
        end;
      end;
      Check(lControl <> nil, 'form.map omitted the grid.');
      Check(not lControl.GetValue<Boolean>('isPassword', False), 'form.map masked the grid root.');
      Check(lControl.GetValue<string>('value', '') = '', 'form.map published a grid cell as the grid root value.');
    finally
      lJson.Free;
    end;

    if aEditor = edNormal then
    begin
      // Activate the ordinary in-place EDIT, then set its native password character.
      lGrid.Options := lGrid.Options + [goEditing, goAlwaysShowEditor];
      lGrid.EditorMode := True;
      lEditor := TAdvStringGridAccess(lGrid).InplaceEditor;
      Check((lEditor <> nil) and lEditor.HandleAllocated, 'The native grid editor was not created.');
      SendMessage(lEditor.Handle, EM_SETPASSWORDCHAR, Ord('*'), 0);
      Check(SendMessage(lEditor.Handle, EM_GETPASSWORDCHAR, 0, 0) = Ord('*'), 'The editor is not masked.');
      lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
      if lReadbackEnabled then
      begin
        CheckCell(GridPatternOf(lRoot), 1, 1, 'Alice', True);
      end else begin
        CheckCell(GridPatternOf(lRoot), 1, 1, '', True);
      end;
      CheckCell(GridPatternOf(lRoot), 1, 2, 'Notes text');
    end;

    lRoot := nil;
    lGrid.Cells[1, 0] := cHeaderText;
    lGrid.OnIsPasswordCell := TAdvStringGridAccess(lGrid).MarkPasswordHeader;
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], []);
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lGridPattern := GridPatternOf(lRoot);
    Check(lGridPattern.GetItem(0, 1, lCell) = S_OK, 'Declared header provider missing.');
    Check((lCell.GetPropertyValue(UIA_ControlTypePropertyId, lProperty) = S_OK) and
      (Integer(lProperty) = UIA_HeaderItemControlTypeId), 'Declared cell has the wrong role.');
    Check((lCell.GetPropertyValue(UIA_IsPasswordPropertyId, lProperty) = S_OK) and
      Boolean(lProperty), 'Declared header does not report protected text.');
    lExpected := '';
    if lReadbackEnabled then
    begin
      lExpected := cHeaderText;
    end;
    Check((lCell.GetPropertyValue(UIA_NamePropertyId, lProperty) = S_OK) and (VarToStr(lProperty) = lExpected),
      'Declared header has the wrong UIA name.');
    Check((lCell.GetPatternProvider(UIA_ValuePatternId, lUnknown) = S_OK) and
      Supports(lUnknown, IValueProvider, lValue), 'Declared header has no masked-cell Value pattern.');
    Check((lValue.Get_Value(lText) = S_OK) and (lText = lExpected), 'Declared header has the wrong UIA value.');
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lCell);
    Check((lAccessible.Get_accName(CHILDID_SELF, lText) = Ord(lExpected = '')) and
      (lText = lExpected), 'Declared header has the wrong MSAA name.');
    Check((lAccessible.Get_accValue(CHILDID_SELF, lText) = S_OK) and
      (lText = lExpected), 'Declared header has the wrong MSAA value.');

    lMap := TAccessibilityAgentBridge.Execute('{"cmd":"provider.map","target":"handle","handle":' +
      UIntToStr(NativeUInt(lForm.Handle)) + '}');
    Check(lMap.Contains('"ok":true') and (lMap.Contains(cHeaderText) = (lExpected <> '')),
      'Default bridge read has the wrong declared header disclosure.');
    lMap := TAccessibilityAgentBridge.Execute('{"cmd":"provider.map","target":"handle","handle":' +
      UIntToStr(NativeUInt(lForm.Handle)) + ',"includeMaskedText":true}');
    Check(lMap.Contains('"ok":true') and lMap.Contains(cHeaderText),
      'Explicit bridge read omitted the declared header text.');

    lRoot := nil;
    lGrid.Free;
    Check((lAccessible.Get_accValue(CHILDID_SELF, lText) = CO_E_OBJNOTCONNECTED) and (lText = ''),
      'Reading retained MSAA Value touched the destroyed grid.');
  finally
    lRoot := nil;
    lForm.Free;
  end;
end;

function AllocatedBytes: Int64;
var
  lSmallBlock: TSmallBlockTypeState;
  lState: TMemoryManagerState;
begin
  {$WARN SYMBOL_PLATFORM OFF}
  GetMemoryManagerState(lState);
  {$WARN SYMBOL_PLATFORM ON}
  Result := Int64(lState.TotalAllocatedMediumBlockSize) + Int64(lState.TotalAllocatedLargeBlockSize);
  for lSmallBlock in lState.SmallBlockTypeStates do
  begin
    Result := Result + Int64(lSmallBlock.UseableBlockSize) * Int64(lSmallBlock.AllocatedBlockCount);
  end;
end;

procedure CheckGridWithoutLeak(aEditor: TEditorType);
var
  lBefore: Int64;
  lLeaked: Int64;
begin
  lBefore := AllocatedBytes;
  CheckGridWithoutTmsAdapter(aEditor);
  lLeaked := AllocatedBytes - lBefore;
  Check(lLeaked = 0, Format('Editor %d leaked %d bytes.', [Ord(aEditor), lLeaked]));
end;

begin
  CoInitialize(nil);
  try
    try
      // Warm-up: the first pass creates one-time caches and singletons outside the measured passes.
      CheckGridWithoutTmsAdapter(edNormal);
      CheckGridWithoutLeak(edNormal);
      CheckGridWithoutLeak(edPassword);
      Writeln('NO_TMS_ADAPTER_RESULT tests=2 passed=2');
    except
      on lException: Exception do
      begin
        Writeln(lException.ClassName, ': ', lException.Message);
        ExitCode := 1;
      end;
    end;
  finally
    CoUninitialize;
  end;
end.
