unit MaxLogic.Accessibility.AgentBridge.PipeServer.Tests;

interface

uses
{$IFDEF DEBUG}
  System.SyncObjs,
{$ENDIF}
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('AgentBridge')]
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
{$IFDEF DEBUG}
    [Test]
    [Category('AgentBridge,AgentBridgeFailedCaptureWait')]
    procedure PipeCaptureWaitFailureCancelsPendingCapture;
    [Test]
    [Category('AgentBridge,AgentBridgeFailedCaptureWait')]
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
    [Category('AgentBridge,AgentBridgePipeBounds')]
    procedure StopWhileReadIsPending;
    [Test]
    procedure StopBeforeSubmittingWrite;
    [Test]
    procedure StopWithPendingCapture;
    [Test]
    procedure StopWithRunningCapture;
    [Test]
    [Category('AgentBridgePipeBounds')]
    procedure ReadRequestAcceptsDataAt4500Milliseconds;
    [Test]
    [Category('AgentBridgePipeBounds')]
    procedure PendingResponseWriteTimesOutAndReleasesInstance;
{$ENDIF}
    [Test]
    procedure LargeRequestReadDoesNotResizeBufferPerByte;
    [Test]
    [Category('AgentBridgePipeBounds')]
    procedure MaximumSizeRequestIsAccepted;
    [TestCase('Size limit', '0')]
    [TestCase('Idle connection', '1')]
    [TestCase('Incomplete line', '2')]
    [TestCase('Carriage returns count toward limit', '3')]
    [TestCase('UTF-8 character straddles byte limit', '4')]
    [Category('AgentBridgePipeBounds')]
    procedure InvalidConnectionYieldsToNextClient(aKind: Integer);
    [Test]
    procedure PipeConnectionAcceptsSequentialRequests;
    [Test]
    procedure PipeFormMapCapturesOnMainThreadAndSerializesOnWorker;
    [Test]
    [Category('AgentBridge,A11y190')]
    procedure PipeMaskedTextReadbackIsRequestLocal;
    [Test]
    procedure PipeRoundTripExecutesBridgeOnMainThread;
    [Test]
    procedure PipeRestartsWithSameNameAfterStop;
    [TestCase('SingleInstance', '1')]
    [TestCase('MultipleInstances', '2')]
    procedure PipeStartReportsNameAlreadyInUse(aInstanceLimit: Integer);
    [Test]
    [Category('AgentBridge,AgentBridgeModalWorkflow')]
    procedure SynchronousPipeClickWaitsForModalDismissal;
    [Test]
    [Category('AgentBridge,AgentBridgeModalWorkflow')]
    procedure QueuedPipeInvokeControlsOpenModalOnSameConnection;
  end;

implementation

uses
  System.Classes, System.Diagnostics, System.JSON, {$IFNDEF DEBUG}System.SyncObjs,{$ENDIF} System.SysUtils,
  Winapi.Messages, Winapi.Windows,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.AgentBridge.PipeServer,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner;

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

function OpenPipe(const aPipeName: string): THandle;
var
  lPipePath: string;
begin
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(aPipeName);
  if not WaitNamedPipe(PChar(lPipePath), 5000) then
  begin
    RaiseLastOSError;
  end;

  Result := CreateFile(PChar(lPipePath), GENERIC_READ or GENERIC_WRITE, 0, nil, OPEN_EXISTING,
    FILE_ATTRIBUTE_NORMAL, 0);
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

procedure TAccessibilityAgentBridgePipeServerTests.PipeRemainsReachableBetweenClients;
var
  lAtBoundary: TEvent;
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
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        if aPoint <> ptAfterDisconnect then
        begin
          Exit;
        end;
        lAtBoundary.SetEvent;
        lRelease.WaitFor(2 * cStopTestSetupMs);
      end);

    TAccessibilityAgentBridgePipeServer.Start(lPipeName);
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
    StopPipeServerBounded;
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lRelease.Free;
    lAtBoundary.Free;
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
  try
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(
      procedure(aPoint: TAgentBridgePipeTestPoint)
      begin
        if aPoint = ptBeforeWrite then
        begin
          lWriteReady := True;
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
    lPipe := OpenPipe(lPipeName);

    lRequest := '{"cmd":"' + StringOfChar('x', cPipeBufferSize - Length('{"cmd":""}')) + '"}';
    Assert.IsTrue(TEncoding.UTF8.GetByteCount(TAccessibilityAgentBridge.Execute(lRequest)) + 1 >
      cPipeBufferSize, 'The response must force an overlapped write while the client reads nothing.');
    WritePipeLine(lPipe, lRequest);
    PumpUntilSignaled(lDisconnected, cStopTestSetupMs, 'A timed-out write did not release the pipe.');
    Assert.AreEqual<Cardinal>(5000, lWriteTimeout, 'The pending response write must have a five-second deadline.');
    Assert.IsFalse(PeekNamedPipe(lPipe, nil, 0, nil, nil, nil), 'The timed-out client must be disconnected.');
    Assert.AreEqual('hello', ResponseText(RequestPipeLineFromWorker(lPipeName, '{"cmd":"hello"}'), 'cmd'));
  finally
    if lPipe <> INVALID_HANDLE_VALUE then
    begin
      CloseHandle(lPipe);
    end;
    TAccessibilityAgentBridgePipeServer.Stop;
    TAccessibilityAgentBridgePipeServerInternals.SetTestDeadlines(nil, nil);
    TAccessibilityAgentBridgePipeServerInternals.SetTestHook(nil);
    lDisconnected.Free;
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
  lPipe: THandle;
  lPipeName: string;
  lRequest: string;
  lResponse: string;
  lStopwatch: TStopwatch;
  lWritten: DWORD;
begin
  lPipeName := Format('MaxLogicA11yBridgeRejectRequest.%d.%d', [GetCurrentProcessId, GetTickCount]);
  TAccessibilityAgentBridgePipeServer.Start(lPipeName);
  try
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
    finally
      CloseHandle(lPipe);
    end;
  finally
    TAccessibilityAgentBridgePipeServer.Stop;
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
