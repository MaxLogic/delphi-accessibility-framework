unit MaxLogic.Accessibility.Diagnostics.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Diagnostics')]
  TAccessibilityDiagnosticsStartupTests = class
  public
    [Test]
    [Category('Diagnostics,DiagnosticsStartupChild')]
    procedure DisabledDiagnosticsDoesNotStartWriterThread;
  end;

  [TestFixture]
  [Category('Diagnostics')]
  TAccessibilityDiagnosticsTests = class
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ConcurrentLogAndDisableDrainsWithoutDeadlock;
    [Test]
    procedure HotPathCallsDoNotWaitForConcurrentDisable;
    [Test]
    procedure EnabledDiagnosticsAppendTimestampedLinesToConfiguredLog;
    [Test]
    procedure LogFileIsBoundedAndReportsDroppedRecords;
    [Test]
    [Category('A11y190BoundaryLogging')]
    procedure BoundaryDiagnosticLogsApplicationExceptionMessage;
    [TestCase('Last producer signals the idle event', 'False')]
    [TestCase('Non-signaled wait rechecks idle', 'True')]
    [Category('Diagnostics,DiagnosticsFlushWake')]
    procedure FlushObservesLastProducerExit(aNonSignaled: Boolean);
    [Test]
    procedure LogFileWritesRunOnBackgroundThread;
    [Test]
    procedure QueueOverflowDropsRecordsWithoutWaitingForWriter;
    [Test]
    procedure ReconfigureTruncatesLogAndAllowsSharedReader;
  end;

  [TestFixture]
  [Category('ListBoxPerformance')]
  TAccessibilityListBoxPerformanceTests = class
  private
    fCheckClickCount: Integer;
    fClickCount: Integer;
    procedure RecordCheckClick(aSender: TObject);
    procedure RecordClick(aSender: TObject);
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
    [TestCase('List box', 'False,0')]
    [TestCase('Check list box', 'True,0')]
    [TestCase('Linked list box label', 'False,1')]
    [TestCase('Adjacent list box label', 'False,2')]
    [TestCase('Linked check list box label', 'True,1')]
    [TestCase('Adjacent check list box label', 'True,2')]
    procedure ListBoxNativeHwndNavigationDoesNotUseFrameworkNotificationPath(aCheckListBox: Boolean;
      aLabelMode: Integer);
    [TestCase('Timer after one navigation', 'False')]
    [TestCase('Posted maintenance during continuous navigation', 'True')]
    procedure ListBoxSilentChangesReconcileAfterProtectedIdle(aContinuous: Boolean);
    [TestCase('Nested idle', 'False,False')]
    [TestCase('Nested timer', 'True,False')]
    [TestCase('Nested list navigation', 'False,True')]
    procedure ListBoxNestedLoopReconcilesWhileClickIsRunning(aDispatchTimer, aNavigateNestedList: Boolean);
    [TestCase('Early timer', 'False')]
    [TestCase('Early posted message', 'True')]
    procedure ListBoxEarlyReconciliationRearmsAfterProtectedIdle(aPosted: Boolean);
    [Test]
    procedure ListBoxChangesInForwardedIdleDoNotDeferMaintenance;
    [TestCase('Quiet burst', 'False')]
    [TestCase('Chained idle writes Hint', 'True')]
    [Category('A11Y217')]
    procedure ListBoxMaintenanceWalksAtTimerAndOrdinaryIdle(aChainedIdle: Boolean);
    [TestCase('VCL button handler', 'False')]
    [TestCase('Unhooked window after nested idle', 'True')]
    [Category('A11Y217')]
    procedure ListBoxMaintenancePublishesSilentWriteAfterNestedPump(aUnhooked: Boolean);
    [TestCase('PM_REMOVE', '1')]
    [TestCase('PM_REMOVE with PM_NOYIELD', '3')]
    [TestCase('PM_REMOVE with PM_QS_POSTMESSAGE', '9961473')]
    [Category('A11Y217')]
    procedure ListBoxMaintenanceObservesNonListQueueRemoval(aFlags: Integer);
    [TestCase('Change selection', 'False')]
    [TestCase('Append item', 'True')]
    [Category('A11Y217')]
    procedure ListBoxProgrammaticChangeArmsMaintenanceInProcessMessages(aAppend: Boolean);
    [Test]
    [Category('A11Y217')]
    procedure ListBoxUiaSelectionSkipsFollowingIdleWalk;
    [Test]
    [Category('A11Y217')]
    procedure ListBoxOrdinaryIdleDiscardsStaleNestedProtection;
    [TestCase('Free only', 'False')]
    [TestCase('Uninstall then free', 'True')]
    procedure ListBoxMaintenanceIsSafeAfterFormDestruction(aUninstallFirst: Boolean);
    [Test]
    procedure CheckListBoxRapidFocusMovementUsesNativeHwndSpeechPath;
    [Test]
    [Category('ListBoxPerformance,A11Y201')]
    procedure CheckListBoxFragmentsExposeLiveStateOutsideNativeNavigation;
    [Test]
    [Category('ListBoxPerformance,A11Y201')]
    procedure CheckListBoxSpacePublishesOnlyTheChangedFragmentState;
    [Category('ListBoxPerformance,A11Y201')]
    [TestCase('Single selection', 'False,False')]
    [TestCase('Multiple selection', 'True,False')]
    [TestCase('Extended selection', 'True,True')]
    procedure CheckListTogglePreservesSelection(aMultiSelect, aExtendedSelect: Boolean);
    [Test]
    [Category('ListBoxPerformance,A11Y201')]
    procedure CheckListItemEnabledAgreesWithToggle;
    [Category('ListBoxPerformance,A11Y201')]
    [TestCase('Delete the retained item', 'delete')]
    [TestCase('Insert an equal caption before the item', 'insert')]
    [TestCase('Move the item', 'move')]
    [TestCase('Clear and refill with equal captions', 'clear')]
    [TestCase('Sort the list', 'sort')]
    procedure CheckListOldToggleCannotAddressAnotherItem(const aMutation: string);
    [Test]
    procedure ListBoxPreparationScalesWithVisibleRows;
    [Test]
    procedure FixedHeightListBoxPreparationAvoidsItemRectProbes;
    [Test]
    procedure ListBoxPreparationInvalidatesWhenVisibleStateChanges;
    [Test]
    procedure ListBoxRepeatedNavigationDoesNotRequeryWindowItemHeight;
    [Test]
    procedure ListBoxNextSiblingNavigationValidatesWindowStateEveryCall;
    [Test]
    procedure ListBoxRepeatedNavigationPreparationIsIdempotent;
    [Test]
    procedure FixedHeightListBoxItemBoundsAvoidItemRectMessage;
    [Test]
    procedure ListBoxCachedFocusProviderAvoidsTextCleanup;
    [Test]
    procedure ListBoxPreparedItemNameUsesCachedText;
  end;

  [TestFixture]
  [Category('ProviderHotspotPerformance')]
  TAccessibilityProviderHotspotPerformanceTests = class
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
    [Test]
    [Category('ListBoxPerformance')]
    procedure ListBoxProviderHotspotMetricsCaptureGetSelection;
    [Test]
    [Category('ListBoxPerformance')]
    procedure MultiSelectListBoxGetSelectionScalesWithSelectedItems;
    [Test]
    [Category('Memo')]
    procedure MemoProviderHotspotMetricsCapturePreparation;
    [Test]
    [Category('Memo')]
    procedure MemoSiblingNavigationReusesPreparedVisibleLines;
    [Test]
    [Category('Memo')]
    procedure MemoPreparationDoesNotScaleWithTotalMemoText;
    [Test]
    [Category('Memo')]
    procedure MemoPreparationDoesNotProbePastKnownLineCount;
    [Test]
    [Category('Memo')]
    procedure MemoPreparationUsesSingleLineCountAndSkipsCaretLineQuery;
    [Test]
    procedure ProviderBoundaryMetricsCaptureCoreUiaCallbacks;
    [Test]
    procedure ProviderHotspotMetricsCaptureSpeechTiming;
    [Test]
    [Category('StringGrid')]
    procedure StringGridProviderHotspotMetricsCaptureRefresh;
    [Test]
    [Category('StringGrid')]
    procedure StringGridCellBoundsReadsCellRectOnce;
    [Test]
    [Category('StringGrid')]
    procedure StringGridSiblingNavigationReusesPreparedVisibleCells;
    [Test]
    [Category('StringGrid')]
    procedure StringGridFocusQueryUsesPreparedVisibleCells;
    [Test]
    [Category('StringGrid')]
    procedure StringGridRowSelectHotspotMetricsStayVisibleRangeBounded;
    [Test]
    [Category('StringGrid')]
    procedure StringGridRowBoundsUsesVisibleColumnsOnly;
    [Test]
    [Category('StringGrid')]
    procedure StringGridRowTextUsesVisibleColumnsOnly;
    [Test]
    [Category('TmsAdvStringGrid')]
    procedure TmsAdvStringGridProviderHotspotMetricsCaptureRefresh;
    [Test]
    [Category('TmsAdvStringGrid')]
    procedure TmsAdvStringGridDirectChildEnumerationRefreshesVisibleCellsOnce;
    [Test]
    [Category('TmsAdvStringGrid')]
    procedure TmsAdvStringGridFocusQueryUsesPreparedVisibleCells;
    [Test]
    [Category('TmsAdvStringGrid')]
    procedure TmsAdvStringGridSiblingNavigationReusesPreparedVisibleCells;
    [Test]
    [Category('A11Y197')]
    procedure DirectListChildReadFollowsScrollAfterPartialEnumeration;
    [Test]
    [Category('A11Y197')]
    [TestCase('VCL cells', 'False,False')]
    [TestCase('VCL rows', 'False,True')]
    [TestCase('TMS cells', 'True,False')]
    procedure StableGridQueriesReusePreparationAfterScroll(aUseTms, aRowSelect: Boolean);
    [Category('A11Y197')]
    [TestCase('VCL cells TopRow', '0,0')]
    [TestCase('VCL cells LeftCol', '0,1')]
    [TestCase('VCL cells ClientHeight', '0,2')]
    [TestCase('VCL cells ClientWidth', '0,3')]
    [TestCase('VCL cells RowCount', '0,4')]
    [TestCase('VCL cells ColCount', '0,5')]
    [TestCase('VCL cells FixedRows', '0,6')]
    [TestCase('VCL cells FixedCols', '0,7')]
    [TestCase('VCL cells Height unchanged visible count', '0,8')]
    [TestCase('VCL cells Column width', '0,9')]
    [TestCase('VCL cells Hidden extent row', '0,10')]
    [TestCase('VCL cells Hidden extent column', '0,11')]
    [TestCase('VCL cells Options', '0,12')]
    [TestCase('VCL cells GridLineWidth', '0,13')]
    [TestCase('VCL cells Header text', '0,14')]
    [TestCase('VCL cells Font', '0,15')]
    [TestCase('VCL cells PPI', '0,16')]
    [TestCase('VCL rows TopRow', '1,0')]
    [TestCase('VCL rows LeftCol', '1,1')]
    [TestCase('VCL rows ClientHeight', '1,2')]
    [TestCase('VCL rows ClientWidth', '1,3')]
    [TestCase('VCL rows RowCount', '1,4')]
    [TestCase('VCL rows ColCount', '1,5')]
    [TestCase('VCL rows FixedRows', '1,6')]
    [TestCase('VCL rows FixedCols', '1,7')]
    [TestCase('VCL rows Height unchanged visible count', '1,8')]
    [TestCase('VCL rows Column width', '1,9')]
    [TestCase('VCL rows Hidden extent row', '1,10')]
    [TestCase('VCL rows Hidden extent column', '1,11')]
    [TestCase('VCL rows Options', '1,12')]
    [TestCase('VCL rows GridLineWidth', '1,13')]
    [TestCase('VCL rows Header text', '1,14')]
    [TestCase('VCL rows Font', '1,15')]
    [TestCase('VCL rows PPI', '1,16')]
    [TestCase('TMS TopRow', '2,0')]
    [TestCase('TMS LeftCol', '2,1')]
    [TestCase('TMS ClientHeight', '2,2')]
    [TestCase('TMS ClientWidth', '2,3')]
    [TestCase('TMS RowCount', '2,4')]
    [TestCase('TMS ColCount', '2,5')]
    [TestCase('TMS FixedRows', '2,6')]
    [TestCase('TMS FixedCols', '2,7')]
    [TestCase('TMS Height unchanged visible count', '2,8')]
    [TestCase('TMS Column width', '2,9')]
    [TestCase('TMS Hidden extent row', '2,10')]
    [TestCase('TMS Hidden extent column', '2,11')]
    [TestCase('TMS Options', '2,12')]
    [TestCase('TMS GridLineWidth', '2,13')]
    [TestCase('TMS Header text', '2,14')]
    [TestCase('TMS Font', '2,15')]
    [TestCase('TMS PPI', '2,16')]
    [TestCase('TMS MergeCells', '2,17')]
    [TestCase('TMS HideRow', '2,18')]
    [TestCase('TMS HideColumn', '2,19')]
    [TestCase('TMS Group', '2,20')]
    [TestCase('TMS Filter', '2,21')]
    [TestCase('TMS Sort', '2,22')]
    [TestCase('TMS ShowRow then HideRow', '2,23')]
    [TestCase('TMS SplitCell', '2,24')]
    procedure GridDirectChildrenMatchFreshProviderAfterMutation(aMode, aMutation: Integer);
    [Category('A11Y197,GridFreshnessAge')]
    [TestCase('Known row extent', '0')]
    [TestCase('TMS search footer', '1')]
    [TestCase('New row in a long hidden run', '2')]
    procedure GridPreparationDetectsSilentChanges(aMode: Integer);
    [Category('A11Y197,GridFreshnessTiming')]
    [TestCase('VCL cells', '0')]
    [TestCase('VCL rows', '1')]
    [TestCase('TMS cells', '2')]
    procedure GridDirectChildValidationStaysIndependentOfTotalRows(aMode: Integer);
  end;

implementation

uses
  System.Classes, System.Diagnostics, System.Generics.Collections, System.IOUtils, System.JSON, System.SyncObjs,
  System.SysUtils, System.Variants,
  Winapi.ActiveX, Winapi.Messages, Winapi.OleAcc, Winapi.Windows,
  Vcl.CheckLst, Vcl.Controls, Vcl.ExtCtrls, Vcl.Forms,
  Vcl.Grids,
  Vcl.StdCtrls, AdvGrid,
  MaxLogic.Accessibility.Diagnostics,
  MaxLogic.Accessibility.Manager, MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.Scanner,
  MaxLogic.Accessibility.TestProcessState, MaxLogic.Accessibility.TmsAdvStringGridAdapters,
  MaxLogic.Accessibility.UIAutomationCore, MaxLogic.Accessibility.UiaClientHarness, MaxLogic.Accessibility.VclAdapters;

type
  TChecklistTestAccess = class(TCheckListBox);

  IListBoxPerformanceTestUiaApi = interface(IAccessibilityUiaApi)
    ['{BA3E7D6F-95C8-4C63-B132-46A234EAD7B3}']
    function LastNotificationProcessing: NotificationProcessing;
    function LastNotificationText: string;
    function RawElementProviderReturns: Integer;
    function PropertyChangedCalls(aPropertyId: PROPERTYID): Integer;
    procedure SetHelpTextChanged(const aCallback: TProc);
    procedure SetNotificationTickFloor(aMinimumTicks: Int64);
  end;

  TListBoxPerformanceTestUiaApi = class(TInterfacedObject, IListBoxPerformanceTestUiaApi)
  private
    fAutomationEventCalls: Integer;
    fLastNotificationProcessing: NotificationProcessing;
    fLastNotificationText: string;
    fRawElementProviderReturns: Integer;
    fPropertyChangedCalls: TDictionary<PROPERTYID, Integer>;
    fOnHelpTextChanged: TProc;
    fNotificationTickFloor: Int64;
    fToggleChangeTarget: Pointer;
    fToggleNewState: Integer;
    fToggleOldState: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    function ClientsAreListening: Boolean;
    function DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
    function HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
    function LastNotificationProcessing: NotificationProcessing;
    function LastNotificationText: string;
    function RawElementProviderReturns: Integer;
    function PropertyChangedCalls(aPropertyId: PROPERTYID): Integer;
    procedure SetHelpTextChanged(const aCallback: TProc);
    procedure SetNotificationTickFloor(aMinimumTicks: Int64);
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

  TItemHeightProbeCheckListBox = class(TCheckListBox)
  private
    fItemHeightMessageCount: Integer;
    fItemRectMessageCount: Integer;
    fTopIndexMessageCount: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property ItemHeightMessageCount: Integer read fItemHeightMessageCount write fItemHeightMessageCount;
    property ItemRectMessageCount: Integer read fItemRectMessageCount write fItemRectMessageCount;
    property TopIndexMessageCount: Integer read fTopIndexMessageCount write fTopIndexMessageCount;
  end;

  TLineProbeMemo = class(TMemo)
  private
    fGetLineCountMessageCount: Integer;
    fLineFromCharMessageCount: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property GetLineCountMessageCount: Integer read fGetLineCountMessageCount write fGetLineCountMessageCount;
    property LineFromCharMessageCount: Integer read fLineFromCharMessageCount write fLineFromCharMessageCount;
  end;

  TDiagnosticsShutdownContentionProbe = class
  private
    fDisableDone: TEvent;
    fDisableStarted: TEvent;
    fDisableThread: TThread;
    fEnabled: Boolean;
    fLogFile: string;
    fProbeDone: TEvent;
    fProbeThread: TThread;
  public
    constructor Create;
    destructor Destroy; override;
  private
    procedure DisableDiagnostics;
    procedure ProbeHotPath;
  public
    function Execute: TWaitResult;
    property Enabled: Boolean read fEnabled;
  end;

threadvar
  gPreparedGridTick: UInt64;

function TmsRegistry: IAccessibilityAdapterRegistry;
begin
  Result := TAccessibilityAdapterRegistry.Compose([
    TAccessibilityVclAdapters.RegisterDefaultAdapters,
    TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters
  ]);
end;

constructor TDiagnosticsShutdownContentionProbe.Create;
begin
  inherited Create;
  fDisableDone := TEvent.Create(nil, True, False, '');
  fDisableStarted := TEvent.Create(nil, True, False, '');
  fLogFile := TPath.GetTempFileName;
  fProbeDone := TEvent.Create(nil, True, False, '');
end;

destructor TDiagnosticsShutdownContentionProbe.Destroy;
begin
  TAccessibilityDiagnosticsInternals.PauseLogWriter(False);
  if fDisableThread <> nil then
  begin
    fDisableDone.WaitFor(5000);
    fDisableThread.WaitFor;
  end;
  if fProbeThread <> nil then
  begin
    fProbeDone.WaitFor(5000);
    fProbeThread.WaitFor;
  end;
  fProbeThread.Free;
  fDisableThread.Free;
  fProbeDone.Free;
  fDisableStarted.Free;
  fDisableDone.Free;
  TAccessibilityDiagnostics.Disable;
  if TFile.Exists(fLogFile) then
  begin
    TFile.Delete(fLogFile);
  end;
  inherited Destroy;
end;

procedure TDiagnosticsShutdownContentionProbe.DisableDiagnostics;
begin
  fDisableStarted.SetEvent;
  TAccessibilityDiagnostics.Disable;
  fDisableDone.SetEvent;
end;

function TDiagnosticsShutdownContentionProbe.Execute: TWaitResult;
var
  lStartedAt: UInt64;
begin
  TAccessibilityDiagnosticsInternals.PauseLogWriter(True);
  TAccessibilityDiagnostics.Configure(fLogFile);
  TAccessibilityDiagnostics.Log('blocked shutdown probe');
  Assert.AreEqual(1, TAccessibilityDiagnosticsInternals.PendingLogRecordCount,
    'Test setup did not leave one record waiting for the paused writer.');

  fDisableThread := TThread.CreateAnonymousThread(DisableDiagnostics);
  fDisableThread.FreeOnTerminate := False;
  fDisableThread.Start;
  Assert.AreEqual(wrSignaled, fDisableStarted.WaitFor(5000), 'Diagnostics shutdown did not start.');
  lStartedAt := GetTickCount64;
  while TAccessibilityDiagnosticsInternals.WriterAcceptingRecords and ((GetTickCount64 - lStartedAt) < 5000) do
  begin
    Sleep(1);
  end;
  Assert.IsFalse(TAccessibilityDiagnosticsInternals.WriterAcceptingRecords,
    'Diagnostics shutdown did not disable record intake.');

  fProbeThread := TThread.CreateAnonymousThread(ProbeHotPath);
  fProbeThread.FreeOnTerminate := False;
  fProbeThread.Start;
  Result := fProbeDone.WaitFor(250);
end;

procedure TDiagnosticsShutdownContentionProbe.ProbeHotPath;
begin
  try
    fEnabled := TAccessibilityDiagnostics.Enabled;
    TAccessibilityDiagnostics.Log('shutdown contention probe');
  finally
    fProbeDone.SetEvent;
  end;
end;

function ReadSharedLogText(const aLogFile: string): string;
var
  lByteCount: Integer;
  lBytes: TBytes;
  lStream: TFileStream;
begin
  lStream := TFileStream.Create(aLogFile, fmOpenRead or fmShareDenyNone);
  try
    if lStream.Size > MaxInt then
    begin
      raise EStreamError.Create('Diagnostics test log is too large to read.');
    end;
    lByteCount := Integer(lStream.Size); //PALOFF STWA6 guarded by MaxInt range check
    SetLength(lBytes, lByteCount);
    if lByteCount > 0 then
    begin
      lStream.ReadBuffer(lBytes[0], lByteCount);
    end;
    Result := TEncoding.UTF8.GetString(lBytes);
  finally
    lStream.Free;
  end;
end;

function JsonIntValue(const aJson: string; const aName: string): Int64;
var
  lJson: TJSONObject;
  lValue: TJSONValue;
begin
  lJson := TJSONObject.ParseJSONValue(aJson) as TJSONObject;
  try
    Assert.IsNotNull(lJson, 'Metrics JSON is not an object.');
    lValue := lJson.GetValue(aName);
    Assert.IsNotNull(lValue, 'Missing metrics field: ' + aName);
    Result := StrToInt64(lValue.Value);
  finally
    lJson.Free;
  end;
end;

procedure ResetManager;
begin
  TAccessibilityManager.Uninstall;
  TAccessibilityManagerInternals.SetUiaApi(nil);
  TAccessibilityManagerInternals.SetWinEventSink(nil);
end;

function FragmentRoot(const aProvider: IAccessibilityProviderNode): IRawElementProviderFragmentRoot;
begin
  Result := nil;
  Assert.IsTrue(Supports(aProvider.RawElementProvider, IRawElementProviderFragmentRoot, Result));
end;

function SimpleProvider(const aFragment: IRawElementProviderFragment): IRawElementProviderSimple;
begin
  Result := nil;
  Assert.IsTrue(Supports(aFragment, IRawElementProviderSimple, Result));
end;

function DirectChildProvider(const aProvider: IRawElementProviderSimple; aIndex: Integer;
  const aMessage: string): IRawElementProviderSimple;
var
  lAccess: IAccessibilityProviderChildAccess;
  lCount: Integer;
  lResult: HResult;
begin
  Result := nil;
  Assert.IsTrue(Supports(aProvider, IAccessibilityProviderChildAccess, lAccess),
    aMessage + ' direct child access missing.');
  lResult := lAccess.DirectChildCount(lCount);
  Assert.IsTrue(lResult = S_OK, aMessage + ' direct child count failed.');
  Assert.IsTrue((aIndex >= 0) and (aIndex < lCount),
    Format('%s direct child index %d is outside count %d.', [aMessage, aIndex, lCount]));
  lResult := lAccess.DirectChildAt(aIndex, Result);
  Assert.IsTrue(lResult = S_OK, aMessage + ' direct child lookup failed.');
  Assert.IsNotNull(Result, aMessage + ' direct child lookup returned nil.');
end;

function DirectChildFragment(const aProvider: IRawElementProviderSimple; aIndex: Integer;
  const aMessage: string): IRawElementProviderFragment;
var
  lChild: IRawElementProviderSimple;
begin
  Result := nil;
  lChild := DirectChildProvider(aProvider, aIndex, aMessage);
  Assert.IsTrue(Supports(lChild, IRawElementProviderFragment, Result),
    aMessage + ' child fragment missing.');
end;

procedure RunCheckListBoxFocusScenario(aItemCount: Integer; aMoveCount: Integer;
  out aMetrics: TAccessibilityListBoxFocusMetrics; out aLastNotificationText: string;
  out aLastNotificationProcessing: NotificationProcessing; aResetAfterInstall: Boolean = True); overload;
var
  i: Integer;
  lApi: IListBoxPerformanceTestUiaApi;
  lForm: TForm;
  lListBox: TCheckListBox;
  lMoveIndex: Integer;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableListBoxFocusMetrics;
  TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lListBox := TCheckListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to Pred(aItemCount) do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lListBox.ItemIndex := 0;
    lListBox.HandleNeeded;
    lForm.ActiveControl := lListBox;

    TAccessibilityManager.Install(lForm);
    if aResetAfterInstall then
    begin
      TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
    end;
    for lMoveIndex := 1 to aMoveCount do
    begin
      lListBox.Perform(WM_KEYDOWN, VK_DOWN, 0);
    end;
    aMetrics := TAccessibilityDiagnostics.ListBoxFocusMetrics;
    aLastNotificationText := lApi.LastNotificationText;
    aLastNotificationProcessing := lApi.LastNotificationProcessing;
  finally
    lForm.Free;
    ResetManager;
    TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
  end;
end;

procedure RunCheckListBoxFocusScenario(aItemCount: Integer; out aMetrics: TAccessibilityListBoxFocusMetrics); overload;
var
  lLastNotificationProcessing: NotificationProcessing;
  lLastNotificationText: string;
begin
  RunCheckListBoxFocusScenario(aItemCount, 1, aMetrics, lLastNotificationText, lLastNotificationProcessing);
end;

procedure ExerciseMemoHotspotProvider;
var
  i: Integer;
  lForm: TForm;
  lLine: IRawElementProviderFragment;
  lMemo: TMemo;
  lMemoFragment: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lMemo := TMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.SetBounds(16, 16, 280, 120);
    for i := 0 to 39 do
    begin
      lMemo.Lines.Add(Format('Memo line %.4d', [i]));
    end;
    lForm.HandleNeeded;
    lMemo.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);

    lMemoFragment := DirectChildFragment(lProvider.RawElementProvider, 0, 'Memo provider root');
    lLine := DirectChildFragment(SimpleProvider(lMemoFragment), 0, 'Memo provider line');
    Assert.IsNotNull(lLine, 'Memo provider line was not reachable from the memo provider.');
  finally
    lForm.Free;
  end;
end;

procedure ExerciseMemoSiblingNavigationHotspotProvider;
var
  i: Integer;
  lForm: TForm;
  lLine: IRawElementProviderFragment;
  lMemo: TMemo;
  lMemoFragment: IRawElementProviderFragment;
  lNavigateResult: HResult;
  lNextLine: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lMemo := TMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.SetBounds(16, 16, 280, 120);
    for i := 0 to 39 do
    begin
      lMemo.Lines.Add(Format('Memo line %.4d', [i]));
    end;
    lForm.HandleNeeded;
    lMemo.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);

    lNavigateResult := lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lMemoFragment);
    Assert.IsTrue(lNavigateResult = S_OK, 'Memo provider root navigation failed.');
    Assert.IsNotNull(lMemoFragment, 'Memo provider was not reachable from the form root.');
    lNavigateResult := lMemoFragment.Navigate(NavigateDirection_FirstChild, lLine);
    Assert.IsTrue(lNavigateResult = S_OK, 'Memo provider line navigation failed.');
    for i := 1 to 4 do
    begin
      lNavigateResult := lLine.Navigate(NavigateDirection_NextSibling, lNextLine);
      Assert.IsTrue(lNavigateResult = S_OK, 'Memo provider next-line navigation failed.');
      Assert.IsNotNull(lNextLine, 'Memo provider should expose enough prepared visible lines.');
      lLine := lNextLine;
    end;
  finally
    lForm.Free;
  end;
end;

function MeasureMemoPreparationMetrics(aLineCount: Integer;
  aLineLength: Integer): TAccessibilityProviderHotspotMetrics;
var
  i: Integer;
  lForm: TForm;
  lLine: IRawElementProviderFragment;
  lMemo: TMemo;
  lMemoFragment: IRawElementProviderFragment;
  lNavigateResult: HResult;
  lPayload: string;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lMemo := TMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.WordWrap := False;
    lMemo.SetBounds(16, 16, 280, 120);
    lPayload := StringOfChar('x', aLineLength);
    for i := 0 to Pred(aLineCount) do
    begin
      lMemo.Lines.Add(IntToStr(i) + ' ' + lPayload);
    end;
    lForm.HandleNeeded;
    lMemo.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lNavigateResult := lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lMemoFragment);
    Assert.IsTrue(lNavigateResult = S_OK, 'Memo provider root navigation failed.');
    Assert.IsNotNull(lMemoFragment, 'Memo provider was not reachable from the form root.');
    lNavigateResult := lMemoFragment.Navigate(NavigateDirection_FirstChild, lLine);
    Assert.IsTrue(lNavigateResult = S_OK, 'Memo provider line navigation failed.');

    Result := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(1, Result.MemoPrepareChildrenCount);
  finally
    lForm.Free;
  end;
end;

procedure ExerciseStringGridHotspotProvider;
var
  lCol: Integer;
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 20;
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 1;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsNotNull(lProvider);
  finally
    lForm.Free;
  end;
end;

procedure ExerciseStringGridCellBoundsHotspotProvider;
var
  lBounds: UiaRect;
  lCell: IRawElementProviderSimple;
  lCellFragment: IRawElementProviderFragment;
  lCol: Integer;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 20;
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 1;
    lGrid.Row := 1;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lGridFragment));
    Assert.IsNotNull(lGridFragment);
    Assert.AreEqual(S_OK, SimpleProvider(lGridFragment).GetPatternProvider(UIA_GridPatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.IsNotNull(lCell);
    Assert.IsTrue(Supports(lCell, IRawElementProviderFragment, lCellFragment));
    Assert.AreEqual(S_OK, lCellFragment.Get_BoundingRectangle(lBounds));
    Assert.IsTrue(lBounds.Width > 0, 'Cell provider bounds should include the visible cell.');
  finally
    lForm.Free;
  end;
end;

procedure ExerciseStringGridSiblingNavigationHotspotProvider;
var
  i: Integer;
  lCol: Integer;
  lCurrent: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lNavigateResult: HResult;
  lNext: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 20;
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 1;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lNavigateResult := lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lGridFragment);
    Assert.IsTrue(lNavigateResult = S_OK, 'StringGrid provider root navigation failed.');
    Assert.IsNotNull(lGridFragment, 'StringGrid provider was not reachable from the form root.');
    lNavigateResult := lGridFragment.Navigate(NavigateDirection_FirstChild, lCurrent);
    Assert.IsTrue(lNavigateResult = S_OK, 'StringGrid provider cell navigation failed.');
    Assert.IsNotNull(lCurrent, 'StringGrid provider did not expose prepared cells.');

    for i := 1 to 4 do
    begin
      lNavigateResult := lCurrent.Navigate(NavigateDirection_NextSibling, lNext);
      Assert.IsTrue(lNavigateResult = S_OK, 'StringGrid provider next-cell navigation failed.');
      Assert.IsNotNull(lNext, 'StringGrid provider should expose enough prepared visible cells.');
      lCurrent := lNext;
    end;
  finally
    lForm.Free;
  end;
end;

procedure ExerciseStringGridPreparedFocusHotspotProvider;
var
  lCol: Integer;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridRoot: IRawElementProviderFragmentRoot;
  lProvider: IAccessibilityProviderNode;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 20;
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lGridFragment));
    Assert.IsNotNull(lGridFragment);
    Assert.IsTrue(Supports(lGridFragment, IRawElementProviderFragmentRoot, lGridRoot));

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    Assert.AreEqual(S_OK, lGridRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
  finally
    lForm.Free;
  end;
end;

procedure ExerciseStringGridRowSelectHotspotProvider;
var
  lCol: Integer;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 20;
    lGrid.Options := lGrid.Options + [goRowSelect];
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 2;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lProvider.RawElementProvider, IRawElementProviderFragmentRoot, lRoot));
    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
  finally
    lForm.Free;
  end;
end;

procedure ExerciseStringGridRowTextHotspotProvider;
var
  lCol: Integer;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lName: OleVariant;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 80;
    lGrid.RowCount := 20;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 20;
    lGrid.Options := lGrid.Options + [goRowSelect];
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 2;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lProvider.RawElementProvider, IRawElementProviderFragmentRoot, lRoot));
    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    Assert.AreEqual(S_OK, SimpleProvider(lFocus).GetPropertyValue(UIA_NamePropertyId, lName));
    Assert.Contains(string(lName), 'R2 C');
  finally
    lForm.Free;
  end;
end;

procedure ExerciseStringGridRowBoundsHotspotProvider;
var
  lBounds: UiaRect;
  lCol: Integer;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 500;
    lGrid.RowCount := 20;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 20;
    lGrid.Options := lGrid.Options + [goRowSelect];
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 2;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lProvider.RawElementProvider, IRawElementProviderFragmentRoot, lRoot));
    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
    Assert.AreEqual(S_OK, lFocus.Get_BoundingRectangle(lBounds));
    Assert.IsTrue(lBounds.Width > 0, 'Row provider bounds should include visible row cells.');
  finally
    lForm.Free;
  end;
end;

procedure ExerciseTmsAdvStringGridHotspotProvider;
var
  lCol: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lProvider: IAccessibilityProviderNode;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 22;
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 1;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.IsNotNull(lProvider);
  finally
    lForm.Free;
  end;
end;

procedure ExerciseTmsAdvStringGridPreparedFocusHotspotProvider;
var
  lCol: Integer;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridRoot: IRawElementProviderFragmentRoot;
  lProvider: IAccessibilityProviderNode;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 22;
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lGridFragment));
    Assert.IsNotNull(lGridFragment);
    Assert.IsTrue(Supports(lGridFragment, IRawElementProviderFragmentRoot, lGridRoot));

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    Assert.AreEqual(S_OK, lGridRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus);
  finally
    lForm.Free;
  end;
end;

procedure ExerciseTmsAdvStringGridDirectChildEnumerationHotspotProvider;
var
  i: Integer;
  lAccess: IAccessibilityProviderChildAccess;
  lChild: IRawElementProviderSimple;
  lChildCount: Integer;
  lCol: Integer;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 22;
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 1;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lGridFragment));
    Assert.IsNotNull(lGridFragment);
    Assert.IsTrue(Supports(lGridFragment, IAccessibilityProviderChildAccess, lAccess));

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    Assert.AreEqual(S_OK, lAccess.DirectChildCount(lChildCount));
    Assert.IsTrue(lChildCount > 1, 'TMS AdvStringGrid fixture should expose multiple visible cells.');
    for i := 0 to Pred(lChildCount) do
    begin
      lChild := nil;
      Assert.AreEqual(S_OK, lAccess.DirectChildAt(i, lChild));
      Assert.IsNotNull(lChild);
    end;
  finally
    lForm.Free;
  end;
end;

procedure ExerciseTmsAdvStringGridSiblingNavigationHotspotProvider;
var
  i: Integer;
  lCol: Integer;
  lCurrent: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lNext: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
  lRow: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 180, 90);
    lGrid.ColCount := 12;
    lGrid.RowCount := 80;
    lGrid.FixedCols := 1;
    lGrid.FixedRows := 1;
    lGrid.DefaultColWidth := 55;
    lGrid.DefaultRowHeight := 22;
    for lRow := 0 to Pred(lGrid.RowCount) do
    begin
      for lCol := 0 to Pred(lGrid.ColCount) do
      begin
        lGrid.Cells[lCol, lRow] := Format('R%d C%d', [lRow, lCol]);
      end;
    end;
    lGrid.Col := 2;
    lGrid.Row := 1;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lGridFragment));
    Assert.IsNotNull(lGridFragment);
    Assert.AreEqual(S_OK, lGridFragment.Navigate(NavigateDirection_FirstChild, lCurrent));
    Assert.IsNotNull(lCurrent);

    for i := 1 to 4 do
    begin
      lNext := nil;
      Assert.AreEqual(S_OK, lCurrent.Navigate(NavigateDirection_NextSibling, lNext));
      Assert.IsNotNull(lNext, 'TMS AdvStringGrid should expose enough visible cell siblings.');
      lCurrent := lNext;
    end;
  finally
    lForm.Free;
  end;
end;

procedure ExerciseListBoxSelectionHotspotProvider;
var
  i: Integer;
  lForm: TForm;
  lListBox: TCheckListBox;
  lListBoxFragment: IRawElementProviderFragment;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lResult: HResult;
  lSelection: ISelectionProvider;
  lSelectionArray: PSafeArray;
begin
  lForm := TForm.Create(nil);
  try
    lListBox := TCheckListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to 49 do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lListBox.ItemIndex := 7;
    lForm.HandleNeeded;
    lListBox.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lListBoxFragment := DirectChildFragment(lProvider.RawElementProvider, 0, 'Listbox provider root');
    lResult := SimpleProvider(lListBoxFragment).GetPatternProvider(UIA_SelectionPatternId, lPattern);
    Assert.IsTrue(lResult = S_OK, 'Listbox selection pattern lookup failed.');
    Assert.IsTrue(Supports(lPattern, ISelectionProvider, lSelection));
    lSelectionArray := nil;
    lResult := lSelection.GetSelection(lSelectionArray);
    Assert.IsTrue(lResult = S_OK, 'Listbox selection query failed.');
    if lSelectionArray <> nil then
    begin
      SafeArrayDestroy(lSelectionArray);
    end;
  finally
    lForm.Free;
  end;
end;

procedure ExerciseMultiSelectListBoxSelectionHotspotProvider;
const
  cSelectedIndexes: array[0..2] of Integer = (7, 199, 389);
var
  i: Integer;
  lForm: TForm;
  lListBox: TListBox;
  lListBoxFragment: IRawElementProviderFragment;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lResult: HResult;
  lSelection: ISelectionProvider;
  lSelectionArray: PSafeArray;
begin
  lForm := TForm.Create(nil);
  try
    lListBox := TListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.MultiSelect := True;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to 399 do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lForm.HandleNeeded;
    lListBox.HandleNeeded;

    for i := Low(cSelectedIndexes) to High(cSelectedIndexes) do
    begin
      lListBox.Selected[cSelectedIndexes[i]] := True;
    end;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lResult := lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lListBoxFragment);
    Assert.IsTrue(lResult = S_OK, 'Multi-select listbox provider root navigation failed.');
    Assert.IsNotNull(lListBoxFragment, 'Multi-select listbox provider was not reachable from the form root.');
    lResult := SimpleProvider(lListBoxFragment).GetPatternProvider(UIA_SelectionPatternId, lPattern);
    Assert.IsTrue(lResult = S_OK, 'Multi-select listbox selection pattern lookup failed.');
    Assert.IsTrue(Supports(lPattern, ISelectionProvider, lSelection));
    lSelectionArray := nil;
    lResult := lSelection.GetSelection(lSelectionArray);
    Assert.IsTrue(lResult = S_OK, 'Multi-select listbox selection query failed.');
    if lSelectionArray <> nil then
    begin
      SafeArrayDestroy(lSelectionArray);
    end;
  finally
    lForm.Free;
  end;
end;

procedure NavigateListBoxFirstChild(const aRoot: IRawElementProviderFragment; out aItem: IRawElementProviderFragment);
var
  lListBox: IRawElementProviderFragment;
  lResult: HResult;
begin
  aItem := nil;
  lListBox := nil;
  lResult := aRoot.Navigate(NavigateDirection_FirstChild, lListBox);
  Assert.IsTrue(lResult = S_OK, 'Listbox root navigation failed.');
  Assert.IsNotNull(lListBox, 'Listbox provider was not reachable from the form root.');
  lResult := lListBox.Navigate(NavigateDirection_FirstChild, aItem);
  Assert.IsTrue(lResult = S_OK, 'Listbox first item navigation failed.');
  Assert.IsNotNull(aItem, 'Listbox item provider was not reachable from the listbox provider.');
end;

constructor TListBoxPerformanceTestUiaApi.Create;
begin
  inherited Create;
  fPropertyChangedCalls := TDictionary<PROPERTYID, Integer>.Create;
end;

destructor TListBoxPerformanceTestUiaApi.Destroy;
begin
  fPropertyChangedCalls.Free;
  inherited Destroy;
end;

function TListBoxPerformanceTestUiaApi.ClientsAreListening: Boolean;
begin
  Result := True;
end;

function TListBoxPerformanceTestUiaApi.DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
begin
  Result := S_OK;
end;

function TListBoxPerformanceTestUiaApi.HostProviderFromHwnd(aHwnd: HWND;
  out aProvider: IRawElementProviderSimple): HRESULT;
begin
  aProvider := nil;
  Result := S_FALSE;
end;

function TListBoxPerformanceTestUiaApi.LastNotificationProcessing: NotificationProcessing;
begin
  Result := fLastNotificationProcessing;
end;

function TListBoxPerformanceTestUiaApi.LastNotificationText: string;
begin
  Result := fLastNotificationText;
end;

function TListBoxPerformanceTestUiaApi.RawElementProviderReturns: Integer;
begin
  Result := fRawElementProviderReturns;
end;

function TListBoxPerformanceTestUiaApi.PropertyChangedCalls(aPropertyId: PROPERTYID): Integer;
begin
  if not fPropertyChangedCalls.TryGetValue(aPropertyId, Result) then
  begin
    Result := 0;
  end;
end;

function TListBoxPerformanceTestUiaApi.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple;
  aEventId: EVENTID): HRESULT;
begin
  Inc(fAutomationEventCalls);
  Result := S_OK;
end;

function TListBoxPerformanceTestUiaApi.RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID; const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
begin
  fPropertyChangedCalls.AddOrSetValue(aPropertyId, PropertyChangedCalls(aPropertyId) + 1);
  if aPropertyId = UIA_ToggleToggleStatePropertyId then
  begin
    fToggleChangeTarget := Pointer(aProvider);
    fToggleOldState := Integer(aOldValue);
    fToggleNewState := Integer(aNewValue);
  end else if (aPropertyId = UIA_HelpTextPropertyId) and Assigned(fOnHelpTextChanged) then
  begin
    fOnHelpTextChanged();
  end;
  Result := S_OK;
end;

procedure TListBoxPerformanceTestUiaApi.SetHelpTextChanged(const aCallback: TProc);
begin
  fOnHelpTextChanged := aCallback;
end;

procedure TListBoxPerformanceTestUiaApi.SetNotificationTickFloor(aMinimumTicks: Int64);
begin
  fNotificationTickFloor := aMinimumTicks;
end;

function TListBoxPerformanceTestUiaApi.RaiseNotification(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
  const aActivityId: WideString): HRESULT;
var
  lStartTicks: Int64;
begin
  fLastNotificationProcessing := aNotificationProcessing;
  fLastNotificationText := aDisplayString;
  if fNotificationTickFloor > 0 then
  begin
    lStartTicks := TStopwatch.GetTimeStamp;
    while (TStopwatch.GetTimeStamp - lStartTicks) < fNotificationTickFloor do
    begin
      // Ensure the mock dispatch spans at least the requested QPC ticks on fast CPUs.
    end;
  end;
  Result := S_OK;
end;

function TListBoxPerformanceTestUiaApi.RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
  aStructureChangeType: StructureChangeType; const aRuntimeId: TArray<Integer>): HRESULT;
begin
  Result := S_OK;
end;

function TListBoxPerformanceTestUiaApi.ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple): LRESULT;
begin
  Inc(fRawElementProviderReturns);
  Result := 1;
end;

procedure TItemHeightProbeCheckListBox.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = LB_GETITEMHEIGHT then
  begin
    Inc(fItemHeightMessageCount);
  end else if aMessage.Msg = LB_GETITEMRECT then
  begin
    Inc(fItemRectMessageCount);
  end else if aMessage.Msg = LB_GETTOPINDEX then
  begin
    Inc(fTopIndexMessageCount);
  end;

  inherited WndProc(aMessage);
end;

procedure TLineProbeMemo.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = EM_GETLINECOUNT then
  begin
    Inc(fGetLineCountMessageCount);
  end else if aMessage.Msg = EM_LINEFROMCHAR then
  begin
    Inc(fLineFromCharMessageCount);
  end;

  inherited WndProc(aMessage);
end;

procedure TAccessibilityDiagnosticsTests.EnabledDiagnosticsAppendTimestampedLinesToConfiguredLog;
var
  lLogFile: string;
  lLogText: string;
begin
  lLogFile := TPath.Combine(TPath.GetTempPath, Format('maxlogic-a11y-diagnostics-%d.log', [GetTickCount]));
  try
    TAccessibilityDiagnostics.Configure(lLogFile);
    TAccessibilityDiagnostics.Log('diagnostic probe message');
    RequireDiagnosticsFlush;

    Assert.IsTrue(TFile.Exists(lLogFile), 'Diagnostics did not create a log file.');
    lLogText := ReadSharedLogText(lLogFile);
    Assert.Contains(lLogText, 'diagnostic probe message');
    Assert.Contains(lLogText, 'T');
  finally
    TAccessibilityDiagnostics.Disable;
    if TFile.Exists(lLogFile) then
    begin
      TFile.Delete(lLogFile);
    end;
  end;
end;

procedure TAccessibilityDiagnosticsTests.ConcurrentLogAndDisableDrainsWithoutDeadlock;
const
  cLogCount = 400;
var
  lDone: TEvent;
  lLogFile: string;
  lStarted: TEvent;
  lThread: TThread;
begin
  lDone := TEvent.Create(nil, True, False, '');
  lLogFile := TPath.GetTempFileName;
  lStarted := TEvent.Create(nil, True, False, '');
  lThread := nil;
  try
    TAccessibilityDiagnostics.Configure(lLogFile);
    lThread := TThread.CreateAnonymousThread(
      procedure
      var
        i: Integer;
      begin
        try
          lStarted.SetEvent;
          for i := 1 to cLogCount do
          begin
            TAccessibilityDiagnostics.Log('concurrent shutdown probe');
          end;
        finally
          lDone.SetEvent;
        end;
      end);
    lThread.FreeOnTerminate := False;
    lThread.Start;
    Assert.AreEqual(wrSignaled, lStarted.WaitFor(5000), 'Diagnostics producer did not start.');

    TAccessibilityDiagnostics.Disable;

    Assert.AreEqual(wrSignaled, lDone.WaitFor(5000), 'Diagnostics producer did not finish after Disable.');
    lThread.WaitFor;
    Assert.AreEqual(0, TAccessibilityDiagnosticsInternals.PendingLogRecordCount,
      'Disable returned with queued diagnostics records.');
    Assert.IsFalse(TAccessibilityDiagnostics.Enabled, 'Disable left diagnostics enabled.');
  finally
    lThread.Free;
    lStarted.Free;
    lDone.Free;
    TAccessibilityDiagnostics.Disable;
    if TFile.Exists(lLogFile) then
    begin
      TFile.Delete(lLogFile);
    end;
  end;
end;

procedure TAccessibilityDiagnosticsTests.HotPathCallsDoNotWaitForConcurrentDisable;
var
  lProbe: TDiagnosticsShutdownContentionProbe;
  lProbeWaitResult: TWaitResult;
begin
  lProbe := TDiagnosticsShutdownContentionProbe.Create;
  try
    lProbeWaitResult := lProbe.Execute;

    Assert.AreEqual(wrSignaled, lProbeWaitResult,
      'Diagnostics hot-path calls waited for shutdown file I/O.');
    Assert.IsFalse(lProbe.Enabled, 'Diagnostics remained enabled after concurrent shutdown started.');
  finally
    lProbe.Free;
  end;
end;

procedure TAccessibilityDiagnosticsStartupTests.DisabledDiagnosticsDoesNotStartWriterThread;
const
  cStartupChild = '--include:DiagnosticsStartupChild';
var
  lExitCode: DWORD;
begin
  if ParamStr(1) = cStartupChild then
  begin
    SignalUiaChildProbeReady;
    Assert.IsFalse(TAccessibilityDiagnosticsInternals.WriterStarted, 'The child must start with no diagnostics writer.');
    TAccessibilityDiagnostics.Disable;
    Assert.IsFalse(TAccessibilityDiagnosticsInternals.WriterStarted,
      'Disabled diagnostics must not create a polling background thread.');
    Exit;
  end;

  // Disable drains and closes the log, while the process retains its idle writer for reuse.
  lExitCode := RunUiaChildProbe(cStartupChild, 'diagnostics startup probe');
  Assert.AreEqual<DWORD>(0, lExitCode, 'The diagnostics startup assertion failed in a fresh process.');
end;

procedure TAccessibilityDiagnosticsTests.BoundaryDiagnosticLogsApplicationExceptionMessage;
const
  cExceptionText = 'ordinary-application-error-message';
var
  lLogFile: string;
  lLogText: string;
begin
  lLogFile := TPath.GetTempFileName;
  try
    TAccessibilityDiagnostics.Configure(lLogFile);
    try
      raise EInvalidOperation.Create(cExceptionText);
    except
      TAccessibilityDiagnostics.LogBoundaryException('UIA SetValue', ExceptObject);
    end;
    RequireDiagnosticsFlush;
    lLogText := ReadSharedLogText(lLogFile);
    Assert.Contains(lLogText, 'UIA SetValue');
    Assert.Contains(lLogText, 'EInvalidOperation');
    Assert.Contains(lLogText, cExceptionText);
  finally
    TAccessibilityDiagnostics.Disable;
    TFile.Delete(lLogFile);
  end;
end;

procedure TAccessibilityDiagnosticsTests.LogFileIsBoundedAndReportsDroppedRecords;
const
  cMaximumBytes = 1024;
var
  lLogFile: string;
begin
  lLogFile := TPath.GetTempFileName;
  try
    TAccessibilityDiagnosticsInternals.SetMaximumLogBytes(cMaximumBytes);
    TAccessibilityDiagnostics.Configure(lLogFile);
    TAccessibilityDiagnostics.Log(StringOfChar('x', cMaximumBytes * 2));
    RequireDiagnosticsFlush;

    Assert.IsTrue(TFile.GetSize(lLogFile) <= cMaximumBytes, 'Diagnostics log exceeded its configured bound.');
    Assert.IsTrue(TAccessibilityDiagnosticsInternals.DroppedLogRecordCount > 0,
      'Diagnostics did not report the record dropped at the file-size bound.');
    Assert.Contains(ReadSharedLogText(lLogFile), 'Diagnostics dropped 1 record(s)',
      'Diagnostics log did not report the file-size drop.');
  finally
    TAccessibilityDiagnostics.Disable;
    if TFile.Exists(lLogFile) then
    begin
      TFile.Delete(lLogFile);
    end;
  end;
end;

procedure TAccessibilityDiagnosticsTests.LogFileWritesRunOnBackgroundThread;
var
  lCallerThreadId: Cardinal;
  lLogFile: string;
  lWriterThreadId: Cardinal;
begin
  lLogFile := TPath.GetTempFileName;
  try
    TAccessibilityDiagnostics.Configure(lLogFile);
    lCallerThreadId := GetCurrentThreadId;
    TAccessibilityDiagnostics.Log('background writer probe');
    RequireDiagnosticsFlush;
    lWriterThreadId := TAccessibilityDiagnosticsInternals.LogFileWriteThreadId;

    Assert.IsTrue(lWriterThreadId <> 0, 'Diagnostics did not record a filesystem writer thread.');
    Assert.AreNotEqual(lCallerThreadId, lWriterThreadId,
      'Diagnostics filesystem writes must not run on the caller thread.');
  finally
    TAccessibilityDiagnostics.Disable;
    if TFile.Exists(lLogFile) then
    begin
      TFile.Delete(lLogFile);
    end;
  end;
end;

procedure TAccessibilityDiagnosticsTests.FlushObservesLastProducerExit(aNonSignaled: Boolean);
var
  lEntered: TEvent;
  lFileName: string;
  lProducer: TThread;
  lRelease: TEvent;
  lWaitCalled: Boolean;
begin
  lFileName := TPath.GetTempFileName;
  try
    TAccessibilityDiagnostics.Configure(lFileName);
    lEntered := TEvent.Create(nil, True, False, '');
    try
      lRelease := TEvent.Create(nil, True, False, '');
      try
        lProducer := TThread.CreateAnonymousThread(
          procedure
          begin
            try
              TAccessibilityDiagnosticsInternals.LogWithProducerHook('unused',
                procedure
                begin
                  lEntered.SetEvent;
                  if lRelease.WaitFor(5000) <> wrSignaled then
                  begin
                    raise EInvalidOperation.Create('The flush test did not release its producer.');
                  end;
                  // Leave through Enqueue's real finally without introducing writer work.
                  Abort;
                end);
            except
              // This is the controlled exit before the producer reserves a queue entry.
              on EAbort do
                Exit;
            end;
          end);
        lProducer.FreeOnTerminate := False;
        lProducer.Start;
        try
          Assert.AreEqual(wrSignaled, lEntered.WaitFor(5000), 'The log producer did not enter Enqueue.');
          lWaitCalled := False;
          Assert.IsTrue(TAccessibilityDiagnosticsInternals.FlushLogWithWait(5000,
            function(aIdleEvent: THandle; aWaitMs: Cardinal): Boolean
            begin
              Assert.IsFalse(lWaitCalled, 'Flush waited again after the writer became idle.');
              lWaitCalled := True;
              Assert.IsTrue((aWaitMs > 0) and (aWaitMs <= 5000), 'Invalid flush wait budget.');
              lRelease.SetEvent;
              Assert.AreEqual<DWORD>(WAIT_OBJECT_0, WaitForSingleObject(lProducer.Handle, 5000),
                'The log producer did not exit.');
              Assert.IsTrue(lProducer.FatalException = nil, 'The log producer failed.');
              if aNonSignaled then
              begin
                // Model a wait that expires at the same time the producer makes the writer idle.
                Exit(False);
              end;
              Assert.AreEqual<DWORD>(WAIT_OBJECT_0, WaitForSingleObject(aIdleEvent, 0),
                'The last producer left without signaling the idle event.');
              Result := True;
            end), 'Flush reported a timeout after the last producer left.');
          Assert.IsTrue(lWaitCalled, 'Flush did not wait for the active producer.');
        finally
          lRelease.SetEvent;
          lProducer.Free;
        end;
      finally
        lRelease.Free;
      end;
    finally
      lEntered.Free;
    end;
  finally
    TAccessibilityDiagnostics.Disable;
    TFile.Delete(lFileName);
  end;
end;

procedure TAccessibilityDiagnosticsTests.QueueOverflowDropsRecordsWithoutWaitingForWriter;
var
  i: Integer;
  lCapacity: Integer;
  lLogFile: string;
begin
  lLogFile := TPath.GetTempFileName;
  TAccessibilityDiagnosticsInternals.PauseLogWriter(True);
  try
    TAccessibilityDiagnostics.Configure(lLogFile);
    lCapacity := TAccessibilityDiagnosticsInternals.QueueCapacity;
    for i := 0 to Succ(lCapacity) do
    begin
      TAccessibilityDiagnostics.Log('bounded queue probe');
    end;

    Assert.IsTrue(TAccessibilityDiagnosticsInternals.PendingLogRecordCount <= Succ(lCapacity),
      'Diagnostics retained more records than the bounded queue permits.');
    Assert.IsTrue(TAccessibilityDiagnosticsInternals.DroppedLogRecordCount > 0,
      'A full diagnostics queue must drop records instead of waiting for the writer.');
    TAccessibilityDiagnosticsInternals.PauseLogWriter(False);
    RequireDiagnosticsFlush('Diagnostics did not drain after resuming.');
    Assert.Contains(ReadSharedLogText(lLogFile), 'Diagnostics dropped ',
      'Diagnostics log did not report the queue-overflow drop.');
  finally
    TAccessibilityDiagnosticsInternals.PauseLogWriter(False);
    TAccessibilityDiagnostics.Disable;
    if TFile.Exists(lLogFile) then
    begin
      TFile.Delete(lLogFile);
    end;
  end;
end;

procedure TAccessibilityDiagnosticsTests.ReconfigureTruncatesLogAndAllowsSharedReader;
var
  lLogFile: string;
  lLogText: string;
  lReader: TFileStream;
begin
  lLogFile := TPath.GetTempFileName;
  try
    TFile.WriteAllText(lLogFile, 'previous run', TEncoding.UTF8);
    TAccessibilityDiagnostics.Configure(lLogFile);
    lReader := TFileStream.Create(lLogFile, fmOpenRead or fmShareDenyNone);
    try
      TAccessibilityDiagnostics.Log('current run');
      RequireDiagnosticsFlush;
    finally
      lReader.Free;
    end;

    lLogText := ReadSharedLogText(lLogFile);
    Assert.DoesNotContain(lLogText, 'previous run');
    Assert.Contains(lLogText, 'current run');
  finally
    TAccessibilityDiagnostics.Disable;
    if TFile.Exists(lLogFile) then
    begin
      TFile.Delete(lLogFile);
    end;
  end;
end;

procedure TAccessibilityDiagnosticsTests.TearDown;
begin
  TAccessibilityDiagnosticsInternals.PauseLogWriter(False);
  TAccessibilityDiagnostics.Disable;
  Assert.AreEqual(0, TAccessibilityDiagnosticsInternals.PendingLogRecordCount,
    'Diagnostics teardown left queued records.');
  TAccessibilityDiagnosticsInternals.SetMaximumLogBytes(0);
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.ListBoxProviderHotspotMetricsCaptureGetSelection;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseListBoxSelectionHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.ListBoxGetSelectionCount);
    Assert.AreEqual(1, lMetrics.ListBoxSelectionItemProbeCount);
    Assert.AreEqual(1, lMetrics.ListBoxSelectionProviderCount);
    Assert.AreEqual(0, lMetrics.ListBoxSelectionProviderListAllocationCount,
      'Single-select listbox GetSelection should avoid a transient provider-list allocation.');
    Assert.IsTrue(lMetrics.ListBoxGetSelectionLastElapsedTicks > 0,
      'Listbox GetSelection elapsed ticks were not captured.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.MultiSelectListBoxGetSelectionScalesWithSelectedItems;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseMultiSelectListBoxSelectionHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.ListBoxGetSelectionCount);
    Assert.AreEqual(3, lMetrics.ListBoxSelectionProviderCount);
    Assert.IsTrue(lMetrics.ListBoxSelectionItemProbeCount <= 3,
      Format('Multi-select listbox GetSelection probed %d items for 3 selected rows; expected selected-index work.',
      [lMetrics.ListBoxSelectionItemProbeCount]));
    Assert.AreEqual(0, lMetrics.ListBoxSelectionProviderListAllocationCount,
      'Multi-select listbox GetSelection should fill the selection SAFEARRAY without a transient provider-list allocation.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.MemoProviderHotspotMetricsCapturePreparation;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseMemoHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.MemoPrepareChildrenCount);
    Assert.IsTrue(lMetrics.MemoLineProbeCount <= 12,
      Format('Memo line probe count was %d; expected preparation to stay within visible lines.',
      [lMetrics.MemoLineProbeCount]));
    Assert.IsTrue(lMetrics.MemoLineProviderCreatedCount > 0, 'Memo line provider creation was not captured.');
    Assert.IsTrue(lMetrics.MemoLineProviderCreatedCount <= 12,
      Format('Memo line provider creation was %d; expected bounded visible-line preparation.',
      [lMetrics.MemoLineProviderCreatedCount]));
    Assert.IsTrue(lMetrics.MemoPrepareChildrenLastElapsedTicks > 0,
      'Memo preparation elapsed ticks were not captured.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.MemoSiblingNavigationReusesPreparedVisibleLines;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseMemoSiblingNavigationHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.MemoPrepareChildrenCount,
      'Memo next-sibling navigation should reuse the prepared visible line snapshot.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.MemoPreparationDoesNotScaleWithTotalMemoText;
const
  cLargeLineCount = 2500;
  cLargeLineLength = 512;
  cSmallLineCount = 40;
  cSmallLineLength = 24;
var
  lLargeMetrics: TAccessibilityProviderHotspotMetrics;
  lSmallMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  try
    lSmallMetrics := MeasureMemoPreparationMetrics(cSmallLineCount, cSmallLineLength);
    lLargeMetrics := MeasureMemoPreparationMetrics(cLargeLineCount, cLargeLineLength);

    Assert.AreEqual(lSmallMetrics.MemoLineProbeCount, lLargeMetrics.MemoLineProbeCount,
      'Memo preparation should probe the same visible-line count regardless of total memo text.');
    Assert.AreEqual(lSmallMetrics.MemoLineProviderCreatedCount, lLargeMetrics.MemoLineProviderCreatedCount,
      'Memo preparation should create the same visible provider count regardless of total memo text.');
    Assert.IsTrue(lLargeMetrics.MemoLineProbeCount <= 12,
      Format('Large memo preparation probed %d lines; expected visible-line-bounded work.',
      [lLargeMetrics.MemoLineProbeCount]));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.MemoPreparationDoesNotProbePastKnownLineCount;
var
  lForm: TForm;
  lLine: IRawElementProviderFragment;
  lMemo: TMemo;
  lMemoFragment: IRawElementProviderFragment;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lProvider: IAccessibilityProviderNode;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    lForm := TForm.Create(nil);
    try
      lForm.SetBounds(100, 100, 420, 520);
      lMemo := TMemo.Create(lForm);
      lMemo.Parent := lForm;
      lMemo.WordWrap := False;
      lMemo.SetBounds(16, 16, 320, 420);
      lMemo.Text := 'Memo short line 0000'#13#10'Memo short line 0001'#13#10'Memo short line 0002';
      lForm.HandleNeeded;
      lMemo.HandleNeeded;
      lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);

      lMemoFragment := DirectChildFragment(lProvider.RawElementProvider, 0, 'Short memo provider root');
      lLine := DirectChildFragment(SimpleProvider(lMemoFragment), 0, 'Short memo provider line');
      Assert.IsNotNull(lLine);

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.IsTrue(lMetrics.Enabled);
      Assert.AreEqual(1, lMetrics.MemoPrepareChildrenCount);
      Assert.AreEqual(3, lMetrics.MemoLineProbeCount,
        Format('Memo preparation probed %d candidate lines for a 3-line memo; expected no probes past EM_GETLINECOUNT.',
        [lMetrics.MemoLineProbeCount]));
      Assert.AreEqual(3, lMetrics.MemoLineProviderCreatedCount);
    finally
      lForm.Free;
    end;
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.MemoPreparationUsesSingleLineCountAndSkipsCaretLineQuery;
const
  cLineCount = 2500;
  cLineLength = 256;
var
  i: Integer;
  lAccess: IAccessibilityProviderChildAccess;
  lChild: IRawElementProviderSimple;
  lForm: TForm;
  lMemo: TLineProbeMemo;
  lMemoFragment: IRawElementProviderFragment;
  lPayload: string;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 240);
    lMemo := TLineProbeMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.WordWrap := False;
    lMemo.SetBounds(16, 16, 320, 120);
    lPayload := StringOfChar('x', cLineLength);
    for i := 0 to Pred(cLineCount) do
    begin
      lMemo.Lines.Add(IntToStr(i) + ' ' + lPayload);
    end;
    lForm.HandleNeeded;
    lMemo.HandleNeeded;
    lMemo.SelStart := Length(lMemo.Text);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);

    lMemo.GetLineCountMessageCount := 0;
    lMemo.LineFromCharMessageCount := 0;

    lMemoFragment := DirectChildFragment(lProvider.RawElementProvider, 0, 'Probe memo provider root');
    Assert.IsTrue(Supports(lMemoFragment, IAccessibilityProviderChildAccess, lAccess));
    // Measure a single fresh direct read. A separate count query also validates the viewport.
    Assert.AreEqual(S_OK, lAccess.DirectChildAt(0, lChild));
    Assert.IsNotNull(lChild);

    Assert.AreEqual(1, lMemo.GetLineCountMessageCount,
      Format('Memo preparation asked for line count %d times; expected one native line-count read.',
      [lMemo.GetLineCountMessageCount]));
    Assert.AreEqual(0, lMemo.LineFromCharMessageCount,
      Format('Memo preparation asked for caret line %d times; visible-line preparation should not query off-screen caret.',
      [lMemo.LineFromCharMessageCount]));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.ProviderBoundaryMetricsCaptureCoreUiaCallbacks;
var
  lBounds: UiaRect;
  lChild: IAccessibilityProviderNode;
  lFragment: IRawElementProviderFragment;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lOptions: ProviderOptions;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lJson: string;
  lRoot: IRawElementProviderFragmentRoot;
  lRuntimeId: PSafeArray;
  lSimple: IRawElementProviderSimple;
  lValue: OleVariant;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  lRuntimeId := nil;
  try
    lProvider := TAccessibilityProviderFactory.CreateRoot([100], 0);
    lProvider.SetProperty(UIA_NamePropertyId, 'Root');
    lChild := TAccessibilityProviderFactory.CreateFragment([101]);
    lProvider.AddChild(lChild);
    lSimple := lProvider.RawElementProvider;
    Assert.AreEqual(S_OK, lSimple.Get_ProviderOptions(lOptions));
    Assert.AreEqual(S_OK, lSimple.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(S_OK, lSimple.GetPatternProvider(UIA_InvokePatternId, lPattern));
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.GetRuntimeId(lRuntimeId));
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.Get_BoundingRectangle(lBounds));
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.Get_FragmentRoot(lRoot));
    Assert.AreEqual(S_OK, lProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lFragment));

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.ProviderGetProviderOptionsCount);
    Assert.AreEqual(1, lMetrics.ProviderGetPropertyValueCount);
    Assert.AreEqual(1, lMetrics.ProviderGetPatternProviderCount);
    Assert.AreEqual(1, lMetrics.ProviderGetRuntimeIdCount);
    Assert.AreEqual(1, lMetrics.ProviderGetBoundingRectangleCount);
    Assert.AreEqual(1, lMetrics.ProviderGetFragmentRootCount);
    Assert.AreEqual(1, lMetrics.ProviderNavigateCount);
    Assert.IsTrue(lMetrics.ProviderBoundaryTotalElapsedTicks > 0);
    Assert.IsTrue(lMetrics.ProviderGetPropertyValueTotalElapsedTicks > 0);
    lJson := lMetrics.ToJson('provider-boundary-timing-fixture', 'Accessibility-Framework');
    Assert.Contains(lJson, '"providerGetPropertyValueTotalElapsedTicks":');
  finally
    if lRuntimeId <> nil then
    begin
      SafeArrayDestroy(lRuntimeId);
    end;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.ProviderHotspotMetricsCaptureSpeechTiming;
var
  lApi: IListBoxPerformanceTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
  lJson: string;
  lProvider: IAccessibilityProviderNode;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Alice';
    lEdit.Hint := 'Search current orders';
    lEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    lEdit.Perform(CM_ENTER, 0, 0);

    lProvider := TAccessibilityProviderFactory.CreateRoot([9001], 0);
    Assert.IsTrue(TAccessibilityProviderEvents.RaiseNotification(lProvider.RawElementProvider,
      NotificationKind_Other, NotificationProcessing_MostRecent, 'Probe', 'diagnostics-test', lApi));

    lJson := TAccessibilityDiagnostics.ProviderHotspotMetrics.ToJson('speech-timing-fixture',
      'Accessibility-Framework');
    Assert.AreEqual(Int64(1), JsonIntValue(lJson, 'providerFocusAnnouncementTextCount'));
    Assert.IsTrue(JsonIntValue(lJson, 'providerFocusAnnouncementTextLastElapsedTicks') > 0,
      'Focus announcement text timing should identify whether speech text construction is slow.');
    Assert.IsTrue(JsonIntValue(lJson, 'providerFocusAnnouncementTextTotalElapsedTicks') > 0,
      'Focus announcement total timing should accumulate speech text construction cost.');
    Assert.AreEqual(Int64(2), JsonIntValue(lJson, 'providerNotificationCount'));
    Assert.IsTrue(JsonIntValue(lJson, 'providerNotificationLastElapsedTicks') >= 2,
      'Notification timing should identify whether UIA event dispatch is slow.');
    Assert.IsTrue(JsonIntValue(lJson, 'providerNotificationTotalElapsedTicks') >= 4,
      'Notification total timing should accumulate UIA event dispatch cost.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    ResetManager;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.DirectListChildReadFollowsScrollAfterPartialEnumeration;
var
  i: Integer;
  lAccess: IAccessibilityProviderChildAccess;
  lBefore: IRawElementProviderSimple;
  lChild: IRawElementProviderSimple;
  lCount: Integer;
  lForm: TForm;
  lList: TListBox;
  lProvider: IAccessibilityProviderNode;
  lValue: OleVariant;
begin
  lForm := TForm.Create(nil);
  try
    lList := TListBox.Create(lForm);
    lList.Parent := lForm;
    lList.SetBounds(12, 12, 180, 100);
    for i := 0 to 119 do
    begin
      lList.Items.Add(Format('List row %d', [i]));
    end;
    lForm.HandleNeeded;
    lList.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(DirectChildProvider(lProvider.RawElementProvider, 0, 'Listbox provider'),
      IAccessibilityProviderChildAccess, lAccess));
    Assert.AreEqual(S_OK, lAccess.DirectChildCount(lCount));
    Assert.IsTrue((lCount > 2) and (lCount < 20), 'Two reads must leave the bounded enumeration incomplete.');
    Assert.AreEqual(S_OK, lAccess.DirectChildAt(1, lBefore));
    Assert.AreEqual(S_OK, lAccess.DirectChildAt(0, lChild));

    lList.TopIndex := 50;
    Assert.AreEqual<Integer>(50, lList.TopIndex);
    // There is deliberately no intervening provider query after the scroll.
    Assert.AreEqual(S_OK, lAccess.DirectChildAt(1, lChild));
    Assert.IsTrue(lChild <> lBefore,
      'The same direct index must stop exposing the old child after the scroll.');
    Assert.AreEqual(S_OK, lChild.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(lList.Items[51], VarToStr(lValue), 'The next direct read must use the current viewport.');
    Assert.AreEqual(S_OK, lAccess.DirectChildAt(1, lBefore));
    Assert.IsTrue(lBefore = lChild, 'Unchanged direct reads retain child identity.');
    Assert.AreEqual(S_OK, lAccess.DirectChildCount(lCount));
    Assert.IsTrue((lCount > 1) and (lCount < 20), 'Scrolling must keep the retained child set bounded.');
  finally
    lForm.Free;
  end;
end;

// TAdvStringGrid redeclares several TStringGrid properties non-virtually to keep internal
// arrays such as FVisibleCol and FAllColWidths synchronized. Route writes through TAdvStringGrid.
procedure SetGridRowCount(aGrid: TStringGrid; aRowCount: Integer);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).RowCount := aRowCount;
  end else begin
    aGrid.RowCount := aRowCount;
  end;
end;

procedure SetGridColCount(aGrid: TStringGrid; aColCount: Integer);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).ColCount := aColCount;
  end else begin
    aGrid.ColCount := aColCount;
  end;
end;

procedure SetGridFixedRows(aGrid: TStringGrid; aFixedRows: Integer);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).FixedRows := aFixedRows;
  end else begin
    aGrid.FixedRows := aFixedRows;
  end;
end;

procedure SetGridFixedCols(aGrid: TStringGrid; aFixedCols: Integer);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).FixedCols := aFixedCols;
  end else begin
    aGrid.FixedCols := aFixedCols;
  end;
end;

procedure SetGridDefaultRowHeight(aGrid: TStringGrid; aHeight: Integer);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).DefaultRowHeight := aHeight;
  end else begin
    aGrid.DefaultRowHeight := aHeight;
  end;
end;

procedure SetGridCurrentRow(aGrid: TStringGrid; aRow: Integer);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).Row := aRow;
  end else begin
    aGrid.Row := aRow;
  end;
end;

procedure SetGridCurrentCol(aGrid: TStringGrid; aCol: Integer);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).Col := aCol;
  end else begin
    aGrid.Col := aCol;
  end;
end;

procedure SetGridTopRow(aGrid: TStringGrid; aTopRow: Integer);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).TopRow := aTopRow;
  end else begin
    aGrid.TopRow := aTopRow;
  end;
end;

procedure SetGridCellText(aGrid: TStringGrid; aCol, aRow: Integer; const aText: string);
begin
  if aGrid is TAdvStringGrid then
  begin
    TAdvStringGrid(aGrid).Cells[aCol, aRow] := aText;
  end else begin
    aGrid.Cells[aCol, aRow] := aText;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.StableGridQueriesReusePreparationAfterScroll(
  aUseTms, aRowSelect: Boolean);
const
  cTrials = 5;
var
  i: Integer;
  lAccess: IAccessibilityProviderChildAccess;
  lChild: IRawElementProviderSimple;
  lChildren: TArray<IRawElementProviderSimple>;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridSimple: IRawElementProviderSimple;
  lGridPattern: IGridProvider;
  lGridRoot: IRawElementProviderFragmentRoot;
  lItem: IRawElementProviderSimple;
  lCount: Integer;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lPattern: IUnknown;
  lProvider: IAccessibilityProviderNode;
  lRetained: IRawElementProviderFragment;
begin
  lForm := TForm.Create(nil);
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  try
    if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 190, 128);
    SetGridRowCount(lGrid, 80);
    SetGridColCount(lGrid, 8);
    SetGridDefaultRowHeight(lGrid, 20);
    lGrid.DefaultColWidth := 44;
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    SetGridCurrentRow(lGrid, 3);
    SetGridCurrentCol(lGrid, 2);
    SetGridCellText(lGrid, 2, 3, 'Retained cell');
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    if aUseTms then
    begin
      lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    end else begin
      lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    end;
    lGridSimple := DirectChildProvider(lProvider.RawElementProvider, 0, 'Grid provider');
    Assert.IsTrue(Supports(lGridSimple, IRawElementProviderFragmentRoot, lGridRoot));
    Assert.IsTrue(Supports(lGridSimple, IAccessibilityProviderChildAccess, lAccess));
    Assert.AreEqual(S_OK, lGridSimple.GetPatternProvider(UIA_GridPatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridRoot.GetFocus(lRetained));
    Assert.IsNotNull(lRetained);

    SetGridTopRow(lGrid, 2);
    Assert.AreEqual<Integer>(2, lGrid.TopRow);
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    for i := 1 to cTrials do
    begin
      Assert.AreEqual(S_OK, lGridRoot.GetFocus(lFocus));
      Assert.IsTrue(lFocus = lRetained, 'The selected item stayed in both viewports.');
      if not aRowSelect then
      begin
        Assert.AreEqual(S_OK, lGridPattern.GetItem(3, 2, lItem));
        Assert.IsTrue(lItem = SimpleProvider(lRetained), 'Grid lookup and focus resolve the same retained cell.');
      end;
    end;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    if aUseTms then
    begin
      Assert.AreEqual(1, lMetrics.TmsAdvStringGridRefreshCount, 'One TMS cell preparation after scrolling.');
    end else if aRowSelect then
    begin
      Assert.AreEqual(1, lMetrics.StringGridRowRefreshCount, 'One VCL row preparation after scrolling.');
    end else begin
      Assert.AreEqual(1, lMetrics.StringGridRefreshCount, 'One VCL cell preparation after scrolling.');
    end;
    Assert.AreEqual(S_OK, lAccess.DirectChildCount(lCount));
    Assert.IsTrue((lCount > 0) and (lCount < 65), 'Prepared children must remain viewport-bounded.');
    SetLength(lChildren, lCount);
    for i := 0 to Pred(lCount) do
    begin
      Assert.AreEqual(S_OK, lAccess.DirectChildAt(i, lChild));
      lChildren[i] := lChild;
    end;
    Assert.AreEqual(S_OK, lAccess.DirectChildCount(lCount));
    Assert.AreEqual<Integer>(Length(lChildren), lCount);
    for i := 0 to Pred(lCount) do
    begin
      Assert.AreEqual(S_OK, lAccess.DirectChildAt(i, lChild));
      Assert.IsTrue(lChildren[i] = lChild, 'A stable viewport preserves child identity and traversal order.');
    end;
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
  end;
end;

function ReadPreparedGridTick: UInt64;
begin
  Result := gPreparedGridTick;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.GridDirectChildrenMatchFreshProviderAfterMutation(
  aMode, aMutation: Integer);
var
  i: Integer;
  lForm: TForm;
  lFreshRoot: IAccessibilityProviderNode;
  lGrid: TStringGrid;
  lReused: IRawElementProviderSimple;
  lFresh: IRawElementProviderSimple;
  lRoot: IAccessibilityProviderNode;
  lTms: TAdvStringGrid;
  lBefore: string;
  lAfter: string;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lPreviousClock: TAccessibilityGridClock;

  function BuildGrid(out aRoot: IAccessibilityProviderNode): IRawElementProviderSimple;
  begin
    if lTms <> nil then
    begin
      aRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    end else begin
      aRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    end;
    Result := DirectChildProvider(aRoot.RawElementProvider, 0, 'Grid provider');
  end;

  function ChildKey(const aChild: IRawElementProviderSimple): string;
  var
    lFragment: IRawElementProviderFragment;
    lId: PSafeArray;
    lIdIndex: Integer;
    lRow: Integer;
    lCol: Integer;
    lName: OleVariant;
    lType: OleVariant;
    lBounds: UiaRect;
  begin
    if aChild = nil then
    begin
      Exit('');
    end;
    Assert.IsTrue(Supports(aChild, IRawElementProviderFragment, lFragment));
    Assert.AreEqual(S_OK, lFragment.GetRuntimeId(lId));
    Assert.IsNotNull(lId);
    try
      lIdIndex := 2;
      Assert.AreEqual(S_OK, SafeArrayGetElement(lId, lIdIndex, lRow));
      lIdIndex := 3;
      Assert.AreEqual(S_OK, SafeArrayGetElement(lId, lIdIndex, lCol));
      Assert.AreEqual(S_OK, aChild.GetPropertyValue(UIA_ControlTypePropertyId, lType));
      Assert.AreEqual(S_OK, aChild.GetPropertyValue(UIA_NamePropertyId, lName));
      Assert.AreEqual(S_OK, lFragment.Get_BoundingRectangle(lBounds));
      Result := Format('%d:%d.%d %s %g,%g,%g,%g', [Integer(lType), lRow, lCol, VarToStr(lName),
        lBounds.Left, lBounds.Top, lBounds.Width, lBounds.Height]);
    finally
      SafeArrayDestroy(lId);
    end;
  end;

  function ChildSet(const aProvider: IRawElementProviderSimple; aNavigate: Boolean = False): string;
  var
    i: Integer;
    lAccess: IAccessibilityProviderChildAccess;
    lChild: IRawElementProviderSimple;
    lCount: Integer;
    lNode, lNext: IRawElementProviderFragment;
    lKeys: TStringList;
  begin
    lKeys := TStringList.Create;
    try
      lKeys.Sorted := True;
      lKeys.Duplicates := dupError;
      if aNavigate then
      begin
        Assert.IsTrue(Supports(aProvider, IRawElementProviderFragment, lNode));
        Assert.AreEqual(S_OK, lNode.Navigate(NavigateDirection_FirstChild, lNext));
        lNode := lNext;
        while lNode <> nil do
        begin
          lKeys.Add(ChildKey(lNode as IRawElementProviderSimple));
          Assert.IsTrue(lKeys.Count < 1000, 'Unexpected grid navigation cycle');
          Assert.AreEqual(S_OK, lNode.Navigate(NavigateDirection_NextSibling, lNext));
          lNode := lNext;
        end;
      end else begin
        Assert.IsTrue(Supports(aProvider, IAccessibilityProviderChildAccess, lAccess));
        Assert.AreEqual(S_OK, lAccess.DirectChildCount(lCount));
        for i := 0 to Pred(lCount) do
        begin
          Assert.AreEqual(S_OK, lAccess.DirectChildAt(i, lChild));
          lKeys.Add(ChildKey(lChild));
        end;
      end;
      Result := lKeys.CommaText;
    finally
      lKeys.Free;
    end;
  end;

  function FocusKey(const aProvider: IRawElementProviderSimple): string;
  var
    lGridRoot: IRawElementProviderFragmentRoot;
    lFocused: IRawElementProviderFragment;
  begin
    Assert.IsTrue(Supports(aProvider, IRawElementProviderFragmentRoot, lGridRoot));
    Assert.AreEqual(S_OK, lGridRoot.GetFocus(lFocused));
    Result := ChildKey(lFocused as IRawElementProviderSimple);
  end;

  function ItemKey(const aProvider: IRawElementProviderSimple): string;
  var
    lPattern: IGridProvider;
    lItem: IRawElementProviderSimple;
  begin
    Assert.IsTrue(Supports(aProvider, IGridProvider, lPattern));
    Assert.AreEqual(S_OK, lPattern.GetItem(lGrid.Row, lGrid.Col, lItem));
    Assert.IsNotNull(lItem);
    Result := ChildKey(lItem);
  end;

begin
  lForm := TForm.CreateNew(nil);
  gPreparedGridTick := 1000;
  lPreviousClock := TAccessibilityGridPreparationWatch.SetClockForTests(ReadPreparedGridTick);
  try
    lTms := nil;
    if aMode = 2 then
    begin
      lTms := TAdvStringGrid.Create(lForm);
      lGrid := lTms;
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 190, 128);
    SetGridRowCount(lGrid, 80);
    SetGridColCount(lGrid, 8);
    SetGridDefaultRowHeight(lGrid, 20);
    lGrid.DefaultColWidth := 44;
    lGrid.ColWidths[4] := 100;
    lGrid.RowHeights[5] := 60;
    if aMode = 1 then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    for i := 1 to Pred(lGrid.RowCount) do
    begin
      SetGridCellText(lGrid, 1, i, IntToStr(lGrid.RowCount - i));
      SetGridCellText(lGrid, 2, i, 'group ' + IntToStr(i mod 3));
    end;
    if (aMutation = 23) and Assigned(lTms) then
    begin
      lTms.HideRow(2);
    end else if (aMutation = 24) and Assigned(lTms) then
    begin
      lTms.MergeCells(1, 1, 2, 2);
    end;
    SetGridCurrentCol(lGrid, 3);
    SetGridCurrentRow(lGrid, 3);
    lForm.Show;
    lGrid.SetFocus;
    if aMutation = 6 then
    begin
      SetGridCurrentRow(lGrid, 4);
      SetGridTopRow(lGrid, 4);
    end else if aMutation = 7 then
    begin
      SetGridCurrentCol(lGrid, 4);
      lGrid.LeftCol := 4;
    end else if (aMutation = 12) and (lTms <> nil) then
    begin
      lGrid.GridLineWidth := 5;
    end;
    Application.ProcessMessages;
    lReused := BuildGrid(lRoot);
    lBefore := ChildSet(lReused);
    Assert.IsNotEmpty(lBefore);
    Assert.IsNotEmpty(FocusKey(lReused));
    Assert.IsNotEmpty(ItemKey(lReused));

    case aMutation of
      0: SetGridTopRow(lGrid, 3);
      1: lGrid.LeftCol := 3;
      2: lGrid.Height := 88;
      3: lGrid.Width := 130;
      4: SetGridRowCount(lGrid, 4);
      5: SetGridColCount(lGrid, 2);
      6: SetGridFixedRows(lGrid, 2);
      7: SetGridFixedCols(lGrid, 2);
      8: lGrid.RowHeights[2] := 27;
      9: lGrid.ColWidths[2] := 140;
      10: lGrid.RowHeights[2] := -1;
      11: lGrid.ColWidths[2] := -1;
      12:
        if lTms = nil then
        begin
          lGrid.Options := (lGrid.Options + [goRowSelect]) - (lGrid.Options * [goRowSelect]);
        end else begin
          lGrid.Options := lGrid.Options - [goHorzLine, goFixedHorzLine];
        end;
      13: lGrid.GridLineWidth := 5;
      14: SetGridCellText(lGrid, 2, 0, 'Declared header');
      15:
        begin
          // Model a grid whose host sizes rows from the font.
          lGrid.Font.Size := lGrid.Font.Size + 4;
          SetGridDefaultRowHeight(lGrid, lGrid.Canvas.TextHeight('W') * 2);
        end;
      16: lGrid.ScaleForPPI(lGrid.CurrentPPI * 2);
      17: lTms.MergeCells(1, 1, 2, 2);
      18: lTms.HideRow(2);
      19: lTms.HideColumn(2);
      20: lTms.Group(2);
      21:
        begin
          lTms.Filter.Add(2, 'group 1');
          lTms.FilterActive := True;
        end;
      22: lTms.Sort(1);
      23:
        begin
          lTms.UnHideRow(2);
          lTms.HideRow(3);
        end;
      24: lTms.SplitCells(1, 1);
    end;

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lAfter := ChildSet(lReused);
      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      if (aMutation = 17) or (aMutation = 24) then
      begin
        Assert.AreEqual(1, lMetrics.TmsAdvStringGridRefreshCount,
          'A viewport-local merge or split must trigger one preparation across all direct reads.');
      end;
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
    lFresh := BuildGrid(lFreshRoot);
    Assert.AreEqual(ChildSet(lFresh), lAfter, 'The next direct read must expose the same child set as a fresh grid.');
    Assert.AreNotEqual(lBefore, lAfter, 'This fixture must change the realized children, their names or bounds.');
    Assert.AreEqual(ChildSet(lFresh, True), ChildSet(lReused, True), 'Child navigation changed.');
    Assert.AreEqual(FocusKey(lFresh), FocusKey(lReused), 'GetFocus changed.');
    Assert.AreEqual(ItemKey(lFresh), ItemKey(lReused), 'GetItem changed.');
  finally
    TAccessibilityGridPreparationWatch.SetClockForTests(lPreviousClock);
    lForm.Free;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.GridPreparationDetectsSilentChanges(aMode: Integer);
const
  cHiddenRunEnd = 698;
  cRevealedRow = 350;
var
  lForm: TForm;
  lGrid: TStringGrid;
  lTms: TAdvStringGrid;
  lRoot, lFreshRoot: IAccessibilityProviderNode;
  lGridAccess, lFreshAccess: IAccessibilityProviderChildAccess;
  lChild: IRawElementProviderSimple;
  lPreviousClock: TAccessibilityGridClock;
  lInitial, lActual, lExpected, i: Integer;

  function BuildGrid(out aRoot: IAccessibilityProviderNode): IAccessibilityProviderChildAccess;
  begin
    if lTms <> nil then
    begin
      aRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    end else begin
      aRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    end;
    Assert.IsTrue(Supports(DirectChildProvider(aRoot.RawElementProvider, 0, 'Grid'),
      IAccessibilityProviderChildAccess, Result));
  end;

  function RefreshCount: Integer;
  var
    lMetrics: TAccessibilityProviderHotspotMetrics;
  begin
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Result := lMetrics.StringGridRefreshCount + lMetrics.TmsAdvStringGridRefreshCount;
  end;

begin
  lForm := TForm.CreateNew(nil);
  gPreparedGridTick := 1000;
  lPreviousClock := TAccessibilityGridPreparationWatch.SetClockForTests(ReadPreparedGridTick);
  try
    lTms := nil;
    if aMode = 1 then
    begin
      lTms := TAdvStringGrid.Create(lForm);
      lGrid := lTms;
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lForm.SetBounds(100, 100, 420, 360);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 190, 128);
    SetGridColCount(lGrid, 8);
    SetGridRowCount(lGrid, 80);
    SetGridDefaultRowHeight(lGrid, 20);
    lGrid.DefaultColWidth := 44;
    if Assigned(lTms) then
    begin
      lTms.HideColumn(7);
    end else if aMode = 2 then
    begin
      lGrid.Height := 180;
      SetGridRowCount(lGrid, cHiddenRunEnd + 2);
      lGrid.DisableAlign;
      try
        for i := 4 to cHiddenRunEnd do
        begin
          lGrid.RowHeights[i] := -1;
        end;
      finally
        lGrid.EnableAlign;
      end;
    end;
    lForm.Show;
    ShowWindow(lForm.Handle, SW_SHOWNOACTIVATE);
    ShowWindow(lGrid.Handle, SW_SHOWNA);
    Application.ProcessMessages;
    UpdateWindow(lGrid.Handle);
    Assert.IsTrue(IsWindowVisible(lGrid.Handle));
    Assert.IsFalse(GetUpdateRect(lGrid.Handle, nil, False));
    lGridAccess := BuildGrid(lRoot);
    Assert.AreEqual(S_OK, lGridAccess.DirectChildCount(lInitial));
    Assert.IsTrue(lInitial > 0);

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    for i := 1 to 4 do
    begin
      Assert.AreEqual(S_OK, lGridAccess.DirectChildAt(0, lChild));
    end;
    Assert.AreEqual(0, RefreshCount, 'Stable child reads inside the validity window');

    if Assigned(lTms) then
    begin
      lTms.SearchFooter.Visible := True;
    end else begin
      lGrid.DisableAlign;
      try
        if aMode = 2 then
        begin
          lGrid.RowHeights[cRevealedRow] := 20;
        end else begin
          lGrid.RowHeights[1] := 100;
        end;
      finally
        lGrid.EnableAlign;
      end;
    end;
    if aMode = 2 then
    begin
      Inc(gPreparedGridTick, 99);
      Assert.AreEqual(S_OK, lGridAccess.DirectChildCount(lActual));
      Assert.AreEqual(lInitial, lActual, 'Silent hidden-run change may reuse the snapshot at 99 ms');
      Assert.AreEqual(0, RefreshCount);
      Inc(gPreparedGridTick);
    end;
    Assert.AreEqual(S_OK, lGridAccess.DirectChildCount(lActual));
    Assert.AreNotEqual(lInitial, lActual, 'The mutation must change the realized children');
    Assert.AreEqual(1, RefreshCount, 'The detected or expired snapshot must rebuild once');
    lFreshAccess := BuildGrid(lFreshRoot);
    Assert.AreEqual(S_OK, lFreshAccess.DirectChildCount(lExpected));
    Assert.AreEqual(lExpected, lActual);
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    for i := 1 to 4 do
    begin
      Assert.AreEqual(S_OK, lGridAccess.DirectChildAt(0, lChild));
    end;
    Assert.AreEqual(0, RefreshCount, 'Rebuilt snapshot stays reusable inside the new window');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    TAccessibilityGridPreparationWatch.SetClockForTests(lPreviousClock);
    lChild := nil;
    lGridAccess := nil;
    lFreshAccess := nil;
    lRoot := nil;
    lFreshRoot := nil;
    lForm.Free;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.GridDirectChildValidationStaysIndependentOfTotalRows(
  aMode: Integer);
const
  cIterations = 20000;
  cSamples = 5;
var
  lAccess: IAccessibilityProviderChildAccess;
  lChild: IRawElementProviderSimple;
  lCount: Integer;
  lForm: TForm;
  lGrid: TStringGrid;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lRoot: IAccessibilityProviderNode;
  i: Integer;

  procedure Measure(aRows: Integer);
  var
    lElapsed: Int64;
    lExpected: IRawElementProviderSimple;
    lReads: Integer;
    lTimer: TStopwatch;
    lValid: Boolean;
  begin
    SetGridRowCount(lGrid, aRows);
    SetGridTopRow(lGrid, aRows - 15);
    Assert.AreEqual(Integer(aRows - 15), lGrid.TopRow);
    Assert.AreEqual(S_OK, lAccess.DirectChildCount(lCount));
    Assert.IsTrue(lCount > 20);
    Assert.AreEqual(S_OK, lAccess.DirectChildAt(20, lExpected));
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lValid := True;
    lReads := 0;
    lTimer := TStopwatch.StartNew;
    while lReads < cIterations do
    begin
      if (lAccess.DirectChildAt(20, lChild) <> S_OK) or (lChild <> lExpected) then
      begin
        lValid := False;
        Break;
      end;
      Inc(lReads);
    end;
    lElapsed := lTimer.ElapsedTicks;
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lValid, 'Each independent read must return the same child of the stable viewport.');
    Assert.AreEqual(0, lMetrics.StringGridRefreshCount);
    Assert.AreEqual(0, lMetrics.StringGridRowRefreshCount);
    Assert.AreEqual(0, lMetrics.TmsAdvStringGridRefreshCount);
    System.Writeln(Format('GRID_FRESHNESS mode=%d rows=%d viewport=%d reads=%d ticks=%d frequency=%d',
      [aMode, aRows, lCount, lReads, lElapsed, TStopwatch.Frequency]));
  end;

begin
  lForm := TForm.CreateNew(nil);
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  try
    if aMode = 2 then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 190, 128);
    SetGridColCount(lGrid, 8);
    SetGridDefaultRowHeight(lGrid, 20);
    lGrid.DefaultColWidth := 44;
    if aMode = 1 then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    if aMode = 2 then
    begin
      lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm, TmsRegistry);
    end else begin
      lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    end;
    Assert.IsTrue(Supports(DirectChildProvider(lRoot.RawElementProvider, 0, 'Grid provider'),
      IAccessibilityProviderChildAccess, lAccess));
    for i := 1 to cSamples do
    begin
      if Odd(i) then
      begin
        Measure(200);
        Measure(20000);
      end else begin
        Measure(20000);
        Measure(200);
      end;
    end;
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.StringGridProviderHotspotMetricsCaptureRefresh;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseStringGridHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.StringGridRefreshCount);
    Assert.IsTrue(lMetrics.StringGridCellProbeCount <= 24,
      Format('StringGrid cell probe count was %d; expected visible-range refresh instead of full 12x80 scan.',
      [lMetrics.StringGridCellProbeCount]));
    Assert.AreEqual(0, lMetrics.StringGridRefreshScratchListAllocationCount,
      'StringGrid refresh should not allocate scratch row/column lists on the speech-navigation path.');
    Assert.IsTrue(lMetrics.ActiveVisibleTreeProbeCount <= 2,
      Format('StringGrid refresh checked active visibility %d times; expected one refresh-level check plus snapshot remember.',
      [lMetrics.ActiveVisibleTreeProbeCount]));
    Assert.IsTrue(lMetrics.StringGridCellProviderCreatedCount > 0, 'StringGrid cell provider creation was not captured.');
    Assert.IsTrue(lMetrics.StringGridRefreshLastElapsedTicks > 0,
      'StringGrid refresh elapsed ticks were not captured.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.StringGridCellBoundsReadsCellRectOnce;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseStringGridCellBoundsHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.StringGridCellBoundsBuildCount);
    Assert.AreEqual(1, lMetrics.StringGridCellBoundsCellProbeCount,
      Format('StringGrid cell bounds probed %d cells; expected one visible CellRect read.',
      [lMetrics.StringGridCellBoundsCellProbeCount]));
    Assert.IsTrue(lMetrics.StringGridCellBoundsLastElapsedTicks > 0,
      'StringGrid cell bounds elapsed ticks were not captured.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.StringGridSiblingNavigationReusesPreparedVisibleCells;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseStringGridSiblingNavigationHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.StringGridRefreshCount,
      'StringGrid next-sibling navigation should reuse the prepared visible cell snapshot.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.StringGridFocusQueryUsesPreparedVisibleCells;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseStringGridPreparedFocusHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(0, lMetrics.StringGridRefreshCount,
      'StringGrid focus queries should reuse the prepared visible-cell snapshot when it is still current.');
    Assert.AreEqual(0, lMetrics.StringGridCellProbeCount,
      'StringGrid focus queries should not reprobe visible cells when the focused cell is already prepared.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.StringGridRowSelectHotspotMetricsStayVisibleRangeBounded;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseStringGridRowSelectHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.StringGridRowRefreshCount);
    Assert.IsTrue(lMetrics.StringGridRowProbeCount <= 12,
      Format('StringGrid row-select refresh probed %d rows; expected visible-range refresh instead of full row scan.',
      [lMetrics.StringGridRowProbeCount]));
    Assert.AreEqual(0, lMetrics.StringGridRowRefreshScratchListAllocationCount,
      'StringGrid row-select refresh should not allocate scratch row lists on the speech-navigation path.');
    Assert.IsTrue(lMetrics.StringGridRowProviderCreatedCount > 0,
      'StringGrid row provider creation was not captured.');
    Assert.IsTrue(lMetrics.StringGridRowRefreshLastElapsedTicks > 0,
      'StringGrid row refresh elapsed ticks were not captured.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.StringGridRowTextUsesVisibleColumnsOnly;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseStringGridRowTextHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.StringGridRowTextBuildCount);
    Assert.IsTrue(lMetrics.StringGridRowTextCellProbeCount <= 8,
      Format('StringGrid row text probed %d cells; expected fixed plus visible columns only.',
      [lMetrics.StringGridRowTextCellProbeCount]));
    Assert.IsTrue(lMetrics.StringGridRowTextHeaderProbeCount <= lMetrics.StringGridRowTextCellProbeCount,
      'StringGrid row text header probes must stay within the visible cell probe count.');
    Assert.IsTrue(lMetrics.StringGridRowTextLastElapsedTicks > 0,
      'StringGrid row text elapsed ticks were not captured.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.StringGridRowBoundsUsesVisibleColumnsOnly;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseStringGridRowBoundsHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.StringGridRowBoundsBuildCount);
    Assert.IsTrue(lMetrics.StringGridRowBoundsCellProbeCount <= 8,
      Format('StringGrid row bounds probed %d cells; expected fixed plus visible columns only.',
      [lMetrics.StringGridRowBoundsCellProbeCount]));
    Assert.IsTrue(lMetrics.StringGridRowBoundsLastElapsedTicks > 0,
      'StringGrid row bounds elapsed ticks were not captured.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.TmsAdvStringGridProviderHotspotMetricsCaptureRefresh;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseTmsAdvStringGridHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.TmsAdvStringGridRefreshCount);
    Assert.IsTrue(lMetrics.TmsAdvStringGridCellProbeCount <= 24,
      Format('TMS AdvStringGrid cell probe count was %d; expected visible-range refresh instead of full 12x80 scan.',
      [lMetrics.TmsAdvStringGridCellProbeCount]));
    Assert.AreEqual(0, lMetrics.TmsAdvStringGridRefreshScratchListAllocationCount,
      'TMS AdvStringGrid refresh should not allocate scratch row/column lists on the speech-navigation path.');
    Assert.IsTrue(lMetrics.ActiveVisibleTreeProbeCount <= 2,
      Format('TMS AdvStringGrid refresh checked active visibility %d times; expected one refresh-level check plus snapshot remember.',
      [lMetrics.ActiveVisibleTreeProbeCount]));
    Assert.IsTrue(lMetrics.TmsAdvStringGridCellProviderCreatedCount > 0,
      'TMS AdvStringGrid cell provider creation was not captured.');
    Assert.IsTrue(lMetrics.TmsAdvStringGridRefreshLastElapsedTicks > 0,
      'TMS AdvStringGrid refresh elapsed ticks were not captured.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.TmsAdvStringGridDirectChildEnumerationRefreshesVisibleCellsOnce;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseTmsAdvStringGridDirectChildEnumerationHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.IsTrue(lMetrics.TmsAdvStringGridRefreshCount <= 1,
      Format('TMS AdvStringGrid direct-child enumeration refreshed visible cells %d times; expected at most one refresh.',
      [lMetrics.TmsAdvStringGridRefreshCount]));
    Assert.IsTrue(lMetrics.TmsAdvStringGridCellProbeCount <= 24,
      Format('TMS AdvStringGrid direct-child enumeration probed %d cells; expected one visible-range refresh.',
      [lMetrics.TmsAdvStringGridCellProbeCount]));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.TmsAdvStringGridFocusQueryUsesPreparedVisibleCells;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseTmsAdvStringGridPreparedFocusHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(0, lMetrics.TmsAdvStringGridRefreshCount,
      'TMS AdvStringGrid focus queries should reuse the prepared visible-cell snapshot when it is still current.');
    Assert.AreEqual(0, lMetrics.TmsAdvStringGridCellProbeCount,
      'TMS AdvStringGrid focus queries should not reprobe visible cells when the focused cell is already prepared.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityProviderHotspotPerformanceTests.TmsAdvStringGridSiblingNavigationReusesPreparedVisibleCells;
var
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    ExerciseTmsAdvStringGridSiblingNavigationHotspotProvider;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(1, lMetrics.TmsAdvStringGridRefreshCount,
      'TMS AdvStringGrid next-sibling navigation should reuse the prepared visible cell snapshot.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAccessibilityListBoxPerformanceTests.CheckListBoxFragmentsExposeLiveStateOutsideNativeNavigation;
const
  cStates: array[0..2] of ToggleState = (ToggleState_Off, ToggleState_On, ToggleState_Indeterminate);
  cMsaaStates: array[0..2] of Integer = (0, STATE_SYSTEM_CHECKED, STATE_SYSTEM_MIXED);
var
  i: Integer;
  lAccessible: IAccessible;
  lChildAccess: IAccessibilityProviderChildAccess;
  lForm: TForm;
  lItem: IRawElementProviderSimple;
  lList: TCheckListBox;
  lListProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lPattern: IUnknown;
  lRoot: IAccessibilityProviderNode;
  lState: ToggleState;
  lToggle: IToggleProvider;
  lValue: OleVariant;
begin
  lForm := TForm.Create(nil);
  try
    lList := TCheckListBox.Create(lForm);
    lList.Parent := lForm;
    lList.Align := alClient;
    lList.AllowGrayed := True;
    lList.Items.Add('Unchecked');
    lList.Items.Add('Checked');
    lList.Items.Add('Grayed');
    lList.Items.Add('Heading');
    lList.State[1] := cbChecked;
    lList.State[2] := cbGrayed;
    lList.Header[3] := True;
    lList.ItemIndex := 0;
    lForm.Show;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lList, lListProvider));
    Assert.IsTrue(Supports(lListProvider, IAccessibilityProviderChildAccess, lChildAccess));
    for i := Low(cStates) to High(cStates) do
    begin
      Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildAt(i, lItem));
      Assert.AreEqual<HRESULT>(S_OK, lItem.GetPatternProvider(UIA_TogglePatternId, lPattern));
      Assert.IsTrue(Supports(lPattern, IToggleProvider, lToggle), 'Checklist items expose their state as Toggle.');
      Assert.AreEqual<HRESULT>(S_OK, lToggle.Get_ToggleState(lState));
      Assert.AreEqual<Integer>(Integer(cStates[i]), Integer(lState));
      Assert.AreEqual<HRESULT>(S_OK, lItem.GetPropertyValue(UIA_ToggleToggleStatePropertyId, lValue));
      Assert.AreEqual<Integer>(Integer(cStates[i]), Integer(lValue));
      lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lItem);
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(CHILDID_SELF, lValue));
      Assert.AreEqual<Integer>(cMsaaStates[i], Integer(lValue) and (STATE_SYSTEM_CHECKED or STATE_SYSTEM_MIXED));
    end;

    lList.ItemEnabled[2] := False;
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTENABLED, lToggle.Toggle);
    Assert.AreEqual<Integer>(Ord(cbGrayed), Ord(lList.State[2]));
    lList.ItemEnabled[2] := True;
    Assert.AreEqual<HRESULT>(S_OK, lToggle.Toggle);
    Assert.AreEqual<Integer>(0, lList.ItemIndex, 'Toggling preserves the current selection.');
    Assert.AreEqual<Integer>(Ord(cbChecked), Ord(lList.State[2]));
    Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildAt(3, lItem));
    Assert.AreEqual<HRESULT>(S_OK, lItem.GetPatternProvider(UIA_TogglePatternId, lPattern));
    Assert.IsNull(lPattern, 'Checklist headers are not checkable items.');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.CheckListBoxSpacePublishesOnlyTheChangedFragmentState;
var
  lApi: IListBoxPerformanceTestUiaApi;
  lApiObject: TListBoxPerformanceTestUiaApi;
  lChildAccess: IAccessibilityProviderChildAccess;
  lDone: Boolean;
  lForm: TForm;
  lItem: IRawElementProviderSimple;
  lList: TCheckListBox;
  lListProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lPattern: IUnknown;
  lRoot: IRawElementProviderSimple;
  lToggle: IToggleProvider;
begin
  ResetManager;
  lApiObject := TListBoxPerformanceTestUiaApi.Create;
  lApi := lApiObject;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lList := TCheckListBox.Create(lForm);
    lList.Parent := lForm;
    lList.Align := alClient;
    lList.AllowGrayed := True;
    lList.Items.Add('First');
    lList.Items.Add('Second');
    lList.ItemIndex := 0;
    lForm.Show;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lList, lListProvider));
    Assert.IsTrue(Supports(lListProvider, IAccessibilityProviderChildAccess, lChildAccess));
    Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildAt(0, lItem));

    lList.Perform(WM_CHAR, Ord(' '), 0);
    Assert.AreEqual<Integer>(Ord(cbGrayed), Ord(lList.State[0]));
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_ToggleToggleStatePropertyId));
    Assert.IsTrue(lApiObject.fToggleChangeTarget = Pointer(lItem));
    Assert.AreEqual<Integer>(Integer(ToggleState_Off), lApiObject.fToggleOldState);
    Assert.AreEqual<Integer>(Integer(ToggleState_Indeterminate), lApiObject.fToggleNewState);
    lList.ItemEnabled[0] := False;
    lList.Perform(WM_CHAR, Ord(' '), 0);
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_ToggleToggleStatePropertyId));
    lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    Assert.AreEqual(1, lList.ItemIndex);
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_ToggleToggleStatePropertyId));

    lList.ItemEnabled[0] := True;
    Assert.AreEqual<HRESULT>(S_OK, lItem.GetPatternProvider(UIA_TogglePatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, IToggleProvider, lToggle));
    lApiObject.fAutomationEventCalls := 0;
    Assert.AreEqual<HRESULT>(S_OK, lToggle.Toggle);
    Assert.AreEqual(1, lList.ItemIndex);
    Assert.AreEqual(0, lApiObject.fAutomationEventCalls);
    Assert.AreEqual(2, lApi.PropertyChangedCalls(UIA_ToggleToggleStatePropertyId));
    Assert.IsTrue(lApiObject.fToggleChangeTarget = Pointer(lItem));
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.RecordCheckClick(aSender: TObject);
begin
  Inc(fCheckClickCount);
end;

procedure TAccessibilityListBoxPerformanceTests.RecordClick(aSender: TObject);
begin
  Inc(fClickCount);
end;

function CheckListItemAt(const aRoot: IAccessibilityProviderNode; aList: TCheckListBox;
  aIndex: Integer; out aItem: IRawElementProviderSimple): IToggleProvider;
var
  lAccess: IAccessibilityProviderChildAccess;
  lList: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lPattern: IUnknown;
begin
  Assert.IsTrue(Supports(aRoot, IAccessibilityVclProviderLookup, lLookup));
  Assert.IsTrue(lLookup.TryFindProviderForControl(aList, lList));
  Assert.IsTrue(Supports(lList, IAccessibilityProviderChildAccess, lAccess));
  Assert.AreEqual<HRESULT>(S_OK, lAccess.DirectChildAt(aIndex, aItem));
  Assert.AreEqual<HRESULT>(S_OK, aItem.GetPatternProvider(UIA_TogglePatternId, lPattern));
  Assert.IsTrue(Supports(lPattern, IToggleProvider, Result));
end;

procedure TAccessibilityListBoxPerformanceTests.CheckListTogglePreservesSelection(aMultiSelect,
  aExtendedSelect: Boolean);
var
  lCheckClicks, lClicks: Integer;
  lForm: TForm;
  lItem: IRawElementProviderSimple;
  lList: TCheckListBox;
  lRoot: IAccessibilityProviderNode;
  lToggle: IToggleProvider;
begin
  lForm := TForm.Create(nil);
  try
    lList := TCheckListBox.Create(lForm);
    lList.Parent := lForm;
    lList.Align := alClient;
    lList.MultiSelect := aMultiSelect;
    TChecklistTestAccess(lList).ExtendedSelect := aExtendedSelect;
    lList.AllowGrayed := True;
    lList.Items.Add('Current selection');
    lList.Items.Add('Check target');
    lList.ItemIndex := 0;
    lList.Selected[0] := True;
    lForm.Show;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lToggle := CheckListItemAt(lRoot, lList, 1, lItem);
    fCheckClickCount := 0;
    fClickCount := 0;
    lList.OnClickCheck := RecordCheckClick;
    lList.OnClick := RecordClick;

    Assert.AreEqual<HRESULT>(S_OK, lToggle.Toggle);
    lCheckClicks := fCheckClickCount;
    lClicks := fClickCount;
    Assert.AreEqual(1, lCheckClicks);
    Assert.AreEqual(0, lClicks);
    Assert.AreEqual(0, lList.ItemIndex);
    Assert.IsTrue(lList.Selected[0]);
    Assert.IsFalse(lList.Selected[1]);
    Assert.AreEqual(Ord(cbUnchecked), Ord(lList.State[0]));
    Assert.AreEqual(Ord(cbGrayed), Ord(lList.State[1]));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.CheckListItemEnabledAgreesWithToggle;
var
  lForm: TForm;
  lItem: IRawElementProviderSimple;
  lList: TCheckListBox;
  lPanel: TPanel;
  lRoot: IAccessibilityProviderNode;
  lToggle: IToggleProvider;

  procedure AssertDisabled;
  var
    lValue: OleVariant;
  begin
    Assert.AreEqual<HRESULT>(S_OK, lItem.GetPropertyValue(UIA_IsEnabledPropertyId, lValue));
    Assert.IsFalse(Boolean(lValue));
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTENABLED, lToggle.Toggle);
    Assert.AreEqual(Ord(cbUnchecked), Ord(lList.State[0]));
  end;

begin
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Align := alClient;
    lList := TCheckListBox.Create(lPanel);
    lList.Parent := lPanel;
    lList.Align := alClient;
    lList.Items.Add('Check target');
    lForm.Show;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lToggle := CheckListItemAt(lRoot, lList, 0, lItem);

    lPanel.Enabled := False;
    AssertDisabled;
    lPanel.Enabled := True;
    lList.Enabled := False;
    AssertDisabled;
    lList.Enabled := True;
    lList.ItemEnabled[0] := False;
    AssertDisabled;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.CheckListOldToggleCannotAddressAnotherItem(const aMutation: string);
var
  i: Integer;
  lForm: TForm;
  lItem, lNewItem: IRawElementProviderSimple;
  lList: TCheckListBox;
  lNewToggle, lToggle: IToggleProvider;
  lRoot: IAccessibilityProviderNode;
  lState: ToggleState;
begin
  lForm := TForm.Create(nil);
  try
    lList := TCheckListBox.Create(lForm);
    lList.Parent := lForm;
    lList.Align := alClient;
    lList.Items.Add('Zulu');
    lList.Items.Add('Duplicate');
    lList.Items.Add('Duplicate');
    lForm.Show;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lToggle := CheckListItemAt(lRoot, lList, 1, lItem);

    if aMutation = 'delete' then
    begin
      lList.Items.Delete(1);
    end else if aMutation = 'insert' then
    begin
      lList.Items.Insert(1, 'Duplicate');
    end else if aMutation = 'move' then
    begin
      lList.Items.Move(1, 0);
    end else if aMutation = 'clear' then
    begin
      lList.Items.Clear;
      lList.Items.Add('Zulu');
      lList.Items.Add('Duplicate');
      lList.Items.Add('Duplicate');
    end else begin
      lList.Sorted := True;
    end;

    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE, lToggle.Toggle);
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE, lToggle.Get_ToggleState(lState));
    lNewToggle := CheckListItemAt(lRoot, lList, 1, lNewItem);
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE, lToggle.Toggle);
    Assert.AreEqual<HRESULT>(S_OK, lNewToggle.Toggle);
    for i := 0 to Pred(lList.Items.Count) do
    begin
      Assert.AreEqual(i = 1, lList.Checked[i]);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.CheckListBoxRapidFocusMovementUsesNativeHwndSpeechPath;
var
  lLastNotificationProcessing: NotificationProcessing;
  lLastNotificationText: string;
  lMetrics: TAccessibilityListBoxFocusMetrics;
begin
  RunCheckListBoxFocusScenario(90, 8, lMetrics, lLastNotificationText, lLastNotificationProcessing);

  Assert.AreEqual(0, lMetrics.FocusMovementCount);
  Assert.AreEqual(0, lMetrics.AutomationEventCount,
    'Listbox rapid focus movement should not raise extra custom provider focus/selection events.');
  Assert.AreEqual(0, lMetrics.SelectionEventCount);
  Assert.AreEqual(0, lMetrics.GetFocusCount,
    'Listbox rapid focus movement should not query the custom item provider to speak the focused item.');
  Assert.AreEqual(0, lMetrics.EnsureItemProviderCount,
    'Native-HWND listbox movement should not prepare custom item providers.');
  Assert.AreEqual(0, lMetrics.ItemTextProbeCount,
    'Listbox rapid focus movement should not clean text through provider item probes.');
  Assert.AreEqual(0, lMetrics.NotificationCount,
    'Native-HWND listbox movement should let native accessibility speak items without duplicate framework notifications.');
  Assert.IsTrue(lMetrics.NativeHandlePublicationCheckCount <= 1,
    Format('Listbox rapid focus movement checked native-handle publication %d times; expected at most one cached check.',
    [lMetrics.NativeHandlePublicationCheckCount]));
  Assert.AreEqual(0, lMetrics.GridFocusProbeCount,
    'Native-HWND listbox movement should not enter the grid focus-change probe path.');
  Assert.AreEqual(0, lMetrics.ItemIndexProbeCount,
    'Native-HWND listbox movement should not probe framework selection state for speech.');
  Assert.AreEqual(NotificationProcessing_ImportantAll, lLastNotificationProcessing);
  Assert.AreEqual('', lLastNotificationText);
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxPreparationScalesWithVisibleRows;
var
  lLastNotificationProcessing: NotificationProcessing;
  lLastNotificationText: string;
  lMaxProbeCount: Integer;
  lMetrics: TAccessibilityListBoxFocusMetrics;
begin
  RunCheckListBoxFocusScenario(180, 1, lMetrics, lLastNotificationText, lLastNotificationProcessing, False);

  Assert.IsTrue(lMetrics.PrepareChildrenCount > 0, 'Listbox child preparation was not measured.');
  lMaxProbeCount := lMetrics.PrepareChildrenCount * 24;
  Assert.IsTrue(lMetrics.VisibleItemProbeCount <= lMaxProbeCount,
    Format('Listbox preparation inspected %d item rects; expected no more than %d for visible rows.',
    [lMetrics.VisibleItemProbeCount, lMaxProbeCount]));
end;

procedure TAccessibilityListBoxPerformanceTests.FixedHeightListBoxPreparationAvoidsItemRectProbes;
var
  lLastNotificationProcessing: NotificationProcessing;
  lLastNotificationText: string;
  lMetrics: TAccessibilityListBoxFocusMetrics;
begin
  RunCheckListBoxFocusScenario(180, 1, lMetrics, lLastNotificationText, lLastNotificationProcessing, False);

  Assert.IsTrue(lMetrics.PrepareChildrenCount > 0, 'Listbox child preparation was not measured.');
  Assert.IsTrue(lMetrics.EnsureItemProviderCount > 0, 'Listbox child preparation did not create visible providers.');
  Assert.AreEqual(0, lMetrics.VisibleItemProbeCount,
    'Fixed-height listbox preparation should derive visible item indexes from TopIndex/ItemHeight/ClientHeight ' +
    'instead of calling ItemRect for every visible row.');
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxPreparationInvalidatesWhenVisibleStateChanges;
var
  i: Integer;
  lForm: TForm;
  lItem: IRawElementProviderFragment;
  lListBox: TCheckListBox;
  lMetrics: TAccessibilityListBoxFocusMetrics;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragment;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableListBoxFocusMetrics;
  TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lListBox := TCheckListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to 179 do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lListBox.ItemIndex := 0;
    lListBox.HandleNeeded;
    lForm.ActiveControl := lListBox;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := lProvider.FragmentProvider;

    NavigateListBoxFirstChild(lRoot, lItem);
    NavigateListBoxFirstChild(lRoot, lItem);
    lListBox.TopIndex := 3;
    NavigateListBoxFirstChild(lRoot, lItem);
    lListBox.Height := lListBox.Height + 32;
    NavigateListBoxFirstChild(lRoot, lItem);
    lListBox.Items.Add('Client 0180');
    NavigateListBoxFirstChild(lRoot, lItem);
    lListBox.ItemIndex := 4;
    NavigateListBoxFirstChild(lRoot, lItem);

    lMetrics := TAccessibilityDiagnostics.ListBoxFocusMetrics;
    Assert.AreEqual(4, lMetrics.PrepareChildrenCount,
      'Listbox preparation should run once initially, skip unchanged/focus-only repeats, then run once per visible state change.');
    Assert.IsTrue(lMetrics.VisibleItemProbeCount <= 120,
      Format('Listbox invalidation probe count was %d; expected no more than one visible pass per changed state.',
      [lMetrics.VisibleItemProbeCount]));
  finally
    lForm.Free;
    ResetManager;
    TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxRepeatedNavigationDoesNotRequeryWindowItemHeight;
var
  i: Integer;
  lForm: TForm;
  lItem: IRawElementProviderFragment;
  lListBox: TItemHeightProbeCheckListBox;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragment;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lListBox := TItemHeightProbeCheckListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to 179 do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lListBox.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := lProvider.FragmentProvider;

    NavigateListBoxFirstChild(lRoot, lItem);
    lListBox.ItemHeightMessageCount := 0;
    for i := 1 to 8 do
    begin
      NavigateListBoxFirstChild(lRoot, lItem);
    end;

    Assert.AreEqual(0, lListBox.ItemHeightMessageCount,
      'Repeated unchanged listbox navigation should use cached VCL state, not LB_GETITEMHEIGHT messages.');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxNextSiblingNavigationValidatesWindowStateEveryCall;
var
  i: Integer;
  lCurrent: IRawElementProviderFragment;
  lForm: TForm;
  lListBox: TItemHeightProbeCheckListBox;
  lNext: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragment;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lListBox := TItemHeightProbeCheckListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to 179 do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lListBox.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := lProvider.FragmentProvider;

    NavigateListBoxFirstChild(lRoot, lCurrent);
    lListBox.ItemHeightMessageCount := 0;
    lListBox.TopIndexMessageCount := 0;
    for i := 1 to 4 do
    begin
      Assert.AreEqual(S_OK, lCurrent.Navigate(NavigateDirection_NextSibling, lNext));
      Assert.IsNotNull(lNext);
      lCurrent := lNext;
      Assert.AreEqual(i, lListBox.TopIndexMessageCount,
        'Each sibling call must perform exactly one TopIndex validation.');
    end;

    Assert.AreEqual(4, lListBox.TopIndexMessageCount,
      'Each sibling call must validate TopIndex because a traversal can be paused and resumed after scrolling.');
    Assert.AreEqual(0, lListBox.ItemHeightMessageCount,
      'A fixed-height sibling chain should reuse the prepared item height.');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxRepeatedNavigationPreparationIsIdempotent;
var
  lMaxEnsureCount: Integer;
  lMaxProbeCount: Integer;
  lMetrics: TAccessibilityListBoxFocusMetrics;
begin
  RunCheckListBoxFocusScenario(180, lMetrics);

  lMaxProbeCount := 24;
  lMaxEnsureCount := 26;
  Assert.IsTrue(lMetrics.PrepareChildrenCount <= 2,
    Format('Listbox repeated unchanged navigation prepared children %d times; expected at most 2 real passes.',
    [lMetrics.PrepareChildrenCount]));
  Assert.IsTrue(lMetrics.VisibleItemProbeCount <= lMaxProbeCount,
    Format('Listbox repeated unchanged navigation inspected %d item rects; expected no more than %d.',
    [lMetrics.VisibleItemProbeCount, lMaxProbeCount]));
  Assert.IsTrue(lMetrics.EnsureItemProviderCount <= lMaxEnsureCount,
    Format('Listbox repeated unchanged navigation ensured %d item providers; expected no more than %d.',
    [lMetrics.EnsureItemProviderCount, lMaxEnsureCount]));
end;

procedure TAccessibilityListBoxPerformanceTests.FixedHeightListBoxItemBoundsAvoidItemRectMessage;
var
  i: Integer;
  lBounds: UiaRect;
  lForm: TForm;
  lItem: IRawElementProviderFragment;
  lListBox: TItemHeightProbeCheckListBox;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lListBox := TItemHeightProbeCheckListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to 179 do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lListBox.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);

    NavigateListBoxFirstChild(lProvider.FragmentProvider, lItem);
    Assert.IsNotNull(lItem, 'Prepared listbox item provider was not returned.');
    lListBox.ItemHeightMessageCount := 0;
    lListBox.ItemRectMessageCount := 0;

    Assert.AreEqual(S_OK, lItem.Get_BoundingRectangle(lBounds));
    Assert.IsTrue(lBounds.Width > 0, 'Listbox item bounds were not returned.');
    Assert.AreEqual(0, lListBox.ItemHeightMessageCount,
      'Prepared fixed-height listbox item bounds should reuse the cached item height.');
    Assert.AreEqual(0, lListBox.ItemRectMessageCount,
      'Fixed-height listbox item bounds should derive the item rectangle without LB_GETITEMRECT.');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxCachedFocusProviderAvoidsTextCleanup;
var
  i: Integer;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lItem: IRawElementProviderFragment;
  lListBox: TCheckListBox;
  lMetrics: TAccessibilityListBoxFocusMetrics;
  lProvider: IAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableListBoxFocusMetrics;
  TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lListBox := TCheckListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to 29 do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lListBox.ItemIndex := 0;
    lListBox.HandleNeeded;
    lForm.ActiveControl := lListBox;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := FragmentRoot(lProvider);

    NavigateListBoxFirstChild(lProvider.FragmentProvider, lItem);
    TAccessibilityDiagnostics.ResetListBoxFocusMetrics;

    Assert.AreEqual(S_OK, lRoot.GetFocus(lFocus));
    Assert.IsNotNull(lFocus, 'Cached focused listbox item provider was not returned.');

    lMetrics := TAccessibilityDiagnostics.ListBoxFocusMetrics;
    Assert.AreEqual(1, lMetrics.GetFocusCount);
    Assert.AreEqual(1, lMetrics.EnsureItemProviderCount);
    Assert.AreEqual(0, lMetrics.CreatedItemProviderCount);
    Assert.AreEqual(0, lMetrics.ItemTextProbeCount,
      'Cached focused listbox item provider should return without re-cleaning item text.');
  finally
    lForm.Free;
    ResetManager;
    TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxPreparedItemNameUsesCachedText;
var
  i: Integer;
  lForm: TForm;
  lItem: IRawElementProviderFragment;
  lListBox: TCheckListBox;
  lMetrics: TAccessibilityListBoxFocusMetrics;
  lProvider: IAccessibilityProviderNode;
  lSimple: IRawElementProviderSimple;
  lValue: OleVariant;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableListBoxFocusMetrics;
  TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 240);
    lListBox := TCheckListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(16, 16, 280, 140);
    for i := 0 to 29 do
    begin
      lListBox.Items.Add(Format('Client %.4d', [i]));
    end;
    lListBox.ItemIndex := 0;
    lListBox.HandleNeeded;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);

    NavigateListBoxFirstChild(lProvider.FragmentProvider, lItem);
    Assert.IsNotNull(lItem, 'Prepared listbox item provider was not returned.');
    lSimple := SimpleProvider(lItem);
    TAccessibilityDiagnostics.ResetListBoxFocusMetrics;

    Assert.AreEqual(S_OK, lSimple.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual('Client 0000', string(lValue));
    Assert.AreEqual(S_OK, lSimple.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual('Client 0000', string(lValue));

    lMetrics := TAccessibilityDiagnostics.ListBoxFocusMetrics;
    Assert.AreEqual(0, lMetrics.ItemTextProbeCount,
      'Prepared item name queries should reuse the cleaned listbox item text.');
  finally
    lForm.Free;
    ResetManager;
    TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
  end;
end;

procedure AddListNavigationIdleWitnesses(aForm: TForm; out aEdit: TEdit; out aLabel: TLabel; out aGrid: TStringGrid);
begin
  aEdit := TEdit.Create(aForm);
  aEdit.Parent := aForm;
  aEdit.SetBounds(70, 8, 120, 24);
  aLabel := TLabel.Create(aForm);
  aLabel.Parent := aForm;
  aLabel.SetBounds(8, 8, 56, 24);
  aLabel.Caption := 'Search';
  aLabel.FocusControl := aEdit;
  aGrid := TStringGrid.Create(aForm);
  aGrid.Parent := aForm;
  aGrid.SetBounds(8, 40, 200, 100);
  aGrid.Cells[1, 1] := 'Cell';
  aGrid.HandleNeeded;
end;

procedure AssertNoNativeListIdleProbes;
var
  lProviderMetrics: TAccessibilityProviderHotspotMetrics;
  lScannerMetrics: TAccessibilityScannerMetrics;
begin
  lProviderMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
  lScannerMetrics := TAccessibilityDiagnostics.ScannerMetrics;
  Assert.IsTrue((lProviderMetrics.IdleProbeCounts[aipFormMarker] = 0) and
    (lProviderMetrics.IdleProbeCounts[aipLabelState] = 0) and
    (lProviderMetrics.IdleProbeCounts[aipPropertySnapshot] = 0) and
    (lProviderMetrics.IdleProbeCounts[aipGridName] = 0) and
    (lProviderMetrics.IdleProbeCounts[aipGridShape] = 0) and
    (lProviderMetrics.IdleProbeCounts[aipFormWalk] = 0) and
    (lScannerMetrics.SortedChildrenCallCount = 0) and (lScannerMetrics.RttiPropertyLookupCount = 0),
    Format('Native list key and idle work: marker visits=%d, label comparisons=%d, property snapshots=%d, ' +
      'grid names=%d, grid shapes=%d, form walks=%d, child enumerations=%d, RTTI lookups=%d. Expected zero.',
      [lProviderMetrics.IdleProbeCounts[aipFormMarker], lProviderMetrics.IdleProbeCounts[aipLabelState],
      lProviderMetrics.IdleProbeCounts[aipPropertySnapshot], lProviderMetrics.IdleProbeCounts[aipGridName],
      lProviderMetrics.IdleProbeCounts[aipGridShape], lProviderMetrics.IdleProbeCounts[aipFormWalk],
      lScannerMetrics.SortedChildrenCallCount, lScannerMetrics.RttiPropertyLookupCount]));
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxNativeHwndNavigationDoesNotUseFrameworkNotificationPath(
  aCheckListBox: Boolean; aLabelMode: Integer);
const
  cMsaaQueryCount = 100;
  cLabelCaption = 'Client accounts';
var
  i: Integer;
  lAccessible: IAccessible;
  lAccessibleHwnd: THandle;
  lApi: IListBoxPerformanceTestUiaApi;
  lChildCount: Integer;
  lCoInit: HRESULT;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lListBox: TCustomListBox;
  lMetrics: TAccessibilityListBoxFocusMetrics;
  lOtherForm: TForm;
  lProviderMetrics: TAccessibilityProviderHotspotMetrics;
  lRawProviderReturns: Integer;
  lRole: OleVariant;
  lName: WideString;
  lStopwatch: TStopwatch;
begin
  ResetManager;
  TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
  TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
  lCoInit := CoInitialize(nil);
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lOtherForm := nil;
  lForm := TForm.Create(nil);
  try
    lOtherForm := TForm.Create(nil);
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    AddListNavigationIdleWitnesses(lOtherForm, lEdit, lLabel, lGrid);
    if aCheckListBox then
    begin
      lListBox := TCheckListBox.Create(lForm);
    end else begin
      lListBox := TListBox.Create(lForm);
    end;
    lListBox.Parent := lForm;
    lListBox.Top := 150;
    if aLabelMode <> 0 then
    begin
      lLabel := TLabel.Create(lForm);
      lLabel.Parent := lForm;
      lLabel.Caption := cLabelCaption;
      lLabel.AutoSize := False;
      lLabel.SetBounds(lListBox.Left, lListBox.Top - lForm.ScaleValue(24),
        lForm.ScaleValue(100), lForm.ScaleValue(16));
      if aLabelMode = 1 then
      begin
        lLabel.FocusControl := lListBox;
      end;
    end;
    lListBox.Items.Add('Client 0001');
    lListBox.Items.Add('Client 0002');
    lListBox.Items.Add('Client 0003');
    lListBox.ItemIndex := 0;
    lListBox.HandleNeeded;
    lForm.ActiveControl := lListBox;

    TAccessibilityManager.Install(lForm);
    TAccessibilityManager.Install(lOtherForm);
    lRawProviderReturns := lApi.RawElementProviderReturns;
    lListBox.Perform(WM_GETOBJECT, 0, UiaRootObjectId);
    Assert.AreEqual(lRawProviderReturns, lApi.RawElementProviderReturns,
      'UiaRootObjectId must route to the native listbox window.');
    TAccessibilityDiagnostics.EnableListBoxFocusMetrics;
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lStopwatch := TStopwatch.StartNew;
    for i := 1 to cMsaaQueryCount do
    begin
      lAccessible := nil;
      Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lListBox.Handle, OBJID_CLIENT,
        IID_IAccessible, lAccessible));
      Assert.IsNotNull(lAccessible);
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accRole(CHILDID_SELF, lRole));
      Assert.AreEqual(ROLE_SYSTEM_LIST, Integer(lRole));
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChildCount(lChildCount));
      Assert.AreEqual(3, lChildCount);
      Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(lAccessible, lAccessibleHwnd));
      Assert.AreEqual<THandle>(lListBox.Handle, lAccessibleHwnd,
        'OBJID_CLIENT must return the native listbox accessible object.');
    end;
    lStopwatch.Stop;
    if aLabelMode <> 0 then
    begin
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
      Assert.AreEqual(cLabelCaption, string(lName), 'Native label naming must be active before navigation.');
    end;
    lMetrics := TAccessibilityDiagnostics.ListBoxFocusMetrics;
    lProviderMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.GetFocusCount, 'Native MSAA queries must not query framework list focus.');
    Assert.AreEqual(0, lMetrics.EnsureItemProviderCount,
      'Native MSAA queries must not prepare framework list items.');
    Assert.AreEqual(0, lProviderMetrics.ProviderGetPatternProviderCount,
      'Native MSAA queries must not query framework patterns.');
    Assert.AreEqual(0, lProviderMetrics.ProviderGetPropertyValueCount,
      'Native MSAA queries must not query framework properties.');
    Assert.AreEqual(0, lProviderMetrics.ProviderEventBatchCount,
      'Native MSAA queries must not publish framework event batches.');
    Assert.IsTrue(lMetrics.NativeHandlePublicationCheckCount <= 1,
      Format('Native MSAA queries checked handle publication %d times; expected at most one cached check.',
      [lMetrics.NativeHandlePublicationCheckCount]));
    Assert.IsTrue(lStopwatch.ElapsedMilliseconds < 2000,
      Format('%d native MSAA list queries took %d ms; expected less than 2000 ms.',
      [cMsaaQueryCount, lStopwatch.ElapsedMilliseconds]));

    TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
    lListBox.Perform(WM_KEYDOWN, VK_DOWN, 0);
    lMetrics := TAccessibilityDiagnostics.ListBoxFocusMetrics;
    Assert.IsFalse(lMetrics.Enabled);
    Assert.AreEqual(0, lMetrics.FocusMovementCount);

    TAccessibilityDiagnostics.EnableListBoxFocusMetrics;
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    TAccessibilityDiagnostics.EnableScannerMetrics;
    TAccessibilityDiagnostics.ResetScannerMetrics;
    lListBox.Perform(WM_KEYDOWN, VK_DOWN, 0);
    Assert.AreEqual(2, lListBox.ItemIndex, 'The native arrow key must move the selection.');
    Assert.IsTrue(Assigned(Application.OnIdle));
    lDone := True;
    Application.OnIdle(Application, lDone);
    lMetrics := TAccessibilityDiagnostics.ListBoxFocusMetrics;
    lProviderMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    Assert.IsTrue(lMetrics.Enabled);
    Assert.AreEqual(0, lMetrics.FocusMovementCount);
    Assert.AreEqual(Int64(0), lMetrics.LastElapsedTicks);
    Assert.AreEqual(0, lMetrics.NotificationCount,
      'Native-HWND listbox movement should not raise duplicate framework notifications.');
    Assert.AreEqual(0, lMetrics.AutomationEventCount,
      'Listbox focus movement should not raise extra custom provider events.');
    Assert.AreEqual(0, lMetrics.GetFocusCount, 'Listbox focus movement should not query provider focus.');
    Assert.AreEqual(0, lMetrics.EnsureItemProviderCount,
      'Listbox focus movement should not prepare item providers.');
    Assert.AreEqual(0, lProviderMetrics.ProviderGetPatternProviderCount,
      'Native-HWND listbox movement should not capture custom provider state.');
    Assert.AreEqual(0, lProviderMetrics.ProviderGetPropertyValueCount,
      'Native-HWND listbox movement should not query framework provider properties.');
    Assert.AreEqual(0, lProviderMetrics.ProviderEventBatchCount,
      'The following idle cycle should not traverse and synchronize the complete provider tree.');
    Assert.IsTrue(lMetrics.NativeHandlePublicationCheckCount <= 1,
      Format('Listbox focus movement checked native-handle publication %d times; expected at most one cached check.',
      [lMetrics.NativeHandlePublicationCheckCount]));
    AssertNoNativeListIdleProbes;
  finally
    TAccessibilityDiagnostics.DisableScannerMetrics;
    lOtherForm.Free;
    lForm.Free;
    ResetManager;
    TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure RunListMaintenanceIdle;
var
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
begin
  lDone := True;
  Application.OnIdle(Application, lDone);
end;

function TakeListMaintenanceTimer: TMsg;
const
  cWatchdogMs = 5000;
  cWatchdogId = $A194;
var
  lWatchdog: UIntPtr;
  lWindow: HWND;
begin
  lWindow := TAccessibilityManagerInternals.ListMaintenanceWindow;
  Assert.IsTrue(lWindow <> 0, 'Installation must create the maintenance window.');
  // Bound an HWND-filtered wait without consuming timers belonging to any other window.
  lWatchdog := SetTimer(lWindow, cWatchdogId, cWatchdogMs, nil);
  Assert.IsTrue(lWatchdog <> 0, 'Could not arm the list maintenance watchdog.');
  try
    Result := Default(TMsg);
    Assert.IsTrue(Integer(GetMessage(Result, lWindow, WM_TIMER, WM_TIMER)) > 0,
      'List maintenance did not receive a timer message.');
    Assert.IsTrue(Result.wParam <> lWatchdog, 'Native list navigation did not arm maintenance.');
  finally
    KillTimer(lWindow, lWatchdog); //PALOFF WARN44 the test watchdog is no longer needed
  end;
end;

procedure DispatchQueuedListMaintenance;
const
  cMaintenanceTimer = 1;
var
  lMessage: TMsg;
  lWindow: HWND;
begin
  lWindow := TAccessibilityManagerInternals.ListMaintenanceWindow;
  Assert.IsTrue(lWindow <> 0, 'Installation must create the maintenance window.');
  // A posted timer message lets the fixture choose when the timer is dispatched.
  // Real timer scheduling and starvation are covered by the existing timing-independent queue tests.
  Assert.IsTrue(PostMessage(lWindow, WM_TIMER, cMaintenanceTimer, 0));
  Assert.IsTrue(PeekMessage(lMessage, lWindow, WM_TIMER, WM_TIMER, PM_REMOVE));
  DispatchMessage(lMessage);
end;

function TakePostedListMaintenance(aList: TListBox; const aTimer: TMsg): TMsg;
const
  cMaintenanceMessage = WM_APP + 1;
var
  lSecondTimer: TMsg;
begin
  // Hold both timer messages to simulate starvation. A full additional interval puts the native selection
  // past the GetTickCount64 deadline even if the first timer became ready on an early clock tick.
  lSecondTimer := TakeListMaintenanceTimer;
  Assert.AreEqual<HWND>(aTimer.hwnd, lSecondTimer.hwnd);
  aList.Perform(WM_KEYDOWN, VK_UP, 0);
  Result := Default(TMsg);
  Assert.IsTrue(PeekMessage(Result, aTimer.hwnd, cMaintenanceMessage, cMaintenanceMessage, PM_REMOVE),
    'An overdue selection must queue maintenance even while WM_TIMER is starved.');
end;

function AddMaintenanceTestList(aForm: TForm): TListBox;
begin
  Result := TListBox.Create(aForm);
  Result.Parent := aForm;
  Result.Top := 150;
  Result.Items.Add('First');
  Result.Items.Add('Second');
  Result.HandleNeeded;
  Result.ItemIndex := 0;
  aForm.ActiveControl := Result;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxSilentChangesReconcileAfterProtectedIdle(
  aContinuous: Boolean);
var
  lApi: IListBoxPerformanceTestUiaApi;
  lCell: IRawElementProviderSimple;
  i: Integer;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridPattern: IGridProvider;
  lGridProvider: IRawElementProviderSimple;
  lLabel: TLabel;
  lLabelProvider: IRawElementProviderSimple;
  lList: TListBox;
  lLookup: IAccessibilityVclProviderLookup;
  lMessage: TMsg;
  lOtherLabel: TLabel;
  lOtherLabelProvider: IRawElementProviderSimple;
  lPattern: IUnknown;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
  lTimer: TMsg;
  lValue: OleVariant;
  lValueInterface: IUnknown;
begin
  ResetManager;
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    lOtherLabel := TLabel.Create(lForm);
    lOtherLabel.Parent := lForm;
    lOtherLabel.SetBounds(8, 260, 56, 24);
    lOtherLabel.Caption := 'Filter';
    lList := AddMaintenanceTestList(lForm);
    TAccessibilityManager.Install(lForm);

    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider));
    Assert.AreEqual<HRESULT>(S_OK, lGridProvider.GetPatternProvider(UIA_GridPatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual<HRESULT>(S_OK, lGridPattern.GetItem(1, 1, lCell));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lOtherLabel, lOtherLabelProvider));

    lLabel.FocusControl := nil;
    lOtherLabel.FocusControl := lEdit;
    lLabel.Hint := 'New help';
    lGrid.Cells[1, 1] := 'New cell';
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    TAccessibilityDiagnostics.EnableScannerMetrics;
    TAccessibilityDiagnostics.ResetScannerMetrics;
    for i := 1 to 5 do
    begin
      if Odd(i) then
      begin
        lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
      end else begin
        lList.Perform(WM_KEYDOWN, VK_UP, 0);
      end;
      Assert.AreEqual(i mod 2, lList.ItemIndex);
      RunListMaintenanceIdle;
      Assert.AreEqual(0, lApi.PropertyChangedCalls(UIA_LabeledByPropertyId), 'Relationship event during list idle.');
      Assert.AreEqual(0, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId), 'Hint event during list idle.');
      Assert.AreEqual(0, lApi.PropertyChangedCalls(UIA_NamePropertyId), 'Name event during list idle.');
      Assert.AreEqual(0, TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderEventBatchCount);
      AssertNoNativeListIdleProbes;
      if not aContinuous then
      begin
        Break;
      end;
    end;
    lTimer := TakeListMaintenanceTimer;
    if aContinuous then
    begin
      lMessage := TakePostedListMaintenance(lList, lTimer);
      RunListMaintenanceIdle;
      Assert.AreEqual(0, TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderEventBatchCount);
      AssertNoNativeListIdleProbes;
    end else begin
      lMessage := lTimer;
    end;
    Assert.AreEqual<HRESULT>(S_OK, lLabelProvider.GetPropertyValue(UIA_HelpTextPropertyId, lValue));
    Assert.AreEqual('New help', string(lValue), 'The direct HelpText query must still read the live hint.');
    Assert.AreEqual<HRESULT>(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual('New cell', string(lValue), 'The direct cell query must still read the live grid text.');

    DispatchMessage(lMessage);
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_LabeledByPropertyId), 'Silent relationship change must publish once.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId), 'Silent hint change must publish once.');
    Assert.AreEqual(2, lApi.PropertyChangedCalls(UIA_NamePropertyId), 'Input and cell names must each publish once.');
    Assert.AreEqual<HRESULT>(S_OK, lProvider.GetPropertyValue(UIA_LabeledByPropertyId, lValue));
    lValueInterface := IUnknown(lValue);
    Assert.IsTrue(lValueInterface = (lOtherLabelProvider as IUnknown), 'The relationship must resolve to the new label.');
    RunListMaintenanceIdle;
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_LabeledByPropertyId), 'A later idle must not republish the label.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId), 'A later idle must not republish the hint.');
    Assert.AreEqual(2, lApi.PropertyChangedCalls(UIA_NamePropertyId), 'A later idle must not republish either name.');
  finally
    TAccessibilityDiagnostics.DisableScannerMetrics;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

type
  TListMaintenanceCallbacks = class
  public
    fApi: IListBoxPerformanceTestUiaApi;
    fDispatchTimer: Boolean;
    fHelpTextEventsAfterNestedSelection: Integer;
    fHelpTextEventsDuringClick: Integer;
    fIdleCalls: Integer;
    fLabel: TLabel;
    fList: TListBox;
    fNestedList: TListBox;
    procedure ClickAndDetachOuterList(aSender: TObject);
    procedure ClickWithSilentWriteAfterNestedPump(aSender: TObject);
    procedure IdleWithSilentWrite(aSender: TObject; var aDone: Boolean);
    procedure UnhookedWindowWithNestedPump(var aMessage: TMessage);
    procedure ClickWithNestedLoop(aSender: TObject);
    procedure IdleWithSelection(aSender: TObject; var aDone: Boolean);
  end;

procedure TListMaintenanceCallbacks.ClickWithSilentWriteAfterNestedPump(aSender: TObject);
begin
  DispatchQueuedListMaintenance;
  fHelpTextEventsDuringClick := fApi.PropertyChangedCalls(UIA_HelpTextPropertyId);
  fLabel.Hint := 'Changed after timer returned to the handler';
end;

procedure TListMaintenanceCallbacks.IdleWithSilentWrite(aSender: TObject; var aDone: Boolean);
begin
  Inc(fIdleCalls);
  if fIdleCalls = 2 then
  begin
    fLabel.Hint := 'Changed by the chained idle handler';
  end;
end;

procedure TListMaintenanceCallbacks.UnhookedWindowWithNestedPump(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_APP then
  begin
    DispatchQueuedListMaintenance;
    RunListMaintenanceIdle;
    fHelpTextEventsDuringClick := fApi.PropertyChangedCalls(UIA_HelpTextPropertyId);
    fLabel.Hint := 'Changed after idle returned to the unhooked window';
    aMessage.Result := 0;
  end;
end;

procedure TListMaintenanceCallbacks.ClickAndDetachOuterList(aSender: TObject);
var
  lTimer: TMsg;
begin
  fNestedList.Perform(WM_KEYDOWN, VK_DOWN, 0);
  fList.Parent := nil;
  lTimer := TakeListMaintenanceTimer;
  DispatchMessage(lTimer);
end;

procedure TListMaintenanceCallbacks.ClickWithNestedLoop(aSender: TObject);
var
  lTimer: TMsg;
begin
  fLabel.Hint := 'Changed in the nested loop';
  if fNestedList <> nil then
  begin
    fNestedList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    RunListMaintenanceIdle;
    fHelpTextEventsAfterNestedSelection := fApi.PropertyChangedCalls(UIA_HelpTextPropertyId);
  end;
  if fDispatchTimer then
  begin
    lTimer := TakeListMaintenanceTimer;
    DispatchMessage(lTimer);
  end else begin
    RunListMaintenanceIdle;
  end;
  fHelpTextEventsDuringClick := fApi.PropertyChangedCalls(UIA_HelpTextPropertyId);
end;

procedure TListMaintenanceCallbacks.IdleWithSelection(aSender: TObject; var aDone: Boolean);
begin
  fLabel.Hint := 'Changed in application idle';
  fList.Perform(WM_KEYDOWN, VK_DOWN, 0);
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxNestedLoopReconcilesWhileClickIsRunning(
  aDispatchTimer, aNavigateNestedList: Boolean);
var
  lCallbacks: TListMaintenanceCallbacks;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lOtherForm: TForm;
begin
  ResetManager;
  lCallbacks := TListMaintenanceCallbacks.Create;
  lOtherForm := nil;
  lForm := TForm.Create(nil);
  try
    lCallbacks.fApi := TListBoxPerformanceTestUiaApi.Create;
    lCallbacks.fDispatchTimer := aDispatchTimer;
    TAccessibilityManagerInternals.SetUiaApi(lCallbacks.fApi);
    lCallbacks.fList := AddMaintenanceTestList(lForm);
    lOtherForm := TForm.Create(nil);
    AddListNavigationIdleWitnesses(lOtherForm, lEdit, lCallbacks.fLabel, lGrid);
    if aNavigateNestedList then
    begin
      lCallbacks.fNestedList := AddMaintenanceTestList(lOtherForm);
    end;
    TAccessibilityManager.Install(lForm);
    TAccessibilityManager.Install(lOtherForm);
    lCallbacks.fList.OnClick := lCallbacks.ClickWithNestedLoop;

    lCallbacks.fList.Perform(WM_KEYDOWN, VK_DOWN, 0);

    Assert.AreEqual(1, lCallbacks.fList.ItemIndex);
    if aNavigateNestedList then
    begin
      Assert.AreEqual(1, lCallbacks.fNestedList.ItemIndex);
      Assert.AreEqual(0, lCallbacks.fHelpTextEventsAfterNestedSelection,
        'A native list inside a nested loop also protects its following idle.');
    end;
    Assert.AreEqual(1, lCallbacks.fHelpTextEventsDuringClick, 'Nested maintenance must publish before OnClick returns.');
    lCallbacks.fLabel.Hint := 'Changed after the nested loop';
    RunListMaintenanceIdle;
    Assert.AreEqual(1, lCallbacks.fApi.PropertyChangedCalls(UIA_HelpTextPropertyId),
      'The idle after OnClick returns must still be protected.');
    RunListMaintenanceIdle;
    Assert.AreEqual(2, lCallbacks.fApi.PropertyChangedCalls(UIA_HelpTextPropertyId),
      'The next ordinary idle must publish the later change.');
  finally
    lOtherForm.Free;
    lForm.Free;
    ResetManager;
    lCallbacks.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxEarlyReconciliationRearmsAfterProtectedIdle(aPosted: Boolean);
const
  cUnrelatedTimerId = $A193;
var
  lApi: IListBoxPerformanceTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lList: TListBox;
  lMessage: TMsg;
  lTimer: TMsg;
  lUnrelatedTimer: TMsg;
  lUnrelatedWindow: HWND;
begin
  ResetManager;
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  lUnrelatedWindow := 0;
  try
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    lList := AddMaintenanceTestList(lForm);
    TAccessibilityManager.Install(lForm);

    lUnrelatedWindow := CreateWindowEx(0, 'STATIC', nil, 0, 0, 0, 0, 0, HWND_MESSAGE, 0, HInstance, nil);
    Assert.IsTrue(lUnrelatedWindow <> 0, 'Could not allocate the unrelated timer window.');
    Assert.IsTrue(PostMessage(lUnrelatedWindow, WM_TIMER, cUnrelatedTimerId, 0),
      'Could not queue the unrelated timer.');

    lLabel.Hint := 'Changed before early reconciliation';
    lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    lTimer := TakeListMaintenanceTimer;
    if aPosted then
    begin
      lMessage := TakePostedListMaintenance(lList, lTimer);
      DispatchMessage(lMessage);
    end else begin
      DispatchMessage(lTimer);
    end;
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId), 'The first maintenance must run before idle.');

    lLabel.Hint := 'Changed after early reconciliation';
    RunListMaintenanceIdle;
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId), 'The following idle must still be protected.');
    lMessage := TakeListMaintenanceTimer;
    DispatchMessage(lMessage);
    Assert.AreEqual(2, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId),
      'Follow-up maintenance must publish without any further input or ordinary idle.');
    lUnrelatedTimer := Default(TMsg);
    Assert.IsTrue(PeekMessage(lUnrelatedTimer, lUnrelatedWindow, WM_TIMER, WM_TIMER, PM_REMOVE),
      'Maintenance must leave the unrelated timer queued.');
    Assert.AreEqual<NativeUInt>(cUnrelatedTimerId, lUnrelatedTimer.wParam);
  finally
    if lUnrelatedWindow <> 0 then
    begin
      DestroyWindow(lUnrelatedWindow);
    end;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxChangesInForwardedIdleDoNotDeferMaintenance;
var
  lCallbacks: TListMaintenanceCallbacks;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lPreviousIdle: TIdleEvent;
begin
  ResetManager;
  lPreviousIdle := Application.OnIdle;
  lCallbacks := TListMaintenanceCallbacks.Create;
  lForm := TForm.Create(nil);
  try
    lCallbacks.fApi := TListBoxPerformanceTestUiaApi.Create;
    TAccessibilityManagerInternals.SetUiaApi(lCallbacks.fApi);
    AddListNavigationIdleWitnesses(lForm, lEdit, lCallbacks.fLabel, lGrid);
    lCallbacks.fList := AddMaintenanceTestList(lForm);
    Application.OnIdle := lCallbacks.IdleWithSelection;
    TAccessibilityManager.Install(lForm);

    RunListMaintenanceIdle;

    Assert.AreEqual(1, lCallbacks.fList.ItemIndex, 'The application idle handler must run the list selection.');
    Assert.AreEqual(1, lCallbacks.fApi.PropertyChangedCalls(UIA_HelpTextPropertyId),
      'A selection inside application idle must not prevent the same idle from reconciling.');
  finally
    lForm.Free;
    ResetManager;
    Application.OnIdle := lPreviousIdle;
    lCallbacks.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxMaintenanceWalksAtTimerAndOrdinaryIdle(
  aChainedIdle: Boolean);
var
  lApi: IListBoxPerformanceTestUiaApi;
  lCallbacks: TListMaintenanceCallbacks;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lList: TListBox;
  lPreviousIdle: TIdleEvent;
begin
  ResetManager;
  lPreviousIdle := Application.OnIdle;
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lCallbacks := TListMaintenanceCallbacks.Create;
  lForm := TForm.Create(nil);
  try
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    lCallbacks.fLabel := lLabel;
    lList := AddMaintenanceTestList(lForm);
    if aChainedIdle then
    begin
      Application.OnIdle := lCallbacks.IdleWithSilentWrite;
    end else begin
      Application.OnIdle := nil;
    end;
    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lLabel.Hint := 'Changed during list input';
    lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    RunListMaintenanceIdle;
    AssertNoNativeListIdleProbes;
    DispatchQueuedListMaintenance;
    Assert.AreEqual(1, TAccessibilityDiagnostics.ProviderHotspotMetrics.IdleProbeCounts[aipFormWalk],
      'The timer must perform the first walk.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId));

    RunListMaintenanceIdle;
    Assert.AreEqual(2 * Ord(aChainedIdle), lCallbacks.fIdleCalls, 'Both application idle callbacks must run.');
    Assert.AreEqual(2, TAccessibilityDiagnostics.ProviderHotspotMetrics.IdleProbeCounts[aipFormWalk],
      'The maintenance timer and the ordinary idle each walk the form.');
    Assert.AreEqual(1 + Ord(aChainedIdle), lApi.PropertyChangedCalls(UIA_HelpTextPropertyId),
      'The ordinary idle must publish a silent write made by the forwarded handler.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
    Application.OnIdle := lPreviousIdle;
    lCallbacks.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxMaintenancePublishesSilentWriteAfterNestedPump(
  aUnhooked: Boolean);
var
  lButton: TButton;
  lCallbacks: TListMaintenanceCallbacks;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lList: TListBox;
  lPreviousIdle: TIdleEvent;
  lWindow: HWND;
begin
  ResetManager;
  lPreviousIdle := Application.OnIdle;
  lCallbacks := TListMaintenanceCallbacks.Create;
  lForm := TForm.Create(nil);
  lWindow := 0;
  try
    lCallbacks.fApi := TListBoxPerformanceTestUiaApi.Create;
    TAccessibilityManagerInternals.SetUiaApi(lCallbacks.fApi);
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    lCallbacks.fLabel := lLabel;
    lList := AddMaintenanceTestList(lForm);
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Caption := 'Nested pump';
    lButton.HandleNeeded;
    lButton.OnClick := lCallbacks.ClickWithSilentWriteAfterNestedPump;
    Application.OnIdle := nil;
    TAccessibilityManager.Install(lForm);

    lCallbacks.fLabel.Hint := 'Changed during list input';
    lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    RunListMaintenanceIdle;
    if aUnhooked then
    begin
      lWindow := AllocateHWnd(lCallbacks.UnhookedWindowWithNestedPump);
      SendMessage(lWindow, WM_APP, 0, 0);
    end else begin
      lButton.Perform(CN_COMMAND, MakeWParam(0, BN_CLICKED), 0);
    end;
    Assert.AreEqual(1, lCallbacks.fHelpTextEventsDuringClick, 'Maintenance must run inside the nested pump.');
    Assert.AreEqual(1, lCallbacks.fApi.PropertyChangedCalls(UIA_HelpTextPropertyId));
    RunListMaintenanceIdle;
    Assert.AreEqual(2, lCallbacks.fApi.PropertyChangedCalls(UIA_HelpTextPropertyId),
      'The silent write after the nested pump must be published without another application message.');
  finally
    if lWindow <> 0 then
    begin
      DeallocateHWnd(lWindow);
    end;
    lForm.Free;
    ResetManager;
    Application.OnIdle := lPreviousIdle;
    lCallbacks.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxMaintenanceObservesNonListQueueRemoval(aFlags: Integer);
var
  lApi: IListBoxPerformanceTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lList: TListBox;
  lMessage: TMsg;
  lPreviousIdle: TIdleEvent;
begin
  ResetManager;
  lPreviousIdle := Application.OnIdle;
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    lList := AddMaintenanceTestList(lForm);
    Application.OnIdle := nil;
    TAccessibilityManager.Install(lForm);

    lLabel.Hint := 'Changed during list input';
    lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    RunListMaintenanceIdle;
    DispatchQueuedListMaintenance;
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId));

    Assert.IsTrue(PostMessage(lForm.Handle, WM_NULL, 0, 0));
    Assert.IsTrue(PeekMessage(lMessage, lForm.Handle, WM_NULL, WM_NULL, UINT(aFlags)));
    DispatchMessage(lMessage);
    lLabel.Hint := 'Changed after the non-list message';
    RunListMaintenanceIdle;
    Assert.AreEqual(2, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId));
  finally
    lForm.Free;
    ResetManager;
    Application.OnIdle := lPreviousIdle;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxProgrammaticChangeArmsMaintenanceInProcessMessages(
  aAppend: Boolean);
const
  cWaitBoundMs = 400;
var
  lApi: IListBoxPerformanceTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lList: TListBox;
  lWait: TStopwatch;
begin
  ResetManager;
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    lList := AddMaintenanceTestList(lForm);
    TAccessibilityManager.Install(lForm);
    RunListMaintenanceIdle;

    lWait := TStopwatch.StartNew;
    if aAppend then
    begin
      lList.Items.Add('Programmatic add');
    end else begin
      lList.ItemIndex := 1;
    end;
    lLabel.Hint := 'Changed by application code';
    repeat
      Application.ProcessMessages;
      if lApi.PropertyChangedCalls(UIA_HelpTextPropertyId) > 0 then
      begin
        Break;
      end;
      Sleep(1);
    until lWait.ElapsedMilliseconds >= cWaitBoundMs;
    Assert.AreEqual(1, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId),
      'The maintenance timer must publish the Hint while ProcessMessages runs without Application idle.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxUiaSelectionSkipsFollowingIdleWalk;
var
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lItem: IRawElementProviderFragment;
  lLabel: TLabel;
  lList: TListBox;
  lListProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lPattern: IUnknown;
  lRoot: IRawElementProviderSimple;
  lSelection: ISelectionItemProvider;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    lList := AddMaintenanceTestList(lForm);
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lList, lListProvider));
    lItem := DirectChildFragment(lListProvider, 1, 'Second list item');
    Assert.AreEqual<HRESULT>(S_OK, SimpleProvider(lItem).GetPatternProvider(UIA_SelectionItemPatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, ISelectionItemProvider, lSelection));
    RunListMaintenanceIdle;

    Assert.AreEqual<HRESULT>(S_OK, lSelection.Select);
    Assert.AreEqual(1, lList.ItemIndex, 'The framework selection must change the list index.');
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    RunListMaintenanceIdle;
    AssertNoNativeListIdleProbes;
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxOrdinaryIdleDiscardsStaleNestedProtection;
var
  lCallbacks: TListMaintenanceCallbacks;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lNestedList: TListBox;
  lOtherForm: TForm;
begin
  ResetManager;
  lCallbacks := TListMaintenanceCallbacks.Create;
  lForm := TForm.Create(nil);
  lOtherForm := TForm.Create(nil);
  try
    lCallbacks.fApi := TListBoxPerformanceTestUiaApi.Create;
    TAccessibilityManagerInternals.SetUiaApi(lCallbacks.fApi);
    AddListNavigationIdleWitnesses(lOtherForm, lEdit, lLabel, lGrid);
    lCallbacks.fLabel := lLabel;
    lCallbacks.fList := AddMaintenanceTestList(lForm);
    lNestedList := AddMaintenanceTestList(lOtherForm);
    lCallbacks.fNestedList := lNestedList;
    TAccessibilityManager.Install(lForm);
    TAccessibilityManager.Install(lOtherForm);
    lCallbacks.fList.OnClick := lCallbacks.ClickAndDetachOuterList;

    lCallbacks.fList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    Assert.IsNull(lCallbacks.fList.Parent);
    Assert.AreEqual(1, lNestedList.ItemIndex);
    RunListMaintenanceIdle;

    lNestedList.OnClick := lCallbacks.ClickWithNestedLoop;
    lCallbacks.fNestedList := nil;
    lNestedList.Perform(WM_KEYDOWN, VK_UP, 0);
    Assert.AreEqual(1, lCallbacks.fHelpTextEventsDuringClick,
      'A stale nested protection must not skip the ordinary idle in a later click.');
  finally
    lOtherForm.Free;
    lForm.Free;
    ResetManager;
    lCallbacks.Free;
  end;
end;

procedure TAccessibilityListBoxPerformanceTests.ListBoxMaintenanceIsSafeAfterFormDestruction(aUninstallFirst: Boolean);
var
  lApi: IListBoxPerformanceTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lList: TListBox;
  lPosted: TMsg;
  lTimer: TMsg;
begin
  ResetManager;
  lApi := TListBoxPerformanceTestUiaApi.Create;
  lApi.SetNotificationTickFloor(2);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    AddListNavigationIdleWitnesses(lForm, lEdit, lLabel, lGrid);
    lList := AddMaintenanceTestList(lForm);
    TAccessibilityManager.Install(lForm);

    lLabel.Hint := 'Change pending at teardown';
    lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    lTimer := TakeListMaintenanceTimer;
    lPosted := TakePostedListMaintenance(lList, lTimer);
    if aUninstallFirst then
    begin
      TAccessibilityManager.Uninstall;
    end;
    FreeAndNil(lForm);

    DispatchMessage(lPosted);
    DispatchMessage(lTimer);
    Assert.AreEqual(0, lApi.PropertyChangedCalls(UIA_HelpTextPropertyId),
      'Queued maintenance must not publish the destroyed label.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityDiagnosticsStartupTests);
  TDUnitX.RegisterTestFixture(TAccessibilityDiagnosticsTests);
  TDUnitX.RegisterTestFixture(TAccessibilityListBoxPerformanceTests);
  TDUnitX.RegisterTestFixture(TAccessibilityProviderHotspotPerformanceTests);

end.
