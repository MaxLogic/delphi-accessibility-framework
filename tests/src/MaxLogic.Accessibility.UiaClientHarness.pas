unit MaxLogic.Accessibility.UiaClientHarness;

interface

uses
  System.Classes,
  Winapi.Windows,
  MaxLogic.Accessibility.UIAutomationCore;

type
  TUiaClientAction = reference to procedure(const aClient: IUnknown);

function InvokeDispatchWindow: HWND;
procedure DispatchPostedInvokes;
function WaitForUiaSignal(aHandle: THandle; aTimeoutMs: DWORD): Boolean;
procedure JoinUiaClient(aThread: TThread);
function StartUiaClient(const aAction: TUiaClientAction): TThread;
function UiaElementFromHandle(const aClient: IUnknown; aWindow: HWND; out aElement: IUnknown): HRESULT;
function UiaCurrentProperty(const aElement: IUnknown; aId: PROPERTYID; out aValue: OleVariant): HRESULT;
function UiaCurrentPattern(const aElement: IUnknown; aId: PATTERNID; out aPattern: IUnknown): HRESULT;
function UiaCurrentGridRowCount(const aPattern: IUnknown; out aCount: Integer): HRESULT;
function UiaAddNotificationHandler(const aClient, aElement, aHandler: IUnknown): HRESULT;
function UiaRemoveNotificationHandler(const aClient, aElement, aHandler: IUnknown): HRESULT;

implementation

uses
  System.SysUtils,
  System.Win.ComObj,
  Winapi.ActiveX, Winapi.Messages;

const
  cUiAutomation8: TGUID = '{E22AD333-B25F-460C-83D0-0581107395C9}';
  cIidUiAutomation5: TGUID = '{25F700C8-D816-4057-A9DC-3CBDEE77E256}';
  cIidUiAutomationGridPattern: TGUID = '{414C3CDC-856B-4F5B-8538-3131C6302550}';
  cTreeScopeSubtree = 7;
  cJoinTimeoutMs = 15000;
  cMwmoInputAvailable = $0004;

type
  // Windows SDK 10.0.26100.0 UIAutomationClient.h. Reserved slots are never called.
  PAutomationClient = ^PAutomation5Vtable;
  PAutomation5Vtable = ^TAutomation5Vtable;
  TAutomation5Vtable = record
    BeforeElementFromHandle: array[0..5] of Pointer;
    ElementFromHandle: function(aSelf: Pointer; aWindow: HWND; out aElement: IUnknown): HRESULT; stdcall;
    BeforeAddNotificationHandler: array[7..67] of Pointer;
    AddNotificationHandler: function(aSelf, aElement: Pointer; aScope: Integer;
      aCacheRequest, aHandler: Pointer): HRESULT; stdcall;
    RemoveNotificationHandler: function(aSelf, aElement, aHandler: Pointer): HRESULT; stdcall;
  end;

  PAutomationElement = ^PAutomationElementVtable;
  PAutomationElementVtable = ^TAutomationElementVtable;
  TAutomationElementVtable = record
    BeforeGetCurrentPropertyValue: array[0..9] of Pointer;
    GetCurrentPropertyValue: function(aSelf: Pointer; aId: PROPERTYID; out aValue: OleVariant): HRESULT; stdcall;
    BeforeGetCurrentPattern: array[11..15] of Pointer;
    GetCurrentPattern: function(aSelf: Pointer; aId: PATTERNID; out aPattern: IUnknown): HRESULT; stdcall;
  end;

  PAutomationGridPattern = ^PAutomationGridPatternVtable;
  PAutomationGridPatternVtable = ^TAutomationGridPatternVtable;
  TAutomationGridPatternVtable = record
    BeforeGetCurrentRowCount: array[0..3] of Pointer;
    GetCurrentRowCount: function(aSelf: Pointer; out aCount: Integer): HRESULT; stdcall;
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

function WaitForUiaSignal(aHandle: THandle; aTimeoutMs: DWORD): Boolean;
var
  lDeadline: UInt64;
  lMsg: TMsg;
  lNow: UInt64;
  lQuit: Boolean;
  lQuitCode: Integer;
begin
  lDeadline := GetTickCount64 + aTimeoutMs;
  lQuit := False;
  lQuitCode := 0;
  try
    lNow := GetTickCount64;
    while lNow < lDeadline do
    begin
      case MsgWaitForMultipleObjectsEx(1, aHandle, DWORD(lDeadline - lNow), QS_ALLINPUT, cMwmoInputAvailable) of
        WAIT_OBJECT_0:
          Exit(True);
        WAIT_TIMEOUT:
          Break;
        WAIT_OBJECT_0 + 1:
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
      else
        RaiseLastOSError;
      end;
      lNow := GetTickCount64;
    end;
    Result := False;
  finally
    if lQuit then
    begin
      PostQuitMessage(lQuitCode);
    end;
  end;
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

function StartUiaClient(const aAction: TUiaClientAction): TThread;
begin
  Result := TThread.CreateAnonymousThread(
    procedure
    var
      lClient: IUnknown;
    begin
      OleCheck(CoInitializeEx(nil, COINIT_MULTITHREADED));
      try
        OleCheck(CoCreateInstance(cUiAutomation8, nil, CLSCTX_INPROC_SERVER, cIidUiAutomation5, lClient));
        aAction(lClient);
      finally
        lClient := nil;
        CoUninitialize;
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

end.
