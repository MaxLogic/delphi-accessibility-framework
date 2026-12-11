unit MaxLogic.Accessibility.StringGrid.Tests;

interface

uses
  DUnitX.TestFramework;

const
  cGridFocusClientSwitch = '--grid-focus-client';

function RunGridFocusClient: Integer;

type
  [TestFixture]
  [Category('StringGridAccessibility')]
  TStringGridAccessibilityTests = class
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    procedure UiaClientFindsGridCellAfterInstallingOnFocusedForm;
    [TestCase('Ready and completed', 'True')]
    [TestCase('Early exit', 'False')]
    [Category('GridFocusClient')]
    procedure DetachedFocusClientReportsStartup(aCanOpenReadyEvent: Boolean);
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    [TestCase('VCL', 'False')]
    [TestCase('TMS', 'True')]
    procedure UiaClientFindsGridCellAfterRecreatingFocusedGrid(aUseTms: Boolean);
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    [TestCase('Cell selection', 'False,False')]
    [TestCase('Row selection', 'True,False')]
    [TestCase('Opt-in TMS cell', 'False,True')]
    procedure UiaClientFindsFocusedGridItem(aRowSelect, aUseTms: Boolean);
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    procedure UiaClientFocusFollowsGridEditorEntryAndExit;
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    procedure UiaRawViewContainsTheGridWindowAndItsCells;
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    procedure GridMsaaRoutePreservesParentFocusAndHitTest;
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    [TestCase('Panel', 'False')]
    [TestCase('Tab sheet', 'True')]
    procedure NestedGridPreservesUiaIdentityAndMsaaParents(aUseTabSheet: Boolean);
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    procedure UiaRawSiblingWalkPreservesHostedGridNeighbors;
    [Test]
    procedure GridProviderExposesDataGridPatternsAndVisibleCells;
    [TestCase('VCL grid with a glyph', 'False,False,Default')]
    [TestCase('TMS grid with VCL adapter', 'True,False,Default')]
    [TestCase('TMS grid with TMS adapter', 'True,True,Default')]
    [Category('A11y190Matrix,A11y190Grid,FinalFollowups')]
    [TestCase('TAdvColumnGrid', 'True,True,TAdvColumnGrid')]
    [TestCase('TDBAdvGrid', 'True,True,TDBAdvGrid')]
    procedure GridPasswordGlyphDoesNotMaskOrdinaryCells(aUseTms, aUseTmsAdapter: Boolean; const aGridType: string);
    [Test]
    [Category('NameAudit,FinalFollowups')]
    procedure NameAuditSkipsInternalTmsGridChildren;
    [Test]
    [Category('GridFocusClient,FinalFollowups,LateChildProbe')]
    procedure ChildProbeAllowsLateReadiness;
    [TestCase('Before installation', 'True')]
    [TestCase('After installation', 'False')]
    [Category('DrawGridDescription,AdapterRegistrars,WindowRoots')]
    procedure DrawGridDescriptionTogglesTheHostedCellTree(aSetBeforeInstall: Boolean);
    [Test]
    [Category('DrawGridDescription')]
    procedure StringGridDescriptionIsOnDemandAndRespectsMaskedText;
    [Test]
    [Category('DrawGridDescription')]
    procedure DrawGridDescriptionNamesTheFocusedRow;
    [Test]
    [Category('DrawGridDescription,GridFollowups')]
    procedure StringGridDescriptionNamesTheFocusedRow;

    [Category('GridDescriptionCommit,DrawGridDescription')]
    [TestCase('Row callback applies protection', 'True,True')]
    [TestCase('Row callback removes protection', 'True,False')]
    [TestCase('Cell callback applies protection', 'False,True')]
    [TestCase('Cell callback removes protection', 'False,False')]
    procedure GridDescriptionUsesProtectionAfterCallbacks(aRowName, aProtect: Boolean);
    [Category('GridDescriptionCommit,DrawGridDescription')]
    [TestCase('Column count changes', 'False')]
    [TestCase('Grid is freed', 'True')]
    procedure GridDescriptionDropsAnInvalidatedRow(aFreeGrid: Boolean);
    [TestCase('Set headers', 'False')]
    [TestCase('Clear headers', 'True')]
    [Category('Grid,GridFollowups')]
    procedure GridHeadersRejectWorkerThread(aClear: Boolean);
    [Test]
    [Category('DrawGridDescription')]
    procedure DrawGridDescriptionRegistrationKeepsTheWindowLazy;
    [Test]
    [Category('DrawGridDescription,A11Y196')]
    procedure DrawGridDescriptionQueriesKeepTheWindowLazy;
    [Test]
    [Category('DrawGridDescription,AdvStringGridAccessibility')]
    procedure TmsDescriptionUsesDisplayCoordinatesAndMergeRepresentative;
    [Category('GridPruningOrder,Msaa')]
    [TestCase('VCL', 'False')]
    [TestCase('TMS', 'True')]
    procedure GridBatchPruningKeepsNavigationOrder(aUseTms: Boolean);
    [Category('StringGridAccessibility,A11Y198')]
    [TestCase('Accepted cell select', 'Accepted')]
    [TestCase('Accepted cell add to selection', 'Add')]
    [TestCase('Vetoed cell select', 'Veto')]
    [TestCase('Cell becomes unavailable in callback', 'Stale')]
    [TestCase('Vetoed row select', 'RowVeto')]
    procedure SelectionItemRequestsOnlyTheTarget(const aScenario: string);
    [Category('StringGridAccessibility,A11Y198,A11Y198Modes')]
    [TestCase('VCL Row', 'False,Row,2,2,2,1,S_OK,1')]
    [TestCase('VCL Current row', 'False,Current row,1,2,1,1,S_OK,0')]
    [TestCase('VCL Range', 'False,Range,2,2,2,2,S_OK,1')]
    [TestCase('VCL Fixed row', 'False,Fixed row,0,2,0,2,S_OK,1')]
    [TestCase('VCL Fixed column', 'False,Fixed column,2,0,2,0,S_OK,1')]
    [TestCase('VCL Zero height', 'False,Zero height,3,2,1,1,UIA_E_ELEMENTNOTAVAILABLE,0')]
    [TestCase('VCL Zero width', 'False,Zero width,2,3,1,1,UIA_E_ELEMENTNOTAVAILABLE,0')]
    [TestCase('VCL Editor', 'False,Editor,2,2,2,2,S_OK,1')]
    [TestCase('TMS Row', 'True,Row,2,2,2,1,S_OK,1')]
    [TestCase('TMS Current row', 'True,Current row,1,2,1,1,S_OK,0')]
    [TestCase('TMS Row with merged first column', 'True,Row merge,2,2,2,1,S_OK,1')]
    [TestCase('TMS Range', 'True,Range,2,2,2,2,S_OK,1')]
    [TestCase('TMS Fixed row', 'True,Fixed row,0,2,1,1,E_FAIL,1')]
    [TestCase('TMS Fixed column', 'True,Fixed column,2,0,1,1,E_FAIL,1')]
    [TestCase('TMS Zero height', 'True,Zero height,3,2,1,1,UIA_E_ELEMENTNOTAVAILABLE,0')]
    [TestCase('TMS Zero width', 'True,Zero width,2,3,1,1,UIA_E_ELEMENTNOTAVAILABLE,0')]
    [TestCase('TMS Editor', 'True,Editor,2,2,2,2,S_OK,1')]
    [TestCase('TMS Merge', 'True,Merge,3,3,2,2,S_OK,1')]
    procedure SelectionItemHonorsGridMode(aUseTms: Boolean; const aMode: string;
      aRow, aCol, aFinalRow, aFinalCol: Integer; const aStatus: string; aAttempts: Integer);
    [Test]
    [Category('ProviderThreading')]
    procedure OffMainSelectionItemCallsCountOnceAndLogOnce;
    [Test]
    procedure GridPatternGetItemReturnsValidOffscreenCells;
    [Test]
    [Category('StringGridAccessibility,RuntimeGridMutation,RetainedStringGridCellIsUnavailableAfterShapeRefresh')]
    procedure RetainedStringGridCellIsUnavailableAfterShapeRefresh;
    [TestCase('VCL', 'False')]
    [TestCase('TMS', 'True')]
    [Category('ProviderBoundaryFailures,ProviderBoundaryComFailures,GridDetachReview')]
    procedure RetainedGridCanBeQueriedAfterDetachingAndReparenting(aUseTms: Boolean);
    [TestCase('VCL', 'False')]
    [TestCase('TMS', 'True')]
    [Category('A11Y196GridHeaders,GridDetachReview')]
    procedure DeclaredGridHeadersStayLazyUntilVclCreatesWindow(aUseTms: Boolean);
    [TestCase('Detached VCL', 'False,True')]
    [TestCase('Detached TMS', 'True,True')]
    [TestCase('Handle-less VCL', 'False,False')]
    [TestCase('Handle-less TMS', 'True,False')]
    [Category('GridDetachReview')]
    procedure FormHitTestSkipsGridWithoutWindow(aUseTms, aDetach: Boolean);
    [TestCase('Detached VCL', 'False,True')]
    [TestCase('Detached TMS', 'True,True')]
    [TestCase('Handle-less VCL', 'False,False')]
    [TestCase('Handle-less TMS', 'True,False')]
    [Category('A11Y202,GridDetachReview')]
    procedure DeclaredHeadersRequireAnExistingGridWindow(aUseTms, aDetach: Boolean);
    [TestCase('Detached', 'True')]
    [TestCase('Handle-less', 'False')]
    [Category('GridDetachReview')]
    procedure RetainedRowNameReadRequiresAnExistingGridWindow(aDetach: Boolean);
    [TestCase('Never shown VCL', 'False,False')]
    [TestCase('Never shown TMS', 'True,False')]
    [TestCase('Recreated VCL', 'False,True')]
    [TestCase('Recreated TMS', 'True,True')]
    [Category('GridDetachReview')]
    procedure FormHitTestSkipsInactiveTabGrid(aUseTms, aRecreateForm: Boolean);
    [Test]
    procedure GridProviderHitTestingReturnsTheCellUnderThePointer;
    [Test]
    procedure GridProviderHitTestingIgnoresPointsOutsideTheGrid;
    [Test]
    procedure GridProviderHitTestingIgnoresGridOnInactiveTab;
    [Test]
    procedure GridProviderFocusReturnsTheCurrentCell;
    [Test]
    procedure GridProviderFocusReturnsWholeRowForRowSelect;
    [Test]
    procedure GridProviderRowSelectFocusAndSelectionProvidersStayInTree;
    [Test]
    procedure GridProviderDoesNotClaimFocusWhenAnotherControlIsActive;
    [Test]
    [Category('A11Y195')]
    [TestCase('VCL', 'False')]
    [TestCase('TMS', 'True')]
    procedure RetainedHostedGridLosesFocusWhenAnotherFormTakesFocus(aUseTms: Boolean);
    [Test]
    [Category('A11Y195')]
    procedure HostedGridKeepsCurrentItemWhenInplaceEditorHasFocus;
    [Category('StringGridAccessibility,Grid,A11Y216')]
    [TestCase('VCL row', 'True,False')]
    [TestCase('VCL cell', 'False,False')]
    [TestCase('TMS cell', 'False,True')]
    procedure HostedGridTransfersFocusToRootWhenCurrentRowScrollsOut(aRowSelect, aUseTms: Boolean);
    [Category('StringGridAccessibility,Grid,A11Y221')]
    [TestCase('VCL cell', '0,False,False')]
    [TestCase('VCL row', '0,True,False')]
    [TestCase('VCL range', '0,False,True')]
    [TestCase('VCL viewport', '1,False,False')]
    [TestCase('TMS default cell', '2,False,False')]
    [TestCase('TMS default row', '2,True,False')]
    [TestCase('TMS move selection', '3,False,False')]
    [TestCase('TMS viewport cell', '4,False,False')]
    [TestCase('TMS viewport row', '4,True,False')]
    [TestCase('TMS disabled wheel', '5,False,False')]
    [TestCase('VCL forwarded message', '6,False,False')]
    [TestCase('VCL nested notification and restore', '7,False,False')]
    [TestCase('VCL three notches', '8,False,False')]
    [TestCase('VCL unfocused', '9,False,False')]
    [TestCase('TMS unfocused', '10,False,False')]
    [TestCase('VCL MSAA only', '11,False,False')]
    [TestCase('Described draw grid cell', '12,False,False')]
    [TestCase('Described draw grid row', '12,True,False')]
    procedure HostedGridWheelPublishesFocusOnlyForRowMoves(aMode: Integer; aRowSelect, aRangeSelect: Boolean);
    [Category('StringGridAccessibility,Grid,A11Y202')]
    [TestCase('VCL explicit', 'False,False')]
    [TestCase('TMS explicit', 'True,False')]
    [TestCase('TMS native convenience', 'True,True')]
    procedure DeclaredGridHeadersPreserveDataAndClearLive(aUseTms, aUseNative: Boolean);
    [Category('StringGridAccessibility,Grid,A11Y202')]
    [TestCase('VCL', 'False')]
    [TestCase('TMS', 'True')]
    procedure DeclaredHeadersFollowTheViewport(aUseTms: Boolean);
    [Category('StringGridAccessibility,Grid,A11Y202')]
    [TestCase('VCL', 'False')]
    [TestCase('TMS', 'True')]
    procedure HeaderDeclarationsInvalidateTheGridOnce(aUseTms: Boolean);
    [Test]
    [Category('StringGridAccessibility,Grid,A11Y216')]
    procedure RowSelectionModeChangeDisconnectsRemovedRows;
    [Test]
    [Category('StringGridAccessibility,A11y190Grid')]
    procedure MaskedInplaceEditorProtectsTheFocusedCell;
    [Test]
    procedure GridProviderHitTestingFindsNewlyVisibleCellAfterScroll;
    [Test]
    procedure GridProviderPrunesLazyCellsWhenTheyScrollOutOfView;
    [Test]
    procedure FormRootIgnoresDisconnectedGridHitTestRoots;
  end;

implementation

uses
  System.Classes, System.Diagnostics, System.Generics.Collections, System.Hash, System.IOUtils, System.JSON,
  System.StrUtils, System.SysUtils, System.Types, System.Variants,
  Winapi.ActiveX, Winapi.Messages, Winapi.OleAcc, Winapi.Windows,
  Vcl.ComCtrls, Vcl.Controls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Grids, Vcl.StdCtrls,
  AdvCGrid, AdvGrid, AdvObj, DBAdvGrid, DUnitX.Assert,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.Msaa,
  MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.TestProcessState,
  MaxLogic.Accessibility.TmsAdvStringGridAdapters, MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.UiaClientHarness, MaxLogic.Accessibility.VclAdapters;

const
  cLateProbeReady = '--include:LateChildProbe';

type
  TGridWithPasswordGlyph = class(TStringGrid)
  private
    fPasswordChar: Char;
  published
    property PasswordChar: Char read fPasswordChar write fPasswordChar;
    property Text;
  end;

  TWinControlAccess = class(TWinControl);

  THitTestWalkProbe = class(TAccessibilityProviderNode)
  private
    fWalks: Integer;
  protected
    procedure PrepareChildrenForNavigation; override;
  public
    constructor Create;
    property Walks: Integer read fWalks write fWalks;
  end;

  TGridScrollUiaRecorder = class(TInterfacedObject, IAccessibilityUiaApi, IAccessibilityWinEventSink)
  private
    fDisconnectTarget: IRawElementProviderSimple;
    fFocusEvents: Integer;
    fFocusTarget: IRawElementProviderSimple;
    fGridNameReadCount: Integer;
    fReadGridNameOnPropertyChange: Boolean;
    fGridHandouts: Integer;
    fListensOnlyForMsaa: Boolean;
    fNotifications: Integer;
    fSelectionEvents: Integer;
    fStructureEvents: Integer;
    fStructureTarget: IRawElementProviderSimple;
    fStructureType: StructureChangeType;
    fWatchHwnd: HWND;
    fWinFocusEvents: Integer;
    fTargetDisconnects: Integer;
  public
    // Drops the recorded providers. They hold this API, so call it while the manager still references the recorder.
    procedure ReleaseRecordedProviders;
    function ClientsAreListening: Boolean;
    procedure NotifyEvent(aEvent: DWORD; aHwnd: HWND; aObjectId: Cardinal; aChildId: Cardinal);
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

  TGridModeSelectionProbe = class
  public
    Attempts: Integer;
    procedure VclSelect(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
    procedure TmsSelect(aSender: TObject; aOldRow, aOldCol, aNewRow, aNewCol: Integer;
      var aCanSelect: Boolean);
  end;

  TGridViewportWheel = class(TStringGrid)
  protected
    function DoMouseWheel(aShift: TShiftState; aWheelDelta: Integer; aMousePos: TPoint): Boolean; override;
  public
    ScrollOnly: Boolean;
    RestoreRow: Boolean;
    SawIntermediateRowChange: Boolean;
  end;

  TStringGridFixtureClass = class of TStringGrid;

  TGridSelectionProbe = class(TStringGrid)
  private
    fAttemptCount: Integer;
    fLastAttempt: TPoint;
    fLastMove: TPoint;
    fMoveCount: Integer;
    fHideTarget: Boolean;
    fVeto: Boolean;
  protected
    procedure SelectionMoved(const aOldSelection: TGridRect); override;
  public
    procedure ObserveSelection(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
  end;

procedure TGridScrollUiaRecorder.ReleaseRecordedProviders;
begin
  fDisconnectTarget := nil;
  fFocusTarget := nil;
  fStructureTarget := nil;
end;

function TGridScrollUiaRecorder.ClientsAreListening: Boolean;
begin
  Result := not fListensOnlyForMsaa;
end;

procedure TGridScrollUiaRecorder.NotifyEvent(aEvent: DWORD; aHwnd: HWND; aObjectId: Cardinal; aChildId: Cardinal);
begin
  if (aEvent = EVENT_OBJECT_FOCUS) and (aHwnd = fWatchHwnd) and
    (aObjectId = $FFFFFFFC) and (aChildId = CHILDID_SELF) then
  begin
    Inc(fWinFocusEvents);
  end;
end;

function TGridViewportWheel.DoMouseWheel(aShift: TShiftState; aWheelDelta: Integer; aMousePos: TPoint): Boolean;
var
  lPreviousRow: Integer;
begin
  if not ScrollOnly then
  begin
    lPreviousRow := Row;
    Result := inherited DoMouseWheel(aShift, aWheelDelta, aMousePos);
    if RestoreRow then
    begin
      SawIntermediateRowChange := SawIntermediateRowChange or (Row <> lPreviousRow);
      Perform(CM_CHANGED, 0, 0);
      Row := lPreviousRow;
      Perform(CM_CHANGED, 0, 0);
    end;
    Exit;
  end;
  if aWheelDelta < 0 then
  begin
    TopRow := TopRow + 3;
  end else begin
    TopRow := TopRow - 3;
  end;
  Result := True;
end;

function TGridScrollUiaRecorder.DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
begin
  if aProvider = fDisconnectTarget then
  begin
    Inc(fTargetDisconnects);
  end;
  Result := S_OK;
end;

function TGridScrollUiaRecorder.HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
begin
  aProvider := nil;
  Result := S_FALSE;
end;

function TGridScrollUiaRecorder.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple;
  aEventId: EVENTID): HRESULT;
begin
  if aEventId = UIA_AutomationFocusChangedEventId then
  begin
    Inc(fFocusEvents);
    fFocusTarget := aProvider;
  end else if aEventId = UIA_SelectionItem_ElementSelectedEventId then
  begin
    Inc(fSelectionEvents);
  end;
  Result := S_OK;
end;

function TGridScrollUiaRecorder.RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID; const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
var
  lName: OleVariant;
begin
  Result := S_OK;
  if fReadGridNameOnPropertyChange and (aPropertyId = UIA_NamePropertyId) then
  begin
    Inc(fGridNameReadCount);
    Result := aProvider.GetPropertyValue(UIA_NamePropertyId, lName);
  end;
end;

function TGridScrollUiaRecorder.RaiseNotification(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing;
  const aDisplayString, aActivityId: WideString): HRESULT;
begin
  Inc(fNotifications);
  Result := S_OK;
end;

function TGridScrollUiaRecorder.RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
  aStructureChangeType: StructureChangeType; const aRuntimeId: TArray<Integer>): HRESULT;
begin
  Inc(fStructureEvents);
  fStructureTarget := aProvider;
  fStructureType := aStructureChangeType;
  Result := S_OK;
end;

function TGridScrollUiaRecorder.ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple): LRESULT;
begin
  if aHwnd = fWatchHwnd then
  begin
    Inc(fGridHandouts);
  end;
  Result := 0;
end;

procedure TGridModeSelectionProbe.VclSelect(aSender: TObject; aCol, aRow: Longint;
  var aCanSelect: Boolean);
begin
  Inc(Attempts);
  aCanSelect := True;
end;

procedure TGridModeSelectionProbe.TmsSelect(aSender: TObject; aOldRow, aOldCol, aNewRow, aNewCol: Integer;
  var aCanSelect: Boolean);
begin
  Inc(Attempts);
  aCanSelect := True;
end;

procedure TGridSelectionProbe.ObserveSelection(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
begin
  Inc(fAttemptCount);
  fLastAttempt := Point(aCol, aRow);
  if fHideTarget then
  begin
    Visible := False;
  end;
  aCanSelect := not fVeto;
end;

procedure TGridSelectionProbe.SelectionMoved(const aOldSelection: TGridRect);
begin
  inherited SelectionMoved(aOldSelection);
  Inc(fMoveCount);
  fLastMove := Point(Col, Row);
end;

constructor THitTestWalkProbe.Create;
begin
  inherited CreateNode([UiaAppendRuntimeId, 1000000], 0, nil, nil);
end;

procedure THitTestWalkProbe.PrepareChildrenForNavigation;
begin
  Inc(fWalks);
end;

function AddHitTestWalkProbe(const aProvider: IAccessibilityProviderNode): IAccessibilityProviderNode;
begin
  Result := THitTestWalkProbe.Create;
  aProvider.AddChild(Result);
end;

function ScaleValue(aValue: Integer): Integer;
begin
  Result := MulDiv(aValue, Screen.PixelsPerInch, 96);
end;

function ControlScreenCenter(aControl: TControl): TPoint;
begin
  Result := aControl.ClientToScreen(Point(aControl.Width div 2, aControl.Height div 2));
end;

procedure CreateGridFixture(out aForm: TForm; out aGrid: TStringGrid; aUseTms: Boolean = False;
  aGridClass: TStringGridFixtureClass = nil);
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(420), ScaleValue(260));

  if aGridClass = nil then
  begin
    if aUseTms then
    begin
      aGridClass := TAdvStringGrid;
    end else begin
      aGridClass := TStringGrid;
    end;
  end;
  aGrid := aGridClass.Create(aForm);
  aGrid.Name := 'OrdersGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(250), ScaleValue(115));
  aGrid.ColCount := 4;
  aGrid.RowCount := 4;
  aGrid.FixedCols := 1;
  aGrid.FixedRows := 1;
  aGrid.DefaultColWidth := ScaleValue(55);
  aGrid.DefaultRowHeight := ScaleValue(20);
  aGrid.ColWidths[3] := 0;
  aGrid.RowHeights[3] := 0;
  aGrid.Cells[0, 0] := 'ID';
  aGrid.Cells[1, 0] := 'Name';
  aGrid.Cells[2, 0] := 'Status';
  aGrid.Cells[0, 1] := '100';
  aGrid.Cells[1, 1] := 'Alice';
  aGrid.Cells[2, 1] := 'Running';
  aGrid.Cells[0, 2] := '101';
  aGrid.Cells[1, 2] := 'Bob';
  aGrid.Cells[2, 2] := 'Paused';
  aGrid.Cells[3, 3] := 'Hidden far cell';
  aGrid.Col := 2;
  aGrid.Row := 1;
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure CreateScrollableGridFixture(out aForm: TForm; out aGrid: TStringGrid;
  aUseTms: Boolean = False; aVclClass: TStringGridFixtureClass = nil);
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(420), ScaleValue(260));

  if aUseTms then
  begin
    aGrid := TAdvStringGrid.Create(aForm);
  end else if aVclClass <> nil then
  begin
    aGrid := aVclClass.Create(aForm);
  end else begin
    aGrid := TStringGrid.Create(aForm);
  end;
  aGrid.Name := 'ScrollableGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(165), ScaleValue(75));
  aGrid.ColCount := 8;
  aGrid.RowCount := 8;
  aGrid.FixedCols := 1;
  aGrid.FixedRows := 1;
  aGrid.DefaultColWidth := ScaleValue(50);
  aGrid.DefaultRowHeight := ScaleValue(20);
  aGrid.Cells[6, 6] := 'Scrolled cell';
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

procedure ShowAndFocusGrid(aForm: TForm; aGrid: TStringGrid);
begin
  aForm.ActiveControl := aGrid;
  aForm.Show;
  if not IsWindowVisible(aForm.Handle) then
  begin
    ShowWindow(aForm.Handle, SW_SHOW);
  end;
  SetForegroundWindow(aForm.Handle);
  Application.ProcessMessages;
  Assert.AreEqual<HWND>(aForm.Handle, GetForegroundWindow, 'The grid fixture must be in the foreground.');
  aGrid.SetFocus;
  Assert.AreEqual<HWND>(aGrid.Handle, GetFocus, 'The grid HWND must have keyboard focus.');
end;

procedure ShowFocusedGrid(aForm: TForm; aGrid: TStringGrid);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAccessibilityManager.Install(aForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
  end else begin
    TAccessibilityManager.Install(aForm);
  end;
  ShowAndFocusGrid(aForm, aGrid);
end;

procedure RunGridUiaClient(const aAction: TUiaClientAction);
var
  lBefore: Int64;
begin
  lBefore := TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderCallsOffMainThread;
  JoinUiaClient(StartUiaClient(aAction));
  Assert.AreEqual<Int64>(lBefore, TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderCallsOffMainThread,
    'UI Automation called a framework provider off the main thread.');
end;

function FocusedUiaElement(const aClient: IUnknown): IUnknown;
var
  lResult: HRESULT;
begin
  lResult := UiaGetFocusedElement(aClient, Result);
  Assert.AreEqual<HRESULT>(S_OK, lResult, Format('GetFocusedElement returned 0x%.8x.', [Cardinal(lResult)]));
  Assert.IsNotNull(Result);
end;

function UiaProperty(const aElement: IUnknown; aId: PROPERTYID): OleVariant;
begin
  Assert.AreEqual<HRESULT>(S_OK, UiaCurrentProperty(aElement, aId, Result));
end;

procedure CheckGridItem(const aItem: IUnknown; const aClassName, aName: string);
var
  lPattern: IUnknown;
begin
  Assert.IsNotNull(aItem);
  Assert.AreEqual(aClassName, VarToStr(UiaProperty(aItem, UIA_ClassNamePropertyId)));
  Assert.AreEqual(aName, VarToStr(UiaProperty(aItem, UIA_NamePropertyId)));
  Assert.AreEqual<HRESULT>(S_OK, UiaCurrentPattern(aItem, UIA_GridItemPatternId, lPattern));
  Assert.IsNotNull(lPattern);
end;

procedure RequireFocusedGridItem(const aClassName, aName: string);
begin
  RunGridUiaClient(
    procedure(const aClient: IUnknown)
    begin
      CheckGridItem(FocusedUiaElement(aClient), aClassName, aName);
    end);
end;

function GridFocusClientWindow(aParamIndex: Integer): HWND;
begin
{$IFDEF WIN64}
  Result := StrToUInt64(ParamStr(aParamIndex));
{$ELSE}
  Result := StrToUInt(ParamStr(aParamIndex));
{$ENDIF}
end;

procedure RequireMsaaName(const aAccessible: IAccessible; const aExpected: string); forward;

procedure CheckRecreatedGridClient(const aClient: IUnknown; aOldWindow, aGridWindow: HWND);
var
  lAccessible: IAccessible;
  lChild: OleVariant;
  lGridElement: IUnknown;
  lPattern: IUnknown;
  lWindow: THandle;
begin
  Assert.IsFalse(IsWindow(aOldWindow));
  Assert.IsTrue(Failed(UiaElementFromHandle(aClient, aOldWindow, lGridElement)),
    'UIA must not resolve the destroyed HWND.');
  Assert.IsTrue(Failed(AccessibleObjectFromWindow(aOldWindow, OBJID_CLIENT, IID_IAccessible, lAccessible)),
    'MSAA must not resolve the destroyed HWND.');
  Assert.AreEqual<HRESULT>(S_OK, UiaElementFromHandle(aClient, aGridWindow, lGridElement));
  Assert.IsNotNull(lGridElement);
  Assert.AreEqual<HRESULT>(S_OK, UiaCurrentPattern(lGridElement, UIA_GridPatternId, lPattern));
  Assert.IsNotNull(lPattern);
  Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(aGridWindow, OBJID_CLIENT, IID_IAccessible, lAccessible));
  RequireMsaaName(lAccessible, 'OrdersGrid');
  Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(lAccessible, lWindow));
  Assert.AreEqual<HWND>(aGridWindow, HWND(lWindow));
  Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accFocus(lChild));
  RequireMsaaName(IDispatch(lChild) as IAccessible, 'Running');
end;

function RunGridFocusClient: Integer;
var
  lCellClass: string;
  lGridWindow: HWND;
  lOldWindow: HWND;
  lReady: THandle;
  lSignal: string;
  lStart: THandle;
  lStatus: HRESULT;
begin
  lSignal := ParamStr(2);
  lGridWindow := GridFocusClientWindow(3);
  lOldWindow := 0;
  if ParamCount >= 4 then
  begin
    lOldWindow := GridFocusClientWindow(4);
  end;
  lCellClass := ParamStr(5);
  if lCellClass = '' then
  begin
    lCellClass := 'TStringGridCell';
  end;
  lStatus := E_UNEXPECTED;
  lReady := OpenEvent(EVENT_MODIFY_STATE, False, PChar(lSignal + '-ready'));
  Assert.IsTrue(lReady <> 0, 'Could not open the client ready event.');
  try
    lStart := OpenEvent(SYNCHRONIZE, False, PChar(lSignal + '-start'));
    Assert.IsTrue(lStart <> 0, 'Could not open the client start event.');
    try
      JoinUiaClient(StartUiaClient(
        procedure(const aClient: IUnknown)
        var
          lFocus: TGUIThreadInfo;
          lItem: IUnknown;
        begin
          Assert.IsTrue(SetEvent(lReady));
          Assert.AreEqual<DWORD>(WAIT_OBJECT_0, WaitForSingleObject(lStart, 10000),
            'The host did not finish installing the grid provider.');
          if lGridWindow = 0 then
          begin
            // The headless startup probe exercises the same child and handshake.
            Assert.AreEqual<UINT>(0, GetConsoleCP, 'The detached test client acquired a console.');
            lStatus := S_OK;
          end else begin
            lFocus := Default(TGUIThreadInfo);
            lFocus.cbSize := SizeOf(lFocus);
            Assert.IsTrue(GetGUIThreadInfo(0, lFocus));
            Assert.AreEqual<HWND>(lGridWindow, lFocus.hwndFocus);
            if lOldWindow <> 0 then
            begin
              CheckRecreatedGridClient(aClient, lOldWindow, lGridWindow);
            end;
            lStatus := UiaGetFocusedElement(aClient, lItem);
            Assert.IsTrue(GetGUIThreadInfo(0, lFocus));
            Assert.AreEqual<HWND>(lGridWindow, lFocus.hwndFocus);
            if lStatus = S_OK then
            begin
              CheckGridItem(lItem, lCellClass, 'Running');
            end;
          end;
        end));
    finally
      CloseHandle(lStart);
    end;
  finally
    CloseHandle(lReady);
  end;
  Result := lStatus;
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

function ProviderStringProperty(const aFragment: IRawElementProviderFragment; aPropertyId: PROPERTYID): string;
var
  lValue: OleVariant;
begin
  Assert.AreEqual(S_OK, SimpleProvider(aFragment).GetPropertyValue(aPropertyId, lValue));
  Result := string(lValue);
end;

function HitTestName(const aRoot: IRawElementProviderFragmentRoot; const aPoint: TPoint;
  aProbe: THitTestWalkProbe; out aWalks: Integer): string;
var
  lHit: IRawElementProviderFragment;
begin
  aProbe.Walks := 0;
  Assert.AreEqual(S_OK, aRoot.ElementProviderFromPoint(aPoint.X, aPoint.Y, lHit));
  aWalks := aProbe.Walks;
  Assert.IsNotNull(lHit);
  Result := ProviderStringProperty(lHit, UIA_NamePropertyId);
end;

function VisibleCellCount(aGrid: TStringGrid): Integer;
var
  lCellRect: TRect;
  lCol: Integer;
  lRow: Integer;
begin
  Result := 0;
  for lRow := 0 to Pred(aGrid.RowCount) do
  begin
    for lCol := 0 to Pred(aGrid.ColCount) do
    begin
      lCellRect := aGrid.CellRect(lCol, lRow);
      if (lCellRect.Width > 0) and (lCellRect.Height > 0) then
      begin
        Inc(Result);
      end;
    end;
  end;
end;

function CellIsVisible(aGrid: TDrawGrid; aCol: Integer; aRow: Integer): Boolean;
var
  lCellRect: TRect;
begin
  lCellRect := aGrid.CellRect(aCol, aRow);
  Result := (lCellRect.Width > 0) and (lCellRect.Height > 0);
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

function ScreenCellCenter(aGrid: TStringGrid; aCol: Integer; aRow: Integer): TPoint;
var
  lCellRect: TRect;
begin
  lCellRect := aGrid.CellRect(aCol, aRow);
  Assert.IsTrue((lCellRect.Width > 0) and (lCellRect.Height > 0));
  Result := aGrid.ClientToScreen(Point((lCellRect.Left + lCellRect.Right) div 2,
    (lCellRect.Top + lCellRect.Bottom) div 2));
end;

procedure AssertCellBounds(aGrid: TStringGrid; aCol: Integer; aRow: Integer;
  const aFragment: IRawElementProviderFragment);
var
  lBounds: UiaRect;
  lCellRect: TRect;
  lTopLeft: TPoint;
begin
  lCellRect := aGrid.CellRect(aCol, aRow);
  lTopLeft := aGrid.ClientToScreen(lCellRect.TopLeft);
  Assert.AreEqual(S_OK, aFragment.Get_BoundingRectangle(lBounds));
  Assert.AreEqual(lTopLeft.X, Integer(Round(lBounds.Left)));
  Assert.AreEqual(lTopLeft.Y, Integer(Round(lBounds.Top)));
  Assert.AreEqual(lCellRect.Width, Integer(Round(lBounds.Width)));
  Assert.AreEqual(lCellRect.Height, Integer(Round(lBounds.Height)));
end;

procedure ExerciseGridFocusClient(aGridWindow: HWND; const aInstall: TProc; aOldWindow: HWND = 0;
  const aCellClass: string = 'TStringGridCell');
const
  cDescription = 'separate UIA focus client';
var
  lId: TGUID;
  lProcess: THandle;
  lReady: THandle;
  lSignal: string;
  lStart: THandle;
begin
  Assert.AreEqual<HRESULT>(S_OK, CreateGUID(lId));
  lSignal := 'Local\MaxLogic.Accessibility.GridFocus.' + GUIDToString(lId);
  lReady := CreateEvent(nil, True, False, PChar(lSignal + '-ready'));
  Assert.IsTrue(lReady <> 0, 'Could not create the client ready event.');
  try
    lStart := CreateEvent(nil, True, False, PChar(lSignal + '-start'));
    Assert.IsTrue(lStart <> 0, 'Could not create the client start event.');
    try
      lProcess := StartUiaChild(Format('%s %s %s %s %s',
        [cGridFocusClientSwitch, lSignal, UIntToStr(aGridWindow), UIntToStr(aOldWindow), aCellClass]), cDescription);
      try
        RequireUiaChildReady(lProcess, lReady, GetTickCount64 + 5000, cDescription);
        if Assigned(aInstall) then
        begin
          aInstall();
        end;
        Assert.IsTrue(SetEvent(lStart), 'Could not release the UIA focus client for its focus check.');
        RequireUiaChildExit(lProcess, GetTickCount64 + 15000, 'The separate UIA client focus check');
      finally
        StopUiaChild(lProcess, cDescription);
      end;
    finally
      CloseHandle(lStart);
    end;
  finally
    CloseHandle(lReady);
  end;
end;

procedure RequireGridFocusFromProcess(aGrid: TStringGrid; const aBeforeStart: TProc; aOldWindow: HWND = 0);
var
  lCellClass: string;
  lGridWindow: HWND;
begin
  lGridWindow := aGrid.Handle;
  lCellClass := 'TStringGridCell';
  if aGrid is TAdvStringGrid then
  begin
    lCellClass := 'TAdvStringGridCell';
  end;
  ExerciseGridFocusClient(lGridWindow,
    procedure
    begin
      if Assigned(aBeforeStart) then
      begin
        aBeforeStart;
      end;
      Assert.AreEqual<HWND>(lGridWindow, GetFocus, 'The grid HWND must retain keyboard focus.');
    end, aOldWindow, lCellClass);
end;

procedure TStringGridAccessibilityTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TStringGridAccessibilityTests.DetachedFocusClientReportsStartup(aCanOpenReadyEvent: Boolean);
var
  lAvailable: DWORD;
  lError: DWORD;
  lId: TGUID;
  lPipeRead: THandle;
  lPipeWrite: THandle;
  lProcess: THandle;
  lReady: THandle;
  lSignal: string;
begin
  if aCanOpenReadyEvent then
  begin
    if not CreatePipe(lPipeRead, lPipeWrite, nil, 0) then
    begin
      RaiseLastOSError;
    end;
    try
      if not SetHandleInformation(lPipeWrite, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT) then
      begin
        RaiseLastOSError;
      end;
      ExerciseGridFocusClient(0,
        procedure
        begin
          // The child is waiting for the start signal. EOF requires every write handle to be closed.
          if not CloseHandle(lPipeWrite) then
          begin
            RaiseLastOSError;
          end;
          lPipeWrite := 0;
          if PeekNamedPipe(lPipeRead, nil, 0, nil, @lAvailable, nil) then
          begin
            Assert.Fail('The detached client inherited an unrelated pipe writer.');
          end else begin
            lError := GetLastError;
            Assert.AreEqual<DWORD>(ERROR_BROKEN_PIPE, lError, 'The unrelated pipe must reach EOF.');
          end;
        end);
    finally
      if lPipeWrite <> 0 then
      begin
        CloseHandle(lPipeWrite);
      end;
      CloseHandle(lPipeRead);
    end;
    Exit;
  end;

  Assert.AreEqual<HRESULT>(S_OK, CreateGUID(lId));
  lSignal := 'Local\MaxLogic.Accessibility.GridFocus.' + GUIDToString(lId);
  lReady := CreateEvent(nil, True, False, nil);
  Assert.IsTrue(lReady <> 0, 'Could not create the unsignaled ready event.');
  try
    // The child cannot open the named event, while the parent waits on an unrelated unsignaled event.
    lProcess := StartUiaChild(Format('%s %s 0', [cGridFocusClientSwitch, lSignal]), 'startup probe');
    try
      Assert.WillRaiseWithMessage(
        procedure
        begin
          RequireUiaChildReady(lProcess, lReady, GetTickCount64 + 5000, 'startup probe');
        end,
        EInvalidOperation, 'The startup probe exited before readiness (exit code 0x00000001).');
    finally
      StopUiaChild(lProcess, 'startup probe');
    end;
  finally
    CloseHandle(lReady);
  end;
end;

procedure TStringGridAccessibilityTests.UiaClientFindsGridCellAfterInstallingOnFocusedForm;
var
  lForm: TForm;
  lGrid: TStringGrid;
begin
  CreateGridFixture(lForm, lGrid);
  try
    RequireGridFocusFromProcess(lGrid,
      procedure
      begin
        ShowAndFocusGrid(lForm, lGrid);
        TAccessibilityManager.Install(lForm);
      end);
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

type
  TGridWindowAccess = class(TStringGrid);

procedure TStringGridAccessibilityTests.UiaClientFindsGridCellAfterRecreatingFocusedGrid(aUseTms: Boolean);
var
  lForm: TForm;
  lGrid: TStringGrid;
  lOldWindow: HWND;
begin
  CreateGridFixture(lForm, lGrid, aUseTms);
  try
    ShowFocusedGrid(lForm, lGrid);
    lOldWindow := lGrid.Handle;
    TGridWindowAccess(lGrid).RecreateWnd;
    Assert.IsTrue(lGrid.HandleAllocated, 'VCL must recreate the HWND while the grid is showing.');
    Assert.AreNotEqual<HWND>(lOldWindow, lGrid.Handle);
    RequireGridFocusFromProcess(lGrid, nil, lOldWindow);
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.UiaClientFindsFocusedGridItem(aRowSelect, aUseTms: Boolean);
var
  lForm: TForm;
  lGrid: TStringGrid;
begin
  CreateGridFixture(lForm, lGrid, aUseTms);
  try
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
      lGrid.Row := 2;
    end;
    ShowFocusedGrid(lForm, lGrid);
    if aRowSelect then
    begin
      RequireFocusedGridItem('TStringGridRow',
        'ID: 101' + sLineBreak + sLineBreak + 'Name: Bob' + sLineBreak + sLineBreak + 'Status: Paused');
    end else if aUseTms then
    begin
      RequireFocusedGridItem('TAdvStringGridCell', 'Running');
    end else begin
      RequireFocusedGridItem('TStringGridCell', 'Running');
    end;
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.UiaClientFocusFollowsGridEditorEntryAndExit;
var
  lEditorWindow: HWND;
  lForm: TForm;
  lGrid: TStringGrid;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lGrid.Options := lGrid.Options + [goEditing];
    ShowFocusedGrid(lForm, lGrid);
    lGrid.EditorMode := True;
    lEditorWindow := GetFocus;
    Assert.IsTrue(IsChild(lGrid.Handle, lEditorWindow), 'The VCL in-place editor must have keyboard focus.');
    RunGridUiaClient(
      procedure(const aClient: IUnknown)
      var
        lEditor: IUnknown;
        lFocus: IUnknown;
        lSame: BOOL;
      begin
        lFocus := FocusedUiaElement(aClient);
        Assert.AreEqual(UIA_EditControlTypeId, Integer(UiaProperty(lFocus, UIA_ControlTypePropertyId)));
        Assert.AreEqual<HRESULT>(S_OK, UiaElementFromHandle(aClient, lEditorWindow, lEditor));
        Assert.AreEqual<HRESULT>(S_OK, UiaCompareElements(aClient, lEditor, lFocus, lSame));
        Assert.IsTrue(lSame, 'Focus must identify the editor HWND element.');
      end);

    lGrid.EditorMode := False;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus, 'Closing the editor must restore focus to the grid HWND.');
    RequireFocusedGridItem('TStringGridCell', 'Running');
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

function UiaRuntimeIdText(const aElement: IUnknown): string;
var
  i: LongInt;
  lId: PSafeArray;
  lLast: LongInt;
  lValue: Integer;
begin
  Assert.AreEqual<HRESULT>(S_OK, UiaRuntimeId(aElement, lId));
  Assert.IsNotNull(lId);
  try
    Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetLBound(lId, 1, i));
    Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetUBound(lId, 1, lLast));
    Result := '';
    while i <= lLast do
    begin
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetElement(lId, i, lValue));
      if Result <> '' then
      begin
        Result := Result + ',';
      end;
      Result := Result + IntToStr(lValue);
      Inc(i);
    end;
  finally
    SafeArrayDestroy(lId);
  end;
end;

type
  TRawViewEntry = record
    Element: IUnknown;
    Parent: IUnknown;
  end;

procedure RequireUiaParent(const aWalker, aChild, aDownwardParent: IUnknown);
var
  lParent: IUnknown;
begin
  Assert.IsNotNull(aChild);
  Assert.IsNotNull(aDownwardParent);
  Assert.AreEqual<HRESULT>(S_OK, UiaParentElement(aWalker, aChild, lParent));
  Assert.IsNotNull(lParent);
  Assert.AreEqual(UiaRuntimeIdText(aDownwardParent), UiaRuntimeIdText(lParent),
    'The upward and downward walks must identify the same parent.');
end;

procedure CheckGridInRawView(const aClient: IUnknown; aFormWindow, aGridWindow: HWND;
  aContainerWindow: HWND = 0);
const
  cCellNames: array[0..8] of string = ('ID', 'Name', 'Status', '100', 'Alice', 'Running', '101', 'Bob', 'Paused');
  cMaxNodes = 80;
var
  i: Integer;
  lCellCounts: array[0..High(cCellNames)] of Integer;
  lChild: IUnknown;
  lClassName: string;
  lDirectGrid: IUnknown;
  lDirectId: string;
  lEntry: TRawViewEntry;
  lFocusedCell: IUnknown;
  lForm: IUnknown;
  lGrid: IUnknown;
  lGridContainer: IUnknown;
  lGridCount: Integer;
  lMatchingGridCount: Integer;
  lMatchingGridId: string;
  lName: string;
  lNodeCount: Integer;
  lPattern: IUnknown;
  lPending: array of TRawViewEntry;
  lPendingCount: Integer;
  lRelative: IUnknown;
  lTreeId: string;
  lWalker: IUnknown;
  lWindow: HWND;
begin
  Assert.AreEqual<HRESULT>(S_OK, UiaElementFromHandle(aClient, aFormWindow, lForm));
  Assert.IsNotNull(lForm);
  Assert.AreEqual<HRESULT>(S_OK, UiaRawViewWalker(aClient, lWalker));
  Assert.IsNotNull(lWalker);
  for i := Low(lCellCounts) to High(lCellCounts) do
  begin
    lCellCounts[i] := 0;
  end;
  lGridCount := 0;
  lMatchingGridCount := 0;
  lNodeCount := 0;
  lPendingCount := 0;
  SetLength(lPending, cMaxNodes + 1);
  Assert.AreEqual<HRESULT>(S_OK, UiaFirstChild(lWalker, lForm, lChild));
  if lChild <> nil then
  begin
    lPending[lPendingCount].Element := lChild;
    lPending[lPendingCount].Parent := lForm;
    Inc(lPendingCount);
  end;
  while lPendingCount > 0 do
  begin
    Dec(lPendingCount);
    lEntry := lPending[lPendingCount];
    lPending[lPendingCount] := Default(TRawViewEntry);
    lChild := lEntry.Element;
    Inc(lNodeCount);
    Assert.IsTrue(lNodeCount <= cMaxNodes, 'Unexpectedly large or cyclic raw-view traversal.');
    lName := VarToStr(UiaProperty(lChild, UIA_NamePropertyId));
    if lName = 'OrdersGrid' then
    begin
      Inc(lGridCount);
      lClassName := VarToStr(UiaProperty(lChild, UIA_ClassNamePropertyId));
      lWindow := HWND(Cardinal(UiaProperty(lChild, UIA_NativeWindowHandlePropertyId)));
      lTreeId := UiaRuntimeIdText(lChild);
      Writeln(Format('WINDOW_ROOTS tree grid class=%s hwnd=%d runtime_id=%s', [lClassName, lWindow, lTreeId]));
      if lWindow = aGridWindow then
      begin
        lGrid := lChild;
        lGridContainer := lEntry.Parent;
        lMatchingGridId := lTreeId;
        Inc(lMatchingGridCount);
      end;
    end;
    if lName = 'Running' then
    begin
      lFocusedCell := lChild;
    end;
    for i := Low(cCellNames) to High(cCellNames) do
    begin
      if lName = cCellNames[i] then
      begin
        Inc(lCellCounts[i]);
      end;
    end;
    Assert.AreEqual<HRESULT>(S_OK, UiaNextSibling(lWalker, lChild, lRelative));
    if lRelative <> nil then
    begin
      lPending[lPendingCount].Element := lRelative;
      lPending[lPendingCount].Parent := lEntry.Parent;
      Inc(lPendingCount);
    end;
    Assert.AreEqual<HRESULT>(S_OK, UiaFirstChild(lWalker, lChild, lRelative));
    if lRelative <> nil then
    begin
      lPending[lPendingCount].Element := lRelative;
      lPending[lPendingCount].Parent := lChild;
      Inc(lPendingCount);
    end;
  end;

  Assert.AreEqual<HRESULT>(S_OK, UiaElementFromHandle(aClient, aGridWindow, lDirectGrid));
  Assert.IsNotNull(lDirectGrid);
  Assert.AreEqual(TStringGrid.ClassName, VarToStr(UiaProperty(lDirectGrid, UIA_ClassNamePropertyId)));
  Assert.AreEqual<HWND>(aGridWindow, HWND(Cardinal(UiaProperty(lDirectGrid, UIA_NativeWindowHandlePropertyId))));
  Assert.AreEqual<HRESULT>(S_OK, UiaCurrentPattern(lDirectGrid, UIA_GridPatternId, lPattern));
  Assert.IsNotNull(lPattern, 'The UIA WM_GETOBJECT route must expose the framework Grid pattern.');
  lDirectId := UiaRuntimeIdText(lDirectGrid);
  Writeln(Format('WINDOW_ROOTS direct grid hwnd=%d runtime_id=%s', [aGridWindow, lDirectId]));

  Writeln(Format('WINDOW_ROOTS grid count=%d hwnd_matches=%d', [lGridCount, lMatchingGridCount]));
  for i := Low(cCellNames) to High(cCellNames) do
  begin
    Writeln(Format('WINDOW_ROOTS cell %s count=%d', [cCellNames[i], lCellCounts[i]]));
    Assert.AreEqual(1, lCellCounts[i], 'A visible cell must appear once in the form raw view: ' + cCellNames[i]);
  end;
  Assert.AreEqual(1, lGridCount, 'The grid must appear once in the form raw view.');
  Assert.AreEqual(1, lMatchingGridCount, 'Expected one raw-view grid matching the direct HWND.');
  Assert.AreEqual(lDirectId, lMatchingGridId, 'The raw-view grid HWND must match the ElementFromHandle runtime ID.');
  if aContainerWindow <> 0 then
  begin
    Assert.IsNotNull(lGridContainer);
    Assert.AreEqual<HWND>(aContainerWindow,
      HWND(Cardinal(UiaProperty(lGridContainer, UIA_NativeWindowHandlePropertyId))));
    RequireUiaParent(lWalker, lFocusedCell, lGrid);
    RequireUiaParent(lWalker, lGrid, lGridContainer);
  end;
end;

procedure WaitForProviderNodesReleased(aBaselineNodes: Integer; aTimeoutMs: Int64 = 2000);
var
  lMsg: TMsg;
  lRemaining: Int64;
  lSw: TStopwatch;
  lWaitMs: DWORD;
begin
  lSw := TStopwatch.StartNew;
  while True do
  begin
    while PeekMessage(lMsg, 0, 0, 0, PM_REMOVE) do
    begin
      TranslateMessage(lMsg);
      DispatchMessage(lMsg);
    end;
    if TAccessibilityProviderCoreInternals.LiveNodeCount <= aBaselineNodes then
    begin
      Exit;
    end;
    lRemaining := aTimeoutMs - lSw.ElapsedMilliseconds;
    if lRemaining <= 0 then
    begin
      Exit;
    end;
    if lRemaining > 20 then
    begin
      lWaitMs := 20;
    end else begin
      lWaitMs := DWORD(lRemaining);
    end;
    MsgWaitForMultipleObjects(0, PHandle(nil)^, False, lWaitMs, QS_ALLINPUT);
  end;
end;

procedure TStringGridAccessibilityTests.UiaRawViewContainsTheGridWindowAndItsCells;
var
  lBaselineNodes: Integer;
  lForm: TForm;
  lFormWindow: HWND;
  lGrid: TStringGrid;
  lGridWindow: HWND;
begin
  lBaselineNodes := TAccessibilityProviderCoreInternals.LiveNodeCount;
  CreateGridFixture(lForm, lGrid);
  try
    ShowFocusedGrid(lForm, lGrid);
    lFormWindow := lForm.Handle;
    lGridWindow := lGrid.Handle;
    RunGridUiaClient(
      procedure(const aClient: IUnknown)
      begin
        CheckGridInRawView(aClient, lFormWindow, lGridWindow);
      end);
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
    WaitForProviderNodesReleased(lBaselineNodes);
  end;
  Assert.AreEqual(lBaselineNodes, TAccessibilityProviderCoreInternals.LiveNodeCount,
    'Provider nodes must be released after teardown and STA message pumping.');
end;

procedure RequireMsaaName(const aAccessible: IAccessible; const aExpected: string);
var
  lName: WideString;
begin
  Assert.IsNotNull(aAccessible);
  Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accName(CHILDID_SELF, lName));
  Assert.AreEqual(aExpected, string(lName));
end;

procedure TStringGridAccessibilityTests.GridMsaaRoutePreservesParentFocusAndHitTest;
var
  lAccessible: IAccessible;
  lCell: IAccessible;
  lChild: OleVariant;
  lCount: Integer;
  lForm: TForm;
  lFormAccessible: IAccessible;
  lGrid: TStringGrid;
  lGridWindow: THandle;
  lParent: IDispatch;
  lPoint: TPoint;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lForm.Caption := 'Grid host';
    ShowFocusedGrid(lForm, lGrid);
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lGrid.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    RequireMsaaName(lAccessible, 'OrdersGrid');
    lGridWindow := 0;
    Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(lAccessible, lGridWindow));
    Assert.AreEqual<THandle>(THandle(lGrid.Handle), lGridWindow);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accParent(lParent));
    RequireMsaaName(lParent as IAccessible, 'Grid host');

    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lForm.Handle, OBJID_CLIENT,
      IID_IAccessible, lFormAccessible));
    Assert.AreEqual<HRESULT>(S_OK, lFormAccessible.Get_accChildCount(lCount));
    Assert.AreEqual(1, lCount);
    Assert.AreEqual<HRESULT>(S_OK, lFormAccessible.Get_accChild(1, lParent));
    RequireMsaaName(lParent as IAccessible, 'OrdersGrid');
    lGridWindow := 0;
    Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(lParent as IAccessible, lGridWindow));
    Assert.AreEqual<THandle>(THandle(lGrid.Handle), lGridWindow,
      'The grid reached through its MSAA parent must identify its HWND.');
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChildCount(lCount));
    Assert.AreEqual(VisibleCellCount(lGrid), lCount);

    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accFocus(lChild));
    lCell := IDispatch(lChild) as IAccessible;
    RequireMsaaName(lCell, 'Running');
    Assert.AreEqual<HRESULT>(S_OK, lCell.Get_accParent(lParent));
    RequireMsaaName(lParent as IAccessible, 'OrdersGrid');
    Assert.AreEqual<HRESULT>(S_OK, lFormAccessible.Get_accFocus(lChild));
    RequireMsaaName(IDispatch(lChild) as IAccessible, 'Running');

    lPoint := ScreenCellCenter(lGrid, 1, 1);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.accHitTest(lPoint.X, lPoint.Y, lChild));
    RequireMsaaName(IDispatch(lChild) as IAccessible, 'Alice');
    Assert.AreEqual<HRESULT>(S_OK, lFormAccessible.accHitTest(lPoint.X, lPoint.Y, lChild));
    RequireMsaaName(IDispatch(lChild) as IAccessible, 'Alice');
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

function RequireMsaaParent(const aAccessible: IAccessible; const aExpectedName: string): IAccessible;
var
  lParent: IDispatch;
begin
  Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accParent(lParent));
  Result := lParent as IAccessible;
  RequireMsaaName(Result, aExpectedName);
end;

procedure TStringGridAccessibilityTests.NestedGridPreservesUiaIdentityAndMsaaParents(aUseTabSheet: Boolean);
var
  lAccessible: IAccessible;
  lBaselineNodes: Integer;
  lChild: OleVariant;
  lContainerWindow: HWND;
  lForm: TForm;
  lFormWindow: HWND;
  lGrid: TStringGrid;
  lGridWindow: HWND;
  lPages: TPageControl;
  lPanel: TPanel;
  lParent: IDispatch;
  lSheet: TTabSheet;
begin
  lBaselineNodes := TAccessibilityProviderCoreInternals.LiveNodeCount;
  CreateGridFixture(lForm, lGrid);
  try
    lForm.Caption := 'Nested grid form';
    if aUseTabSheet then
    begin
      lPages := TPageControl.Create(lForm);
      lPages.Parent := lForm;
      lPages.Align := alClient;
      lPages.Hint := 'Orders pages|Grid pages';
      lSheet := TTabSheet.Create(lForm);
      lSheet.Caption := 'Orders tab';
      lSheet.PageControl := lPages;
      lPages.ActivePage := lSheet;
      lGrid.Parent := lSheet;
    end else begin
      lPanel := TPanel.Create(lForm);
      lPanel.Parent := lForm;
      lPanel.Align := alClient;
      lPanel.Caption := 'Orders panel';
      lGrid.Parent := lPanel;
    end;

    ShowFocusedGrid(lForm, lGrid);
    RequireFocusedGridItem('TStringGridCell', 'Running');
    lFormWindow := lForm.Handle;
    lGridWindow := lGrid.Handle;
    lContainerWindow := lGrid.Parent.Handle;
    RunGridUiaClient(
      procedure(const aClient: IUnknown)
      begin
        CheckGridInRawView(aClient, lFormWindow, lGridWindow, lContainerWindow);
      end);

    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lGridWindow, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    Assert.IsNotNull(lAccessible);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accFocus(lChild));
    lAccessible := IDispatch(lChild) as IAccessible;
    RequireMsaaName(lAccessible, 'Running');
    lAccessible := RequireMsaaParent(lAccessible, 'OrdersGrid');
    if aUseTabSheet then
    begin
      lAccessible := RequireMsaaParent(lAccessible, 'Orders tab');
      lAccessible := RequireMsaaParent(lAccessible, 'Orders pages');
    end else begin
      lAccessible := RequireMsaaParent(lAccessible, 'Orders panel');
    end;
    lAccessible := RequireMsaaParent(lAccessible, 'Nested grid form');
    Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accParent(lParent));
    lParent := nil;
    lAccessible := nil;
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
    WaitForProviderNodesReleased(lBaselineNodes);
  end;
  Assert.AreEqual(lBaselineNodes, TAccessibilityProviderCoreInternals.LiveNodeCount,
    'Provider nodes must be released after teardown and STA message pumping.');
end;

const
  cSiblingLabel = 'Grid overview';
  cSiblingGrid = 'OrdersGrid';
  cSiblingEdit = 'Native edit';
  cSiblingAdvGrid = 'AdvancedGrid';
  cSiblingFooter = 'Grid footer';

procedure ReadRawSiblings(const aWalker, aForm: IUnknown; aEditWindow: HWND; aBackward: Boolean;
  out aRawNodes, aControls: TArray<string>);
const
  cMaxSiblings = 24;
var
  lChild: IUnknown;
  lClassName: string;
  lCount: Integer;
  lControlCount: Integer;
  lDirection: string;
  lId: string;
  lName: string;
  lSibling: IUnknown;
  lWindow: HWND;
begin
  if aBackward then
  begin
    lDirection := 'backward';
    Assert.AreEqual<HRESULT>(S_OK, UiaLastChild(aWalker, aForm, lChild));
  end else begin
    lDirection := 'forward';
    Assert.AreEqual<HRESULT>(S_OK, UiaFirstChild(aWalker, aForm, lChild));
  end;
  SetLength(aRawNodes, cMaxSiblings);
  SetLength(aControls, cMaxSiblings);
  lCount := 0;
  lControlCount := 0;
  while lChild <> nil do
  begin
    Assert.IsTrue(lCount < cMaxSiblings, 'Unexpectedly long or cyclic raw sibling walk.');
    lName := VarToStr(UiaProperty(lChild, UIA_NamePropertyId));
    lClassName := VarToStr(UiaProperty(lChild, UIA_ClassNamePropertyId));
    lWindow := HWND(Cardinal(UiaProperty(lChild, UIA_NativeWindowHandlePropertyId)));
    lId := UiaRuntimeIdText(lChild);
    aRawNodes[lCount] := Format('%s [%s] hwnd=%d runtime_id=%s', [lName, lClassName, lWindow, lId]);
    Writeln('WINDOW_ROOTS siblings ' + lDirection + ' ' + aRawNodes[lCount]);
    Inc(lCount);
    if lWindow = aEditWindow then
    begin
      lName := cSiblingEdit;
    end;
    if MatchText(lName, [cSiblingLabel, cSiblingGrid, cSiblingEdit, cSiblingAdvGrid, cSiblingFooter]) then
    begin
      aControls[lControlCount] := lName;
      Inc(lControlCount);
    end;
    if aBackward then
    begin
      Assert.AreEqual<HRESULT>(S_OK, UiaPreviousSibling(aWalker, lChild, lSibling));
    end else begin
      Assert.AreEqual<HRESULT>(S_OK, UiaNextSibling(aWalker, lChild, lSibling));
    end;
    lChild := lSibling;
  end;
  SetLength(aRawNodes, lCount);
  SetLength(aControls, lControlCount);
end;

procedure CheckRawSiblingWalks(const aClient: IUnknown; aFormWindow, aEditWindow: HWND);
var
  i: Integer;
  lBackwardControls: TArray<string>;
  lBackwardNodes: TArray<string>;
  lForm: IUnknown;
  lForwardControls: TArray<string>;
  lForwardNodes: TArray<string>;
  lWalker: IUnknown;
begin
  Assert.AreEqual<HRESULT>(S_OK, UiaElementFromHandle(aClient, aFormWindow, lForm));
  Assert.IsNotNull(lForm);
  Assert.AreEqual<HRESULT>(S_OK, UiaRawViewWalker(aClient, lWalker));
  Assert.IsNotNull(lWalker);
  ReadRawSiblings(lWalker, lForm, aEditWindow, False, lForwardNodes, lForwardControls);
  ReadRawSiblings(lWalker, lForm, aEditWindow, True, lBackwardNodes, lBackwardControls);
  Writeln('WINDOW_ROOTS forward controls ' + string.Join(' > ', lForwardControls));
  Writeln('WINDOW_ROOTS backward controls ' + string.Join(' > ', lBackwardControls));

  // The unregistered form's HWND children follow native sibling Z-order.
  // The MSAA proxy then contributes the two windowless labels in semantic order.
  Assert.AreEqual(cSiblingGrid + ' > ' + cSiblingEdit + ' > ' + cSiblingAdvGrid + ' > ' +
    cSiblingLabel + ' > ' + cSiblingFooter, string.Join(' > ', lForwardControls));
  Assert.AreEqual(cSiblingFooter + ' > ' + cSiblingLabel + ' > ' + cSiblingAdvGrid + ' > ' +
    cSiblingEdit + ' > ' + cSiblingGrid, string.Join(' > ', lBackwardControls));
  Assert.AreEqual(Length(lForwardNodes), Length(lBackwardNodes), 'Both raw walks must see the same nodes.');
  for i := Low(lForwardNodes) to High(lForwardNodes) do
  begin
    Assert.AreEqual(lForwardNodes[i], lBackwardNodes[High(lBackwardNodes) - i], 'Raw walks must mirror each other.');
  end;
end;

procedure CheckSemanticSiblingOrder(aForm: TForm);
const
  cSemanticNames: array[0..3] of string = (cSiblingLabel, cSiblingGrid, cSiblingAdvGrid, cSiblingFooter);
var
  i: Integer;
  lCount: Integer;
  lAccess: IAccessibilityProviderChildAccess;
  lChild: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
begin
  Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(aForm, lRoot));
  Assert.IsTrue(Supports(lRoot, IAccessibilityProviderChildAccess, lAccess));
  Assert.AreEqual<HRESULT>(S_OK, lAccess.DirectChildCount(lCount));
  Assert.AreEqual(Length(cSemanticNames), lCount);
  for i := Low(cSemanticNames) to High(cSemanticNames) do
  begin
    Assert.AreEqual<HRESULT>(S_OK, lAccess.DirectChildAt(i, lChild));
    Assert.AreEqual(cSemanticNames[i], ProviderStringProperty(FragmentFromSimple(lChild), UIA_NamePropertyId));
  end;
end;

procedure TStringGridAccessibilityTests.UiaRawSiblingWalkPreservesHostedGridNeighbors;
const
  cKeepGeometry = SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE;
var
  lAdvGrid: TAdvStringGrid;
  lBaselineNodes: Integer;
  lEdit: TEdit;
  lEditWindow: HWND;
  lForm: TForm;
  lFormWindow: HWND;
  lGrid: TStringGrid;
  lLabel: TLabel;
begin
  lBaselineNodes := TAccessibilityProviderCoreInternals.LiveNodeCount;
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(440), ScaleValue(330));

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := cSiblingLabel;
    lLabel.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(150), ScaleValue(20));

    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Name := cSiblingGrid;
    lGrid.SetBounds(ScaleValue(8), ScaleValue(38), ScaleValue(260), ScaleValue(80));

    // The blank native edit has no framework text or nearby label, so it is only in the HWND branch.
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.SetBounds(ScaleValue(280), ScaleValue(125), ScaleValue(120), ScaleValue(24));

    lAdvGrid := TAdvStringGrid.Create(lForm);
    lAdvGrid.Parent := lForm;
    lAdvGrid.Name := cSiblingAdvGrid;
    lAdvGrid.SetBounds(ScaleValue(8), ScaleValue(156), ScaleValue(260), ScaleValue(80));

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := cSiblingFooter;
    lLabel.SetBounds(ScaleValue(8), ScaleValue(253), ScaleValue(150), ScaleValue(20));

    ShowFocusedGrid(lForm, lAdvGrid);
    lFormWindow := lForm.Handle;
    lEditWindow := lEdit.Handle;
    Assert.IsTrue(SetWindowPos(lGrid.Handle, HWND_TOP, 0, 0, 0, 0, cKeepGeometry));
    Assert.IsTrue(SetWindowPos(lEditWindow, lGrid.Handle, 0, 0, 0, 0, cKeepGeometry));
    Assert.IsTrue(SetWindowPos(lAdvGrid.Handle, lEditWindow, 0, 0, 0, 0, cKeepGeometry));
    Assert.AreEqual<HWND>(lEditWindow, GetWindow(lGrid.Handle, GW_HWNDNEXT));
    Assert.AreEqual<HWND>(lAdvGrid.Handle, GetWindow(lEditWindow, GW_HWNDNEXT));

    RunGridUiaClient(
      procedure(const aClient: IUnknown)
      begin
        CheckRawSiblingWalks(aClient, lFormWindow, lEditWindow);
      end);
    CheckSemanticSiblingOrder(lForm);
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
    WaitForProviderNodesReleased(lBaselineNodes);
  end;
  Assert.AreEqual(lBaselineNodes, TAccessibilityProviderCoreInternals.LiveNodeCount,
    'Provider nodes must be released after teardown and STA message pumping.');
end;

type
  TGridCellDescriptionProbe = class
  public
    Calls: Integer;
    SkipMiddleColumn: Boolean;
    RaiseOnRead: Boolean;
    function Describe(aGrid: TDrawGrid; aCol, aRow: Integer): string;
  end;

function TGridCellDescriptionProbe.Describe(aGrid: TDrawGrid; aCol, aRow: Integer): string;
begin
  Assert.AreEqual<DWORD>(MainThreadID, GetCurrentThreadId);
  Inc(Calls);
  if RaiseOnRead then
  begin
    raise EInvalidOperation.Create('Owner-drawn probe exception.');
  end;
  if SkipMiddleColumn and (aCol = 1) then
  begin
    Exit('');
  end;
  Result := Format('%s [%d,%d]', [aGrid.Name, aCol, aRow]);
end;

procedure TStringGridAccessibilityTests.DrawGridDescriptionNamesTheFocusedRow;
var
  lAccessible: IAccessible;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TDrawGrid;
  lName: WideString;
  lProbe: TGridCellDescriptionProbe;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.CreateNew(nil);
  lProbe := TGridCellDescriptionProbe.Create;
  try
    lGrid := TDrawGrid.Create(lForm);
    lGrid.Name := 'DrawnGrid';
    lGrid.Parent := lForm;
    lGrid.Align := alClient;
    lGrid.FixedCols := 0;
    lGrid.ColCount := 3;
    lGrid.Options := lGrid.Options + [goRowSelect];
    lProbe.SkipMiddleColumn := True;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.AreEqual<HRESULT>(S_OK, FragmentRoot(lProvider).GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    Assert.AreEqual(0, lProbe.Calls, 'Resolving focus must leave Name on demand.');
    Assert.AreEqual('DrawnGrid [0,1], DrawnGrid [2,1]', ProviderStringProperty(lFocus, UIA_NamePropertyId));
    Assert.AreEqual(3, lProbe.Calls);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lFocus as IRawElementProviderSimple);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual('DrawnGrid [0,1], DrawnGrid [2,1]', string(lName));
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.StringGridDescriptionNamesTheFocusedRow;
var
  lAccessible: IAccessible;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lName: WideString;
  lOrdinaryName: string;
  lProbe: TGridCellDescriptionProbe;
  lProvider: IAccessibilityProviderNode;
begin
  CreateGridFixture(lForm, lGrid);
  lProbe := TGridCellDescriptionProbe.Create;
  try
    lGrid.Options := lGrid.Options + [goRowSelect];
    lProbe.SkipMiddleColumn := True;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.AreEqual<HRESULT>(S_OK, FragmentRoot(lProvider).GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    lOrdinaryName := ProviderStringProperty(lFocus, UIA_NamePropertyId);
    Assert.IsTrue(lOrdinaryName.Contains('Alice'));
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    Assert.AreEqual(0, lProbe.Calls);
    Assert.AreEqual('OrdersGrid [0,1], OrdersGrid [2,1]', ProviderStringProperty(lFocus, UIA_NamePropertyId));
    Assert.AreEqual(3, lProbe.Calls, 'Read the visible columns only, including fixed columns.');
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lFocus as IRawElementProviderSimple);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual('OrdersGrid [0,1], OrdersGrid [2,1]', string(lName));

    TAccessibilityVclAdapters.ClearGridCellDescription(lGrid);
    Assert.AreEqual(lOrdinaryName, ProviderStringProperty(lFocus, UIA_NamePropertyId));
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure ProcessGridScrollMessages; forward;

const
  cEarlierDescription = 'Earlier cell description marker';
  cLaterDescription = 'Later cell description marker';

type
  TGridDescriptionMutationProbe = class
  public
    ChangeColumn: Integer;
    InitiallyProtected: Boolean;
    ProtectAfterCallback: Boolean;
    ResizeGrid: Boolean;
    FreeGrid: Boolean;
    procedure GetEditorType(aSender: TObject; aCol, aRow: Integer; var aEditor: TEditorType);
    function Describe(aGrid: TDrawGrid; aCol, aRow: Integer): string;
  end;

procedure TGridDescriptionMutationProbe.GetEditorType(aSender: TObject; aCol, aRow: Integer;
  var aEditor: TEditorType);
begin
  if (aCol = 1) and (aRow = 1) and InitiallyProtected then
  begin
    aEditor := edPassword;
  end;
end;

function TGridDescriptionMutationProbe.Describe(aGrid: TDrawGrid; aCol, aRow: Integer): string;
begin
  Result := '';
  if aRow <> 1 then
  begin
    Exit;
  end;
  if aCol = ChangeColumn then
  begin
    InitiallyProtected := ProtectAfterCallback;
    if FreeGrid then
    begin
      aGrid.Free;
    end else if ResizeGrid then
    begin
      aGrid.ColCount := 2;
    end;
  end;
  case aCol of
    1: Result := cEarlierDescription;
    2: Result := cLaterDescription;
  end;
end;

procedure TStringGridAccessibilityTests.GridDescriptionUsesProtectionAfterCallbacks(aRowName, aProtect: Boolean);
var
  lAccessible: IAccessible;
  lCell, lGridRoot, lRoot: IRawElementProviderSimple;
  lExpected, lMap, lOptInMap, lRequest: string;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lFragmentRoot: IRawElementProviderFragmentRoot;
  lGrid: TStringGrid;
  lLookup: IAccessibilityVclProviderLookup;
  lMsaaName: WideString;
  lPattern: IGridProvider;
  lPoint: TPoint;
  lProbe: TGridDescriptionMutationProbe;
  lRecorder: TGridScrollUiaRecorder;
  lRegistry: IAccessibilityAdapterRegistry;
  lTms: TAdvStringGrid;
  lUnusedRegistry: IAccessibilityAdapterRegistry;
  lValue: OleVariant;
  lCanRead: Boolean;

  function DescribedRowName(const aMap: string): string;
  var
    lDocument: TJSONValue;
    lGridChildren: TJSONArray;
    lName: string;
    lNode: TJSONValue;
  begin
    Result := '';
    lDocument := TJSONObject.ParseJSONValue(aMap);
    try
      lGridChildren := lDocument.GetValue<TJSONArray>('root.children[0].children');
      for lNode in lGridChildren do
      begin
        if lNode.GetValue<string>('className') <> 'TStringGridRow' then
        begin
          Continue;
        end;
        lName := lNode.GetValue<string>('name');
        if lName.Contains(cLaterDescription) then
        begin
          Exit(lName);
        end;
      end;
    finally
      lDocument.Free;
    end;
  end;

begin
  CreateGridFixture(lForm, lGrid, True);
  lProbe := TGridDescriptionMutationProbe.Create;
  lRecorder := nil;
  try
    lTms := lGrid as TAdvStringGrid;
    lTms.PasswordChar := '*';
    lTms.OnGetEditorType := lProbe.GetEditorType;
    lProbe.ChangeColumn := 1;
    lProbe.ProtectAfterCallback := aProtect;
    lProbe.InitiallyProtected := not aProtect;
    lRegistry := TAccessibilityAdapterRegistry.Create;
    TAccessibilityVclAdapters.RegisterDefaultAdapters(lRegistry);
    if aRowName then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
      lProbe.ChangeColumn := 2;
      // The TMS adapter goes to a registry the form does not use. Hold it in a variable: a new object passed
      // straight to a const interface parameter is never released.
      lUnusedRegistry := TAccessibilityAdapterRegistry.Create;
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lUnusedRegistry);
    end else begin
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end;
    lForm.Show;
    lGrid.SetFocus;
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    lRecorder := TGridScrollUiaRecorder.Create;
    TAccessibilityManagerInternals.SetUiaApi(lRecorder);
    TAccessibilityManager.Install(lForm, lRegistry);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    if aRowName then
    begin
      Assert.IsTrue(Supports(lRoot, IRawElementProviderFragmentRoot, lFragmentRoot));
      Assert.AreEqual<HRESULT>(S_OK, lFragmentRoot.GetFocus(lFocus));
      lCell := SimpleProvider(lFocus);
    end else begin
      Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
      Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridRoot));
      Assert.IsTrue(Supports(lGridRoot, IGridProvider, lPattern));
      Assert.AreEqual<HRESULT>(S_OK, lPattern.GetItem(1, 1, lCell));
    end;
    Assert.IsNotNull(lCell);
    lCanRead := not aProtect or TAccessibilityEditProtection.ProcessAllowsReadback;
    lExpected := '';
    if lCanRead then
    begin
      lExpected := cEarlierDescription;
      if aRowName then
      begin
        lExpected := lExpected + ', ';
      end;
    end;
    if aRowName then
    begin
      lExpected := lExpected + cLaterDescription;
    end;
    lProbe.InitiallyProtected := not aProtect;
    Assert.AreEqual<HRESULT>(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    lProbe.InitiallyProtected := not aProtect;
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lCell);
    lAccessible.Get_accName(CHILDID_SELF, lMsaaName);
    lRequest := '{"cmd":"provider.map","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle));
    lProbe.InitiallyProtected := not aProtect;
    lMap := TAccessibilityAgentBridge.Execute(lRequest + '}');
    lProbe.InitiallyProtected := not aProtect;
    lOptInMap := TAccessibilityAgentBridge.Execute(lRequest + ',"includeMaskedText":true}');
    Assert.Contains(lMap, '"ok":true');
    Assert.Contains(lOptInMap, '"ok":true');
    Assert.AreEqual(lExpected, VarToStr(lValue), 'UI Automation Name');
    Assert.AreEqual(lExpected, string(lMsaaName), 'MSAA Name');
    if aRowName then
    begin
      Assert.AreEqual(lExpected, DescribedRowName(lMap), 'Default bridge row Name');
      Assert.AreEqual(lExpected, DescribedRowName(lOptInMap), 'Request opt-in bridge row Name');
      if not lCanRead then
      begin
        Assert.IsFalse(TAccessibilityAgentBridge.Execute(lRequest + '}').Contains(cEarlierDescription),
          'The next read must also suppress the individual cell now that it is protected.');
      end;

      lTms.MouseActions.WheelAction := waMoveSelection;
      lTms.MouseActions.WheelIncrement := 1;
      lGrid.Row := 2;
      lRecorder.fFocusTarget := nil;
      lProbe.InitiallyProtected := not aProtect;
      lPoint := lGrid.ClientToScreen(Point(8, 8));
      SendMessage(lGrid.Handle, WM_MOUSEWHEEL, MakeWParam(0, WHEEL_DELTA), MakeLParam(lPoint.X, lPoint.Y));
      ProcessGridScrollMessages;
      Assert.AreEqual(1, lGrid.Row);
      Assert.IsNotNull(lRecorder.fFocusTarget, 'The wheel must publish the new row focus.');
      Assert.AreEqual<HRESULT>(S_OK, lRecorder.fFocusTarget.GetPropertyValue(UIA_NamePropertyId, lValue));
      Assert.AreEqual(lExpected, VarToStr(lValue), 'Name read from the new focus event target');
    end else begin
      Assert.AreEqual(lCanRead, lMap.Contains(cEarlierDescription), 'Default bridge cell Name');
      Assert.AreEqual(lCanRead, lOptInMap.Contains(cEarlierDescription), 'Request opt-in bridge cell Name');
    end;
  finally
    TAccessibilityManager.Uninstall;
    if lRecorder <> nil then
    begin
      lRecorder.ReleaseRecordedProviders;
    end;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridDescriptionDropsAnInvalidatedRow(aFreeGrid: Boolean);
var
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lProbe: TGridDescriptionMutationProbe;
  lProvider: IAccessibilityProviderNode;
  lValue: OleVariant;
begin
  CreateGridFixture(lForm, lGrid);
  lProbe := TGridDescriptionMutationProbe.Create;
  try
    lGrid.Options := lGrid.Options + [goRowSelect];
    lProbe.ChangeColumn := 1;
    lProbe.ResizeGrid := not aFreeGrid;
    lProbe.FreeGrid := aFreeGrid;
    lForm.Show;
    lGrid.SetFocus;
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.AreEqual<HRESULT>(S_OK, FragmentRoot(lProvider).GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    if aFreeGrid then
    begin
      Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE,
        SimpleProvider(lFocus).GetPropertyValue(UIA_NamePropertyId, lValue));
      Assert.IsTrue(VarIsEmpty(lValue));
    end else begin
      Assert.AreEqual<HRESULT>(S_OK, SimpleProvider(lFocus).GetPropertyValue(UIA_NamePropertyId, lValue));
      Assert.AreEqual(2, lGrid.ColCount);
      Assert.AreEqual('', VarToStr(lValue), 'The interrupted read must return no row Name');
      lProbe.ResizeGrid := False;
      Assert.AreEqual<HRESULT>(S_OK, SimpleProvider(lFocus).GetPropertyValue(UIA_NamePropertyId, lValue));
      Assert.AreEqual(cEarlierDescription, VarToStr(lValue), 'The next read uses the new row shape.');
    end;
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridHeadersRejectWorkerThread(aClear: Boolean);
var
  lComponents: Integer;
  lGrid: TStringGrid;
  lRejected: Boolean;
  lThread: TThread;
begin
  // A standalone, handle-less grid keeps a failed guard from reaching an installed form hook.
  lGrid := TStringGrid.Create(nil);
  try
    if aClear then
    begin
      TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], [0]);
    end;
    lComponents := lGrid.ComponentCount;
    lRejected := False;
    lThread := TThread.CreateAnonymousThread(
      procedure
      begin
        try
          if aClear then
          begin
            TAccessibilityVclAdapters.ClearGridHeaders(lGrid);
          end else begin
            TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], [0]);
          end;
        except
          on EInvalidOperation do
          begin
            lRejected := True;
          end;
        end;
      end);
    lThread.FreeOnTerminate := False;
    lThread.Start;
    JoinUiaClient(lThread);
    Assert.IsTrue(lRejected, 'Header configuration must raise EInvalidOperation off the VCL thread.');
    Assert.AreEqual(lComponents, lGrid.ComponentCount, 'A rejected call must leave the declaration alone.');
    Assert.IsFalse(lGrid.HandleAllocated);
  finally
    lGrid.Free;
  end;
end;

procedure TStringGridAccessibilityTests.DrawGridDescriptionRegistrationKeepsTheWindowLazy;
var
  lAccessible: IAccessible;
  lApi: TGridScrollUiaRecorder;
  lChildCount: Integer;
  lForm: TForm;
  lGrid: TDrawGrid;
  lGridProvider: IRawElementProviderSimple;
  lLogPath: string;
  lLookup: IAccessibilityVclProviderLookup;
  lProbe: TGridCellDescriptionProbe;
  lRoot: IRawElementProviderSimple;
  lTabs: TPageControl;
  lFirst, lSecond: TTabSheet;
  lValue: OleVariant;
begin
  TAccessibilityManager.Uninstall;
  lLogPath := TPath.GetTempFileName;
  lForm := TForm.CreateNew(nil);
  lProbe := TGridCellDescriptionProbe.Create;
  lApi := nil;
  try
    lTabs := TPageControl.Create(lForm);
    lTabs.Parent := lForm;
    lFirst := TTabSheet.Create(lForm);
    lFirst.PageControl := lTabs;
    lSecond := TTabSheet.Create(lForm);
    lSecond.PageControl := lTabs;
    lTabs.ActivePage := lFirst;
    lGrid := TDrawGrid.Create(lForm);
    lGrid.Parent := lSecond;
    lForm.HandleNeeded;
    TAccessibilityDiagnostics.Configure(lLogPath);
    lApi := TGridScrollUiaRecorder.Create;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(lForm);
    Assert.IsFalse(lGrid.HandleAllocated);
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    Assert.IsFalse(lGrid.HandleAllocated, 'Registering a description must leave the HWND lazy.');
    TAccessibilityVclAdapters.ClearGridCellDescription(lGrid);
    Assert.IsFalse(lGrid.HandleAllocated);
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    lTabs.ActivePage := lSecond;
    lGrid.HandleNeeded;
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider), 'Look up the grid after VCL creates its HWND.');
    Assert.AreEqual<HRESULT>(S_OK, lGridProvider.GetPropertyValue(UIA_NativeWindowHandlePropertyId, lValue));
    Assert.AreEqual<HWND>(lGrid.Handle, HWND(Cardinal(lValue)), 'The provider must bind the first real grid HWND.');
    lApi.fWatchHwnd := lGrid.Handle;
    SendMessage(lGrid.Handle, WM_GETOBJECT, 0, UiaRootObjectId);
    Assert.AreEqual(1, lApi.fGridHandouts);
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lGrid.Handle, OBJID_CLIENT, IID_IAccessible,
      lAccessible));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChildCount(lChildCount));
    Assert.IsTrue(lChildCount > 0, 'The first real HWND must expose its framework MSAA children.');
    Assert.AreEqual(0, lProbe.Calls);
  finally
    TAccessibilityManager.Uninstall;
    if lApi <> nil then
    begin
      lApi.ReleaseRecordedProviders;
    end;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    TAccessibilityDiagnostics.Disable;
    lForm.Free;
    lProbe.Free;
    TFile.Delete(lLogPath);
  end;
end;

procedure TStringGridAccessibilityTests.DrawGridDescriptionQueriesKeepTheWindowLazy;
var
  lAccessible: IAccessible;
  lChildCount: Integer;
  lForm: TForm;
  lFragment, lTarget: IRawElementProviderFragment;
  lGrid: TDrawGrid;
  lGridProvider: IRawElementProviderSimple;
  lGridRoot: IRawElementProviderFragmentRoot;
  lLookup: IAccessibilityVclProviderLookup;
  lProbe: TGridCellDescriptionProbe;
  lRoot: IRawElementProviderSimple;
  lValue: OleVariant;
begin
  TAccessibilityManager.Uninstall;
  lForm := TForm.CreateNew(nil);
  lProbe := TGridCellDescriptionProbe.Create;
  try
    lGrid := TDrawGrid.Create(lForm);
    lGrid.Parent := lForm;
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    TAccessibilityManager.Install(lForm);
    Assert.IsFalse(lGrid.HandleAllocated, 'Installation must leave the registered grid lazy.');
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider), 'Look up the visible grid without an HWND.');
    Assert.IsTrue(Supports(lGridProvider, IRawElementProviderFragment, lFragment));
    Assert.AreEqual<HRESULT>(S_OK, lFragment.Navigate(NavigateDirection_FirstChild, lTarget));
    Assert.IsTrue(lTarget = nil);
    Assert.AreEqual<HRESULT>(S_OK, lGridProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.IsTrue(Supports(lGridProvider, IRawElementProviderFragmentRoot, lGridRoot));
    Assert.AreEqual<HRESULT>(S_OK, lGridRoot.ElementProviderFromPoint(0, 0, lTarget));
    Assert.IsTrue(lTarget = nil);

    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lGridProvider);
    Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accChildCount(lChildCount),
      'The windowless grid is unavailable for MSAA child enumeration.');
    Assert.AreEqual(0, lChildCount);
    Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.accNavigate(NAVDIR_FIRSTCHILD, CHILDID_SELF, lValue),
      'MSAA navigation must find no child on the windowless grid.');
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.accHitTest(0, 0, lValue), 'MSAA point lookup must complete.');
    Assert.AreEqual(CHILDID_SELF, Integer(lValue), 'A miss resolves to the grid itself.');
    Assert.IsFalse(lGrid.HandleAllocated, 'Navigation, property reads and point lookups must leave the grid lazy.');
    Assert.IsFalse(lForm.HandleAllocated, 'The form window must remain lazy as well.');
    Assert.AreEqual(0, lProbe.Calls);
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.TmsDescriptionUsesDisplayCoordinatesAndMergeRepresentative;
var
  lCell: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TStringGrid;
  lProbe: TGridCellDescriptionProbe;
  lProvider: IAccessibilityProviderNode;
  lTms: TAdvStringGrid;
  lPattern: IGridProvider;
  lValue: OleVariant;
begin
  CreateGridFixture(lForm, lGrid, True);
  lProbe := TGridCellDescriptionProbe.Create;
  try
    lTms := lGrid as TAdvStringGrid;
    lTms.RowCount := 8;
    lTms.ColCount := 8;
    lTms.DefaultColWidth := 30;
    lTms.DefaultRowHeight := 15;
    lTms.MergeCells(2, 2, 2, 2);
    TAccessibilityVclAdapters.SetGridCellDescription(lTms, lProbe.Describe);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TAccessibilityAdapterRegistry.Compose(
      [TAccessibilityVclAdapters.RegisterDefaultAdapters, TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]));
    Assert.IsTrue(Supports(FirstChildFragment(lProvider.FragmentProvider), IGridProvider, lPattern));
    Assert.AreEqual<HRESULT>(S_OK, lPattern.GetItem(3, 3, lCell));
    Assert.IsNotNull(lCell);
    Assert.AreEqual<HRESULT>(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(lGrid.Name + ' [2,2]', string(lValue));
    lTms.HideColumn(1);
    Assert.AreEqual(2, lTms.RealColIndex(1));
    Assert.AreEqual<HRESULT>(S_OK, lPattern.GetItem(1, 1, lCell));
    Assert.IsNotNull(lCell);
    Assert.AreEqual<HRESULT>(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(lGrid.Name + ' [1,1]', string(lValue));
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.DrawGridDescriptionTogglesTheHostedCellTree(aSetBeforeInstall: Boolean);
var
  lAccessible: IAccessible;
  lCell: IRawElementProviderSimple;
  lFragment: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TDrawGrid;
  lGridItem: IGridItemProvider;
  lGridPattern: IGridProvider;
  lGridRoot: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lRoot: IRawElementProviderSimple;
  lProbe: TGridCellDescriptionProbe;
  lValue: OleVariant;
  lChildCount: Integer;
  lIndex: Integer;
begin
  TAccessibilityManager.Uninstall;
  lForm := TForm.CreateNew(nil);
  lProbe := TGridCellDescriptionProbe.Create;
  try
    lGrid := TDrawGrid.Create(lForm);
    lGrid.Name := 'DrawnGrid';
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 210, 100);
    lGrid.RowCount := 100;
    lGrid.ColCount := 25;
    lGrid.HandleNeeded;
    if aSetBeforeInstall then
    begin
      TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    end;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    if not aSetBeforeInstall then
    begin
      Assert.IsFalse(lLookup.TryFindProviderForControl(lGrid, lGridRoot));
      TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    end;
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridRoot));
    Assert.IsTrue(Supports(lGridRoot, IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.IsNotNull(lCell);
    Assert.AreEqual(0, lProbe.Calls);
    Assert.IsTrue(Supports(lCell, IRawElementProviderFragment, lFragment));
    Assert.AreEqual('DrawnGrid [1,1]', ProviderStringProperty(lFragment, UIA_NamePropertyId));
    Assert.IsTrue(Supports(lCell, IGridItemProvider, lGridItem));
    Assert.AreEqual<HRESULT>(S_OK, lGridItem.Get_Row(lIndex));
    Assert.AreEqual(1, lIndex);
    Assert.AreEqual<HRESULT>(S_OK, lGridItem.Get_Column(lIndex));
    Assert.AreEqual(1, lIndex);
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(80, 20, lCell));
    Assert.IsTrue(lCell = nil);
    Assert.AreEqual(1, lProbe.Calls);

    TAccessibilityVclAdapters.ClearGridCellDescription(lGrid);
    Assert.IsFalse(lLookup.TryFindProviderForControl(lGrid, lGridRoot));
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE,
      (lFragment as IRawElementProviderSimple).GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lGrid.Handle, OBJID_CLIENT, IID_IAccessible,
      lAccessible));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChildCount(lChildCount));
    Assert.AreEqual(0, lChildCount);
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.StringGridDescriptionIsOnDemandAndRespectsMaskedText;
const
  cOrdinaryText = 'Ordinary cell value';
var
  lApi: TGridScrollUiaRecorder;
  lCell, lOffscreen: IRawElementProviderSimple;
  lEditor: HWND;
  lBoundaryFailures: NativeUInt;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridPattern: IGridProvider;
  lLookup: IAccessibilityVclProviderLookup;
  lProbe: TGridCellDescriptionProbe;
  lRoot, lGridRoot: IRawElementProviderSimple;
  lValue: OleVariant;
  lIdleDone: Boolean;
  lCalls: Integer;
begin
  TAccessibilityManager.Uninstall;
  CreateGridFixture(lForm, lGrid);
  lProbe := TGridCellDescriptionProbe.Create;
  lApi := nil;
  try
    lGrid.Options := lGrid.Options + [goEditing];
    lGrid.Cells[lGrid.Col, lGrid.Row] := cOrdinaryText;
    lForm.Show;
    lGrid.SetFocus;
    lGrid.EditorMode := True;
    lEditor := GetFocus;
    Assert.IsTrue(IsChild(lGrid.Handle, lEditor));
    lApi := TGridScrollUiaRecorder.Create;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(lForm);
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lProbe.Describe);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridRoot));
    Assert.IsTrue(Supports(lGridRoot, IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(lGrid.Row, lGrid.Col, lCell));
    lGrid.Cells[lGrid.Col, lGrid.Row] := 'Changed ordinary value';
    lApi.fReadGridNameOnPropertyChange := True;
    lIdleDone := True;
    Application.OnIdle(Application, lIdleDone);
    Assert.AreEqual(0, lApi.fGridNameReadCount, 'Idle must not publish ordinary Name changes for described cells.');
    Assert.AreEqual(0, lProbe.Calls, 'Idle must leave descriptions on demand.');
    lApi.fReadGridNameOnPropertyChange := False;
    Assert.AreEqual<HRESULT>(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(Format('%s [%d,%d]', [lGrid.Name, lGrid.Col, lGrid.Row]), string(lValue));
    Assert.AreEqual(1, lProbe.Calls);

    lProbe.RaiseOnRead := True;
    lBoundaryFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    Assert.AreEqual<HRESULT>(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual('Changed ordinary value', string(lValue));
    Assert.AreEqual<NativeUInt>(lBoundaryFailures + 1, TAccessibilityDiagnostics.BoundaryFailureCount);
    lProbe.RaiseOnRead := False;
    lCalls := lProbe.Calls;

    SendMessage(lEditor, EM_SETPASSWORDCHAR, Ord('*'), 0);
    Assert.AreEqual<LRESULT>(Ord('*'), SendMessage(lEditor, EM_GETPASSWORDCHAR, 0, 0));
    Assert.AreEqual<HRESULT>(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    if TAccessibilityEditProtection.ProcessAllowsReadback then
    begin
      Assert.AreEqual(Format('%s [%d,%d]', [lGrid.Name, lGrid.Col, lGrid.Row]), string(lValue));
    end else begin
      Assert.AreEqual('', string(lValue));
    end;
    Inc(lCalls);
    Assert.AreEqual(lCalls, lProbe.Calls, 'Protection is decided after the callback.');
    SendMessage(lEditor, EM_SETPASSWORDCHAR, 0, 0);

    lGrid.RowCount := 100;
    lGrid.Cells[1, 90] := 'Offscreen ordinary value';
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(90, 1, lOffscreen));
    Assert.IsNotNull(lOffscreen);
    Assert.AreEqual<HRESULT>(S_OK, lOffscreen.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual('Offscreen ordinary value', string(lValue));
    Assert.AreEqual(lCalls, lProbe.Calls);

    TAccessibilityVclAdapters.ClearGridCellDescription(lGrid);
    Assert.AreEqual<HRESULT>(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual('Changed ordinary value', string(lValue));
    lApi.fReadGridNameOnPropertyChange := True;
    lGrid.Cells[lGrid.Col, lGrid.Row] := 'Changed after clearing the callback';
    Application.OnIdle(Application, lIdleDone);
    Assert.IsTrue(lApi.fGridNameReadCount > 0, 'Ordinary Name changes resume after the callback is cleared.');
  finally
    TAccessibilityManager.Uninstall;
    if lApi <> nil then
    begin
      lApi.ReleaseRecordedProviders;
    end;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.ChildProbeAllowsLateReadiness;
var
  lStarted: UInt64;
begin
  if ParamStr(1) = cLateProbeReady then
  begin
    // Cross the former five-second readiness limit inside the overall probe budget.
    lStarted := GetTickCount64;
    Sleep(5500);
    Assert.IsTrue(GetTickCount64 - lStarted > 5000);
    SignalUiaChildProbeReady;
    Exit;
  end;
  Assert.AreEqual<DWORD>(0, RunUiaChildProbe(cLateProbeReady, 'late readiness probe'));
end;

procedure TStringGridAccessibilityTests.GridPasswordGlyphDoesNotMaskOrdinaryCells(aUseTms, aUseTmsAdapter: Boolean;
  const aGridType: string);
const
  cCellText = 'ordinary grid cell text';
var
  lAccessible: IAccessible;
  lCell: IRawElementProviderSimple;
  lControl: TJSONValue;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridClass: TStringGridFixtureClass;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lItems: TJSONArray;
  lJson: TJSONValue;
  lMap: string;
  lRef: string;
  lRegistry: IAccessibilityAdapterRegistry;
  lRoot: IAccessibilityProviderNode;
  lState: OleVariant;
  lTarget: string;
  lText: WideString;

  procedure AssertOrdinaryMap(const aMap: string);
  begin
    Assert.Contains(aMap, '"ok":true');
    Assert.IsFalse(aMap.Contains('"isPassword":true'), 'Bridge reports an ordinary grid as protected.');
    Assert.Contains(aMap, cCellText);
  end;

begin
  lGridClass := TGridWithPasswordGlyph;
  if aGridType = 'TAdvColumnGrid' then
  begin
    lGridClass := TAdvColumnGrid;
  end else if aGridType = 'TDBAdvGrid' then
  begin
    lGridClass := TDBAdvGrid;
  end else if aUseTms then
  begin
    lGridClass := TAdvStringGrid;
  end;
  CreateGridFixture(lForm, lGrid, aUseTms, lGridClass);
  try
    if aUseTms then
    begin
      (lGrid as TAdvStringGrid).PasswordChar := '*';
    end else begin
      (lGrid as TGridWithPasswordGlyph).PasswordChar := '*';
    end;
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lGrid));
    lGrid.Cells[lGrid.Col, lGrid.Row] := cCellText;
    lRegistry := nil;
    if aUseTmsAdapter then
    begin
      lRegistry := TAccessibilityAdapterRegistry.Create;
      TAccessibilityVclAdapters.RegisterDefaultAdapters(lRegistry);
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    lGridFragment := FirstChildFragment(lRoot.FragmentProvider);
    Assert.AreEqual<HRESULT>(S_OK, SimpleProvider(lGridFragment).GetPropertyValue(UIA_IsPasswordPropertyId, lState));
    Assert.AreEqual<Integer>(varBoolean, VarType(lState), 'The grid reports UIA IsPassword as a Boolean.');
    Assert.IsFalse(Boolean(lState), 'Grid UIA IsPassword');
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lGridFragment));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(CHILDID_SELF, lState));
    Assert.AreEqual(0, Integer(lState) and STATE_SYSTEM_PROTECTED, 'Grid MSAA state');
    Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_GridPatternId), IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(lGrid.Row, lGrid.Col, lCell));
    Assert.AreEqual(0, ProviderIntProperty(FragmentFromSimple(lCell), UIA_IsPasswordPropertyId),
      'Cell UIA IsPassword');
    Assert.AreEqual(cCellText, ProviderStringProperty(FragmentFromSimple(lCell), UIA_NamePropertyId));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lCell);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lText));
    Assert.AreEqual(cCellText, string(lText));

    TAccessibilityManager.Install(lForm, lRegistry);
    try
      lTarget := '","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle)) + '}';
      lMap := TAccessibilityAgentBridge.Execute('{"cmd":"form.map' + lTarget);
      AssertOrdinaryMap(lMap);
      lJson := TJSONObject.ParseJSONValue(lMap);
      try
        Assert.IsNotNull(lJson);
        lItems := lJson.GetValue<TJSONArray>('controls');
        lRef := '';
        for lControl in lItems do
        begin
          if lControl.GetValue<string>('name') = lGrid.Name then
          begin
            lRef := lControl.GetValue<string>('ref');
            Break;
          end;
        end;
        Assert.AreNotEqual('', lRef, 'Bridge grid reference');
      finally
        lJson.Free;
      end;
      AssertOrdinaryMap(TAccessibilityAgentBridge.Execute('{"cmd":"control.info","ref":"' + lRef + '"}'));
      AssertOrdinaryMap(TAccessibilityAgentBridge.Execute('{"cmd":"controls.info","refs":["' + lRef + '"]}'));
      AssertOrdinaryMap(TAccessibilityAgentBridge.Execute('{"cmd":"provider.map' + lTarget));
    finally
      TAccessibilityManager.Uninstall;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.NameAuditSkipsInternalTmsGridChildren;
var
  lApplicationEdit: TEdit;
  lApplicationScrollBar: TScrollBar;
  lForeignEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridOwnedEdit: TEdit;
  lIssue: TAccessibilityNameAuditIssue;
  lOwnerlessEdit: TEdit;
  lReport: TAccessibilityNameAuditReport;
  lSeen: TStringList;
begin
  CreateGridFixture(lForm, lGrid, True);
  lOwnerlessEdit := TEdit.Create(nil);
  lSeen := TStringList.Create;
  try
    Assert.IsTrue(lGrid.ControlCount > 0, 'The TMS grid must have internal children.');
    lApplicationEdit := TEdit.Create(lForm);
    lApplicationEdit.Name := 'ApplicationOwnedEdit';
    lApplicationEdit.Parent := lGrid;
    lApplicationEdit.Visible := False;
    lOwnerlessEdit.Name := 'OwnerlessEdit';
    lOwnerlessEdit.Parent := lGrid;
    lOwnerlessEdit.Visible := False;
    lForeignEdit := TEdit.Create(TComponent.Create(lForm));
    lForeignEdit.Name := 'ForeignOwnedEdit';
    lForeignEdit.Parent := lGrid;
    lForeignEdit.Visible := False;
    lGridOwnedEdit := TEdit.Create(lGrid);
    lGridOwnedEdit.Name := 'GridOwnedApplicationEdit';
    lGridOwnedEdit.Parent := lGrid;
    lGridOwnedEdit.Visible := False;
    lApplicationScrollBar := TScrollBar.Create(lGrid);
    lApplicationScrollBar.Parent := lGrid;
    lApplicationScrollBar.TabStop := False;
    lApplicationScrollBar.Ctl3D := False;
    lApplicationScrollBar.Kind := sbVertical;
    lApplicationScrollBar.Visible := False;
    lReport := TAccessibilityScanner.AuditFormNames(lForm, 6);
    Assert.AreEqual(6, lReport.ControlsExamined, 'Only the grid and application controls use the audit budget.');
    Assert.IsFalse(lReport.Truncated, 'Grid internals must not exhaust the budget.');
    for lIssue in lReport.Issues do
    begin
      if lIssue.ControlName = lGrid.Name then
      begin
        Assert.AreNotEqual(nakProtected, lIssue.Kind);
        Continue;
      end;
      Assert.AreEqual(nakFallbackName, lIssue.Kind);
      lSeen.Add(lIssue.ControlName);
    end;
    lSeen.Sort;
    Assert.AreEqual('ApplicationOwnedEdit,ForeignOwnedEdit,GridOwnedApplicationEdit,OwnerlessEdit', lSeen.CommaText);
  finally
    lSeen.Free;
    lOwnerlessEdit.Free;
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderExposesDataGridPatternsAndVisibleCells;
var
  lCellFragment: IRawElementProviderFragment;
  lCellItem: IGridItemProvider;
  lCellSimple: IRawElementProviderSimple;
  lColumnCount: Integer;
  lContainingGrid: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lRowCount: Integer;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    Assert.AreEqual(UIA_DataGridControlTypeId, ProviderIntProperty(lGridFragment, UIA_ControlTypePropertyId));
    Assert.AreEqual('OrdersGrid', ProviderStringProperty(lGridFragment, UIA_NamePropertyId));
    Assert.AreEqual(TStringGrid.ClassName, ProviderStringProperty(lGridFragment, UIA_ClassNamePropertyId));

    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.Get_RowCount(lRowCount));
    Assert.AreEqual(lGrid.RowCount, lRowCount);
    Assert.AreEqual(S_OK, lGridPattern.Get_ColumnCount(lColumnCount));
    Assert.AreEqual(lGrid.ColCount, lColumnCount);
    Assert.IsNotNull(ProviderPattern(lGridFragment, UIA_SelectionPatternId));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCellSimple));
    Assert.IsNotNull(lCellSimple);
    lCellFragment := FragmentFromSimple(lCellSimple);
    Assert.AreEqual('Alice', ProviderStringProperty(lCellFragment, UIA_NamePropertyId));
    Assert.AreEqual(UIA_DataItemControlTypeId, ProviderIntProperty(lCellFragment, UIA_ControlTypePropertyId));
    AssertCellBounds(lGrid, 1, 1, lCellFragment);

    lPattern := ProviderPattern(lCellFragment, UIA_GridItemPatternId);
    Assert.IsTrue(Supports(lPattern, IGridItemProvider, lCellItem));
    Assert.AreEqual(S_OK, lCellItem.Get_ContainingGrid(lContainingGrid));
    Assert.IsNotNull(lContainingGrid);

    Assert.AreEqual(VisibleCellCount(lGrid), ChildFragmentCount(lGridFragment));
    Assert.IsTrue(ChildNameExists(lGridFragment, 'Running'));
    Assert.IsFalse(ChildNameExists(lGridFragment, 'Hidden far cell'));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.SelectionItemRequestsOnlyTheTarget(const aScenario: string);
var
  lCell: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TStringGrid; //PALOFF WARN46 form-owned fixture setup is intentional
  lGridFragment: IRawElementProviderFragment;
  lGridItem: IGridItemProvider;
  lGridPattern: IGridProvider;
  lInitialMoveCount: Integer;
  lProbe: TGridSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lResult: HResult;
  lRow: IRawElementProviderFragment;
  lRowIndex: Integer;
  lSelectionItem: ISelectionItemProvider;
  lTargetCol: Integer;
begin
  CreateGridFixture(lForm, lGrid, False, TGridSelectionProbe);
  try
    Assert.IsTrue(lGrid is TGridSelectionProbe, 'The fixture must create a grid selection probe.');
    lProbe := lGrid as TGridSelectionProbe;
    lGrid.Col := 1;
    lGrid.Row := 1;
    if aScenario = 'RowVeto' then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    lTargetCol := 2;
    if aScenario = 'RowVeto' then
    begin
      lTargetCol := lGrid.Col;
      lForm.Show;
      lGrid.SetFocus;
      Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
      lGrid.Row := 2;
      Assert.AreEqual<HResult>(S_OK, FragmentRoot(lProvider).GetFocus(lRow));
      lGrid.Row := 1;
      Assert.IsTrue(Supports(lRow, IGridItemProvider, lGridItem));
      Assert.AreEqual(S_OK, lGridItem.Get_Row(lRowIndex));
      Assert.AreEqual(2, lRowIndex);
      Assert.IsTrue(Supports(lRow, ISelectionItemProvider, lSelectionItem));
    end else begin
      Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_GridPatternId), IGridProvider, lGridPattern));
      Assert.AreEqual(S_OK, lGridPattern.GetItem(2, lTargetCol, lCell));
      Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));
    end;

    lInitialMoveCount := lProbe.fMoveCount;
    lProbe.fVeto := (aScenario = 'Veto') or (aScenario = 'Stale') or (aScenario = 'RowVeto');
    lProbe.fHideTarget := aScenario = 'Stale';
    lGrid.OnSelectCell := lProbe.ObserveSelection;
    if aScenario = 'Add' then
    begin
      lResult := lSelectionItem.AddToSelection;
    end else begin
      lResult := lSelectionItem.Select;
    end;

    if aScenario = 'Stale' then
    begin
      Assert.AreEqual<HResult>(UIA_E_ELEMENTNOTAVAILABLE, lResult, 'The callback hid the grid');
    end else if lProbe.fVeto then
    begin
      Assert.AreEqual<HResult>(E_FAIL, lResult, 'The application vetoed the selection');
    end else begin
      Assert.AreEqual<HResult>(S_OK, lResult);
    end;
    Assert.AreEqual(1, lProbe.fAttemptCount, 'OnSelectCell must only see the requested cell');
    Assert.AreEqual(lTargetCol, lProbe.fLastAttempt.X, 'Requested column');
    Assert.AreEqual(2, lProbe.fLastAttempt.Y, 'Requested row');
    if lProbe.fVeto then
    begin
      Assert.AreEqual(1, lGrid.Col);
      Assert.AreEqual(1, lGrid.Row);
      Assert.AreEqual(0, lProbe.fMoveCount - lInitialMoveCount, 'A veto cannot move the selection');
    end else begin
      Assert.AreEqual(lTargetCol, lGrid.Col);
      Assert.AreEqual(2, lGrid.Row);
      Assert.AreEqual(1, lProbe.fMoveCount - lInitialMoveCount, 'SelectionMoved must run once');
      Assert.AreEqual(lTargetCol, lProbe.fLastMove.X);
      Assert.AreEqual(2, lProbe.fLastMove.Y);
      Assert.AreEqual<HResult>(S_OK, lSelectionItem.Select, 'Selecting the current cell is a no-op');
      Assert.AreEqual(1, lProbe.fAttemptCount, 'The no-op must not call OnSelectCell again');
      Assert.AreEqual(1, lProbe.fMoveCount - lInitialMoveCount, 'The no-op must not call SelectionMoved again');
    end;
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.SelectionItemHonorsGridMode(aUseTms: Boolean; const aMode: string;
  aRow, aCol, aFinalRow, aFinalCol: Integer; const aStatus: string; aAttempts: Integer);
var
  lCell: IRawElementProviderSimple;
  lExpected: HResult;
  lForm: TForm;
  lGrid: TStringGrid; //PALOFF WARN46 form-owned fixture setup is intentional
  lGridPattern: IGridProvider;
  lProbe: TGridModeSelectionProbe;
  lProvider: IAccessibilityProviderNode;
  lRegistry: IAccessibilityAdapterRegistry;
  lResult: HResult;
  lSelection: TGridRect;
  lSelectionItem: ISelectionItemProvider;
begin
  CreateGridFixture(lForm, lGrid, aUseTms);
  lProbe := TGridModeSelectionProbe.Create;
  try
    lGrid.Col := 1;
    if (aMode = 'Row') or (aMode = 'Current row') then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end else if aMode = 'Row merge' then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
      TAdvStringGrid(lGrid).MergeCells(1, 1, 1, 2);
    end else if aMode = 'Range' then
    begin
      lGrid.Options := lGrid.Options + [goRangeSelect];
      lSelection := TGridRect(Rect(2, 2, 1, 1));
      lGrid.Selection := lSelection;
    end else if aMode = 'Editor' then
    begin
      lGrid.Options := lGrid.Options + [goEditing, goAlwaysShowEditor];
      lForm.Show;
      lGrid.SetFocus;
      if aUseTms then
      begin
        TAdvStringGrid(lGrid).ShowInplaceEdit;
      end else begin
        lGrid.EditorMode := True;
      end;
      Assert.IsTrue(lGrid.EditorMode, 'The editor must be open before UIA selects a cell');
    end else if aMode = 'Merge' then
    begin
      lGrid.ColWidths[3] := lGrid.DefaultColWidth;
      lGrid.RowHeights[3] := lGrid.DefaultRowHeight;
      TAdvStringGrid(lGrid).MergeCells(2, 2, 2, 2);
    end;

    if aUseTms then
    begin
      lRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
        TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
      TAdvStringGrid(lGrid).OnCellChanging := lProbe.TmsSelect;
    end else begin
      lGrid.OnSelectCell := lProbe.VclSelect;
    end;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual<HResult>(S_OK, lGridPattern.GetItem(aRow, aCol, lCell));
    if aStatus = 'S_OK' then
    begin
      lExpected := S_OK;
    end else if aStatus = 'E_FAIL' then
    begin
      lExpected := E_FAIL;
    end else begin
      lExpected := UIA_E_ELEMENTNOTAVAILABLE;
    end;
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem), 'Grid cell selection pattern');
    lResult := lSelectionItem.Select;
    Assert.AreEqual(aFinalRow, lGrid.Row, 'Final row');
    Assert.AreEqual(aFinalCol, lGrid.Col, 'Final column');
    Assert.AreEqual<HResult>(lExpected, lResult, 'Select result');
    Assert.AreEqual(aAttempts, lProbe.Attempts, 'Navigation callback count');
    if aMode = 'Range' then
    begin
      Assert.AreEqual(2, lGrid.Selection.Left);
      Assert.AreEqual(2, lGrid.Selection.Top);
      Assert.AreEqual(2, lGrid.Selection.Right);
      Assert.AreEqual(2, lGrid.Selection.Bottom);
    end;
    if (aMode = 'Row') or (aMode = 'Current row') then
    begin
      Assert.AreEqual<HResult>(S_OK, lSelectionItem.Select, 'Current row is already selected');
      Assert.AreEqual(aAttempts, lProbe.Attempts, 'Selecting the current row must not navigate again');
    end;
  finally
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.OffMainSelectionItemCallsCountOnceAndLogOnce;
var
  lBefore, lAfterContainer, lAfterSelection: Int64;
  lCell: IRawElementProviderSimple;
  lContainerResult, lSelectionResult: HRESULT;
  lExpectedMessage: string;
  lForm: TForm;
  lGrid: TStringGrid; //PALOFF WARN46 form-owned fixture setup is intentional
  lGridPattern: IGridProvider;
  lLine: string;
  lLogCount: Integer;
  lLogPath: string;
  lMessageMatched: Boolean;
  lProvider: IAccessibilityProviderNode;
  lSelectionItem: ISelectionItemProvider;
  lThread: TThread;
  lWorkerId: Cardinal;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(ProviderPattern(FirstChildFragment(lProvider.FragmentProvider), UIA_GridPatternId),
      IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.IsTrue(Supports(lCell, ISelectionItemProvider, lSelectionItem));
  finally
    lForm.Free;
  end;

  // The retained cell is disconnected, so direct calls test the boundary without touching VCL from the worker.
  lLogPath := TPath.GetTempFileName;
  try
    TAccessibilityDiagnostics.Configure(lLogPath);
    try
      lThread := TThread.CreateAnonymousThread(
        procedure
        var
          lContainer: IRawElementProviderSimple;
        begin
          lWorkerId := GetCurrentThreadId;
          lBefore := TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderCallsOffMainThread;
          lContainerResult := lSelectionItem.Get_SelectionContainer(lContainer);
          lAfterContainer := TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderCallsOffMainThread;
          lSelectionResult := lSelectionItem.AddToSelection;
          lAfterSelection := TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderCallsOffMainThread;
        end);
      lThread.FreeOnTerminate := False;
      lThread.Start;
      JoinUiaClient(lThread);

      Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lContainerResult);
      Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lSelectionResult);
      Assert.AreEqual<Int64>(1, lAfterContainer - lBefore,
        Format('Get_SelectionContainer counted %d calls and AddToSelection counted %d.',
          [lAfterContainer - lBefore, lAfterSelection - lAfterContainer]));
      Assert.AreEqual<Int64>(1, lAfterSelection - lAfterContainer, 'AddToSelection must count once.');

      TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
      Assert.AreEqual<Int64>(lAfterSelection, TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderCallsOffMainThread,
        'Resetting timing metrics must preserve the process-wide count.');

      RequireDiagnosticsFlush;
    finally
      TAccessibilityDiagnostics.Disable;
    end;

    lLogCount := 0;
    lMessageMatched := False;
    lExpectedMessage := Format(
      'UI Automation provider Get_SelectionContainer called off the VCL main thread (thread %d, main thread %d).',
      [lWorkerId, MainThreadID]);
    for lLine in TFile.ReadAllLines(lLogPath) do
    begin
      if Pos('called off the VCL main thread', lLine) > 0 then
      begin
        Inc(lLogCount);
        lMessageMatched := Pos(lExpectedMessage, lLine) > 0;
      end;
    end;
    Assert.AreEqual(1, lLogCount, 'Only the first off-main call should be logged.');
    Assert.IsTrue(lMessageMatched, 'The log must identify the first method and both thread IDs.');
  finally
    TFile.Delete(lLogPath);
  end;
end;

procedure TStringGridAccessibilityTests.GridPatternGetItemReturnsValidOffscreenCells;
var
  lCellFragment: IRawElementProviderFragment;
  lCellSimple: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
begin
  CreateScrollableGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));

    Assert.AreEqual(S_OK, lGridPattern.GetItem(6, 6, lCellSimple));
    Assert.IsNotNull(lCellSimple);
    lCellFragment := FragmentFromSimple(lCellSimple);
    Assert.AreEqual('Scrolled cell', ProviderStringProperty(lCellFragment, UIA_NamePropertyId));
    Assert.AreEqual(UIA_DataItemControlTypeId, ProviderIntProperty(lCellFragment, UIA_ControlTypePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.RetainedStringGridCellIsUnavailableAfterShapeRefresh;
var
  lChildAccess: IAccessibilityProviderChildAccess;
  lChildCount: Integer;
  lCellSimple: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lValue: OleVariant;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 2, lCellSimple));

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

procedure TStringGridAccessibilityTests.RetainedGridCanBeQueriedAfterDetachingAndReparenting(aUseTms: Boolean);
var
  lCell: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lRegistry: IAccessibilityAdapterRegistry;
  lRoot: IAccessibilityProviderNode;
begin
  CreateGridFixture(lForm, lGrid, aUseTms);
  try
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
    if aUseTms then
    begin
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    lGridFragment := FirstChildFragment(lRoot.FragmentProvider);
    Assert.IsNotNull(lGridFragment);
    Assert.AreEqual(S_OK, lGridFragment.Navigate(NavigateDirection_FirstChild, lCell));
    Assert.IsNotNull(lCell);

    lGrid.Parent := nil;
    Assert.IsFalse(lGrid.HandleAllocated);
    Assert.AreEqual(S_OK, lGridFragment.Navigate(NavigateDirection_FirstChild, lCell));
    Assert.IsNull(lCell);
    Assert.IsFalse(lGrid.HandleAllocated);

    lGrid.Parent := lForm;
    lGrid.HandleNeeded;
    Assert.AreEqual(S_OK, lGridFragment.Navigate(NavigateDirection_FirstChild, lCell));
    Assert.IsNotNull(lCell);
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.FormHitTestSkipsGridWithoutWindow(aUseTms, aDetach: Boolean);
var
  lButton: TButton;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridPoint: TPoint;
  lHit: IRawElementProviderFragment;
  lName: string;
  lPoint: TPoint;
  lProbe: THitTestWalkProbe;
  lProbeNode: IAccessibilityProviderNode;
  lProvider: IAccessibilityProviderNode;
  lRegistry: IAccessibilityAdapterRegistry;
  lRoot: IRawElementProviderFragmentRoot;
  lWalksAfter, lWalksBefore: Integer;
begin
  CreateGridFixture(lForm, lGrid, aUseTms);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Top := lGrid.Top + lGrid.Height + ScaleValue(8);
    lEdit.Text := 'Covered edit';
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Caption := 'Sibling button';
    lButton.SetBounds(lEdit.Left, lEdit.Top, lEdit.Width, lEdit.Height);
    lButton.BringToFront;
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
    if aUseTms then
    begin
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    lProbeNode := AddHitTestWalkProbe(lProvider);
    lProbe := lProbeNode as THitTestWalkProbe;
    lRoot := FragmentRoot(lProvider);
    lPoint := ControlScreenCenter(lButton);
    lGridPoint := ControlScreenCenter(lGrid);
    lName := HitTestName(lRoot, lPoint, lProbe, lWalksBefore);
    Assert.AreEqual(lButton.Caption, lName);
    Assert.AreEqual(0, lWalksBefore);

    if aDetach then
    begin
      lGrid.Parent := nil;
    end else begin
      TWinControlAccess(lGrid).DestroyHandle;
      Assert.IsTrue(lGrid.Parent = lForm);
    end;
    Assert.IsFalse(lGrid.HandleAllocated);
    lName := HitTestName(lRoot, lPoint, lProbe, lWalksAfter);
    Assert.IsTrue((lName = lButton.Caption) and (lWalksAfter = lWalksBefore),
      Format('Overlap returned %s with %d provider walks, expected %s with %d walks.',
        [lName, lWalksAfter, lButton.Caption, lWalksBefore]));
    Assert.IsFalse(lGrid.HandleAllocated);

    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lGridPoint.X, lGridPoint.Y, lHit));
    if lHit <> nil then
    begin
      Assert.Fail('Unexpected hit: ' + ProviderStringProperty(lHit, UIA_NamePropertyId) + ' / ' +
        ProviderStringProperty(lHit, UIA_ClassNamePropertyId));
    end;
    Assert.IsFalse(lGrid.HandleAllocated);
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.DeclaredGridHeadersStayLazyUntilVclCreatesWindow(aUseTms: Boolean);
var
  lBounds: UiaRect;
  lForm: TForm;
  lFragment: IRawElementProviderFragment;
  lGrid: TStringGrid;
  lGridProvider: IRawElementProviderSimple;
  lHit: IRawElementProviderFragment;
  lLookup: IAccessibilityVclProviderLookup;
  lPoint: TPoint;
  lRegistry: IAccessibilityAdapterRegistry;
  lRoot: IRawElementProviderSimple;
  lRootFragment: IRawElementProviderFragmentRoot;
begin
  TAccessibilityManager.Uninstall;
  lForm := TForm.CreateNew(nil);
  try
    lForm.HandleNeeded;
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
    if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lGrid.Name := 'LazyHeaderGrid';
    lGrid.Parent := lForm;
    lGrid.Cells[1, 0] := 'Column heading';
    Assert.IsTrue(lGrid.Visible);
    Assert.IsFalse(lGrid.HandleAllocated, 'The fixture must start with a windowless grid.');
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], [0]);
    TAccessibilityManager.Install(lForm, lRegistry);
    Assert.IsFalse(lGrid.HandleAllocated, 'Installation must leave the grid windowless.');
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider));
    lFragment := FragmentFromSimple(lGridProvider);

    Assert.IsNull(ProviderPattern(lFragment, UIA_TablePatternId));
    Assert.AreEqual<HRESULT>(S_OK, lFragment.Get_BoundingRectangle(lBounds));
    Assert.AreEqual<Double>(0, lBounds.Width);
    Assert.AreEqual<Double>(0, lBounds.Height);
    Assert.IsTrue(Supports(lRoot, IRawElementProviderFragmentRoot, lRootFragment));
    lPoint := lForm.ClientToScreen(Point(lGrid.Left + 1, lGrid.Top + 1));
    Assert.AreEqual<HRESULT>(S_OK, lRootFragment.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsTrue(lHit <> lFragment, 'A windowless grid cannot be a point-lookup target.');
    Assert.IsFalse(lGrid.HandleAllocated, 'Provider queries must leave the grid windowless.');

    lGrid.HandleNeeded;
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider));
    Assert.IsNotNull(ProviderPattern(FragmentFromSimple(lGridProvider), UIA_TablePatternId));
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.DeclaredHeadersRequireAnExistingGridWindow(aUseTms, aDetach: Boolean);
var
  lArray: PSafeArray;
  lBounds: UiaRect;
  lCell: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridPattern: IGridProvider;
  lGridFragment: IRawElementProviderFragment;
  lHeaderFragment: IRawElementProviderFragment;
  lRegistry: IAccessibilityAdapterRegistry;
  lRoot: IAccessibilityProviderNode;
  lTable: ITableProvider;
  lTableItem: ITableItemProvider;

  procedure AssertEmptyHeaders(aStatus: HResult);
  var
    lUpperBound: LongInt;
  begin
    try
      Assert.IsFalse(lGrid.HandleAllocated, 'Reading headers must leave the grid windowless.');
      Assert.AreEqual<HRESULT>(S_OK, aStatus);
      Assert.IsTrue(lArray <> nil);
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetUBound(lArray, 1, lUpperBound));
      Assert.AreEqual(-1, lUpperBound, 'A grid without a window has no realized headers.');
    finally
      if lArray <> nil then
      begin
        SafeArrayDestroy(lArray);
      end;
    end;
  end;

begin
  CreateGridFixture(lForm, lGrid, aUseTms);
  try
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
    if aUseTms then
    begin
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end;
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], [0]);
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    lGridFragment := FirstChildFragment(lRoot.FragmentProvider);
    Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_TablePatternId), ITableProvider, lTable));
    Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_GridPatternId), IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(0, 1, lCell));
    lHeaderFragment := FragmentFromSimple(lCell);
    Assert.AreEqual(UIA_HeaderItemControlTypeId, ProviderIntProperty(lHeaderFragment, UIA_ControlTypePropertyId));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.IsTrue(Supports(ProviderPattern(FragmentFromSimple(lCell), UIA_TableItemPatternId),
      ITableItemProvider, lTableItem));

    if aDetach then
    begin
      lGrid.Parent := nil;
    end else begin
      TWinControlAccess(lGrid).DestroyHandle;
    end;
    Assert.IsFalse(lGrid.HandleAllocated);
    AssertEmptyHeaders(lTable.GetRowHeaders(lArray));
    AssertEmptyHeaders(lTable.GetColumnHeaders(lArray));
    AssertEmptyHeaders(lTableItem.GetRowHeaderItems(lArray));
    AssertEmptyHeaders(lTableItem.GetColumnHeaderItems(lArray));
    Assert.AreEqual<HRESULT>(S_OK, lHeaderFragment.Get_BoundingRectangle(lBounds));
    Assert.AreEqual<Double>(0, lBounds.Width);
    Assert.AreEqual<Double>(0, lBounds.Height);
    Assert.IsFalse(lGrid.HandleAllocated, 'A retained header must not recreate the grid window.');
    Assert.IsNull(ProviderPattern(lGridFragment, UIA_TablePatternId));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(0, 1, lCell));
    Assert.IsNull(lCell);
    Assert.IsNull(NavigateFragment(lGridFragment, NavigateDirection_FirstChild));
    Assert.IsFalse(lGrid.HandleAllocated);

    lGrid.Parent := lForm;
    lGrid.HandleNeeded;
    Assert.IsNotNull(ProviderPattern(lGridFragment, UIA_TablePatternId));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.RetainedRowNameReadRequiresAnExistingGridWindow(aDetach: Boolean);
var
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRow: IRawElementProviderFragment;
  lSimple: IRawElementProviderSimple;
  lStatus: HResult;
  lValue: OleVariant;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lGrid.Options := lGrid.Options + [goRowSelect];
    lForm.Show;
    lGrid.SetFocus;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.AreEqual<HRESULT>(S_OK, FragmentRoot(lProvider).GetFocus(lRow));
    Assert.IsNotNull(lRow);
    Assert.AreEqual(UIA_DataItemControlTypeId, ProviderIntProperty(lRow, UIA_ControlTypePropertyId));
    Assert.IsNotEmpty(ProviderStringProperty(lRow, UIA_NamePropertyId));
    lSimple := SimpleProvider(lRow);

    if aDetach then
    begin
      lGrid.Parent := nil;
    end else begin
      TWinControlAccess(lGrid).DestroyHandle;
    end;
    Assert.IsFalse(lGrid.HandleAllocated);
    lStatus := lSimple.GetPropertyValue(UIA_NamePropertyId, lValue);
    Assert.IsFalse(lGrid.HandleAllocated, 'Reading a retained row name must leave the grid windowless.');
    Assert.AreEqual<HRESULT>(S_OK, lStatus);
    Assert.AreEqual('', VarToStr(lValue));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.FormHitTestSkipsInactiveTabGrid(aUseTms, aRecreateForm: Boolean);
var
  lActiveTab, lGridTab: TTabSheet;
  lExpectedName: string;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lName: string;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lProbe: THitTestWalkProbe;
  lProbeNode: IAccessibilityProviderNode;
  lProvider: IAccessibilityProviderNode;
  lRegistry: IAccessibilityAdapterRegistry;
  lRoot: IRawElementProviderFragmentRoot;
  lWalks: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(460), ScaleValue(320));
    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.Align := alClient;
    lActiveTab := TTabSheet.Create(lForm);
    lActiveTab.Caption := 'Active tab';
    lActiveTab.PageControl := lPageControl;
    lGridTab := TTabSheet.Create(lForm);
    lGridTab.Caption := 'Grid tab';
    lGridTab.PageControl := lPageControl;
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lActiveTab;
    lLabel.Caption := 'Active tab label';
    lLabel.SetBounds(ScaleValue(20), ScaleValue(20), ScaleValue(100), ScaleValue(24));
    lPageControl.ActivePage := lActiveTab;
    if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lGrid.Parent := lGridTab;
    lGrid.SetBounds(ScaleValue(20), ScaleValue(20), ScaleValue(150), ScaleValue(80));
    lForm.Show;
    if aRecreateForm then
    begin
      lPageControl.ActivePage := lGridTab;
      Assert.IsTrue(lGrid.HandleAllocated);
    end;
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
    if aUseTms then
    begin
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    lProbeNode := AddHitTestWalkProbe(lProvider);
    lProbe := lProbeNode as THitTestWalkProbe;
    lRoot := FragmentRoot(lProvider);
    lExpectedName := lLabel.Caption;
    if aRecreateForm then
    begin
      // The provider was built on the grid tab, so the active label has no fragment yet.
      lPageControl.ActivePage := lActiveTab;
      TWinControlAccess(lForm).RecreateWnd;
      lExpectedName := lActiveTab.Caption;
    end else if aUseTms then
    begin
      // TMS can allocate its window during setup even when its tab has never shown.
      TWinControlAccess(lGrid).DestroyHandle;
    end;
    Assert.IsTrue(lGrid.Parent = lGridTab);
    Assert.IsFalse(lGrid.HandleAllocated, 'The inactive grid must start without a window.');
    lPoint := ControlScreenCenter(lLabel);
    lName := HitTestName(lRoot, lPoint, lProbe, lWalks);
    Assert.IsTrue((lName = lExpectedName) and (lWalks = 0),
      Format('Active tab label point returned %s with %d provider walks.', [lName, lWalks]));
    Assert.IsFalse(lGrid.HandleAllocated, 'Hit testing the active tab must leave the inactive grid windowless.');
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderFocusReturnsTheCurrentCell;
var
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);

    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    Assert.AreEqual('Running', ProviderStringProperty(lFocus, UIA_NamePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderFocusReturnsWholeRowForRowSelect;
var
  lExpectedName: string;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lExpectedName := 'ID: 101' + sLineBreak + sLineBreak + 'Name: Bob' + sLineBreak + sLineBreak +
      'Status: Paused';
    lGrid.Options := lGrid.Options + [goRowSelect];
    lGrid.Col := 1;
    lGrid.Row := 2;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);

    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    Assert.AreEqual(lExpectedName, ProviderStringProperty(lFocus, UIA_NamePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderRowSelectFocusAndSelectionProvidersStayInTree;
var
  lExpectedName: string;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lParent: IRawElementProviderFragment;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
  lSelected: IRawElementProviderFragment;
  lSelection: PSafeArray;
  lSelectionIndex: LongInt;
  lSelectionProvider: ISelectionProvider;
  lSelectedUnknown: IUnknown;
  lSelectedSimple: IRawElementProviderSimple;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lExpectedName := 'ID: 101' + sLineBreak + sLineBreak + 'Name: Bob' + sLineBreak + sLineBreak +
      'Status: Paused';
    lGrid.Options := lGrid.Options + [goRowSelect];
    lGrid.Col := 1;
    lGrid.Row := 2;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    lParent := NavigateFragment(lFocus, NavigateDirection_Parent);
    Assert.IsNotNull(lParent);
    Assert.AreEqual('OrdersGrid', ProviderStringProperty(lParent, UIA_NamePropertyId));

    lPattern := ProviderPattern(lGridFragment, UIA_SelectionPatternId);
    Assert.IsTrue(Supports(lPattern, ISelectionProvider, lSelectionProvider));
    lSelection := nil;
    Assert.AreEqual(S_OK, lSelectionProvider.GetSelection(lSelection));
    try
      Assert.IsNotNull(lSelection);
      lSelectionIndex := 0;
      lSelectedUnknown := nil;
      Assert.AreEqual(S_OK, SafeArrayGetElement(lSelection, lSelectionIndex, lSelectedUnknown));
      Assert.IsNotNull(lSelectedUnknown);
      Assert.IsTrue(Supports(lSelectedUnknown, IRawElementProviderSimple, lSelectedSimple));
      lSelected := FragmentFromSimple(lSelectedSimple);
      Assert.AreEqual(lExpectedName, ProviderStringProperty(lSelected, UIA_NamePropertyId));
      lParent := NavigateFragment(lSelected, NavigateDirection_Parent);
      Assert.IsNotNull(lParent);
      Assert.AreEqual('OrdersGrid', ProviderStringProperty(lParent, UIA_NamePropertyId));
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

procedure TStringGridAccessibilityTests.GridProviderDoesNotClaimFocusWhenAnotherControlIsActive;
var
  lEdit: TEdit;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.SetBounds(ScaleValue(280), ScaleValue(8), ScaleValue(100), ScaleValue(24));
    lForm.ActiveControl := lEdit;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);

    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNull(lFocus);
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.RetainedHostedGridLosesFocusWhenAnotherFormTakesFocus(aUseTms: Boolean);
var
  lCell: IRawElementProviderFragment;
  lEdit: TEdit;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lOtherForm: TForm;
  lProvider: IAccessibilityProviderNode;
  lRegistry: IAccessibilityAdapterRegistry;
  lRoot: IRawElementProviderFragmentRoot;
  lValue: OleVariant;
begin
  CreateGridFixture(lForm, lGrid, aUseTms);
  try
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
    if aUseTms then
    begin
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    Assert.IsTrue(Supports(FirstChildFragment(lProvider.FragmentProvider), IRawElementProviderFragmentRoot, lRoot));
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lCell));
    Assert.IsNotNull(lCell);

    lOtherForm := TForm.Create(nil);
    try
      lEdit := TEdit.Create(lOtherForm);
      lEdit.Parent := lOtherForm;
      lOtherForm.Show;
      lEdit.SetFocus;
      Assert.AreEqual<HWND>(lEdit.Handle, GetFocus);
      Assert.IsTrue(lForm.ActiveControl = lGrid, 'The outgoing form must still remember the grid.');

      Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lFocus));
      Assert.IsNull(lFocus, 'The retained grid must report no focused fragment.');
      Assert.AreEqual<HRESULT>(S_OK,
        (lCell as IRawElementProviderSimple).GetPropertyValue(UIA_HasKeyboardFocusPropertyId, lValue));
      Assert.IsFalse(Boolean(lValue), 'The retained cell must lose keyboard focus.');
    finally
      lOtherForm.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure ProcessGridScrollMessages;
var
  lDone: Boolean;
begin
  Application.ProcessMessages;
  lDone := True;
  if Assigned(Application.OnIdle) then
  begin
    Application.OnIdle(Application, lDone);
  end;
  Application.ProcessMessages;
end;

function GridFragmentHasFocus(const aFragment: IRawElementProviderFragment): Boolean;
var
  lResult: HRESULT;
  lValue: OleVariant;
begin
  lResult := SimpleProvider(aFragment).GetPropertyValue(UIA_HasKeyboardFocusPropertyId, lValue);
  if lResult = UIA_E_ELEMENTNOTAVAILABLE then
  begin
    Assert.IsTrue(VarIsEmpty(lValue));
    Exit(False);
  end;
  Assert.AreEqual<HRESULT>(S_OK, lResult);
  Result := Boolean(lValue);
end;

procedure AssertOnlyGridFragmentHasFocus(const aGrid, aItem: IRawElementProviderFragment);
var
  lChild: IRawElementProviderFragment;
  lFocusedCount: Integer;
begin
  Assert.AreEqual(aItem = nil, GridFragmentHasFocus(aGrid), 'Grid root keyboard focus.');
  lFocusedCount := 0;
  lChild := FirstChildFragment(aGrid);
  while lChild <> nil do
  begin
    if GridFragmentHasFocus(lChild) then
    begin
      Assert.IsTrue(lChild = aItem, 'Only the current grid item can have keyboard focus.');
      Inc(lFocusedCount);
    end;
    lChild := NavigateFragment(lChild, NavigateDirection_NextSibling);
  end;
  Assert.AreEqual<Integer>(Ord(aItem <> nil), lFocusedCount, 'Number of grid items reporting keyboard focus.');
end;

procedure TStringGridAccessibilityTests.HostedGridTransfersFocusToRootWhenCurrentRowScrollsOut(
  aRowSelect, aUseTms: Boolean);
var
  i: Integer;
  lApi: IAccessibilityUiaApi;
  lFocus: IRawElementProviderFragment;
  lFocusEvents: Integer;
  lForm: TForm;
  lFormProvider: IRawElementProviderSimple;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lNotifications: Integer;
  lRecorder: TGridScrollUiaRecorder;
  lRestored: IRawElementProviderFragment;
  lRetained: IRawElementProviderFragment;
  lRoot: IRawElementProviderFragmentRoot;
  lValue: OleVariant;
begin
  CreateScrollableGridFixture(lForm, lGrid, aUseTms);
  lRecorder := TGridScrollUiaRecorder.Create;
  lApi := lRecorder;
  try
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lGrid.Cells[1, 1] := 'Current row';
    lGrid.Col := 1;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    ProcessGridScrollMessages;
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lFormProvider));
    lGridFragment := FirstChildFragment(FragmentFromSimple(lFormProvider));
    Assert.IsTrue(Supports(lGridFragment, IRawElementProviderFragmentRoot, lRoot));
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lRetained));
    Assert.IsNotNull(lRetained);
    AssertOnlyGridFragmentHasFocus(lGridFragment, lRetained);
    lRecorder.fDisconnectTarget := SimpleProvider(lRetained);
    lFocusEvents := lRecorder.fFocusEvents;
    lNotifications := lRecorder.fNotifications;

    for i := 1 to 5 do
    begin
      lGrid.Perform(WM_VSCROLL, SB_LINEDOWN, 0);
      ProcessGridScrollMessages;
    end;
    Assert.AreEqual(1, lGrid.Row, 'Scrolling must preserve the current row.');
    Assert.IsFalse(CellIsVisible(lGrid, 1, 1), 'The current cell must be outside the viewport.');
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    Assert.IsFalse(GridFragmentHasFocus(lRetained), 'The scrolled-out item must give up focus.');
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNull(lFocus, 'The root must not recreate the scrolled-out item for focus.');

    AssertOnlyGridFragmentHasFocus(lGridFragment, nil);
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE,
      SimpleProvider(lRetained).GetPropertyValue(UIA_HasKeyboardFocusPropertyId, lValue));
    Assert.IsTrue(VarIsEmpty(lValue), 'The removed item must clear its property result.');
    Assert.AreEqual<Integer>(Ord(aRowSelect), lRecorder.fTargetDisconnects, 'UIA disconnect calls for the pruned item.');
    Assert.AreEqual(lFocusEvents, lRecorder.fFocusEvents, 'Scroll out must not publish focus.');
    Assert.AreEqual(lNotifications, lRecorder.fNotifications, 'Scroll out must not send a notification.');

    for i := 1 to 5 do
    begin
      lGrid.Perform(WM_VSCROLL, SB_LINEUP, 0);
      ProcessGridScrollMessages;
    end;
    Assert.AreEqual(1, lGrid.Row);
    Assert.IsTrue(CellIsVisible(lGrid, 1, 1));
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lRestored));
    Assert.IsNotNull(lRestored);
    Assert.IsFalse(lRestored = lRetained, 'The restored viewport must expose a fresh provider.');
    AssertOnlyGridFragmentHasFocus(lGridFragment, lRestored);
    Assert.AreEqual(lFocusEvents, lRecorder.fFocusEvents, 'Scroll in must not publish focus.');
    Assert.AreEqual(lNotifications, lRecorder.fNotifications, 'Scroll in must not send a notification.');

    lGrid.Perform(WM_KEYDOWN, VK_DOWN, 0);
    ProcessGridScrollMessages;
    Assert.AreEqual(2, lGrid.Row);
    Assert.AreEqual(lFocusEvents + 1, lRecorder.fFocusEvents, 'A real move must publish focus exactly once.');
    Assert.AreEqual(lNotifications, lRecorder.fNotifications, 'Hosted grid navigation must not send a notification.');
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    Assert.IsTrue(SimpleProvider(lFocus) = lRecorder.fFocusTarget, 'The event must identify the current item.');
    AssertOnlyGridFragmentHasFocus(lGridFragment, lFocus);
    Assert.IsFalse(GridFragmentHasFocus(lRestored), 'The previous item must give up focus after the move.');
  finally
    TAccessibilityManager.Uninstall;
    lRecorder.ReleaseRecordedProviders;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.HostedGridWheelPublishesFocusOnlyForRowMoves(
  aMode: Integer; aRowSelect, aRangeSelect: Boolean);
const
  cVclViewport = 1;
  cTmsDefault = 2;
  cTmsMoveSelection = 3;
  cTmsViewport = 4;
  cTmsDisabled = 5;
  cVclForwarded = 6;
  cVclRestore = 7;
  cVclMultiNotch = 8;
  cVclUnfocused = 9;
  cTmsUnfocused = 10;
  cVclMsaaOnly = 11;
  cVclDrawGrid = 12;
var
  lApi: IAccessibilityUiaApi;
  lDelta: Integer;
  lEdit: TEdit;
  lExpectRowMove: Boolean;
  lExpectViewportMove: Boolean;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lFormProvider: IRawElementProviderSimple;
  lGrid: TDrawGrid;
  lStringGrid: TStringGrid;
  lDescriptionProbe: TGridCellDescriptionProbe;
  lInitialFocusEvents: Integer;
  lInitialNotifications: Integer;
  lInitialSelectionEvents: Integer;
  lInitialWinFocusEvents: Integer;
  lExpectedFocusWindow: HWND;
  lUnfocused: Boolean;
  lMessage: UINT;
  lPoint: TPoint;
  lRecorder: TGridScrollUiaRecorder;
  lRoot: IRawElementProviderFragmentRoot;
  lTmsGrid: TAdvStringGrid;
  lUseTms: Boolean;

  procedure CheckWheel(aDelta, aDirection, aExpectedFocusEvents: Integer);
  var
    lPreviousRow: Integer;
    lPreviousTop: Integer;
  begin
    lPreviousRow := lGrid.Row;
    lPreviousTop := lGrid.TopRow;
    SendMessage(lGrid.Handle, lMessage, MakeWParam(0, aDelta and $FFFF), MakeLParam(lPoint.X, lPoint.Y));
    ProcessGridScrollMessages;
    Assert.AreEqual<HWND>(lExpectedFocusWindow, GetFocus);
    if lExpectRowMove then
    begin
      Assert.IsTrue((lGrid.Row - lPreviousRow) * aDirection > 0, 'The native wheel must move the current row.');
    end else begin
      Assert.AreEqual(lPreviousRow, lGrid.Row, 'The wheel must preserve the current row.');
    end;
    if aMode = cVclMultiNotch then
    begin
      Assert.AreEqual(lPreviousRow + 3 * aDirection, lGrid.Row, 'The message must move three rows.');
    end;
    Assert.AreEqual(lInitialWinFocusEvents + aExpectedFocusEvents * Ord(not lUseTms), lRecorder.fWinFocusEvents,
      'Wheel and key navigation use the same MSAA focus event route.');
    if aMode = cVclMsaaOnly then
    begin
      Assert.AreEqual(lInitialFocusEvents, lRecorder.fFocusEvents);
      Assert.AreEqual(lInitialSelectionEvents, lRecorder.fSelectionEvents);
      Exit;
    end;
    Assert.AreEqual(lInitialSelectionEvents + aExpectedFocusEvents, lRecorder.fSelectionEvents,
      'Publish one UIA selection event for a focused wheel row change.');
    if lExpectViewportMove then
    begin
      Assert.IsTrue((lGrid.TopRow - lPreviousTop) * aDirection > 0, 'The wheel must move the viewport.');
      Assert.AreEqual(aDirection < 0, CellIsVisible(lGrid, lGrid.Col, lGrid.Row),
        'The current item must scroll out and back in.');
    end;
    Assert.AreEqual(lInitialFocusEvents + aExpectedFocusEvents, lRecorder.fFocusEvents,
      'Publish exactly one focus event for a wheel-driven row change.');
    Assert.AreEqual(lInitialNotifications, lRecorder.fNotifications, 'Hosted grids do not send a text notification.');
    if aExpectedFocusEvents <> 0 then
    begin
      Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lFocus));
      Assert.IsNotNull(lFocus);
      Assert.IsTrue(SimpleProvider(lFocus) = lRecorder.fFocusTarget, 'The event must identify the new current item.');
    end;
  end;

begin
  lUnfocused := aMode in [cVclUnfocused, cTmsUnfocused];
  lExpectRowMove := lUnfocused or (aMode in [0, cTmsDefault, cTmsMoveSelection, cVclForwarded,
    cVclMultiNotch, cVclMsaaOnly, cVclDrawGrid]);
  lExpectViewportMove := aMode in [cVclViewport, cTmsViewport];
  lUseTms := aMode in [cTmsDefault, cTmsMoveSelection, cTmsViewport, cTmsDisabled, cTmsUnfocused];
  lDelta := WHEEL_DELTA;
  if aMode = cVclMultiNotch then
  begin
    lDelta := 3 * WHEEL_DELTA;
  end;
  lMessage := WM_MOUSEWHEEL;
  if aMode = cVclForwarded then
  begin
    lMessage := CM_MOUSEWHEEL;
  end;
  lDescriptionProbe := nil;
  if aMode = cVclDrawGrid then
  begin
    lForm := TForm.CreateNew(nil);
    lGrid := TDrawGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Align := alClient;
  end else if aMode in [cVclViewport, cVclRestore] then
  begin
    CreateScrollableGridFixture(lForm, lStringGrid, False, TGridViewportWheel);
    TGridViewportWheel(lStringGrid).ScrollOnly := aMode = cVclViewport;
    TGridViewportWheel(lStringGrid).RestoreRow := aMode = cVclRestore;
    lGrid := lStringGrid;
  end else begin
    CreateScrollableGridFixture(lForm, lStringGrid, lUseTms);
    lGrid := lStringGrid;
  end;
  lRecorder := TGridScrollUiaRecorder.Create;
  lApi := lRecorder;
  try
    if aMode = cVclDrawGrid then
    begin
      lDescriptionProbe := TGridCellDescriptionProbe.Create;
      TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lDescriptionProbe.Describe);
    end;
    lGrid.RowCount := 32;
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    if aRangeSelect then
    begin
      lGrid.Options := lGrid.Options + [goRangeSelect];
    end else begin
      lGrid.Options := lGrid.Options - [goRangeSelect];
    end;
    if lGrid is TAdvStringGrid then
    begin
      lTmsGrid := TAdvStringGrid(lGrid);
      case aMode of
        cTmsMoveSelection:
          begin
            lTmsGrid.MouseActions.WheelAction := waMoveSelection;
            lTmsGrid.MouseActions.WheelIncrement := 3;
          end;
        cTmsViewport:
          begin
            lTmsGrid.MouseActions.WheelAction := waScroll;
            lTmsGrid.MouseActions.WheelIncrement := 3;
          end;
        cTmsDisabled:
          lTmsGrid.EnableWheel := False;
      end;
    end;
    lGrid.Col := 1;
    lGrid.Row := 1;
    lForm.Show;
    lExpectedFocusWindow := lGrid.Handle;
    if lUnfocused then
    begin
      lEdit := TEdit.Create(lForm);
      lEdit.Parent := lForm;
      lEdit.SetBounds(lGrid.Left, lGrid.Top + lGrid.Height + 8, lGrid.Width, 24);
      lEdit.SetFocus;
      lExpectedFocusWindow := lEdit.Handle;
    end else begin
      lGrid.SetFocus;
    end;
    Assert.AreEqual<HWND>(lExpectedFocusWindow, GetFocus);
    lRecorder.fWatchHwnd := lGrid.Handle;
    lRecorder.fListensOnlyForMsaa := aMode = cVclMsaaOnly;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManagerInternals.SetWinEventSink(lRecorder);
    if lUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    ProcessGridScrollMessages;
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lFormProvider));
    Assert.IsTrue(Supports(FirstChildFragment(FragmentFromSimple(lFormProvider)),
      IRawElementProviderFragmentRoot, lRoot));
    lPoint := lGrid.ClientToScreen(Point(8, 8));
    lInitialFocusEvents := lRecorder.fFocusEvents;
    lInitialNotifications := lRecorder.fNotifications;

    lInitialSelectionEvents := lRecorder.fSelectionEvents;
    lInitialWinFocusEvents := lRecorder.fWinFocusEvents;
    CheckWheel(-lDelta, 1, Ord(lExpectRowMove and not lUnfocused));
    CheckWheel(lDelta, -1, 2 * Ord(lExpectRowMove and not lUnfocused));
    Assert.AreEqual(1, lGrid.Row);
    if aMode = cVclRestore then
    begin
      Assert.IsTrue(TGridViewportWheel(lGrid).SawIntermediateRowChange);
    end;
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetWinEventSink(nil);
    lRecorder.ReleaseRecordedProviders;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
    lDescriptionProbe.Free;
  end;
end;

procedure TStringGridAccessibilityTests.DeclaredGridHeadersPreserveDataAndClearLive(aUseTms, aUseNative: Boolean);
var
  lArray: PSafeArray;
  lColumnHeader: IRawElementProviderSimple;
  lData: IRawElementProviderSimple;
  lFixedData: IRawElementProviderSimple;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridNode: IAccessibilityProviderNode;
  lGridPattern: IGridProvider;
  lGridRoot: IRawElementProviderFragment;
  lItemPattern: IGridItemProvider;
  lMajor: RowOrColumnMajor;
  lRegistry: IAccessibilityAdapterRegistry;
  lRowHeader: IRawElementProviderSimple;
  lShape: Integer;
  lTable: ITableProvider;
  lTableItem: ITableItemProvider;
  lUndeclared: string;

  function PropertySnapshot(const aProvider: IRawElementProviderSimple): string;
  var
    lId: Integer;
    lPattern: IUnknown;
    lValue: OleVariant;
  begin
    Result := '';
    for lId := 10000 to 10045 do
    begin
      Assert.AreEqual<HRESULT>(S_OK, aProvider.GetPatternProvider(lId, lPattern), IntToStr(lId));
      if lPattern <> nil then
      begin
        Result := Result + IntToStr(lId) + sLineBreak;
      end;
    end;
    for lId := 30000 to 30200 do
    begin
      Assert.AreEqual<HRESULT>(S_OK, aProvider.GetPropertyValue(lId, lValue), IntToStr(lId));
      if (lId = UIA_NativeWindowHandlePropertyId) and not VarIsEmpty(lValue) then
      begin
        Assert.AreEqual(LongInt(lGrid.Handle), Integer(lValue));
        lValue := 0;
      end;
      Result := Result + IntToStr(VarType(lValue)) + '=' + VarToStr(lValue) + sLineBreak;
    end;
  end;

  function Snapshot: string;
  begin
    Result := THashSHA2.GetHashString(PropertySnapshot(SimpleProvider(lGridRoot)) + PropertySnapshot(lData) +
      PropertySnapshot(lFixedData) + PropertySnapshot(lColumnHeader) + PropertySnapshot(lRowHeader));
  end;

  procedure AssertHeaderArray(aArray: PSafeArray; const aExpected: IRawElementProviderSimple; aCount, aIndex: Integer);
  var
    lActual: IUnknown;
    lHeader: IRawElementProviderSimple;
    lBound: LongInt;
    lIndex: LongInt;
  begin
    Assert.IsTrue(aArray <> nil);
    try
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetUBound(aArray, 1, lBound));
      Assert.AreEqual(aCount - 1, lBound);
      lIndex := aIndex;
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetElement(aArray, lIndex, lActual));
      Assert.IsTrue(Supports(lActual, IRawElementProviderSimple, lHeader));
      Assert.IsTrue(lHeader = aExpected, 'The table must reuse the grid header cell identity.');
    finally
      SafeArrayDestroy(aArray);
    end;
  end;

begin
  CreateScrollableGridFixture(lForm, lGrid, aUseTms);
  try
    lGrid.ColCount := 5;
    lGrid.RowCount := 5;
    lGrid.FixedRows := 2;
    lGrid.FixedCols := 2;
    lGrid.SetBounds(lGrid.Left, lGrid.Top, ScaleValue(325), ScaleValue(175));
    if aUseTms then
    begin
      TAdvStringGrid(lGrid).ColumnHeaders.Add('Native corner');
      TAdvStringGrid(lGrid).RowHeaders.Add('Native corner');
      lRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
        TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end;
    lGrid.Cells[2, 0] := 'Column Two';
    lGrid.Cells[0, 2] := 'Row Two';
    lGrid.Cells[1, 1] := 'Fixed data';
    lGrid.Cells[2, 2] := 'Cell data';
    lGridNode := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    lGridRoot := FirstChildFragment(lGridNode.FragmentProvider);
    Assert.IsTrue(Supports(ProviderPattern(lGridRoot, UIA_GridPatternId), IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(0, 2, lColumnHeader));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 0, lRowHeader));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(1, 1, lFixedData));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(2, 2, lData));
    lUndeclared := Snapshot;
    if GetEnvironmentVariable('A11Y202_RECORD_UNDECLARED') = '1' then
    begin
      System.Writeln('A11Y202_UNDECLARED ' + IntToStr(Ord(aUseTms)) + ' ' + lUndeclared);
    end;
    Assert.IsNull(ProviderPattern(lGridRoot, UIA_TablePatternId));
    Assert.IsNull(ProviderPattern(FragmentFromSimple(lData), UIA_TableItemPatternId));
    Assert.AreEqual(UIA_DataItemControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lColumnHeader), UIA_ControlTypePropertyId));

    if aUseNative then
    begin
      TAccessibilityTmsAdvStringGridAdapters.SetGridHeadersFromNative(lGrid as TAdvStringGrid);
    end else begin
      TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], [0]);
    end;
    Assert.IsTrue(Supports(ProviderPattern(lGridRoot, UIA_TablePatternId), ITableProvider, lTable));
    Assert.IsTrue(Supports(ProviderPattern(FragmentFromSimple(lData), UIA_TableItemPatternId),
      ITableItemProvider, lTableItem));
    Assert.AreEqual<HRESULT>(S_OK, lTable.Get_RowOrColumnMajor(lMajor));
    Assert.AreEqual<Integer>(RowOrColumnMajor_RowMajor, lMajor);
    Assert.AreEqual<HRESULT>(S_OK, lTable.GetColumnHeaders(lArray));
    AssertHeaderArray(lArray, lColumnHeader, 4, 1);
    Assert.AreEqual<HRESULT>(S_OK, lTable.GetRowHeaders(lArray));
    AssertHeaderArray(lArray, lRowHeader, 4, 1);
    Assert.AreEqual<HRESULT>(S_OK, lTableItem.GetColumnHeaderItems(lArray));
    AssertHeaderArray(lArray, lColumnHeader, 1, 0);
    Assert.AreEqual<HRESULT>(S_OK, lTableItem.GetRowHeaderItems(lArray));
    AssertHeaderArray(lArray, lRowHeader, 1, 0);
    Assert.AreEqual(UIA_HeaderItemControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lColumnHeader), UIA_ControlTypePropertyId));
    Assert.AreEqual(UIA_HeaderItemControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lRowHeader), UIA_ControlTypePropertyId));
    Assert.AreEqual(UIA_DataItemControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lFixedData), UIA_ControlTypePropertyId));
    Assert.IsNull(ProviderPattern(FragmentFromSimple(lColumnHeader), UIA_TableItemPatternId));
    Assert.AreEqual('Column Two', ProviderStringProperty(FragmentFromSimple(lColumnHeader), UIA_NamePropertyId));
    Assert.AreEqual('Row Two', ProviderStringProperty(FragmentFromSimple(lRowHeader), UIA_NamePropertyId));
    Assert.AreEqual('Fixed data', ProviderStringProperty(FragmentFromSimple(lFixedData), UIA_NamePropertyId));
    Assert.AreEqual('Cell data', ProviderStringProperty(FragmentFromSimple(lData), UIA_NamePropertyId));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.Get_ColumnCount(lShape));
    Assert.AreEqual(5, lShape);
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.Get_RowCount(lShape));
    Assert.AreEqual(5, lShape);
    Assert.IsTrue(Supports(ProviderPattern(FragmentFromSimple(lData), UIA_GridItemPatternId),
      IGridItemProvider, lItemPattern));
    Assert.AreEqual<HRESULT>(S_OK, lItemPattern.Get_Row(lShape));
    Assert.AreEqual(2, lShape);
    Assert.AreEqual<HRESULT>(S_OK, lItemPattern.Get_Column(lShape));
    Assert.AreEqual(2, lShape);

    TAccessibilityVclAdapters.ClearGridHeaders(lGrid);
    Assert.IsNull(ProviderPattern(lGridRoot, UIA_TablePatternId));
    Assert.IsNull(ProviderPattern(FragmentFromSimple(lData), UIA_TableItemPatternId));
    Assert.AreEqual<HRESULT>(UIA_E_NOTSUPPORTED, lTableItem.GetColumnHeaderItems(lArray));
    Assert.IsTrue(lArray = nil);
    Assert.AreEqual(lUndeclared, Snapshot, 'Clearing declarations restores the raw UIA properties and pattern set.');
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [1, 1], []);
    Assert.AreEqual(UIA_HeaderItemControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lFixedData), UIA_ControlTypePropertyId));
    Assert.AreEqual(UIA_DataItemControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lColumnHeader), UIA_ControlTypePropertyId));
    Assert.WillRaise(
      procedure
      begin
        TAccessibilityVclAdapters.SetGridHeaders(lGrid, [2], []);
      end, System.SysUtils.EArgumentOutOfRangeException);
    Assert.IsTrue(Supports(ProviderPattern(lGridRoot, UIA_TablePatternId), ITableProvider, lTable));
    Assert.AreEqual<HRESULT>(S_OK, lTable.GetColumnHeaders(lArray));
    AssertHeaderArray(lArray, lFixedData, 5, 1);
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.DeclaredHeadersFollowTheViewport(aUseTms: Boolean);
var
  lArray: PSafeArray;
  lBeforeCount: Integer;
  lBound: LongInt;
  lChildCount: Integer;
  lChildren: IAccessibilityProviderChildAccess;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridNode: IAccessibilityProviderNode;
  lGridPattern: IGridProvider;
  lGridRoot: IRawElementProviderFragment;
  lHeader: IRawElementProviderSimple;
  lIndex: LongInt;
  lRegistry: IAccessibilityAdapterRegistry;
  lTable: ITableProvider;
  lUnknown: IUnknown;
  lValue: OleVariant;
begin
  CreateScrollableGridFixture(lForm, lGrid, aUseTms);
  try
    lGrid.RowCount := 5000;
    lGrid.ColCount := 8;
    lForm.Show;
    lGrid.Cells[0, 1] := 'First row heading';
    lGrid.Cells[1, 0] := 'First column heading';
    if aUseTms then
    begin
      lRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
        TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end;
    lGridNode := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    lGridRoot := FirstChildFragment(lGridNode.FragmentProvider);
    Assert.IsTrue(Supports(lGridRoot, IAccessibilityProviderChildAccess, lChildren));
    Assert.AreEqual<HRESULT>(S_OK, lChildren.DirectChildCount(lBeforeCount));
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], [0]);
    Assert.IsTrue(Supports(ProviderPattern(lGridRoot, UIA_TablePatternId), ITableProvider, lTable));
    Assert.IsTrue(Supports(ProviderPattern(lGridRoot, UIA_GridPatternId), IGridProvider, lGridPattern));

    Assert.AreEqual<HRESULT>(S_OK, lTable.GetRowHeaders(lArray));
    try
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetUBound(lArray, 1, lBound));
      Assert.IsTrue((lBound >= 0) and (lBound < lGrid.VisibleRowCount + 2),
        'The grid exposes only visible row headings.');
      lIndex := 0;
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetElement(lArray, lIndex, lUnknown));
      Assert.IsTrue(Supports(lUnknown, IRawElementProviderSimple, lHeader));
      Assert.AreEqual('First row heading', ProviderStringProperty(FragmentFromSimple(lHeader), UIA_NamePropertyId));
    finally
      SafeArrayDestroy(lArray);
    end;

    Assert.AreEqual<HRESULT>(S_OK, lTable.GetColumnHeaders(lArray));
    try
      Assert.AreEqual<HRESULT>(S_OK, SafeArrayGetUBound(lArray, 1, lBound));
      Assert.IsTrue((lBound >= 0) and (lBound < lGrid.VisibleColCount + 2) and (lBound < 6),
        'The grid exposes only visible column headings.');
    finally
      SafeArrayDestroy(lArray);
    end;

    Assert.AreEqual<HRESULT>(S_OK, lChildren.DirectChildCount(lChildCount));
    Assert.AreEqual(lBeforeCount, lChildCount, 'Header arrays reuse the realized grid cells.');
    lGrid.TopRow := 1000;
    Assert.AreEqual<HRESULT>(S_OK, lTable.GetRowHeaders(lArray));
    SafeArrayDestroy(lArray);
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE, lHeader.GetPropertyValue(UIA_NamePropertyId, lValue),
      'A retained heading must disconnect on scroll with the declaration still active.');
    Assert.IsTrue(VarIsEmpty(lValue));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(lGrid.TopRow, 0, lHeader));
    Assert.AreEqual(UIA_HeaderItemControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lHeader), UIA_ControlTypePropertyId));
    TAccessibilityVclAdapters.ClearGridHeaders(lGrid);
    Assert.AreEqual(UIA_DataItemControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lHeader), UIA_ControlTypePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.HeaderDeclarationsInvalidateTheGridOnce(aUseTms: Boolean);
var
  lApi: IAccessibilityUiaApi;
  lInitialEvents: Integer;
  lForm: TForm;
  lFormProvider: IRawElementProviderSimple;
  lGrid: TStringGrid;
  lGridRoot: IRawElementProviderFragment;
  lRecorder: TGridScrollUiaRecorder;
begin
  CreateScrollableGridFixture(lForm, lGrid, aUseTms);
  lRecorder := TGridScrollUiaRecorder.Create;
  lApi := lRecorder;
  try
    lForm.Show;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    ProcessGridScrollMessages;
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lFormProvider));
    lGridRoot := FirstChildFragment(FragmentFromSimple(lFormProvider));
    lInitialEvents := lRecorder.fStructureEvents;

    TAccessibilityVclAdapters.ClearGridHeaders(lGrid);
    Assert.AreEqual(lInitialEvents, lRecorder.fStructureEvents);
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], [0]);
    Assert.AreEqual(lInitialEvents + 1, lRecorder.fStructureEvents, 'Declaring headers invalidates the grid once.');
    Assert.IsTrue(SimpleProvider(lGridRoot) = lRecorder.fStructureTarget);
    Assert.AreEqual<Integer>(StructureChangeType_ChildrenInvalidated, lRecorder.fStructureType);
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0, 0], [0]);
    Assert.AreEqual(lInitialEvents + 1, lRecorder.fStructureEvents, 'Duplicate indices keep the same declaration.');
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [0], []);
    Assert.AreEqual(lInitialEvents + 2, lRecorder.fStructureEvents, 'Changing the declaration invalidates once.');
    TAccessibilityVclAdapters.ClearGridHeaders(lGrid);
    Assert.AreEqual(lInitialEvents + 3, lRecorder.fStructureEvents, 'Clearing headers invalidates the grid once.');
    Assert.IsTrue(SimpleProvider(lGridRoot) = lRecorder.fStructureTarget);
    TAccessibilityVclAdapters.SetGridHeaders(lGrid, [], []);
    Assert.AreEqual(lInitialEvents + 3, lRecorder.fStructureEvents);
  finally
    TAccessibilityManager.Uninstall;
    lRecorder.ReleaseRecordedProviders;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.RowSelectionModeChangeDisconnectsRemovedRows;
var
  lApi: IAccessibilityUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lRecorder: TGridScrollUiaRecorder;
  lRoot: IRawElementProviderFragmentRoot;
  lRow: IRawElementProviderFragment;
  lTree: IAccessibilityProviderNode;
begin
  CreateScrollableGridFixture(lForm, lGrid);
  lRecorder := TGridScrollUiaRecorder.Create;
  lApi := lRecorder;
  try
    lGrid.Options := lGrid.Options + [goRowSelect];
    lForm.Show;
    lGrid.SetFocus;
    lTree := TAccessibilityVclProviderBuilder.BuildForm(lForm, TAccessibilityVclAdapters.CreateDefaultRegistry, lApi);
    lGridFragment := FirstChildFragment(lTree.FragmentProvider);
    Assert.IsTrue(Supports(lGridFragment, IRawElementProviderFragmentRoot, lRoot));
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lRow));
    Assert.IsNotNull(lRow);
    Assert.AreEqual('TStringGridRow', ProviderStringProperty(lRow, UIA_ClassNamePropertyId));
    lRecorder.fDisconnectTarget := SimpleProvider(lRow);

    lGrid.Options := lGrid.Options - [goRowSelect];
    FirstChildFragment(lGridFragment);
    Assert.AreEqual(1, lRecorder.fTargetDisconnects, 'Clearing row providers must disconnect the removed row.');
  finally
    lRecorder.fDisconnectTarget := nil;
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.HostedGridKeepsCurrentItemWhenInplaceEditorHasFocus;
var
  lCell: IRawElementProviderFragment;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
  lValue: OleVariant;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lGrid.Options := lGrid.Options + [goEditing];
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(FirstChildFragment(lProvider.FragmentProvider), IRawElementProviderFragmentRoot, lRoot));
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lCell));
    Assert.IsNotNull(lCell);

    lGrid.EditorMode := True;
    Assert.IsTrue(IsChild(lGrid.Handle, GetFocus), 'The VCL in-place editor must own the focused HWND.');
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsTrue(lCell = lFocus, 'The hosted grid should still resolve its current item.');
    Assert.AreEqual<HRESULT>(S_OK,
      (lCell as IRawElementProviderSimple).GetPropertyValue(UIA_HasKeyboardFocusPropertyId, lValue));
    Assert.IsTrue(Boolean(lValue));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.MaskedInplaceEditorProtectsTheFocusedCell;
const
  cCellText = 'masked-vcl-grid-value';
var
  lCell: IRawElementProviderFragment;
  lEditor: HWND;
  lExpected: string;
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lGrid.Options := lGrid.Options + [goEditing];
    lGrid.Cells[lGrid.Col, lGrid.Row] := cCellText;
    lForm.Show;
    lGrid.SetFocus;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(FirstChildFragment(lProvider.FragmentProvider), IRawElementProviderFragmentRoot, lRoot));
    lGrid.EditorMode := True;
    lEditor := GetFocus;
    Assert.IsTrue(IsChild(lGrid.Handle, lEditor), 'The grid editor must own focus on the test thread.');
    SendMessage(lEditor, EM_SETPASSWORDCHAR, Ord('*'), 0);
    Assert.AreEqual<LRESULT>(Ord('*'), SendMessage(lEditor, EM_GETPASSWORDCHAR, 0, 0));
    Assert.AreEqual(S_OK, lRoot.GetFocus(lCell));
    Assert.IsNotNull(lCell);
    lExpected := '';
    if TAccessibilityEditProtection.ProcessAllowsReadback then
    begin
      lExpected := cCellText;
    end;
    Assert.AreEqual(lExpected, ProviderStringProperty(lCell, UIA_NamePropertyId));
    Assert.AreNotEqual(0, ProviderIntProperty(lCell, UIA_IsPasswordPropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderHitTestingFindsNewlyVisibleCellAfterScroll;
var
  lForm: TForm;
  lGrid: TStringGrid;
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateScrollableGridFixture(lForm, lGrid);
  try
    Assert.IsFalse(CellIsVisible(lGrid, 6, 6));

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);

    lGrid.LeftCol := 5;
    lGrid.TopRow := 5;
    Assert.IsTrue(CellIsVisible(lGrid, 6, 6));
    lPoint := ScreenCellCenter(lGrid, 6, 6);

    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Scrolled cell', ProviderStringProperty(lHit, UIA_NamePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderPrunesLazyCellsWhenTheyScrollOutOfView;
var
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateScrollableGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);

    lGrid.LeftCol := 5;
    lGrid.TopRow := 5;
    lPoint := ScreenCellCenter(lGrid, 6, 6);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Scrolled cell', ProviderStringProperty(lHit, UIA_NamePropertyId));

    lGrid.LeftCol := 1;
    lGrid.TopRow := 1;
    Assert.IsFalse(CellIsVisible(lGrid, 6, 6));

    Assert.AreEqual(VisibleCellCount(lGrid), ChildFragmentCount(lGridFragment));
    Assert.IsFalse(ChildNameExists(lGridFragment, 'Scrolled cell'));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridBatchPruningKeepsNavigationOrder(aUseTms: Boolean);
var
  i, x, y: Integer;
  lAccessible, lMsaaChild: IAccessible;
  lBefore, lFresh, lExpected: TList<string>;
  lChild, lGridFragment, lNext, lRelative: IRawElementProviderFragment;
  lChildAccess: IAccessibilityProviderChildAccess;
  lDirect: IRawElementProviderSimple;
  lDispatch: IDispatch;
  lForm: TForm;
  lFreshProvider, lProvider: IAccessibilityProviderNode;
  lGrid: TStringGrid;
  lName: string;
  lRegistry: IAccessibilityAdapterRegistry;
  lTarget: OleVariant;
  lText: WideString;
  lCount, lPruned: Integer;
  lStale: IRawElementProviderFragment;

  procedure ReadOrder(const aGrid: IRawElementProviderFragment; aNames: TList<string>);
  var
    lCurrent, lFollowing: IRawElementProviderFragment;
  begin
    Assert.AreEqual<HRESULT>(S_OK, aGrid.Navigate(NavigateDirection_FirstChild, lCurrent));
    while lCurrent <> nil do
    begin
      aNames.Add(ProviderStringProperty(lCurrent, UIA_NamePropertyId));
      Assert.IsTrue(aNames.Count <= lGrid.ColCount * lGrid.RowCount, 'Sibling walk must terminate.');
      Assert.AreEqual<HRESULT>(S_OK, lCurrent.Navigate(NavigateDirection_NextSibling, lFollowing));
      lCurrent := lFollowing;
    end;
  end;

begin
  CreateScrollableGridFixture(lForm, lGrid, aUseTms);
  lBefore := TList<string>.Create;
  lFresh := TList<string>.Create;
  lExpected := TList<string>.Create;
  try
    lGrid.RowCount := 30;
    for y := 0 to Pred(lGrid.RowCount) do
    begin
      for x := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[x, y] := Format('%d:%d', [x, y]);
      end;
    end;
    if aUseTms then
    begin
      lRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
        TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    lGridFragment := FirstChildFragment(lProvider.FragmentProvider);
    ReadOrder(lGridFragment, lBefore);
    lStale := FirstChildFragment(lGridFragment);
    while ProviderStringProperty(lStale, UIA_NamePropertyId) <> '0:1' do
    begin
      Assert.AreEqual<HRESULT>(S_OK, lStale.Navigate(NavigateDirection_NextSibling, lNext));
      Assert.IsNotNull(lNext);
      lStale := lNext;
    end;

    lGrid.TopRow := 12;
    lFreshProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    ReadOrder(FirstChildFragment(lFreshProvider.FragmentProvider), lFresh);
    lPruned := 0;
    for lName in lBefore do
    begin
      if lFresh.Contains(lName) then
      begin
        lExpected.Add(lName);
      end else begin
        Inc(lPruned);
      end;
    end;
    Assert.IsTrue(lPruned > 1, 'The page change must prune several cells.');
    Assert.IsTrue(lExpected.Count > 1, 'Fixed cells must survive in their original order.');
    for lName in lFresh do
    begin
      if not lBefore.Contains(lName) then
      begin
        lExpected.Add(lName);
      end;
    end;

    Assert.IsTrue(Supports(lGridFragment, IAccessibilityProviderChildAccess, lChildAccess));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lGridFragment as IRawElementProviderSimple);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChildCount(lCount));
    Assert.AreEqual<NativeInt>(lExpected.Count, lCount);
    Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildCount(lCount));
    Assert.AreEqual<NativeInt>(lExpected.Count, lCount);
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE, lStale.Navigate(NavigateDirection_Parent, lRelative));
    Assert.IsTrue(lRelative = nil);

    lChild := FirstChildFragment(lGridFragment);
    for i := 0 to Pred(lExpected.Count) do
    begin
      Assert.IsNotNull(lChild);
      Assert.AreEqual(lExpected[i], ProviderStringProperty(lChild, UIA_NamePropertyId));
      Assert.AreEqual<HRESULT>(S_OK, lChild.Navigate(NavigateDirection_Parent, lRelative));
      Assert.IsTrue(lRelative = lGridFragment);
      Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildAt(i, lDirect));
      Assert.IsTrue(FragmentFromSimple(lDirect) = lChild);
      Assert.AreEqual<HRESULT>(S_OK, lChild.Navigate(NavigateDirection_PreviousSibling, lRelative));
      if i = 0 then
      begin
        Assert.IsTrue(lRelative = nil);
        Assert.AreEqual<HRESULT>(S_OK, lAccessible.accNavigate(NAVDIR_FIRSTCHILD, CHILDID_SELF, lTarget));
      end else begin
        Assert.AreEqual(lExpected[Pred(i)], ProviderStringProperty(lRelative, UIA_NamePropertyId));
        Assert.AreEqual<HRESULT>(S_OK, lAccessible.accNavigate(NAVDIR_NEXT, i, lTarget));
      end;
      lDispatch := lTarget;
      lMsaaChild := lDispatch as IAccessible;
      Assert.AreEqual<HRESULT>(S_OK, lMsaaChild.Get_accName(CHILDID_SELF, lText));
      Assert.AreEqual(lExpected[i], string(lText));
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChild(Succ(i), lDispatch));
      lMsaaChild := lDispatch as IAccessible;
      Assert.AreEqual<HRESULT>(S_OK, lMsaaChild.Get_accName(CHILDID_SELF, lText));
      Assert.AreEqual(lExpected[i], string(lText));
      Assert.AreEqual<HRESULT>(S_OK, lChild.Navigate(NavigateDirection_NextSibling, lNext));
      lChild := lNext;
    end;
    Assert.IsTrue(lChild = nil);
    Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.accNavigate(NAVDIR_NEXT, lCount, lTarget));
  finally
    lExpected.Free;
    lFresh.Free;
    lBefore.Free;
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderHitTestingReturnsTheCellUnderThePointer;
var
  lForm: TForm;
  lGrid: TStringGrid;
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);
    lPoint := ScreenCellCenter(lGrid, 1, 1);

    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Alice', ProviderStringProperty(lHit, UIA_NamePropertyId));
    Assert.IsFalse(Pos('row', LowerCase(ProviderStringProperty(lHit, UIA_NamePropertyId))) > 0);
    Assert.IsFalse(Pos('column', LowerCase(ProviderStringProperty(lHit, UIA_NamePropertyId))) > 0);
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderHitTestingIgnoresPointsOutsideTheGrid;
var
  lForm: TForm;
  lGrid: TStringGrid;
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);
    lPoint := lForm.ClientToScreen(Point(lGrid.Left + lGrid.Width + ScaleValue(20),
      lGrid.Top + lGrid.Height + ScaleValue(20)));

    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNull(lHit);
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.GridProviderHitTestingIgnoresGridOnInactiveTab;
var
  lActiveTab: TTabSheet;
  lForm: TForm;
  lGrid: TStringGrid;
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
    lGridTab.Caption := 'Hidden grid';
    lGridTab.PageControl := lPageControl;

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Visible active tab label';
    lLabel.Parent := lActiveTab;
    lLabel.SetBounds(ScaleValue(30), ScaleValue(34), ScaleValue(180), ScaleValue(24));

    lGrid := TStringGrid.Create(lForm);
    lGrid.Name := 'InactiveGrid';
    lGrid.Parent := lGridTab;
    lGrid.SetBounds(ScaleValue(20), ScaleValue(20), ScaleValue(260), ScaleValue(130));
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lGrid.Cells[1, 1] := 'Hidden inactive grid cell';

    lPageControl.ActivePage := lActiveTab;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);
    lPoint := ControlScreenCenter(lLabel);

    Assert.IsFalse(lGrid.Showing, 'Inactive tab grid must not be considered showing.');
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Visible active tab label', ProviderStringProperty(lHit, UIA_NamePropertyId));
  finally
    lForm.Free;
  end;
end;

procedure TStringGridAccessibilityTests.FormRootIgnoresDisconnectedGridHitTestRoots;
var
  lForm: TForm;
  lGrid: TStringGrid; //PALOFF WARN46 form-owned fixture setup is intentional
  lHit: IRawElementProviderFragment;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  CreateGridFixture(lForm, lGrid);
  try
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);
    lPoint := lForm.ClientToScreen(Point(ScaleValue(300), ScaleValue(200)));

    lGrid.Free;
    lGrid := nil;

    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNull(lHit);
  finally
    lForm.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TStringGridAccessibilityTests);

end.
