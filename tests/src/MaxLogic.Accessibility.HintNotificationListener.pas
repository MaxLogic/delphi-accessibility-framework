unit MaxLogic.Accessibility.HintNotificationListener;

interface

uses
  System.SysUtils,
  Winapi.Windows;

procedure RequireHintNotification(aWindow: HWND; const aExpectedText: string; const aShowHint: TProc);

implementation

uses
  System.Classes, System.Diagnostics, System.SyncObjs,
  Winapi.ActiveX,
  Vcl.Forms,
  DUnitX.TestFramework,
  MaxLogic.Accessibility.UIAutomationCore;

const
  cUiAutomation8: TGUID = '{E22AD333-B25F-460C-83D0-0581107395C9}';
  cUiAutomation5: TGUID = '{25F700C8-D816-4057-A9DC-3CBDEE77E256}';
  cTreeScopeSubtree = 7;
  cTimeoutMs = 5000;

type
  INotificationSink = interface(IUnknown)
    ['{C7CB2637-E6C2-4D0C-85DE-4948C02175C7}']
    function HandleNotificationEvent(aSender: Pointer; aKind: NotificationKind; aProcessing: NotificationProcessing;
      aText: PWideChar; aActivityId: PWideChar): HRESULT; stdcall;
  end;

  // The Windows SDK UIAutomationClient.h defines these IUIAutomation5 slots.
  // The test only calls these three methods and uses IUnknown for lifetime.
  PAutomationClient = ^PAutomation5Vtable;
  PAutomation5Vtable = ^TAutomation5Vtable;
  TAutomation5Vtable = record
    BeforeElementFromHandle: array[0..5] of Pointer;
    ElementFromHandle: function(aClient: Pointer; aWindow: HWND; out aElement: IUnknown): HRESULT; stdcall;
    BeforeAddNotificationEventHandler: array[7..67] of Pointer;
    AddNotificationEventHandler: function(aClient: Pointer; aElement: Pointer; aScope: Integer;
      aCacheRequest: Pointer; aHandler: Pointer): HRESULT; stdcall;
    RemoveNotificationEventHandler: function(aClient: Pointer; aElement: Pointer;
      aHandler: Pointer): HRESULT; stdcall;
  end;

  TNotificationSink = class(TInterfacedObject, INotificationSink)
  private
    fExpectedText: string;
    fReceived: THandle;
  public
    constructor Create(const aExpectedText: string; aReceived: TEvent);
    destructor Destroy; override;
    function HandleNotificationEvent(aSender: Pointer; aKind: NotificationKind; aProcessing: NotificationProcessing;
      aText: PWideChar; aActivityId: PWideChar): HRESULT; stdcall;
  end;

constructor TNotificationSink.Create(const aExpectedText: string; aReceived: TEvent);
begin
  inherited Create;
  fExpectedText := aExpectedText;
  if not DuplicateHandle(GetCurrentProcess, aReceived.Handle, GetCurrentProcess, @fReceived,
    0, False, DUPLICATE_SAME_ACCESS) then
  begin
    RaiseLastOSError;
  end;
end;

destructor TNotificationSink.Destroy;
begin
  if fReceived <> 0 then
  begin
    CloseHandle(fReceived);
  end;
  inherited Destroy;
end;

function TNotificationSink.HandleNotificationEvent(aSender: Pointer; aKind: NotificationKind;
  aProcessing: NotificationProcessing; aText: PWideChar; aActivityId: PWideChar): HRESULT;
begin
  if (aSender <> nil) and (aKind = NotificationKind_Other) and (aProcessing = NotificationProcessing_MostRecent) and
    (string(aActivityId) = 'vcl-hint') and (string(aText) = fExpectedText) then
  begin
    Winapi.Windows.SetEvent(fReceived);
  end;
  Result := S_OK;
end;

procedure ListenForHint(aWindow: HWND; const aExpectedText: string; aReady, aReceived, aStop: TEvent;
  out aSubscribe, aUnsubscribe: HRESULT; out aStage: string);
var
  lAutomation: IUnknown;
  lClient: PAutomationClient;
  lRoot: IUnknown;
  lSink: INotificationSink;
begin
  aStage := 'CoInitializeEx';
  aSubscribe := CoInitializeEx(nil, COINIT_MULTITHREADED);
  aUnsubscribe := E_UNEXPECTED;
  try
    if Failed(aSubscribe) then
    begin
      Exit;
    end;
    try
      aStage := 'CoCreateInstance';
      aSubscribe := CoCreateInstance(cUiAutomation8, nil, CLSCTX_INPROC_SERVER, cUiAutomation5, lAutomation);
      if Failed(aSubscribe) then
      begin
        Exit;
      end;
      lClient := PAutomationClient(Pointer(lAutomation));
      aStage := 'ElementFromHandle';
      aSubscribe := lClient^^.ElementFromHandle(lClient, aWindow, lRoot);
      if Failed(aSubscribe) then
      begin
        Exit;
      end;
      lSink := TNotificationSink.Create(aExpectedText, aReceived);
      aStage := 'AddNotificationEventHandler';
      aSubscribe := lClient^^.AddNotificationEventHandler(lClient, Pointer(lRoot), cTreeScopeSubtree, nil, Pointer(lSink));
      if Failed(aSubscribe) then
      begin
        Exit;
      end;
      aReady.SetEvent;
      aStop.WaitFor(INFINITE);
      aUnsubscribe := lClient^^.RemoveNotificationEventHandler(lClient, Pointer(lRoot), Pointer(lSink));
    finally
      lSink := nil;
      lRoot := nil;
      lAutomation := nil;
      CoUninitialize;
    end;
  finally
    aReady.SetEvent;
  end;
end;

function WaitForUiaEvent(aEvent: TEvent): Boolean;
var
  lTimer: TStopwatch;
begin
  lTimer := TStopwatch.StartNew;
  repeat
    Application.ProcessMessages;
    if aEvent.WaitFor(1) = wrSignaled then
    begin
      Exit(True);
    end;
  until lTimer.ElapsedMilliseconds >= cTimeoutMs;
  Result := False;
end;

procedure RequireHintNotification(aWindow: HWND; const aExpectedText: string; const aShowHint: TProc);
var
  lReady: TEvent;
  lReceived: TEvent;
  lStage: string;
  lStop: TEvent;
  lSubscribe: HRESULT;
  lThread: TThread;
  lUnsubscribe: HRESULT;
begin
  lReady := TEvent.Create(nil, True, False, '');
  try
    lReceived := TEvent.Create(nil, True, False, '');
    try
      lStop := TEvent.Create(nil, True, False, '');
      try
        lThread := TThread.CreateAnonymousThread(
          procedure
          begin
            ListenForHint(aWindow, aExpectedText, lReady, lReceived, lStop, lSubscribe, lUnsubscribe, lStage);
          end);
        lThread.FreeOnTerminate := False;
        lThread.Start;
        try
          Assert.IsTrue(WaitForUiaEvent(lReady), 'UI Automation registration timed out.');
          Assert.AreEqual<HRESULT>(S_OK, lSubscribe, 'UI Automation subscription failed at ' + lStage + '.');
          aShowHint();
          Assert.IsTrue(WaitForUiaEvent(lReceived), 'UI Automation did not deliver the hint notification.');
        finally
          lStop.SetEvent;
          lThread.WaitFor;
          lThread.Free;
        end;
        Assert.AreEqual<HRESULT>(S_OK, lUnsubscribe, 'UI Automation subscription removal failed.');
      finally
        lStop.Free;
      end;
    finally
      lReceived.Free;
    end;
  finally
    lReady.Free;
  end;
end;

end.
