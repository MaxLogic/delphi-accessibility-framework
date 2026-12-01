unit MaxLogic.Accessibility.HintNotificationListener;

interface

uses
  System.SysUtils,
  Winapi.Windows,
  MaxLogic.Accessibility.UIAutomationCore;

function HintSubscriptionError(aError: Exception): HRESULT;
procedure RequireHintNotification(aWindow: HWND; const aExpectedText: string; const aShowHint: TProc);
procedure RequireAnnouncementEvent(aWindow: HWND; const aText, aActivityId: string;
  aProcessing: NotificationProcessing; aLiveSetting: Integer; const aPublish: TProc);

implementation

uses
  System.Classes, System.SyncObjs, System.Variants, System.Win.ComObj,
  Winapi.ActiveX,
  DUnitX.TestFramework,
  MaxLogic.Accessibility.UiaClientHarness;

const
  cTimeoutMs = 5000;

type
  INotificationSink = interface(IUnknown)
    ['{C7CB2637-E6C2-4D0C-85DE-4948C02175C7}']
    function HandleNotificationEvent(aSender: Pointer; aKind: NotificationKind; aProcessing: NotificationProcessing;
      aText: PWideChar; aActivityId: PWideChar): HRESULT; stdcall;
  end;

  IAutomationEventSink = interface(IUnknown)
    ['{146C3C17-F12E-4E22-8C27-F894B9B79C69}']
    function HandleAutomationEvent(const aSender: IUnknown; aEventId: EVENTID): HRESULT; stdcall;
  end;

  TNotificationSink = class(TInterfacedObject, INotificationSink, IAutomationEventSink)
  private
    fExpectedText: string;
    fActivityId: string;
    fLiveSetting: Integer;
    fProcessing: NotificationProcessing;
    fReceived: THandle;
  public
    constructor Create(const aText, aActivityId: string; aProcessing: NotificationProcessing;
      aLiveSetting: Integer; aReceived: TEvent);
    destructor Destroy; override;
    function HandleNotificationEvent(aSender: Pointer; aKind: NotificationKind; aProcessing: NotificationProcessing;
      aText: PWideChar; aActivityId: PWideChar): HRESULT; stdcall;
    function HandleAutomationEvent(const aSender: IUnknown; aEventId: EVENTID): HRESULT; stdcall;
  end;

constructor TNotificationSink.Create(const aText, aActivityId: string; aProcessing: NotificationProcessing;
  aLiveSetting: Integer; aReceived: TEvent);
begin
  inherited Create;
  fExpectedText := aText;
  fActivityId := aActivityId;
  fLiveSetting := aLiveSetting;
  fProcessing := aProcessing;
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
  if (aSender <> nil) and (aKind = NotificationKind_Other) and (aProcessing = fProcessing) and
    (string(aActivityId) = fActivityId) and (string(aText) = fExpectedText) then
  begin
    Winapi.Windows.SetEvent(fReceived);
  end;
  Result := S_OK;
end;

function TNotificationSink.HandleAutomationEvent(const aSender: IUnknown; aEventId: EVENTID): HRESULT;
var
  lName: OleVariant;
  lSetting: OleVariant;
begin
  if (aSender <> nil) and (aEventId = UIA_LiveRegionChangedEventId) and
    (UiaCurrentProperty(aSender, UIA_NamePropertyId, lName) = S_OK) and (VarToStr(lName) = fExpectedText) and
    (UiaCurrentProperty(aSender, UIA_LiveSettingPropertyId, lSetting) = S_OK) and
    (VarType(lSetting) = varInteger) and (Integer(lSetting) = fLiveSetting) then
  begin
    Winapi.Windows.SetEvent(fReceived);
  end;
  Result := S_OK;
end;

procedure ListenForAnnouncement(const aClient: IUnknown; aWindow: HWND; const aText, aActivityId: string;
  aProcessing: NotificationProcessing; aLiveSetting: Integer; aReady, aReceived, aStop: TEvent;
  out aSubscribe, aUnsubscribe: HRESULT; out aStage: string);
var
  lRoot: IUnknown;
  lHandler: IAutomationEventSink;
  lSink: INotificationSink;
begin
  aUnsubscribe := E_UNEXPECTED;
  aStage := 'ElementFromHandle';
  OleCheck(UiaElementFromHandle(aClient, aWindow, lRoot));
  aStage := 'Creating the announcement event sink';
  lSink := TNotificationSink.Create(aText, aActivityId, aProcessing, aLiveSetting, aReceived);
  if aLiveSetting = 0 then
  begin
    aStage := 'AddNotificationEventHandler';
    aSubscribe := UiaAddNotificationHandler(aClient, lRoot, lSink);
  end else begin
    lHandler := lSink as IAutomationEventSink;
    aStage := 'AddAutomationEventHandler';
    aSubscribe := UiaAddEventHandler(aClient, lRoot, lHandler, UIA_LiveRegionChangedEventId);
  end;
  OleCheck(aSubscribe);
  aReady.SetEvent;
  try
    aStop.WaitFor(INFINITE);
  finally
    if lHandler = nil then
    begin
      aUnsubscribe := UiaRemoveNotificationHandler(aClient, lRoot, lSink);
    end else begin
      aUnsubscribe := UiaRemoveEventHandler(aClient, lRoot, lHandler, UIA_LiveRegionChangedEventId);
    end;
  end;
end;

function HintSubscriptionError(aError: Exception): HRESULT;
begin
  if aError is EOleSysError then
  begin
    Result := EOleSysError(aError).ErrorCode;
  end else if aError is EOSError then
  begin
    Result := HResultFromWin32(EOSError(aError).ErrorCode);
  end else begin
    Result := E_UNEXPECTED;
  end;
  if Result = S_OK then
  begin
    Result := E_FAIL;
  end;
end;

procedure RequireHintNotification(aWindow: HWND; const aExpectedText: string; const aShowHint: TProc);
begin
  RequireAnnouncementEvent(aWindow, aExpectedText, 'vcl-hint', NotificationProcessing_MostRecent, 0, aShowHint);
end;

procedure RequireAnnouncementEvent(aWindow: HWND; const aText, aActivityId: string;
  aProcessing: NotificationProcessing; aLiveSetting: Integer; const aPublish: TProc);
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
            ListenForAnnouncement(aClient, aWindow, aText, aActivityId, aProcessing, aLiveSetting,
              lReady, lReceived, lStop, lSubscribe, lUnsubscribe, lStage);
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
            lSubscribe := HintSubscriptionError(aError);
            lErrorMessage := aError.Message;
            lReady.SetEvent;
          end);
        try
          Assert.IsTrue(WaitForUiaSignal(lReady.Handle, cTimeoutMs), 'UI Automation registration timed out.');
          Assert.AreEqual<HRESULT>(S_OK, lSubscribe,
            Format('UI Automation subscription failed at %s (0x%.8x). %s', [lStage, lSubscribe, lErrorMessage]));
          aPublish();
          Assert.IsTrue(WaitForUiaSignal(lReceived.Handle, cTimeoutMs),
            'UI Automation did not deliver an event with the expected announcement and priority.');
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
