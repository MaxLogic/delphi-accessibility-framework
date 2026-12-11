unit MaxLogic.Accessibility.UiaClientHarness;

interface

uses
  System.Classes, System.SysUtils,
  Winapi.ActiveX, Winapi.Windows,
  MaxLogic.Accessibility.UIAutomationCore;

type
  TUiaClientAction = reference to procedure(const aClient: IUnknown);
  TUiaClientFailure = reference to function(const aStage: string; aError: Exception): Boolean;

function InvokeDispatchWindow: HWND;
procedure DispatchPostedInvokes;
function WaitForUiaSignal(aHandle: THandle; aTimeoutMs: DWORD): Boolean;
procedure JoinUiaClient(aThread: TThread);
function StartUiaClient(const aAction: TUiaClientAction; const aOnFailure: TUiaClientFailure = nil): TThread;
function StartUiaChild(const aArguments, aDescription: string): THandle;
function RunUiaChildProbe(const aArguments, aDescription: string): DWORD;
procedure SignalUiaChildProbeReady;
// Reads the --probe-ready option of RunUiaChildProbe in a child that does not parse its command line with DUnitX.
procedure ReadUiaChildProbeReadyArgument;
procedure RequireDiagnosticsFlush(const aMessage: string = 'Diagnostics did not become idle.');
procedure RequireUiaChildReady(aProcess, aReady: THandle; aDeadline: UInt64; const aDescription: string);
procedure RequireUiaChildExit(aProcess: THandle; aDeadline: UInt64; const aStep: string);
function WaitForUiaChildExit(aProcess: THandle; aDeadline: UInt64; const aStep: string): DWORD;
procedure StopUiaChild(aProcess: THandle; const aDescription: string);
function UiaElementFromHandle(const aClient: IUnknown; aWindow: HWND; out aElement: IUnknown): HRESULT;
function UiaGetFocusedElement(const aClient: IUnknown; out aElement: IUnknown): HRESULT;
function UiaCompareElements(const aClient, aFirst, aSecond: IUnknown; out aSame: BOOL): HRESULT;
function UiaCurrentProperty(const aElement: IUnknown; aId: PROPERTYID; out aValue: OleVariant): HRESULT;
function UiaCurrentPattern(const aElement: IUnknown; aId: PATTERNID; out aPattern: IUnknown): HRESULT;
function UiaRuntimeId(const aElement: IUnknown; out aId: PSafeArray): HRESULT;
function UiaRawViewWalker(const aClient: IUnknown; out aWalker: IUnknown): HRESULT;
function UiaParentElement(const aWalker, aElement: IUnknown; out aParent: IUnknown): HRESULT;
function UiaLastChild(const aWalker, aElement: IUnknown; out aChild: IUnknown): HRESULT;
function UiaPreviousSibling(const aWalker, aElement: IUnknown; out aSibling: IUnknown): HRESULT;
function UiaFirstChild(const aWalker, aElement: IUnknown; out aChild: IUnknown): HRESULT;
function UiaNextSibling(const aWalker, aElement: IUnknown; out aSibling: IUnknown): HRESULT;
function UiaCurrentGridRowCount(const aPattern: IUnknown; out aCount: Integer): HRESULT;
function UiaAddEventHandler(const aClient, aElement, aHandler: IUnknown; aId: EVENTID): HRESULT;
function UiaRemoveEventHandler(const aClient, aElement, aHandler: IUnknown; aId: EVENTID): HRESULT;
function UiaAddNotificationHandler(const aClient, aElement, aHandler: IUnknown): HRESULT;
function UiaRemoveNotificationHandler(const aClient, aElement, aHandler: IUnknown): HRESULT;
// Brings a fixture window to the foreground of an interactive desktop. A window that a background process shows stays
// behind the foreground window, and MSAA then treats its application as inactive. Returns True when aWindow owns the
// foreground, or when the desktop has no foreground window at all (a disconnected desktop). Activation of a window on
// another thread completes asynchronously, so the check waits, bounded, until that thread has processed it, and
// returns False when that thread does not respond in time. For a window of the calling thread it pumps instead.
function TakeForegroundForFixture(aWindow: HWND): Boolean;

implementation

uses
  System.Diagnostics, System.Win.ComObj,
  Winapi.Messages,
  DUnitX.CommandLine.Options, DUnitX.TestFramework,
  MaxLogic.Accessibility.Diagnostics;

const
  cUiAutomation8: TGUID = '{E22AD333-B25F-460C-83D0-0581107395C9}';
  cIidUiAutomation5: TGUID = '{25F700C8-D816-4057-A9DC-3CBDEE77E256}';
  cIidUiAutomationGridPattern: TGUID = '{414C3CDC-856B-4F5B-8538-3131C6302550}';
  cTreeScopeSubtree = 7;
  cJoinTimeoutMs = 15000;
  cChildProbeTimeoutMs = 30000;
  cMwmoInputAvailable = $0004;
  // Windows SDK processthreadsapi.h. The Delphi 12 RTL exposes the attribute functions only.
  cProcThreadAttributeHandleList = $00020002;

type
  TChildStartupInfoEx = record
    StartupInfo: TStartupInfo;
    AttributeList: PProcThreadAttributeList;
  end;

  // Windows SDK 10.0.26100.0 UIAutomationClient.h. Reserved slots are never called.
  PAutomationClient = ^PAutomation5Vtable;
  PAutomation5Vtable = ^TAutomation5Vtable;
  TAutomation5Vtable = record
    BeforeCompareElements: array[0..2] of Pointer;
    CompareElements: function(aSelf, aFirst, aSecond: Pointer; var aSame: BOOL): HRESULT; stdcall;
    BeforeElementFromHandle: array[4..5] of Pointer;
    ElementFromHandle: function(aSelf: Pointer; aWindow: HWND; out aElement: IUnknown): HRESULT; stdcall;
    ElementFromPoint: Pointer;
    GetFocusedElement: function(aSelf: Pointer; var aElement: IUnknown): HRESULT; stdcall;
    BeforeRawViewWalker: array[9..15] of Pointer;
    RawViewWalker: function(aSelf: Pointer; var aWalker: IUnknown): HRESULT; stdcall;
    BeforeAddEventHandler: array[17..31] of Pointer;
    AddEventHandler: function(aSelf: Pointer; aId: EVENTID; aElement: Pointer; aScope: Integer;
      aCacheRequest, aHandler: Pointer): HRESULT; stdcall;
    RemoveEventHandler: function(aSelf: Pointer; aId: EVENTID; aElement, aHandler: Pointer): HRESULT; stdcall;
    BeforeAddNotificationHandler: array[34..67] of Pointer;
    AddNotificationHandler: function(aSelf, aElement: Pointer; aScope: Integer;
      aCacheRequest, aHandler: Pointer): HRESULT; stdcall;
    RemoveNotificationHandler: function(aSelf, aElement, aHandler: Pointer): HRESULT; stdcall;
  end;

  PAutomationElement = ^PAutomationElementVtable;
  PAutomationElementVtable = ^TAutomationElementVtable;
  TAutomationElementVtable = record
    BeforeGetRuntimeId: array[0..3] of Pointer;
    GetRuntimeId: function(aSelf: Pointer; var aId: PSafeArray): HRESULT; stdcall;
    BeforeGetCurrentPropertyValue: array[5..9] of Pointer;
    GetCurrentPropertyValue: function(aSelf: Pointer; aId: PROPERTYID; out aValue: OleVariant): HRESULT; stdcall;
    BeforeGetCurrentPattern: array[11..15] of Pointer;
    GetCurrentPattern: function(aSelf: Pointer; aId: PATTERNID; out aPattern: IUnknown): HRESULT; stdcall;
  end;

  PAutomationTreeWalker = ^PAutomationTreeWalkerVtable;
  PAutomationTreeWalkerVtable = ^TAutomationTreeWalkerVtable;
  TAutomationTreeWalkerVtable = record
    BeforeParentElement: array[0..2] of Pointer;
    ParentElement: function(aSelf, aElement: Pointer; var aParent: IUnknown): HRESULT; stdcall;
    FirstChild: function(aSelf, aElement: Pointer; var aChild: IUnknown): HRESULT; stdcall;
    LastChild: function(aSelf, aElement: Pointer; var aChild: IUnknown): HRESULT; stdcall;
    NextSibling: function(aSelf, aElement: Pointer; var aSibling: IUnknown): HRESULT; stdcall;
    PreviousSibling: function(aSelf, aElement: Pointer; var aSibling: IUnknown): HRESULT; stdcall;
  end;

  PAutomationGridPattern = ^PAutomationGridPatternVtable;
  PAutomationGridPatternVtable = ^TAutomationGridPatternVtable;
  TAutomationGridPatternVtable = record
    BeforeGetCurrentRowCount: array[0..3] of Pointer;
    GetCurrentRowCount: function(aSelf: Pointer; out aCount: Integer): HRESULT; stdcall;
  end;

var
  gChildProbeReadyEvent: string;

procedure RequireDiagnosticsFlush(const aMessage: string);
begin
  if not TAccessibilityDiagnosticsInternals.FlushLog(5000) then
  begin
    Assert.Fail(aMessage + ' ' + TAccessibilityDiagnosticsInternals.DescribeLogWriterState);
  end;
end;

function InvokeDispatchWindow: HWND;
begin
  Result := 0;
  repeat
    Result := FindWindowEx(HWND_MESSAGE, Result, 'MaxLogic.Accessibility.InvokeDispatch', nil);
  until (Result = 0) or (GetWindowThreadProcessId(Result, nil) = GetCurrentThreadId);
end;

procedure DispatchPostedInvokes;
var
  lMessage: TMsg;
  lWindow: HWND;
begin
  lWindow := InvokeDispatchWindow;
  while (lWindow <> 0) and IsWindow(lWindow) and PeekMessage(lMessage, lWindow, 0, 0, PM_REMOVE) do
  begin
    DispatchMessage(lMessage);
  end;
end;

function WaitForUiaHandles(aHandle, aOtherHandle: THandle; aDeadline: UInt64): DWORD;
var
  lHandleCount: DWORD;
  lHandles: array[0..1] of THandle;
  lMsg: TMsg;
  lNow: UInt64;
  lQuit: Boolean;
  lQuitCode: Integer;
  lWaitResult: DWORD;
begin
  lHandles[0] := aHandle;
  lHandles[1] := aOtherHandle;
  lHandleCount := 1;
  if aOtherHandle <> 0 then
  begin
    Inc(lHandleCount);
  end;

  lQuit := False;
  lQuitCode := 0;
  try
    repeat
      lNow := GetTickCount64;
      if lNow >= aDeadline then
      begin
        // Check once more without pumping after the deadline.
        lWaitResult := WaitForMultipleObjects(lHandleCount, @lHandles, False, 0);
        Break;
      end;

      lWaitResult := MsgWaitForMultipleObjectsEx(lHandleCount, lHandles, DWORD(aDeadline - lNow),
        QS_ALLINPUT, cMwmoInputAvailable);
      if lWaitResult <> WAIT_OBJECT_0 + lHandleCount then
      begin
        Break;
      end;
      if PeekMessage(lMsg, 0, 0, 0, PM_REMOVE) then
      begin
        if lMsg.message = WM_QUIT then
        begin
          lQuit := True;
          lQuitCode := Integer(lMsg.wParam);
        end else begin
          TranslateMessage(lMsg);
          DispatchMessage(lMsg);
        end;
      end;
    until False;
    if lWaitResult = WAIT_FAILED then
    begin
      RaiseLastOSError;
    end;
    Result := lWaitResult;
  finally
    if lQuit then
    begin
      PostQuitMessage(lQuitCode);
    end;
  end;
end;

function WaitForUiaSignal(aHandle: THandle; aTimeoutMs: DWORD): Boolean;
begin
  Result := WaitForUiaHandles(aHandle, 0, GetTickCount64 + aTimeoutMs) = WAIT_OBJECT_0;
end;

function StartUiaChild(const aArguments, aDescription: string): THandle;
var
  lAttributeBytes: NativeUInt;
  lCommandLine: string;
  lExe: string;
  lNull: THandle;
  lProcess: TProcessInformation;
  lStartup: TChildStartupInfoEx;
begin
  lExe := ParamStr(0);
  lCommandLine := '"' + lExe + '" ' + aArguments;
  UniqueString(lCommandLine);
  lNull := CreateFile('NUL', GENERIC_READ or GENERIC_WRITE, FILE_SHARE_READ or FILE_SHARE_WRITE, nil,
    OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
  if lNull = INVALID_HANDLE_VALUE then
  begin
    raise EOSError.CreateFmt('Could not prepare standard handles for the %s (Win32 error %d).',
      [aDescription, GetLastError]);
  end;
  try
    // A detached console executable still needs valid handles for the DUnitX console logger.
    if not SetHandleInformation(lNull, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT) then
    begin
      raise EOSError.CreateFmt('Could not make standard handles inheritable for the %s (Win32 error %d).',
        [aDescription, GetLastError]);
    end;
    lStartup := Default(TChildStartupInfoEx);
    lAttributeBytes := 0;
    InitializeProcThreadAttributeList(PProcThreadAttributeList(nil), 1, 0, lAttributeBytes);
    if lAttributeBytes = 0 then
    begin
      RaiseLastOSError;
    end;
    GetMem(lStartup.AttributeList, lAttributeBytes);
    try
      if not InitializeProcThreadAttributeList(lStartup.AttributeList, 1, 0, lAttributeBytes) then
      begin
        RaiseLastOSError;
      end;
      try
        if not UpdateProcThreadAttribute(lStartup.AttributeList, 0, cProcThreadAttributeHandleList,
          @lNull, SizeOf(lNull), nil, PNativeUInt(nil)^) then
        begin
          RaiseLastOSError;
        end;
        lStartup.StartupInfo.cb := SizeOf(lStartup);
        lStartup.StartupInfo.dwFlags := STARTF_USESTDHANDLES;
        lStartup.StartupInfo.hStdInput := lNull;
        lStartup.StartupInfo.hStdOutput := lNull;
        lStartup.StartupInfo.hStdError := lNull;
        if not CreateProcess(PChar(lExe), PChar(lCommandLine), nil, nil, True,
          DETACHED_PROCESS or EXTENDED_STARTUPINFO_PRESENT, nil, nil, lStartup.StartupInfo, lProcess) then
        begin
          raise EOSError.CreateFmt('Could not start the %s (Win32 error %d).', [aDescription, GetLastError]);
        end;
      finally
        DeleteProcThreadAttributeList(lStartup.AttributeList);
      end;
    finally
      FreeMem(lStartup.AttributeList);
    end;
  finally
    CloseHandle(lNull);
  end;
  CloseHandle(lProcess.hThread);
  Result := lProcess.hProcess;
end;

function UiaChildExitCode(aProcess: THandle): DWORD;
begin
  if not GetExitCodeProcess(aProcess, Result) then
  begin
    RaiseLastOSError;
  end;
end;

procedure RequireUiaChildReady(aProcess, aReady: THandle; aDeadline: UInt64; const aDescription: string);
begin
  case WaitForUiaHandles(aReady, aProcess, aDeadline) of
    WAIT_OBJECT_0:
      Exit;
    WAIT_OBJECT_0 + 1:
      raise EInvalidOperation.CreateFmt('The %s exited before readiness (exit code 0x%.8x).',
        [aDescription, UiaChildExitCode(aProcess)]);
  else
    raise EInvalidOperation.CreateFmt('The %s timed out waiting for readiness.', [aDescription]);
  end;
end;

function WaitForUiaChildExit(aProcess: THandle; aDeadline: UInt64; const aStep: string): DWORD;
begin
  if WaitForUiaHandles(aProcess, 0, aDeadline) <> WAIT_OBJECT_0 then
  begin
    raise EInvalidOperation.CreateFmt('%s timed out.', [aStep]);
  end;
  Result := UiaChildExitCode(aProcess);
end;

procedure RequireUiaChildExit(aProcess: THandle; aDeadline: UInt64; const aStep: string);
var
  lExitCode: DWORD;
begin
  lExitCode := WaitForUiaChildExit(aProcess, aDeadline, aStep);
  if lExitCode <> 0 then
  begin
    raise EInvalidOperation.CreateFmt('%s failed (exit code 0x%.8x).', [aStep, lExitCode]);
  end;
end;

procedure StopUiaChild(aProcess: THandle; const aDescription: string);
begin
  try
    if WaitForSingleObject(aProcess, 0) = WAIT_TIMEOUT then
    begin
      // The process can exit between the state check and the termination request.
      TerminateProcess(aProcess, 1);
      if not WaitForUiaSignal(aProcess, 5000) then
      begin
        raise EInvalidOperation.CreateFmt('The %s did not exit after termination.', [aDescription]);
      end;
    end;
  finally
    CloseHandle(aProcess);
  end;
end;

function RunUiaChildProbe(const aArguments, aDescription: string): DWORD;
var
  lId: TGUID;
  lName: string;
  lProcess: THandle;
  lReady: THandle;
  lDeadline: UInt64;
begin
  OleCheck(CreateGUID(lId));
  lName := 'Local\MaxLogic.Accessibility.ChildProbe.' + GUIDToString(lId);
  lReady := CreateEvent(nil, True, False, PChar(lName));
  if lReady = 0 then
  begin
    RaiseLastOSError;
  end;
  try
    lProcess := StartUiaChild(aArguments + ' --probe-ready:' + lName, aDescription);
    try
      lDeadline := GetTickCount64 + cChildProbeTimeoutMs;
      RequireUiaChildReady(lProcess, lReady, lDeadline, aDescription);
      Result := WaitForUiaChildExit(lProcess, lDeadline, 'The ' + aDescription + ' exit wait');
    finally
      StopUiaChild(lProcess, aDescription);
    end;
  finally
    CloseHandle(lReady);
  end;
end;

procedure SignalUiaChildProbeReady;
var
  lReady: THandle;
begin
  if gChildProbeReadyEvent <> '' then
  begin
    lReady := OpenEvent(EVENT_MODIFY_STATE, False, PChar(gChildProbeReadyEvent));
    if lReady = 0 then
    begin
      RaiseLastOSError;
    end;
    try
      if not SetEvent(lReady) then
      begin
        RaiseLastOSError;
      end;
    finally
      CloseHandle(lReady);
    end;
  end;
end;

procedure ReadUiaChildProbeReadyArgument;
const
  cProbeReadyPrefix = '--probe-ready:';
var
  i: Integer;
begin
  for i := 1 to ParamCount do
  begin
    if ParamStr(i).StartsWith(cProbeReadyPrefix) then
    begin
      gChildProbeReadyEvent := ParamStr(i).Substring(Length(cProbeReadyPrefix));
    end;
  end;
end;

procedure RegisterProbeReadyOption;
begin
  TOptionsRegistry.RegisterOption<string>('probe-ready', '',
    procedure(aName: string)
    begin
      gChildProbeReadyEvent := aName;
    end);
end;

procedure JoinUiaClient(aThread: TThread);
begin
  try
    if not WaitForUiaSignal(aThread.Handle, cJoinTimeoutMs) then
    begin
      raise EInvalidOperation.Create('Timed out joining the UI Automation client.');
    end;
  except
    on lError: Exception do
    begin
      // The client may still hold test callbacks and COM references into the fixture.
      // End the test process before any fixture teardown can destroy them.
      Writeln(ErrOutput, lError.Message);
      Flush(ErrOutput);
      Halt(1);
    end;
  end;

  try
    if aThread.FatalException is Exception then
    begin
      raise EInvalidOperation.CreateFmt('UI Automation client failed: %s',
        [Exception(aThread.FatalException).Message]);
    end;
  finally
    aThread.Free;
  end;
end;

function StartUiaClient(const aAction: TUiaClientAction; const aOnFailure: TUiaClientFailure): TThread;
begin
  Result := TThread.CreateAnonymousThread(
    procedure
    var
      lClient: IUnknown;
      lStage: string;
    begin
      lStage := 'CoInitializeEx';
      try
        OleCheck(CoInitializeEx(nil, COINIT_MULTITHREADED));
        try
          lStage := 'CoCreateInstance';
          OleCheck(CoCreateInstance(cUiAutomation8, nil, CLSCTX_INPROC_SERVER, cIidUiAutomation5, lClient));
          lStage := 'UI Automation client action';
          aAction(lClient);
        finally
          lClient := nil;
          CoUninitialize;
        end;
      except
        on lError: Exception do
        begin
          if not Assigned(aOnFailure) or not aOnFailure(lStage, lError) then
          begin
            raise;
          end;
        end;
      end;
    end);
  Result.FreeOnTerminate := False;
  Result.Start;
end;

function UiaElementFromHandle(const aClient: IUnknown; aWindow: HWND; out aElement: IUnknown): HRESULT;
var
  lClient: PAutomationClient;
begin
  lClient := PAutomationClient(Pointer(aClient));
  Result := lClient^^.ElementFromHandle(lClient, aWindow, aElement);
end;

function UiaGetFocusedElement(const aClient: IUnknown; out aElement: IUnknown): HRESULT;
var
  lClient: PAutomationClient;
begin
  lClient := PAutomationClient(Pointer(aClient));
  aElement := nil;
  Result := lClient^^.GetFocusedElement(lClient, aElement);
end;

function UiaCompareElements(const aClient, aFirst, aSecond: IUnknown; out aSame: BOOL): HRESULT;
var
  lClient: PAutomationClient;
begin
  lClient := PAutomationClient(Pointer(aClient));
  aSame := False;
  Result := lClient^^.CompareElements(lClient, Pointer(aFirst), Pointer(aSecond), aSame);
end;

function UiaCurrentProperty(const aElement: IUnknown; aId: PROPERTYID; out aValue: OleVariant): HRESULT;
var
  lElement: PAutomationElement;
begin
  lElement := PAutomationElement(Pointer(aElement));
  Result := lElement^^.GetCurrentPropertyValue(lElement, aId, aValue);
end;

function UiaCurrentPattern(const aElement: IUnknown; aId: PATTERNID; out aPattern: IUnknown): HRESULT;
var
  lElement: PAutomationElement;
begin
  lElement := PAutomationElement(Pointer(aElement));
  Result := lElement^^.GetCurrentPattern(lElement, aId, aPattern);
end;

function UiaRuntimeId(const aElement: IUnknown; out aId: PSafeArray): HRESULT;
var
  lElement: PAutomationElement;
begin
  lElement := PAutomationElement(Pointer(aElement));
  aId := nil;
  Result := lElement^^.GetRuntimeId(lElement, aId);
end;

function UiaRawViewWalker(const aClient: IUnknown; out aWalker: IUnknown): HRESULT;
var
  lClient: PAutomationClient;
begin
  lClient := PAutomationClient(Pointer(aClient));
  aWalker := nil;
  Result := lClient^^.RawViewWalker(lClient, aWalker);
end;

function UiaParentElement(const aWalker, aElement: IUnknown; out aParent: IUnknown): HRESULT;
var
  lWalker: PAutomationTreeWalker;
begin
  lWalker := PAutomationTreeWalker(Pointer(aWalker));
  aParent := nil;
  Result := lWalker^^.ParentElement(lWalker, Pointer(aElement), aParent);
end;

function UiaLastChild(const aWalker, aElement: IUnknown; out aChild: IUnknown): HRESULT;
var
  lWalker: PAutomationTreeWalker;
begin
  lWalker := PAutomationTreeWalker(Pointer(aWalker));
  aChild := nil;
  Result := lWalker^^.LastChild(lWalker, Pointer(aElement), aChild);
end;

function UiaPreviousSibling(const aWalker, aElement: IUnknown; out aSibling: IUnknown): HRESULT;
var
  lWalker: PAutomationTreeWalker;
begin
  lWalker := PAutomationTreeWalker(Pointer(aWalker));
  aSibling := nil;
  Result := lWalker^^.PreviousSibling(lWalker, Pointer(aElement), aSibling);
end;

function UiaFirstChild(const aWalker, aElement: IUnknown; out aChild: IUnknown): HRESULT;
var
  lWalker: PAutomationTreeWalker;
begin
  lWalker := PAutomationTreeWalker(Pointer(aWalker));
  aChild := nil;
  Result := lWalker^^.FirstChild(lWalker, Pointer(aElement), aChild);
end;

function UiaNextSibling(const aWalker, aElement: IUnknown; out aSibling: IUnknown): HRESULT;
var
  lWalker: PAutomationTreeWalker;
begin
  lWalker := PAutomationTreeWalker(Pointer(aWalker));
  aSibling := nil;
  Result := lWalker^^.NextSibling(lWalker, Pointer(aElement), aSibling);
end;

function UiaCurrentGridRowCount(const aPattern: IUnknown; out aCount: Integer): HRESULT;
var
  lGrid: IUnknown;
  lGridPattern: PAutomationGridPattern;
begin
  Result := aPattern.QueryInterface(cIidUiAutomationGridPattern, lGrid);
  if Succeeded(Result) then
  begin
    lGridPattern := PAutomationGridPattern(Pointer(lGrid));
    Result := lGridPattern^^.GetCurrentRowCount(lGridPattern, aCount);
  end;
end;

function UiaAddEventHandler(const aClient, aElement, aHandler: IUnknown; aId: EVENTID): HRESULT;
var
  lClient: PAutomationClient;
begin
  lClient := PAutomationClient(Pointer(aClient));
  Result := lClient^^.AddEventHandler(lClient, aId, Pointer(aElement), cTreeScopeSubtree, nil, Pointer(aHandler));
end;

function UiaRemoveEventHandler(const aClient, aElement, aHandler: IUnknown; aId: EVENTID): HRESULT;
var
  lClient: PAutomationClient;
begin
  lClient := PAutomationClient(Pointer(aClient));
  Result := lClient^^.RemoveEventHandler(lClient, aId, Pointer(aElement), Pointer(aHandler));
end;

function UiaAddNotificationHandler(const aClient, aElement, aHandler: IUnknown): HRESULT;
var
  lClient: PAutomationClient;
begin
  lClient := PAutomationClient(Pointer(aClient));
  Result := lClient^^.AddNotificationHandler(lClient, Pointer(aElement), cTreeScopeSubtree, nil, Pointer(aHandler));
end;

function UiaRemoveNotificationHandler(const aClient, aElement, aHandler: IUnknown): HRESULT;
var
  lClient: PAutomationClient;
begin
  lClient := PAutomationClient(Pointer(aClient));
  Result := lClient^^.RemoveNotificationHandler(lClient, Pointer(aElement), Pointer(aHandler));
end;

// Dispatches the messages queued for this thread now, bounded so a message that keeps reposting itself cannot keep
// the fixture here.
procedure PumpFixtureMessages;
const
  cMaxMessages = 1000;
var
  lCount: Integer;
  lMessage: TMsg;
begin
  lCount := 0;
  while (lCount < cMaxMessages) and PeekMessage(lMessage, 0, 0, 0, PM_REMOVE) do
  begin
    TranslateMessage(lMessage);
    DispatchMessage(lMessage);
    Inc(lCount);
  end;
end;

function TakeForegroundForFixture(aWindow: HWND): Boolean;
const
  cActivationTimeoutMs = 3000;
var
  lForeground: HWND;
  lForegroundThread: DWORD;
  lMessageResult: DWORD_PTR;
  lSameThread: Boolean;
  lStopwatch: TStopwatch;
  lWindowThread: DWORD;
begin
  lForeground := GetForegroundWindow;
  if (lForeground = 0) or (lForeground = aWindow) then
  begin
    Exit(True);
  end;

  lWindowThread := GetWindowThreadProcessId(aWindow, nil);
  if lWindowThread = 0 then
  begin
    Exit(False);
  end;
  lSameThread := lWindowThread = GetCurrentThreadId;
  if not SetForegroundWindow(aWindow) then
  begin
    // The foreground lock refuses a process that did not receive the last input. While the thread of aWindow shares
    // the input state of the foreground thread, activating aWindow only moves activation within that shared state.
    lForegroundThread := GetWindowThreadProcessId(lForeground, nil);
    if (lForegroundThread <> 0) and (lForegroundThread <> lWindowThread) and
      AttachThreadInput(lWindowThread, lForegroundThread, True) then
    begin
      try
        SetForegroundWindow(aWindow);
      finally
        AttachThreadInput(lWindowThread, lForegroundThread, False);
      end;
    end;
  end;

  lStopwatch := TStopwatch.StartNew;
  // SendMessageTimeout ignores its timeout for a window of the calling thread: it calls the window procedure directly,
  // so it cannot serve as a barrier there. The activation messages reach that thread synchronously; while activation
  // is still pending, the wait below pumps this thread's queue instead.
  if not lSameThread then
  begin
    // Barrier: the thread of aWindow has processed the activation messages queued before WM_NULL. A hung or busy
    // thread fails the fixture instead of letting the caller test an unsettled activation.
    if SendMessageTimeout(aWindow, WM_NULL, 0, 0, SMTO_ABORTIFHUNG, cActivationTimeoutMs, @lMessageResult) = 0 then
    begin
      Exit(False);
    end;
  end;
  Result := GetForegroundWindow = aWindow;
  while (not Result) and (lStopwatch.ElapsedMilliseconds < cActivationTimeoutMs) do
  begin
    MsgWaitForMultipleObjects(0, PHandle(nil)^, False, 10, QS_ALLINPUT);
    if lSameThread then
    begin
      PumpFixtureMessages;
    end;
    Result := GetForegroundWindow = aWindow;
  end;
end;

initialization
  RegisterProbeReadyOption;

end.
