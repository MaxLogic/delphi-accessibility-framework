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
    ptStopRequested, ptConnectPending, ptReadPending, ptWritePending);
  TAgentBridgePipeTestHook = reference to procedure(aPoint: TAgentBridgePipeTestPoint);
  TAgentBridgePipeTestElapsed = reference to function: Int64;
  TAgentBridgePipeTestWait = reference to function(aIoEvent: NativeUInt; aTimeoutMs: Cardinal;
    out aWaitResult: Cardinal): Boolean;
  TAgentBridgePipeResourceCounts = record
    PipeInstances: Integer;
    Events: Integer;
    WorkerThreads: Integer;
  end;

  TAccessibilityAgentBridgePipeServerInternals = record
    class function ResourceCounts: TAgentBridgePipeResourceCounts; static;
    class procedure SetTestHook(const aHook: TAgentBridgePipeTestHook); static;
    class procedure SetTestDeadlines(const aElapsed: TAgentBridgePipeTestElapsed;
      const aWait: TAgentBridgePipeTestWait); static;
  end;
{$ENDIF}

implementation

uses
  System.Classes, System.Diagnostics, System.Math, System.SyncObjs, System.SysUtils,
  Winapi.Windows,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Diagnostics;

const
  cPipeBufferSize = 65536;
  cPipePrefix = '\\.\pipe\';
  cPipeRejectRemoteClients = $00000008;
  cPipeInstanceCount = 8;
  cRequestReadInitialCapacity = 1024;
  cMaximumRequestBytes = 1048576;
  cConnectedIoDeadlineMs = 5000;

resourcestring
  SRequestTooLarge = 'Request line exceeds the limit of %d UTF-8 bytes.';

type
  TPipeReadResult = (rrDisconnected, rrRequest, rrTooLarge);

  // Windows IO_STATUS_BLOCK and FILE_PIPE_LOCAL_INFORMATION layouts.
  TPipeIoStatusBlock = record
    fStatusOrPointer: NativeUInt;
    fInformation: NativeUInt;
  end;

  TPipeLocalInformation = record
    fNamedPipeType: ULONG;
    fNamedPipeConfiguration: ULONG;
    fMaximumInstances: ULONG;
    fCurrentInstances: ULONG;
    fInboundQuota: ULONG;
    fReadDataAvailable: ULONG;
    fOutboundQuota: ULONG;
    fWriteQuotaAvailable: ULONG;
    fNamedPipeState: ULONG;
    fNamedPipeEnd: ULONG;
  end;

function NtQueryInformationFile(aFile: THandle; out aIoStatus: TPipeIoStatusBlock;
  out aInformation: TPipeLocalInformation; aLength, aInformationClass: ULONG): LongInt; stdcall;
  external 'ntdll.dll';

function PipeClientConnected(aPipe: THandle): Boolean;
const
  cFilePipeLocalInformation = 24;
  cFilePipeConnectedState = 3;
var
  lInformation: TPipeLocalInformation;
  lIoStatus: TPipeIoStatusBlock;
begin
  if aPipe = 0 then
  begin
    Exit(True);
  end;
  // PeekNamedPipe can succeed in the closing state when unread bytes remain.
  Result := (NtQueryInformationFile(aPipe, lIoStatus, lInformation, SizeOf(lInformation),
    cFilePipeLocalInformation) = 0) and (lInformation.fNamedPipeState = cFilePipeConnectedState);
end;

type

  TPipeReadBuffer = record
    Bytes: array[0..8191] of Byte;
    Count: DWORD;
    Offset: DWORD;
  end;

  TAccessibilityAgentBridgePipeServerThread = class(TThread)
  private
    fIoEvent: TEvent;
    fPipe: THandle;
    fPipeName: string;
    fReadBuffer: TPipeReadBuffer;
    fRequestBytes: TBytes;
    fResumed: Boolean;
    fStopEvent: TEvent;
    fWriteBytes: TBytes;
    function CompletePendingIo(aPipe: THandle; var aOverlapped: TOverlapped; out aTransferred: DWORD;
      aTimeoutMs: DWORD): Boolean;
    function ConnectClient(aPipe: THandle): Boolean;
    function ReadChunk(aPipe: THandle; var aBuffer: TPipeReadBuffer; aTimeoutMs: DWORD): Boolean;
    function ReadRequest(aPipe: THandle; var aBuffer: TPipeReadBuffer; out aRequest: string): TPipeReadResult;
    procedure AwaitRejectedClientClose(aPipe: THandle);
    procedure DisconnectClient(aPipe: THandle);
    procedure HandleClient(aPipe: THandle);
    procedure ReportClientException(aException: Exception);
    procedure PrepareOverlapped(out aOverlapped: TOverlapped);
    function WriteResponse(aPipe: THandle; const aResponse: string): Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(const aPipeName, aPipePath: string; aStopEvent: TEvent; aFirstInstance: Boolean);
    destructor Destroy; override;
    procedure StartWorker;
  end;

  TAgentBridgePipeInstances = class
  private
    fName: string;
{$IFDEF DEBUG}
    fReady: Boolean;
{$ENDIF}
    fStopEvent: TEvent;
    fWorkers: array[0..cPipeInstanceCount - 1] of TAccessibilityAgentBridgePipeServerThread;
  public
    constructor Create(const aName: string);
    destructor Destroy; override;
    function Running: Boolean;
    function AllWorkersRunning: Boolean;
    property Name: string read fName;
  end;

var
  gPipeServerLock: TObject;
  gPipeInstances: TAgentBridgePipeInstances;
{$IFDEF DEBUG}
  gPipeTestHook: TAgentBridgePipeTestHook;
  gPipeTestElapsed: TAgentBridgePipeTestElapsed;
  gPipeTestWait: TAgentBridgePipeTestWait;

class function TAccessibilityAgentBridgePipeServerInternals.ResourceCounts: TAgentBridgePipeResourceCounts;
var
  lFlags: DWORD;
  lWorker: TAccessibilityAgentBridgePipeServerThread;
begin
  Result := Default(TAgentBridgePipeResourceCounts);
  System.TMonitor.Enter(gPipeServerLock);
  try
    if gPipeInstances = nil then
    begin
      Exit;
    end;
    Result.Events := Ord(GetHandleInformation(gPipeInstances.fStopEvent.Handle, lFlags));
    for lWorker in gPipeInstances.fWorkers do
    begin
      Inc(Result.PipeInstances, Ord(GetHandleInformation(lWorker.fPipe, lFlags)));
      Inc(Result.Events, Ord(GetHandleInformation(lWorker.fIoEvent.Handle, lFlags)));
      Inc(Result.WorkerThreads, Ord(WaitForSingleObject(lWorker.Handle, 0) = WAIT_TIMEOUT));
    end;
  finally
    System.TMonitor.Exit(gPipeServerLock);
  end;
end;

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

function TryDecodeAsciiSlice(aPtr: PByte; aLen: Integer; out aText: string): Boolean;
var
  lDst: PWord;
  lEnd: PByte;
  lSrc: PByte;
  lWord64: UInt64;
begin
  if aLen <= 0 then
  begin
    aText := '';
    Exit(True);
  end;

  lSrc := aPtr;
  lEnd := aPtr + aLen;
  while (lEnd - lSrc) >= 8 do
  begin
    if (PUInt64(lSrc)^ and $8080808080808080) <> 0 then
    begin
      Exit(False);
    end;
    Inc(lSrc, 8);
  end;
  while lSrc < lEnd do
  begin
    if lSrc^ >= $80 then
    begin
      Exit(False);
    end;
    Inc(lSrc);
  end;

  SetLength(aText, aLen);
  lSrc := aPtr;
  lDst := PWord(Pointer(aText));
  while (lEnd - lSrc) >= 8 do
  begin
    lWord64 := PUInt64(lSrc)^;
    lDst^ := Word(lWord64 and $FF);
    Inc(lDst);
    lDst^ := Word((lWord64 shr 8) and $FF);
    Inc(lDst);
    lDst^ := Word((lWord64 shr 16) and $FF);
    Inc(lDst);
    lDst^ := Word((lWord64 shr 24) and $FF);
    Inc(lDst);
    lDst^ := Word((lWord64 shr 32) and $FF);
    Inc(lDst);
    lDst^ := Word((lWord64 shr 40) and $FF);
    Inc(lDst);
    lDst^ := Word((lWord64 shr 48) and $FF);
    Inc(lDst);
    lDst^ := Word((lWord64 shr 56) and $FF);
    Inc(lDst);
    Inc(lSrc, 8);
  end;
  while lSrc < lEnd do
  begin
    lDst^ := lSrc^;
    Inc(lDst);
    Inc(lSrc);
  end;
  Result := True;
end;

function DecodeUtf8Slice(aPtr: PByte; aLen: Integer): string;
var
  lTemp: TBytes;
begin
  if TryDecodeAsciiSlice(aPtr, aLen, Result) then
  begin
    Exit;
  end;
  SetLength(lTemp, aLen);
  Move(aPtr^, lTemp[0], aLen);
  Result := TEncoding.UTF8.GetString(lTemp, 0, aLen);
end;

procedure EncodeUtf8LineToBuffer(const aResponse: string; var aBytes: TBytes; out aByteCount: Integer);
const
  cMaxRetainedBufferBytes = 262144;
var
  lSrc: PChar;
  lEnd: PChar;
  lDst: PByte;
  lCharCount: Integer;
  lRequired: Integer;
  lTailBytes: Integer;
  lWord64: UInt64;
begin
  lCharCount := Length(aResponse);
  if lCharCount = 0 then
  begin
    if Length(aBytes) < 1 then
    begin
      SetLength(aBytes, 16);
    end;
    aBytes[0] := 10;
    aByteCount := 1;
    Exit;
  end;

  lRequired := lCharCount + 1;
  if Length(aBytes) < lRequired then
  begin
    SetLength(aBytes, Max(lRequired, 1024));
  end;

  lSrc := PChar(aResponse);
  lEnd := lSrc + lCharCount;
  lDst := @aBytes[0];
  while (lEnd - lSrc) >= 4 do
  begin
    lWord64 := PUInt64(lSrc)^;
    if (lWord64 and $FF80FF80FF80FF80) <> 0 then
    begin
      Break;
    end;
    lDst^ := Byte(lWord64 and $FF); //PALOFF STWA6 intentional low-byte SWAR extraction
    Inc(lDst);
    lDst^ := Byte((lWord64 shr 16) and $FF);
    Inc(lDst);
    lDst^ := Byte((lWord64 shr 32) and $FF);
    Inc(lDst);
    lDst^ := Byte((lWord64 shr 48) and $FF);
    Inc(lDst);
    Inc(lSrc, 4);
  end;
  while (lSrc < lEnd) and (Ord(lSrc^) < $80) do
  begin
    lDst^ := Byte(Ord(lSrc^));
    Inc(lDst);
    Inc(lSrc);
  end;

  if lSrc = lEnd then
  begin
    lDst^ := 10;
    aByteCount := lCharCount + 1;
  end else begin
    lTailBytes := TEncoding.UTF8.GetByteCount(aResponse);
    if Length(aBytes) < (lTailBytes + 1) then
    begin
      SetLength(aBytes, lTailBytes + 1);
    end;
    lTailBytes := TEncoding.UTF8.GetBytes(aResponse, 1, lCharCount, aBytes, 0);
    aBytes[lTailBytes] := 10;
    aByteCount := lTailBytes + 1;
  end;

  if (Length(aBytes) > cMaxRetainedBufferBytes) and (aByteCount <= cMaxRetainedBufferBytes) then
  begin
    SetLength(aBytes, cMaxRetainedBufferBytes);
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

constructor TAccessibilityAgentBridgePipeServerThread.Create(const aPipeName, aPipePath: string;
  aStopEvent: TEvent; aFirstInstance: Boolean);
var
  lError: DWORD;
  lFlags: DWORD;
begin
  inherited Create(True);
  fPipeName := aPipeName;
  fStopEvent := aStopEvent;
  fIoEvent := TEvent.Create(nil, True, False, '');
  lFlags := PIPE_ACCESS_DUPLEX or FILE_FLAG_OVERLAPPED;
  if aFirstInstance then
  begin
    lFlags := lFlags or FILE_FLAG_FIRST_PIPE_INSTANCE;
  end;
  fPipe := CreateNamedPipe(PChar(aPipePath), lFlags,
    PIPE_TYPE_BYTE or PIPE_READMODE_BYTE or PIPE_WAIT or cPipeRejectRemoteClients,
    cPipeInstanceCount, cPipeBufferSize, cPipeBufferSize, 0, nil);
  if fPipe = INVALID_HANDLE_VALUE then
  begin
    lError := GetLastError;
    if aFirstInstance and ((lError = ERROR_ACCESS_DENIED) or (lError = ERROR_PIPE_BUSY)) then
    begin
      raise EInvalidOperation.CreateFmt('Could not start agent bridge pipe server: Pipe name already in use: "%s".',
        [aPipeName]);
    end;
    RaiseLastOSError(lError, 'Could not start agent bridge pipe server');
  end;
end;

destructor TAccessibilityAgentBridgePipeServerThread.Destroy;
begin
  if Handle <> 0 then
  begin
    if not fResumed then
    begin
      Terminate;
      // RTL destruction would resume a suspended thread and pump CheckSynchronize while joining it.
      StartWorker;
    end;
    if WaitForSingleObject(Handle, INFINITE) = WAIT_FAILED then
    begin
      RaiseLastOSError;
    end;
  end;
  inherited Destroy;
  // Execute can be skipped during stop or partial startup.
  if (fPipe <> 0) and (fPipe <> INVALID_HANDLE_VALUE) then
  begin
    CloseHandle(fPipe);
  end;
  fIoEvent.Free;
end;

constructor TAgentBridgePipeInstances.Create(const aName: string);
var
  i: Integer;
  lPipePath: string;
  lWorker: TAccessibilityAgentBridgePipeServerThread;
begin
  inherited Create;
  fName := aName;
  fStopEvent := TEvent.Create(nil, True, False, '');
  lPipePath := TAccessibilityAgentBridgePipeServer.PipePath(aName);
  for i := Low(fWorkers) to High(fWorkers) do
  begin
    fWorkers[i] := TAccessibilityAgentBridgePipeServerThread.Create(aName, lPipePath, fStopEvent, i = Low(fWorkers));
  end;
  for lWorker in fWorkers do
  begin
    lWorker.StartWorker;
  end;
{$IFDEF DEBUG}
  fReady := True;
{$ENDIF}
end;

destructor TAgentBridgePipeInstances.Destroy;
var
  lWorker: TAccessibilityAgentBridgePipeServerThread;
begin
  for lWorker in fWorkers do
  begin
    if lWorker <> nil then
    begin
      lWorker.Terminate;
    end;
  end;
  if fStopEvent <> nil then
  begin
    fStopEvent.SetEvent;
  end;
{$IFDEF DEBUG}
  if fReady then
  begin
    NotifyTestHook(ptStopRequested);
  end;
{$ENDIF}
  for lWorker in fWorkers do
  begin
    lWorker.Free;
  end;
  fStopEvent.Free;
  inherited Destroy;
end;

function TAgentBridgePipeInstances.Running: Boolean;
var
  lWorker: TAccessibilityAgentBridgePipeServerThread;
begin
  Result := False;
  for lWorker in fWorkers do
  begin
    if not lWorker.Finished then
    begin
      Exit(True);
    end;
  end;
end;

function TAgentBridgePipeInstances.AllWorkersRunning: Boolean;
var
  lWorker: TAccessibilityAgentBridgePipeServerThread;
begin
  for lWorker in fWorkers do
  begin
    if lWorker.Finished then
    begin
      Exit(False);
    end;
  end;
  Result := True;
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
  if ConnectNamedPipe(aPipe, @lOverlapped) then
  begin
    Exit(True);
  end;
{$IFDEF DEBUG}
  if GetLastError = ERROR_IO_PENDING then
  begin
    NotifyTestHook(ptConnectPending);
    SetLastError(ERROR_IO_PENDING);
  end;
{$ENDIF}
  if CompletePendingIo(aPipe, lOverlapped, lTransferred, INFINITE) then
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
  lMessage: string;
begin
  try
    try
{$IFDEF DEBUG}
      NotifyTestHook(ptBeforeFirstConnect);
{$ENDIF}
      while not Terminated do
      begin
        if ConnectClient(fPipe) and not Terminated then
        begin
          try
            HandleClient(fPipe);
          except
            on lException: Exception do
            begin
              ReportClientException(lException);
            end;
          end;
        end;

        DisconnectClient(fPipe);
{$IFDEF DEBUG}
        NotifyTestHook(ptAfterDisconnect);
{$ENDIF}
      end;
    finally
      // A client may connect as soon as the instance is created, before the accept loop runs.
      try
        DisconnectClient(fPipe);
      finally
        CloseHandle(fPipe);
        fPipe := INVALID_HANDLE_VALUE;
      end;
    end;
  except
    on lException: Exception do
    begin
      lMessage := Format('MaxLogic accessibility agent bridge pipe server "%s" worker stopped: %s',
        [fPipeName, lException.Message]);
      OutputDebugString(PChar(lMessage));
      TAccessibilityDiagnostics.Log(lMessage);
    end;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerThread.AwaitRejectedClientClose(aPipe: THandle);
var
  lTimeoutMs: DWORD;
  lStopwatch: TStopwatch;
begin
  // DisconnectNamedPipe discards unread output. Let the client read the error and close its handle.
  // Drain the remaining input without buffering it, using one deadline for a client that stays open.
  fReadBuffer.Count := 0;
  fReadBuffer.Offset := 0;
  lStopwatch := TStopwatch.StartNew;
  while not Terminated do
  begin
    lTimeoutMs := RemainingConnectedIoTime(lStopwatch.ElapsedMilliseconds);
    if (lTimeoutMs = 0) or not ReadChunk(aPipe, fReadBuffer, lTimeoutMs) then
    begin
      Exit;
    end;
  end;
end;

procedure TAccessibilityAgentBridgePipeServerThread.HandleClient(aPipe: THandle);
var
  lRequest: string;
  lResponse: string;
begin
  fReadBuffer.Count := 0;
  fReadBuffer.Offset := 0;
  while not Terminated do
  begin
    case ReadRequest(aPipe, fReadBuffer, lRequest) of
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
          lResponse := TAccessibilityAgentBridgeInternals.ExecuteTransportRequest(lRequest, fStopEvent.Handle, aPipe,
            PipeClientConnected);
          if Terminated or (lResponse = '') or not WriteResponse(aPipe, lResponse) then
          begin
            Exit;
          end;
        end;
    end;
  end;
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
  lByteCount: Integer;
  lCapacity: Integer;
  lChunkEnd: PByte;
  lChunkStart: PByte;
  lHasCr: Boolean;
  lLength: Integer;
  lMetricsEnabled: Boolean;
  lPtr: PByte;
  lResizeCount: Integer;
  lRunStart: PByte;
  lSpanLen: Integer;
  lStopwatch: TStopwatch;
  lTimeoutMs: DWORD;

  procedure AppendSpan(aSrc: PByte; aCount: Integer);
  begin
    if aCount <= 0 then
    begin
      Exit;
    end;
    if (lLength + aCount) > lCapacity then
    begin
      if lCapacity = 0 then
      begin
        lCapacity := cRequestReadInitialCapacity;
      end;
      while lCapacity < (lLength + aCount) do
      begin
        lCapacity := lCapacity * 2;
      end;
      SetLength(fRequestBytes, lCapacity);
      Inc(lResizeCount);
    end;
    Move(aSrc^, fRequestBytes[lLength], aCount);
    Inc(lLength, aCount);
  end;

begin
  aRequest := '';
  lByteCount := 0;
  lCapacity := Length(fRequestBytes);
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

    lChunkStart := PByte(@aBuffer.Bytes[0]) + aBuffer.Offset;
    lChunkEnd := PByte(@aBuffer.Bytes[0]) + aBuffer.Count;
    lPtr := lChunkStart;
    lRunStart := lChunkStart;
    lHasCr := False;

    while lPtr < lChunkEnd do
    begin
      if lPtr^ = 10 then
      begin
        lSpanLen := lPtr - lRunStart;
        if (lLength = 0) and not lHasCr then
        begin
          aBuffer.Offset := DWORD((lPtr - PByte(@aBuffer.Bytes[0])) + 1);
          aRequest := DecodeUtf8Slice(lChunkStart, lSpanLen);
          if lMetricsEnabled then
          begin
            TAccessibilityDiagnostics.RecordAgentBridgePipeRequestRead(lByteCount, lResizeCount,
              lStopwatch.ElapsedTicks);
          end;
          Exit(rrRequest);
        end;
        AppendSpan(lRunStart, lSpanLen);
        aBuffer.Offset := DWORD((lPtr - PByte(@aBuffer.Bytes[0])) + 1);
        if lLength = 0 then
        begin
          aRequest := '';
        end else begin
          aRequest := DecodeUtf8Slice(@fRequestBytes[0], lLength);
        end;
        if lMetricsEnabled then
        begin
          TAccessibilityDiagnostics.RecordAgentBridgePipeRequestRead(lByteCount, lResizeCount, lStopwatch.ElapsedTicks);
        end;
        Exit(rrRequest);
      end;

      if lByteCount = cMaximumRequestBytes then
      begin
        aBuffer.Offset := DWORD((lPtr - PByte(@aBuffer.Bytes[0])) + 1);
        Exit(rrTooLarge);
      end;
      Inc(lByteCount);

      if lPtr^ = 13 then
      begin
        lHasCr := True;
        AppendSpan(lRunStart, lPtr - lRunStart);
        Inc(lPtr);
        lRunStart := lPtr;
      end else begin
        Inc(lPtr);
      end;
    end;

    AppendSpan(lRunStart, lChunkEnd - lRunStart);
    aBuffer.Offset := aBuffer.Count;
  end;
  Result := rrDisconnected;
end;

procedure TAccessibilityAgentBridgePipeServerThread.StartWorker;
begin
  Start;
  fResumed := True;
end;

function TAccessibilityAgentBridgePipeServerThread.WriteResponse(aPipe: THandle; const aResponse: string): Boolean;
var
  lByteCount: Integer;
  lBytesWritten: DWORD;
  lError: DWORD;
  lOverlapped: TOverlapped;
begin
  EncodeUtf8LineToBuffer(aResponse, fWriteBytes, lByteCount);
{$IFDEF DEBUG}
  NotifyTestHook(ptBeforeWrite);
{$ENDIF}
  PrepareOverlapped(lOverlapped);
  if not WriteFile(aPipe, fWriteBytes[0], DWORD(lByteCount), lBytesWritten, @lOverlapped) then
  begin
{$IFDEF DEBUG}
    if GetLastError = ERROR_IO_PENDING then
    begin
      NotifyTestHook(ptWritePending);
      SetLastError(ERROR_IO_PENDING);
    end;
{$ENDIF}
    if not CompletePendingIo(aPipe, lOverlapped, lBytesWritten, cConnectedIoDeadlineMs) then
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
  Result := lBytesWritten = DWORD(lByteCount);
end;

class function TAccessibilityAgentBridgePipeServer.DefaultPipeName: string;
begin
  Result := Format('MaxLogicAccessibilityAgentBridge.%d', [GetCurrentProcessId]);
end;

class function TAccessibilityAgentBridgePipeServer.PipeName: string;
begin
  TMonitor.Enter(gPipeServerLock);
  try
    if gPipeInstances = nil then
    begin
      Exit('');
    end;
    Result := gPipeInstances.Name;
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
    Result := (gPipeInstances <> nil) and gPipeInstances.Running;
  finally
    TMonitor.Exit(gPipeServerLock);
  end;
end;

class procedure TAccessibilityAgentBridgePipeServer.Start(const aPipeName: string);
var
  lPipeName: string;
begin
  lPipeName := NormalizePipeName(aPipeName);
  TMonitor.Enter(gPipeServerLock);
  try
    if (gPipeInstances <> nil) and gPipeInstances.Running then
    begin
      if not SameText(gPipeInstances.Name, lPipeName) then
      begin
        raise EInvalidOperation.CreateFmt('Agent bridge pipe server is already running as "%s".',
          [gPipeInstances.Name]);
      end;
      if gPipeInstances.AllWorkersRunning then
      begin
        Exit;
      end;
      // Reclaim the name with first-instance protection when rebuilding a degraded pool.
    end;
    FreeAndNil(gPipeInstances);
    gPipeInstances := TAgentBridgePipeInstances.Create(lPipeName);
  finally
    TMonitor.Exit(gPipeServerLock);
  end;
end;

class procedure TAccessibilityAgentBridgePipeServer.Stop;
begin
  TMonitor.Enter(gPipeServerLock);
  try
    // Keep Start serialized until every instance has closed the old name.
    FreeAndNil(gPipeInstances);
  finally
    TMonitor.Exit(gPipeServerLock);
  end;
end;

initialization
  gPipeServerLock := TObject.Create;

finalization
  TAccessibilityAgentBridgePipeServer.Stop;
  FreeAndNil(gPipeServerLock);

end.
