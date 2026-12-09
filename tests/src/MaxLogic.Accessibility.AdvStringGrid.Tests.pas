unit MaxLogic.Accessibility.AdvStringGrid.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('AdvStringGridAccessibility')]
  TAdvStringGridAccessibilityTests = class
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DefaultVclRegistryDoesNotApplyTmsSpecificTextHandling;
    [Test]
    [Category('AdvStringGridAccessibility,AdapterRegistrars')]
    procedure TmsRegistrarAddsOnlyTmsAdapter;
    [Test]
    procedure OptInProviderExposesDataGridPatternsAndCellText;
    [Test]
    procedure OptInProviderGridPatternGetItemReturnsValidOffscreenCells;
    [Test]
    [Category('AdvStringGridAccessibility,RuntimeGridMutation,RetainedAdvStringGridCellIsUnavailableAfterShapeRefresh')]
    procedure RetainedAdvStringGridCellIsUnavailableAfterShapeRefresh;
    [Test]
    procedure OptInProviderSelectionReturnsCurrentCell;
    [Test]
    [Category('AdvStringGridAccessibility,A11y190Grid')]
    procedure MaskedCellReadbackUsesTheGridPasswordRule;
    [TestCase('Default password editor', '0')]
    [TestCase('Cell password editor', '1')]
    [TestCase('Column password editor', '2')]
    [TestCase('Column password display', '3')]
    [TestCase('Cell password display', '4')]
    [TestCase('Ordinary cell with password character configured', '5')]
    [TestCase('Embedded password control', '6')]
    [Category('AdvStringGridAccessibility,A11y190Matrix,A11y190Grid')]
    procedure PasswordCellDisclosureMatrix(aShape: Integer);
    [TestCase('Hidden column before - VCL', '0,False')]
    [TestCase('Hidden column before - TMS', '0,True')]
    [TestCase('Hidden column after - VCL', '1,False')]
    [TestCase('Hidden column after - TMS', '1,True')]
    [TestCase('Moved column - VCL', '2,False')]
    [TestCase('Moved column - TMS', '2,True')]
    [TestCase('Hidden row before - VCL', '3,False')]
    [TestCase('Hidden row before - TMS', '3,True')]
    [TestCase('Merged across password column - VCL', '4,False')]
    [TestCase('Merged across password column - TMS', '4,True')]
    [TestCase('Fixed column - VCL', '5,False')]
    [TestCase('Fixed column - TMS', '5,True')]
    [Category('AdvStringGridAccessibility,A11y190Matrix,A11y190Grid')]
    procedure PasswordCellCoordinatesFollowStoredText(aShape: Integer; aUseTmsProvider: Boolean);
    [TestCase('VCLCombo', 'False,0')]
    [TestCase('VCLCheckBox', 'False,1')]
    [TestCase('VCLDate', 'False,2')]
    [TestCase('VCLSpin', 'False,3')]
    [TestCase('TMSCombo', 'True,0')]
    [TestCase('TMSCheckBox', 'True,1')]
    [TestCase('TMSDate', 'True,2')]
    [TestCase('TMSSpin', 'True,3')]
    [Category('AdvStringGridAccessibility,A11y190Matrix,A11y190Grid')]
    procedure DisplayPasswordCellProtectsInplaceEditor(aUseTmsProvider: Boolean; aOtherIndex: Integer);
    [Test]
    [Category('AdvStringGridAccessibility,Grid,A11Y202,A11y190Grid')]
    procedure DeclaredMergedHeadersUseVisibleRepresentativesAndRedactText;
    [Category('AdvStringGridAccessibility,A11Y198')]
    [TestCase('Accepted', 'False')]
    [TestCase('Vetoed', 'True')]
    procedure OptInSelectionItemRequestsOnlyTheTarget(aVeto: Boolean);
    [Category('AdvStringGridAccessibility,A11Y198,A11Y198Compatibility')]
    [TestCase('Sync both coordinates', 'True,True,False')]
    [TestCase('Sync row only', 'True,False,False')]
    [TestCase('Sync column only', 'False,True,False')]
    [TestCase('Disjunct rows', 'False,False,True')]
    [TestCase('Synchronized disjunct rows', 'True,True,True')]
    procedure OptInSelectionItemPreservesTmsSelectionSettings(aSyncRow, aSyncColumn, aDisjunct: Boolean);
    [Category('AdvStringGridAccessibility,A11Y198,A11Y198Rollback')]
    [TestCase('Row veto', '1,True,False,False,False,False')]
    [TestCase('Column veto', '2,True,False,False,False,False')]
    [TestCase('Disjunct column veto', '2,False,True,False,False,False')]
    [TestCase('Synchronized disjunct column veto', '2,True,True,False,False,False')]
    [TestCase('Peer veto', '1,True,False,False,True,False')]
    [TestCase('VCL peer', '2,True,False,False,False,True')]
    [TestCase('Restore veto', '2,True,False,True,False,False')]
    procedure OptInSelectionItemRestoresRejectedTmsRequest(aVetoOn: Integer;
      aSync, aDisjunct, aVetoRestore, aPeerVeto, aVclPeer: Boolean);
    [Category('AdvStringGridAccessibility,A11Y198,A11Y198RollbackEvents')]
    [TestCase('Source focused', 'False')]
    [TestCase('Peer focused', 'True')]
    procedure RejectedTmsSelectionDoesNotPublishIntermediateCell(aFocusPeer: Boolean);
    [Category('AdvStringGridAccessibility,A11Y198,A11Y220')]
    [TestCase('Source row veto', '1,False,False,False')]
    [TestCase('Source column veto', '2,False,False,False')]
    [TestCase('Tail row veto', '1,True,False,False')]
    [TestCase('Tail column veto', '2,True,False,False')]
    [TestCase('Cyclic chain column veto', '2,False,True,False')]
    [TestCase('Column handler raises', '2,False,False,True')]
    procedure RejectedTmsSelectionRestoresSynchronizationChain(aVetoOn: Integer;
      aVetoAtTail, aCycle, aRaise: Boolean);
    [Category('AdvStringGridAccessibility,A11Y198,A11Y220')]
    [TestCase('Accepted', 'False')]
    [TestCase('Rejected', 'True')]
    procedure TmsSynchronizationNotifiesVclPeerOnMoveAndRestore(aVeto: Boolean);
    [Category('AdvStringGridAccessibility,A11Y220')]
    [TestCase('Accepted', 'False')]
    [TestCase('Rejected', 'True')]
    procedure TmsSelectionReportsOutcomeWhenPeerScrollsTargetOut(aVeto: Boolean);
    [Test]
    [Category('AdvStringGridAccessibility,A11Y220')]
    procedure TmsSelectionRestoresViewportWhenCallbackScrollsAndRejects;
    [Test]
    [Category('AdvStringGridAccessibility,A11Y220')]
    procedure TmsRejectionRestoresSurvivingGridsWhenTailIsDestroyed;
    [Test]
    [Category('ProviderBoundaryFailures,ProviderBoundaryComFailures')]
    procedure OptInProviderContainsSelectionHandlerFailure;
    [Test]
    procedure OptInProviderColumnSpanCountsOnlyVisibleMergedColumns;
    [Test]
    procedure OptInProviderRowSpanCountsOnlyVisibleMergedRows;
    [Test]
    procedure OptInProviderRowSpanIgnoresHiddenRowsBeforeMerge;
    [Test]
    procedure OptInProviderUsesVisibleRepresentativeForHiddenMergeBaseColumn;
    [Test]
    procedure OptInProviderUsesVisibleRepresentativeForHiddenMergeBaseRow;
    [Test]
    procedure OptInProviderOmitsFullyHiddenMerge;
    [Test]
    procedure OptInProviderHitTestingReturnsOnlyTheCellUnderThePointer;
    [Test]
    procedure OptInProviderHitTestingIgnoresPointsOutsideTheGrid;
    [Test]
    procedure OptInProviderHitTestingIgnoresGridOnInactiveTab;
    [Test]
    procedure OptInProviderFocusReturnsTheCurrentCell;
    [Test]
    procedure OptInProviderFindsScrolledCellsAndPrunesStaleChildren;
    [Test]
    procedure OptInProviderPrunesScrolledCellsWithoutUiaDisconnect;
    [Test]
    [Category('AdvStringGridAccessibility,RuntimePropertySynchronization')]
    procedure OptInProviderUsesCurrentNameAndHelpText;
  end;

implementation

uses
  System.Classes, System.IOUtils, System.SysUtils, System.Types, System.TypInfo, System.Variants,
  Winapi.ActiveX, Winapi.Messages, Winapi.OleAcc, Winapi.Windows,
  Vcl.ComCtrls, Vcl.Controls, Vcl.Forms, Vcl.Grids, Vcl.StdCtrls,
  AdvCGrid, AdvGrid, AdvObj, DUnitX.Assert,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.TestProcessState,
  MaxLogic.Accessibility.TmsAdvStringGridAdapters, MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.UiaClientHarness, MaxLogic.Accessibility.VclAdapters;

type
  TAdvColumnGridDescendant = class(TAdvColumnGrid);
  TAdvGridAccess = class(TAdvStringGrid);

  TAdvGridSelectionProbe = class
  private
    fAttempts: TArray<TPoint>;
    fDestroyOnSelection: TAdvStringGrid;
    fVeto: Boolean;
    fVetoOn: Integer;
    fVetoRestore: Boolean;
    fNotifyGrid: TAdvStringGrid;
    fRaiseOn: Integer;
    fScrollOnVeto: Boolean;
  public
    procedure ObserveSelection(aSender: TObject; aOldRow, aOldCol, aNewRow, aNewCol: Integer;
      var aCanChange: Boolean);
  end;

  TVclPeerSelectionProbe = class
  private
    fCalls: TArray<string>;
  public
    procedure ObserveClick(aSender: TObject);
    procedure ObserveSelection(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
  end;

  TGridSelectionFailure = class
  public
    procedure SelectCell(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
  end;

  TAdvStringGridClass = class of TAdvStringGrid;

  TAdvGridPasswordProbe = class
  public
    MaskedColumn: Integer;
    MaskedRow: Integer;
    procedure MaskStoredCell(aSender: TObject; aRow, aCol: Integer; var aMasked: Boolean);
    procedure GetEditorType(aSender: TObject; aCol, aRow: Integer; var aEditor: TEditorType);
    procedure IsPasswordCell(aSender: TObject; aRow, aCol: Integer; var aMasked: Boolean);
    procedure IsPasswordHeader(aSender: TObject; aRow, aCol: Integer; var aMasked: Boolean);
    procedure MixedEditorType(aSender: TObject; aCol, aRow: Integer; var aEditor: TEditorType);
  end;

  IAdvStringGridTestUiaApi = interface(IAccessibilityUiaApi)
    ['{4B10309B-F6EA-4896-B1D0-8C728D163DDE}']
    function DisconnectCalls: Integer;
    function GridEventCount: Integer;
    function LastDirectProvider: IRawElementProviderSimple;
    function PropertyEventContains(const aText: string): Boolean;
    procedure ClearPropertyEventText;
    // Drops the captured provider, which holds this API; call it while the manager still references the API.
    procedure ReleaseRecordedProviders;
  end;

  TAdvStringGridTestUiaApi = class(TInterfacedObject, IAdvStringGridTestUiaApi)
  private
    fDisconnectCalls: Integer;
    fGridEventCount: Integer;
    fListen: Boolean;
    fCaptureDirect: Boolean;
    fLastDirectProvider: IRawElementProviderSimple;
    fPropertyEventText: string;
  public
    constructor Create(aListen: Boolean = False; aCaptureDirect: Boolean = False);
    function ClientsAreListening: Boolean;
    function DisconnectCalls: Integer;
    function GridEventCount: Integer;
    function LastDirectProvider: IRawElementProviderSimple;
    function PropertyEventContains(const aText: string): Boolean;
    procedure ClearPropertyEventText;
    procedure ReleaseRecordedProviders;
    function DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
    function HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
    function RaiseAutomationEvent(const aProvider: IRawElementProviderSimple; aEventId: EVENTID): HRESULT;
    function RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID;
      const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
    function RaiseNotification(const aProvider: IRawElementProviderSimple; aNotificationKind: NotificationKind;
      aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
      const aActivityId: WideString): HRESULT;
    function RaiseStructureChanged(const aProvider: IRawElementProviderSimple; aStructureChangeType: StructureChangeType;
      const aRuntimeId: TArray<Integer>): HRESULT;
    function ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
      const aProvider: IRawElementProviderSimple): LRESULT;
  end;

procedure TAdvGridSelectionProbe.ObserveSelection(aSender: TObject; aOldRow, aOldCol, aNewRow, aNewCol: Integer;
  var aCanChange: Boolean);
begin
  fAttempts := fAttempts + [Point(aNewCol, aNewRow)];
  FreeAndNil(fDestroyOnSelection);
  if Length(fAttempts) = fRaiseOn then
  begin
    raise Exception.Create('Synthetic synchronized grid selection failure.');
  end;
  if (fNotifyGrid <> nil) and (Length(fAttempts) = fVetoOn) then
  begin
    // Application callbacks can notify the framework before TMS returns from the second setter.
    fNotifyGrid.Perform(CM_CHANGED, 0, 0);
  end;
  aCanChange := not fVeto and (Length(fAttempts) <> fVetoOn) and
    not (fVetoRestore and (aNewCol = 1) and (aNewRow = 1));
  if not aCanChange and fScrollOnVeto and (aSender is TAdvStringGrid) then
  begin
    (aSender as TAdvStringGrid).LeftCol := 4;
  end;
end;

procedure TVclPeerSelectionProbe.ObserveClick(aSender: TObject);
var
  lGrid: TStringGrid;
begin
  Assert.IsTrue(aSender is TStringGrid);
  lGrid := aSender as TStringGrid;
  fCalls := fCalls + [Format('click %d,%d', [lGrid.Col, lGrid.Row])];
end;

procedure TVclPeerSelectionProbe.ObserveSelection(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
begin
  fCalls := fCalls + [Format('select %d,%d', [aCol, aRow])];
end;

constructor TAdvStringGridTestUiaApi.Create(aListen, aCaptureDirect: Boolean);
begin
  inherited Create;
  fListen := aListen;
  fCaptureDirect := aCaptureDirect;
end;

procedure TGridSelectionFailure.SelectCell(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
begin
  raise Exception.Create('Synthetic TMS grid selection failure.');
end;

function TAdvStringGridTestUiaApi.ClientsAreListening: Boolean;
begin
  Result := fListen;
end;

function TAdvStringGridTestUiaApi.GridEventCount: Integer;
begin
  Result := fGridEventCount;
end;

function TAdvStringGridTestUiaApi.DisconnectCalls: Integer;
begin
  Result := fDisconnectCalls;
end;

function TAdvStringGridTestUiaApi.DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
begin
  Inc(fDisconnectCalls);
  Result := S_OK;
end;

function TAdvStringGridTestUiaApi.HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple):
  HRESULT;
begin
  aProvider := nil;
  Result := S_FALSE;
end;

function TAdvStringGridTestUiaApi.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple;
  aEventId: EVENTID): HRESULT;
var
  lValue: OleVariant;
begin
  if fCaptureDirect and (aProvider <> nil) then
  begin
    if (aProvider.GetPropertyValue(UIA_NamePropertyId, lValue) = S_OK) and VarIsStr(lValue) then
    begin
      fPropertyEventText := fPropertyEventText + sLineBreak + VarToStr(lValue);
    end;
    if (aProvider.GetPropertyValue(UIA_ValueValuePropertyId, lValue) = S_OK) and VarIsStr(lValue) then
    begin
      fPropertyEventText := fPropertyEventText + sLineBreak + VarToStr(lValue);
    end;
  end;
  if (aEventId = UIA_AutomationFocusChangedEventId) or (aEventId = UIA_SelectionItem_ElementSelectedEventId) then
  begin
    Inc(fGridEventCount);
  end;
  Result := S_OK;
end;

function TAdvStringGridTestUiaApi.RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID; const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
begin
  if fCaptureDirect then
  begin
    if VarIsStr(aOldValue) then
    begin
      fPropertyEventText := fPropertyEventText + sLineBreak + VarToStr(aOldValue);
    end;
    if VarIsStr(aNewValue) then
    begin
      fPropertyEventText := fPropertyEventText + sLineBreak + VarToStr(aNewValue);
    end;
  end;
  Result := S_OK;
end;

function TAdvStringGridTestUiaApi.RaiseNotification(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
  const aActivityId: WideString): HRESULT;
begin
  if fCaptureDirect then
  begin
    fPropertyEventText := fPropertyEventText + sLineBreak + aDisplayString;
  end;
  Result := S_OK;
end;

function TAdvStringGridTestUiaApi.RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
  aStructureChangeType: StructureChangeType; const aRuntimeId: TArray<Integer>): HRESULT;
begin
  Result := S_OK;
end;

function TAdvStringGridTestUiaApi.ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple): LRESULT;
begin
  Result := 0;
  if fCaptureDirect and (aProvider <> nil) then
  begin
    fLastDirectProvider := aProvider;
    Result := 1;
  end;
end;

procedure TAdvStringGridTestUiaApi.ReleaseRecordedProviders;
begin
  fLastDirectProvider := nil;
end;

function TAdvStringGridTestUiaApi.LastDirectProvider: IRawElementProviderSimple;
begin
  Result := fLastDirectProvider;
end;

function TAdvStringGridTestUiaApi.PropertyEventContains(const aText: string): Boolean;
begin
  Result := fPropertyEventText.Contains(aText);
end;

procedure TAdvStringGridTestUiaApi.ClearPropertyEventText;
begin
  fPropertyEventText := '';
end;

function ScaleValue(aValue: Integer): Integer;
begin
  Result := MulDiv(aValue, Screen.PixelsPerInch, 96);
end;

function ControlScreenCenter(aControl: TControl): TPoint;
begin
  Result := aControl.ClientToScreen(Point(aControl.Width div 2, aControl.Height div 2));
end;

procedure CreateAdvGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid;
  aGridClass: TAdvStringGridClass = nil);
var
  lCol: Integer;
  lGridClass: TAdvStringGridClass;
  lRow: Integer;
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(280));

  lGridClass := aGridClass;
  if lGridClass = nil then
  begin
    lGridClass := TAdvStringGrid;
  end;
  aGrid := lGridClass.Create(aForm);
  aGrid.Name := 'AdvOrdersGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(280), ScaleValue(135));
  aGrid.ColCount := 5;
  aGrid.RowCount := 5;
  aGrid.FixedCols := 1;
  aGrid.FixedRows := 1;
  aGrid.DefaultColWidth := ScaleValue(55);
  aGrid.DefaultRowHeight := ScaleValue(22);
  for lCol := 0 to Pred(aGrid.ColCount) do
  begin
    aGrid.ColWidths[lCol] := ScaleValue(55);
  end;

  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    aGrid.RowHeights[lRow] := ScaleValue(22);
  end;

  aGrid.Cells[0, 0] := 'ID';
  aGrid.Cells[1, 0] := 'Name';
  aGrid.Cells[2, 0] := 'Notes';
  aGrid.Cells[1, 1] := '<b>Alice</b>';
  aGrid.WideCells[2, 1] := 'Zazolc gesla jazn';
  aGrid.Cells[3, 1] := 'Hidden TMS column';
  aGrid.Cells[4, 1] := 'After hidden TMS column';
  aGrid.MergeCells(1, 2, 2, 1);
  aGrid.Cells[1, 2] := 'Merged TMS cell';
  aGrid.Cells[1, 3] := 'Hidden TMS row';
  aGrid.Cells[1, 4] := 'After hidden TMS row';
  aGrid.HideColumn(3);
  aGrid.HideRow(3);
  aGrid.Col := 2;
  aGrid.Row := 1;
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure CreateScrollableAdvGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid);
var
  lCol: Integer;
  lRow: Integer;
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(280));

  aGrid := TAdvStringGrid.Create(aForm);
  aGrid.Name := 'ScrollableAdvGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(170), ScaleValue(82));
  aGrid.ColCount := 8;
  aGrid.RowCount := 8;
  aGrid.FixedCols := 1;
  aGrid.FixedRows := 1;
  aGrid.DefaultColWidth := ScaleValue(50);
  aGrid.DefaultRowHeight := ScaleValue(22);
  for lCol := 0 to Pred(aGrid.ColCount) do
  begin
    aGrid.ColWidths[lCol] := ScaleValue(50);
  end;

  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    aGrid.RowHeights[lRow] := ScaleValue(22);
  end;

  aGrid.Cells[6, 6] := 'Scrolled TMS cell';
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure CreateHiddenColumnMergedAdvGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid);
var
  lCol: Integer;
  lRow: Integer;
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(280));

  aGrid := TAdvStringGrid.Create(aForm);
  aGrid.Name := 'HiddenColumnMergedAdvGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(260), ScaleValue(95));
  aGrid.ColCount := 5;
  aGrid.RowCount := 3;
  aGrid.FixedCols := 0;
  aGrid.FixedRows := 0;
  aGrid.DefaultColWidth := ScaleValue(50);
  aGrid.DefaultRowHeight := ScaleValue(22);
  for lCol := 0 to Pred(aGrid.ColCount) do
  begin
    aGrid.ColWidths[lCol] := ScaleValue(50);
  end;

  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    aGrid.RowHeights[lRow] := ScaleValue(22);
  end;

  aGrid.MergeCells(1, 1, 3, 1);
  aGrid.Cells[1, 1] := 'Merged visible columns';
  aGrid.HideColumn(2);
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure CreateHiddenRowMergedAdvGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid);
var
  lCol: Integer;
  lRow: Integer;
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(280));

  aGrid := TAdvStringGrid.Create(aForm);
  aGrid.Name := 'HiddenRowMergedAdvGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(260), ScaleValue(120));
  aGrid.ColCount := 3;
  aGrid.RowCount := 5;
  aGrid.FixedCols := 0;
  aGrid.FixedRows := 0;
  aGrid.DefaultColWidth := ScaleValue(55);
  aGrid.DefaultRowHeight := ScaleValue(22);
  for lCol := 0 to Pred(aGrid.ColCount) do
  begin
    aGrid.ColWidths[lCol] := ScaleValue(55);
  end;

  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    aGrid.RowHeights[lRow] := ScaleValue(22);
  end;

  aGrid.MergeCells(1, 1, 1, 3);
  aGrid.Cells[1, 1] := 'Merged visible rows';
  aGrid.HideRow(2);
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure CreateHiddenBeforeMergedRowAdvGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid);
var
  lCol: Integer;
  lRow: Integer;
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(280));

  aGrid := TAdvStringGrid.Create(aForm);
  aGrid.Name := 'HiddenBeforeMergedRowAdvGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(260), ScaleValue(140));
  aGrid.ColCount := 3;
  aGrid.RowCount := 6;
  aGrid.FixedCols := 0;
  aGrid.FixedRows := 0;
  aGrid.DefaultColWidth := ScaleValue(55);
  aGrid.DefaultRowHeight := ScaleValue(22);
  for lCol := 0 to Pred(aGrid.ColCount) do
  begin
    aGrid.ColWidths[lCol] := ScaleValue(55);
  end;

  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    aGrid.RowHeights[lRow] := ScaleValue(22);
  end;

  aGrid.MergeCells(1, 2, 1, 3);
  aGrid.Cells[1, 2] := 'Merged rows after hidden row';
  aGrid.HideRow(1);
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure CreateHiddenBaseColumnMergedAdvGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid);
var
  lCol: Integer;
  lRow: Integer;
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(280));

  aGrid := TAdvStringGrid.Create(aForm);
  aGrid.Name := 'HiddenBaseColumnMergedAdvGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(260), ScaleValue(95));
  aGrid.ColCount := 5;
  aGrid.RowCount := 3;
  aGrid.FixedCols := 0;
  aGrid.FixedRows := 0;
  aGrid.DefaultColWidth := ScaleValue(50);
  aGrid.DefaultRowHeight := ScaleValue(22);
  for lCol := 0 to Pred(aGrid.ColCount) do
  begin
    aGrid.ColWidths[lCol] := ScaleValue(50);
  end;

  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    aGrid.RowHeights[lRow] := ScaleValue(22);
  end;

  aGrid.MergeCells(1, 1, 3, 1);
  aGrid.Cells[1, 1] := '<b>Hidden column base text</b>';
  aGrid.HideColumn(1);
  aGrid.Col := 1;
  aGrid.Row := 1;
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure CreateHiddenBaseRowMergedAdvGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid);
var
  lCol: Integer;
  lRow: Integer;
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(280));

  aGrid := TAdvStringGrid.Create(aForm);
  aGrid.Name := 'HiddenBaseRowMergedAdvGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(260), ScaleValue(120));
  aGrid.ColCount := 3;
  aGrid.RowCount := 5;
  aGrid.FixedCols := 0;
  aGrid.FixedRows := 0;
  aGrid.DefaultColWidth := ScaleValue(55);
  aGrid.DefaultRowHeight := ScaleValue(22);
  for lCol := 0 to Pred(aGrid.ColCount) do
  begin
    aGrid.ColWidths[lCol] := ScaleValue(55);
  end;

  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    aGrid.RowHeights[lRow] := ScaleValue(22);
  end;

  aGrid.MergeCells(1, 2, 1, 3);
  aGrid.WideCells[1, 2] := 'Hidden row base wide text';
  aGrid.HideRow(0);
  aGrid.HideRow(2);
  aGrid.Col := 1;
  aGrid.Row := 1;
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure CreateFullyHiddenMergedAdvGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid);
var
  lCol: Integer;
  lRow: Integer;
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(280));

  aGrid := TAdvStringGrid.Create(aForm);
  aGrid.Name := 'FullyHiddenMergedAdvGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(260), ScaleValue(120));
  aGrid.ColCount := 5;
  aGrid.RowCount := 5;
  aGrid.FixedCols := 0;
  aGrid.FixedRows := 0;
  aGrid.DefaultColWidth := ScaleValue(50);
  aGrid.DefaultRowHeight := ScaleValue(22);
  for lCol := 0 to Pred(aGrid.ColCount) do
  begin
    aGrid.ColWidths[lCol] := ScaleValue(50);
  end;

  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    aGrid.RowHeights[lRow] := ScaleValue(22);
  end;

  aGrid.MergeCells(1, 1, 2, 2);
  aGrid.Cells[1, 1] := 'Fully hidden merge text';
  aGrid.HideColumn(1);
  aGrid.HideColumn(2);
  aGrid.HideRow(1);
  aGrid.HideRow(2);
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

function TmsRegistry: IAccessibilityAdapterRegistry;
begin
  Result := TAccessibilityAdapterRegistry.Compose([
    TAccessibilityVclAdapters.RegisterDefaultAdapters,
    TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters
  ]);
end;

procedure TAdvStringGridAccessibilityTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAdvStringGridAccessibilityTests.TmsRegistrarAddsOnlyTmsAdapter;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lLabel: TLabel;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  lForm := TForm.Create(nil);
  try
    lGrid := TAdvStringGrid.Create(lForm);
    lLabel := TLabel.Create(lForm);
    lRegistry := TAccessibilityAdapterRegistry.Create;

    TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);

    Assert.IsNotNull(lRegistry.ResolveAdapter(lGrid));
    Assert.IsNull(lRegistry.ResolveAdapter(lLabel));
  finally
    lForm.Free;
  end;
end;

function SimpleProvider(const aFragment: IRawElementProviderFragment): IRawElementProviderSimple;
begin
  Result := nil;
  Assert.IsTrue(Supports(aFragment, IRawElementProviderSimple, Result));
end;

function FragmentRoot(const aProvider: IAccessibilityProviderNode): IRawElementProviderFragmentRoot;
begin
  Result := nil;
  Assert.IsTrue(Supports(aProvider.RawElementProvider, IRawElementProviderFragmentRoot, Result));
end;

function FragmentFromSimple(const aProvider: IRawElementProviderSimple): IRawElementProviderFragment;
begin
  Result := nil;
  Assert.IsTrue(Supports(aProvider, IRawElementProviderFragment, Result));
end;

function NavigateFragment(const aFragment: IRawElementProviderFragment; aDirection: NavigateDirection):
  IRawElementProviderFragment;
begin
  Result := nil;
  Assert.AreEqual(S_OK, aFragment.Navigate(aDirection, Result));
end;

function FirstChildFragment(const aFragment: IRawElementProviderFragment): IRawElementProviderFragment;
begin
  Result := NavigateFragment(aFragment, NavigateDirection_FirstChild);
  Assert.IsNotNull(Result);
end;

function ProviderIntProperty(const aFragment: IRawElementProviderFragment; aPropertyId: PROPERTYID): Integer;
var
  lValue: OleVariant;
begin
  Assert.AreEqual(S_OK, SimpleProvider(aFragment).GetPropertyValue(aPropertyId, lValue));
  Result := Integer(lValue);
end;

function ProviderPattern(const aFragment: IRawElementProviderFragment; aPatternId: PATTERNID): IUnknown;
begin
  Assert.AreEqual(S_OK, SimpleProvider(aFragment).GetPatternProvider(aPatternId, Result));
end;

function GridItemPattern(const aProvider: IRawElementProviderSimple): IGridItemProvider;
var
  lPattern: IUnknown;
begin
  lPattern := nil;
  Assert.AreEqual(S_OK, aProvider.GetPatternProvider(UIA_GridItemPatternId, lPattern));
  Assert.IsTrue(Supports(lPattern, IGridItemProvider, Result));
end;

function ProviderStringProperty(const aFragment: IRawElementProviderFragment; aPropertyId: PROPERTYID): string;
var
  lValue: OleVariant;
begin
  Assert.AreEqual(S_OK, SimpleProvider(aFragment).GetPropertyValue(aPropertyId, lValue));
  Result := string(lValue);
end;

function AdvCellIsVisible(aGrid: TAdvStringGrid; aCol: Integer; aRow: Integer): Boolean;
var
  lCellRect: TRect;
  lBaseCell: TPoint;
  lExpectedCell: TPoint;
  lHitCell: TPoint;
  lHitCol: Integer;
  lHitPoint: TPoint;
  lHitRow: Integer;
  lRealCell: TPoint;
  lRealHitCell: TPoint;
  lVisibleRect: TRect;
begin
  lRealCell := Point(aGrid.RealColIndex(aCol), aRow);
  if aGrid.IsHiddenColumn(lRealCell.X) or aGrid.IsHiddenRow(aGrid.RealRowIndex(aRow)) or
    aGrid.IsMergedNonBaseCell(lRealCell.X, lRealCell.Y) then
  begin
    Exit(False);
  end;

  lCellRect := aGrid.CellRect(aCol, aRow);
  if not ((lCellRect.Width > 0) and (lCellRect.Height > 0) and
    IntersectRect(lVisibleRect, lCellRect, Rect(0, 0, aGrid.ClientWidth, aGrid.ClientHeight)) and
    (lVisibleRect.Width > 0) and (lVisibleRect.Height > 0)) then
  begin
    Exit(False);
  end;

  lHitPoint := Point((lVisibleRect.Left + lVisibleRect.Right) div 2,
    (lVisibleRect.Top + lVisibleRect.Bottom) div 2);
  lHitPoint := aGrid.ClientToScreen(lHitPoint);
  aGrid.ScreenToCell(lHitPoint, lHitCol, lHitRow);
  lExpectedCell := Point(aCol, aRow);
  lHitCell := Point(lHitCol, lHitRow);
  if (lHitCol >= 0) and (lHitCol < aGrid.ColCount) and (lHitRow >= 0) and (lHitRow < aGrid.RowCount) then
  begin
    lRealHitCell := Point(aGrid.RealColIndex(lHitCol), lHitRow);
    if aGrid.IsMergedNonBaseCell(lRealHitCell.X, lRealHitCell.Y) then
    begin
      lBaseCell := aGrid.BaseCell(lRealHitCell.X, lRealHitCell.Y);
      lHitCell := Point(aGrid.DisplColIndex(lBaseCell.X), lBaseCell.Y);
    end;
  end;

  Result := (lHitCell.X = lExpectedCell.X) and (lHitCell.Y = lExpectedCell.Y);
end;

function VisibleAdvCellCount(aGrid: TAdvStringGrid): Integer;
var
  lCol: Integer;
  lRow: Integer;
begin
  Result := 0;
  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    for lCol := 0 to Pred(aGrid.ColCount) do
    begin
      if AdvCellIsVisible(aGrid, lCol, lRow) then
      begin
        Inc(Result);
      end;
    end;
  end;
end;

function AdvCellDebug(aGrid: TAdvStringGrid; aCol: Integer; aRow: Integer): string;
var
  lCellRect: TRect;
  lHitCol: Integer;
  lHitPoint: TPoint;
  lHitRow: Integer;
  lVisibleRect: TRect;
begin
  lCellRect := aGrid.CellRect(aCol, aRow);
  if IntersectRect(lVisibleRect, lCellRect, Rect(0, 0, aGrid.ClientWidth, aGrid.ClientHeight)) and
    (lVisibleRect.Width > 0) and (lVisibleRect.Height > 0) then
  begin
    lHitPoint := Point((lVisibleRect.Left + lVisibleRect.Right) div 2,
      (lVisibleRect.Top + lVisibleRect.Bottom) div 2);
    lHitPoint := aGrid.ClientToScreen(lHitPoint);
    aGrid.ScreenToCell(lHitPoint, lHitCol, lHitRow);
  end else begin
    lHitCol := -1;
    lHitRow := -1;
  end;

  Result := Format('CellRect=(%d,%d,%d,%d), Client=%dx%d, LeftCol=%d, TopRow=%d, Hit=%d:%d',
    [lCellRect.Left, lCellRect.Top, lCellRect.Right, lCellRect.Bottom, aGrid.ClientWidth, aGrid.ClientHeight,
    aGrid.LeftCol, aGrid.TopRow, lHitCol, lHitRow]);
end;

function ChildFragmentCount(const aGridFragment: IRawElementProviderFragment): Integer;
var
  lCell: IRawElementProviderFragment;
begin
  Result := 0;
  lCell := NavigateFragment(aGridFragment, NavigateDirection_FirstChild);
  while lCell <> nil do
  begin
    Inc(Result);
    lCell := NavigateFragment(lCell, NavigateDirection_NextSibling);
  end;
end;

function ChildNameExists(const aGridFragment: IRawElementProviderFragment; const aName: string): Boolean;
var
  lCell: IRawElementProviderFragment;
begin
  Result := False;
  lCell := NavigateFragment(aGridFragment, NavigateDirection_FirstChild);
  while lCell <> nil do
  begin
    if ProviderStringProperty(lCell, UIA_NamePropertyId) = aName then
    begin
      Exit(True);
    end;

    lCell := NavigateFragment(lCell, NavigateDirection_NextSibling);
  end;
end;

function ScreenAdvCellCenter(aGrid: TAdvStringGrid; aCol: Integer; aRow: Integer): TPoint;
var
  lCellRect: TRect;
  lVisibleRect: TRect;
begin
  lCellRect := aGrid.CellRect(aCol, aRow);
  Assert.IsTrue(IntersectRect(lVisibleRect, lCellRect, Rect(0, 0, aGrid.ClientWidth, aGrid.ClientHeight)) and
    (lVisibleRect.Width > 0) and (lVisibleRect.Height > 0));
  Result := aGrid.ClientToScreen(Point((lVisibleRect.Left + lVisibleRect.Right) div 2,
    (lVisibleRect.Top + lVisibleRect.Bottom) div 2));
end;

function SelectedFragment(const aGridFragment: IRawElementProviderFragment): IRawElementProviderFragment;
var
  lPattern: IUnknown;
  lSelectedSimple: IRawElementProviderSimple;
  lSelectedUnknown: IUnknown;
  lSelection: PSafeArray;
  lSelectionIndex: LongInt;
  lSelectionProvider: ISelectionProvider;
begin
  Result := nil;
  lPattern := ProviderPattern(aGridFragment, UIA_SelectionPatternId);
  Assert.IsTrue(Supports(lPattern, ISelectionProvider, lSelectionProvider));
  lSelection := nil;
  Assert.AreEqual(S_OK, lSelectionProvider.GetSelection(lSelection));
  try
    Assert.IsNotNull(lSelection);
    lSelectionIndex := 0;
    Assert.AreEqual(S_OK, SafeArrayGetElement(lSelection, lSelectionIndex, lSelectedUnknown));
    Assert.IsTrue(Supports(lSelectedUnknown, IRawElementProviderSimple, lSelectedSimple));
    Result := FragmentFromSimple(lSelectedSimple);
  finally
    if lSelection <> nil then
    begin
      SafeArrayDestroy(lSelection);
    end;
  end;
end;

function SameProvider(const aLeft: IInterface; const aRight: IInterface): Boolean;
var
  lLeftUnknown: IUnknown;
  lRightUnknown: IUnknown;
begin
  Result := Supports(aLeft, IUnknown, lLeftUnknown) and Supports(aRight, IUnknown, lRightUnknown) and
    (Pointer(lLeftUnknown) = Pointer(lRightUnknown));
end;

procedure TAdvStringGridAccessibilityTests.DefaultVclRegistryDoesNotApplyTmsSpecificTextHandling;
var
  lCellFragment: IRawElementProviderFragment;
  lCellSimple: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
begin
  CreateAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    Assert.AreEqual(UIA_DataGridControlTypeId, ProviderIntProperty(lGridFragment, UIA_ControlTypePropertyId));
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCellSimple));
    lCellFragment := FragmentFromSimple(lCellSimple);
    Assert.AreEqual('<b>Alice</b>', ProviderStringProperty(lCellFragment, UIA_NamePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.RetainedAdvStringGridCellIsUnavailableAfterShapeRefresh;
var
  lCellSimple: IRawElementProviderSimple;
  lChildAccess: IAccessibilityProviderChildAccess;
  lChildCount: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lValue: OleVariant;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(6, 6, lCellSimple));

    lGrid.Visible := False;
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    Assert.IsTrue(Supports(SimpleProvider(lGridFragment), IAccessibilityProviderChildAccess, lChildAccess));
    Assert.AreEqual(S_OK, lChildAccess.DirectChildCount(lChildCount));

    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lCellSimple.GetPropertyValue(UIA_NamePropertyId, lValue));
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderColumnSpanCountsOnlyVisibleMergedColumns;
var
  lColumnSpan: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridItem: IGridItemProvider;
  lGridPattern: IGridProvider;
  lMergedSimple: IRawElementProviderSimple;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lRowSpan: Integer;
begin
  CreateHiddenColumnMergedAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lMergedSimple));
    Assert.IsNotNull(lMergedSimple);
    lGridItem := GridItemPattern(lMergedSimple);

    Assert.AreEqual(S_OK, lGridItem.Get_ColumnSpan(lColumnSpan));
    Assert.AreEqual(2, lColumnSpan);
    Assert.AreEqual(S_OK, lGridItem.Get_RowSpan(lRowSpan));
    Assert.AreEqual(1, lRowSpan);
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderExposesDataGridPatternsAndCellText;
var
  lCellFragment: IRawElementProviderFragment;
  lCellSimple: IRawElementProviderSimple;
  lColumnSpan: Integer;
  lColumnCount: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridItem: IGridItemProvider;
  lGridPattern: IGridProvider;
  lMergedSimple: IRawElementProviderSimple;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lRowSpan: Integer;
  lRowCount: Integer;
begin
  CreateAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    Assert.AreEqual(UIA_DataGridControlTypeId, ProviderIntProperty(lGridFragment, UIA_ControlTypePropertyId));
    Assert.AreEqual('AdvOrdersGrid', ProviderStringProperty(lGridFragment, UIA_NamePropertyId));
    Assert.AreEqual(TAdvStringGrid.ClassName, ProviderStringProperty(lGridFragment, UIA_ClassNamePropertyId));

    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.Get_RowCount(lRowCount));
    Assert.AreEqual(lGrid.RowCount, lRowCount);
    Assert.AreEqual(S_OK, lGridPattern.Get_ColumnCount(lColumnCount));
    Assert.AreEqual(lGrid.ColCount, lColumnCount);
    Assert.IsNotNull(ProviderPattern(lGridFragment, UIA_SelectionPatternId));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCellSimple));
    lCellFragment := FragmentFromSimple(lCellSimple);
    Assert.AreEqual('Alice', ProviderStringProperty(lCellFragment, UIA_NamePropertyId));
    Assert.AreEqual(UIA_DataItemControlTypeId, ProviderIntProperty(lCellFragment, UIA_ControlTypePropertyId));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 2, lCellSimple));
    lCellFragment := FragmentFromSimple(lCellSimple);
    Assert.AreEqual('Zazolc gesla jazn', ProviderStringProperty(lCellFragment, UIA_NamePropertyId));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 3, lCellSimple));
    Assert.AreEqual('After hidden TMS column',
      ProviderStringProperty(FragmentFromSimple(lCellSimple), UIA_NamePropertyId));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(3, 1, lCellSimple));
    Assert.AreEqual('After hidden TMS row', ProviderStringProperty(FragmentFromSimple(lCellSimple),
      UIA_NamePropertyId));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 2, lMergedSimple));
    Assert.AreEqual('Merged TMS cell', ProviderStringProperty(FragmentFromSimple(lMergedSimple), UIA_NamePropertyId));
    lGridItem := GridItemPattern(lMergedSimple);
    Assert.AreEqual(S_OK, lGridItem.Get_ColumnSpan(lColumnSpan));
    Assert.AreEqual(2, lColumnSpan);
    Assert.AreEqual(S_OK, lGridItem.Get_RowSpan(lRowSpan));
    Assert.AreEqual(1, lRowSpan);
    Assert.AreEqual(VisibleAdvCellCount(lGrid), ChildFragmentCount(lGridFragment));
    Assert.IsTrue(ChildNameExists(lGridFragment, 'Merged TMS cell'));
    Assert.IsFalse(ChildNameExists(lGridFragment, 'Hidden TMS column'));
    Assert.IsTrue(ChildNameExists(lGridFragment, 'After hidden TMS column'));
    Assert.IsFalse(ChildNameExists(lGridFragment, 'Hidden TMS row'));
    Assert.IsTrue(ChildNameExists(lGridFragment, 'After hidden TMS row'));
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInSelectionItemRequestsOnlyTheTarget(aVeto: Boolean);
var
  lCell: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lProbe: TAdvGridSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lResult: HResult;
  lSelectionItem: ISelectionItemProvider;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lProbe := TAdvGridSelectionProbe.Create;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));

    lProbe.fVeto := aVeto;
    lGrid.OnCellChanging := lProbe.ObserveSelection;
    lResult := lSelectionItem.Select;

    if aVeto then
    begin
      Assert.AreEqual<HResult>(E_FAIL, lResult, 'TMS OnCellChanging vetoed the request');
      Assert.AreEqual(1, lGrid.Col);
      Assert.AreEqual(1, lGrid.Row);
    end else begin
      Assert.AreEqual<HResult>(S_OK, lResult);
      Assert.AreEqual(2, lGrid.Col);
      Assert.AreEqual(2, lGrid.Row);
    end;
    Assert.AreEqual<NativeInt>(1, Length(lProbe.fAttempts), 'TMS OnCellChanging must see exactly one target');
    Assert.AreEqual(2, lProbe.fAttempts[0].X);
    Assert.AreEqual(2, lProbe.fAttempts[0].Y);
  finally
    lGrid.OnCellChanging := nil;
    lProbe.Free;
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderContainsSelectionHandlerFailure;
var
  lCell: IRawElementProviderSimple;
  lFailure: TGridSelectionFailure;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lRoot: IAccessibilityProviderNode;
  lSelected: BOOL;
  lSelection: ISelectionItemProvider;
begin
  CreateAdvGridFixture(lForm, lGrid);
  lFailure := TGridSelectionFailure.Create;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lRoot.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 1, lCell));
    Assert.AreEqual(S_OK, lCell.GetPatternProvider(UIA_SelectionItemPatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, ISelectionItemProvider, lSelection));

    lGrid.OnSelectCell := lFailure.SelectCell;
    Assert.AreEqual(E_UNEXPECTED, lSelection.Select);
    lGrid.OnSelectCell := nil;
    Assert.AreEqual(S_OK, lSelection.Get_IsSelected(lSelected));
    Assert.IsFalse(lSelected, 'The selection handler interrupted the move.');
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.AreEqual(S_OK, lCell.GetPatternProvider(UIA_SelectionItemPatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, ISelectionItemProvider, lSelection));
    Assert.AreEqual(S_OK, lSelection.Get_IsSelected(lSelected));
    Assert.IsTrue(lSelected, 'The current cell remains queryable after the failed move.');
  finally
    lGrid.OnSelectCell := nil;
    lFailure.Free;
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInSelectionItemPreservesTmsSelectionSettings(
  aSyncRow, aSyncColumn, aDisjunct: Boolean);
var
  lCell: IRawElementProviderSimple;
  lExpectedPeerCol: Integer;
  lExpectedPeerRow: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lPeer: TAdvStringGrid;
  lPeerForm: TForm;
  lProvider: IAccessibilityProviderNode;
  lSelectionItem: ISelectionItemProvider;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lPeerForm := nil;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lGrid.MouseActions.DisjunctRowSelect := aDisjunct;
    if aDisjunct then
    begin
      lGrid.ClearRowSelect;
      lGrid.RowSelect[3] := True;
      Assert.AreEqual(1, lGrid.RowSelectCount, 'Only row 3 is initially selected');
      Assert.IsTrue(lGrid.RowSelect[3]);
      Assert.IsFalse(lGrid.RowSelect[2]);
    end;

    if aSyncRow or aSyncColumn then
    begin
      CreateScrollableAdvGridFixture(lPeerForm, lPeer);
      lPeer.Col := 1;
      lPeer.Row := 1;
      lGrid.SyncGrid.Grid := lPeer;
      lGrid.SyncGrid.SelectionRow := aSyncRow;
      lGrid.SyncGrid.SelectionColumn := aSyncColumn;
    end else begin
      lPeer := nil;
    end;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));

    Assert.AreEqual<HResult>(S_OK, lSelectionItem.Select);
    Assert.AreEqual(2, lGrid.Col);
    Assert.AreEqual(2, lGrid.Row);
    if lPeer <> nil then
    begin
      lExpectedPeerCol := 1 + Ord(aSyncColumn);
      lExpectedPeerRow := 1 + Ord(aSyncRow);
      Assert.AreEqual(lExpectedPeerCol, lPeer.Col, 'Peer column follows its synchronization setting');
      Assert.AreEqual(lExpectedPeerRow, lPeer.Row, 'Peer row follows its synchronization setting');
    end;
    if aDisjunct then
    begin
      Assert.IsTrue(lGrid.RowSelect[2], 'The UIA target row is now selected');
      Assert.IsTrue(lGrid.RowSelect[3], 'The existing disjunct selection is retained');
      Assert.IsFalse(lGrid.RowSelect[1], 'The original current row is still unselected');
      Assert.AreEqual(2, lGrid.RowSelectCount);
    end;
  finally
    lForm.Free;
    lPeerForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInSelectionItemRestoresRejectedTmsRequest(aVetoOn: Integer;
  aSync, aDisjunct, aVetoRestore, aPeerVeto, aVclPeer: Boolean);
var
  lCell: IRawElementProviderSimple;
  lExpected: HResult;
  lExpectedRow: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lLogPath: string;
  lPeer: TStringGrid;
  lTmsPeer: TAdvStringGrid;
  lPeerForm: TForm;
  lPeerProbe: TAdvGridSelectionProbe;
  lProbe: TAdvGridSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lResult: HResult;
  lSelectionItem: ISelectionItemProvider;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lPeerForm := nil;
  lLogPath := '';
  lPeer := nil;
  lProbe := TAdvGridSelectionProbe.Create;
  lPeerProbe := TAdvGridSelectionProbe.Create;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    if aSync then
    begin
      if aVclPeer then
      begin
        lPeerForm := TForm.Create(nil);
        lPeer := TStringGrid.Create(lPeerForm);
        lPeer.Parent := lPeerForm;
      end else begin
        CreateScrollableAdvGridFixture(lPeerForm, lTmsPeer);
        lPeer := lTmsPeer;
      end;
      lPeer.Selection := TGridRect(Rect(4, 4, 3, 3));
      lGrid.SyncGrid.Grid := lPeer;
      lGrid.SyncGrid.SelectionRow := True;
      lGrid.SyncGrid.SelectionColumn := True;
    end;
    lGrid.MouseActions.DisjunctRowSelect := aDisjunct;
    if aDisjunct then
    begin
      lGrid.ClearRowSelect;
      lGrid.RowSelect[3] := True;
    end else begin
      lGrid.Options := lGrid.Options + [goRangeSelect];
      lGrid.Selection := TGridRect(Rect(3, 3, 1, 1));
    end;

    lProbe.fVetoRestore := aVetoRestore;
    if aPeerVeto then
    begin
      lPeerProbe.fVetoOn := aVetoOn;
      TAdvStringGrid(lPeer).OnCellChanging := lPeerProbe.ObserveSelection;
    end else begin
      lProbe.fVetoOn := aVetoOn;
    end;
    lGrid.OnCellChanging := lProbe.ObserveSelection;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual<HResult>(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));

    if aVetoRestore then
    begin
      lLogPath := TPath.GetTempFileName;
      TAccessibilityDiagnostics.Configure(lLogPath);
    end;
    lResult := lSelectionItem.Select;
    lExpectedRow := 1;
    lExpected := E_FAIL;
    if lProbe.fVetoRestore then
    begin
      lExpectedRow := 2;
      lExpected := E_ABORT;
    end;
    Assert.AreEqual(lExpectedRow, lGrid.Row, 'Source row after failed selection');
    Assert.AreEqual(1, lGrid.Col, 'Source column after failed selection');
    if lPeerForm <> nil then
    begin
      Assert.AreEqual(3, lPeer.Row, 'Restore the peer to its own original row');
      Assert.AreEqual(3, lPeer.Col, 'Restore the peer to its own original column');
      Assert.AreEqual(4, lPeer.Selection.Right, 'Restore the peer range anchor column');
      Assert.AreEqual(4, lPeer.Selection.Bottom, 'Restore the peer range anchor row');
    end;
    if aDisjunct then
    begin
      Assert.AreEqual(1, lGrid.RowSelectCount, 'Restore the original disjunct set');
      Assert.IsTrue(lGrid.RowSelect[3]);
      Assert.IsFalse(lGrid.RowSelect[1]);
      Assert.IsFalse(lGrid.RowSelect[2]);
    end else if not aVetoRestore then
    begin
      Assert.AreEqual(3, lGrid.Selection.Right, 'Restore the source range anchor column');
      Assert.AreEqual(3, lGrid.Selection.Bottom, 'Restore the source range anchor row');
    end;
    Assert.AreEqual<HResult>(lExpected, lResult, 'Veto or vetoed rollback result');
    if aVetoRestore then
    begin
      RequireDiagnosticsFlush;
      TAccessibilityDiagnostics.Disable;
      Assert.IsTrue(TFile.ReadAllText(lLogPath).Contains('rollback failed (source restored=False, peer restored=True)'),
        'The rollback failure identifies the grid that could not be restored');
    end;
  finally
    if lLogPath <> '' then
    begin
      TAccessibilityDiagnostics.Disable;
      TFile.Delete(lLogPath);
    end;
    lForm.Free;
    lPeerForm.Free;
    lProbe.Free;
    lPeerProbe.Free;
  end;
end;

procedure EnableSelectionAndScrollSync(aGrid, aPeer: TAdvStringGrid);
begin
  aGrid.SyncGrid.Grid := aPeer;
  aGrid.SyncGrid.SelectionRow := True;
  aGrid.SyncGrid.SelectionColumn := True;
  aGrid.SyncGrid.ScrollVertical := True;
  aGrid.SyncGrid.ScrollHorizontal := True;
end;

function GridPositionAndView(aGrid: TStringGrid): string;
begin
  Result := Format('cell %d,%d view %d,%d', [aGrid.Col, aGrid.Row, aGrid.LeftCol, aGrid.TopRow]);
end;

procedure TAdvStringGridAccessibilityTests.TmsSelectionReportsOutcomeWhenPeerScrollsTargetOut(aVeto: Boolean);
const
  cSourceBefore = 'cell 1,1 view 1,1';
  cPeerBefore = 'cell 5,12 view 4,11';
var
  lCell: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lPeer: TAdvStringGrid;
  lPeerForm: TForm;
  lProbe: TAdvGridSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lResult: HRESULT;
  lSelectionItem: ISelectionItemProvider;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lPeerForm := nil;
  lProbe := TAdvGridSelectionProbe.Create;
  try
    CreateScrollableAdvGridFixture(lPeerForm, lPeer);
    lGrid.Col := 1;
    lGrid.Row := 1;
    lPeer.Height := ScaleValue(75);
    lPeer.ColCount := 12;
    lPeer.RowCount := 60;
    lPeer.Col := 5;
    lPeer.Row := 12;
    lPeer.LeftCol := 4;
    lPeer.TopRow := 11;
    EnableSelectionAndScrollSync(lGrid, lPeer);
    EnableSelectionAndScrollSync(lPeer, lGrid);
    if aVeto then
    begin
      lProbe.fVetoOn := 1;
      lGrid.OnCellChanging := lProbe.ObserveSelection;
    end;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.IsTrue(AdvCellIsVisible(lGrid, 2, 2));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));
    Assert.AreEqual(cSourceBefore, GridPositionAndView(lGrid));
    Assert.AreEqual(cPeerBefore, GridPositionAndView(lPeer));

    lResult := lSelectionItem.Select;
    if aVeto then
    begin
      Assert.AreEqual<HRESULT>(E_FAIL, lResult);
      Assert.AreEqual(cSourceBefore, GridPositionAndView(lGrid), 'Restore the source selection and viewport.');
      Assert.AreEqual(cPeerBefore, GridPositionAndView(lPeer), 'Restore the peer selection and viewport.');
    end else begin
      Assert.AreEqual<HRESULT>(S_OK, lResult);
      Assert.AreEqual(2, lGrid.Col, 'Keep the accepted source column.');
      Assert.AreEqual(2, lGrid.Row, 'Keep the accepted source row.');
      Assert.AreEqual(2, lPeer.Col, 'Keep the accepted peer column.');
      Assert.AreEqual(2, lPeer.Row, 'Keep the accepted peer row.');
    end;
  finally
    lForm.Free;
    lPeerForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.TmsSelectionRestoresViewportWhenCallbackScrollsAndRejects;
var
  lCell: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lProbe: TAdvGridSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lSelectionItem: ISelectionItemProvider;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lProbe := TAdvGridSelectionProbe.Create;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lProbe.fVetoOn := 1;
    lProbe.fScrollOnVeto := True;
    lGrid.OnCellChanging := lProbe.ObserveSelection;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.IsTrue(AdvCellIsVisible(lGrid, 2, 2));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));

    Assert.AreEqual<HRESULT>(E_FAIL, lSelectionItem.Select);
    Assert.AreEqual<NativeInt>(1, Length(lProbe.fAttempts), 'The request must reach the application callback.');
    Assert.AreEqual('cell 1,1 view 1,1', GridPositionAndView(lGrid), 'Restore the selection and viewport.');
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.TmsRejectionRestoresSurvivingGridsWhenTailIsDestroyed;
var
  lCell: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lPeer: TAdvStringGrid;
  lPeerForm: TForm;
  lProbe: TAdvGridSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lResult: HRESULT;
  lSelectionItem: ISelectionItemProvider;
  lTail: TAdvStringGrid;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lPeerForm := nil;
  lProbe := TAdvGridSelectionProbe.Create;
  try
    CreateScrollableAdvGridFixture(lPeerForm, lPeer);
    lGrid.Col := 1;
    lGrid.Row := 1;
    lPeer.RowCount := 24;
    lPeer.Col := 2;
    lPeer.Row := 12;
    lPeer.LeftCol := 1;
    lPeer.TopRow := 11;
    // TMS clears its sync reference when a peer owned by the same form is destroyed.
    lTail := TAdvStringGrid.Create(lPeerForm);
    lTail.Parent := lPeerForm;
    lTail.RowCount := 24;
    lTail.Col := 2;
    lTail.Row := 21;
    EnableSelectionAndScrollSync(lGrid, lPeer);
    EnableSelectionAndScrollSync(lPeer, lTail);
    lProbe.fDestroyOnSelection := lTail;
    lPeer.OnCellChanging := lProbe.ObserveSelection;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));
    lResult := lSelectionItem.Select;
    Assert.IsNull(lProbe.fDestroyOnSelection, 'The selection callback must destroy the tail.');
    Assert.AreEqual('cell 1,1 view 1,1', GridPositionAndView(lGrid));
    Assert.AreEqual('cell 2,12 view 1,11', GridPositionAndView(lPeer));
    Assert.AreEqual<HRESULT>(E_FAIL, lResult, 'A destroyed peer does not make restoration of survivors fail.');
  finally
    lForm.Free;
    lPeerForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.RejectedTmsSelectionRestoresSynchronizationChain(aVetoOn: Integer;
  aVetoAtTail, aCycle, aRaise: Boolean);
var
  lCell: IRawElementProviderSimple;
  lExpected: HRESULT;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lPeer: TAdvStringGrid;
  lPeerForm: TForm;
  lProbe: TAdvGridSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lResult: HRESULT;
  lSelectionItem: ISelectionItemProvider;
  lTail: TAdvStringGrid;
  lTailForm: TForm;

  procedure ConfigurePeer(aPeer: TAdvStringGrid; aCol, aRow: Integer);
  begin
    aPeer.Height := ScaleValue(75);
    aPeer.ColCount := 12;
    aPeer.RowCount := 60;
    aPeer.Col := aCol;
    aPeer.Row := aRow;
    aPeer.LeftCol := Pred(aCol);
    aPeer.TopRow := Pred(aRow);
  end;

  function PositionAndView(aGrid: TStringGrid): string;
  begin
    Result := Format('cell %d,%d view %d,%d', [aGrid.Col, aGrid.Row, aGrid.LeftCol, aGrid.TopRow]);
  end;

  function ChainState: string;
  begin
    Result := PositionAndView(lGrid) + ' / ' + PositionAndView(lPeer) + ' / ' + PositionAndView(lTail);
  end;

const
  cOriginal = 'cell 1,1 view 1,1 / cell 5,12 view 4,11 / cell 7,21 view 6,20';
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lPeerForm := nil;
  lTailForm := nil;
  lProbe := TAdvGridSelectionProbe.Create;
  try
    CreateScrollableAdvGridFixture(lPeerForm, lPeer);
    CreateScrollableAdvGridFixture(lTailForm, lTail);
    lGrid.Col := 1;
    lGrid.Row := 1;
    ConfigurePeer(lPeer, 5, 12);
    ConfigurePeer(lTail, 7, 21);
    lGrid.SyncGrid.Grid := lPeer;
    lGrid.SyncGrid.SelectionRow := True;
    lGrid.SyncGrid.SelectionColumn := True;
    lGrid.SyncGrid.ScrollVertical := True;
    lGrid.SyncGrid.ScrollHorizontal := True;
    lPeer.SyncGrid.Grid := lTail;
    lPeer.SyncGrid.SelectionRow := True;
    lPeer.SyncGrid.SelectionColumn := True;
    lPeer.SyncGrid.ScrollVertical := True;
    lPeer.SyncGrid.ScrollHorizontal := True;
    if aCycle then
    begin
      lTail.SyncGrid.Grid := lGrid;
      lTail.SyncGrid.SelectionRow := True;
      lTail.SyncGrid.SelectionColumn := True;
      lTail.SyncGrid.ScrollVertical := True;
    end;
    lExpected := E_FAIL;
    if aRaise then
    begin
      lProbe.fRaiseOn := aVetoOn;
      lExpected := E_UNEXPECTED;
    end else begin
      lProbe.fVetoOn := aVetoOn;
    end;
    if aVetoAtTail then
    begin
      lTail.OnCellChanging := lProbe.ObserveSelection;
    end else begin
      lGrid.OnCellChanging := lProbe.ObserveSelection;
    end;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));
    Assert.AreEqual(cOriginal, ChainState, 'Each grid must start with an independent viewport.');
    lResult := lSelectionItem.Select;
    Assert.AreEqual(cOriginal, ChainState, 'Rollback must restore the selection and viewport of every grid.');
    Assert.AreEqual<HRESULT>(lExpected, lResult, 'Report the callback failure wherever it occurred in the chain.');
  finally
    lForm.Free;
    lPeerForm.Free;
    lTailForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.TmsSynchronizationNotifiesVclPeerOnMoveAndRestore(aVeto: Boolean);
var
  lCell: IRawElementProviderSimple;
  lExpected: HRESULT;
  lExpectedCalls: string;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lPeer: TStringGrid;
  lPeerProbe: TVclPeerSelectionProbe;
  lProbe: TAdvGridSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lSelectionItem: ISelectionItemProvider;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lProbe := TAdvGridSelectionProbe.Create;
  lPeerProbe := TVclPeerSelectionProbe.Create;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lPeer := TStringGrid.Create(lForm);
    lPeer.Parent := lForm;
    lPeer.Col := 1;
    lPeer.Row := 1;
    lGrid.SyncGrid.Grid := lPeer;
    lGrid.SyncGrid.SelectionRow := True;
    lGrid.SyncGrid.SelectionColumn := True;
    lPeer.OnSelectCell := lPeerProbe.ObserveSelection;
    lPeer.OnClick := lPeerProbe.ObserveClick;
    lExpected := S_OK;
    lExpectedCalls := 'select 1,2 / click 1,2 / select 2,2 / click 2,2';
    if aVeto then
    begin
      lProbe.fVetoOn := 2;
      lGrid.OnCellChanging := lProbe.ObserveSelection;
      lExpected := E_FAIL;
      lExpectedCalls := 'select 1,2 / click 1,2 / select 1,1 / click 1,1';
    end;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));
    Assert.AreEqual<HRESULT>(lExpected, lSelectionItem.Select);
    Assert.AreEqual(lExpectedCalls, string.Join(' / ', lPeerProbe.fCalls),
      'The VCL peer must notify selection and click handlers in the same order for both moves.');
  finally
    lForm.Free;
    lPeerProbe.Free;
    lProbe.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.RejectedTmsSelectionDoesNotPublishIntermediateCell(aFocusPeer: Boolean);
var
  lApi: IAdvStringGridTestUiaApi;
  lCell: IRawElementProviderSimple;
  lEventCount: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lPeer: TAdvStringGrid;
  lProbe: TAdvGridSelectionProbe;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderFragment;
  lSelectionItem: ISelectionItemProvider;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lProbe := TAdvGridSelectionProbe.Create;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lPeer := TAdvStringGrid.Create(lForm);
    lPeer.Parent := lForm;
    lPeer.SetBounds(8, 100, 200, 80);
    lPeer.Col := 1;
    lPeer.Row := 1;
    lGrid.SyncGrid.Grid := lPeer;
    lGrid.SyncGrid.SelectionRow := True;
    lGrid.SyncGrid.SelectionColumn := True;
    lForm.Show;
    if aFocusPeer then
    begin
      lProbe.fNotifyGrid := lPeer;
    end else begin
      lProbe.fNotifyGrid := lGrid;
    end;
    lProbe.fNotifyGrid.SetFocus;
    Assert.AreEqual<HWND>(lProbe.fNotifyGrid.Handle, GetFocus);
    lApi := TAdvStringGridTestUiaApi.Create(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(lForm, TmsRegistry);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lProvider));
    Assert.IsTrue(Supports(lProvider, IRawElementProviderFragment, lRoot));
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lRoot), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 2, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));
    lProbe.fVetoOn := 2;
    lGrid.OnCellChanging := lProbe.ObserveSelection;

    lEventCount := lApi.GridEventCount;
    Assert.AreEqual<HRESULT>(E_FAIL, lSelectionItem.Select);
    Application.ProcessMessages;
    Assert.AreEqual(1, lGrid.Row);
    Assert.AreEqual(1, lPeer.Row);
    Assert.AreEqual(lEventCount, lApi.GridEventCount, 'No focus or selection event for the intermediate item');

    lGrid.OnCellChanging := nil;
    lProbe.fNotifyGrid.Col := 2;
    lProbe.fNotifyGrid.Perform(CM_CHANGED, 0, 0);
    Assert.AreEqual(lEventCount + 2, lApi.GridEventCount, 'The next grid move publishes focus and selection');
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvGridPasswordProbe.GetEditorType(aSender: TObject; aCol, aRow: Integer; var aEditor: TEditorType);
begin
  if (aCol = 1) and (aRow = 1) then
  begin
    aEditor := edPassword;
  end;
end;

procedure TAdvStringGridAccessibilityTests.PasswordCellDisclosureMatrix(aShape: Integer);
const
  cSecret = 'synthetic-grid-cell-password';
var
  lAccessible: IAccessible;
  lCell: IRawElementProviderSimple;
  lColumnGrid: TAdvColumnGrid;
  lDisclose: Boolean;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lMasked: Boolean;
  lProbe: TAdvGridPasswordProbe;
  lProvider: IAccessibilityProviderNode;
  lText: WideString;
  lValue: OleVariant;
  lValueProvider: IValueProvider;

  procedure CheckMap(const aCommand: string; aHasSecret, aOptIn: Boolean);
  var
    lRequest: string;
    lResponse: string;
  begin
    lRequest := '{"cmd":"' + aCommand + '","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle));
    if aOptIn then
    begin
      lRequest := lRequest + ',"includeMaskedText":true';
    end;
    lResponse := TAccessibilityAgentBridge.Execute(lRequest + '}');
    Assert.Contains(lResponse, '"ok":true');
    Assert.AreEqual(aHasSecret, lResponse.Contains(cSecret), aCommand + ' disclosure');
  end;

begin
  if aShape in [2, 3] then
  begin
    CreateAdvGridFixture(lForm, lGrid, TAdvColumnGridDescendant);
  end else begin
    CreateAdvGridFixture(lForm, lGrid);
  end;
  lProbe := TAdvGridPasswordProbe.Create;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lGrid.Cells[1, 1] := cSecret;
    lGrid.PasswordChar := '#';
    case aShape of
      0: lGrid.DefaultEditor := edPassword;
      1: lGrid.OnGetEditorType := lProbe.GetEditorType;
      2, 3:
        begin
          lColumnGrid := lGrid as TAdvColumnGrid;
          while lColumnGrid.Columns.Count < lGrid.ColCount do
          begin
            lColumnGrid.Columns.Add;
          end;
          lGrid.FloatFormat := '0.00';
          lColumnGrid.Columns[1].FloatFormat := '0.000';
          if aShape = 2 then
          begin
            lColumnGrid.Columns[1].Editor := edPassword;
          end else begin
            lColumnGrid.Columns[1].Password := True;
          end;
        end;
      4: lGrid.OnIsPasswordCell := lProbe.IsPasswordCell;
      6: lGrid.Cells[1, 1] := '<CONTROL TYPE="PASSWORD" ID="entry" VALUE="' + cSecret + '">';
    end;
    lMasked := aShape <> 5;
    lDisclose := not lMasked or TAccessibilityEditProtection.ProcessAllowsReadback;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.AreEqual(lDisclose, ProviderStringProperty(FragmentFromSimple(lCell), UIA_NamePropertyId).Contains(cSecret),
      'UIA Name disclosure');
    Assert.AreEqual(lMasked, ProviderIntProperty(FragmentFromSimple(lCell), UIA_IsPasswordPropertyId) <> 0);
    Assert.AreEqual(S_OK, lCell.GetPropertyValue(UIA_ValueValuePropertyId, lValue));
    Assert.AreEqual(lMasked and lDisclose, VarToStr(lValue).Contains(cSecret), 'UIA Value disclosure');
    if lMasked then
    begin
      Assert.IsTrue(Supports(ProviderPattern(FragmentFromSimple(lCell), UIA_ValuePatternId), IValueProvider,
        lValueProvider));
      Assert.AreEqual(S_OK, lValueProvider.Get_Value(lText));
      Assert.AreEqual(lDisclose, string(lText).Contains(cSecret), 'UIA Value pattern disclosure');
    end;
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lCell);
    if lDisclose then
    begin
      Assert.AreEqual(S_OK, lAccessible.Get_accName(CHILDID_SELF, lText));
    end else begin
      Assert.AreEqual(S_FALSE, lAccessible.Get_accName(CHILDID_SELF, lText));
    end;
    Assert.AreEqual(lDisclose, string(lText).Contains(cSecret), 'MSAA Name disclosure');
    if lMasked then
    begin
      Assert.AreEqual(S_OK, lAccessible.Get_accValue(CHILDID_SELF, lText));
    end else begin
      Assert.AreEqual(S_FALSE, lAccessible.Get_accValue(CHILDID_SELF, lText));
    end;
    Assert.AreEqual(lMasked and lDisclose, string(lText).Contains(cSecret), 'MSAA Value disclosure');

    CheckMap('form.map', lDisclose, False);
    CheckMap('form.map', True, True);
    CheckMap('form.map', lDisclose, False);
    CheckMap('provider.map', lDisclose, False);
    CheckMap('provider.map', True, True);
    CheckMap('provider.map', lDisclose, False);
    TAccessibilityManager.Install(lForm, TmsRegistry);
    try
      CheckMap('provider.map', lDisclose, False);
      CheckMap('provider.map', True, True);
      CheckMap('provider.map', lDisclose, False);
    finally
      TAccessibilityManager.Uninstall;
    end;

    lGrid.Options := lGrid.Options + [goRowSelect];
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.AreEqual(lDisclose, ProviderStringProperty(FragmentFromSimple(lCell), UIA_NamePropertyId).Contains(cSecret),
      'VCL fallback row Name disclosure');
    if aShape in [2, 3] then
    begin
      Assert.AreEqual('0.00', lGrid.FloatFormat, 'Accessibility queries must preserve the active editor format.');
    end;
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;


procedure TAdvGridPasswordProbe.MaskStoredCell(aSender: TObject; aRow, aCol: Integer; var aMasked: Boolean);
begin
  aMasked := (aRow = MaskedRow) and (aCol = MaskedColumn);
end;

function GridMap(aForm: TForm; const aCommand: string; aOptIn: Boolean = False): string;
var
  lRequest: string;
begin
  lRequest := '{"cmd":"' + aCommand + '","target":"handle","handle":' + UIntToStr(NativeUInt(aForm.Handle));
  if aOptIn then
  begin
    lRequest := lRequest + ',"includeMaskedText":true';
  end;
  Result := TAccessibilityAgentBridge.Execute(lRequest + '}');
  Assert.Contains(Result, '"ok":true');
end;

procedure AssertGridCellDisclosure(const aCell: IRawElementProviderSimple; const aSecret: string;
  aMasked: Boolean);
var
  lAccessible: IAccessible;
  lDisclose: Boolean;
  lPattern: IUnknown;
  lText: WideString;
  lValue: OleVariant;
  lValueProvider: IValueProvider;
begin
  lDisclose := not aMasked or TAccessibilityEditProtection.ProcessAllowsReadback;
  Assert.AreEqual(S_OK, aCell.GetPropertyValue(UIA_IsPasswordPropertyId, lValue));
  Assert.AreEqual(aMasked, Boolean(lValue), 'UIA IsPassword');
  Assert.AreEqual(S_OK, aCell.GetPropertyValue(UIA_NamePropertyId, lValue));
  Assert.AreEqual(lDisclose, VarToStr(lValue).Contains(aSecret), 'UIA Name');
  Assert.AreEqual(S_OK, aCell.GetPropertyValue(UIA_ValueValuePropertyId, lValue));
  Assert.AreEqual(aMasked and lDisclose, VarToStr(lValue).Contains(aSecret), 'UIA Value property');
  Assert.AreEqual(S_OK, aCell.GetPatternProvider(UIA_ValuePatternId, lPattern));
  Assert.AreEqual(aMasked, Supports(lPattern, IValueProvider, lValueProvider), 'UIA Value pattern');
  if aMasked then
  begin
    Assert.AreEqual(S_OK, lValueProvider.Get_Value(lText));
    Assert.AreEqual(lDisclose, string(lText).Contains(aSecret), 'UIA Value');
  end;
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(aCell);
  Assert.IsTrue(Succeeded(lAccessible.Get_accName(CHILDID_SELF, lText)));
  Assert.AreEqual(lDisclose, string(lText).Contains(aSecret), 'MSAA Name');
  Assert.IsTrue(Succeeded(lAccessible.Get_accValue(CHILDID_SELF, lText)));
  Assert.AreEqual(aMasked and lDisclose, string(lText).Contains(aSecret), 'MSAA Value');
end;

procedure TAdvStringGridAccessibilityTests.PasswordCellCoordinatesFollowStoredText(aShape: Integer;
  aUseTmsProvider: Boolean);
const
  cPublic = 'synthetic-visible-neighbor';
  cSecret = 'synthetic-remapped-password';
var
  lCell: IRawElementProviderSimple;
  lDisplayCol: Integer;
  lDisplayRow: Integer;
  lDisclose: Boolean;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridPattern: IGridProvider;
  lProbe: TAdvGridPasswordProbe;
  lPublicCol: Integer;
  lQueryCol: Integer;
  lRegistry: IAccessibilityAdapterRegistry;
  lRoot: IAccessibilityProviderNode;
  lSelectedCell: IRawElementProviderSimple;
  lSelection: PSafeArray;
  lSelectionPattern: ISelectionProvider;
  lSelected: IUnknown;
  lIndex: LongInt;
  lAccessible: IAccessible;
  lText: WideString;
begin
  CreateAdvGridFixture(lForm, lGrid);
  lProbe := TAdvGridPasswordProbe.Create;
  try
    lGrid.UnHideColumn(3);
    lGrid.UnHideRow(3);
    lGrid.SplitCells(1, 2);
    lDisplayRow := 1;
    lProbe.MaskedColumn := 2;
    lProbe.MaskedRow := lDisplayRow;
    lPublicCol := 3;
    lGrid.GridCells[2, 1] := cSecret;
    lGrid.GridCells[lPublicCol, 1] := cPublic;
    case aShape of
      0: lGrid.HideColumn(1);
      1: lGrid.HideColumn(4);
      2:
        begin
          lGrid.MoveColumn(2, 1);
          lProbe.MaskedColumn := 1;
        end;
      3:
        begin
          lGrid.GridCells[2, 2] := cSecret;
          lGrid.GridCells[lPublicCol, 2] := cPublic;
          lGrid.HideRow(1);
        end;
      4:
        begin
          lGrid.Cells[1, 1] := cSecret;
          lGrid.MergeCells(1, 1, 2, 1);
        end;
      5:
        begin
          lGrid.Cells[2, 1] := 'ordinary';
          lGrid.Cells[0, 1] := cSecret;
          lProbe.MaskedColumn := 0;
        end;
    end;
    lGrid.OnIsPasswordCell := lProbe.MaskStoredCell;
    lDisplayCol := lGrid.DisplColIndex(lProbe.MaskedColumn);
    if not (aShape in [4, 5]) then
    begin
      lGrid.Col := lDisplayCol;
    end else begin
      lGrid.Col := 1;
    end;
    lGrid.Row := lDisplayRow;
    if aShape = 4 then
    begin
      lDisplayCol := 1;
    end;
    Assert.IsTrue(TAccessibilityGridText.HintCellIsMasked(lGrid, CenterPoint(lGrid.CellRect(lDisplayCol, lDisplayRow))),
      'Hit-tested display cell');
    lRegistry := nil;
    if aUseTmsProvider then
    begin
      lRegistry := TmsRegistry;
    end;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lRoot.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    lQueryCol := lProbe.MaskedColumn;
    if aUseTmsProvider then
    begin
      lQueryCol := lDisplayCol;
      lPublicCol := lGrid.DisplColIndex(lPublicCol);
    end;
    Assert.AreEqual(S_OK, lGridPattern.GetItem(lDisplayRow, lQueryCol, lCell));
    AssertGridCellDisclosure(lCell, cSecret, True);
    if aShape = 4 then
    begin
      Assert.AreEqual(S_OK, lGridPattern.GetItem(lDisplayRow, 1, lCell));
      AssertGridCellDisclosure(lCell, cSecret, True);
    end;
    Assert.AreEqual(S_OK, lGridPattern.GetItem(lDisplayRow, lPublicCol, lCell));
    AssertGridCellDisclosure(lCell, cPublic, False);
    TAccessibilityManager.Install(lForm, lRegistry);
    try
      lDisclose := TAccessibilityEditProtection.ProcessAllowsReadback;
      Assert.AreEqual(lDisclose, GridMap(lForm, 'provider.map').Contains(cSecret));
      if aShape <> 5 then
      begin
        Assert.AreEqual(lDisclose, GridMap(lForm, 'form.map').Contains(cSecret));
        Assert.Contains(GridMap(lForm, 'form.map', True), cSecret);
      end;
    finally
      TAccessibilityManager.Uninstall;
    end;
    if aUseTmsProvider then
    begin
      Exit;
    end;
    lGrid.Options := lGrid.Options + [goRowSelect];
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lRoot.FragmentProvider), UIA_SelectionPatternId),
      ISelectionProvider, lSelectionPattern));
    Assert.AreEqual(S_OK, lSelectionPattern.GetSelection(lSelection));
    try
      Assert.IsNotNull(lSelection);
      lIndex := 0;
      Assert.AreEqual(S_OK, SafeArrayGetElement(lSelection, lIndex, lSelected));
      Assert.IsTrue(Supports(lSelected, IRawElementProviderSimple, lSelectedCell));
      lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lSelectedCell);
      Assert.IsTrue(Succeeded(lAccessible.Get_accName(CHILDID_SELF, lText)));
      Assert.IsTrue(lDisclose or not string(lText).Contains(cSecret), 'Row selection MSAA Name');
      Assert.IsTrue(lDisclose or not ProviderStringProperty(FragmentFromSimple(lSelectedCell), UIA_NamePropertyId)
        .Contains(cSecret), 'Row selection UIA Name');
    finally
      Assert.AreEqual(S_OK, SafeArrayDestroy(lSelection));
    end;
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.DisplayPasswordCellProtectsInplaceEditor(aUseTmsProvider: Boolean;
  aOtherIndex: Integer);
const
  cSecret = 'synthetic-display-password-editor';
  cTyped = 'synthetic-typed-password-editor';
  cOrdinary = 'synthetic-ordinary-editor';
  cOtherEditors: array[0..3] of TEditorType = (edComboList, edCheckBox, edDateEdit, edSpinEdit);
var
  lAccessible: IAccessible;
  lApi: IAdvStringGridTestUiaApi;
  lDisclose: Boolean;
  lDone: Boolean;
  lEditor: TInplaceEdit;
  lEditorHandle: HWND;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lOtherEditor: TEditorType;
  lOtherName: string;
  lProbe: TAdvGridPasswordProbe;
  lRegistry: IAccessibilityAdapterRegistry;
  lUiaEditor: IRawElementProviderSimple;
  lText: WideString;
  lValue: OleVariant;

  procedure TypePassword;
  var
    lKey: Char;
  begin
    lEditor.SelectAll;
    for lKey in cTyped do
    begin
      SendMessage(lEditorHandle, WM_CHAR, Ord(lKey), 0);
    end;
    Assert.AreEqual(cTyped, lEditor.Text, 'Typing must reach the TMS edit buffer');
  end;

  procedure CheckInactiveEditor(const aStep: string);
  begin
    Assert.IsTrue(GetWindowLong(lEditorHandle, GWL_STYLE) and WS_VISIBLE = 0, aStep + ' must hide NormalEdit');
    Assert.AreEqual(S_OK, lUiaEditor.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual('', VarToStr(lValue), aStep + ' UIA Name');
    Assert.AreEqual(S_OK, lUiaEditor.GetPropertyValue(UIA_ValueValuePropertyId, lValue));
    Assert.AreEqual('', VarToStr(lValue), aStep + ' UIA Value');
    lText := '';
    lAccessible.Get_accName(CHILDID_SELF, lText);
    Assert.AreEqual('', string(lText), aStep + ' MSAA Name');
    lText := '';
    lAccessible.Get_accValue(CHILDID_SELF, lText);
    Assert.AreEqual('', string(lText), aStep + ' MSAA Value');
    Assert.IsFalse(GridMap(lForm, 'form.map').Contains(cTyped), aStep + ' form.map');
    Assert.IsFalse(GridMap(lForm, 'form.map', True).Contains(cTyped), aStep + ' opted-in form.map');
    if not lDisclose then
    begin
      Assert.IsFalse(GridMap(lForm, 'provider.map').Contains(cTyped), aStep + ' provider.map');
    end;
  end;

begin
  CreateAdvGridFixture(lForm, lGrid);
  lProbe := TAdvGridPasswordProbe.Create;
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lGrid.Cells[1, 1] := cSecret;
    lGrid.Cells[2, 1] := cOrdinary;
    lGrid.UnHideColumn(3);
    lGrid.Cells[3, 1] := 'combo';
    lGrid.Cells[4, 1] := 'False';
    lGrid.Cells[3, 2] := DateToStr(Date);
    lGrid.Cells[4, 2] := '5';
    lGrid.OnIsPasswordCell := lProbe.IsPasswordCell;
    lGrid.OnGetEditorType := lProbe.MixedEditorType;
    lGrid.Options := lGrid.Options + [goEditing];
    lForm.Show;
    lForm.ActiveControl := lGrid;
    Application.ProcessMessages;
    lRegistry := nil;
    if aUseTmsProvider then
    begin
      lRegistry := TmsRegistry;
    end;
    lApi := TAdvStringGridTestUiaApi.Create(True, True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(lForm, lRegistry);
    lGrid.Col := 2;
    lGrid.EditorMode := True;
    lEditor := TAdvGridAccess(lGrid).InplaceEditor; //PALOFF STWA6 test access to the vendor editor
    Assert.IsNotNull(lEditor);
    Assert.AreEqual<LRESULT>(0, SendMessage(lEditor.Handle, EM_GETPASSWORDCHAR, 0, 0));
    lEditorHandle := lEditor.Handle;
    Assert.AreEqual(cOrdinary, lEditor.Text);
    Assert.AreEqual<LRESULT>(1, SendMessage(lEditor.Handle, WM_GETOBJECT, 0, UiaRootObjectId), 'Editor HWND UIA');
    lUiaEditor := lApi.LastDirectProvider;
    Assert.IsNotNull(lUiaEditor);
    Assert.AreEqual(S_OK, lUiaEditor.GetPropertyValue(UIA_ValueValuePropertyId, lValue));
    Assert.AreEqual(cOrdinary, VarToStr(lValue));
    Assert.AreEqual(S_OK, AccessibleObjectFromWindow(lEditor.Handle, OBJID_CLIENT, IAccessible, lAccessible));
    Assert.AreEqual(S_OK, lAccessible.Get_accValue(CHILDID_SELF, lText));
    Assert.AreEqual(cOrdinary, string(lText));

    lGrid.EditorMode := False;
    lGrid.Col := 1;
    lGrid.EditorMode := True;
    Assert.AreEqual(lEditorHandle, lEditor.Handle, 'TMS must reuse the in-place editor HWND');
    Assert.AreEqual(cSecret, lEditor.Text);
    TypePassword;
    lDisclose := TAccessibilityEditProtection.ProcessAllowsReadback;
    Assert.AreEqual(lDisclose, GridMap(lForm, 'form.map').Contains(cTyped), 'Editor form.map');
    Assert.Contains(GridMap(lForm, 'form.map', True), '"value":"' + cTyped + '"');
    if not lDisclose then
    begin
      Assert.IsFalse(GridMap(lForm, 'form.map', True).Contains('"accessibleName":"' + cTyped + '"'));
    end;
    Assert.AreEqual(S_OK, lUiaEditor.GetPropertyValue(UIA_IsPasswordPropertyId, lValue));
    Assert.IsTrue(Boolean(lValue));
    Assert.AreEqual(S_OK, lUiaEditor.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(lDisclose, VarToStr(lValue).Contains(cTyped), 'Retained editor HWND UIA Name');
    Assert.AreEqual(S_OK, lUiaEditor.GetPropertyValue(UIA_ValueValuePropertyId, lValue));
    Assert.AreEqual(lDisclose, VarToStr(lValue).Contains(cTyped), 'Retained editor HWND UIA Value');
    Assert.IsTrue(Succeeded(lAccessible.Get_accName(CHILDID_SELF, lText)));
    Assert.AreEqual(lDisclose, string(lText).Contains(cTyped), 'Retained editor HWND MSAA Name');
    Assert.IsTrue(Succeeded(lAccessible.Get_accValue(CHILDID_SELF, lText)));
    Assert.AreEqual(lDisclose, string(lText).Contains(cTyped), 'Retained editor HWND MSAA Value');

    lApi.ClearPropertyEventText;
    lGrid.EditorMode := False;
    lDone := True;
    Application.OnIdle(Application, lDone);
    if not lDisclose then
    begin
      Assert.IsFalse(lApi.PropertyEventContains(cTyped), 'Closing editor published the password text');
    end;
    lOtherEditor := cOtherEditors[aOtherIndex];
    lOtherName := GetEnumName(TypeInfo(TEditorType), Ord(lOtherEditor));
    lGrid.Row := 1 + (aOtherIndex div 2);
    lGrid.Col := 3 + (aOtherIndex mod 2);
    lGrid.SetFocus;
    lGrid.EditorMode := True;
    Assert.AreEqual(Ord(lOtherEditor), Ord(lGrid.CurrentEditor), lOtherName + ' must open');
    Assert.AreEqual(cTyped, lEditor.Text, lOtherName + ' must leave the dormant password buffer in place');
    CheckInactiveEditor(lOtherName);
    lGrid.HideCellEdit;
    lGrid.EditorMode := False;
    lGrid.SetFocus;
    lGrid.Row := 1;
    lGrid.Col := 2;
    CheckInactiveEditor('Closed editor');
    lGrid.EditorMode := True;
    Assert.IsTrue(lGrid.CellEditor = lEditor, 'The normal editor must be active again');
    Assert.IsTrue(IsWindowVisible(lEditorHandle), 'The normal editor must be visible again');
    Assert.AreEqual(lEditorHandle, lEditor.Handle, 'Normal editing must reuse the same HWND');
    Assert.AreEqual(cOrdinary, lEditor.Text, 'Grid must reload the ordinary value');
    Assert.AreEqual(S_OK, lUiaEditor.GetPropertyValue(UIA_ValueValuePropertyId, lValue));
    Assert.AreEqual(cOrdinary, VarToStr(lValue), 'UIA Value after an ordinary cell reload');
    Assert.AreEqual(S_OK, lAccessible.Get_accValue(CHILDID_SELF, lText));
    Assert.AreEqual(cOrdinary, string(lText), 'MSAA Value after an ordinary cell reload');
    if not lDisclose then
    begin
      Assert.IsFalse(lApi.PropertyEventContains(cTyped), 'Editor transitions published the password text');
    end;
    TAccessibilityManager.Uninstall;
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lUiaEditor.GetPropertyValue(UIA_ValueValuePropertyId, lValue));
  finally
    TAccessibilityManager.Uninstall;
    lApi.ReleaseRecordedProviders;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvGridPasswordProbe.MixedEditorType(aSender: TObject; aCol, aRow: Integer; var aEditor: TEditorType);
begin
  if aRow = 1 then
  begin
    case aCol of
      3: aEditor := edComboList;
      4: aEditor := edCheckBox;
    end;
  end else if aRow = 2 then
  begin
    case aCol of
      3: aEditor := edDateEdit;
      4: aEditor := edSpinEdit;
    end;
  end;
end;

procedure TAdvGridPasswordProbe.IsPasswordCell(aSender: TObject; aRow, aCol: Integer; var aMasked: Boolean);
begin
  aMasked := (aRow = 1) and (aCol = 1);
end;

procedure TAdvGridPasswordProbe.IsPasswordHeader(aSender: TObject; aRow, aCol: Integer; var aMasked: Boolean);
begin
  aMasked := (aRow = 0) and (aCol = 1);
end;

procedure TAdvStringGridAccessibilityTests.DeclaredMergedHeadersUseVisibleRepresentativesAndRedactText;
const
  cSecret = 'Secret column header';
var
  lAccessible: IAccessible;
  lArray: PSafeArray;
  lCell: IRawElementProviderSimple;
  lExpected: string;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lHeader: IRawElementProviderSimple;
  lHeaderFragment: IRawElementProviderFragment;
  lHeaderItem: IGridItemProvider;
  lIndex: LongInt;
  lOtherHeader: IRawElementProviderSimple;
  lProbe: TAdvGridPasswordProbe;
  lProvider: IAccessibilityProviderNode;
  lSpan: Integer;
  lTable: ITableProvider;
  lTableItem: ITableItemProvider;
  lText: WideString;
  lUpper: LongInt;
  lUnknown: IUnknown;
  lValue: IValueProvider;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  lProbe := TAdvGridPasswordProbe.Create;
  try
    lGrid.MergeCells(1, 0, 3, 1);
    lGrid.Cells[1, 0] := '<b>' + cSecret + '</b>';
    lGrid.Cells[4, 0] := 'Other column';
    lGrid.Cells[0, 3] := 'Visible row heading';
    lGrid.Cells[2, 3] := 'Visible data';
    lGrid.OnIsPasswordCell := lProbe.IsPasswordHeader;
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], [0]);
    lGrid.HideColumn(1);
    lGrid.HideRow(2);
    lGrid.Width := ScaleValue(395);
    lForm.Show;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_GridPatternId), IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(0, 1, lHeader));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(0, 2, lOtherHeader));
    Assert.IsTrue(lHeader = lOtherHeader, 'Both visible columns must resolve to the merged header.');
    lHeaderFragment := FragmentFromSimple(lHeader);
    Assert.AreEqual(UIA_HeaderItemControlTypeId, ProviderIntProperty(lHeaderFragment, UIA_ControlTypePropertyId));
    Assert.IsTrue(Supports(ProviderPattern(lHeaderFragment, UIA_GridItemPatternId), IGridItemProvider, lHeaderItem));
    Assert.AreEqual<HRESULT>(S_OK, lHeaderItem.Get_ColumnSpan(lSpan));
    Assert.AreEqual(2, lSpan);
    lExpected := '';
    if TAccessibilityEditProtection.ProcessAllowsReadback then
    begin
      lExpected := cSecret;
    end;
    Assert.AreEqual(lExpected, ProviderStringProperty(lHeaderFragment, UIA_NamePropertyId));
    Assert.AreNotEqual(0, ProviderIntProperty(lHeaderFragment, UIA_IsPasswordPropertyId));
    Assert.AreEqual(lExpected, ProviderStringProperty(lHeaderFragment, UIA_ValueValuePropertyId));
    Assert.IsTrue(Supports(ProviderPattern(lHeaderFragment, UIA_ValuePatternId), IValueProvider, lValue));
    Assert.AreEqual<HRESULT>(S_OK, lValue.Get_Value(lText));
    Assert.AreEqual(lExpected, string(lText));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lHeader);
    Assert.AreEqual<HRESULT>(Ord(lExpected = ''), lAccessible.Get_accName(CHILDID_SELF, lText));
    Assert.AreEqual(lExpected, string(lText));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accValue(CHILDID_SELF, lText));
    Assert.AreEqual(lExpected, string(lText));

    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 1, lCell));
    Assert.AreEqual('Visible data', ProviderStringProperty(FragmentFromSimple(lCell), UIA_NamePropertyId));
    Assert.IsTrue(Supports(ProviderPattern(FragmentFromSimple(lCell), UIA_TableItemPatternId),
      ITableItemProvider, lTableItem));
    lIndex := 0;
    Assert.AreEqual<HRESULT>(S_OK, lTableItem.GetColumnHeaderItems(lArray));
    try
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetUBound(lArray, 1, lUpper));
      Assert.AreEqual(0, lUpper);
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetElement(lArray, lIndex, lUnknown));
      Assert.IsTrue(Supports(lUnknown, IRawElementProviderSimple, lOtherHeader));
      Assert.IsTrue(lHeader = lOtherHeader);
    finally
      SafeArrayDestroy(lArray);
    end;
    Assert.AreEqual<HRESULT>(S_OK, lTableItem.GetRowHeaderItems(lArray));
    try
      lUnknown := nil;
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetElement(lArray, lIndex, lUnknown));
      Assert.IsTrue(Supports(lUnknown, IRawElementProviderSimple, lOtherHeader));
      Assert.AreEqual('Visible row heading', ProviderStringProperty(FragmentFromSimple(lOtherHeader), UIA_NamePropertyId));
    finally
      SafeArrayDestroy(lArray);
    end;
    Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_TablePatternId), ITableProvider, lTable));
    Assert.AreEqual<HRESULT>(S_OK, lTable.GetColumnHeaders(lArray));
    try
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetUBound(lArray, 1, lUpper));
      Assert.AreEqual(4, lUpper, 'Skip the corner and hidden column and return the merge only once.');
    finally
      SafeArrayDestroy(lArray);
    end;
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.MaskedCellReadbackUsesTheGridPasswordRule;
var
  lCell: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lIndex: LongInt;
  lProbe: TAdvGridPasswordProbe;
  lProvider: IAccessibilityProviderNode;
  lSelected: IUnknown;
  lSelectedCell: IRawElementProviderSimple;
  lSelection: PSafeArray;
  lSelectionPattern: ISelectionProvider;
  lExpected: string;
begin
  CreateAdvGridFixture(lForm, lGrid);
  lProbe := TAdvGridPasswordProbe.Create;
  try
    lGrid.OnIsPasswordCell := lProbe.IsPasswordCell;
    lGrid.Col := 1;
    lGrid.Row := 1;
    lExpected := '';
    if TAccessibilityEditProtection.ProcessAllowsReadback then
    begin
      lExpected := 'Alice';
    end;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_GridPatternId), IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.AreEqual(lExpected, ProviderStringProperty(FragmentFromSimple(lCell), UIA_NamePropertyId));
    Assert.AreNotEqual(0, ProviderIntProperty(FragmentFromSimple(lCell), UIA_IsPasswordPropertyId));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 2, lCell));
    Assert.AreEqual('Zazolc gesla jazn', ProviderStringProperty(FragmentFromSimple(lCell), UIA_NamePropertyId));

    Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_SelectionPatternId), ISelectionProvider, lSelectionPattern));
    Assert.AreEqual(S_OK, lSelectionPattern.GetSelection(lSelection));
    try
      Assert.IsNotNull(lSelection);
      lIndex := 0;
      Assert.AreEqual(S_OK, SafeArrayGetElement(lSelection, lIndex, lSelected));
      Assert.IsTrue(Supports(lSelected, IRawElementProviderSimple, lSelectedCell));
      Assert.AreEqual(lExpected, ProviderStringProperty(FragmentFromSimple(lSelectedCell), UIA_NamePropertyId));
    finally
      SafeArrayDestroy(lSelection);
    end;
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderSelectionReturnsCurrentCell;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lSelectedFragment: IRawElementProviderFragment;
  lSelectedSimple: IRawElementProviderSimple;
  lSelectedUnknown: IUnknown;
  lSelection: PSafeArray;
  lSelectionIndex: LongInt;
  lSelectionProvider: ISelectionProvider;
begin
  CreateAdvGridFixture(lForm, lGrid);
  try
    lGrid.Col := 1;
    lGrid.Row := 1;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_SelectionPatternId);
    Assert.IsTrue(Supports(lPattern, ISelectionProvider, lSelectionProvider));

    lSelection := nil;
    Assert.AreEqual(S_OK, lSelectionProvider.GetSelection(lSelection));
    try
      Assert.IsNotNull(lSelection);
      lSelectionIndex := 0;
      Assert.AreEqual(S_OK, SafeArrayGetElement(lSelection, lSelectionIndex, lSelectedUnknown));
      Assert.IsTrue(Supports(lSelectedUnknown, IRawElementProviderSimple, lSelectedSimple));
      lSelectedFragment := FragmentFromSimple(lSelectedSimple);
      Assert.AreEqual('Alice', ProviderStringProperty(lSelectedFragment, UIA_NamePropertyId));
    finally
      if lSelection <> nil then
      begin
        SafeArrayDestroy(lSelection);
      end;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderGridPatternGetItemReturnsValidOffscreenCells;
var
  lCellFragment: IRawElementProviderFragment;
  lCellSimple: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(6, 6, lCellSimple));
    Assert.IsNotNull(lCellSimple);
    lCellFragment := FragmentFromSimple(lCellSimple);
    Assert.AreEqual('Scrolled TMS cell', ProviderStringProperty(lCellFragment, UIA_NamePropertyId));
    Assert.AreEqual(UIA_DataItemControlTypeId, ProviderIntProperty(lCellFragment, UIA_ControlTypePropertyId));
    Assert.AreEqual(VisibleAdvCellCount(lGrid), ChildFragmentCount(lGridFragment));
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderRowSpanCountsOnlyVisibleMergedRows;
var
  lColumnSpan: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridItem: IGridItemProvider;
  lGridPattern: IGridProvider;
  lMergedSimple: IRawElementProviderSimple;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lRowSpan: Integer;
begin
  CreateHiddenRowMergedAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lMergedSimple));
    Assert.IsNotNull(lMergedSimple);
    lGridItem := GridItemPattern(lMergedSimple);

    Assert.AreEqual(S_OK, lGridItem.Get_RowSpan(lRowSpan));
    Assert.AreEqual(2, lRowSpan);
    Assert.AreEqual(S_OK, lGridItem.Get_ColumnSpan(lColumnSpan));
    Assert.AreEqual(1, lColumnSpan);
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderRowSpanIgnoresHiddenRowsBeforeMerge;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridItem: IGridItemProvider;
  lGridPattern: IGridProvider;
  lMergedSimple: IRawElementProviderSimple;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lRowSpan: Integer;
begin
  CreateHiddenBeforeMergedRowAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lMergedSimple));
    Assert.IsNotNull(lMergedSimple);
    lGridItem := GridItemPattern(lMergedSimple);

    Assert.AreEqual(S_OK, lGridItem.Get_RowSpan(lRowSpan));
    Assert.AreEqual(3, lRowSpan);
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderUsesVisibleRepresentativeForHiddenMergeBaseColumn;
var
  lCellFragment: IRawElementProviderFragment;
  lCellSimple: IRawElementProviderSimple;
  lColumn: Integer;
  lColumnSpan: Integer;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridItem: IGridItemProvider;
  lGridPattern: IGridProvider;
  lHit: IRawElementProviderFragment;
  lPattern: IUnknown;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
  lRow: Integer;
  lRowSpan: Integer;
  lSelected: IRawElementProviderFragment;
begin
  CreateHiddenBaseColumnMergedAdvGridFixture(lForm, lGrid);
  try
    Winapi.Windows.SetFocus(lGrid.Handle);
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lGrid.Col := 1;
    lGrid.Row := 1;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lRoot := FragmentRoot(lProvider);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCellSimple));
    Assert.IsNotNull(lCellSimple);
    lCellFragment := FragmentFromSimple(lCellSimple);
    Assert.AreEqual('Hidden column base text', ProviderStringProperty(lCellFragment, UIA_NamePropertyId));
    lGridItem := GridItemPattern(lCellSimple);
    Assert.AreEqual(S_OK, lGridItem.Get_Column(lColumn));
    Assert.AreEqual(1, lColumn);
    Assert.AreEqual(S_OK, lGridItem.Get_Row(lRow));
    Assert.AreEqual(1, lRow);
    Assert.AreEqual(S_OK, lGridItem.Get_ColumnSpan(lColumnSpan));
    Assert.AreEqual(2, lColumnSpan);
    Assert.AreEqual(S_OK, lGridItem.Get_RowSpan(lRowSpan));
    Assert.AreEqual(1, lRowSpan);

    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    Assert.IsTrue(SameProvider(lCellFragment, lFocus), 'Focus should resolve to the column representative.');
    lSelected := SelectedFragment(lGridFragment);
    Assert.IsTrue(SameProvider(lCellFragment, lSelected), 'Selection should resolve to the column representative.');
    Assert.IsFalse(IsWindowVisible(lGrid.Handle), 'The hit test fixture must be independent of desktop stacking.');
    lPoint := ScreenAdvCellCenter(lGrid, 1, 1);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.IsTrue(SameProvider(lCellFragment, lHit), 'Hit testing should resolve to the column representative.');
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderUsesVisibleRepresentativeForHiddenMergeBaseRow;
var
  lCellFragment: IRawElementProviderFragment;
  lCellSimple: IRawElementProviderSimple;
  lColumn: Integer;
  lColumnSpan: Integer;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridItem: IGridItemProvider;
  lGridPattern: IGridProvider;
  lHit: IRawElementProviderFragment;
  lPattern: IUnknown;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
  lRow: Integer;
  lRowSpan: Integer;
  lSelected: IRawElementProviderFragment;
begin
  CreateHiddenBaseRowMergedAdvGridFixture(lForm, lGrid);
  try
    Winapi.Windows.SetFocus(lGrid.Handle);
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lGrid.Col := 1;
    lGrid.Row := 1;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lRoot := FragmentRoot(lProvider);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCellSimple));
    Assert.IsNotNull(lCellSimple);
    lCellFragment := FragmentFromSimple(lCellSimple);
    Assert.AreEqual('Hidden row base wide text', ProviderStringProperty(lCellFragment, UIA_NamePropertyId));
    lGridItem := GridItemPattern(lCellSimple);
    Assert.AreEqual(S_OK, lGridItem.Get_Column(lColumn));
    Assert.AreEqual(1, lColumn);
    Assert.AreEqual(S_OK, lGridItem.Get_Row(lRow));
    Assert.AreEqual(1, lRow);
    Assert.AreEqual(S_OK, lGridItem.Get_ColumnSpan(lColumnSpan));
    Assert.AreEqual(1, lColumnSpan);
    Assert.AreEqual(S_OK, lGridItem.Get_RowSpan(lRowSpan));
    Assert.AreEqual(2, lRowSpan);

    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    lGridItem := GridItemPattern(SimpleProvider(lFocus));
    Assert.AreEqual(S_OK, lGridItem.Get_Column(lColumn));
    Assert.AreEqual(S_OK, lGridItem.Get_Row(lRow));
    Assert.AreEqual(1, lColumn, 'Focus should expose the representative column.');
    Assert.AreEqual(1, lRow, 'Focus should expose the representative row.');
    Assert.IsTrue(SameProvider(lCellFragment, lFocus), 'Focus should resolve to the row representative.');
    lSelected := SelectedFragment(lGridFragment);
    Assert.IsTrue(SameProvider(lCellFragment, lSelected), 'Selection should resolve to the row representative.');
    Assert.IsFalse(IsWindowVisible(lGrid.Handle), 'The hit test fixture must be independent of desktop stacking.');
    lPoint := ScreenAdvCellCenter(lGrid, 1, 1);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.IsTrue(SameProvider(lCellFragment, lHit), 'Hit testing should resolve to the row representative.');
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderOmitsFullyHiddenMerge;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
begin
  CreateFullyHiddenMergedAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    Assert.IsFalse(ChildNameExists(lGridFragment, 'Fully hidden merge text'));
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderFindsScrolledCellsAndPrunesStaleChildren;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  try
    Assert.IsFalse(AdvCellIsVisible(lGrid, 6, 6),
      'Scrolled cell should start outside the visible viewport. ' + AdvCellDebug(lGrid, 6, 6));
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lRoot := FragmentRoot(lProvider);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    lGrid.ScrollInView(6, 6);
    Assert.IsTrue(AdvCellIsVisible(lGrid, 6, 6), 'Scrolled cell should become visible after ScrollInView.');
    lPoint := ScreenAdvCellCenter(lGrid, 6, 6);

    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Scrolled TMS cell', ProviderStringProperty(lHit, UIA_NamePropertyId));

    lGrid.ScrollInView(1, 1);
    Assert.IsFalse(AdvCellIsVisible(lGrid, 6, 6), 'Scrolled cell should leave the visible viewport after scrolling away.');
    Assert.AreEqual(VisibleAdvCellCount(lGrid), ChildFragmentCount(lGridFragment));
    Assert.IsFalse(ChildNameExists(lGridFragment, 'Scrolled TMS cell'),
      'Scrolled-out cell should be pruned from child navigation.');
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderPrunesScrolledCellsWithoutUiaDisconnect;
var
  lBounds: UiaRect;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
  lUiaApi: IAdvStringGridTestUiaApi;
begin
  CreateScrollableAdvGridFixture(lForm, lGrid);
  try
    lUiaApi := TAdvStringGridTestUiaApi.Create;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry, lUiaApi);
    lRoot := FragmentRoot(lProvider);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    lGrid.ScrollInView(6, 6);
    lPoint := ScreenAdvCellCenter(lGrid, 6, 6);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Scrolled TMS cell', ProviderStringProperty(lHit, UIA_NamePropertyId));

    lGrid.ScrollInView(1, 1);
    Assert.AreEqual(VisibleAdvCellCount(lGrid), ChildFragmentCount(lGridFragment));
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lHit.Get_BoundingRectangle(lBounds),
      'Retained stale cell provider should report unavailable after it is pruned.');
    Assert.AreEqual(0, lUiaApi.DisconnectCalls,
      'Transient grid cell pruning should not call UIA disconnect for providers not handed to UIA.');
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderFocusReturnsTheCurrentCell;
var
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateAdvGridFixture(lForm, lGrid);
  try
    Winapi.Windows.SetFocus(lGrid.Handle);
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lRoot := FragmentRoot(lProvider);

    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    Assert.AreEqual('Zazolc gesla jazn', ProviderStringProperty(lFocus, UIA_NamePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderHitTestingReturnsOnlyTheCellUnderThePointer;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lRoot := FragmentRoot(lProvider);
    lPoint := ScreenAdvCellCenter(lGrid, 1, 1);

    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Alice', ProviderStringProperty(lHit, UIA_NamePropertyId));
    Assert.IsFalse(Pos('row', LowerCase(ProviderStringProperty(lHit, UIA_NamePropertyId))) > 0);
    Assert.IsFalse(Pos('column', LowerCase(ProviderStringProperty(lHit, UIA_NamePropertyId))) > 0);
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderHitTestingIgnoresPointsOutsideTheGrid;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateAdvGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lRoot := FragmentRoot(lProvider);
    lPoint := lForm.ClientToScreen(Point(lGrid.Left + lGrid.Width + ScaleValue(20),
      lGrid.Top + lGrid.Height + ScaleValue(20)));

    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNull(lHit);
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderHitTestingIgnoresGridOnInactiveTab;
var
  lActiveTab: TTabSheet;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridTab: TTabSheet;
  lHit: IRawElementProviderFragment;
  lLabel: TLabel;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(460), ScaleValue(320));

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(400), ScaleValue(250));

    lActiveTab := TTabSheet.Create(lForm);
    lActiveTab.Caption := 'Standard grid';
    lActiveTab.PageControl := lPageControl;

    lGridTab := TTabSheet.Create(lForm);
    lGridTab.Caption := 'Hidden TMS grid';
    lGridTab.PageControl := lPageControl;

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Visible active tab label';
    lLabel.Parent := lActiveTab;
    lLabel.SetBounds(ScaleValue(30), ScaleValue(34), ScaleValue(180), ScaleValue(24));

    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Name := 'InactiveAdvGrid';
    lGrid.Parent := lGridTab;
    lGrid.SetBounds(ScaleValue(20), ScaleValue(20), ScaleValue(260), ScaleValue(130));
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lGrid.Cells[1, 1] := 'Hidden inactive TMS cell';

    lPageControl.ActivePage := lActiveTab;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lRoot := FragmentRoot(lProvider);
    lPoint := ControlScreenCenter(lLabel);

    Assert.IsFalse(lGrid.Showing, 'Inactive tab TMS grid must not be considered showing.');
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Visible active tab label', ProviderStringProperty(lHit, UIA_NamePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TAdvStringGridAccessibilityTests.OptInProviderUsesCurrentNameAndHelpText;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
begin
  CreateAdvGridFixture(lForm, lGrid);
  try
    lGrid.Hint := 'Initial TMS grid help';
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    Assert.AreEqual('Initial TMS grid help', ProviderStringProperty(lGridFragment, UIA_NamePropertyId));
    Assert.AreEqual('Initial TMS grid help', ProviderStringProperty(lGridFragment, UIA_HelpTextPropertyId));

    lGrid.Hint := 'Updated TMS grid help';

    Assert.AreEqual('Updated TMS grid help', ProviderStringProperty(lGridFragment, UIA_NamePropertyId));
    Assert.AreEqual('Updated TMS grid help', ProviderStringProperty(lGridFragment, UIA_HelpTextPropertyId));
  finally
    lForm.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TAdvStringGridAccessibilityTests);

end.
