unit MaxLogic.Accessibility.HintNotificationListener;

interface

uses
  System.SysUtils,
  Winapi.Windows;

procedure RequireHintNotification(aWindow: HWND; const aExpectedText: string; const aShowHint: TProc);

implementation

uses
  System.Classes, System.SyncObjs, System.Win.ComObj,
  Winapi.ActiveX,
  DUnitX.TestFramework,
  MaxLogic.Accessibility.UIAutomationCore, MaxLogic.Accessibility.UiaClientHarness;

const
  cTimeoutMs = 5000;

type
  INotificationSink = interface(IUnknown)
    ['{C7CB2637-E6C2-4D0C-85DE-4948C02175C7}']
    function HandleNotificationEvent(aSender: Pointer; aKind: NotificationKind; aProcessing: NotificationProcessing;
      aText: PWideChar; aActivityId: PWideChar): HRESULT; stdcall;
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

procedure ListenForHint(const aClient: IUnknown; aWindow: HWND; const aExpectedText: string;
  aReady, aReceived, aStop: TEvent; out aSubscribe, aUnsubscribe: HRESULT; out aStage: string);
var
  lRoot: IUnknown;
  lSink: INotificationSink;
begin
  aUnsubscribe := E_UNEXPECTED;
  aStage := 'ElementFromHandle';
  OleCheck(UiaElementFromHandle(aClient, aWindow, lRoot));
  aStage := 'Creating the notification sink';
  lSink := TNotificationSink.Create(aExpectedText, aReceived);
  aStage := 'AddNotificationEventHandler';
  aSubscribe := UiaAddNotificationHandler(aClient, lRoot, lSink);
  OleCheck(aSubscribe);
  aReady.SetEvent;
  aStop.WaitFor(INFINITE);
  aUnsubscribe := UiaRemoveNotificationHandler(aClient, lRoot, lSink);
end;

procedure RequireHintNotification(aWindow: HWND; const aExpectedText: string; const aShowHint: TProc);
var
  lErrorMessage: string;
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
        lThread := StartUiaClient(
          procedure(const aClient: IUnknown)
          begin
            ListenForHint(aClient, aWindow, aExpectedText, lReady, lReceived, lStop, lSubscribe, lUnsubscribe, lStage);
          end,
          function(const aThreadStage: string; aError: Exception): Boolean
          begin
            Result := lReady.WaitFor(0) <> wrSignaled;
            if not Result then
            begin
              Exit;
            end;
            if lStage = '' then
            begin
              lStage := aThreadStage;
            end;
            if aError is EOleSysError then
            begin
              lSubscribe := EOleSysError(aError).ErrorCode;
            end else if aError is EOSError then
            begin
              lSubscribe := HResultFromWin32(EOSError(aError).ErrorCode);
              if lSubscribe = S_OK then
              begin
                lSubscribe := E_FAIL;
              end;
            end else begin
              lSubscribe := E_UNEXPECTED;
            end;
            lErrorMessage := aError.Message;
            lReady.SetEvent;
          end);
        try
          Assert.IsTrue(WaitForUiaSignal(lReady.Handle, cTimeoutMs), 'UI Automation registration timed out.');
          Assert.AreEqual<HRESULT>(S_OK, lSubscribe,
            Format('UI Automation subscription failed at %s (0x%.8x). %s', [lStage, lSubscribe, lErrorMessage]));
          aShowHint();
          Assert.IsTrue(WaitForUiaSignal(lReceived.Handle, cTimeoutMs), 'UI Automation did not deliver the hint notification.');
        finally
          lStop.SetEvent;
          JoinUiaClient(lThread);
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
