unit MaxLogic.Accessibility.Diagnostics;

interface

uses
  System.SysUtils;

type
  TAccessibilityProviderBoundaryCall = (pbcGetBoundingRectangle, pbcGetFragmentRoot, pbcGetHostRawElementProvider,
    pbcGetPatternProvider, pbcGetPropertyValue, pbcGetProviderOptions, pbcGetRuntimeId, pbcNavigate, pbcSetFocus,
    pbcRootElementProviderFromPoint, pbcRootGetFocus);

  TAccessibilityListBoxFocusMetrics = record
  public
    Enabled: Boolean;
    FocusMovementCount: Integer;
    AutomationEventCount: Integer;
    SelectionEventCount: Integer;
    NotificationCount: Integer;
    GetFocusCount: Integer;
    GetSelectionCount: Integer;
    PrepareChildrenCount: Integer;
    VisibleItemProbeCount: Integer;
    EnsureItemProviderCount: Integer;
    CreatedItemProviderCount: Integer;
    ItemTextProbeCount: Integer;
    NativeHandlePublicationCheckCount: Integer;
    GridFocusProbeCount: Integer;
    ItemIndexProbeCount: Integer;
    LastElapsedTicks: Int64;
    TotalElapsedTicks: Int64;
    function ToJson(const aScenario: string; const aSource: string): string;
  end;

  TAccessibilityAgentBridgePipeMetrics = record
  public
    Enabled: Boolean;
    RequestReadCount: Integer;
    RequestReadByteCount: Integer;
    RequestReadResizeCount: Integer;
    RequestReadLastElapsedTicks: Int64;
    RequestReadTotalElapsedTicks: Int64;
  end;

  TAccessibilityScannerMetrics = record
  public
    Enabled: Boolean;
    FlattenedNodesBuildCount: Integer;
    FlattenedNodesBuildItemCount: Integer;
    FlattenedNodesSnapshotCount: Integer;
    FlattenedNodesSnapshotItemCount: Integer;
    RttiPropertyCacheKeyBuildCount: Integer;
    RttiPropertyLookupCount: Integer;
    SortedChildrenAlreadyOrderedCount: Integer;
    SortedChildrenCallCount: Integer;
    SortedChildrenItemCount: Integer;
    SortedChildrenSortCount: Integer;
  end;

  TAccessibilityIdleProbe = (aipFormMarker, aipLabelState, aipPropertySnapshot, aipGridName, aipGridShape, aipFormWalk);

  TAccessibilityProviderHotspotMetrics = record
  public
    Enabled: Boolean;
    MemoPrepareChildrenCount: Integer;
    MemoLineProbeCount: Integer;
    MemoLineProviderCreatedCount: Integer;
    MemoPrepareChildrenLastElapsedTicks: Int64;
    MemoPrepareChildrenTotalElapsedTicks: Int64;
    StringGridRefreshCount: Integer;
    StringGridCellProbeCount: Integer;
    StringGridCellProviderCreatedCount: Integer;
    StringGridRefreshScratchListAllocationCount: Integer;
    StringGridRefreshLastElapsedTicks: Int64;
    StringGridRefreshTotalElapsedTicks: Int64;
    StringGridCellBoundsBuildCount: Integer;
    StringGridCellBoundsCellProbeCount: Integer;
    StringGridCellBoundsLastElapsedTicks: Int64;
    StringGridCellBoundsTotalElapsedTicks: Int64;
    StringGridRowRefreshCount: Integer;
    StringGridRowProbeCount: Integer;
    StringGridRowProviderCreatedCount: Integer;
    StringGridRowRefreshScratchListAllocationCount: Integer;
    StringGridRowRefreshLastElapsedTicks: Int64;
    StringGridRowRefreshTotalElapsedTicks: Int64;
    StringGridRowBoundsBuildCount: Integer;
    StringGridRowBoundsCellProbeCount: Integer;
    StringGridRowBoundsLastElapsedTicks: Int64;
    StringGridRowBoundsTotalElapsedTicks: Int64;
    StringGridRowTextBuildCount: Integer;
    StringGridRowTextCellProbeCount: Integer;
    StringGridRowTextHeaderProbeCount: Integer;
    StringGridRowTextLastElapsedTicks: Int64;
    StringGridRowTextTotalElapsedTicks: Int64;
    TmsAdvStringGridRefreshCount: Integer;
    TmsAdvStringGridCellProbeCount: Integer;
    TmsAdvStringGridCellProviderCreatedCount: Integer;
    TmsAdvStringGridRefreshScratchListAllocationCount: Integer;
    TmsAdvStringGridRefreshLastElapsedTicks: Int64;
    TmsAdvStringGridRefreshTotalElapsedTicks: Int64;
    ListBoxGetSelectionCount: Integer;
    ListBoxSelectionItemProbeCount: Integer;
    ListBoxSelectionProviderCount: Integer;
    ListBoxSelectionProviderListAllocationCount: Integer;
    ListBoxGetSelectionLastElapsedTicks: Int64;
    ListBoxGetSelectionTotalElapsedTicks: Int64;
    AgentBridgeChildClientOriginProbeCount: Integer;
    AgentBridgeFocusProbeCount: Integer;
    AgentBridgeRttiPropertyLookupCount: Integer;
    AgentBridgeScreenRectProbeCount: Integer;
    ActiveVisibleTreeProbeCount: Integer;
    VclAdapterRttiPropertyLookupCount: Integer;
    HintTextPreparationCount: Integer;
    ProviderFocusAnnouncementTextCount: Integer;
    ProviderFocusAnnouncementDetailProbeCount: Integer;
    ProviderFocusAnnouncementTextLastElapsedTicks: Int64;
    ProviderFocusAnnouncementTextTotalElapsedTicks: Int64;
    ProviderNotificationCount: Integer;
    ProviderNotificationLastElapsedTicks: Int64;
    ProviderNotificationTotalElapsedTicks: Int64;
    ProviderEventBatchCount: Integer;
    IdleProbeCounts: array[TAccessibilityIdleProbe] of Integer;
    SupplementalUiaEventCount: Integer;
    SupplementalUiaAutomationEventCount: Integer;
    SupplementalUiaFocusEventCount: Integer;
    SupplementalUiaSelectionEventCount: Integer;
    SupplementalUiaOtherAutomationEventCount: Integer;
    SupplementalUiaPropertyChangedEventCount: Integer;
    SupplementalUiaTogglePropertyChangedEventCount: Integer;
    SupplementalUiaSelectionPropertyChangedEventCount: Integer;
    SupplementalUiaOtherPropertyChangedEventCount: Integer;
    SupplementalUiaNotificationEventCount: Integer;
    SupplementalUiaStructureChangedEventCount: Integer;
    SupplementalMsaaEventCount: Integer;
    SupplementalMsaaFocusEventCount: Integer;
    SupplementalMsaaStateChangeEventCount: Integer;
    SupplementalMsaaSelectionEventCount: Integer;
    SupplementalMsaaOtherEventCount: Integer;
    ManagerHookLookupCount: Integer;
    ManagerHookLookupProbeCount: Integer;
    ManagerRetainedHookPassivateCount: Integer;
    ManagerRetainedHookLinearScanCount: Integer;
    ProviderBoundaryTotalElapsedTicks: Int64;
    ProviderCallsOffMainThread: Int64; // Process lifetime total, independent of timing metric resets.
    ProviderChildListAllocationCount: Integer;
    ProviderRuntimeIdBlockCopyCount: Integer;
    ProviderRuntimeIdBlockCopyElementCount: Integer;
    ProviderRuntimeIdElementCopyCount: Integer;
    ProviderGetBoundingRectangleCount: Integer;
    ProviderGetBoundingRectangleTotalElapsedTicks: Int64;
    ProviderGetFragmentRootCount: Integer;
    ProviderGetFragmentRootTotalElapsedTicks: Int64;
    ProviderGetHostRawElementProviderCount: Integer;
    ProviderGetHostRawElementProviderTotalElapsedTicks: Int64;
    ProviderGetPatternProviderCount: Integer;
    ProviderGetPatternProviderTotalElapsedTicks: Int64;
    ProviderGetPropertyValueCount: Integer;
    ProviderGetPropertyValueTotalElapsedTicks: Int64;
    ProviderGetProviderOptionsCount: Integer;
    ProviderGetProviderOptionsTotalElapsedTicks: Int64;
    ProviderGetRuntimeIdCount: Integer;
    ProviderGetRuntimeIdTotalElapsedTicks: Int64;
    ProviderNavigateCount: Integer;
    ProviderNavigateTotalElapsedTicks: Int64;
    ProviderSetFocusCount: Integer;
    ProviderSetFocusTotalElapsedTicks: Int64;
    ProviderRootElementProviderFromPointCount: Integer;
    ProviderRootElementProviderFromPointTotalElapsedTicks: Int64;
    ProviderRootGetFocusCount: Integer;
    ProviderRootGetFocusTotalElapsedTicks: Int64;
    function ToJson(const aScenario: string; const aSource: string): string;
  end;

  TAccessibilityDiagnostics = record
  public
    class procedure CheckProviderThread(const aMethodName: string); static;
    class procedure Configure(const aLogFile: string); static;
    class procedure Disable; static;
    class procedure DisableAgentBridgePipeMetrics; static;
    class procedure DisableListBoxFocusMetrics; static;
    class procedure DisableProviderHotspotMetrics; static;
    class procedure DisableScannerMetrics; static;
    class function Enabled: Boolean; static;
    class function AgentBridgePipeMetrics: TAccessibilityAgentBridgePipeMetrics; static;
    class function AgentBridgePipeMetricsEnabled: Boolean; static;
    class procedure EnableAgentBridgePipeMetrics; static;
    class procedure EnableListBoxFocusMetrics; static;
    class procedure EnableProviderHotspotMetrics; static;
    class procedure EnableScannerMetrics; static;
    class function ListBoxFocusMetrics: TAccessibilityListBoxFocusMetrics; static;
    class function ListBoxFocusMetricsEnabled: Boolean; static;
    class procedure Log(const aMessage: string); static;
    // ABI entry points that invoke adapter or application code log exceptions before returning a failure.
    class procedure LogBoundaryException(const aBoundary: string; aError: TObject); overload; static;
    class procedure LogBoundaryException(const aBoundary: string; aError: TObject; aMasked: Boolean); overload; static;
    class procedure CheckProviderFailure(aStatus: HResult; aPreviousFailures: NativeUInt; const aOperation: string;
      aPropagateFailure: Boolean = False); static;
    class function BoundaryFailureCount: NativeUInt; static;
    class function ProviderCallSucceeded(aStatus: HResult; aPreviousFailures: NativeUInt; const aOperation: string;
      aPropagateFailure: Boolean = False): Boolean; static;
    class procedure RecordAgentBridgePipeRequestRead(aByteCount: Integer; aResizeCount: Integer;
      aElapsedTicks: Int64); static;
    class procedure RecordAgentBridgeChildClientOriginProbe; static;
    class procedure RecordAgentBridgeFocusProbe; static;
    class procedure RecordAgentBridgeRttiPropertyLookup; static;
    class procedure RecordAgentBridgeScreenRectProbe; static;
    class procedure RecordActiveVisibleTreeProbe; static;
    class procedure RecordVclAdapterRttiPropertyLookup; static;
    class function ProviderHotspotMetrics: TAccessibilityProviderHotspotMetrics; static;
    class function ProviderHotspotMetricsEnabled: Boolean; static;
    class procedure RecordListBoxAutomationEvent(aEventId: Integer); static;
    class procedure RecordListBoxEnsureItemProvider(aCreated: Boolean); static;
    class procedure RecordListBoxFocusMovement(aElapsedTicks: Int64); static;
    class procedure RecordListBoxGetFocus; static;
    class procedure RecordListBoxGetSelection; static;
    class procedure RecordListBoxItemTextProbe; static;
    class procedure RecordListBoxNativeHandlePublicationCheck; static;
    class procedure RecordListBoxGridFocusProbe; static;
    class procedure RecordListBoxItemIndexProbe; static;
    class procedure RecordListBoxNotification(aDisplayStringLength: Integer); static;
    class procedure RecordListBoxPrepareChildren; static;
    class procedure RecordListBoxVisibleItemProbe; static;
    class procedure RecordMemoPrepareChildren(aLineProbeCount: Integer; aProviderCreatedCount: Integer;
      aElapsedTicks: Int64); static;
    class procedure RecordProviderHotspotListBoxGetSelection(aItemProbeCount: Integer; aProviderCount: Integer;
      aElapsedTicks: Int64); static;
    class procedure RecordProviderHotspotListBoxSelectionProviderListAllocation; static;
    class procedure RecordHintTextPreparation; static;
    class procedure RecordManagerHookLookup(aProbeCount: Integer); static;
    class procedure RecordManagerRetainedHookPassivation(aLinearScanCount: Integer); static;
    class procedure RecordProviderFocusAnnouncementText(aDetailProbeCount: Integer); overload; static;
    class procedure RecordProviderFocusAnnouncementText(aDetailProbeCount: Integer; aElapsedTicks: Int64); overload;
      static;
    class procedure RecordProviderNotification(aElapsedTicks: Int64); static;
    class procedure RecordProviderEventBatch; static;
    class procedure RecordIdleProbe(aProbe: TAccessibilityIdleProbe); static;
    class procedure RecordSupplementalMsaaEvent(aEvent: Cardinal); static;
    class procedure RecordSupplementalUiaAutomationEvent(aEventId: Integer); static;
    class procedure RecordSupplementalUiaNotificationEvent; static;
    class procedure RecordSupplementalUiaPropertyChangedEvent(aPropertyId: Integer); static;
    class procedure RecordSupplementalUiaStructureChangedEvent; static;
    class procedure RecordProviderBoundaryCall(aCall: TAccessibilityProviderBoundaryCall); overload; static;
    class procedure RecordProviderBoundaryCall(aCall: TAccessibilityProviderBoundaryCall; aElapsedTicks: Int64);
      overload; static;
    class procedure RecordProviderChildListAllocation; static;
    class procedure RecordProviderRuntimeIdBlockCopy(aElementCount: Integer); static;
    class procedure RecordProviderRuntimeIdElementCopy(aElementCount: Integer); static;
    class procedure RecordScannerFlattenedNodesBuild(aItemCount: Integer); static;
    class procedure RecordScannerFlattenedNodesSnapshot(aItemCount: Integer); static;
    class procedure RecordScannerRttiPropertyCacheKeyBuild; static;
    class procedure RecordScannerRttiPropertyLookup; static;
    class procedure RecordScannerSortedChildren(aItemCount: Integer; aSorted: Boolean); static;
    class procedure RecordStringGridRefresh(aCellProbeCount: Integer; aProviderCreatedCount: Integer;
      aElapsedTicks: Int64); static;
    class procedure RecordStringGridRefreshScratchListAllocation(aCount: Integer); static;
    class procedure RecordStringGridCellBounds(aCellProbeCount: Integer; aElapsedTicks: Int64); static;
    class procedure RecordStringGridRowRefresh(aRowProbeCount: Integer; aProviderCreatedCount: Integer;
      aElapsedTicks: Int64); static;
    class procedure RecordStringGridRowRefreshScratchListAllocation(aCount: Integer); static;
    class procedure RecordStringGridRowBounds(aCellProbeCount: Integer; aElapsedTicks: Int64); static;
    class procedure RecordStringGridRowText(aCellProbeCount: Integer; aHeaderProbeCount: Integer;
      aElapsedTicks: Int64); static;
    class procedure RecordTmsAdvStringGridRefresh(aCellProbeCount: Integer; aProviderCreatedCount: Integer;
      aElapsedTicks: Int64); static;
    class procedure RecordTmsAdvStringGridRefreshScratchListAllocation(aCount: Integer); static;
    class procedure ResetListBoxFocusMetrics; static;
    class procedure ResetAgentBridgePipeMetrics; static;
    class procedure ResetProviderHotspotMetrics; static;
    class procedure ResetScannerMetrics; static;
    class function ScannerMetrics: TAccessibilityScannerMetrics; static;
    class function ScannerMetricsEnabled: Boolean; static;
  end;

  TAccessibilityDiagnosticsInternals = record
  public
    class function DescribeLogWriterState: string; static;
    class function DroppedLogRecordCount: Int64; static;
    class function FlushLog(aTimeoutMs: Cardinal): Boolean; static;
    class function FlushLogWithWait(aTimeoutMs: Cardinal; const aWait: TFunc<THandle, Cardinal, Boolean>):
      Boolean; static;
    class function LogFileWriteThreadId: Cardinal; static;
    class procedure LogWithProducerHook(const aMessage: string; const aOnEnter: System.SysUtils.TProc); static;
    class function NativeLabelNameSynchronizationCount: Integer; static;
    class function PendingLogRecordCount: Integer; static;
    class procedure RecordNativeLabelNameSynchronization; static;
    class procedure PauseLogWriter(aPaused: Boolean); static;
    class function QueueCapacity: Integer; static;
    class procedure ReleaseIdleWriter; static;
    class procedure SetMaximumLogBytes(aMaxBytes: Int64); static;
    class function WriterAcceptingRecords: Boolean; static;
    class function WriterStarted: Boolean; static;
  end;

implementation

uses
  System.Classes, System.Generics.Collections, System.SyncObjs, System.Types, Winapi.Windows,
  MaxLogic.Accessibility.UIAutomationCore;

const
  cDiagnosticsLogMaximumBytes = 8 * 1024 * 1024;
  cDiagnosticsLogQueueCapacity = 1024;
  cDiagnosticsLogSummaryReserve = 512;

type
  TAccessibilityDiagnosticLogEntry = record
    Message: string;
    ThreadId: Cardinal;
    Timestamp: TDateTime;
  end;

  TAccessibilityDiagnosticWriter = class;

  TAccessibilityDiagnosticWriterThread = class(TThread)
  private
    fOwner: TAccessibilityDiagnosticWriter;
  protected
    procedure Execute; override;
  public
    constructor Create(aOwner: TAccessibilityDiagnosticWriter);
  end;

  TAccessibilityDiagnosticWriter = class
  private
    fActiveProducerCount: Integer;
    fBytesWritten: Int64;
    fDroppedRecordCount: Int64;
    fDroppedUnreportedCount: Int64;
    fEnabled: Integer;
    fFileHandle: THandle;
    fIdleEvent: TEvent;
    fLastWriteError: string;
    fLogFileWriteThreadId: Cardinal;
    fMaximumLogBytes: Int64;
    fPaused: Integer;
    fPauseEvent: TEvent;
    fPendingRecordCount: Integer;
    fProcessId: Cardinal;
    fQueue: TThreadedQueue<TAccessibilityDiagnosticLogEntry>;
    fThread: TAccessibilityDiagnosticWriterThread;
    fThreadStarted: Boolean;
    fWriterBusy: Integer;
    fWriteFailed: Integer;
    procedure AddDroppedRecord;
    procedure CompleteEntry;
    function CurrentProducerCount: Integer;
    function CurrentPendingCount: Integer;
    procedure EnsureThread;
    procedure HandleWriterException(aException: Exception);
    function IsIdle: Boolean;
    procedure ProcessEntry(const aEntry: TAccessibilityDiagnosticLogEntry);
    procedure SignalIfIdle;
    procedure WaitForProducers;
    procedure WriteDroppedSummary;
    procedure WriteEncodedLine(const aBytes: TBytes);
    procedure WriteLine(const aLine: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Configure(const aLogFile: string);
    procedure Disable;
    function DroppedRecordCount: Int64;
    procedure Enqueue(const aMessage: string; const aOnEnter: System.SysUtils.TProc);
    function Flush(aTimeoutMs: Cardinal; const aWait: TFunc<THandle, Cardinal, Boolean> = nil): Boolean;
    function IsEnabled: Boolean;
    function LogFileWriteThreadId: Cardinal;
    function PendingRecordCount: Integer;
    procedure Pause(aPaused: Boolean);
    procedure SetMaximumLogBytes(aMaxBytes: Int64);
    function WriterStarted: Boolean;
  end;

type
  EAccessibilityReportedProviderFailure = class(Exception);

threadvar
  gBoundaryFailureCount: NativeUInt;

var
  gProviderCallsOffMainThread: Int64;
  gProviderThreadViolationLogged: Integer;
  gAgentBridgePipeMetrics: TAccessibilityAgentBridgePipeMetrics;
  gAgentBridgePipeMetricsEnabled: Boolean;
  gDiagnosticsLock: TLightweightMREW;
  gDiagnosticsLogEnabled: Integer;
  gDiagnosticsWriter: TAccessibilityDiagnosticWriter;
  gDiagnosticsWriterLock: TLightweightMREW;
  gListBoxFocusMetrics: TAccessibilityListBoxFocusMetrics;
  gListBoxFocusMetricsEnabled: Boolean;
  gNativeLabelNameSynchronizationCount: Integer;
  gProviderHotspotMetrics: TAccessibilityProviderHotspotMetrics;
  gProviderHotspotMetricsEnabled: Boolean;
  gScannerMetrics: TAccessibilityScannerMetrics;
  gScannerMetricsEnabled: Boolean;

procedure WriteAllBytes(aHandle: THandle; const aBytes: TBytes);
var
  lOffset: Integer;
  lWritten: Cardinal;
begin
  lOffset := 0;
  while lOffset < Length(aBytes) do
  begin
    lWritten := 0;
    if not WriteFile(aHandle, aBytes[lOffset], Cardinal(Length(aBytes) - lOffset), lWritten, nil) then
    begin
      RaiseLastOSError;
    end;
    if lWritten = 0 then
    begin
      raise EWriteError.Create('Diagnostics file write returned zero bytes.');
    end;
    Inc(lOffset, lWritten);
  end;
end;

constructor TAccessibilityDiagnosticWriterThread.Create(aOwner: TAccessibilityDiagnosticWriter);
begin
  inherited Create(True);
  fOwner := aOwner;
  FreeOnTerminate := False;
end;

procedure TAccessibilityDiagnosticWriterThread.Execute;
var
  lEntry: TAccessibilityDiagnosticLogEntry;
  lWaitResult: TWaitResult;
begin
  while not Terminated do
  begin
    if (fOwner.fPaused <> 0) and (fOwner.fPauseEvent.WaitFor(INFINITE) <> wrSignaled) then
    begin
      Continue;
    end;

    lWaitResult := fOwner.fQueue.PopItem(lEntry);
    if Terminated then
    begin
      Break;
    end;
    if lWaitResult <> wrSignaled then
    begin
      Continue;
    end;

    if fOwner.fPaused <> 0 then
    begin
      fOwner.fPauseEvent.WaitFor(INFINITE);
    end;
    TInterlocked.Exchange(fOwner.fWriterBusy, 1);
    try
      try
        fOwner.ProcessEntry(lEntry);
      except
        on E: Exception do
        begin
          fOwner.HandleWriterException(E);
        end;
      end;
    finally
      try
        fOwner.CompleteEntry;
      except
        on E: Exception do
        begin
          fOwner.HandleWriterException(E);
        end;
      end;
      TInterlocked.Exchange(fOwner.fWriterBusy, 0);
      fOwner.SignalIfIdle;
    end;
  end;
end;

constructor TAccessibilityDiagnosticWriter.Create;
begin
  inherited Create;
  fFileHandle := INVALID_HANDLE_VALUE;
  fIdleEvent := TEvent.Create(nil, True, True, '');
  fMaximumLogBytes := cDiagnosticsLogMaximumBytes; //PALOFF WARN63 validated size constant
  fPauseEvent := TEvent.Create(nil, True, True, '');
  fProcessId := GetCurrentProcessId;
  fQueue := TThreadedQueue<TAccessibilityDiagnosticLogEntry>.Create(cDiagnosticsLogQueueCapacity, 0, INFINITE);
end;

destructor TAccessibilityDiagnosticWriter.Destroy;
begin
  if fPauseEvent <> nil then
  begin
    fPauseEvent.SetEvent;
  end;
  if fThreadStarted then
  begin
    Disable;
  end;
  if fThread <> nil then
  begin
    fThread.Terminate;
  end;
  if fQueue <> nil then
  begin
    fQueue.DoShutDown;
  end;
  fThread.Free;
  fQueue.Free;
  fPauseEvent.Free;
  fIdleEvent.Free;
  inherited Destroy;
end;

procedure TAccessibilityDiagnosticWriter.AddDroppedRecord;
begin
  TInterlocked.Increment(fDroppedRecordCount);
  TInterlocked.Increment(fDroppedUnreportedCount);
end;

procedure TAccessibilityDiagnosticWriter.CompleteEntry;
begin
  if TInterlocked.Decrement(fPendingRecordCount) = 0 then
  begin
    WriteDroppedSummary;
  end;
end;

procedure TAccessibilityDiagnosticWriter.Configure(const aLogFile: string);
var
  lDirectory: string;
  lFileHandle: THandle;
  lPreamble: TBytes;
begin
  Disable;
  if aLogFile = '' then
  begin
    Exit;
  end;

  EnsureThread;

  lDirectory := ExtractFilePath(aLogFile);
  if (lDirectory <> '') and not ForceDirectories(lDirectory) then
  begin
    raise EInOutError.CreateFmt('Unable to create diagnostics directory: %s', [lDirectory]);
  end;

  lFileHandle := CreateFile(PChar(aLogFile), GENERIC_WRITE, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE,
    nil, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if lFileHandle = INVALID_HANDLE_VALUE then
  begin
    RaiseLastOSError;
  end;

  try
    lPreamble := TEncoding.UTF8.GetPreamble;
    WriteAllBytes(lFileHandle, lPreamble);
  except
    CloseHandle(lFileHandle);
    raise;
  end;

  fFileHandle := lFileHandle;
  fBytesWritten := Length(lPreamble);
  TInterlocked.Exchange(fDroppedRecordCount, 0);
  TInterlocked.Exchange(fDroppedUnreportedCount, 0);
  fLastWriteError := '';
  fLogFileWriteThreadId := 0;
  TInterlocked.Exchange(fWriteFailed, 0);
  fIdleEvent.SetEvent;
  TInterlocked.Exchange(fEnabled, 1);
  TInterlocked.Exchange(gDiagnosticsLogEnabled, 1);
end;

function TAccessibilityDiagnosticWriter.CurrentProducerCount: Integer;
begin
  Result := TInterlocked.CompareExchange(fActiveProducerCount, 0, 0);
end;

function TAccessibilityDiagnosticWriter.CurrentPendingCount: Integer;
begin
  Result := TInterlocked.CompareExchange(fPendingRecordCount, 0, 0);
end;

procedure TAccessibilityDiagnosticWriter.EnsureThread;
var
  lThread: TAccessibilityDiagnosticWriterThread;
begin
  if fThreadStarted then
  begin
    Exit;
  end;

  lThread := TAccessibilityDiagnosticWriterThread.Create(Self);
  try
    lThread.Start;
    fThread := lThread;
    fThreadStarted := True;
  except
    lThread.Free;
    raise;
  end;
end;

procedure TAccessibilityDiagnosticWriter.Disable;
begin
  TInterlocked.Exchange(gDiagnosticsLogEnabled, 0);
  TInterlocked.Exchange(fEnabled, 0);
  WaitForProducers;
  Flush(INFINITE);
  if fFileHandle <> INVALID_HANDLE_VALUE then
  begin
    CloseHandle(fFileHandle);
    fFileHandle := INVALID_HANDLE_VALUE;
  end;
end;

function TAccessibilityDiagnosticWriter.DroppedRecordCount: Int64;
begin
  Result := TInterlocked.Read(fDroppedRecordCount);
end;

procedure TAccessibilityDiagnosticWriter.Enqueue(const aMessage: string; const aOnEnter: System.SysUtils.TProc);
var
  lEntry: TAccessibilityDiagnosticLogEntry;
  lPendingCount: Integer;
begin
  if not IsEnabled then
  begin
    Exit;
  end;

  TInterlocked.Increment(fActiveProducerCount);
  try
    if Assigned(aOnEnter) then
    begin
      aOnEnter();
    end;
    if not IsEnabled then
    begin
      Exit;
    end;

    lEntry.Message := aMessage;
    lEntry.ThreadId := GetCurrentThreadId;
    lEntry.Timestamp := Now;
    lPendingCount := TInterlocked.Increment(fPendingRecordCount);
    if lPendingCount = 1 then
    begin
      fIdleEvent.ResetEvent;
    end;

    if fQueue.PushItem(lEntry) <> wrSignaled then
    begin
      AddDroppedRecord;
      TInterlocked.Decrement(fPendingRecordCount);
    end;
  finally
    if TInterlocked.Decrement(fActiveProducerCount) = 0 then
    begin
      SignalIfIdle;
    end;
  end;
end;

function TAccessibilityDiagnosticWriter.Flush(aTimeoutMs: Cardinal;
  const aWait: TFunc<THandle, Cardinal, Boolean>): Boolean;
var
  lElapsedMs: UInt64;
  lSignaled: Boolean;
  lStartedAt: UInt64;
  lWaitMs: Cardinal;
begin
  lStartedAt := GetTickCount64;
  while True do
  begin
    fIdleEvent.ResetEvent;
    if IsIdle then
    begin
      // Restore the signal in case another flush is about to wait on the same event.
      fIdleEvent.SetEvent;
      Exit(True);
    end;

    if aTimeoutMs = INFINITE then
    begin
      lWaitMs := INFINITE;
    end else begin
      lElapsedMs := GetTickCount64 - lStartedAt;
      if lElapsedMs >= aTimeoutMs then
      begin
        Break;
      end;
      lWaitMs := Cardinal(aTimeoutMs - lElapsedMs); //PALOFF WARN52 elapsed time is bounded above
    end;

    if Assigned(aWait) then
    begin
      lSignaled := aWait(fIdleEvent.Handle, lWaitMs);
    end else begin
      lSignaled := fIdleEvent.WaitFor(lWaitMs) = wrSignaled;
    end;
    if not lSignaled then
    begin
      Break;
    end;
  end;
  Result := IsIdle;
end;

procedure TAccessibilityDiagnosticWriter.HandleWriterException(aException: Exception);
begin
  fLastWriteError := aException.ClassName + ': ' + aException.Message;
  AddDroppedRecord;
  TInterlocked.Exchange(fWriteFailed, 1);
  TInterlocked.Exchange(fEnabled, 0);
  TInterlocked.Exchange(gDiagnosticsLogEnabled, 0);
end;

function TAccessibilityDiagnosticWriter.IsEnabled: Boolean;
begin
  Result := TInterlocked.CompareExchange(fEnabled, 0, 0) <> 0;
end;

function TAccessibilityDiagnosticWriter.IsIdle: Boolean;
begin
  Result := (CurrentProducerCount = 0) and (CurrentPendingCount = 0) and
    (TInterlocked.CompareExchange(fWriterBusy, 0, 0) = 0);
end;

function TAccessibilityDiagnosticWriter.LogFileWriteThreadId: Cardinal;
begin
  Result := fLogFileWriteThreadId;
end;

function TAccessibilityDiagnosticWriter.PendingRecordCount: Integer;
begin
  Result := CurrentPendingCount;
end;

function TAccessibilityDiagnosticWriter.WriterStarted: Boolean;
begin
  Result := fThreadStarted;
end;

procedure TAccessibilityDiagnosticWriter.Pause(aPaused: Boolean);
begin
  if aPaused then
  begin
    TInterlocked.Exchange(fPaused, 1);
    fPauseEvent.ResetEvent;
  end else begin
    TInterlocked.Exchange(fPaused, 0);
    fPauseEvent.SetEvent;
  end;
end;

procedure TAccessibilityDiagnosticWriter.ProcessEntry(const aEntry: TAccessibilityDiagnosticLogEntry);
var
  lBytes: TBytes;
  lDataLimit: Int64;
  lLine: string;
begin
  if (fFileHandle = INVALID_HANDLE_VALUE) or (TInterlocked.CompareExchange(fWriteFailed, 0, 0) <> 0) then
  begin
    AddDroppedRecord;
    Exit;
  end;

  lLine := Format('%s pid=%d tid=%d %s%s',
    [FormatDateTime('yyyy-mm-dd"T"hh:nn:ss.zzz', aEntry.Timestamp), fProcessId, aEntry.ThreadId, aEntry.Message,
    sLineBreak]);
  lBytes := TEncoding.UTF8.GetBytes(lLine);
  lDataLimit := fMaximumLogBytes - cDiagnosticsLogSummaryReserve;
  if (lDataLimit < 0) or (fBytesWritten + Length(lBytes) > lDataLimit) then
  begin
    AddDroppedRecord;
    TInterlocked.Exchange(fEnabled, 0);
    TInterlocked.Exchange(gDiagnosticsLogEnabled, 0);
    Exit;
  end;

  WriteEncodedLine(lBytes);
end;

procedure TAccessibilityDiagnosticWriter.SetMaximumLogBytes(aMaxBytes: Int64);
begin
  if IsEnabled or (fFileHandle <> INVALID_HANDLE_VALUE) then
  begin
    raise EInvalidOperation.Create('Disable diagnostics before changing the maximum log size.');
  end;
  if aMaxBytes = 0 then
  begin
    fMaximumLogBytes := cDiagnosticsLogMaximumBytes; //PALOFF WARN63 validated size constant
  end else if aMaxBytes < cDiagnosticsLogSummaryReserve then
  begin
    raise EArgumentOutOfRangeException.CreateFmt('Maximum diagnostics log size must be at least %d bytes.',
      [cDiagnosticsLogSummaryReserve]);
  end else begin
    fMaximumLogBytes := aMaxBytes;
  end;
end;

procedure TAccessibilityDiagnosticWriter.SignalIfIdle;
begin
  if IsIdle then
  begin
    fIdleEvent.SetEvent;
  end;
end;

procedure TAccessibilityDiagnosticWriter.WaitForProducers;
begin
  while CurrentProducerCount <> 0 do
  begin
    Sleep(0);
  end;
end;

procedure TAccessibilityDiagnosticWriter.WriteDroppedSummary;
var
  lDroppedCount: Int64;
  lLine: string;
begin
  lDroppedCount := TInterlocked.Exchange(fDroppedUnreportedCount, 0);
  if (lDroppedCount = 0) or (fFileHandle = INVALID_HANDLE_VALUE) or
    (TInterlocked.CompareExchange(fWriteFailed, 0, 0) <> 0) then
  begin
    Exit;
  end;

  lLine := Format('%s pid=%d tid=%d Diagnostics dropped %d record(s) because a queue or file bound was reached.%s',
    [FormatDateTime('yyyy-mm-dd"T"hh:nn:ss.zzz', Now), fProcessId, GetCurrentThreadId, lDroppedCount, sLineBreak]);
  if fBytesWritten + TEncoding.UTF8.GetByteCount(lLine) > fMaximumLogBytes then
  begin
    Exit;
  end;

  WriteLine(lLine);
end;

procedure TAccessibilityDiagnosticWriter.WriteEncodedLine(const aBytes: TBytes);
begin
  WriteAllBytes(fFileHandle, aBytes);
  Inc(fBytesWritten, Length(aBytes));
  fLogFileWriteThreadId := GetCurrentThreadId;
end;

procedure TAccessibilityDiagnosticWriter.WriteLine(const aLine: string);
begin
  WriteEncodedLine(TEncoding.UTF8.GetBytes(aLine));
end;

function JsonBoolean(aValue: Boolean): string;
begin
  if aValue then
  begin
    Result := 'true';
  end else begin
    Result := 'false';
  end;
end;

function JsonEscape(const aValue: string): string;
var
  i: Integer;
  lBuilder: TStringBuilder;
  lChar: Char;
  lLen: Integer;
  lNeedsEscape: Boolean;
  lPtr: PChar;
begin
  lLen := Length(aValue);
  if lLen = 0 then
  begin
    Exit('');
  end;

  lPtr := PChar(aValue);
  lNeedsEscape := False;
  for i := 0 to lLen - 1 do
  begin
    lChar := lPtr[i];
    if (lChar = '\') or (lChar = '"') or (Ord(lChar) < 32) then
    begin
      lNeedsEscape := True;
      Break;
    end;
  end;

  if not lNeedsEscape then
  begin
    Exit(aValue);
  end;

  lBuilder := TStringBuilder.Create(lLen + 16);
  try
    for i := 0 to lLen - 1 do
    begin
      lChar := lPtr[i];
      case lChar of
        '\':
          lBuilder.Append('\\');
        '"':
          lBuilder.Append('\"');
        #8:
          lBuilder.Append('\b');
        #9:
          lBuilder.Append('\t');
        #10:
          lBuilder.Append('\n');
        #12:
          lBuilder.Append('\f');
        #13:
          lBuilder.Append('\r');
      else
        if Ord(lChar) < 32 then
        begin
          lBuilder.Append('\u');
          lBuilder.Append(IntToHex(Ord(lChar), 4));
        end else begin
          lBuilder.Append(lChar);
        end;
      end;
    end;
    Result := lBuilder.ToString;
  finally
    lBuilder.Free;
  end;
end;

function TAccessibilityListBoxFocusMetrics.ToJson(const aScenario: string; const aSource: string): string;
begin
  Result := '{"scenario":"' + JsonEscape(aScenario) + '","source":"' + JsonEscape(aSource) + '","enabled":' +
    JsonBoolean(Enabled) + ',"focusMovementCount":' + IntToStr(FocusMovementCount) + ',"automationEventCount":' +
    IntToStr(AutomationEventCount) + ',"selectionEventCount":' + IntToStr(SelectionEventCount) +
    ',"notificationCount":' + IntToStr(NotificationCount) + ',"getFocusCount":' + IntToStr(GetFocusCount) +
    ',"getSelectionCount":' + IntToStr(GetSelectionCount) + ',"prepareChildrenCount":' +
    IntToStr(PrepareChildrenCount) + ',"visibleItemProbeCount":' + IntToStr(VisibleItemProbeCount) +
    ',"ensureItemProviderCount":' + IntToStr(EnsureItemProviderCount) + ',"createdItemProviderCount":' +
    IntToStr(CreatedItemProviderCount) + ',"itemTextProbeCount":' + IntToStr(ItemTextProbeCount) +
    ',"nativeHandlePublicationCheckCount":' + IntToStr(NativeHandlePublicationCheckCount) +
    ',"gridFocusProbeCount":' + IntToStr(GridFocusProbeCount) +
    ',"itemIndexProbeCount":' + IntToStr(ItemIndexProbeCount) +
    ',"lastElapsedTicks":' + IntToStr(LastElapsedTicks) + ',"totalElapsedTicks":' +
    IntToStr(TotalElapsedTicks) + '}';
end;

function SupplementalEventFanoutToJson(const aMetrics: TAccessibilityProviderHotspotMetrics): string;
begin
  Result := ',"supplementalUiaEventCount":' + IntToStr(aMetrics.SupplementalUiaEventCount) +
    ',"supplementalUiaAutomationEventCount":' + IntToStr(aMetrics.SupplementalUiaAutomationEventCount) +
    ',"supplementalUiaFocusEventCount":' + IntToStr(aMetrics.SupplementalUiaFocusEventCount) +
    ',"supplementalUiaSelectionEventCount":' + IntToStr(aMetrics.SupplementalUiaSelectionEventCount) +
    ',"supplementalUiaOtherAutomationEventCount":' +
    IntToStr(aMetrics.SupplementalUiaOtherAutomationEventCount) +
    ',"supplementalUiaPropertyChangedEventCount":' +
    IntToStr(aMetrics.SupplementalUiaPropertyChangedEventCount) +
    ',"supplementalUiaTogglePropertyChangedEventCount":' +
    IntToStr(aMetrics.SupplementalUiaTogglePropertyChangedEventCount) +
    ',"supplementalUiaSelectionPropertyChangedEventCount":' +
    IntToStr(aMetrics.SupplementalUiaSelectionPropertyChangedEventCount) +
    ',"supplementalUiaOtherPropertyChangedEventCount":' +
    IntToStr(aMetrics.SupplementalUiaOtherPropertyChangedEventCount) +
    ',"supplementalUiaNotificationEventCount":' +
    IntToStr(aMetrics.SupplementalUiaNotificationEventCount) +
    ',"supplementalUiaStructureChangedEventCount":' +
    IntToStr(aMetrics.SupplementalUiaStructureChangedEventCount) +
    ',"supplementalMsaaEventCount":' + IntToStr(aMetrics.SupplementalMsaaEventCount) +
    ',"supplementalMsaaFocusEventCount":' + IntToStr(aMetrics.SupplementalMsaaFocusEventCount) +
    ',"supplementalMsaaStateChangeEventCount":' + IntToStr(aMetrics.SupplementalMsaaStateChangeEventCount) +
    ',"supplementalMsaaSelectionEventCount":' + IntToStr(aMetrics.SupplementalMsaaSelectionEventCount) +
    ',"supplementalMsaaOtherEventCount":' + IntToStr(aMetrics.SupplementalMsaaOtherEventCount);
end;

function TAccessibilityProviderHotspotMetrics.ToJson(const aScenario: string; const aSource: string): string;
begin
  Result := '{"scenario":"' + JsonEscape(aScenario) + '","source":"' + JsonEscape(aSource) + '","enabled":' +
    JsonBoolean(Enabled) + ',"memoPrepareChildrenCount":' + IntToStr(MemoPrepareChildrenCount) +
    ',"memoLineProbeCount":' + IntToStr(MemoLineProbeCount) + ',"memoLineProviderCreatedCount":' +
    IntToStr(MemoLineProviderCreatedCount) + ',"memoPrepareChildrenLastElapsedTicks":' +
    IntToStr(MemoPrepareChildrenLastElapsedTicks) + ',"memoPrepareChildrenTotalElapsedTicks":' +
    IntToStr(MemoPrepareChildrenTotalElapsedTicks) + ',"stringGridRefreshCount":' +
    IntToStr(StringGridRefreshCount) + ',"stringGridCellProbeCount":' + IntToStr(StringGridCellProbeCount) +
    ',"stringGridCellProviderCreatedCount":' + IntToStr(StringGridCellProviderCreatedCount) +
    ',"stringGridRefreshScratchListAllocationCount":' +
    IntToStr(StringGridRefreshScratchListAllocationCount) +
    ',"stringGridRefreshLastElapsedTicks":' + IntToStr(StringGridRefreshLastElapsedTicks) +
    ',"stringGridRefreshTotalElapsedTicks":' + IntToStr(StringGridRefreshTotalElapsedTicks) +
    ',"stringGridCellBoundsBuildCount":' + IntToStr(StringGridCellBoundsBuildCount) +
    ',"stringGridCellBoundsCellProbeCount":' + IntToStr(StringGridCellBoundsCellProbeCount) +
    ',"stringGridCellBoundsLastElapsedTicks":' + IntToStr(StringGridCellBoundsLastElapsedTicks) +
    ',"stringGridCellBoundsTotalElapsedTicks":' + IntToStr(StringGridCellBoundsTotalElapsedTicks) +
    ',"stringGridRowRefreshCount":' + IntToStr(StringGridRowRefreshCount) +
    ',"stringGridRowProbeCount":' + IntToStr(StringGridRowProbeCount) +
    ',"stringGridRowProviderCreatedCount":' + IntToStr(StringGridRowProviderCreatedCount) +
    ',"stringGridRowRefreshScratchListAllocationCount":' +
    IntToStr(StringGridRowRefreshScratchListAllocationCount) +
    ',"stringGridRowRefreshLastElapsedTicks":' + IntToStr(StringGridRowRefreshLastElapsedTicks) +
    ',"stringGridRowRefreshTotalElapsedTicks":' + IntToStr(StringGridRowRefreshTotalElapsedTicks) +
    ',"stringGridRowBoundsBuildCount":' + IntToStr(StringGridRowBoundsBuildCount) +
    ',"stringGridRowBoundsCellProbeCount":' + IntToStr(StringGridRowBoundsCellProbeCount) +
    ',"stringGridRowBoundsLastElapsedTicks":' + IntToStr(StringGridRowBoundsLastElapsedTicks) +
    ',"stringGridRowBoundsTotalElapsedTicks":' + IntToStr(StringGridRowBoundsTotalElapsedTicks) +
    ',"stringGridRowTextBuildCount":' + IntToStr(StringGridRowTextBuildCount) +
    ',"stringGridRowTextCellProbeCount":' + IntToStr(StringGridRowTextCellProbeCount) +
    ',"stringGridRowTextHeaderProbeCount":' + IntToStr(StringGridRowTextHeaderProbeCount) +
    ',"stringGridRowTextLastElapsedTicks":' + IntToStr(StringGridRowTextLastElapsedTicks) +
    ',"stringGridRowTextTotalElapsedTicks":' + IntToStr(StringGridRowTextTotalElapsedTicks) +
    ',"tmsAdvStringGridRefreshCount":' + IntToStr(TmsAdvStringGridRefreshCount) +
    ',"tmsAdvStringGridCellProbeCount":' + IntToStr(TmsAdvStringGridCellProbeCount) +
    ',"tmsAdvStringGridCellProviderCreatedCount":' + IntToStr(TmsAdvStringGridCellProviderCreatedCount) +
    ',"tmsAdvStringGridRefreshScratchListAllocationCount":' +
    IntToStr(TmsAdvStringGridRefreshScratchListAllocationCount) +
    ',"tmsAdvStringGridRefreshLastElapsedTicks":' + IntToStr(TmsAdvStringGridRefreshLastElapsedTicks) +
    ',"tmsAdvStringGridRefreshTotalElapsedTicks":' + IntToStr(TmsAdvStringGridRefreshTotalElapsedTicks) +
    ',"listBoxGetSelectionCount":' + IntToStr(ListBoxGetSelectionCount) + ',"listBoxSelectionItemProbeCount":' +
    IntToStr(ListBoxSelectionItemProbeCount) + ',"listBoxSelectionProviderCount":' +
    IntToStr(ListBoxSelectionProviderCount) + ',"listBoxSelectionProviderListAllocationCount":' +
    IntToStr(ListBoxSelectionProviderListAllocationCount) + ',"listBoxGetSelectionLastElapsedTicks":' +
    IntToStr(ListBoxGetSelectionLastElapsedTicks) + ',"listBoxGetSelectionTotalElapsedTicks":' +
    IntToStr(ListBoxGetSelectionTotalElapsedTicks) + ',"agentBridgeChildClientOriginProbeCount":' +
    IntToStr(AgentBridgeChildClientOriginProbeCount) + ',"agentBridgeFocusProbeCount":' +
    IntToStr(AgentBridgeFocusProbeCount) + ',"agentBridgeRttiPropertyLookupCount":' +
    IntToStr(AgentBridgeRttiPropertyLookupCount) + ',"agentBridgeScreenRectProbeCount":' +
    IntToStr(AgentBridgeScreenRectProbeCount) + ',"activeVisibleTreeProbeCount":' +
    IntToStr(ActiveVisibleTreeProbeCount) + ',"vclAdapterRttiPropertyLookupCount":' +
    IntToStr(VclAdapterRttiPropertyLookupCount) + ',"hintTextPreparationCount":' +
    IntToStr(HintTextPreparationCount) + ',"providerFocusAnnouncementTextCount":' +
    IntToStr(ProviderFocusAnnouncementTextCount) + ',"providerFocusAnnouncementDetailProbeCount":' +
    IntToStr(ProviderFocusAnnouncementDetailProbeCount) +
    ',"providerFocusAnnouncementTextLastElapsedTicks":' +
    IntToStr(ProviderFocusAnnouncementTextLastElapsedTicks) +
    ',"providerFocusAnnouncementTextTotalElapsedTicks":' +
    IntToStr(ProviderFocusAnnouncementTextTotalElapsedTicks) + ',"providerNotificationCount":' +
    IntToStr(ProviderNotificationCount) + ',"providerNotificationLastElapsedTicks":' +
    IntToStr(ProviderNotificationLastElapsedTicks) + ',"providerNotificationTotalElapsedTicks":' +
    IntToStr(ProviderNotificationTotalElapsedTicks) + ',"providerEventBatchCount":' +
    IntToStr(ProviderEventBatchCount) + SupplementalEventFanoutToJson(Self) +
    ',"idleFormMarkerProbeCount":' + IntToStr(IdleProbeCounts[aipFormMarker]) +
    ',"idleLabelStateProbeCount":' + IntToStr(IdleProbeCounts[aipLabelState]) +
    ',"idlePropertySnapshotProbeCount":' + IntToStr(IdleProbeCounts[aipPropertySnapshot]) +
    ',"idleGridNameProbeCount":' + IntToStr(IdleProbeCounts[aipGridName]) +
    ',"idleGridShapeProbeCount":' + IntToStr(IdleProbeCounts[aipGridShape]) +
    ',"idleFormWalkCount":' + IntToStr(IdleProbeCounts[aipFormWalk]) +
    ',"managerHookLookupCount":' + IntToStr(ManagerHookLookupCount) +
    ',"managerHookLookupProbeCount":' + IntToStr(ManagerHookLookupProbeCount) +
    ',"managerRetainedHookPassivateCount":' + IntToStr(ManagerRetainedHookPassivateCount) +
    ',"managerRetainedHookLinearScanCount":' + IntToStr(ManagerRetainedHookLinearScanCount) +
    ',"providerBoundaryTotalElapsedTicks":' +
    IntToStr(ProviderBoundaryTotalElapsedTicks) + ',"providerCallsOffMainThread":' +
    IntToStr(ProviderCallsOffMainThread) + ',"providerChildListAllocationCount":' +
    IntToStr(ProviderChildListAllocationCount) + ',"providerRuntimeIdBlockCopyCount":' +
    IntToStr(ProviderRuntimeIdBlockCopyCount) + ',"providerRuntimeIdBlockCopyElementCount":' +
    IntToStr(ProviderRuntimeIdBlockCopyElementCount) + ',"providerRuntimeIdElementCopyCount":' +
    IntToStr(ProviderRuntimeIdElementCopyCount) + ',"providerGetBoundingRectangleCount":' +
    IntToStr(ProviderGetBoundingRectangleCount) + ',"providerGetBoundingRectangleTotalElapsedTicks":' +
    IntToStr(ProviderGetBoundingRectangleTotalElapsedTicks) + ',"providerGetFragmentRootCount":' +
    IntToStr(ProviderGetFragmentRootCount) + ',"providerGetFragmentRootTotalElapsedTicks":' +
    IntToStr(ProviderGetFragmentRootTotalElapsedTicks) + ',"providerGetHostRawElementProviderCount":' +
    IntToStr(ProviderGetHostRawElementProviderCount) + ',"providerGetHostRawElementProviderTotalElapsedTicks":' +
    IntToStr(ProviderGetHostRawElementProviderTotalElapsedTicks) + ',"providerGetPatternProviderCount":' +
    IntToStr(ProviderGetPatternProviderCount) + ',"providerGetPatternProviderTotalElapsedTicks":' +
    IntToStr(ProviderGetPatternProviderTotalElapsedTicks) + ',"providerGetPropertyValueCount":' +
    IntToStr(ProviderGetPropertyValueCount) + ',"providerGetPropertyValueTotalElapsedTicks":' +
    IntToStr(ProviderGetPropertyValueTotalElapsedTicks) + ',"providerGetProviderOptionsCount":' +
    IntToStr(ProviderGetProviderOptionsCount) + ',"providerGetProviderOptionsTotalElapsedTicks":' +
    IntToStr(ProviderGetProviderOptionsTotalElapsedTicks) + ',"providerGetRuntimeIdCount":' +
    IntToStr(ProviderGetRuntimeIdCount) + ',"providerGetRuntimeIdTotalElapsedTicks":' +
    IntToStr(ProviderGetRuntimeIdTotalElapsedTicks) + ',"providerNavigateCount":' + IntToStr(ProviderNavigateCount) +
    ',"providerNavigateTotalElapsedTicks":' + IntToStr(ProviderNavigateTotalElapsedTicks) +
    ',"providerSetFocusCount":' + IntToStr(ProviderSetFocusCount) +
    ',"providerSetFocusTotalElapsedTicks":' + IntToStr(ProviderSetFocusTotalElapsedTicks) +
    ',"providerRootElementProviderFromPointCount":' + IntToStr(ProviderRootElementProviderFromPointCount) +
    ',"providerRootElementProviderFromPointTotalElapsedTicks":' +
    IntToStr(ProviderRootElementProviderFromPointTotalElapsedTicks) + ',"providerRootGetFocusCount":' +
    IntToStr(ProviderRootGetFocusCount) + ',"providerRootGetFocusTotalElapsedTicks":' +
    IntToStr(ProviderRootGetFocusTotalElapsedTicks) + '}';
end;

procedure ReportProviderThreadViolation(const aMethodName: string; aThreadId: DWORD);
begin
  TInterlocked.Increment(gProviderCallsOffMainThread);
  if TInterlocked.CompareExchange(gProviderThreadViolationLogged, 0, 0) <> 0 then
  begin
    Exit;
  end;
  if TAccessibilityDiagnostics.Enabled and (TInterlocked.CompareExchange(gProviderThreadViolationLogged, 1, 0) = 0) then
  begin
    TAccessibilityDiagnostics.Log(Format('UI Automation provider %s called off the VCL main thread (thread %d, main thread %d).',
      [aMethodName, aThreadId, MainThreadID]));
  end;
end;

class procedure TAccessibilityDiagnostics.CheckProviderThread(const aMethodName: string);
var
  lThreadId: DWORD;
begin
  lThreadId := GetCurrentThreadId;
  if lThreadId <> MainThreadID then
  begin
    ReportProviderThreadViolation(aMethodName, lThreadId);
  end;
end;

class procedure TAccessibilityDiagnostics.Configure(const aLogFile: string);
begin
  gDiagnosticsWriterLock.BeginWrite;
  try
    if gDiagnosticsWriter <> nil then
    begin
      gDiagnosticsWriter.Configure(aLogFile);
    end;
  finally
    gDiagnosticsWriterLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.Disable;
begin
  gDiagnosticsWriterLock.BeginWrite;
  try
    if gDiagnosticsWriter <> nil then
    begin
      gDiagnosticsWriter.Disable;
    end;
  finally
    gDiagnosticsWriterLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.DisableAgentBridgePipeMetrics;
begin
  gDiagnosticsLock.BeginWrite;
  try
    gAgentBridgePipeMetricsEnabled := False;
    gAgentBridgePipeMetrics := Default(TAccessibilityAgentBridgePipeMetrics);
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
begin
  gDiagnosticsLock.BeginWrite;
  try
    gListBoxFocusMetricsEnabled := False;
    gListBoxFocusMetrics := Default(TAccessibilityListBoxFocusMetrics);
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
begin
  gDiagnosticsLock.BeginWrite;
  try
    gProviderHotspotMetricsEnabled := False;
    gProviderHotspotMetrics := Default(TAccessibilityProviderHotspotMetrics);
    gNativeLabelNameSynchronizationCount := 0;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.DisableScannerMetrics;
begin
  gDiagnosticsLock.BeginWrite;
  try
    gScannerMetricsEnabled := False;
    gScannerMetrics := Default(TAccessibilityScannerMetrics);
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class function TAccessibilityDiagnostics.AgentBridgePipeMetrics: TAccessibilityAgentBridgePipeMetrics;
begin
  gDiagnosticsLock.BeginRead;
  try
    Result := gAgentBridgePipeMetrics;
    Result.Enabled := gAgentBridgePipeMetricsEnabled;
  finally
    gDiagnosticsLock.EndRead;
  end;
end;

class function TAccessibilityDiagnostics.AgentBridgePipeMetricsEnabled: Boolean;
begin
  Result := gAgentBridgePipeMetricsEnabled;
end;

class function TAccessibilityDiagnostics.Enabled: Boolean;
begin
  Result := gDiagnosticsLogEnabled <> 0;
end;

class procedure TAccessibilityDiagnostics.EnableAgentBridgePipeMetrics;
begin
  gDiagnosticsLock.BeginWrite;
  try
    gAgentBridgePipeMetricsEnabled := True;
    gAgentBridgePipeMetrics.Enabled := True;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.EnableListBoxFocusMetrics;
begin
  gDiagnosticsLock.BeginWrite;
  try
    gListBoxFocusMetricsEnabled := True;
    gListBoxFocusMetrics.Enabled := True;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
begin
  gDiagnosticsLock.BeginWrite;
  try
    gProviderHotspotMetricsEnabled := True;
    gProviderHotspotMetrics.Enabled := True;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.EnableScannerMetrics;
begin
  gDiagnosticsLock.BeginWrite;
  try
    gScannerMetricsEnabled := True;
    gScannerMetrics.Enabled := True;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class function TAccessibilityDiagnostics.ListBoxFocusMetrics: TAccessibilityListBoxFocusMetrics;
begin
  gDiagnosticsLock.BeginRead;
  try
    Result := gListBoxFocusMetrics;
    Result.Enabled := gListBoxFocusMetricsEnabled;
  finally
    gDiagnosticsLock.EndRead;
  end;
end;

class function TAccessibilityDiagnostics.ProviderHotspotMetrics: TAccessibilityProviderHotspotMetrics;
begin
  gDiagnosticsLock.BeginRead;
  try
    Result := gProviderHotspotMetrics;
    Result.Enabled := gProviderHotspotMetricsEnabled;
    Result.ProviderCallsOffMainThread := TInterlocked.Read(gProviderCallsOffMainThread);
  finally
    gDiagnosticsLock.EndRead;
  end;
end;

class function TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled: Boolean;
begin
  Result := gProviderHotspotMetricsEnabled;
end;

class function TAccessibilityDiagnostics.ScannerMetrics: TAccessibilityScannerMetrics;
begin
  gDiagnosticsLock.BeginRead;
  try
    Result := gScannerMetrics;
    Result.Enabled := gScannerMetricsEnabled;
  finally
    gDiagnosticsLock.EndRead;
  end;
end;

class function TAccessibilityDiagnostics.ScannerMetricsEnabled: Boolean;
begin
  Result := gScannerMetricsEnabled;
end;

class function TAccessibilityDiagnostics.ListBoxFocusMetricsEnabled: Boolean;
begin
  Result := gListBoxFocusMetricsEnabled;
end;

class procedure TAccessibilityDiagnostics.RecordAgentBridgePipeRequestRead(aByteCount: Integer;
  aResizeCount: Integer; aElapsedTicks: Int64);
begin
  if not gAgentBridgePipeMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gAgentBridgePipeMetricsEnabled then
    begin
      Inc(gAgentBridgePipeMetrics.RequestReadCount);
      Inc(gAgentBridgePipeMetrics.RequestReadByteCount, aByteCount);
      Inc(gAgentBridgePipeMetrics.RequestReadResizeCount, aResizeCount);
      gAgentBridgePipeMetrics.RequestReadLastElapsedTicks := aElapsedTicks;
      Inc(gAgentBridgePipeMetrics.RequestReadTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordAgentBridgeChildClientOriginProbe;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.AgentBridgeChildClientOriginProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordAgentBridgeFocusProbe;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.AgentBridgeFocusProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.AgentBridgeRttiPropertyLookupCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordAgentBridgeScreenRectProbe;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.AgentBridgeScreenRectProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordActiveVisibleTreeProbe;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ActiveVisibleTreeProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordVclAdapterRttiPropertyLookup;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.VclAdapterRttiPropertyLookupCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

procedure EnqueueDiagnosticRecord(const aMessage: string; const aOnEnter: System.SysUtils.TProc);
begin
  if gDiagnosticsLogEnabled = 0 then
  begin
    Exit;
  end;
  if not gDiagnosticsWriterLock.TryBeginRead then
  begin
    Exit;
  end;
  try
    if gDiagnosticsWriter <> nil then
    begin
      gDiagnosticsWriter.Enqueue(aMessage, aOnEnter);
    end;
  finally
    gDiagnosticsWriterLock.EndRead;
  end;
end;

class procedure TAccessibilityDiagnostics.Log(const aMessage: string);
begin
  EnqueueDiagnosticRecord(aMessage, nil);
end;

procedure LogBoundaryFailure(const aMessage: string);
begin
  OutputDebugString(PChar(aMessage));
  TAccessibilityDiagnostics.Log(aMessage);
end;

class function TAccessibilityDiagnostics.BoundaryFailureCount: NativeUInt;
begin
  Result := gBoundaryFailureCount;
end;

procedure ReportProviderFailure(aPreviousFailures: NativeUInt; const aOperation: string; aPropagateFailure: Boolean);
begin
  // A nested framework boundary already recorded the original exception on this thread.
  if gBoundaryFailureCount = aPreviousFailures then
  begin
    Inc(gBoundaryFailureCount);
    try
      LogBoundaryFailure(aOperation + ' failed: HRESULT $8000FFFF');
    except
      // Preserve the HRESULT even if diagnostics fails.
      OutputDebugString('Accessibility provider failure logging failed.');
    end;
  end;

  if aPropagateFailure then
  begin
    // Stop fallback processing and let the outer ABI boundary return E_UNEXPECTED.
    raise EAccessibilityReportedProviderFailure.Create(aOperation + ' returned HRESULT $8000FFFF');
  end;
end;

class procedure TAccessibilityDiagnostics.CheckProviderFailure(aStatus: HResult; aPreviousFailures: NativeUInt;
  const aOperation: string; aPropagateFailure: Boolean);
begin
  if aStatus = E_UNEXPECTED then
  begin
    ReportProviderFailure(aPreviousFailures, aOperation, aPropagateFailure);
  end;
end;

class function TAccessibilityDiagnostics.ProviderCallSucceeded(aStatus: HResult; aPreviousFailures: NativeUInt;
  const aOperation: string; aPropagateFailure: Boolean): Boolean;
begin
  if aStatus = E_UNEXPECTED then
  begin
    CheckProviderFailure(aStatus, aPreviousFailures, aOperation, aPropagateFailure);
  end;
  Result := aStatus = S_OK;
end;

class procedure TAccessibilityDiagnostics.LogBoundaryException(const aBoundary: string; aError: TObject);
begin
  LogBoundaryException(aBoundary, aError, False);
end;

class procedure TAccessibilityDiagnostics.LogBoundaryException(const aBoundary: string; aError: TObject;
  aMasked: Boolean);
var
  lMessage: string;
begin
  if aError is EAccessibilityReportedProviderFailure then
  begin
    Exit;
  end;

  Inc(gBoundaryFailureCount);
  try
    lMessage := aBoundary + ' failed';
    if aError <> nil then
    begin
      lMessage := lMessage + ': ' + aError.ClassName;
      if aError is Exception then
      begin
        if aMasked then
        begin
          lMessage := lMessage + ': [masked]';
        end else begin
          lMessage := lMessage + ': ' + (aError as Exception).Message;
        end;
      end;
    end;
    LogBoundaryFailure(lMessage);
  except
    // A diagnostics failure must not replace the original boundary failure.
    OutputDebugString('Accessibility boundary exception logging failed.');
  end;
end;

class procedure TAccessibilityDiagnostics.RecordMemoPrepareChildren(aLineProbeCount: Integer; aProviderCreatedCount:
  Integer; aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.MemoPrepareChildrenCount);
      Inc(gProviderHotspotMetrics.MemoLineProbeCount, aLineProbeCount);
      Inc(gProviderHotspotMetrics.MemoLineProviderCreatedCount, aProviderCreatedCount);
      gProviderHotspotMetrics.MemoPrepareChildrenLastElapsedTicks := aElapsedTicks;
      Inc(gProviderHotspotMetrics.MemoPrepareChildrenTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderHotspotListBoxGetSelection(aItemProbeCount: Integer;
  aProviderCount: Integer; aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ListBoxGetSelectionCount);
      Inc(gProviderHotspotMetrics.ListBoxSelectionItemProbeCount, aItemProbeCount);
      Inc(gProviderHotspotMetrics.ListBoxSelectionProviderCount, aProviderCount);
      gProviderHotspotMetrics.ListBoxGetSelectionLastElapsedTicks := aElapsedTicks;
      Inc(gProviderHotspotMetrics.ListBoxGetSelectionTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderHotspotListBoxSelectionProviderListAllocation;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ListBoxSelectionProviderListAllocationCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderBoundaryCall(aCall: TAccessibilityProviderBoundaryCall);
begin
  RecordProviderBoundaryCall(aCall, 0);
end;

class procedure TAccessibilityDiagnostics.RecordHintTextPreparation;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.HintTextPreparationCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordManagerHookLookup(aProbeCount: Integer);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ManagerHookLookupCount);
      Inc(gProviderHotspotMetrics.ManagerHookLookupProbeCount, aProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordManagerRetainedHookPassivation(aLinearScanCount: Integer);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ManagerRetainedHookPassivateCount);
      Inc(gProviderHotspotMetrics.ManagerRetainedHookLinearScanCount, aLinearScanCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderFocusAnnouncementText(aDetailProbeCount: Integer);
begin
  RecordProviderFocusAnnouncementText(aDetailProbeCount, 0);
end;

class procedure TAccessibilityDiagnostics.RecordProviderFocusAnnouncementText(aDetailProbeCount: Integer;
  aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ProviderFocusAnnouncementTextCount);
      Inc(gProviderHotspotMetrics.ProviderFocusAnnouncementDetailProbeCount, aDetailProbeCount);
      if aElapsedTicks > 0 then
      begin
        gProviderHotspotMetrics.ProviderFocusAnnouncementTextLastElapsedTicks := aElapsedTicks;
        Inc(gProviderHotspotMetrics.ProviderFocusAnnouncementTextTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
      end;
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderNotification(aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ProviderNotificationCount);
      if aElapsedTicks > 0 then
      begin
        gProviderHotspotMetrics.ProviderNotificationLastElapsedTicks := aElapsedTicks;
        Inc(gProviderHotspotMetrics.ProviderNotificationTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
      end;
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordIdleProbe(aProbe: TAccessibilityIdleProbe);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.IdleProbeCounts[aProbe]);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderEventBatch;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ProviderEventBatchCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordSupplementalMsaaEvent(aEvent: Cardinal);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.SupplementalMsaaEventCount);
      case aEvent of
        EVENT_OBJECT_FOCUS:
          Inc(gProviderHotspotMetrics.SupplementalMsaaFocusEventCount);
        EVENT_OBJECT_STATECHANGE:
          Inc(gProviderHotspotMetrics.SupplementalMsaaStateChangeEventCount);
        EVENT_OBJECT_SELECTION, EVENT_OBJECT_SELECTIONADD, EVENT_OBJECT_SELECTIONREMOVE, EVENT_OBJECT_SELECTIONWITHIN:
          Inc(gProviderHotspotMetrics.SupplementalMsaaSelectionEventCount);
      else
        Inc(gProviderHotspotMetrics.SupplementalMsaaOtherEventCount);
      end;
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordSupplementalUiaAutomationEvent(aEventId: Integer);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.SupplementalUiaEventCount);
      Inc(gProviderHotspotMetrics.SupplementalUiaAutomationEventCount);
      case aEventId of
        UIA_AutomationFocusChangedEventId:
          Inc(gProviderHotspotMetrics.SupplementalUiaFocusEventCount);
        UIA_SelectionItem_ElementSelectedEventId:
          Inc(gProviderHotspotMetrics.SupplementalUiaSelectionEventCount);
      else
        Inc(gProviderHotspotMetrics.SupplementalUiaOtherAutomationEventCount);
      end;
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordSupplementalUiaNotificationEvent;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.SupplementalUiaEventCount);
      Inc(gProviderHotspotMetrics.SupplementalUiaNotificationEventCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordSupplementalUiaPropertyChangedEvent(aPropertyId: Integer);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.SupplementalUiaEventCount);
      Inc(gProviderHotspotMetrics.SupplementalUiaPropertyChangedEventCount);
      case aPropertyId of
        UIA_ToggleToggleStatePropertyId:
          Inc(gProviderHotspotMetrics.SupplementalUiaTogglePropertyChangedEventCount);
        UIA_SelectionItemIsSelectedPropertyId:
          Inc(gProviderHotspotMetrics.SupplementalUiaSelectionPropertyChangedEventCount);
      else
        Inc(gProviderHotspotMetrics.SupplementalUiaOtherPropertyChangedEventCount);
      end;
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordSupplementalUiaStructureChangedEvent;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.SupplementalUiaEventCount);
      Inc(gProviderHotspotMetrics.SupplementalUiaStructureChangedEventCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderChildListAllocation;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ProviderChildListAllocationCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderRuntimeIdBlockCopy(aElementCount: Integer);
begin
  if (aElementCount <= 0) or (not gProviderHotspotMetricsEnabled) then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ProviderRuntimeIdBlockCopyCount);
      Inc(gProviderHotspotMetrics.ProviderRuntimeIdBlockCopyElementCount, aElementCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderRuntimeIdElementCopy(aElementCount: Integer);
begin
  if (aElementCount <= 0) or (not gProviderHotspotMetricsEnabled) then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.ProviderRuntimeIdElementCopyCount, aElementCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordProviderBoundaryCall(aCall: TAccessibilityProviderBoundaryCall;
  aElapsedTicks: Int64);

  procedure AddBoundaryMetrics(var aCount: Integer; var aTotalElapsedTicks: Int64);
  begin
    Inc(aCount);
    Inc(aTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    Inc(gProviderHotspotMetrics.ProviderBoundaryTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
  end;

begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if not gProviderHotspotMetricsEnabled then
    begin
      Exit;
    end;

    case aCall of
      pbcGetBoundingRectangle:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderGetBoundingRectangleCount,
          gProviderHotspotMetrics.ProviderGetBoundingRectangleTotalElapsedTicks);
      pbcGetFragmentRoot:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderGetFragmentRootCount,
          gProviderHotspotMetrics.ProviderGetFragmentRootTotalElapsedTicks);
      pbcGetHostRawElementProvider:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderGetHostRawElementProviderCount,
          gProviderHotspotMetrics.ProviderGetHostRawElementProviderTotalElapsedTicks);
      pbcGetPatternProvider:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderGetPatternProviderCount,
          gProviderHotspotMetrics.ProviderGetPatternProviderTotalElapsedTicks);
      pbcGetPropertyValue:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderGetPropertyValueCount,
          gProviderHotspotMetrics.ProviderGetPropertyValueTotalElapsedTicks);
      pbcGetProviderOptions:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderGetProviderOptionsCount,
          gProviderHotspotMetrics.ProviderGetProviderOptionsTotalElapsedTicks);
      pbcGetRuntimeId:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderGetRuntimeIdCount,
          gProviderHotspotMetrics.ProviderGetRuntimeIdTotalElapsedTicks);
      pbcNavigate:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderNavigateCount,
          gProviderHotspotMetrics.ProviderNavigateTotalElapsedTicks);
      pbcSetFocus:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderSetFocusCount,
          gProviderHotspotMetrics.ProviderSetFocusTotalElapsedTicks);
      pbcRootElementProviderFromPoint:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderRootElementProviderFromPointCount,
          gProviderHotspotMetrics.ProviderRootElementProviderFromPointTotalElapsedTicks);
      pbcRootGetFocus:
        AddBoundaryMetrics(gProviderHotspotMetrics.ProviderRootGetFocusCount,
          gProviderHotspotMetrics.ProviderRootGetFocusTotalElapsedTicks);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordScannerFlattenedNodesBuild(aItemCount: Integer);
begin
  if not gScannerMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gScannerMetricsEnabled then
    begin
      Inc(gScannerMetrics.FlattenedNodesBuildCount);
      Inc(gScannerMetrics.FlattenedNodesBuildItemCount, aItemCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordScannerFlattenedNodesSnapshot(aItemCount: Integer);
begin
  if not gScannerMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gScannerMetricsEnabled then
    begin
      Inc(gScannerMetrics.FlattenedNodesSnapshotCount);
      Inc(gScannerMetrics.FlattenedNodesSnapshotItemCount, aItemCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordScannerRttiPropertyCacheKeyBuild;
begin
  if not gScannerMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gScannerMetricsEnabled then
    begin
      Inc(gScannerMetrics.RttiPropertyCacheKeyBuildCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordScannerRttiPropertyLookup;
begin
  if not gScannerMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gScannerMetricsEnabled then
    begin
      Inc(gScannerMetrics.RttiPropertyLookupCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordScannerSortedChildren(aItemCount: Integer; aSorted: Boolean);
begin
  if not gScannerMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gScannerMetricsEnabled then
    begin
      Inc(gScannerMetrics.SortedChildrenCallCount);
      Inc(gScannerMetrics.SortedChildrenItemCount, aItemCount);
      if aSorted then
      begin
        Inc(gScannerMetrics.SortedChildrenSortCount);
      end else begin
        Inc(gScannerMetrics.SortedChildrenAlreadyOrderedCount);
      end;
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordStringGridRefresh(aCellProbeCount: Integer; aProviderCreatedCount:
  Integer; aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.StringGridRefreshCount);
      Inc(gProviderHotspotMetrics.StringGridCellProbeCount, aCellProbeCount);
      Inc(gProviderHotspotMetrics.StringGridCellProviderCreatedCount, aProviderCreatedCount);
      gProviderHotspotMetrics.StringGridRefreshLastElapsedTicks := aElapsedTicks;
      Inc(gProviderHotspotMetrics.StringGridRefreshTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordStringGridRefreshScratchListAllocation(aCount: Integer);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.StringGridRefreshScratchListAllocationCount, aCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordStringGridCellBounds(aCellProbeCount: Integer; aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.StringGridCellBoundsBuildCount);
      Inc(gProviderHotspotMetrics.StringGridCellBoundsCellProbeCount, aCellProbeCount);
      gProviderHotspotMetrics.StringGridCellBoundsLastElapsedTicks := aElapsedTicks;
      Inc(gProviderHotspotMetrics.StringGridCellBoundsTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordStringGridRowRefresh(aRowProbeCount: Integer;
  aProviderCreatedCount: Integer; aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.StringGridRowRefreshCount);
      Inc(gProviderHotspotMetrics.StringGridRowProbeCount, aRowProbeCount);
      Inc(gProviderHotspotMetrics.StringGridRowProviderCreatedCount, aProviderCreatedCount);
      gProviderHotspotMetrics.StringGridRowRefreshLastElapsedTicks := aElapsedTicks;
      Inc(gProviderHotspotMetrics.StringGridRowRefreshTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordStringGridRowRefreshScratchListAllocation(aCount: Integer);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.StringGridRowRefreshScratchListAllocationCount, aCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordStringGridRowText(aCellProbeCount: Integer;
  aHeaderProbeCount: Integer; aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.StringGridRowTextBuildCount);
      Inc(gProviderHotspotMetrics.StringGridRowTextCellProbeCount, aCellProbeCount);
      Inc(gProviderHotspotMetrics.StringGridRowTextHeaderProbeCount, aHeaderProbeCount);
      gProviderHotspotMetrics.StringGridRowTextLastElapsedTicks := aElapsedTicks;
      Inc(gProviderHotspotMetrics.StringGridRowTextTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordStringGridRowBounds(aCellProbeCount: Integer; aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.StringGridRowBoundsBuildCount);
      Inc(gProviderHotspotMetrics.StringGridRowBoundsCellProbeCount, aCellProbeCount);
      gProviderHotspotMetrics.StringGridRowBoundsLastElapsedTicks := aElapsedTicks;
      Inc(gProviderHotspotMetrics.StringGridRowBoundsTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordTmsAdvStringGridRefreshScratchListAllocation(aCount: Integer);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.TmsAdvStringGridRefreshScratchListAllocationCount, aCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordTmsAdvStringGridRefresh(aCellProbeCount: Integer;
  aProviderCreatedCount: Integer; aElapsedTicks: Int64);
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gProviderHotspotMetrics.TmsAdvStringGridRefreshCount);
      Inc(gProviderHotspotMetrics.TmsAdvStringGridCellProbeCount, aCellProbeCount);
      Inc(gProviderHotspotMetrics.TmsAdvStringGridCellProviderCreatedCount, aProviderCreatedCount);
      gProviderHotspotMetrics.TmsAdvStringGridRefreshLastElapsedTicks := aElapsedTicks;
      Inc(gProviderHotspotMetrics.TmsAdvStringGridRefreshTotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxAutomationEvent(aEventId: Integer);
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if not gListBoxFocusMetricsEnabled then
    begin
      Exit;
    end;

    Inc(gListBoxFocusMetrics.AutomationEventCount);
    if aEventId = UIA_SelectionItem_ElementSelectedEventId then
    begin
      Inc(gListBoxFocusMetrics.SelectionEventCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxEnsureItemProvider(aCreated: Boolean);
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if not gListBoxFocusMetricsEnabled then
    begin
      Exit;
    end;

    Inc(gListBoxFocusMetrics.EnsureItemProviderCount);
    if aCreated then
    begin
      Inc(gListBoxFocusMetrics.CreatedItemProviderCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxFocusMovement(aElapsedTicks: Int64);
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if not gListBoxFocusMetricsEnabled then
    begin
      Exit;
    end;

    Inc(gListBoxFocusMetrics.FocusMovementCount);
    gListBoxFocusMetrics.LastElapsedTicks := aElapsedTicks;
    Inc(gListBoxFocusMetrics.TotalElapsedTicks, aElapsedTicks); //PALOFF WARN63 same-width counter increment
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxGetFocus;
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled then
    begin
      Inc(gListBoxFocusMetrics.GetFocusCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxGetSelection;
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled then
    begin
      Inc(gListBoxFocusMetrics.GetSelectionCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxItemTextProbe;
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled then
    begin
      Inc(gListBoxFocusMetrics.ItemTextProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxNativeHandlePublicationCheck;
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled then
    begin
      Inc(gListBoxFocusMetrics.NativeHandlePublicationCheckCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxGridFocusProbe;
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled then
    begin
      Inc(gListBoxFocusMetrics.GridFocusProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxItemIndexProbe;
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled then
    begin
      Inc(gListBoxFocusMetrics.ItemIndexProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxNotification(aDisplayStringLength: Integer);
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled and (aDisplayStringLength > 0) then
    begin
      Inc(gListBoxFocusMetrics.NotificationCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxPrepareChildren;
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled then
    begin
      Inc(gListBoxFocusMetrics.PrepareChildrenCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.RecordListBoxVisibleItemProbe;
begin
  if not gListBoxFocusMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gListBoxFocusMetricsEnabled then
    begin
      Inc(gListBoxFocusMetrics.VisibleItemProbeCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.ResetAgentBridgePipeMetrics;
var
  lEnabled: Boolean;
begin
  gDiagnosticsLock.BeginWrite;
  try
    lEnabled := gAgentBridgePipeMetricsEnabled;
    gAgentBridgePipeMetrics := Default(TAccessibilityAgentBridgePipeMetrics);
    gAgentBridgePipeMetrics.Enabled := lEnabled;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
var
  lEnabled: Boolean;
begin
  gDiagnosticsLock.BeginWrite;
  try
    lEnabled := gListBoxFocusMetricsEnabled;
    gListBoxFocusMetrics := Default(TAccessibilityListBoxFocusMetrics);
    gListBoxFocusMetrics.Enabled := lEnabled;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
var
  lEnabled: Boolean;
begin
  gDiagnosticsLock.BeginWrite;
  try
    lEnabled := gProviderHotspotMetricsEnabled;
    gProviderHotspotMetrics := Default(TAccessibilityProviderHotspotMetrics);
    gProviderHotspotMetrics.Enabled := lEnabled;
    gNativeLabelNameSynchronizationCount := 0;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnostics.ResetScannerMetrics;
var
  lEnabled: Boolean;
begin
  gDiagnosticsLock.BeginWrite;
  try
    lEnabled := gScannerMetricsEnabled;
    gScannerMetrics := Default(TAccessibilityScannerMetrics);
    gScannerMetrics.Enabled := lEnabled;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class function TAccessibilityDiagnosticsInternals.DescribeLogWriterState: string;
var
  lBusy: Boolean;
  lPaused: Boolean;
  lPending: Integer;
  lProducers: Integer;
begin
  gDiagnosticsWriterLock.BeginRead;
  try
    lPending := 0;
    lProducers := 0;
    lBusy := False;
    lPaused := False;
    if gDiagnosticsWriter <> nil then
    begin
      lPending := gDiagnosticsWriter.CurrentPendingCount;
      lProducers := gDiagnosticsWriter.CurrentProducerCount;
      lBusy := TInterlocked.CompareExchange(gDiagnosticsWriter.fWriterBusy, 0, 0) <> 0;
      lPaused := WaitForSingleObject(gDiagnosticsWriter.fPauseEvent.Handle, 0) = WAIT_TIMEOUT;
    end;
    Result := Format('Writer state: pending=%d, producers=%d, busy=%s, idle=%s, paused=%s.',
      [lPending, lProducers, BoolToStr(lBusy, True),
       BoolToStr((lPending = 0) and (lProducers = 0) and not lBusy, True), BoolToStr(lPaused, True)]);
  finally
    gDiagnosticsWriterLock.EndRead;
  end;
end;

class function TAccessibilityDiagnosticsInternals.DroppedLogRecordCount: Int64;
begin
  gDiagnosticsWriterLock.BeginRead;
  try
    if gDiagnosticsWriter <> nil then
    begin
      Exit(gDiagnosticsWriter.DroppedRecordCount);
    end;
    Result := 0;
  finally
    gDiagnosticsWriterLock.EndRead;
  end;
end;

class function TAccessibilityDiagnosticsInternals.FlushLog(aTimeoutMs: Cardinal): Boolean;
begin
  Result := FlushLogWithWait(aTimeoutMs, nil);
end;

class function TAccessibilityDiagnosticsInternals.FlushLogWithWait(aTimeoutMs: Cardinal;
  const aWait: TFunc<THandle, Cardinal, Boolean>): Boolean;
begin
  gDiagnosticsWriterLock.BeginRead;
  try
    Result := (gDiagnosticsWriter = nil) or gDiagnosticsWriter.Flush(aTimeoutMs, aWait);
  finally
    gDiagnosticsWriterLock.EndRead;
  end;
end;

class function TAccessibilityDiagnosticsInternals.LogFileWriteThreadId: Cardinal;
begin
  gDiagnosticsWriterLock.BeginRead;
  try
    if gDiagnosticsWriter <> nil then
    begin
      Exit(gDiagnosticsWriter.LogFileWriteThreadId);
    end;
    Result := 0;
  finally
    gDiagnosticsWriterLock.EndRead;
  end;
end;

class procedure TAccessibilityDiagnosticsInternals.LogWithProducerHook(const aMessage: string;
  const aOnEnter: System.SysUtils.TProc);
begin
  EnqueueDiagnosticRecord(aMessage, aOnEnter);
end;

class function TAccessibilityDiagnosticsInternals.NativeLabelNameSynchronizationCount: Integer;
begin
  gDiagnosticsLock.BeginRead;
  try
    Result := gNativeLabelNameSynchronizationCount;
  finally
    gDiagnosticsLock.EndRead;
  end;
end;

class procedure TAccessibilityDiagnosticsInternals.RecordNativeLabelNameSynchronization;
begin
  if not gProviderHotspotMetricsEnabled then
  begin
    Exit;
  end;

  gDiagnosticsLock.BeginWrite;
  try
    if gProviderHotspotMetricsEnabled then
    begin
      Inc(gNativeLabelNameSynchronizationCount);
    end;
  finally
    gDiagnosticsLock.EndWrite;
  end;
end;

class function TAccessibilityDiagnosticsInternals.PendingLogRecordCount: Integer;
begin
  gDiagnosticsWriterLock.BeginRead;
  try
    if gDiagnosticsWriter <> nil then
    begin
      Exit(gDiagnosticsWriter.PendingRecordCount);
    end;
    Result := 0;
  finally
    gDiagnosticsWriterLock.EndRead;
  end;
end;

class procedure TAccessibilityDiagnosticsInternals.PauseLogWriter(aPaused: Boolean);
var
  lWriter: TAccessibilityDiagnosticWriter;
begin
  // Do not take gDiagnosticsWriterLock: tests call PauseLogWriter(False) while Disable holds BeginWrite waiting
  // for the paused writer to drain. gDiagnosticsWriter is only replaced while idle (ReleaseIdleWriter/finalization).
  lWriter := gDiagnosticsWriter;
  if lWriter <> nil then
  begin
    lWriter.Pause(aPaused);
  end;
end;

class function TAccessibilityDiagnosticsInternals.QueueCapacity: Integer;
begin
  Result := cDiagnosticsLogQueueCapacity;
end;

class procedure TAccessibilityDiagnosticsInternals.ReleaseIdleWriter;
begin
  // Test hook: replace an idle, started writer with a fresh one, which ends its thread, so a test that started the
  // writer leaves the process as it found it. Production keeps the writer thread for the process; it never calls this.
  gDiagnosticsWriterLock.BeginWrite;
  try
    if (gDiagnosticsWriter <> nil) and gDiagnosticsWriter.WriterStarted and not gDiagnosticsWriter.IsEnabled and
      (gDiagnosticsWriter.PendingRecordCount = 0) then
    begin
      FreeAndNil(gDiagnosticsWriter);
      gDiagnosticsWriter := TAccessibilityDiagnosticWriter.Create;
    end;
  finally
    gDiagnosticsWriterLock.EndWrite;
  end;
end;

class procedure TAccessibilityDiagnosticsInternals.SetMaximumLogBytes(aMaxBytes: Int64);
begin
  gDiagnosticsWriterLock.BeginWrite;
  try
    if gDiagnosticsWriter <> nil then
    begin
      gDiagnosticsWriter.SetMaximumLogBytes(aMaxBytes);
    end;
  finally
    gDiagnosticsWriterLock.EndWrite;
  end;
end;

class function TAccessibilityDiagnosticsInternals.WriterAcceptingRecords: Boolean;
var
  lWriter: TAccessibilityDiagnosticWriter;
begin
  // Do not take gDiagnosticsWriterLock: tests poll WriterAcceptingRecords while Disable holds BeginWrite waiting
  // for a paused writer to drain.
  lWriter := gDiagnosticsWriter;
  Result := (lWriter <> nil) and lWriter.IsEnabled;
end;

class function TAccessibilityDiagnosticsInternals.WriterStarted: Boolean;
begin
  gDiagnosticsWriterLock.BeginRead;
  try
    Result := (gDiagnosticsWriter <> nil) and gDiagnosticsWriter.WriterStarted;
  finally
    gDiagnosticsWriterLock.EndRead;
  end;
end;

initialization
  gDiagnosticsWriter := TAccessibilityDiagnosticWriter.Create;

finalization
  TInterlocked.Exchange(gDiagnosticsLogEnabled, 0);
  gDiagnosticsWriterLock.BeginWrite;
  try
    FreeAndNil(gDiagnosticsWriter);
  finally
    gDiagnosticsWriterLock.EndWrite;
  end;

end.
