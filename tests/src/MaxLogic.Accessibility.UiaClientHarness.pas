unit MaxLogic.Accessibility.UiaClientHarness;

interface

uses
  System.Classes,
  Winapi.ActiveX, Winapi.Windows,
  MaxLogic.Accessibility.UIAutomationCore;

type
  TUiaClientAction = reference to procedure(const aClient: IUnknown);

function InvokeDispatchWindow: HWND;
procedure DispatchPostedInvokes;
function WaitForUiaSignal(aHandle: THandle; aTimeoutMs: DWORD): Boolean;
procedure JoinUiaClient(aThread: TThread);
function StartUiaClient(const aAction: TUiaClientAction): TThread;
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

implementation

uses
  System.SysUtils,
  System.Win.ComObj,
  Winapi.Messages;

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

end.
