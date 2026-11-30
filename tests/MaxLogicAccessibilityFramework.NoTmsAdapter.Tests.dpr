program MaxLogicAccessibilityFramework.NoTmsAdapter.Tests;

{$R *.res}
{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Variants,
  Winapi.ActiveX, Winapi.Messages, Winapi.OleAcc, Winapi.Windows,
  Vcl.Controls, Vcl.Forms, Vcl.Grids,
  AdvGrid, AdvObj,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.UIAutomationCore, MaxLogic.Accessibility.VclAdapters;

type
  TAdvStringGridAccess = class(TAdvStringGrid);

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
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lEditor: TInplaceEdit;
  lMap: string;
  lReadback: string;
  lRoot: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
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
    lMap := TAccessibilityAgentBridge.Execute('{"cmd":"provider.map","target":"handle","handle":' +
      UIntToStr(NativeUInt(lForm.Handle)) + '}');
    Check(lMap.Contains('"ok":true') and lMap.Contains('Alice') and lMap.Contains('Notes text'),
      'provider.map omitted the grid cell text.');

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
      lReadback := System.SysUtils.GetEnvironmentVariable('MAXLOGIC_A11Y_EXPOSE_MASKED_TEXT');
      if (lReadback = '1') or SameText(lReadback, 'true') then
      begin
        CheckCell(GridPatternOf(lRoot), 1, 1, 'Alice', True);
      end else begin
        CheckCell(GridPatternOf(lRoot), 1, 1, '', True);
      end;
      CheckCell(GridPatternOf(lRoot), 1, 2, 'Notes text');
    end;
  finally
    lRoot := nil;
    lForm.Free;
  end;
end;

begin
  CoInitialize(nil);
  try
    try
      CheckGridWithoutTmsAdapter(edNormal);
      CheckGridWithoutTmsAdapter(edPassword);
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
