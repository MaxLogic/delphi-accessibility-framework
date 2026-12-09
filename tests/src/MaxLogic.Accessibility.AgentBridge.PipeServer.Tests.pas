unit MaxLogic.Accessibility.AgentBridge.PipeServer.Tests;

interface

uses
{$IFDEF DEBUG}
  System.SyncObjs,
{$ENDIF}
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('AgentBridge,AgentBridgePipeServer')]
  TAccessibilityAgentBridgePipeServerTests = class
{$IFDEF DEBUG}
  private
    fFailedWaitClicks: Integer;
    fFailedWaitClickWait: TWaitResult;
    fFailedWaitReleasesDuringClick: Integer;
    fFailedWaitResponseReceived: TEvent;
    fFailedWaitStarted: TEvent;
    procedure CountFailedWaitClick(aSender: TObject);
    procedure CheckCaptureWaitFailure(aCaptureStarted: Boolean);
    procedure CheckStopDuringCapture(aStopDuringClick: Boolean);
{$ENDIF}
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
{$IFDEF DEBUG}
    [Test]
    [Category('AgentBridge,AgentBridgeAdmission,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure DefaultAdmissionReturnsBusyWhileCaptureIsQueued;
    [TestCase('Holder completes', 'False')]
    [TestCase('Capped deadline expires', 'True')]
    [Category('AgentBridge,AgentBridgeAdmission,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure OptedInAdmissionWaitsWithinDeadline(aExpire: Boolean);
    [Test]
    [Category('AgentBridge,AgentBridgeAdmission,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure OptedInAdmissionServesOldestWaiterFirst;
    [TestCase('During admission', 'False,False')]
    [TestCase('Before dispatch', 'True,False')]
    [TestCase('During admission with unread input', 'False,True')]
    [TestCase('Before dispatch with unread input', 'True,True')]
    [Category('AgentBridge,AgentBridgeAdmission,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure DisconnectedSetTextDoesNotRunAndReleasesSlot(aQueued, aBuffered: Boolean);
    [Test]
    [Category('AgentBridge,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure StartRestoresCapacityAfterWorkerExits;
    [Test]
    [Category('AgentBridge,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure ActiveClientCompletesWhileFourIdleReadsArePending;
    [Test]
    [Category('AgentBridge,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure SaturatedPipeRejectsFloodAndReusesReleasedSlot;
    [Test]
    [Category('AgentBridge,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure StopPoolWithPendingAcceptReadWriteAndCaptures;
    [TestCase('Same pool', 'False')]
    [TestCase('Restarted pool', 'True')]
    [Category('AgentBridge,AgentBridgePipeConcurrency,AgentBridgePipeServer')]
    procedure FailedCaptureWaitKeepsAdmissionThroughRunningCallback(aRestart: Boolean);
    [Test]
    [Category('AgentBridge,AgentBridgeFailedCaptureWait,AgentBridgePipeServer')]
    procedure PipeCaptureWaitFailureCancelsPendingCapture;
    [Test]
    [Category('AgentBridge,AgentBridgeFailedCaptureWait,AgentBridgePipeServer')]
    procedure PipeCaptureWaitFailureKeepsRunningCaptureAlive;
    [Test]
    procedure PipeRemainsReachableBetweenClients;
    [Test]
    procedure StopAfterDisconnect;
    [Test]
    procedure StopBeforeFirstConnectAllowsSameNameRestart;
    [Test]
    procedure StopBeforeSubmittingRead;
    [Test]
    [Category('AgentBridge,AgentBridgePipeBounds,AgentBridgePipeServer')]
    procedure StopWhileReadIsPending;
    [Test]
    procedure StopBeforeSubmittingWrite;
    [Test]
    procedure StopWithPendingCapture;
    [Test]
    procedure StopWithRunningCapture;
    [Test]
    [Category('AgentBridgePipeBounds,AgentBridgePipeServer')]
    procedure ReadRequestAcceptsDataAt4500Milliseconds;
    [Test]
    [Category('AgentBridgePipeBounds,AgentBridgePipeServer')]
    procedure PendingResponseWriteTimesOutAndReleasesInstance;
{$ENDIF}
    [Test]
    procedure LargeRequestReadDoesNotResizeBufferPerByte;
    [Test]
    [Category('AgentBridgePipeBounds,AgentBridgePipeServer')]
    procedure MaximumSizeRequestIsAccepted;
    [TestCase('Size limit', '0')]
    [TestCase('Idle connection', '1')]
    [TestCase('Incomplete line', '2')]
    [TestCase('Carriage returns count toward limit', '3')]
    [TestCase('UTF-8 character straddles byte limit', '4')]
    [Category('AgentBridgePipeBounds,AgentBridgePipeServer')]
    procedure InvalidConnectionYieldsToNextClient(aKind: Integer);
    [Test]
    procedure PipeConnectionAcceptsSequentialRequests;
    [Test]
    procedure PipeFormMapCapturesOnMainThreadAndSerializesOnWorker;
    [Test]
    [Category('AgentBridge,A11y190,AgentBridgePipeServer')]
    procedure PipeMaskedTextReadbackIsRequestLocal;
    [Test]
    procedure PipeRoundTripExecutesBridgeOnMainThread;
    [Test]
    procedure PipeRestartsWithSameNameAfterStop;
    [TestCase('SingleInstance', '1')]
    [TestCase('MultipleInstances', '2')]
    procedure PipeStartReportsNameAlreadyInUse(aInstanceLimit: Integer);
    [Test]
    [Category('AgentBridge,AgentBridgeModalWorkflow,AgentBridgePipeServer')]
    procedure SynchronousPipeClickWaitsForModalDismissal;
    [Test]
    [Category('AgentBridge,AgentBridgeModalWorkflow,AgentBridgePipeServer')]
    procedure QueuedPipeInvokeControlsOpenModalOnSameConnection;
  end;

implementation

uses
  System.Classes, System.Diagnostics, System.JSON, {$IFNDEF DEBUG}System.SyncObjs,{$ENDIF} System.SysUtils,
  Winapi.Messages, Winapi.Windows,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.AgentBridge.PipeServer,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.TestProcessState;

const
{$IFDEF DEBUG}
  cPipeBufferSize = 65536;
{$ENDIF}
  cRequestLimitBytes = 1048576;

type
  TAgentBridgeModalController = class
  private
    fCurrentModalHandle: HWND;
    fLastModalHandle: HWND;
    fModalReady: TEvent;
  public
    constructor Create(aModalReady: TEvent);
    procedure OpenModal(aSender: TObject);
    property CurrentModalHandle: HWND read fCurrentModalHandle;
    property LastModalHandle: HWND read fLastModalHandle;
  end;

constructor TAgentBridgeModalController.Create(aModalReady: TEvent);
begin
  inherited Create;
  fModalReady := aModalReady;
end;

procedure TAgentBridgeModalController.OpenModal(aSender: TObject);
var
  lButton: TButton;
  lForm: TForm;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'BridgeQueuedModalForm';
    lForm.Caption := 'Bridge queued modal form';
    lButton := TButton.Create(lForm);
    lButton.Name := 'ModalOkButton';
    lButton.Caption := 'OK';
    lButton.ModalResult := mrOk;
    lButton.Parent := lForm;
    lForm.HandleNeeded;
    fCurrentModalHandle := lForm.Handle;
    fLastModalHandle := fCurrentModalHandle;
    fModalReady.SetEvent;
    lForm.ShowModal;
  finally
    fCurrentModalHandle := 0;
    lForm.Free;
  end;
end;

function JsonObjectFrom(const aText: string): TJSONObject;
var
  lValue: TJSONValue;
begin
  lValue := TJSONObject.ParseJSONValue(aText, True, True);
  Assert.IsNotNull(lValue, 'JSON response was empty.');
  Assert.IsTrue(lValue is TJSONObject, 'JSON response is not an object: ' + aText);
  Result := lValue as TJSONObject;
end;

function JsonText(aObject: TJSONObject; const aName: string): string;
var
  lValue: TJSONValue;
begin
  lValue := aObject.GetValue(aName);
  Assert.IsNotNull(lValue, 'Missing text value: ' + aName);
  Result := lValue.Value;
end;

function JsonInt64(aObject: TJSONObject; const aName: string): Int64;
begin
  Result := StrToInt64(JsonText(aObject, aName));
end;

function ReadPipeLine(aPipe: THandle): string;
var
  i: Integer;
  lBuffer: array[0..255] of Byte;
  lBytes: TBytes;
  lBytesRead: DWORD;
  lLength: Integer;
begin
  Result := '';
  SetLength(lBytes, 0);
  while True do
  begin
    if not ReadFile(aPipe, lBuffer, SizeOf(lBuffer), lBytesRead, nil) then
    begin
      RaiseLastOSError;
    end;

    for i := 0 to Pred(lBytesRead) do
    begin
      if lBuffer[i] = 10 then
      begin
        Exit(TEncoding.UTF8.GetString(lBytes));
      end;

      if lBuffer[i] <> 13 then
      begin
        lLength := Length(lBytes);
        SetLength(lBytes, Succ(lLength));
        lBytes[lLength] := lBuffer[i];
      end;
    end;
  end;
end;

function OpenPipeHandle(const aPipePath: string): THandle;
begin
  Result := CreateFile(PChar(aPipePath), GENERIC_READ or GENERIC_WRITE, 0, nil, OPEN_EXISTING,
    FILE_ATTRIBUTE_NORMAL, 0);
end;

function OpenPipe(const aPipeName: string): THandle;
var
  lPipePath: string;
begin
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(aPipeName);
  if not WaitNamedPipe(PChar(lPipePath), 5000) then
  begin
    RaiseLastOSError;
  end;

  Result := OpenPipeHandle(lPipePath);
  if Result = INVALID_HANDLE_VALUE then
  begin
    RaiseLastOSError;
  end;
end;

procedure WritePipeLine(aPipe: THandle; const aRequest: string);
var
  lBytes: TBytes;
  lBytesWritten: DWORD;
begin
  lBytes := TEncoding.UTF8.GetBytes(aRequest + #10);
  if (Length(lBytes) > 0) and
    not WriteFile(aPipe, lBytes[0], DWORD(Length(lBytes)), lBytesWritten, nil) then
  begin
    RaiseLastOSError;
  end;
end;

function ExchangePipeLine(aPipe: THandle; const aRequest: string): string;
begin
  WritePipeLine(aPipe, aRequest);
  Result := ReadPipeLine(aPipe);
end;

function ResponseText(const aResponse: string; const aName: string): string;
var
  lJson: TJSONValue;
  lValue: TJSONValue;
begin
  lJson := TJSONObject.ParseJSONValue(aResponse, True, True);
  try
    if not (lJson is TJSONObject) then
    begin
      raise EInvalidOperation.Create('Pipe response is not a JSON object.');
    end;
    lValue := TJSONObject(lJson).GetValue(aName); //PALOFF STWA6 guarded by is TJSONObject
    if lValue = nil then
    begin
      raise EInvalidOperation.Create('Pipe response is missing ' + aName + '.');
    end;
    Result := lValue.Value;
  finally
    lJson.Free;
  end;
end;

procedure PumpUntilSignaled(aEvent: TEvent; aTimeoutMs: Int64; const aFailureMessage: string);
var
  lStopwatch: TStopwatch;
begin
  lStopwatch := TStopwatch.StartNew;
  while aEvent.WaitFor(10) = TWaitResult.wrTimeout do
  begin
    CheckSynchronize(10);
    Application.ProcessMessages;
    if lStopwatch.ElapsedMilliseconds >= aTimeoutMs then
    begin
      Assert.Fail(aFailureMessage);
    end;
  end;
  CheckSynchronize(10);
  Application.ProcessMessages;
end;

procedure CancelAndJoinWorker(var aThread: TThread; aCancelIo: Boolean);
var
  lStopwatch: TStopwatch;
  lWaitResult: DWORD;
begin
  if aThread = nil then
  begin
    Exit;
  end;

  aThread.Terminate;
  if aCancelIo then
  begin
    CancelSynchronousIo(aThread.Handle);
  end;
  lStopwatch := TStopwatch.StartNew;
  while (WaitForSingleObject(aThread.Handle, 0) = WAIT_TIMEOUT) and
    (lStopwatch.ElapsedMilliseconds < 2000) do
  begin
    CheckSynchronize(10);
    Application.ProcessMessages;
  end;
  if WaitForSingleObject(aThread.Handle, 0) = WAIT_TIMEOUT then
  begin
    // Last-resort test cleanup keeps our runner bounded after a broken pipe or synchronization path.
    if not Winapi.Windows.TerminateThread(aThread.Handle, ERROR_CANCELLED) then
    begin
      RaiseLastOSError;
    end;
  end;
  lWaitResult := WaitForSingleObject(aThread.Handle, 2000);
  if lWaitResult <> WAIT_OBJECT_0 then
  begin
    raise EInvalidOperation.CreateFmt('Worker thread did not terminate; wait result %d.', [lWaitResult]);
  end;
  aThread.Free;
  aThread := nil;
end;

// Send the request before starting a read on the same synchronous handle.
function StartPipeResponseReader(aPipe: THandle; aDone: TEvent; const aReceive: TProc<string>): TThread;
var
  lReceive: TProc<string>;
begin
  lReceive := aReceive;
  Result := TThread.CreateAnonymousThread(
    procedure
    begin
      try
        lReceive(ReadPipeLine(aPipe));
      finally
        aDone.SetEvent;
      end;
    end);
  Result.FreeOnTerminate := False;
  try
    Result.Start;
  except
    Result.Free;
    raise;
  end;
end;

procedure StopPipeServerBounded;
var
  lDone: TEvent;
  lError: string;
  lStopwatch: TStopwatch;
  lThread: TThread;
  lTimedOut: Boolean;
begin
  lDone := TEvent.Create(nil, True, False, '');
  lThread := TThread.CreateAnonymousThread(
    procedure
    begin
      try
        TAccessibilityAgentBridgePipeServer.Stop;
      except
        on lException: Exception do
        begin
          lError := lException.ClassName + ': ' + lException.Message;
        end;
      end;
      lDone.SetEvent;
    end);
  lThread.FreeOnTerminate := False;
  try
    lThread.Start;
    lStopwatch := TStopwatch.StartNew;
    while (lDone.WaitFor(10) = TWaitResult.wrTimeout) and
      (lStopwatch.ElapsedMilliseconds < 5000) do
    begin
      CheckSynchronize(10);
      Application.ProcessMessages;
    end;
    lTimedOut := lDone.WaitFor(0) = TWaitResult.wrTimeout;
    CancelAndJoinWorker(lThread, False);
    if lTimedOut then
    begin
      raise EInvalidOperation.Create('Timed out while stopping the modal test pipe server.');
    end;
    if lError <> '' then
    begin
      raise EInvalidOperation.Create(lError);
    end;
  finally
    CancelAndJoinWorker(lThread, False);
    lDone.Free;
  end;
end;

function RequestPipeLine(const aPipeName: string; const aRequest: string): string;
var
  lBytes: TBytes;
  lBytesWritten: DWORD;
  lPipe: THandle;
  lPipePath: string;
begin
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(aPipeName);
  if not WaitNamedPipe(PChar(lPipePath), 5000) then
  begin
    RaiseLastOSError;
  end;

  lPipe := CreateFile(PChar(lPipePath), GENERIC_READ or GENERIC_WRITE, 0, nil, OPEN_EXISTING,
    FILE_ATTRIBUTE_NORMAL, 0);
  if lPipe = INVALID_HANDLE_VALUE then
  begin
    RaiseLastOSError;
  end;

  try
    lBytes := TEncoding.UTF8.GetBytes(aRequest + #10);
    if (Length(lBytes) > 0) and not WriteFile(lPipe, lBytes[0], DWORD(Length(lBytes)), lBytesWritten, nil) then
    begin
      RaiseLastOSError;
    end;
    Result := ReadPipeLine(lPipe);
  finally
    CloseHandle(lPipe);
  end;
end;

function RequestPipeLines(const aPipeName: string; const aRequests: array of string): TArray<string>;
var
  i: Integer;
  lBytes: TBytes;
  lBytesWritten: DWORD;
  lPipe: THandle;
  lPipePath: string;
begin
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(aPipeName);
  if not WaitNamedPipe(PChar(lPipePath), 5000) then
  begin
    RaiseLastOSError;
  end;

  lPipe := CreateFile(PChar(lPipePath), GENERIC_READ or GENERIC_WRITE, 0, nil, OPEN_EXISTING,
    FILE_ATTRIBUTE_NORMAL, 0);
  if lPipe = INVALID_HANDLE_VALUE then
  begin
    RaiseLastOSError;
  end;

  try
    SetLength(Result, Length(aRequests));
    for i := 0 to Pred(Length(aRequests)) do
    begin
      lBytes := TEncoding.UTF8.GetBytes(aRequests[i] + #10);
      if (Length(lBytes) > 0) and not WriteFile(lPipe, lBytes[0], DWORD(Length(lBytes)), lBytesWritten, nil) then
      begin
        RaiseLastOSError;
      end;
      Result[i] := ReadPipeLine(lPipe);
    end;
  finally
    CloseHandle(lPipe);
  end;
end;

function RequestPipeLineFromWorker(const aPipeName: string; const aRequest: string): string;
var
  lDone: TEvent;
  lError: string;
  lResponse: string;
  lStopwatch: TStopwatch;
  lThread: TThread;
begin
  lDone := TEvent.Create(nil, True, False, '');
  try
    lThread := TThread.CreateAnonymousThread(
      procedure
      begin
        try
          lResponse := RequestPipeLine(aPipeName, aRequest);
        except
          on lException: Exception do
          begin
            lError := lException.ClassName + ': ' + lException.Message;
          end;
        end;
        lDone.SetEvent;
      end);
    lThread.FreeOnTerminate := False;
    try
      lThread.Start;
      lStopwatch := TStopwatch.StartNew;
      while lDone.WaitFor(10) = TWaitResult.wrTimeout do
      begin
        CheckSynchronize(10);
        if lStopwatch.ElapsedMilliseconds > 5000 then
        begin
          Assert.Fail('Timed out waiting for named pipe response.');
        end;
      end;
      CheckSynchronize(10);
      lThread.WaitFor;
    finally
      lThread.Free;
    end;

    Assert.AreEqual('', lError);
    Result := lResponse;
  finally
    lDone.Free;
  end;
end;

function RequestPipeLinesFromWorker(const aPipeName: string; const aRequests: array of string): TArray<string>;
var
  i: Integer;
  lDone: TEvent;
  lError: string;
  lRequests: TArray<string>;
  lResponses: TArray<string>;
  lStopwatch: TStopwatch;
  lThread: TThread;
begin
  SetLength(lRequests, Length(aRequests));
  for i := 0 to Pred(Length(aRequests)) do
  begin
    lRequests[i] := aRequests[i];
  end;

  lDone := TEvent.Create(nil, True, False, '');
  try
    lThread := TThread.CreateAnonymousThread(
      procedure
      begin
        try
          lResponses := RequestPipeLines(aPipeName, lRequests);
        except
          on lException: Exception do
          begin
            lError := lException.ClassName + ': ' + lException.Message;
          end;
        end;
        lDone.SetEvent;
      end);
    lThread.FreeOnTerminate := False;
    try
      lThread.Start;
      lStopwatch := TStopwatch.StartNew;
      while lDone.WaitFor(10) = TWaitResult.wrTimeout do
      begin
        CheckSynchronize(10);
        if lStopwatch.ElapsedMilliseconds > 5000 then
        begin
          Assert.Fail('Timed out waiting for named pipe responses.');
        end;
      end;
      CheckSynchronize(10);
      lThread.WaitFor;
    finally
      lThread.Free;
    end;

    Assert.AreEqual('', lError);
    Result := lResponses;
  finally
    lDone.Free;
  end;
end;

{$IFDEF DEBUG}
const
  cStopTestBoundMs = 1000;
  cStopTestSetupMs = 5000;

type
  TPipeStopClick = class
  public
    ClickDone: TEvent;
    Count: Integer;
    StopWorker: TThread;
    StopWait: DWORD;
    procedure Click(aSender: TObject);
  end;

procedure TPipeStopClick.Click(aSender: TObject);
begin
  Inc(Count);
  if StopWorker <> nil then
  begin
    StopWorker.Start;
    StopWait := WaitForSingleObject(StopWorker.Handle, cStopTestBoundMs);
  end;
  ClickDone.SetEvent;
end;

function CreateStopWorker: TThread;
begin
  Result := TThread.CreateAnonymousThread(
    procedure
    begin
      TAccessibilityAgentBridgePipeServer.Stop;
    end);
  Result.FreeOnTerminate := False;
end;

procedure CheckStopAtPipePoint(aPoint: TAgentBridgePipeTestPoint);
var
  lPipe: THandle;
  lPipeName: string;
  lRequest: string;
  lReleasePoint: TEvent;
  lStepReached: TEvent;
  lStopRequested: TEvent;
  lStopWait: DWORD;
  lStopWorker: TThread;
  lWakePipe: THandle;
begin
  lPipe := INVALID_HANDLE_VALUE;
  lPipeName := Format('MaxLogicA11yBridgeStopPoint.%d.%d', [GetCurrentProcessId, Ord(aPoint)]);
  lReleasePoint := TEvent.Create(nil, True, False, '');
  lStepReached := TEvent.Create(nil, True, False, '');
  lStopRequested := TEvent.Create(nil, True, False, '');
  lStopWorker := nil;
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aReached: TAgentBridgePipeTestPoint)
      begin
        if aReached = ptStopRequested then
        begin
          lStopRequested.SetEvent;
        end else if aReached = aPoint then
        begin
          lStepReached.SetEvent;
          lReleasePoint.WaitFor(2 * cStopTestSetupMs);
        end;
      end);

    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lPipe := OpenPipe(lPipeName);
    case aPoint of
      ptAfterDisconnect:
        begin
          CloseHandle(lPipe);
          lPipe := INVALID_HANDLE_VALUE;
        end;
      ptBeforeWrite:
        begin
          // Use a legal request whose error response cannot fit in the outbound pipe buffer.
          lRequest := '{"cmd":"' + StringOfChar('x', cPipeBufferSize - Length('{"cmd":""}')) + '"}';
          Assert.IsTrue(TEncoding.UTF8.GetByteCount(TAccessibilityAgentBridge.Execute(lRequest)) + 1 >
            cPipeBufferSize, 'The unread response must exceed the outgoing pipe buffer.');
          WritePipeLine(lPipe, lRequest);
        end;
    end;
    if aPoint = ptBeforeWrite then
    begin
      PumpUntilSignaled(lStepReached, cStopTestSetupMs, 'Pipe worker did not reach the write checkpoint.');
    end else begin
      Assert.IsTrue(lStepReached.WaitFor(cStopTestSetupMs) = TWaitResult.wrSignaled,
        'Pipe worker did not reach the stop checkpoint.');
    end;

    lStopWorker := CreateStopWorker;
    lStopWorker.Start;
    Assert.IsTrue(lStopRequested.WaitFor(cStopTestSetupMs) = TWaitResult.wrSignaled,
      'Stop did not request cancellation.');
    lReleasePoint.SetEvent;
    lStopWait := WaitForSingleObject(lStopWorker.Handle, cStopTestBoundMs);
    if lStopWait = WAIT_TIMEOUT then
    begin
      // Release the old synchronous I/O so RED exits with an assertion and no stranded server.
      if aPoint = ptAfterDisconnect then
      begin
        lWakePipe := OpenPipe(lPipeName);
        CloseHandle(lWakePipe);
      end else begin
        CloseHandle(lPipe);
        lPipe := INVALID_HANDLE_VALUE;
      end;
      Assert.AreEqual(DWORD(WAIT_OBJECT_0), WaitForSingleObject(lStopWorker.Handle, cStopTestSetupMs),
        'Stop did not finish after releasing the client-side block.');
    end;
    Assert.AreEqual(DWORD(WAIT_OBJECT_0), lStopWait, 'Stop timed out after the pipe worker resumed.');
    Assert.IsNull(lStopWorker.FatalException);
  finally
    lReleasePoint.SetEvent;
    if lPipe <> INVALID_HANDLE_VALUE then
    begin
      CloseHandle(lPipe);
    end;
    if lStopWorker = nil then
    begin
      StopPipeServerBounded;
    end else begin
      CancelAndJoinWorker(lStopWorker, False);
    end;
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lStopRequested.Free;
    lStepReached.Free;
    lReleasePoint.Free;
  end;
end;

type
  TParkedPipeReads = class
  private
    fHandles: TArray<THandle>;
    fEntered: TEvent;
    fExited: Integer;
    fNext: Integer;
    fRelease: TArray<TEvent>;
  public
    constructor Create(aCount: Integer);
    destructor Destroy; override;
    procedure Connect(const aPipeName: string);
    procedure ParkNextRead;
    function ReleasedCount: Integer;
    procedure RequireConnectedInstances(aExpectedCount: DWORD);
    procedure RequireDisconnected(aIndex: Integer);
    procedure ReleaseAll;
    procedure ReleaseSlot(aIndex: Integer);
  end;

constructor TParkedPipeReads.Create(aCount: Integer);
begin
  inherited Create;
  fEntered := TEvent.Create(nil, False, False, '');
  SetLength(fHandles, aCount);
  SetLength(fRelease, aCount);
  for var i := 0 to High(fRelease) do
  begin
    fRelease[i] := TEvent.Create(nil, True, False, '');
  end;
end;

destructor TParkedPipeReads.Destroy;
var
  lRelease: TEvent;
begin
  for var i := 0 to High(fHandles) do
  begin
    if fHandles[i] <> 0 then
    begin
      CloseHandle(fHandles[i]);
    end;
  end;
  for lRelease in fRelease do
  begin
    lRelease.Free;
  end;
  fEntered.Free;
  inherited Destroy;
end;

procedure TParkedPipeReads.Connect(const aPipeName: string);
var
  lHandle: THandle;
  lPipePath: string;
begin
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(aPipeName);
  for var i := 0 to High(fHandles) do
  begin
    lHandle := OpenPipeHandle(lPipePath);
    Assert.IsTrue(lHandle <> INVALID_HANDLE_VALUE, Format('The server refused idle client %d.', [i + 1]));
    fHandles[i] := lHandle;
    Assert.AreEqual(TWaitResult.wrSignaled, fEntered.WaitFor(cStopTestSetupMs), 'Idle read did not become pending.');
  end;
end;

procedure TParkedPipeReads.ParkNextRead;
var
  lIndex: Integer;
begin
  lIndex := Pred(TInterlocked.Increment(fNext));
  if lIndex < Length(fRelease) then
  begin
    fEntered.SetEvent;
    fRelease[lIndex].WaitFor(3 * cStopTestSetupMs);
    TInterlocked.Increment(fExited);
  end;
end;

function TParkedPipeReads.ReleasedCount: Integer;
begin
  Result := TInterlocked.CompareExchange(fExited, 0, 0);
end;

procedure TParkedPipeReads.RequireConnectedInstances(aExpectedCount: DWORD);
var
  lInstanceCount: DWORD;
begin
  Assert.AreEqual(0, ReleasedCount, 'An idle read ended before its slot was released.');
  for var i := 0 to High(fHandles) do
  begin
    Assert.IsTrue(PeekNamedPipe(fHandles[i], nil, 0, nil, nil, nil), Format('Idle client %d disconnected.', [i + 1]));
    lInstanceCount := 0;
    Assert.IsTrue(GetNamedPipeHandleState(fHandles[i], nil, @lInstanceCount, nil, nil, nil, 0),
      Format('Could not query pipe instances from idle client %d.', [i + 1]));
    Assert.AreEqual(aExpectedCount, lInstanceCount, 'The current server instance count changed.');
  end;
end;

procedure TParkedPipeReads.RequireDisconnected(aIndex: Integer);
begin
  Assert.IsFalse(PeekNamedPipe(fHandles[aIndex], nil, 0, nil, nil, nil), 'Stop left a connected idle client.');
end;

procedure TParkedPipeReads.ReleaseAll;
var
  lRelease: TEvent;
begin
  for lRelease in fRelease do
  begin
    lRelease.SetEvent;
  end;
end;

procedure TParkedPipeReads.ReleaseSlot(aIndex: Integer);
begin
  CloseHandle(fHandles[aIndex]);
  fHandles[aIndex] := 0;
  fRelease[aIndex].SetEvent;
end;

procedure TAccessibilityAgentBridgePipeServerTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAccessibilityAgentBridgePipeServerTests.DefaultAdmissionReturnsBusyWhileCaptureIsQueued;
var
  lCaptureQueued: TEvent;
  lDone: TEvent;
  lHolder: THandle;
  lPipe: THandle;
  lPipeName: string;
  lReader: TThread;
  lResponse: string;
begin
  lHolder := 0;
  lPipe := 0;
  lReader := nil;
  lCaptureQueued := TEvent.Create(nil, True, False, '');
  lDone := TEvent.Create(nil, True, False, '');
  try
    TThread.OnSynchronize :=
      procedure(aThreadId: TThreadID; var aQueueEvent, aForceQueue: Boolean;
        var aMethod: TThreadMethod; var aProcedure: TThreadProcedure)
      begin
        if aQueueEvent and aForceQueue and Assigned(aProcedure) then
        begin
          lCaptureQueued.SetEvent;
        end;
      end;
    lPipeName := Format('MaxLogicA11yBridgeDefaultAdmission.%d', [GetCurrentProcessId]);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lHolder := OpenPipe(lPipeName);
    WritePipeLine(lHolder, '{"cmd":"hello"}');
    Assert.AreEqual(wrSignaled, lCaptureQueued.WaitFor(cStopTestSetupMs), 'Holder did not queue a capture.');
    lPipe := OpenPipe(lPipeName);
    WritePipeLine(lPipe, '{"cmd":"hello"}');
    lReader := StartPipeResponseReader(lPipe, lDone,
      procedure(aResponse: string)
      begin
        lResponse := aResponse;
      end);
    // The holder cannot finish while this main-thread wait is in progress.
    Assert.AreEqual(wrSignaled, lDone.WaitFor(cStopTestSetupMs), 'Busy response waited for the holder.');
    Assert.IsNull(lReader.FatalException);
    Assert.AreEqual('false', ResponseText(lResponse, 'ok'), lResponse);
    Assert.AreEqual('bridge_busy', ResponseText(lResponse, 'errorCode'), lResponse);
  finally
    CancelAndJoinWorker(lReader, False);
    if lPipe <> 0 then
    begin
      CloseHandle(lPipe);
    end;
    if lHolder <> 0 then
    begin
      CloseHandle(lHolder);
    end;
    StopPipeServerBounded;
    TThread.OnSynchronize := nil;
    CheckSynchronize;
    lDone.Free;
    lCaptureQueued.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.OptedInAdmissionWaitsWithinDeadline(aExpire: Boolean);
var
  lAdmissionWait: TEvent;
  lCaptureQueued: TEvent;
  lDone: TEvent;
  lHolder: THandle;
  lPipe: THandle;
  lPipeName: string;
  lReader: TThread;
  lResponse: string;
begin
  lHolder := 0;
  lPipe := 0;
  lReader := nil;
  lAdmissionWait := TEvent.Create(nil, True, False, '');
  lCaptureQueued := TEvent.Create(nil, True, False, '');
  lDone := TEvent.Create(nil, True, False, '');
  try
    TThread.OnSynchronize :=
      procedure(aThreadId: TThreadID; var aQueueEvent, aForceQueue: Boolean;
        var aMethod: TThreadMethod; var aProcedure: TThreadProcedure)
      begin
        if aQueueEvent and aForceQueue and Assigned(aProcedure) then
        begin
          lCaptureQueued.SetEvent;
        end;
      end;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(
      procedure
      begin
        lAdmissionWait.SetEvent;
      end);
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionElapsed(
      function: Int64
      begin
        Result := 5000 * Ord(aExpire);
      end);
    lPipeName := Format('MaxLogicA11yBridgeWaitAdmission.%d', [GetCurrentProcessId]);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lHolder := OpenPipe(lPipeName);
    WritePipeLine(lHolder, '{"cmd":"hello"}');
    Assert.AreEqual(wrSignaled, lCaptureQueued.WaitFor(cStopTestSetupMs), 'Holder did not queue a capture.');
    lPipe := OpenPipe(lPipeName);
    WritePipeLine(lPipe, '{"cmd":"hello","admissionWaitMs":9000}');
    lReader := StartPipeResponseReader(lPipe, lDone,
      procedure(aResponse: string)
      begin
        lResponse := aResponse;
      end);
    Assert.AreEqual(wrSignaled, lAdmissionWait.WaitFor(cStopTestSetupMs), 'The second request never waited.');
    if aExpire then
    begin
      Assert.AreEqual(wrSignaled, lDone.WaitFor(cStopTestSetupMs), 'No response at the capped deadline.');
      Assert.AreEqual('bridge_busy', ResponseText(lResponse, 'errorCode'), lResponse);
    end else begin
      Assert.AreEqual(wrTimeout, lDone.WaitFor(0), 'The opted-in request replied while admission was held.');
      PumpUntilSignaled(lDone, cStopTestSetupMs, 'The request did not run after the holder finished.');
      Assert.AreEqual('hello', ResponseText(lResponse, 'cmd'), lResponse);
      Assert.AreEqual('true', ResponseText(lResponse, 'ok'), lResponse);
    end;
    Assert.IsNull(lReader.FatalException);
  finally
    CancelAndJoinWorker(lReader, True);
    if lPipe <> 0 then
    begin
      CloseHandle(lPipe);
    end;
    if lHolder <> 0 then
    begin
      CloseHandle(lHolder);
    end;
    StopPipeServerBounded;
    TThread.OnSynchronize := nil;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(nil);
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionElapsed(nil);
    CheckSynchronize;
    lDone.Free;
    lCaptureQueued.Free;
    lAdmissionWait.Free;
  end;
end;

type
  TPausedDispatchEvent = class(TEvent)
  public
    class var fEntered: TEvent;
    class var fResume: TEvent;
    function WaitFor(aTimeout: Cardinal): TWaitResult; overload; override;
  end;

function TPausedDispatchEvent.WaitFor(aTimeout: Cardinal): TWaitResult;
begin
  fEntered.SetEvent;
  fResume.WaitFor(cStopTestSetupMs);
  Result := inherited WaitFor(aTimeout);
end;

procedure TAccessibilityAgentBridgePipeServerTests.OptedInAdmissionServesOldestWaiterFirst;
const
  cWaitingRequest = '{"cmd":"hello","admissionWaitMs":5000}';
var
  lCaptureQueued: TEvent;
  lDone: array[0..2] of TEvent;
  lFirstWaiting: TEvent;
  lPipeName: string;
  lPipes: array[0..2] of THandle;
  lReaders: array[0..2] of TThread;
  lReleaseFirst: TEvent;
  lResponses: array[0..2] of string;
  lSecondWaiting: TEvent;
  lWaitCount: Integer;

  procedure StartRequest(aIndex: Integer; const aRequest: string);
  begin
    lPipes[aIndex] := OpenPipe(lPipeName);
    WritePipeLine(lPipes[aIndex], aRequest);
    lReaders[aIndex] := StartPipeResponseReader(lPipes[aIndex], lDone[aIndex],
      procedure(aResponse: string)
      begin
        lResponses[aIndex] := aResponse;
      end);
  end;

begin
  lWaitCount := 0;
  lCaptureQueued := nil;
  lFirstWaiting := nil;
  lSecondWaiting := nil;
  lReleaseFirst := nil;
  for var i := 0 to High(lPipes) do
  begin
    lPipes[i] := 0;
    lReaders[i] := nil;
    lDone[i] := nil;
  end;
  try
    lCaptureQueued := TEvent.Create(nil, False, False, '');
    lFirstWaiting := TEvent.Create(nil, True, False, '');
    lSecondWaiting := TEvent.Create(nil, True, False, '');
    lReleaseFirst := TEvent.Create(nil, True, False, '');
    for var i := 0 to High(lDone) do
    begin
      lDone[i] := TEvent.Create(nil, True, False, '');
    end;
    TThread.OnSynchronize :=
      procedure(aThreadId: TThreadID; var aQueueEvent, aForceQueue: Boolean;
        var aMethod: TThreadMethod; var aProcedure: TThreadProcedure)
      begin
        if aQueueEvent and aForceQueue and Assigned(aProcedure) then
        begin
          lCaptureQueued.SetEvent;
        end;
      end;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(
      procedure
      begin
        case TInterlocked.Increment(lWaitCount) of
          1:
            begin
              lFirstWaiting.SetEvent;
              lReleaseFirst.WaitFor(cStopTestSetupMs);
            end;
          2: lSecondWaiting.SetEvent;
        end;
      end);
    lPipeName := Format('MaxLogicA11yBridgeAdmissionOrder.%d', [GetCurrentProcessId]);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    StartRequest(0, '{"cmd":"hello"}');
    Assert.AreEqual(wrSignaled, lCaptureQueued.WaitFor(cStopTestSetupMs), 'Holder did not queue a capture.');
    StartRequest(1, cWaitingRequest);
    Assert.AreEqual(wrSignaled, lFirstWaiting.WaitFor(cStopTestSetupMs), 'First waiter did not arrive.');
    StartRequest(2, cWaitingRequest);
    Assert.AreEqual(wrSignaled, lSecondWaiting.WaitFor(cStopTestSetupMs), 'Second waiter did not arrive.');
    PumpUntilSignaled(lDone[0], cStopTestSetupMs, 'Holder did not complete.');
    Assert.AreEqual('true', ResponseText(lResponses[0], 'ok'), lResponses[0]);
    Assert.AreEqual(wrTimeout, lCaptureQueued.WaitFor(150), 'The later waiter overtook the parked first waiter.');
    lReleaseFirst.SetEvent;
    for var i := 1 to High(lDone) do
    begin
      PumpUntilSignaled(lDone[i], cStopTestSetupMs, 'An opted-in waiter did not complete.');
      Assert.IsNull(lReaders[i].FatalException);
      Assert.AreEqual('true', ResponseText(lResponses[i], 'ok'), lResponses[i]);
    end;
  finally
    if Assigned(lReleaseFirst) then
    begin
      lReleaseFirst.SetEvent;
    end;
    for var i := 0 to High(lPipes) do
    begin
      CancelAndJoinWorker(lReaders[i], True);
      if lPipes[i] <> 0 then
      begin
        CloseHandle(lPipes[i]);
      end;
      lDone[i].Free;
    end;
    StopPipeServerBounded;
    TThread.OnSynchronize := nil;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(nil);
    CheckSynchronize;
    lReleaseFirst.Free;
    lSecondWaiting.Free;
    lFirstWaiting.Free;
    lCaptureQueued.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.DisconnectedSetTextDoesNotRunAndReleasesSlot(aQueued, aBuffered: Boolean);
const
  cSetText = '{"cmd":"control.setText","target":{"formName":"DisconnectedPipeForm",' +
    '"controlName":"BridgeEdit"},"text":"changed","admissionWaitMs":5000}';
var
  lAdmissionWait: TEvent;
  lCaptureQueued: TEvent;
  lDisconnected: TEvent;
  lEdit: TEdit;
  lExtraPipe: THandle;
  lForm: TForm;
  lHolder: THandle;
  lIdle: TParkedPipeReads;
  lPipe: THandle;
  lPipeName: string;
  lResponse: string;
begin
  lHolder := 0;
  lPipe := 0;
  lAdmissionWait := TEvent.Create(nil, True, False, '');
  lCaptureQueued := TEvent.Create(nil, True, False, '');
  lDisconnected := TEvent.Create(nil, True, False, '');
  TPausedDispatchEvent.fEntered := TEvent.Create(nil, True, False, '');
  TPausedDispatchEvent.fResume := TEvent.Create(nil, True, False, '');
  lIdle := TParkedPipeReads.Create(6 + Ord(aQueued));
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'DisconnectedPipeForm';
    lEdit := TEdit.Create(lForm);
    lEdit.Name := 'BridgeEdit';
    lEdit.Parent := lForm;
    lEdit.Text := 'original';
    lForm.Show;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        case aPoint of
          ptReadPending:
            lIdle.ParkNextRead;
          ptAfterDisconnect:
            lDisconnected.SetEvent;
        end;
      end);
    TThread.OnSynchronize :=
      procedure(aThreadId: TThreadID; var aQueueEvent, aForceQueue: Boolean;
        var aMethod: TThreadMethod; var aProcedure: TThreadProcedure)
      begin
        if aQueueEvent and aForceQueue and Assigned(aProcedure) then
        begin
          lCaptureQueued.SetEvent;
        end;
      end;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(
      procedure
      begin
        lAdmissionWait.SetEvent;
      end);
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionElapsed(
      function: Int64
      begin
        Result := 0;
      end);
    lPipeName := Format('MaxLogicA11yBridgeDisconnectedSetText.%d', [GetCurrentProcessId]);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lIdle.Connect(lPipeName);
    if aQueued then
    begin
      TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(TPausedDispatchEvent);
    end else begin
      lHolder := OpenPipe(lPipeName);
      WritePipeLine(lHolder, '{"cmd":"hello"}');
      Assert.AreEqual(wrSignaled, lCaptureQueued.WaitFor(cStopTestSetupMs), 'Holder did not queue a capture.');
    end;
    lPipe := OpenPipe(lPipeName);
    lExtraPipe := OpenPipeHandle(TAccessibilityAgentBridgePipeServer.PipePath(lPipeName));
    if lExtraPipe <> INVALID_HANDLE_VALUE then
    begin
      CloseHandle(lExtraPipe);
      Assert.Fail('Every slot must be occupied before the disconnect.');
    end;
    Assert.AreEqual<DWORD>(ERROR_PIPE_BUSY, GetLastError);
    WritePipeLine(lPipe, cSetText);
    if aQueued then
    begin
      Assert.AreEqual(wrSignaled, TPausedDispatchEvent.fEntered.WaitFor(cStopTestSetupMs),
        'The request did not reach the queued dispatch boundary.');
    end else begin
      Assert.AreEqual(wrSignaled, lAdmissionWait.WaitFor(cStopTestSetupMs), 'The request never waited for admission.');
    end;
    if aBuffered then
    begin
      WritePipeLine(lPipe, StringOfChar('x', 4096));
    end;
    CloseHandle(lPipe);
    lPipe := 0;
    if aQueued then
    begin
      // The worker is still suspended, so only the dispatch check can prevent the mutation.
      CheckSynchronize;
      Assert.AreEqual('original', lEdit.Text);
      TPausedDispatchEvent.fResume.SetEvent;
      TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(nil);
    end;
    Assert.AreEqual(wrSignaled, lDisconnected.WaitFor(cStopTestSetupMs), 'The departed client retained its slot.');
    lPipe := OpenPipe(lPipeName);
    CloseHandle(lPipe);
    lPipe := 0;

    if not aQueued then
    begin
      lResponse := RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello","admissionWaitMs":5000}');
      Assert.AreEqual('hello', ResponseText(lResponse, 'cmd'), lResponse);
      Assert.AreEqual('original', lEdit.Text);
    end;
    lResponse := RequestPipeLineFromWorker(lPipeName, cSetText.Replace('"changed"', '"positive control"'));
    Assert.AreEqual('true', ResponseText(lResponse, 'ok'), lResponse);
    Assert.AreEqual('positive control', lEdit.Text);
  finally
    TPausedDispatchEvent.fResume.SetEvent;
    lIdle.ReleaseAll;
    if lPipe <> 0 then
    begin
      CloseHandle(lPipe);
    end;
    if lHolder <> 0 then
    begin
      CloseHandle(lHolder);
    end;
    StopPipeServerBounded;
    TThread.OnSynchronize := nil;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(nil);
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionElapsed(nil);
    TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(nil);
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    CheckSynchronize;
    TAccessibilityAgentBridge.SetMutationEnabled(False);
    lForm.Free;
    lIdle.Free;
    FreeAndNil(TPausedDispatchEvent.fResume);
    FreeAndNil(TPausedDispatchEvent.fEntered);
    lDisconnected.Free;
    lCaptureQueued.Free;
    lAdmissionWait.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.StartRestoresCapacityAfterWorkerExits;
var
  lExitedWorker: THandle;
  lFaultInjected: Integer;
  lIdle: TParkedPipeReads;
  lPipeName: string;
  lWorkerFailed: TEvent;
begin
  lExitedWorker := 0;
  lFaultInjected := 0;
  lWorkerFailed := TEvent.Create(nil, True, False, '');
  lIdle := TParkedPipeReads.Create(8);
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        if (aPoint = ptBeforeFirstConnect) and (TInterlocked.CompareExchange(lFaultInjected, 1, 0) = 0) then
        begin
          if not DuplicateHandle(GetCurrentProcess, GetCurrentThread, GetCurrentProcess, @lExitedWorker,
            SYNCHRONIZE, False, 0) then
          begin
            lExitedWorker := 0;
          end;
          lWorkerFailed.SetEvent;
          raise EInvalidOperation.Create('Injected pipe worker failure.');
        end;
        if aPoint = ptReadPending then
        begin
          lIdle.ParkNextRead;
        end;
      end);
    lPipeName := Format('MaxLogicA11yBridgeRestoreWorkers.%d', [GetCurrentProcessId]);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    Assert.AreEqual(wrSignaled, lWorkerFailed.WaitFor(cStopTestSetupMs), 'Worker did not reach the fault.');
    Assert.AreNotEqual<THandle>(0, lExitedWorker);
    Assert.AreEqual<DWORD>(WAIT_OBJECT_0, WaitForSingleObject(lExitedWorker, cStopTestSetupMs),
      'The faulted worker did not exit.');
    Assert.IsTrue(TAccessibilityAgentBridgePipeServer.Running, 'The other workers must still be serving.');
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lIdle.Connect(lPipeName);
    lIdle.RequireConnectedInstances(8);
  finally
    lIdle.ReleaseAll;
    StopPipeServerBounded;
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    if lExitedWorker <> 0 then
    begin
      CloseHandle(lExitedWorker);
    end;
    lIdle.Free;
    lWorkerFailed.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.ActiveClientCompletesWhileFourIdleReadsArePending;
var
  lIdle: TParkedPipeReads;
  lPipeName: string;
  lResponse: string;
begin
  lPipeName := Format('MaxLogicA11yBridgeFourIdle.%d', [GetCurrentProcessId]);
  lIdle := TParkedPipeReads.Create(4);
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        if aPoint = ptReadPending then
        begin
          lIdle.ParkNextRead;
        end;
      end);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lIdle.Connect(lPipeName);
    lResponse := RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}');
    Assert.AreEqual('true', ResponseText(lResponse, 'ok'), lResponse);
    Assert.AreEqual('hello', ResponseText(lResponse, 'cmd'));
    Assert.AreEqual(0, lIdle.ReleasedCount, 'An idle read ended before the active reply.');
  finally
    lIdle.ReleaseAll;
    StopPipeServerBounded;
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lIdle.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.SaturatedPipeRejectsFloodAndReusesReleasedSlot;
const
  cFloodAttempts = 256;
  cPipeSlots = 8;
var
  lStarted: Integer;
  lWaitSucceeded: Boolean;
  lIdle: TParkedPipeReads;
  lPipe: THandle;
  lPipeName: string;
  lPipePath: string;
  lOpenError: DWORD;
  lResources: TAgentBridgePipeResourceCounts;
begin
  lPipeName := Format('MaxLogicA11yBridgeFlood.%d', [GetCurrentProcessId]);
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(lPipeName);
  lStarted := 0;
  lIdle := TParkedPipeReads.Create(cPipeSlots);
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        case aPoint of
          ptBeforeFirstConnect:
            TInterlocked.Increment(lStarted);
          ptReadPending:
            lIdle.ParkNextRead;
        end;
      end);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lIdle.Connect(lPipeName);
    Assert.AreEqual(cPipeSlots, TInterlocked.CompareExchange(lStarted, 0, 0));
    for var i := 1 to cFloodAttempts do
    begin
      lPipe := OpenPipeHandle(lPipePath);
      lOpenError := GetLastError;
      if lPipe <> INVALID_HANDLE_VALUE then
      begin
        CloseHandle(lPipe);
        Assert.Fail(Format('Flood attempt %d connected beyond the eight slots.', [i]));
      end;
      Assert.AreEqual<DWORD>(ERROR_PIPE_BUSY, lOpenError);
    end;
    lWaitSucceeded := WaitNamedPipe(PChar(lPipePath), 1);
    lOpenError := GetLastError;
    Assert.IsFalse(lWaitSucceeded, 'An additional client acquired a busy slot.');
    Assert.AreEqual<DWORD>(ERROR_SEM_TIMEOUT, lOpenError);
    lIdle.RequireConnectedInstances(cPipeSlots);
    lResources := TAccessibilityAgentBridgePipeServerInternals.ResourceCounts;
    Assert.AreEqual(cPipeSlots, lResources.PipeInstances, 'Expected eight live server pipe handles.');
    Assert.AreEqual(cPipeSlots + 1, lResources.Events, 'Expected eight I/O events and one stop event.');
    Assert.AreEqual(cPipeSlots, lResources.WorkerThreads, 'Expected eight live server workers.');
    Assert.AreEqual(cPipeSlots, TInterlocked.CompareExchange(lStarted, 0, 0), 'Rejected opens started another worker.');
    lIdle.ReleaseSlot(0);
    Assert.AreEqual('hello', ResponseText(RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}'), 'cmd'));
    Assert.AreEqual(1, lIdle.ReleasedCount, 'Only the released slot should have recycled.');
  finally
    lIdle.ReleaseAll;
    StopPipeServerBounded;
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lIdle.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.StopPoolWithPendingAcceptReadWriteAndCaptures;
var
  lAcceptCount: Integer;
  lAcceptsReady: TEvent;
  lAdmissionWait: TEvent;
  lCaptureQueued: TEvent;
  lIdleRead: TParkedPipeReads;
  lPipeName: string;
  lPipes: array[0..2] of THandle;
  lQueueCount: Integer;
  lReleaseWrite: TEvent;
  lRequest: string;
  lStopWorker: TThread;
  lWritePending: TEvent;
begin
  lAcceptCount := 0;
  lQueueCount := 0;
  for var i := Low(lPipes) to High(lPipes) do
  begin
    lPipes[i] := 0;
  end;
  lStopWorker := nil;
  lAcceptsReady := TEvent.Create(nil, True, False, '');
  lAdmissionWait := TEvent.Create(nil, True, False, '');
  lCaptureQueued := TEvent.Create(nil, True, False, '');
  lIdleRead := TParkedPipeReads.Create(1);
  lReleaseWrite := TEvent.Create(nil, True, False, '');
  lWritePending := TEvent.Create(nil, True, False, '');
  lPipeName := Format('MaxLogicA11yBridgeMixedStop.%d', [GetCurrentProcessId]);
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        case aPoint of
          ptConnectPending:
            if TInterlocked.Increment(lAcceptCount) = 8 then
            begin
              lAcceptsReady.SetEvent;
            end;
          ptReadPending:
            lIdleRead.ParkNextRead;
          ptWritePending:
            begin
              lWritePending.SetEvent;
              lReleaseWrite.WaitFor(3 * cStopTestSetupMs);
            end;
          ptStopRequested:
            begin
              lIdleRead.ReleaseAll;
              lReleaseWrite.SetEvent;
            end;
        end;
      end);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    Assert.AreEqual(TWaitResult.wrSignaled, lAcceptsReady.WaitFor(cStopTestSetupMs),
      'All eight workers must have a pending accept.');
    lIdleRead.Connect(lPipeName);
    lPipes[0] := OpenPipe(lPipeName);
    lRequest := '{"cmd":"' + StringOfChar('x', cPipeBufferSize - Length('{"cmd":""}')) + '"}';
    WritePipeLine(lPipes[0], lRequest);
    PumpUntilSignaled(lWritePending, cStopTestSetupMs, 'The unread response write never became pending.');

    TThread.OnSynchronize :=
      procedure(aThreadId: TThreadID; var aQueueEvent, aForceQueue: Boolean;
        var aMethod: TThreadMethod; var aProcedure: TThreadProcedure)
      begin
        if aQueueEvent and aForceQueue and Assigned(aProcedure) then
        begin
          TInterlocked.Increment(lQueueCount);
          lCaptureQueued.SetEvent;
        end;
      end;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(
      procedure
      begin
        lAdmissionWait.SetEvent;
      end);
    lPipes[1] := OpenPipe(lPipeName);
    WritePipeLine(lPipes[1], '{"cmd":"hello"}');
    Assert.AreEqual(TWaitResult.wrSignaled, lCaptureQueued.WaitFor(cStopTestSetupMs), 'No capture is queued.');
    lPipes[2] := OpenPipe(lPipeName);
    WritePipeLine(lPipes[2], '{"cmd":"hello","admissionWaitMs":5000}');
    Assert.AreEqual(TWaitResult.wrSignaled, lAdmissionWait.WaitFor(cStopTestSetupMs),
      'The second request did not wait for capture admission.');

    lStopWorker := CreateStopWorker;
    lStopWorker.Start;
    Assert.AreEqual<DWORD>(WAIT_OBJECT_0, WaitForSingleObject(lStopWorker.Handle, cStopTestBoundMs),
      'Stop must join every worker while the VCL queue is unserviced.');
    Assert.IsNull(lStopWorker.FatalException);
    Assert.AreEqual(1, TInterlocked.CompareExchange(lQueueCount, 0, 0), 'An admission waiter queued during stop.');
    lIdleRead.RequireDisconnected(0);
    for var i := Low(lPipes) to High(lPipes) do
    begin
      Assert.IsFalse(PeekNamedPipe(lPipes[i], nil, 0, nil, nil, nil), 'Stop left a connected pipe instance.');
    end;
    CheckSynchronize;
    TThread.OnSynchronize := nil;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(nil);
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    Assert.AreEqual('hello', ResponseText(RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}'), 'cmd'));
  finally
    lReleaseWrite.SetEvent;
    lIdleRead.ReleaseAll;
    for var i := Low(lPipes) to High(lPipes) do
    begin
      if lPipes[i] <> 0 then
      begin
        CloseHandle(lPipes[i]);
      end;
    end;
    CancelAndJoinWorker(lStopWorker, False);
    StopPipeServerBounded;
    TThread.OnSynchronize := nil;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(nil);
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    CheckSynchronize;
    lWritePending.Free;
    lReleaseWrite.Free;
    lIdleRead.Free;
    lCaptureQueued.Free;
    lAdmissionWait.Free;
    lAcceptsReady.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeRemainsReachableBetweenClients;
var
  lAtBoundary: TEvent;
  lIdle: TParkedPipeReads;
  lOpenError: DWORD;
  lPipe: THandle;
  lPipeName: string;
  lPipePath: string;
  lRelease: TEvent;
  lResponse: string;
  lWaitError: DWORD;
begin
  lPipeName := Format('MaxLogicA11yBridgeReconnect.%d', [GetCurrentProcessId]);
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(lPipeName);
  lAtBoundary := TEvent.Create(nil, True, False, '');
  lRelease := TEvent.Create(nil, True, False, '');
  lIdle := TParkedPipeReads.Create(7);
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        case aPoint of
          ptReadPending:
            lIdle.ParkNextRead;
          ptAfterDisconnect:
            begin
              lAtBoundary.SetEvent;
              lRelease.WaitFor(2 * cStopTestSetupMs);
            end;
        end;
      end);

    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lIdle.Connect(lPipeName);
    lPipe := OpenPipe(lPipeName);
    CloseHandle(lPipe);
    Assert.IsTrue(lAtBoundary.WaitFor(cStopTestSetupMs) = TWaitResult.wrSignaled,
      'Pipe worker did not reach the reconnect boundary.');

    lOpenError := ERROR_SUCCESS;
    lPipe := CreateFile(PChar(lPipePath), GENERIC_READ or GENERIC_WRITE, 0, nil, OPEN_EXISTING,
      FILE_ATTRIBUTE_NORMAL, 0);
    if lPipe = INVALID_HANDLE_VALUE then
    begin
      lOpenError := GetLastError;
    end else begin
      CloseHandle(lPipe);
    end;
    lWaitError := ERROR_SUCCESS;
    if not WaitNamedPipe(PChar(lPipePath), 1) then
    begin
      lWaitError := GetLastError;
    end;
    Assert.AreEqual(DWORD(ERROR_PIPE_BUSY), lOpenError,
      Format('CreateFile returned %d and WaitNamedPipe returned %d at the disconnect boundary.',
        [lOpenError, lWaitError]));
    Assert.AreEqual(DWORD(ERROR_SEM_TIMEOUT), lWaitError, 'Waiting on the disconnected instance must time out.');
    lRelease.SetEvent;
    lResponse := RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}');
    Assert.AreEqual('true', ResponseText(lResponse, 'ok'), lResponse);
    Assert.AreEqual('hello', ResponseText(lResponse, 'cmd'));
  finally
    lRelease.SetEvent;
    lIdle.ReleaseAll;
    StopPipeServerBounded;
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lRelease.Free;
    lAtBoundary.Free;
    lIdle.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.StopAfterDisconnect;
begin
  CheckStopAtPipePoint(ptAfterDisconnect);
end;

procedure TAccessibilityAgentBridgePipeServerTests.StopBeforeFirstConnectAllowsSameNameRestart;
var
  lAtFirstConnect: TEvent;
  lOldClient: THandle;
  lPipeName: string;
  lRelease: TEvent;
  lResponse: string;
  lStopRequested: TEvent;
  lStopWorker: TThread;
begin
  lOldClient := INVALID_HANDLE_VALUE;
  lStopWorker := nil;
  lPipeName := Format('MaxLogicA11yBridgeEarlyStop.%d', [GetCurrentProcessId]);
  lAtFirstConnect := TEvent.Create(nil, True, False, '');
  lRelease := TEvent.Create(nil, True, False, '');
  lStopRequested := TEvent.Create(nil, True, False, '');
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        case aPoint of
          ptBeforeFirstConnect:
            begin
              lAtFirstConnect.SetEvent;
              lRelease.WaitFor(2 * cStopTestSetupMs);
            end;
          ptStopRequested:
            lStopRequested.SetEvent;
        end;
      end);

    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    Assert.IsTrue(lAtFirstConnect.WaitFor(cStopTestSetupMs) = TWaitResult.wrSignaled,
      'Pipe worker did not pause before the first connect.');
    lOldClient := OpenPipe(lPipeName);
    lStopWorker := CreateStopWorker;
    lStopWorker.Start;
    Assert.IsTrue(lStopRequested.WaitFor(cStopTestSetupMs) = TWaitResult.wrSignaled,
      'Stop did not request cancellation.');
    lRelease.SetEvent;
    Assert.AreEqual(DWORD(WAIT_OBJECT_0), WaitForSingleObject(lStopWorker.Handle, cStopTestBoundMs),
      'Stop must finish while the first client still holds its handle.');
    Assert.IsNull(lStopWorker.FatalException);
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);

    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lResponse := RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}');
    Assert.AreEqual('true', ResponseText(lResponse, 'ok'), lResponse);
    Assert.AreEqual('hello', ResponseText(lResponse, 'cmd'));
  finally
    lRelease.SetEvent;
    if lOldClient <> INVALID_HANDLE_VALUE then
    begin
      CloseHandle(lOldClient);
    end;
    CancelAndJoinWorker(lStopWorker, False);
    StopPipeServerBounded;
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lStopRequested.Free;
    lRelease.Free;
    lAtFirstConnect.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.StopBeforeSubmittingRead;
begin
  CheckStopAtPipePoint(ptBeforeRead);
end;

procedure TAccessibilityAgentBridgePipeServerTests.ReadRequestAcceptsDataAt4500Milliseconds;
var
  lPendingRead: TEvent;
  lPipe: THandle;
  lPipeName: string;
  lReadTimeout: Cardinal;
begin
  lPipe := INVALID_HANDLE_VALUE;
  lReadTimeout := INFINITE;
  lPipeName := Format('MaxLogicA11yBridgeReadLowerBound.%d', [GetCurrentProcessId]);
  lPendingRead := TEvent.Create(nil, True, False, '');
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestDeadlines(
      function: Int64
      begin
        Result := 4500;
      end,
      function(aIoEvent: NativeUInt; aTimeoutMs: Cardinal; out aWaitResult: Cardinal): Boolean
      begin
        lReadTimeout := aTimeoutMs;
        lPendingRead.SetEvent;
        // Preserve the actual I/O completion. Use an independent test guard for OS thread scheduling.
        if WaitForSingleObject(aIoEvent, cStopTestSetupMs) = WAIT_OBJECT_0 then
        begin
          aWaitResult := WAIT_OBJECT_0 + 1;
        end else begin
          aWaitResult := WAIT_TIMEOUT;
        end;
        Result := True;
      end);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lPipe := OpenPipe(lPipeName);
    Assert.AreEqual(TWaitResult.wrSignaled, lPendingRead.WaitFor(cStopTestSetupMs),
      'A read must still be pending at 4500 ms.');
    Assert.AreEqual<Cardinal>(500, lReadTimeout, 'The pending read must get the remaining line deadline.');
    // A non-object takes the transport's direct parse path, without a VCL capture.
    WritePipeLine(lPipe, '[]');
    Assert.AreEqual('invalid_request', ResponseText(ReadPipeLine(lPipe), 'errorCode'));
  finally
    if lPipe <> INVALID_HANDLE_VALUE then
    begin
      CloseHandle(lPipe);
    end;
    TAccessibilityAgentBridgePipeServer.Stop;
    TAccessibilityAgentBridgePipeServerInternals.SetTestDeadlines(nil, nil);
    lPendingRead.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PendingResponseWriteTimesOutAndReleasesInstance;
var
  lDisconnected: TEvent;
  lIdle: TParkedPipeReads;
  lPipe: THandle;
  lPipeName: string;
  lRequest: string;
  lWriteReady: Boolean;
  lWriteTimeout: Cardinal;
begin
  lPipe := INVALID_HANDLE_VALUE;
  lWriteReady := False;
  lWriteTimeout := INFINITE;
  lPipeName := Format('MaxLogicA11yBridgeWriteDeadline.%d', [GetCurrentProcessId]);
  lDisconnected := TEvent.Create(nil, True, False, '');
  lIdle := TParkedPipeReads.Create(7);
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        if aPoint = ptBeforeWrite then
        begin
          lWriteReady := True;
        end else if aPoint = ptReadPending then
        begin
          lIdle.ParkNextRead;
        end else if aPoint = ptAfterDisconnect then
        begin
          lDisconnected.SetEvent;
        end;
      end);
    TAccessibilityAgentBridgePipeServerInternals.SetTestDeadlines(nil,
      function(aIoEvent: NativeUInt; aTimeoutMs: Cardinal; out aWaitResult: Cardinal): Boolean
      begin
        Result := lWriteReady and (lWriteTimeout = INFINITE);
        if Result then
        begin
          lWriteTimeout := aTimeoutMs;
          aWaitResult := WAIT_TIMEOUT;
        end;
      end);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lIdle.Connect(lPipeName);
    lPipe := OpenPipe(lPipeName);

    lRequest := '{"cmd":"' + StringOfChar('x', cPipeBufferSize - Length('{"cmd":""}')) + '"}';
    Assert.IsTrue(TEncoding.UTF8.GetByteCount(TAccessibilityAgentBridge.Execute(lRequest)) + 1 >
      cPipeBufferSize, 'The response must force an overlapped write while the client reads nothing.');
    WritePipeLine(lPipe, lRequest);
    PumpUntilSignaled(lDisconnected, cStopTestSetupMs, 'A timed-out write did not release the pipe.');
    Assert.AreEqual<Cardinal>(5000, lWriteTimeout, 'The pending response write must have a five-second deadline.');
    Assert.IsFalse(PeekNamedPipe(lPipe, nil, 0, nil, nil, nil), 'The timed-out client must be disconnected.');
    Assert.AreEqual('hello', ResponseText(RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}'), 'cmd'));
    Assert.AreEqual(0, lIdle.ReleasedCount, 'The write timeout must release its own slot.');
  finally
    if lPipe <> INVALID_HANDLE_VALUE then
    begin
      CloseHandle(lPipe);
    end;
    lIdle.ReleaseAll;
    TAccessibilityAgentBridgePipeServer.Stop;
    TAccessibilityAgentBridgePipeServerInternals.SetTestDeadlines(nil, nil);
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lDisconnected.Free;
    lIdle.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.StopWhileReadIsPending;
var
  lPending: TEvent;
  lPipe: THandle;
  lPipeName: string;
  lStopwatch: TStopwatch;
begin
  lPipeName := Format('MaxLogicA11yBridgeStopPendingRead.%d.%d', [GetCurrentProcessId, GetTickCount]);
  lPending := TEvent.Create(nil, True, False, '');
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        if aPoint = ptReadPending then
        begin
          lPending.SetEvent;
        end;
      end);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lPipe := OpenPipe(lPipeName);
    try
      Assert.AreEqual(wrSignaled, lPending.WaitFor(cStopTestSetupMs), 'Server read must be pending.');
      lStopwatch := TStopwatch.StartNew;
      TAccessibilityAgentBridgePipeServer.Stop;
      Assert.IsTrue(lStopwatch.ElapsedMilliseconds < 2000, 'Stop must cancel the pending read.');
      Assert.IsFalse(PeekNamedPipe(lPipe, nil, 0, nil, nil, nil));
    finally
      CloseHandle(lPipe);
    end;
  finally
    TAccessibilityAgentBridgePipeServer.Stop;
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lPending.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.StopBeforeSubmittingWrite;
begin
  CheckStopAtPipePoint(ptBeforeWrite);
end;

procedure TAccessibilityAgentBridgePipeServerTests.CheckStopDuringCapture(aStopDuringClick: Boolean);
var
  lButton: TButton;
  lCaptureQueued: TEvent;
  lClick: TPipeStopClick;
  lForm: TForm;
  lPipe: THandle;
  lPipeName: string;
  lStopWait: DWORD;
  lStopWorker: TThread;
begin
  lCaptureQueued := TEvent.Create(nil, True, False, '');
  lClick := TPipeStopClick.Create;
  lClick.ClickDone := TEvent.Create(nil, True, False, '');
  lForm := TForm.Create(nil);
  lPipe := INVALID_HANDLE_VALUE;
  lStopWorker := nil;
  try
    lForm.Name := 'PipeStopCaptureForm';
    lButton := TButton.Create(lForm);
    lButton.Name := 'StopButton';
    lButton.Parent := lForm;
    lButton.OnClick := lClick.Click;
    lForm.Show;
    lPipeName := Format('MaxLogicA11yBridgeStopCapture.%d.%d', [GetCurrentProcessId, Ord(aStopDuringClick)]);
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    TThread.OnSynchronize :=
      procedure(aThreadId: TThreadID; var aQueueEvent, aForceQueue: Boolean;
        var aMethod: TThreadMethod; var aProcedure: TThreadProcedure)
      begin
        if aQueueEvent and aForceQueue and Assigned(aProcedure) then
        begin
          lCaptureQueued.SetEvent;
        end;
      end;
    lPipe := OpenPipe(lPipeName);
    WritePipeLine(lPipe,
      '{"cmd":"control.click","target":{"formName":"PipeStopCaptureForm","controlName":"StopButton"}}');
    Assert.IsTrue(lCaptureQueued.WaitFor(cStopTestSetupMs) = TWaitResult.wrSignaled,
      'Pipe worker did not queue the click capture.');

    lStopWorker := CreateStopWorker;
    if aStopDuringClick then
    begin
      lClick.StopWorker := lStopWorker;
      PumpUntilSignaled(lClick.ClickDone, cStopTestSetupMs, 'The click capture did not run.');
      lStopWait := lClick.StopWait;
    end else begin
      lStopWorker.Start;
      // Keep the VCL thread out of CheckSynchronize while Stop joins the pipe worker.
      lStopWait := WaitForSingleObject(lStopWorker.Handle, cStopTestBoundMs);
    end;

    // In RED, finish the capture before inspecting the saved timeout result.
    CheckSynchronize;
    Assert.AreEqual(DWORD(WAIT_OBJECT_0), WaitForSingleObject(lStopWorker.Handle, cStopTestSetupMs),
      'Stop did not finish after releasing the capture.');
    Assert.AreEqual(DWORD(WAIT_OBJECT_0), lStopWait, 'Stop timed out waiting for VCL capture.');
    Assert.IsNull(lStopWorker.FatalException);
    Assert.AreEqual<Integer>(Ord(aStopDuringClick), lClick.Count);
  finally
    TThread.OnSynchronize := nil;
    if (lClick.StopWorker <> nil) and (lClick.Count = 0) then
    begin
      lStopWorker.Start;
    end;
    lClick.StopWorker := nil;
    if lPipe <> INVALID_HANDLE_VALUE then
    begin
      CloseHandle(lPipe);
    end;
    CancelAndJoinWorker(lStopWorker, False);
    StopPipeServerBounded;
    TAccessibilityAgentBridge.SetMutationEnabled(False);
    lForm.Free;
    lClick.ClickDone.Free;
    lClick.Free;
    lCaptureQueued.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.StopWithPendingCapture;
begin
  CheckStopDuringCapture(False);
end;

procedure TAccessibilityAgentBridgePipeServerTests.StopWithRunningCapture;
begin
  CheckStopDuringCapture(True);
end;
{$ENDIF}

procedure TAccessibilityAgentBridgePipeServerTests.LargeRequestReadDoesNotResizeBufferPerByte;
const
  cPaddingLength = 32768;
var
  lMetrics: TAccessibilityAgentBridgePipeMetrics;
  lPipeName: string;
  lRequest: string;
  lResponse: string;
  lResponseJson: TJSONObject;
begin
  lPipeName := Format('MaxLogicA11yBridgeLargeRequestTest.%d.%d', [GetCurrentProcessId, GetTickCount]);
  TAccessibilityDiagnostics.EnableAgentBridgePipeMetrics;
  TAccessibilityDiagnostics.ResetAgentBridgePipeMetrics;
  try
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    try
      lRequest := '{"cmd":"hello","padding":"' + StringOfChar('x', cPaddingLength) + '"}';
      lResponse := RequestPipeLineFromWorker(lPipeName, lRequest);
      lResponseJson := JsonObjectFrom(lResponse);
      try
        Assert.AreEqual('true', JsonText(lResponseJson, 'ok'), lResponse);
        Assert.AreEqual('hello', JsonText(lResponseJson, 'cmd'));
      finally
        lResponseJson.Free;
      end;

      lMetrics := TAccessibilityDiagnostics.AgentBridgePipeMetrics;
      Assert.IsTrue(lMetrics.Enabled);
      Assert.AreEqual(1, lMetrics.RequestReadCount);
      Assert.IsTrue(lMetrics.RequestReadByteCount >= cPaddingLength,
        'Pipe read metrics did not capture the large request payload.');
      Assert.IsTrue(lMetrics.RequestReadResizeCount <= 16,
        Format('Pipe request read resized the request buffer %d times for %d bytes; expected chunked growth.',
        [lMetrics.RequestReadResizeCount, lMetrics.RequestReadByteCount]));
    finally
      TAccessibilityAgentBridgePipeServer.Stop;
    end;
  finally
    TAccessibilityDiagnostics.DisableAgentBridgePipeMetrics;
  end;
end;

const
  cExpectedReadDeadlineMs = 5000;
  cDisconnectTestMarginMs = 1500;
  cHelloStart = '{"cmd":"hello","padding":"';

function PaddedHello(aSize: Integer): string;
begin
  Result := cHelloStart + StringOfChar('x', aSize - Length(cHelloStart) - 2) + '"}';
end;

procedure TAccessibilityAgentBridgePipeServerTests.MaximumSizeRequestIsAccepted;
var
  lPipeName: string;
  lResponse: string;
begin
  lPipeName := Format('MaxLogicA11yBridgeRequestLimit.%d.%d', [GetCurrentProcessId, GetTickCount]);
  TAccessibilityAgentBridgePipeServer.Start(lPipeName);
  try
    lResponse := RequestPipeLineFromWorker(lPipeName, PaddedHello(cRequestLimitBytes));
    Assert.AreEqual('true', ResponseText(lResponse, 'ok'));
    Assert.AreEqual('hello', ResponseText(lResponse, 'cmd'));
    lResponse := RequestPipeLineFromWorker(lPipeName, PaddedHello(Pred(cRequestLimitBytes)) + #13);
    Assert.AreEqual('true', ResponseText(lResponse, 'ok'));
    lResponse := RequestPipeLineFromWorker(lPipeName, cHelloStart + #$20AC +
      Copy(PaddedHello(cRequestLimitBytes), Length(cHelloStart) + 4, MaxInt));
    Assert.AreEqual('true', ResponseText(lResponse, 'ok'), 'A multibyte character counts as UTF-8 bytes.');
  finally
    TAccessibilityAgentBridgePipeServer.Stop;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.InvalidConnectionYieldsToNextClient(aKind: Integer);
var
  lBytes: TBytes;
  lError: DWORD;
{$IFDEF DEBUG}
  lIdle: TParkedPipeReads;
{$ENDIF}
  lPipe: THandle;
  lPipeName: string;
  lRequest: string;
  lResponse: string;
  lStopwatch: TStopwatch;
  lWritten: DWORD;
begin
  lPipeName := Format('MaxLogicA11yBridgeRejectRequest.%d.%d', [GetCurrentProcessId, GetTickCount]);
{$IFDEF DEBUG}
  lIdle := TParkedPipeReads.Create(7);
{$ENDIF}
  try
{$IFDEF DEBUG}
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        if aPoint = ptReadPending then
        begin
          lIdle.ParkNextRead;
        end;
      end);
{$ENDIF}
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
{$IFDEF DEBUG}
    lIdle.Connect(lPipeName);
{$ENDIF}
    lPipe := OpenPipe(lPipeName);
    try
      case aKind of
        0: lRequest := PaddedHello(Succ(cRequestLimitBytes)) + #10;
        1: lRequest := '';
        2: lRequest := cHelloStart;
        3: lRequest := PaddedHello(cRequestLimitBytes) + #13#10;
      else
        // The first two bytes of the Euro sign fit. Its third byte exceeds the cap.
        lRequest := Copy(PaddedHello(cRequestLimitBytes), 1, cRequestLimitBytes - 2) + #$20AC + '"}' + #10;
      end;
      lBytes := TEncoding.UTF8.GetBytes(lRequest);
      lStopwatch := TStopwatch.StartNew;
      if (Length(lBytes) > 0) and not WriteFile(lPipe, lBytes[0], DWORD(Length(lBytes)), lWritten, nil) then
      begin
        lError := GetLastError;
        Assert.IsTrue((lError = ERROR_BROKEN_PIPE) or (lError = ERROR_NO_DATA) or
          (lError = ERROR_PIPE_NOT_CONNECTED), SysErrorMessage(lError));
      end;
      if aKind in [0, 3, 4] then
      begin
        lResponse := ReadPipeLine(lPipe);
        Assert.AreEqual('false', ResponseText(lResponse, 'ok'));
        Assert.AreEqual(ResponseText(TAccessibilityAgentBridge.Execute('{"cmd":"hello"}'), 'protocolVersion'),
          ResponseText(lResponse, 'protocolVersion'));
        Assert.AreEqual('request_too_large', ResponseText(lResponse, 'errorCode'));
        Assert.Contains(ResponseText(lResponse, 'message'), '1048576');
        lStopwatch := TStopwatch.StartNew;
      end;
      while PeekNamedPipe(lPipe, nil, 0, nil, nil, nil) and
        (lStopwatch.ElapsedMilliseconds < cExpectedReadDeadlineMs + cDisconnectTestMarginMs) do
      begin
        CheckSynchronize(10);
        Sleep(10);
      end;
      Assert.IsFalse(PeekNamedPipe(lPipe, nil, 0, nil, nil, nil), 'Invalid connection did not disconnect.');
      Assert.AreEqual('hello', ResponseText(RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}'), 'cmd'));
{$IFDEF DEBUG}
      Assert.AreEqual(0, lIdle.ReleasedCount, 'The invalid client must release its own slot.');
{$ENDIF}
    finally
      CloseHandle(lPipe);
    end;
  finally
{$IFDEF DEBUG}
    lIdle.ReleaseAll;
{$ENDIF}
    TAccessibilityAgentBridgePipeServer.Stop;
{$IFDEF DEBUG}
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lIdle.Free;
{$ENDIF}
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeConnectionAcceptsSequentialRequests;
var
  i: Integer;
  lPipeName: string;
  lResponseJson: TJSONObject;
  lResponses: TArray<string>;
begin
  lPipeName := Format('MaxLogicA11yBridgeSequenceTest.%d.%d', [GetCurrentProcessId, GetTickCount]);
  TAccessibilityAgentBridgePipeServer.Start(lPipeName);
  try
    lResponses := RequestPipeLinesFromWorker(lPipeName, ['{"cmd":"hello"}', '{"cmd":"hello"}']);
    Assert.AreEqual<NativeInt>(2, Length(lResponses));
    for i := 0 to Pred(Length(lResponses)) do
    begin
      lResponseJson := JsonObjectFrom(lResponses[i]);
      try
        Assert.AreEqual('true', JsonText(lResponseJson, 'ok'), lResponses[i]);
        Assert.AreEqual('hello', JsonText(lResponseJson, 'cmd'));
      finally
        lResponseJson.Free;
      end;
    end;
  finally
    TAccessibilityAgentBridgePipeServer.Stop;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeRestartsWithSameNameAfterStop;
var
  lOldClient: THandle;
  lPipeName: string;
  lResponse: string;
begin
  lOldClient := INVALID_HANDLE_VALUE;
  lPipeName := Format('MaxLogicA11yBridgeRestart.%d', [GetCurrentProcessId]);
  try
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lOldClient := OpenPipe(lPipeName);
    StopPipeServerBounded;
    Assert.IsFalse(TAccessibilityAgentBridgePipeServer.Running, 'Bridge is still running after Stop.');

    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lResponse := RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}');
    Assert.AreEqual('true', ResponseText(lResponse, 'ok'), lResponse);
    Assert.AreEqual('hello', ResponseText(lResponse, 'cmd'));
  finally
    if lOldClient <> INVALID_HANDLE_VALUE then
    begin
      CloseHandle(lOldClient);
    end;
    StopPipeServerBounded;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeStartReportsNameAlreadyInUse(aInstanceLimit: Integer);
var
  lIncumbent: THandle;
  lPipeName: string;
  lPipePath: string;
begin
  lPipeName := Format('MaxLogicA11yBridgeOccupied.%d', [GetCurrentProcessId]);
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(lPipeName);
  lIncumbent := CreateNamedPipe(PChar(lPipePath), PIPE_ACCESS_DUPLEX, PIPE_TYPE_BYTE or PIPE_WAIT,
    DWORD(aInstanceLimit), 4096, 4096, 0, nil);
  if lIncumbent = INVALID_HANDLE_VALUE then
  begin
    RaiseLastOSError;
  end;
  try
    try
      TAccessibilityAgentBridgePipeServer.Start(lPipeName);
      Assert.Fail('Start must reject a name held by another server.');
    except
      on lException: Exception do
      begin
        Assert.AreEqual(Format('Could not start agent bridge pipe server: Pipe name already in use: "%s".',
          [lPipeName]), lException.Message);
      end;
    end;
    Assert.IsFalse(TAccessibilityAgentBridgePipeServer.Running);
  finally
    TAccessibilityAgentBridgePipeServer.Stop;
    CloseHandle(lIncumbent);
  end;
end;

function CreatePipeBridgeForm: TForm;
var
  lButton: TButton;
  lEdit: TEdit;
begin
  Result := TForm.Create(nil);
  Result.Name := 'PipeBridgeForm';
  Result.Caption := 'Pipe bridge form';
  lEdit := TEdit.Create(Result);
  lEdit.Name := 'PipeEdit';
  lEdit.Parent := Result;
  lButton := TButton.Create(Result);
  lButton.Name := 'PipeButton';
  lButton.Parent := Result;
  Result.HandleNeeded;
end;

procedure AssertPipeHelloEquivalent(const aPipeName: string);
var
  lDirectHello: TJSONObject;
  lPipeHello: TJSONObject;
begin
  lDirectHello := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"hello"}'));
  try
    Assert.AreEqual(Int64(MainThreadID), JsonInt64(lDirectHello, 'captureThreadId'));
    Assert.AreEqual(Int64(MainThreadID), JsonInt64(lDirectHello, 'serializationThreadId'));
    lPipeHello := JsonObjectFrom(RequestPipeLineFromWorker(aPipeName, '{"cmd":"hello"}'));
    try
      Assert.AreEqual(JsonText(lDirectHello, 'frameworkName'), JsonText(lPipeHello, 'frameworkName'));
      Assert.AreEqual(JsonText(lDirectHello, 'processId'), JsonText(lPipeHello, 'processId'));
      Assert.AreEqual(JsonText(lDirectHello, 'mutationEnabled'), JsonText(lPipeHello, 'mutationEnabled'));
    finally
      lPipeHello.Free;
    end;
  finally
    lDirectHello.Free;
  end;
end;

procedure AssertPipeFormMapTiming(aForm: TForm; const aPipeName: string);
var
  lRequest: string;
  lResponse: string;
  lResponseJson: TJSONObject;
begin
  lRequest := '{"cmd":"form.map","target":"handle","handle":' + UIntToStr(NativeUInt(aForm.Handle)) +
    ',"includeAccessibility":false,"visibleOnly":true,"detail":"geometry"}';
  lResponse := RequestPipeLineFromWorker(aPipeName, lRequest);
  lResponseJson := JsonObjectFrom(lResponse);
  try
    Assert.AreEqual('true', JsonText(lResponseJson, 'ok'), lResponse);
    Assert.AreEqual(Int64(MainThreadID), JsonInt64(lResponseJson, 'captureThreadId'));
    Assert.AreNotEqual(Int64(MainThreadID), JsonInt64(lResponseJson, 'serializationThreadId'));
    Assert.IsTrue(JsonInt64(lResponseJson, 'captureBuildElapsedTicks') > 0);
    Assert.IsTrue(JsonInt64(lResponseJson, 'synchronizedElapsedTicks') >=
      JsonInt64(lResponseJson, 'captureBuildElapsedTicks'));
    Assert.IsTrue(JsonInt64(lResponseJson, 'serializationElapsedTicks') > 0);
    Assert.IsTrue(JsonInt64(lResponseJson, 'elapsedTicks') >=
      JsonInt64(lResponseJson, 'synchronizedElapsedTicks'));
    Assert.IsTrue(JsonInt64(lResponseJson, 'elapsedTicks') >=
      JsonInt64(lResponseJson, 'serializationElapsedTicks'));
  finally
    lResponseJson.Free;
  end;
end;

procedure AssertPipeControlResolveIsNarrow(aForm: TForm; const aPipeName: string);
var
  lControl: TJSONObject;
  lRequest: string;
  lResponse: string;
  lResponseJson: TJSONObject;
begin
  lRequest := '{"cmd":"control.resolve","target":{"formName":"' + aForm.Name +
    '","controlName":"PipeButton"},"detail":"target"}';
  lResponse := RequestPipeLineFromWorker(aPipeName, lRequest);
  lResponseJson := JsonObjectFrom(lResponse);
  try
    Assert.AreEqual('true', JsonText(lResponseJson, 'ok'), lResponse);
    Assert.AreEqual('control.resolve', JsonText(lResponseJson, 'cmd'));
    Assert.IsNull(lResponseJson.GetValue('controls'), 'Narrow pipe resolution serialized a complete control map.');
    lControl := TJSONObject(lResponseJson.GetValue('control')); //PALOFF STWA6 response contract checked below
    Assert.IsNotNull(lControl, lResponse);
    Assert.AreEqual('PipeButton', JsonText(lControl, 'name'));
    Assert.AreEqual('PipeBridgeForm', JsonText(lControl, 'formName'));
  finally
    lResponseJson.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeFormMapCapturesOnMainThreadAndSerializesOnWorker;
var
  lForm: TForm;
  lPipeName: string;
begin
  lForm := CreatePipeBridgeForm;
  try
    lPipeName := Format('MaxLogicA11yBridgeDetachedMapTest.%d.%d',
      [GetCurrentProcessId, GetTickCount]);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    try
      AssertPipeHelloEquivalent(lPipeName);
      AssertPipeFormMapTiming(lForm, lPipeName);
      AssertPipeControlResolveIsNarrow(lForm, lPipeName);
    finally
      TAccessibilityAgentBridgePipeServer.Stop;
    end;
  finally
    lForm.Free;
  end;
end;

procedure AssertConcurrentMaskedReadback(const aPipeName, aRequest, aMarker: string; aProcessExposed: Boolean);
var
  lDone: array[0..1] of TEvent;
  lPipes: array[0..1] of THandle;
  lReaders: array[0..1] of TThread;
  lResponses: array[0..1] of string;
  lWorkers: array[0..1] of Int64;
  lJson: TJSONObject;
begin
  for var i := Low(lPipes) to High(lPipes) do
  begin
    lPipes[i] := 0;
    lDone[i] := nil;
    lReaders[i] := nil;
  end;
  try
    for var i := Low(lPipes) to High(lPipes) do
    begin
      lDone[i] := TEvent.Create(nil, True, False, '');
      lPipes[i] := OpenPipe(aPipeName);
    end;
    // Both requests reach different workers before the main thread services capture.
    WritePipeLine(lPipes[0], aRequest + ',"includeMaskedText":true,"admissionWaitMs":5000}');
    WritePipeLine(lPipes[1], aRequest + ',"admissionWaitMs":5000}');
    lReaders[0] := StartPipeResponseReader(lPipes[0], lDone[0],
      procedure(aResponse: string)
      begin
        lResponses[0] := aResponse;
      end);
    lReaders[1] := StartPipeResponseReader(lPipes[1], lDone[1],
      procedure(aResponse: string)
      begin
        lResponses[1] := aResponse;
      end);
    for var i := Low(lPipes) to High(lPipes) do
    begin
      PumpUntilSignaled(lDone[i], 5000, 'The concurrent masked-text reply did not arrive.');
      Assert.IsNull(lReaders[i].FatalException);
      lJson := JsonObjectFrom(lResponses[i]);
      try
        Assert.AreEqual('true', JsonText(lJson, 'ok'));
        Assert.AreEqual(aProcessExposed or (i = 0), Pos(aMarker, lResponses[i]) > 0);
        lWorkers[i] := JsonInt64(lJson, 'parseThreadId');
        Assert.AreEqual(lWorkers[i], JsonInt64(lJson, 'serializationThreadId'));
        Assert.AreEqual(Int64(MainThreadID), JsonInt64(lJson, 'captureThreadId'));
        Assert.AreNotEqual(Int64(MainThreadID), lWorkers[i]);
      finally
        lJson.Free;
      end;
    end;
    Assert.AreNotEqual(lWorkers[0], lWorkers[1], 'The open connections must belong to different workers.');
  finally
    for var i := Low(lPipes) to High(lPipes) do
    begin
      CancelAndJoinWorker(lReaders[i], True);
      if lPipes[i] <> 0 then
      begin
        CloseHandle(lPipes[i]);
      end;
      lDone[i].Free;
    end;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeMaskedTextReadbackIsRequestLocal;
const
  cMarker = 'SyntheticPipeMaskedMarker';
var
  lEdit: TEdit;
  lExposed: Boolean;
  lForm: TForm;
  lPipeName: string;
  lRequest: string;
  lResponses: TArray<string>;
begin
  lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
  lForm := CreatePipeBridgeForm;
  try
    lEdit := lForm.FindComponent('PipeEdit') as TEdit;
    lEdit.PasswordChar := '*';
    lEdit.Text := cMarker;
    lRequest := '{"cmd":"form.map","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle));
    lPipeName := Format('MaxLogicA11yBridgeMaskedText.%d.%d', [GetCurrentProcessId, GetTickCount]);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    try
      lResponses := RequestPipeLinesFromWorker(lPipeName,
        [lRequest + '}', lRequest + ',"includeMaskedText":true}', lRequest + '}']);
      Assert.AreEqual<NativeInt>(3, Length(lResponses));
      for var i := 0 to High(lResponses) do
      begin
        Assert.AreEqual('true', ResponseText(lResponses[i], 'ok'));
        Assert.AreEqual(lExposed or (i = 1), Pos(cMarker, lResponses[i]) > 0);
      end;
      AssertConcurrentMaskedReadback(lPipeName, lRequest, cMarker, lExposed);
    finally
      TAccessibilityAgentBridgePipeServer.Stop;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeRoundTripExecutesBridgeOnMainThread;
var
  lDone: TEvent;
  lError: string;
  lPipeName: string;
  lResponse: string;
  lResponseJson: TJSONObject;
  lStopwatch: TStopwatch;
  lThread: TThread;
begin
  lPipeName := Format('MaxLogicA11yBridgeTest.%d.%d', [GetCurrentProcessId, GetTickCount]);
  lDone := TEvent.Create(nil, True, False, '');
  try
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    try
      Assert.IsTrue(TAccessibilityAgentBridgePipeServer.Running);
      Assert.AreEqual(lPipeName, TAccessibilityAgentBridgePipeServer.PipeName);
      TAccessibilityAgentBridgePipeServer.Start(lPipeName);
      Assert.AreEqual(lPipeName, TAccessibilityAgentBridgePipeServer.PipeName);

      lThread := TThread.CreateAnonymousThread(
        procedure
        begin
          try
            lResponse := RequestPipeLine(lPipeName, '{"cmd":"hello"}');
          except
            on lException: Exception do
            begin
              lError := lException.ClassName + ': ' + lException.Message;
            end;
          end;
          lDone.SetEvent;
        end);
      lThread.FreeOnTerminate := False;
      try
        lThread.Start;
        lStopwatch := TStopwatch.StartNew;
        while lDone.WaitFor(10) = TWaitResult.wrTimeout do
        begin
          CheckSynchronize(10);
          if lStopwatch.ElapsedMilliseconds > 5000 then
          begin
            Assert.Fail('Timed out waiting for named pipe response.');
          end;
        end;
        CheckSynchronize(10);
        lThread.WaitFor;
      finally
        lThread.Free;
      end;

      Assert.AreEqual('', lError);
      lResponseJson := JsonObjectFrom(lResponse);
      try
        Assert.AreEqual('true', JsonText(lResponseJson, 'ok'), lResponse);
        Assert.AreEqual('hello', JsonText(lResponseJson, 'cmd'));
        Assert.IsNull(lResponseJson.GetValue('errorCode'), lResponse);
      finally
        lResponseJson.Free;
      end;
    finally
      TAccessibilityAgentBridgePipeServer.Stop;
    end;

    Assert.IsFalse(TAccessibilityAgentBridgePipeServer.Running);
    TAccessibilityAgentBridgePipeServer.Stop;
  finally
    lDone.Free;
  end;
end;

{$IFDEF DEBUG}
type
  TFailedCaptureEvent = class(TEvent)
  public
    class var fCaptureStarted: TEvent;
    class var fDispatches: Integer;
    class var fDispatchError: string;
    class var fReleases: Integer;
    class var fWaits: Integer;
    class var fStartedWait: TWaitResult;
    destructor Destroy; override;
    function WaitFor(aTimeout: Cardinal): TWaitResult; overload; override;
  end;

destructor TFailedCaptureEvent.Destroy;
begin
  Inc(fReleases);
  inherited Destroy;
end;

function TFailedCaptureEvent.WaitFor(aTimeout: Cardinal): TWaitResult;
begin
  Inc(fWaits);
  if fCaptureStarted <> nil then
  begin
    fStartedWait := fCaptureStarted.WaitFor(5000);
  end;
  Result := TWaitResult.wrError;
end;

function GuardFailedWaitCapture(const aCapture: TThreadProcedure): TThreadProcedure;
begin
  Result :=
    procedure
    begin
      Inc(TFailedCaptureEvent.fDispatches);
      // Report premature destruction without dereferencing a freed test object.
      if TFailedCaptureEvent.fReleases = 0 then
      begin
        try
          aCapture();
        except
          on lException: Exception do
          begin
            TFailedCaptureEvent.fDispatchError := lException.ClassName + ': ' + lException.Message;
          end;
        end;
      end;
    end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.CountFailedWaitClick(aSender: TObject);
begin
  Inc(fFailedWaitClicks);
  if fFailedWaitStarted <> nil then
  begin
    fFailedWaitStarted.SetEvent;
    fFailedWaitClickWait := fFailedWaitResponseReceived.WaitFor(5000);
    fFailedWaitReleasesDuringClick := TFailedCaptureEvent.fReleases;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.CheckCaptureWaitFailure(aCaptureStarted: Boolean);
const
  cRequest = '{"cmd":"control.click","target":{"formName":"FailedCaptureWaitForm",' +
    '"controlName":"FailedCaptureWaitButton"}}';
var
  lButton: TButton;
  lClient: TThread;
  lForm: TForm;
  lPipe: THandle;
  lPipeName: string;
  lErrorMessage: string;
  lReleasesWhileQueuedOrRunning: Integer;
  lResponse: string;

  procedure StartClient;
  begin
    fFailedWaitResponseReceived.ResetEvent;
    lClient := TThread.CreateAnonymousThread(
      procedure
      begin
        lResponse := ExchangePipeLine(lPipe, cRequest);
        fFailedWaitResponseReceived.SetEvent;
      end);
    lClient.FreeOnTerminate := False;
    lClient.Start;
  end;

  procedure CheckClient;
  begin
    Assert.AreEqual(DWORD(WAIT_OBJECT_0), WaitForSingleObject(lClient.Handle, 5000),
      'The pipe client did not finish receiving its response.');
    Assert.IsNull(lClient.FatalException);
  end;

begin
  TFailedCaptureEvent.fDispatches := 0;
  TFailedCaptureEvent.fDispatchError := '';
  TFailedCaptureEvent.fReleases := 0;
  TFailedCaptureEvent.fWaits := 0;
  TFailedCaptureEvent.fStartedWait := TWaitResult.wrError;
  fFailedWaitClicks := 0;
  fFailedWaitClickWait := TWaitResult.wrError;
  fFailedWaitReleasesDuringClick := -1;
  Assert.IsFalse(Assigned(TThread.OnSynchronize), 'The test requires the RTL queue hook to be available.');
  fFailedWaitResponseReceived := TEvent.Create(nil, True, False, '');
  try
    if aCaptureStarted then
    begin
      fFailedWaitStarted := TEvent.Create(nil, True, False, '');
    end;
    lForm := TForm.Create(nil);
    try
      lForm.Name := 'FailedCaptureWaitForm';
      lButton := TButton.Create(lForm);
      lButton.Name := 'FailedCaptureWaitButton';
      lButton.OnClick := CountFailedWaitClick;
      lButton.Parent := lForm;
      lForm.Show;
      lPipeName := Format('MaxLogicA11yBridgeFailedCaptureWait.%d.%d', [GetCurrentProcessId, GetTickCount]);
      lClient := nil;
      lPipe := INVALID_HANDLE_VALUE;
      TAccessibilityAgentBridgePipeServer.Start(lPipeName);
      try
        lPipe := OpenPipe(lPipeName);
        TAccessibilityAgentBridge.SetMutationEnabled(True);
        TFailedCaptureEvent.fCaptureStarted := fFailedWaitStarted;
        TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(TFailedCaptureEvent);
        TThread.OnSynchronize :=
          procedure(aThreadId: TThreadID; var aQueueEvent, aForceQueue: Boolean;
            var aMethod: TThreadMethod; var aProcedure: TThreadProcedure)
          begin
            if aQueueEvent and aForceQueue and Assigned(aProcedure) then
            begin
              aProcedure := GuardFailedWaitCapture(aProcedure);
            end;
          end;
        try
          StartClient;
          if aCaptureStarted then
          begin
            PumpUntilSignaled(fFailedWaitResponseReceived, 5000, 'No pipe response while running the capture.');
            CheckClient;
            Assert.AreEqual(Ord(TWaitResult.wrSignaled), Ord(TFailedCaptureEvent.fStartedWait),
              'The click must start before the injected wait fails.');
            Assert.AreEqual(Ord(TWaitResult.wrSignaled), Ord(fFailedWaitClickWait),
              'The response must arrive before the running click returns.');
            lReleasesWhileQueuedOrRunning := fFailedWaitReleasesDuringClick;
            Assert.AreEqual(1, fFailedWaitClicks);
          end else begin
            // Do not pump the VCL queue until the pipe client has received the error.
            CheckClient;
            Assert.AreEqual(0, TFailedCaptureEvent.fDispatches);
            lReleasesWhileQueuedOrRunning := TFailedCaptureEvent.fReleases;
          end;
          CheckSynchronize;

          Assert.AreEqual('false', ResponseText(lResponse, 'ok'), lResponse);
          Assert.AreEqual('exception', ResponseText(lResponse, 'errorCode'), lResponse);
          Assert.AreEqual(1, TFailedCaptureEvent.fWaits);
          Assert.AreEqual(0, lReleasesWhileQueuedOrRunning, 'The callback must still own the completion event.');
          Assert.AreEqual(1, TFailedCaptureEvent.fDispatches);
          Assert.AreEqual('', TFailedCaptureEvent.fDispatchError);
          Assert.AreEqual(1, TFailedCaptureEvent.fReleases, 'Dispatch must release the completion event once.');

          if aCaptureStarted then
          begin
            Assert.AreEqual('Agent bridge could not wait for VCL capture completion. The command may have run.',
              ResponseText(lResponse, 'message'), lResponse);
          end else begin
            Assert.AreEqual(0, fFailedWaitClicks, 'A cancelled capture must not run the click.');
            lErrorMessage := ResponseText(lResponse, 'message');
          end;
        finally
          CancelAndJoinWorker(lClient, True);
          CheckSynchronize;
          TThread.OnSynchronize := nil;
          TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(nil);
        end;

        if not aCaptureStarted then
        begin
          StartClient;
          PumpUntilSignaled(fFailedWaitResponseReceived, 5000, 'No pipe response for the positive control.');
          CheckClient;
          Assert.AreEqual('true', ResponseText(lResponse, 'ok'), lResponse);
          Assert.AreEqual(1, fFailedWaitClicks, 'The same request should click once after resetting the seam.');
          Assert.AreEqual('Agent bridge could not wait for VCL capture completion. The command was not run.',
            lErrorMessage);
        end;
      finally
        CancelAndJoinWorker(lClient, True);
        TAccessibilityAgentBridge.SetMutationEnabled(False);
        try
          // Keep the client connected until stop so the server stays on this pipe instance.
          StopPipeServerBounded;
        finally
          if lPipe <> INVALID_HANDLE_VALUE then
          begin
            CloseHandle(lPipe);
          end;
        end;
      end;
    finally
      lForm.Free;
    end;
  finally
    TFailedCaptureEvent.fCaptureStarted := nil;
    FreeAndNil(fFailedWaitStarted);
    FreeAndNil(fFailedWaitResponseReceived);
  end;
end;

type
  TPipeAdmissionClick = class
  public
    Action: TProc;
    procedure Click(aSender: TObject);
  end;

procedure TPipeAdmissionClick.Click(aSender: TObject);
begin
  Action();
end;

procedure TAccessibilityAgentBridgePipeServerTests.FailedCaptureWaitKeepsAdmissionThroughRunningCallback(aRestart: Boolean);
var
  lAdmissionWait: TEvent;
  lAdmissionWhileActive: TWaitResult;
  lButton: TButton;
  lClick: TPipeAdmissionClick;
  lClickStarted: TEvent;
  lFirstDone: TEvent;
  lFirstReplyWhileActive: TWaitResult;
  lFirstPipe: THandle;
  lFirstReader: TThread;
  lFirstResponse: string;
  lForm: TForm;
  lPipeName: string;
  lQueueCount: Integer;
  lQueuedWhileActive: Integer;
  lSecondDone: TEvent;
  lSecondPipe: THandle;
  lSecondReplyWhileActive: TWaitResult;
  lSecondReader: TThread;
  lSecondResponse: string;
begin
  lQueueCount := 0;
  lQueuedWhileActive := 0;
  lAdmissionWhileActive := TWaitResult.wrError;
  lFirstReplyWhileActive := TWaitResult.wrError;
  lSecondReplyWhileActive := TWaitResult.wrError;
  lFirstPipe := 0;
  lSecondPipe := 0;
  lFirstReader := nil;
  lSecondReader := nil;
  lAdmissionWait := TEvent.Create(nil, True, False, '');
  lClickStarted := TEvent.Create(nil, True, False, '');
  lFirstDone := TEvent.Create(nil, True, False, '');
  lSecondDone := TEvent.Create(nil, True, False, '');
  lClick := TPipeAdmissionClick.Create;
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'PipeAdmissionTestForm';
    lButton := TButton.Create(lForm);
    lButton.Name := 'WaitButton';
    lButton.Parent := lForm;
    lButton.OnClick := lClick.Click;
    lForm.Show;
    lClick.Action :=
      procedure
      begin
        lClickStarted.SetEvent;
        lFirstReplyWhileActive := lFirstDone.WaitFor(cStopTestSetupMs);
        TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(nil);
        if aRestart then
        begin
          TAccessibilityAgentBridgePipeServer.Stop;
          TAccessibilityAgentBridgePipeServer.Start(lPipeName);
        end;
        lSecondPipe := OpenPipe(lPipeName);
        WritePipeLine(lSecondPipe, '{"cmd":"hello","admissionWaitMs":5000}');
        lSecondReader := StartPipeResponseReader(lSecondPipe, lSecondDone,
          procedure(aResponse: string)
          begin
            lSecondResponse := aResponse;
          end);
        lAdmissionWhileActive := lAdmissionWait.WaitFor(cStopTestSetupMs);
        CheckSynchronize;
        lQueuedWhileActive := TInterlocked.CompareExchange(lQueueCount, 0, 0);
        lSecondReplyWhileActive := lSecondDone.WaitFor(0);
      end;

    lPipeName := Format('MaxLogicA11yBridgeCaptureAdmission.%d', [GetCurrentProcessId]);
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    lFirstPipe := OpenPipe(lPipeName);
    TFailedCaptureEvent.fCaptureStarted := lClickStarted;
    TFailedCaptureEvent.fStartedWait := TWaitResult.wrError;
    TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(TFailedCaptureEvent);
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(
      procedure
      begin
        lAdmissionWait.SetEvent;
      end);
    TThread.OnSynchronize :=
      procedure(aThreadId: TThreadID; var aQueueEvent, aForceQueue: Boolean;
        var aMethod: TThreadMethod; var aProcedure: TThreadProcedure)
      begin
        if aQueueEvent and aForceQueue and Assigned(aProcedure) then
        begin
          TInterlocked.Increment(lQueueCount);
        end;
      end;
    WritePipeLine(lFirstPipe,
      '{"cmd":"control.click","target":{"formName":"PipeAdmissionTestForm","controlName":"WaitButton"}}');
    lFirstReader := StartPipeResponseReader(lFirstPipe, lFirstDone,
      procedure(aResponse: string)
      begin
        lFirstResponse := aResponse;
      end);
    PumpUntilSignaled(lSecondDone, 2 * cStopTestSetupMs, 'The second capture did not complete after the first callback.');
    Assert.IsNull(lFirstReader.FatalException);
    Assert.IsNull(lSecondReader.FatalException);
    Assert.AreEqual(TWaitResult.wrSignaled, TFailedCaptureEvent.fStartedWait);
    Assert.AreEqual(TWaitResult.wrSignaled, lFirstReplyWhileActive,
      'The failed wait must return its response before the callback exits.');
    Assert.AreEqual(TWaitResult.wrSignaled, lAdmissionWhileActive,
      'The second worker must block on admission while the first callback runs.');
    Assert.AreEqual(1, lQueuedWhileActive, 'A second capture was queued during the first callback.');
    Assert.AreEqual(TWaitResult.wrTimeout, lSecondReplyWhileActive);
    Assert.Contains(ResponseText(lFirstResponse, 'message'), 'The command may have run.');
    Assert.AreEqual('exception', ResponseText(lFirstResponse, 'errorCode'));
    Assert.AreEqual('hello', ResponseText(lSecondResponse, 'cmd'));
    Assert.AreEqual(2, TInterlocked.CompareExchange(lQueueCount, 0, 0));
  finally
    TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(nil);
    lClickStarted.SetEvent;
    CancelAndJoinWorker(lFirstReader, True);
    CancelAndJoinWorker(lSecondReader, True);
    if lFirstPipe <> 0 then
    begin
      CloseHandle(lFirstPipe);
    end;
    if lSecondPipe <> 0 then
    begin
      CloseHandle(lSecondPipe);
    end;
    StopPipeServerBounded;
    CheckSynchronize;
    TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(nil);
    TThread.OnSynchronize := nil;
    TFailedCaptureEvent.fCaptureStarted := nil;
    TAccessibilityAgentBridge.SetMutationEnabled(False);
    lForm.Free;
    lClick.Free;
    lSecondDone.Free;
    lFirstDone.Free;
    lClickStarted.Free;
    lAdmissionWait.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeCaptureWaitFailureCancelsPendingCapture;
begin
  CheckCaptureWaitFailure(False);
end;

procedure TAccessibilityAgentBridgePipeServerTests.PipeCaptureWaitFailureKeepsRunningCaptureAlive;
begin
  CheckCaptureWaitFailure(True);
end;
{$ENDIF}

procedure TAccessibilityAgentBridgePipeServerTests.SynchronousPipeClickWaitsForModalDismissal;
var
  lButton: TButton;
  lClientDone: TEvent;
  lClientError: string;
  lClientThread: TThread;
  lController: TAgentBridgeModalController;
  lFallbackDone: TEvent;
  lFallbackError: string;
  lFallbackStop: TEvent;
  lFallbackThread: TThread;
  lFallbackUsed: Boolean;
  lForm: TForm;
  lModalReady: TEvent;
  lPipeName: string;
  lResponse: string;
  lResponseBlocked: Boolean;
  lResponseDone: TEvent;
  lResponseJson: TJSONObject;
begin
  lModalReady := TEvent.Create(nil, True, False, '');
  lResponseDone := TEvent.Create(nil, True, False, '');
  lClientDone := TEvent.Create(nil, True, False, '');
  lFallbackDone := TEvent.Create(nil, True, False, '');
  lFallbackStop := TEvent.Create(nil, True, False, '');
  lController := TAgentBridgeModalController.Create(lModalReady);
  lForm := TForm.Create(nil);
  lClientThread := nil;
  lFallbackThread := nil;
  try
    lForm.Name := 'PipeSynchronousModalHostForm';
    lButton := TButton.Create(lForm);
    lButton.Name := 'OpenModalButton';
    lButton.OnClick := lController.OpenModal;
    lButton.Parent := lForm;
    lForm.Show;
    Application.ProcessMessages;

    lPipeName := Format('MaxLogicA11yBridgeSynchronousModalTest.%d.%d',
      [GetCurrentProcessId, GetTickCount]);
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    try
      lFallbackThread := TThread.CreateAnonymousThread(
        procedure
        begin
          try
            while (lModalReady.WaitFor(10) = TWaitResult.wrTimeout) and
              (lFallbackStop.WaitFor(0) = TWaitResult.wrTimeout) do
            begin
              Sleep(1);
            end;
            if lModalReady.WaitFor(0) = TWaitResult.wrSignaled then
            begin
              lResponseBlocked := lResponseDone.WaitFor(250) = TWaitResult.wrTimeout;
              lFallbackUsed := True;
              if lController.CurrentModalHandle <> 0 then
              begin
                PostMessage(lController.CurrentModalHandle, WM_CLOSE, 0, 0);
              end;
            end;
          except
            on lException: Exception do
            begin
              lFallbackError := lException.ClassName + ': ' + lException.Message;
            end;
          end;
          lFallbackDone.SetEvent;
        end);
      lFallbackThread.FreeOnTerminate := False;

      lClientThread := TThread.CreateAnonymousThread(
        procedure
        begin
          try
            lResponse := RequestPipeLine(lPipeName,
              '{"cmd":"control.click","target":{"formName":"PipeSynchronousModalHostForm",' +
              '"controlName":"OpenModalButton"}}');
          except
            on lException: Exception do
            begin
              lClientError := lException.ClassName + ': ' + lException.Message;
            end;
          end;
          lResponseDone.SetEvent;
          lClientDone.SetEvent;
        end);
      lClientThread.FreeOnTerminate := False;
      try
        lFallbackThread.Start;
        lClientThread.Start;
        PumpUntilSignaled(lClientDone, 8000, 'Timed out waiting for the synchronous modal response.');
        PumpUntilSignaled(lFallbackDone, 1000, 'The synchronous modal fallback worker did not stop.');
        lClientThread.WaitFor;
        lFallbackThread.WaitFor;

        Assert.AreEqual('', lClientError);
        Assert.AreEqual('', lFallbackError);
        Assert.IsTrue(lFallbackUsed, 'The characterization fallback did not dismiss the modal.');
        Assert.IsTrue(lResponseBlocked,
          'Legacy control.click returned before its modal VCL handler completed.');
        lResponseJson := JsonObjectFrom(lResponse);
        try
          Assert.AreEqual('true', JsonText(lResponseJson, 'ok'), lResponse);
          Assert.AreEqual('control.click', JsonText(lResponseJson, 'cmd'));
        finally
          lResponseJson.Free;
        end;
      finally
        if lController.CurrentModalHandle <> 0 then
        begin
          PostMessage(lController.CurrentModalHandle, WM_CLOSE, 0, 0);
        end;
        lResponseDone.SetEvent;
        CancelAndJoinWorker(lClientThread, True);
      end;
    finally
      try
        StopPipeServerBounded;
      finally
        lFallbackStop.SetEvent;
        try
          CancelAndJoinWorker(lFallbackThread, False);
        finally
          TAccessibilityAgentBridge.SetMutationEnabled(False);
        end;
      end;
    end;
  finally
    lForm.Free;
    lController.Free;
    lFallbackStop.Free;
    lFallbackDone.Free;
    lClientDone.Free;
    lResponseDone.Free;
    lModalReady.Free;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerTests.QueuedPipeInvokeControlsOpenModalOnSameConnection;
var
  lBridgeDismissed: TEvent;
  lButton: TButton;
  lCancelClient: TEvent;
  lCancelFallback: TEvent;
  lClientDone: TEvent;
  lClientError: string;
  lClientThread: TThread;
  lController: TAgentBridgeModalController;
  lDismissOperationId: string;
  lDismissResponse: string;
  lDismissStatusResponse: string;
  lFallbackDone: TEvent;
  lFallbackError: string;
  lFallbackStop: TEvent;
  lFallbackThread: TThread;
  lFallbackUsed: Boolean;
  lForm: TForm;
  lFormsResponse: string;
  lInvokeResponse: string;
  lInvokeResponseDone: TEvent;
  lModalReady: TEvent;
  lOpenOperationId: string;
  lOpenRunningResponse: string;
  lOpenStatusResponse: string;
  lPipeName: string;
  lResponseJson: TJSONObject;
begin
  lModalReady := TEvent.Create(nil, True, False, '');
  lInvokeResponseDone := TEvent.Create(nil, True, False, '');
  lBridgeDismissed := TEvent.Create(nil, True, False, '');
  lCancelClient := TEvent.Create(nil, True, False, '');
  lCancelFallback := TEvent.Create(nil, True, False, '');
  lClientDone := TEvent.Create(nil, True, False, '');
  lFallbackDone := TEvent.Create(nil, True, False, '');
  lFallbackStop := TEvent.Create(nil, True, False, '');
  lController := TAgentBridgeModalController.Create(lModalReady);
  lForm := TForm.Create(nil);
  lClientThread := nil;
  lFallbackThread := nil;
  try
    lForm.Name := 'PipeQueuedModalHostForm';
    lButton := TButton.Create(lForm);
    lButton.Name := 'OpenModalButton';
    lButton.OnClick := lController.OpenModal;
    lButton.Parent := lForm;
    lForm.Show;
    Application.ProcessMessages;

    lPipeName := Format('MaxLogicA11yBridgeQueuedModalTest.%d.%d',
      [GetCurrentProcessId, GetTickCount]);
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
    try
      lFallbackThread := TThread.CreateAnonymousThread(
        procedure
        var
          lDeadline: UInt64;
        begin
          try
            while (lModalReady.WaitFor(10) = TWaitResult.wrTimeout) and
              (lFallbackStop.WaitFor(0) = TWaitResult.wrTimeout) do
            begin
              Sleep(1);
            end;
            if lModalReady.WaitFor(0) = TWaitResult.wrSignaled then
            begin
              lDeadline := GetTickCount64 + 3000;
              while (lBridgeDismissed.WaitFor(10) = TWaitResult.wrTimeout) and
                (lCancelFallback.WaitFor(0) = TWaitResult.wrTimeout) and
                (lFallbackStop.WaitFor(0) = TWaitResult.wrTimeout) and
                (GetTickCount64 < lDeadline) do
              begin
                Sleep(1);
              end;
              if lBridgeDismissed.WaitFor(0) = TWaitResult.wrTimeout then
              begin
                lFallbackUsed := True;
                if lController.CurrentModalHandle <> 0 then
                begin
                  PostMessage(lController.CurrentModalHandle, WM_CLOSE, 0, 0);
                end;
              end;
            end;
          except
            on lException: Exception do
            begin
              lFallbackError := lException.ClassName + ': ' + lException.Message;
            end;
          end;
          lFallbackDone.SetEvent;
        end);
      lFallbackThread.FreeOnTerminate := False;

      lClientThread := TThread.CreateAnonymousThread(
        procedure
        var
          lDeadline: UInt64;
          lPipe: THandle;
          lStatus: string;
        begin
          lPipe := INVALID_HANDLE_VALUE;
          try
            lPipe := OpenPipe(lPipeName);
            lInvokeResponse := ExchangePipeLine(lPipe,
              '{"cmd":"control.invoke","target":{"formName":"PipeQueuedModalHostForm",' +
              '"controlName":"OpenModalButton"}}');
            lOpenOperationId := ResponseText(lInvokeResponse, 'operationId');
            lInvokeResponseDone.SetEvent;
            if lModalReady.WaitFor(5000) <> TWaitResult.wrSignaled then
            begin
              raise EInvalidOperation.Create('Queued invoke response arrived, but the modal form did not open.');
            end;

            lOpenRunningResponse := ExchangePipeLine(lPipe,
              '{"cmd":"operation.status","operationId":"' + lOpenOperationId +
              '","consume":false}');
            lFormsResponse := ExchangePipeLine(lPipe, '{"cmd":"forms.list"}');
            lDismissResponse := ExchangePipeLine(lPipe,
              '{"cmd":"control.invoke","target":{"formHandle":' +
              UIntToStr(NativeUInt(lController.LastModalHandle)) + ',"controlName":"ModalOkButton"}}');
            lDismissOperationId := ResponseText(lDismissResponse, 'operationId');

            lDeadline := GetTickCount64 + 5000;
            repeat
              lDismissStatusResponse := ExchangePipeLine(lPipe,
                '{"cmd":"operation.status","operationId":"' + lDismissOperationId +
                '","consume":false}');
              lStatus := ResponseText(lDismissStatusResponse, 'status');
              if (lStatus <> 'succeeded') and (lStatus <> 'failed') then
              begin
                Sleep(10);
              end;
            until (lStatus = 'succeeded') or (lStatus = 'failed') or (GetTickCount64 >= lDeadline) or
              (lCancelClient.WaitFor(0) = TWaitResult.wrSignaled);
            if lStatus <> 'succeeded' then
            begin
              raise EInvalidOperation.Create('Modal dismiss operation did not succeed: ' +
                lDismissStatusResponse);
            end;
            lBridgeDismissed.SetEvent;

            lDeadline := GetTickCount64 + 5000;
            repeat
              lOpenStatusResponse := ExchangePipeLine(lPipe,
                '{"cmd":"operation.status","operationId":"' + lOpenOperationId +
                '","consume":false}');
              lStatus := ResponseText(lOpenStatusResponse, 'status');
              if (lStatus <> 'succeeded') and (lStatus <> 'failed') then
              begin
                Sleep(10);
              end;
            until (lStatus = 'succeeded') or (lStatus = 'failed') or (GetTickCount64 >= lDeadline) or
              (lCancelClient.WaitFor(0) = TWaitResult.wrSignaled);
            if lStatus <> 'succeeded' then
            begin
              raise EInvalidOperation.Create('Modal opener operation did not succeed: ' + lOpenStatusResponse);
            end;

            lDismissStatusResponse := ExchangePipeLine(lPipe,
              '{"cmd":"operation.status","operationId":"' + lDismissOperationId + '"}');
            lOpenStatusResponse := ExchangePipeLine(lPipe,
              '{"cmd":"operation.status","operationId":"' + lOpenOperationId + '"}');
          except
            on lException: Exception do
            begin
              lClientError := lException.ClassName + ': ' + lException.Message;
            end;
          end;
          if lPipe <> INVALID_HANDLE_VALUE then
          begin
            CloseHandle(lPipe);
          end;
          lClientDone.SetEvent;
        end);
      lClientThread.FreeOnTerminate := False;
      try
        lFallbackThread.Start;
        lClientThread.Start;
        PumpUntilSignaled(lInvokeResponseDone, 5000,
          'Queued control.invoke did not return before the modal workflow continued.');
        PumpUntilSignaled(lClientDone, 10000, 'Timed out waiting for the queued modal workflow.');
        PumpUntilSignaled(lFallbackDone, 1000, 'The queued modal fallback worker did not stop.');
        lClientThread.WaitFor;
        lFallbackThread.WaitFor;

        Assert.AreEqual('', lClientError);
        Assert.AreEqual('', lFallbackError);
        Assert.IsFalse(lFallbackUsed, 'The bridge did not dismiss the modal before the fallback timeout.');

        lResponseJson := JsonObjectFrom(lInvokeResponse);
        try
          Assert.AreEqual('true', JsonText(lResponseJson, 'ok'), lInvokeResponse);
          Assert.AreEqual('queued', JsonText(lResponseJson, 'status'));
        finally
          lResponseJson.Free;
        end;
        lResponseJson := JsonObjectFrom(lOpenRunningResponse);
        try
          Assert.AreEqual('running', JsonText(lResponseJson, 'status'), lOpenRunningResponse);
        finally
          lResponseJson.Free;
        end;
        Assert.IsTrue(Pos('BridgeQueuedModalForm', lFormsResponse) > 0, lFormsResponse);
        Assert.IsTrue(Pos(UIntToStr(NativeUInt(lController.LastModalHandle)), lFormsResponse) > 0,
          lFormsResponse);
        lResponseJson := JsonObjectFrom(lDismissResponse);
        try
          Assert.AreEqual('true', JsonText(lResponseJson, 'ok'), lDismissResponse);
          Assert.AreEqual('queued', JsonText(lResponseJson, 'status'));
        finally
          lResponseJson.Free;
        end;
        lResponseJson := JsonObjectFrom(lDismissStatusResponse);
        try
          Assert.AreEqual('succeeded', JsonText(lResponseJson, 'status'), lDismissStatusResponse);
          Assert.AreEqual('true', JsonText(lResponseJson, 'consumed'), lDismissStatusResponse);
        finally
          lResponseJson.Free;
        end;
        lResponseJson := JsonObjectFrom(lOpenStatusResponse);
        try
          Assert.AreEqual('succeeded', JsonText(lResponseJson, 'status'), lOpenStatusResponse);
          Assert.AreEqual('true', JsonText(lResponseJson, 'consumed'), lOpenStatusResponse);
        finally
          lResponseJson.Free;
        end;
      finally
        lCancelClient.SetEvent;
        lCancelFallback.SetEvent;
        if lController.CurrentModalHandle <> 0 then
        begin
          PostMessage(lController.CurrentModalHandle, WM_CLOSE, 0, 0);
        end;
        CancelAndJoinWorker(lClientThread, True);
      end;
    finally
      try
        StopPipeServerBounded;
      finally
        lFallbackStop.SetEvent;
        try
          CancelAndJoinWorker(lFallbackThread, False);
        finally
          TAccessibilityAgentBridge.SetMutationEnabled(False);
        end;
      end;
    end;
  finally
    lForm.Free;
    lController.Free;
    lFallbackStop.Free;
    lFallbackDone.Free;
    lClientDone.Free;
    lCancelFallback.Free;
    lCancelClient.Free;
    lBridgeDismissed.Free;
    lInvokeResponseDone.Free;
    lModalReady.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityAgentBridgePipeServerTests);

end.
