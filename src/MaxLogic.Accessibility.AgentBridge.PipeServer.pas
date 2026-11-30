unit MaxLogic.Accessibility.AgentBridge.PipeServer;

interface

type
  TAccessibilityAgentBridgePipeServer = record
  public
    class function DefaultPipeName: string; static;
    class function PipeName: string; static;
    class function PipePath(const aPipeName: string): string; static;
    class function Running: Boolean; static;
    class procedure Start(const aPipeName: string = ''); static;
    class procedure Stop; static;
  end;

{$IFDEF DEBUG}
  TAgentBridgePipeTestPoint = (ptAfterDisconnect, ptBeforeFirstConnect, ptBeforeRead, ptBeforeWrite,
    ptStopRequested, ptReadPending);
  TAgentBridgePipeTestHook = reference to procedure(aPoint: TAgentBridgePipeTestPoint);
  TAgentBridgePipeTestElapsed = reference to function: Int64;
  TAgentBridgePipeTestWait = reference to function(aIoEvent: NativeUInt; aTimeoutMs: Cardinal;
    out aWaitResult: Cardinal): Boolean;

  TAccessibilityAgentBridgePipeServerInternals = record
    class procedure SetTestHook(const aHook: TAgentBridgePipeTestHook); static;
    class procedure SetTestDeadlines(const aElapsed: TAgentBridgePipeTestElapsed;
      const aWait: TAgentBridgePipeTestWait); static;
  end;
{$ENDIF}

implementation

uses
  System.Classes, System.Diagnostics, System.SyncObjs, System.SysUtils,
  Winapi.Windows,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Diagnostics;

const
  cPipeBufferSize = 65536;
  cPipePrefix = '\\.\pipe\';
  cPipeRejectRemoteClients = $00000008;
  cReadyTimeoutMs = 5000;
  cRequestReadInitialCapacity = 1024;
  cMaximumRequestBytes = 1048576;
  cConnectedIoDeadlineMs = 5000;

resourcestring
  SRequestTooLarge = 'Request line exceeds the limit of %d UTF-8 bytes.';

type
  TPipeReadResult = (rrDisconnected, rrRequest, rrTooLarge);

  TPipeReadBuffer = record
    Bytes: array[0..511] of Byte;
    Count: DWORD;
    Offset: DWORD;
  end;

  TAccessibilityAgentBridgePipeServerThread = class(TThread)
  private
    fIoEvent: TEvent;
    fPipeName: string;
    fPipePath: string;
    fReadyError: string;
    fReadyEvent: TEvent;
    fStopEvent: TEvent;
    function CompletePendingIo(aPipe: THandle; var aOverlapped: TOverlapped; out aTransferred: DWORD;
      aTimeoutMs: DWORD): Boolean;
    function ConnectClient(aPipe: THandle): Boolean;
    function ReadChunk(aPipe: THandle; var aBuffer: TPipeReadBuffer; aTimeoutMs: DWORD): Boolean;
    function ReadRequest(aPipe: THandle; var aBuffer: TPipeReadBuffer; out aRequest: string): TPipeReadResult;
    procedure AwaitRejectedClientClose(aPipe: THandle);
    procedure DisconnectClient(aPipe: THandle);
    procedure HandleClient(aPipe: THandle);
    procedure MarkReady(const aError: string);
    procedure ReportClientException(aException: Exception);
    procedure PrepareOverlapped(out aOverlapped: TOverlapped);
    function WriteResponse(aPipe: THandle; const aResponse: string): Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(const aPipeName: string);
    destructor Destroy; override;
    function WaitUntilReady(aTimeoutMs: Cardinal): Boolean;
    procedure StopAndWait;
    property PipeName: string read fPipeName;
    property PipePath: string read fPipePath;
    property ReadyError: string read fReadyError;
  end;

var
  gPipeServerLock: TObject;
  gPipeServerThread: TAccessibilityAgentBridgePipeServerThread;
{$IFDEF DEBUG}
  gPipeTestHook: TAgentBridgePipeTestHook;
  gPipeTestElapsed: TAgentBridgePipeTestElapsed;
  gPipeTestWait: TAgentBridgePipeTestWait;

class procedure TAccessibilityAgentBridgePipeServerInternals.SetTestDeadlines(
  const aElapsed: TAgentBridgePipeTestElapsed; const aWait: TAgentBridgePipeTestWait);
begin
  gPipeTestElapsed := aElapsed;
  gPipeTestWait := aWait;
end;

class procedure TAccessibilityAgentBridgePipeServerInternals.SetTestHook(const aHook: TAgentBridgePipeTestHook);
begin
  gPipeTestHook := aHook;
end;

procedure NotifyTestHook(aPoint: TAgentBridgePipeTestPoint);
begin
  if Assigned(gPipeTestHook) then
  begin
    gPipeTestHook(aPoint);
  end;
end;
{$ENDIF}

function ReadElapsedMilliseconds(const aStopwatch: TStopwatch): Int64;
begin
{$IFDEF DEBUG}
  if Assigned(gPipeTestElapsed) then
  begin
    Exit(gPipeTestElapsed());
  end;
{$ENDIF}
  Result := aStopwatch.ElapsedMilliseconds;
end;

function RemainingConnectedIoTime(aElapsedMs: Int64): DWORD;
begin
  Result := 0;
  if (aElapsedMs >= 0) and (aElapsedMs < cConnectedIoDeadlineMs) then
  begin
    Result := cConnectedIoDeadlineMs - aElapsedMs;
  end;
end;

function NormalizePipeName(const aPipeName: string): string;
begin
  Result := aPipeName.Trim;
  if Result = '' then
  begin
    Result := TAccessibilityAgentBridgePipeServer.DefaultPipeName;
  end;
end;

constructor TAccessibilityAgentBridgePipeServerThread.Create(const aPipeName: string);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  fIoEvent := TEvent.Create(nil, True, False, '');
  fReadyEvent := TEvent.Create(nil, True, False, '');
  fStopEvent := TEvent.Create(nil, True, False, '');
  fPipeName := aPipeName;
  fPipePath := TAccessibilityAgentBridgePipeServer.PipePath(aPipeName);
end;

destructor TAccessibilityAgentBridgePipeServerThread.Destroy;
begin
  inherited Destroy;
  fStopEvent.Free;
  fReadyEvent.Free;
  fIoEvent.Free;
end;

function TAccessibilityAgentBridgePipeServerThread.CompletePendingIo(aPipe: THandle;
  var aOverlapped: TOverlapped; out aTransferred: DWORD;
  aTimeoutMs: DWORD): Boolean;
var
  lError: DWORD;
  lHandles: array[0..1] of THandle;
  lWait: DWORD;
begin
  if GetLastError <> ERROR_IO_PENDING then
  begin
    Exit(False);
  end;

  lHandles[0] := fStopEvent.Handle;
  lHandles[1] := aOverlapped.hEvent;
{$IFDEF DEBUG}
  if (aTimeoutMs = INFINITE) or not Assigned(gPipeTestWait) or not gPipeTestWait(aOverlapped.hEvent, aTimeoutMs, lWait) then
{$ENDIF}
  begin
    lWait := WaitForMultipleObjects(Length(lHandles), @lHandles, False, aTimeoutMs);
  end;
  if lWait = WAIT_OBJECT_0 + 1 then
  begin
    Exit(GetOverlappedResult(aPipe, aOverlapped, aTransferred, False));
  end;

  lError := ERROR_OPERATION_ABORTED;
  if lWait = WAIT_FAILED then
  begin
    lError := GetLastError;
  end else if lWait = WAIT_TIMEOUT then
  begin
    lError := ERROR_TIMEOUT;
  end;
  // Cancellation can race with completion. Drain the operation before releasing its buffer or OVERLAPPED.
  CancelIoEx(aPipe, @aOverlapped);
  GetOverlappedResult(aPipe, aOverlapped, aTransferred, True);
  SetLastError(lError);
  Result := False;
end;

function TAccessibilityAgentBridgePipeServerThread.ConnectClient(aPipe: THandle): Boolean;
var
  lError: DWORD;
  lOverlapped: TOverlapped;
  lTransferred: DWORD;
begin
  Result := False;
  PrepareOverlapped(lOverlapped);
  if ConnectNamedPipe(aPipe, @lOverlapped) or CompletePendingIo(aPipe, lOverlapped, lTransferred, INFINITE) then
  begin
    Exit(True);
  end;

  lError := GetLastError;
  if lError = ERROR_PIPE_CONNECTED then
  begin
    Exit(True);
  end;

  // A client can open and close the first instance before we call ConnectNamedPipe.
  if (lError = ERROR_NO_DATA) or ((lError = ERROR_OPERATION_ABORTED) and Terminated) then
  begin
    Exit;
  end;
  RaiseLastOSError(lError, 'ConnectNamedPipe');
end;

procedure TAccessibilityAgentBridgePipeServerThread.DisconnectClient(aPipe: THandle);
var
  lError: DWORD;
begin
  if not DisconnectNamedPipe(aPipe) then
  begin
    lError := GetLastError;
    if lError <> ERROR_PIPE_NOT_CONNECTED then
    begin
      RaiseLastOSError(lError, 'DisconnectNamedPipe');
    end;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerThread.Execute;
var
  lError: DWORD;
  lMessage: string;
  lPipe: THandle;
begin
  lPipe := CreateNamedPipe(PChar(fPipePath), PIPE_ACCESS_DUPLEX or FILE_FLAG_OVERLAPPED or
    FILE_FLAG_FIRST_PIPE_INSTANCE, PIPE_TYPE_BYTE or PIPE_READMODE_BYTE or PIPE_WAIT or cPipeRejectRemoteClients,
    1, cPipeBufferSize, cPipeBufferSize, 0, nil);
  if lPipe = INVALID_HANDLE_VALUE then
  begin
    lError := GetLastError;
    if (lError = ERROR_ACCESS_DENIED) or (lError = ERROR_PIPE_BUSY) then
    begin
      MarkReady(Format('Pipe name already in use: "%s".', [fPipeName]));
    end else begin
      MarkReady(SysErrorMessage(lError));
    end;
    Exit;
  end;

  try
    try
      MarkReady('');
{$IFDEF DEBUG}
      NotifyTestHook(ptBeforeFirstConnect);
{$ENDIF}
      while not Terminated do
      begin
        if ConnectClient(lPipe) and not Terminated then
        begin
          try
            HandleClient(lPipe);
          except
            on lException: Exception do
            begin
              ReportClientException(lException);
            end;
          end;
        end;

        // Re-arm this instance so its name stays registered between clients.
        DisconnectClient(lPipe);
{$IFDEF DEBUG}
        NotifyTestHook(ptAfterDisconnect);
{$ENDIF}
      end;
    finally
      // The first instance can already have a client even if Stop skipped the accept loop.
      try
        DisconnectClient(lPipe);
      finally
        CloseHandle(lPipe);
      end;
    end;
  except
    on lException: Exception do
    begin
      lMessage := Format('MaxLogic accessibility agent bridge pipe server "%s" stopped: %s',
        [fPipeName, lException.Message]);
      OutputDebugString(PChar(lMessage));
      TAccessibilityDiagnostics.Log(lMessage);
    end;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerThread.AwaitRejectedClientClose(aPipe: THandle);
var
  lBuffer: TPipeReadBuffer;
  lTimeoutMs: DWORD;
  lStopwatch: TStopwatch;
begin
  // DisconnectNamedPipe discards unread output. Let the client read the error and close its handle.
  // Drain the remaining input without buffering it, using one deadline for a client that stays open.
  lBuffer := Default(TPipeReadBuffer);
  lStopwatch := TStopwatch.StartNew;
  while not Terminated do
  begin
    lTimeoutMs := RemainingConnectedIoTime(lStopwatch.ElapsedMilliseconds);
    if (lTimeoutMs = 0) or not ReadChunk(aPipe, lBuffer, lTimeoutMs) then
    begin
      Exit;
    end;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerThread.HandleClient(aPipe: THandle);
var
  lBuffer: TPipeReadBuffer;
  lRequest: string;
  lResponse: string;
begin
  lBuffer.Count := 0;
  lBuffer.Offset := 0;
  while not Terminated do
  begin
    case ReadRequest(aPipe, lBuffer, lRequest) of
      rrDisconnected:
        Exit;
      rrTooLarge:
        begin
          lResponse := TAccessibilityAgentBridgeInternals.TransportErrorResponse('request_too_large',
            Format(SRequestTooLarge, [cMaximumRequestBytes]));
          if not Terminated and WriteResponse(aPipe, lResponse) then
          begin
            AwaitRejectedClientClose(aPipe);
          end;
          Exit;
        end;
      rrRequest:
        begin
          lResponse := TAccessibilityAgentBridgeInternals.ExecuteTransportRequest(lRequest, fStopEvent.Handle);
          if Terminated or not WriteResponse(aPipe, lResponse) then
          begin
            Exit;
          end;
        end;
    end;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerThread.MarkReady(const aError: string);
begin
  fReadyError := aError;
  fReadyEvent.SetEvent;
end;

procedure TAccessibilityAgentBridgePipeServerThread.PrepareOverlapped(out aOverlapped: TOverlapped);
begin
  fIoEvent.ResetEvent;
  aOverlapped := Default(TOverlapped);
  aOverlapped.hEvent := fIoEvent.Handle;
end;

procedure TAccessibilityAgentBridgePipeServerThread.ReportClientException(aException: Exception);
begin
  if Terminated then
  begin
    Exit;
  end;

  // Request exceptions may originate in control getters and can contain application text.
  OutputDebugString(PChar('MaxLogic accessibility agent bridge pipe request failed: ' + aException.ClassName));
end;

function TAccessibilityAgentBridgePipeServerThread.ReadChunk(aPipe: THandle; var aBuffer: TPipeReadBuffer;
  aTimeoutMs: DWORD): Boolean;
var
  lError: DWORD;
  lOverlapped: TOverlapped;
begin
  aBuffer.Offset := 0;
  PrepareOverlapped(lOverlapped);
  if not ReadFile(aPipe, aBuffer.Bytes, SizeOf(aBuffer.Bytes), aBuffer.Count, @lOverlapped) then
  begin
{$IFDEF DEBUG}
    if GetLastError = ERROR_IO_PENDING then
    begin
      NotifyTestHook(ptReadPending);
      SetLastError(ERROR_IO_PENDING);
    end;
{$ENDIF}
    if not CompletePendingIo(aPipe, lOverlapped, aBuffer.Count, aTimeoutMs) then
    begin
      lError := GetLastError;
      if (lError = ERROR_BROKEN_PIPE) or (lError = ERROR_NO_DATA) or (lError = ERROR_OPERATION_ABORTED) or
        (lError = ERROR_TIMEOUT) then
      begin
        Exit(False);
      end;
      RaiseLastOSError(lError);
    end;
  end;
  Result := aBuffer.Count > 0;
end;

function TAccessibilityAgentBridgePipeServerThread.ReadRequest(aPipe: THandle; var aBuffer: TPipeReadBuffer;
  out aRequest: string): TPipeReadResult;
var
  lByte: Byte;
  lByteCount: Integer;
  lBytes: TBytes;
  lCapacity: Integer;
  lTimeoutMs: DWORD;
  lLength: Integer;
  lMetricsEnabled: Boolean;
  lResizeCount: Integer;
  lStopwatch: TStopwatch;
begin
  aRequest := '';
  lByteCount := 0;
  lCapacity := 0;
  lLength := 0;
  lResizeCount := 0;
  lMetricsEnabled := TAccessibilityDiagnostics.AgentBridgePipeMetricsEnabled;
  lStopwatch := TStopwatch.StartNew;
  while not Terminated do
  begin
    if aBuffer.Offset = aBuffer.Count then
    begin
{$IFDEF DEBUG}
      NotifyTestHook(ptBeforeRead);
{$ENDIF}
      lTimeoutMs := RemainingConnectedIoTime(ReadElapsedMilliseconds(lStopwatch));
      if (lTimeoutMs = 0) or not ReadChunk(aPipe, aBuffer, lTimeoutMs) or
        (ReadElapsedMilliseconds(lStopwatch) >= cConnectedIoDeadlineMs) then
      begin
        Exit(rrDisconnected);
      end;
    end;

    lByte := aBuffer.Bytes[aBuffer.Offset];
    Inc(aBuffer.Offset);
    if lByte = 10 then
    begin
      aRequest := TEncoding.UTF8.GetString(lBytes, 0, lLength);
      if lMetricsEnabled then
      begin
        TAccessibilityDiagnostics.RecordAgentBridgePipeRequestRead(lByteCount, lResizeCount, lStopwatch.ElapsedTicks);
      end;
      Exit(rrRequest);
    end;

    if lByteCount = cMaximumRequestBytes then
    begin
      Exit(rrTooLarge);
    end;
    Inc(lByteCount);
    if lByte = 13 then
    begin
      Continue;
    end;
    if lLength >= lCapacity then
    begin
      if lCapacity = 0 then
      begin
        lCapacity := cRequestReadInitialCapacity;
      end else begin
        lCapacity := lCapacity * 2;
      end;
      SetLength(lBytes, lCapacity);
      Inc(lResizeCount);
    end;
    lBytes[lLength] := lByte;
    Inc(lLength);
  end;
  Result := rrDisconnected;
end;

procedure TAccessibilityAgentBridgePipeServerThread.StopAndWait;
begin
  Terminate;
  fStopEvent.SetEvent;
{$IFDEF DEBUG}
  NotifyTestHook(ptStopRequested);
{$ENDIF}
  // On the VCL thread TThread.WaitFor dispatches queued callbacks, including bridge commands.
  if WaitForSingleObject(Handle, INFINITE) = WAIT_FAILED then
  begin
    RaiseLastOSError;
  end;
end;

function TAccessibilityAgentBridgePipeServerThread.WaitUntilReady(aTimeoutMs: Cardinal): Boolean;
begin
  Result := fReadyEvent.WaitFor(aTimeoutMs) = TWaitResult.wrSignaled;
end;

function TAccessibilityAgentBridgePipeServerThread.WriteResponse(aPipe: THandle; const aResponse: string): Boolean;
var
  lBytes: TBytes;
  lBytesWritten: DWORD;
  lError: DWORD;
  lOverlapped: TOverlapped;
begin
  lBytes := TEncoding.UTF8.GetBytes(aResponse + #10);
{$IFDEF DEBUG}
  NotifyTestHook(ptBeforeWrite);
{$ENDIF}
  PrepareOverlapped(lOverlapped);
  if not WriteFile(aPipe, lBytes[0], DWORD(Length(lBytes)), lBytesWritten, @lOverlapped) and
    not CompletePendingIo(aPipe, lOverlapped, lBytesWritten, cConnectedIoDeadlineMs) then
  begin
    lError := GetLastError;
    if (lError = ERROR_BROKEN_PIPE) or (lError = ERROR_NO_DATA) or (lError = ERROR_OPERATION_ABORTED) or
      (lError = ERROR_TIMEOUT) then
    begin
      Exit(False);
    end;
    RaiseLastOSError(lError);
  end;
  Result := lBytesWritten = DWORD(Length(lBytes));
end;

class function TAccessibilityAgentBridgePipeServer.DefaultPipeName: string;
begin
  Result := Format('MaxLogicAccessibilityAgentBridge.%d', [GetCurrentProcessId]);
end;

class function TAccessibilityAgentBridgePipeServer.PipeName: string;
begin
  TMonitor.Enter(gPipeServerLock);
  try
    if gPipeServerThread = nil then
    begin
      Exit('');
    end;
    Result := gPipeServerThread.PipeName;
  finally
    TMonitor.Exit(gPipeServerLock);
  end;
end;

class function TAccessibilityAgentBridgePipeServer.PipePath(const aPipeName: string): string;
var
  lPipeName: string;
begin
  lPipeName := aPipeName.Trim;
  if lPipeName = '' then
  begin
    raise EArgumentException.Create('Pipe name must not be empty.');
  end;

  if SameText(Copy(lPipeName, 1, Length(cPipePrefix)), cPipePrefix) then
  begin
    Result := lPipeName;
  end else begin
    Result := cPipePrefix + lPipeName;
  end;
end;

class function TAccessibilityAgentBridgePipeServer.Running: Boolean;
begin
  TMonitor.Enter(gPipeServerLock);
  try
    Result := (gPipeServerThread <> nil) and not gPipeServerThread.Finished;
  finally
    TMonitor.Exit(gPipeServerLock);
  end;
end;

class procedure TAccessibilityAgentBridgePipeServer.Start(const aPipeName: string);
var
  lPipeName: string;
  lThread: TAccessibilityAgentBridgePipeServerThread;
begin
  lPipeName := NormalizePipeName(aPipeName);
  TMonitor.Enter(gPipeServerLock);
  try
    if (gPipeServerThread <> nil) and not gPipeServerThread.Finished then
    begin
      if SameText(gPipeServerThread.PipeName, lPipeName) then
      begin
        Exit;
      end;
      raise Exception.CreateFmt('Agent bridge pipe server is already running as "%s".',
        [gPipeServerThread.PipeName]);
    end;

    FreeAndNil(gPipeServerThread);
    lThread := TAccessibilityAgentBridgePipeServerThread.Create(lPipeName);
    try
      gPipeServerThread := lThread;
      lThread.Start;
      if not lThread.WaitUntilReady(cReadyTimeoutMs) then
      begin
        gPipeServerThread := nil;
        lThread.StopAndWait;
        raise Exception.Create('Timed out while starting agent bridge pipe server.');
      end;

      if lThread.ReadyError <> '' then
      begin
        gPipeServerThread := nil;
        lThread.StopAndWait;
        raise Exception.Create('Could not start agent bridge pipe server: ' + lThread.ReadyError);
      end;
    except
      if gPipeServerThread = lThread then
      begin
        gPipeServerThread := nil;
      end;
      lThread.Free;
      raise;
    end;
  finally
    TMonitor.Exit(gPipeServerLock);
  end;
end;

class procedure TAccessibilityAgentBridgePipeServer.Stop;
var
  lThread: TAccessibilityAgentBridgePipeServerThread;
begin
  TMonitor.Enter(gPipeServerLock);
  try
    lThread := gPipeServerThread;
    gPipeServerThread := nil;
  finally
    TMonitor.Exit(gPipeServerLock);
  end;

  if lThread = nil then
  begin
    Exit;
  end;

  lThread.StopAndWait;
  lThread.Free;
end;

initialization
  gPipeServerLock := TObject.Create;

finalization
  TAccessibilityAgentBridgePipeServer.Stop;
  FreeAndNil(gPipeServerLock);

end.
