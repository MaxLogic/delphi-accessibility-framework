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
    [Test]
    [Category('StringGridAccessibility,WindowRoots')]
    procedure UiaClientFindsGridCellAfterInstallingOnFocusedForm;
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
    [TestCase('Detached VCL', 'False,True')]
    [TestCase('Detached TMS', 'True,True')]
    [TestCase('Handle-less VCL', 'False,False')]
    [TestCase('Handle-less TMS', 'True,False')]
    [Category('GridDetachReview')]
    procedure FormHitTestSkipsGridWithoutWindow(aUseTms, aDetach: Boolean);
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
  System.Classes, System.IOUtils, System.StrUtils, System.SysUtils, System.Types, System.Variants,
  Winapi.ActiveX, Winapi.Messages, Winapi.OleAcc, Winapi.Windows,
  Vcl.ComCtrls, Vcl.Controls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Grids, Vcl.StdCtrls,
  AdvGrid, DUnitX.Assert,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Manager, MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.TmsAdvStringGridAdapters,
  MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.UiaClientHarness, MaxLogic.Accessibility.VclAdapters;

type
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

  TGridScrollUiaRecorder = class(TInterfacedObject, IAccessibilityUiaApi)
  private
    fDisconnectTarget: IRawElementProviderSimple;
    fFocusEvents: Integer;
    fFocusTarget: IRawElementProviderSimple;
    fNotifications: Integer;
    fTargetDisconnects: Integer;
  public
    function ClientsAreListening: Boolean;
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

function TGridScrollUiaRecorder.ClientsAreListening: Boolean;
begin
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
  end;
  Result := S_OK;
end;

function TGridScrollUiaRecorder.RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID; const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
begin
  Result := S_OK;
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
  Result := S_OK;
end;

function TGridScrollUiaRecorder.ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple): LRESULT;
begin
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

  if aUseTms then
  begin
    aGrid := TAdvStringGrid.Create(aForm);
  end else begin
    if aGridClass = nil then
    begin
      aGridClass := TStringGrid;
    end;
    aGrid := aGridClass.Create(aForm);
  end;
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
  aUseTms: Boolean = False);
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(420), ScaleValue(260));

  if aUseTms then
  begin
    aGrid := TAdvStringGrid.Create(aForm);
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

function CellIsVisible(aGrid: TStringGrid; aCol: Integer; aRow: Integer): Boolean;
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

procedure RequireGridFocusFromProcess(aGrid: TStringGrid; const aBeforeStart: TProc; aOldWindow: HWND = 0);
var
  lCellClass: string;
  lCommandLine: string;
  lExitCode: DWORD;
  lExe: string;
  lGridWindow: HWND;
  lId: TGUID;
  lProcess: TProcessInformation;
  lReady: THandle;
  lSignal: string;
  lStart: THandle;
  lStartup: TStartupInfo;
begin
  lGridWindow := aGrid.Handle;
  lCellClass := 'TStringGridCell';
  if aGrid is TAdvStringGrid then
  begin
    lCellClass := 'TAdvStringGridCell';
  end;

  Assert.AreEqual<HRESULT>(S_OK, CreateGUID(lId));
  lSignal := 'Local\MaxLogic.Accessibility.GridFocus.' + GUIDToString(lId);
  lReady := CreateEvent(nil, True, False, PChar(lSignal + '-ready'));
  Assert.IsTrue(lReady <> 0, 'Could not create the client ready event.');
  try
    lStart := CreateEvent(nil, True, False, PChar(lSignal + '-start'));
    Assert.IsTrue(lStart <> 0, 'Could not create the client start event.');
    try
      // Same-process UIA can fail during provider takeover. Use a separate client as a screen reader does.
      lExe := ParamStr(0);
      lCommandLine := Format('"%s" %s %s %s %s %s',
        [lExe, cGridFocusClientSwitch, lSignal, UIntToStr(lGridWindow), UIntToStr(aOldWindow), lCellClass]);
      UniqueString(lCommandLine);
      lStartup := Default(TStartupInfo);
      lStartup.cb := SizeOf(lStartup);
      Assert.IsTrue(CreateProcess(PChar(lExe), PChar(lCommandLine), nil, nil, False, CREATE_NO_WINDOW,
        nil, nil, lStartup, lProcess), 'Could not start the separate UIA focus client.');
      CloseHandle(lProcess.hThread);
      try
        Assert.IsTrue(WaitForUiaSignal(lReady, 5000), 'The UIA focus client did not become ready.');
        if Assigned(aBeforeStart) then
        begin
          aBeforeStart;
        end;
        Assert.AreEqual<HWND>(lGridWindow, GetFocus, 'The grid HWND must retain keyboard focus.');
        Assert.IsTrue(SetEvent(lStart));
        Assert.IsTrue(WaitForUiaSignal(lProcess.hProcess, 15000), 'The separate UIA focus client timed out.');
        Assert.IsTrue(GetExitCodeProcess(lProcess.hProcess, lExitCode));
        Assert.AreEqual<DWORD>(0, lExitCode, Format('Separate UIA focus client exit code 0x%.8x.', [lExitCode]));
      finally
        try
          if WaitForSingleObject(lProcess.hProcess, 0) = WAIT_TIMEOUT then
          begin
            TerminateProcess(lProcess.hProcess, 1);
            Assert.IsTrue(WaitForUiaSignal(lProcess.hProcess, 5000),
              'The separate UIA focus client did not exit after termination.');
          end;
        finally
          CloseHandle(lProcess.hProcess);
        end;
      end;
    finally
      CloseHandle(lStart);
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

procedure TStringGridAccessibilityTests.UiaRawViewContainsTheGridWindowAndItsCells;
var
  lForm: TForm;
  lFormWindow: HWND;
  lGrid: TStringGrid;
  lGridWindow: HWND;
begin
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
  end;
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
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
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
  lEdit: TEdit;
  lEditWindow: HWND;
  lForm: TForm;
  lFormWindow: HWND;
  lGrid: TStringGrid;
  lLabel: TLabel;
begin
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

      Assert.IsTrue(TAccessibilityDiagnosticsInternals.FlushLog(5000), 'Diagnostics did not become idle.');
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
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lRecorder.fDisconnectTarget := nil;
    lRecorder.fFocusTarget := nil;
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
