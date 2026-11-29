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
  TAgentBridgePipeTestPoint = (ptAfterDisconnect, ptBeforeFirstConnect, ptBeforeRead, ptBeforeWrite, ptStopRequested);
  TAgentBridgePipeTestHook = reference to procedure(aPoint: TAgentBridgePipeTestPoint);

  TAccessibilityAgentBridgePipeServerInternals = record
    class procedure SetTestHook(const aHook: TAgentBridgePipeTestHook); static;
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

type
  TAccessibilityAgentBridgePipeServerThread = class(TThread)
  private
    fIoEvent: TEvent;
    fPipeName: string;
    fPipePath: string;
    fReadyError: string;
    fReadyEvent: TEvent;
    fStopEvent: TEvent;
    function CompletePendingIo(aPipe: THandle; var aOverlapped: TOverlapped; out aTransferred: DWORD): Boolean;
    function ConnectClient(aPipe: THandle): Boolean;
    function ReadRequest(aPipe: THandle; out aRequest: string): Boolean;
    procedure DisconnectClient(aPipe: THandle);
    procedure HandleClient(aPipe: THandle);
    procedure MarkReady(const aError: string);
    procedure ReportClientException(aException: Exception);
    procedure PrepareOverlapped(out aOverlapped: TOverlapped);
    procedure WriteResponse(aPipe: THandle; const aResponse: string);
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
  var aOverlapped: TOverlapped; out aTransferred: DWORD): Boolean;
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
  lWait := WaitForMultipleObjects(Length(lHandles), @lHandles, False, INFINITE);
  if lWait = WAIT_OBJECT_0 + 1 then
  begin
    Exit(GetOverlappedResult(aPipe, aOverlapped, aTransferred, False));
  end;

  lError := ERROR_OPERATION_ABORTED;
  if lWait = WAIT_FAILED then
  begin
    lError := GetLastError;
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
  if ConnectNamedPipe(aPipe, @lOverlapped) or CompletePendingIo(aPipe, lOverlapped, lTransferred) then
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

procedure TAccessibilityAgentBridgePipeServerThread.HandleClient(aPipe: THandle);
var
  lRequest: string;
  lResponse: string;
begin
  while not Terminated and ReadRequest(aPipe, lRequest) do
  begin
    lResponse := TAccessibilityAgentBridgeInternals.ExecuteTransportRequest(lRequest, fStopEvent.Handle);
    if not Terminated then
    begin
      WriteResponse(aPipe, lResponse);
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

function TAccessibilityAgentBridgePipeServerThread.ReadRequest(aPipe: THandle; out aRequest: string): Boolean;
var
  i: Integer;
  lBuffer: array[0..511] of Byte;
  lBytes: TBytes;
  lBytesRead: DWORD;
  lByteCount: Integer;
  lCapacity: Integer;
  lError: DWORD;
  lLength: Integer;
  lMetricsEnabled: Boolean;
  lNewCapacity: Integer;
  lOverlapped: TOverlapped;
  lResizeCount: Integer;
  lStopwatch: TStopwatch;
begin
  lByteCount := 0;
  lCapacity := 0;
  lLength := 0;
  lResizeCount := 0;
  lMetricsEnabled := TAccessibilityDiagnostics.AgentBridgePipeMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;
  while not Terminated do
  begin
{$IFDEF DEBUG}
    NotifyTestHook(ptBeforeRead);
{$ENDIF}
    PrepareOverlapped(lOverlapped);
    if not ReadFile(aPipe, lBuffer, SizeOf(lBuffer), lBytesRead, @lOverlapped) and
      not CompletePendingIo(aPipe, lOverlapped, lBytesRead) then
    begin
      lError := GetLastError;
      if (lError = ERROR_BROKEN_PIPE) or (lError = ERROR_OPERATION_ABORTED) then
      begin
        aRequest := '';
        Exit(False);
      end;
      RaiseLastOSError(lError);
    end;

    if lBytesRead = 0 then
    begin
      aRequest := '';
      Exit(False);
    end;

    for i := 0 to Pred(lBytesRead) do
    begin
      if lBuffer[i] = 10 then
      begin
        aRequest := TEncoding.UTF8.GetString(lBytes, 0, lLength);
        if lMetricsEnabled then
        begin
          TAccessibilityDiagnostics.RecordAgentBridgePipeRequestRead(lByteCount, lResizeCount,
            lStopwatch.ElapsedTicks);
        end;
        Exit(True);
      end;

      if lBuffer[i] <> 13 then
      begin
        if lLength >= lCapacity then
        begin
          if lCapacity = 0 then
          begin
            lNewCapacity := cRequestReadInitialCapacity;
          end else begin
            lNewCapacity := lCapacity * 2;
          end;
          while lNewCapacity <= lLength do
          begin
            lNewCapacity := lNewCapacity * 2;
          end;
          SetLength(lBytes, lNewCapacity);
          lCapacity := lNewCapacity;
          Inc(lResizeCount);
        end;
        lBytes[lLength] := lBuffer[i];
        Inc(lLength);
        Inc(lByteCount);
      end;
    end;
  end;

  aRequest := '';
  Result := False;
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

procedure TAccessibilityAgentBridgePipeServerThread.WriteResponse(aPipe: THandle; const aResponse: string);
var
  lBytes: TBytes;
  lBytesWritten: DWORD;
  lOverlapped: TOverlapped;
begin
  lBytes := TEncoding.UTF8.GetBytes(aResponse + #10);
{$IFDEF DEBUG}
  NotifyTestHook(ptBeforeWrite);
{$ENDIF}
  PrepareOverlapped(lOverlapped);
  if not WriteFile(aPipe, lBytes[0], DWORD(Length(lBytes)), lBytesWritten, @lOverlapped) and
    not CompletePendingIo(aPipe, lOverlapped, lBytesWritten) then
  begin
    RaiseLastOSError;
  end;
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
