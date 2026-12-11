unit MaxLogic.Accessibility.Hints;

interface

uses
  System.Classes, System.Generics.Collections, Winapi.Windows, Vcl.Controls, Vcl.Forms,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.UIAutomationCore;

type
  TAccessibilityHintController = class(TComponent)
  private
    fApi: IAccessibilityUiaApi;
    fApplication: TApplication;
    fBalloonControl: TControl;
    fBalloonHint: TCustomHint;
    fBalloonWindow: HWND;
    fDispatchDepth: Integer;
    fHintWindowHook: HHOOK;
    fHookInstalled: Boolean;
    fLastNotificationText: string;
    fObservedForms: TDictionary<Pointer, TComponent>;
    fPassive: Boolean;
    fPendingBalloonFollowUpHint: string;
    fPendingBalloonFollowUpText: string;
    fPreviousHint: TNotifyEvent;
    fPreviousShowHint: TShowHintEvent;
    fProvider: IAccessibilityProviderNode;
    fReleaseAfterDispatch: Boolean;
    fRetained: Boolean;
    fShownHintControl: TControl;
    fShownHintText: string;
    fShownHintWindow: HWND;
    procedure ApplicationHint(aSender: TObject);
    procedure ApplicationShowHint(var aHintStr: string; var aCanShow: Boolean;
      var aHintInfo: Vcl.Controls.THintInfo);
    procedure BeginDispatch;
    procedure ClearBalloon;
    procedure ClearPendingBalloonFollowUp;
    procedure ClearShownHint;
    procedure ControlHintCancelled(aControl: TControl);
    procedure Detach;
    procedure DisconnectProvider;
    procedure EndDispatch;
    procedure FireDefaultHintAction;
    procedure HintWindowChanged(aWindow: HWND; aMessage: Cardinal; aFlags: UINT);
    procedure NotifyBalloonHintCore(const aTitle: string; const aDescription: string;
      const aFollowUpHint: string);
    procedure NotifyControlCustomHint(aControl: TControl);
    function NotifyPreparedText(const aText: string; const aActivityId: WideString): Boolean;
    procedure NotifyShownHint(aControl: TControl; const aText: string);
    function ObservedFormWindow(aControl: TControl): HWND;
    procedure RaiseFormHint(aHwnd: HWND; const aText: string; const aActivityId: WideString);
    procedure ReleaseObservers;
    procedure RemoveObserver(aForm: TCustomForm; aObserver: TComponent);
    function ShouldSuppressVisibleHint(const aHint: string; const aHintInfo: Vcl.Controls.THintInfo): Boolean;
    procedure TrackBalloon(aControl: TControl; aHint: TCustomHint);
    procedure TrackControl(var aTracked: TControl; aControl: TControl);
    function TryBeginNotificationBatch: Boolean;
    procedure UpdateHintWindowHook;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    // A non-nil provider selects the legacy standalone notification path.
    // The manager uses the HWND-backed route and does not call the legacy Notify methods.
    constructor Create(aApplication: TApplication; const aProvider: IAccessibilityProviderNode;
      const aApi: IAccessibilityUiaApi); reintroduce;
    destructor Destroy; override;
    function Passivate: Boolean;
    procedure NotifyBalloonHint(const aTitle: string; const aDescription: string); overload;
    procedure NotifyBalloonHint(aHint: TCustomHint); overload;
    procedure NotifyVisibleHint(const aHint: string);
    procedure ObserveForm(aForm: TCustomForm);
    procedure ShowBalloonHint(aControl: TControl; aHint: TCustomHint);
  end;

  TAccessibilityHintControllerInternals = record
  public
    class function ObserverCount(aController: TAccessibilityHintController): Integer; static;
    class function ObserverHookCount(aController: TAccessibilityHintController): Integer; static;
    class function ObserverRefreshCount(aController: TAccessibilityHintController): Integer; static;
    class procedure ReleaseRetainedControlHooks; static;
    class procedure ResetProcessCaches; static;
  end;

function CreateFormNotificationSender(aHwnd: HWND; const aApi: IAccessibilityUiaApi): IRawElementProviderSimple;
function CreateFormLiveRegionSender(aHwnd: HWND; const aApi: IAccessibilityUiaApi; const aText: string;
  aLiveSetting: Integer): IRawElementProviderSimple;

implementation

uses
  System.SysUtils, System.Variants, Winapi.Messages, Vcl.Grids, Vcl.StdActns,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclAdapters;

type
  TAccessibilityHintNotificationProvider = class(TInterfacedObject, IRawElementProviderSimple)
  private
    fApi: IAccessibilityUiaApi;
    fHwnd: HWND;
    fLiveSetting: Integer;
    fText: string;
  public
    constructor Create(aHwnd: HWND; const aApi: IAccessibilityUiaApi; const aText: string; aLiveSetting: Integer);
    function Get_ProviderOptions(out aRetVal: ProviderOptions): HResult; stdcall;
    function GetPatternProvider(aPatternId: PATTERNID; out aRetVal: IUnknown): HResult; stdcall;
    function GetPropertyValue(aPropertyId: PROPERTYID; out aRetVal: OleVariant): HResult; stdcall;
    function Get_HostRawElementProvider(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
  end;

  TAccessibilityHintFormObserver = class;

  TAccessibilityHintControlHook = class(TComponent)
  private
    fControl: TWinControl;
    fDispatchDepth: Integer;
    fObserver: TAccessibilityHintFormObserver;
    fOriginalWindowProc: TWndMethod;
    fPassive: Boolean;
    fRetained: Boolean;
    procedure Detach;
    function Passivate: Boolean;
    procedure ReleaseIfUnchained;
    procedure RetainPassively;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(aObserver: TAccessibilityHintFormObserver; aControl: TWinControl); reintroduce;
    destructor Destroy; override;
    function IsDetached: Boolean;
    procedure WindowProc(var aMessage: TMessage);
  end;

  TAccessibilityHintFormObserver = class(TComponent)
  private
    fController: TAccessibilityHintController;
    fForm: TCustomForm;
    fHooks: TObjectDictionary<TWinControl, TAccessibilityHintControlHook>;
    fRefreshCount: Integer;
    procedure HookWinControls(aControl: TWinControl);
  public
    constructor Create(aController: TAccessibilityHintController; aForm: TCustomForm); reintroduce;
    destructor Destroy; override;
    procedure ControlInserted(aControl: TControl);
    procedure ControlHintMessage(aHookControl: TWinControl; const aMessage: TMessage;
      aBeforeDispatch: Boolean);
    procedure Refresh;
  end;

var
  gRetainedHintControllers: TList<TAccessibilityHintController>;
  gRetainedHintControlHooks: TList<TAccessibilityHintControlHook>;

threadvar
  gHintWindowController: TAccessibilityHintController;

procedure DispatchHintWindowHook(aMessage: PCWPRetStruct);
var
  lFlags: UINT;
begin
  try
    if aMessage.message = WM_DESTROY then
    begin
      gHintWindowController.HintWindowChanged(aMessage.hwnd, aMessage.message, 0);
    end else begin
      lFlags := PWindowPos(aMessage.lParam).flags;
      gHintWindowController.HintWindowChanged(aMessage.hwnd, aMessage.message, lFlags);
    end;
  except
    // A failed notification cannot unwind into Windows or skip the remaining hooks.
    TAccessibilityDiagnostics.LogBoundaryException('HintWindowHook', ExceptObject);
  end;
end;

function HintWindowHook(aCode: Integer; aWParam: WPARAM; aLParam: LPARAM): LRESULT; stdcall;
var
  lMessage: PCWPRetStruct;
begin
  if (aCode = HC_ACTION) and (gHintWindowController <> nil) then
  begin
    lMessage := PCWPRetStruct(aLParam);
    if (lMessage.message = WM_DESTROY) or (lMessage.message = WM_WINDOWPOSCHANGED) then
    begin
      DispatchHintWindowHook(lMessage);
    end;
  end;
  Result := CallNextHookEx(0, aCode, aWParam, aLParam);
end;

function SameNotifyEvent(const aLeft: TNotifyEvent; const aRight: TNotifyEvent): Boolean;
begin
  Result := (TMethod(aLeft).Code = TMethod(aRight).Code) and (TMethod(aLeft).Data = TMethod(aRight).Data);
end;

function SameShowHintEvent(const aLeft: TShowHintEvent; const aRight: TShowHintEvent): Boolean;
begin
  Result := (TMethod(aLeft).Code = TMethod(aRight).Code) and (TMethod(aLeft).Data = TMethod(aRight).Data);
end;

function SameWndMethod(const aLeft: TWndMethod; const aRight: TWndMethod): Boolean;
begin
  Result := (TMethod(aLeft).Code = TMethod(aRight).Code) and (TMethod(aLeft).Data = TMethod(aRight).Data);
end;

function CleanHintText(const aText: string): string;
begin
  TAccessibilityDiagnostics.RecordHintTextPreparation;
  Result := TAccessibilityText.Clean(aText);
end;

procedure SplitVisibleHintParts(const aHint: string; out aShortHint: string; out aLongHint: string);
begin
  aShortHint := CleanHintText(GetShortHint(aHint));
  aLongHint := CleanHintText(GetLongHint(aHint));
end;

function HintDisplayText(const aHint: string): string;
begin
  Result := CleanHintText(GetLongHint(aHint));
  if Result = '' then
  begin
    Result := CleanHintText(GetShortHint(aHint));
  end;
end;

function PreparedBalloonDisplayText(const aTitle: string; const aDescription: string): string;
begin
  if (aTitle <> '') and (aDescription <> '') then
  begin
    Result := aTitle + ': ' + aDescription;
  end else if aTitle <> '' then
  begin
    Result := aTitle;
  end else begin
    Result := aDescription;
  end;
end;

function CustomHintFor(aControl: TControl): TCustomHint;
begin
  Result := nil;
  if aControl <> nil then
  begin
    Result := aControl.CustomHint;
  end;
end;

function StripBalloonImageIndex(const aDescription: string): string;
var
  lDelimiter: Integer;
begin
  lDelimiter := Pos('|', aDescription);
  if lDelimiter > 0 then
  begin
    Result := CleanHintText(Copy(aDescription, 1, Pred(lDelimiter)));
  end else begin
    Result := CleanHintText(aDescription);
  end;
end;

procedure ReleaseRetainedHintControlHooks;
var
  lHook: TAccessibilityHintControlHook;
begin
  if gRetainedHintControlHooks = nil then
  begin
    Exit;
  end;

  while gRetainedHintControlHooks.Count > 0 do
  begin
    lHook := gRetainedHintControlHooks[Pred(gRetainedHintControlHooks.Count)];
    gRetainedHintControlHooks.Delete(Pred(gRetainedHintControlHooks.Count));
    lHook.fRetained := False;
    // A later WindowProc can still call this hook while VCL destroys the control.
    lHook.ReleaseIfUnchained;
  end;
end;

class procedure TAccessibilityHintControllerInternals.ReleaseRetainedControlHooks;
begin
  ReleaseRetainedHintControlHooks;
end;

class procedure TAccessibilityHintControllerInternals.ResetProcessCaches;
begin
  // Test hook: drop the empty retained controller and hook lists, so a test leaves the hint state as it found it. Both
  // lists are created again on demand; production code never calls this.
  if (gRetainedHintControllers <> nil) and (gRetainedHintControllers.Count = 0) then
  begin
    FreeAndNil(gRetainedHintControllers);
  end;
  if (gRetainedHintControlHooks <> nil) and (gRetainedHintControlHooks.Count = 0) then
  begin
    FreeAndNil(gRetainedHintControlHooks);
  end;
end;

procedure ReleaseRetainedHintControllers;
var
  lController: TAccessibilityHintController;
begin
  if gRetainedHintControllers = nil then
  begin
    Exit;
  end;

  while gRetainedHintControllers.Count > 0 do
  begin
    lController := gRetainedHintControllers[Pred(gRetainedHintControllers.Count)];
    gRetainedHintControllers.Delete(Pred(gRetainedHintControllers.Count));
    lController.fRetained := False;
    lController.fPassive := False;
    lController.Detach;
    lController.Free;
  end;
end;

function CreateFormNotificationSender(aHwnd: HWND; const aApi: IAccessibilityUiaApi): IRawElementProviderSimple;
begin
  Result := TAccessibilityHintNotificationProvider.Create(aHwnd, aApi, '', 0);
end;

function CreateFormLiveRegionSender(aHwnd: HWND; const aApi: IAccessibilityUiaApi; const aText: string;
  aLiveSetting: Integer): IRawElementProviderSimple;
begin
  Result := TAccessibilityHintNotificationProvider.Create(aHwnd, aApi, aText, aLiveSetting);
end;

constructor TAccessibilityHintNotificationProvider.Create(aHwnd: HWND; const aApi: IAccessibilityUiaApi;
  const aText: string; aLiveSetting: Integer);
begin
  inherited Create;
  fHwnd := aHwnd;
  fApi := aApi;
  fText := aText;
  fLiveSetting := aLiveSetting;
end;

function TAccessibilityHintNotificationProvider.Get_ProviderOptions(out aRetVal: ProviderOptions): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ProviderOptions');
    aRetVal := ProviderOptions_ServerSideProvider or ProviderOptions_UseComThreading;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    TAccessibilityDiagnostics.LogBoundaryException('UIA Get_ProviderOptions', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHintNotificationProvider.GetPatternProvider(aPatternId: PATTERNID;
  out aRetVal: IUnknown): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetPatternProvider');
    aRetVal := nil;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    TAccessibilityDiagnostics.LogBoundaryException('UIA GetPatternProvider', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHintNotificationProvider.GetPropertyValue(aPropertyId: PROPERTYID;
  out aRetVal: OleVariant): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetPropertyValue');
    aRetVal := Unassigned;
    case aPropertyId of
      UIA_NativeWindowHandlePropertyId:
        aRetVal := LongInt(fHwnd);
      UIA_NamePropertyId:
        if fLiveSetting <> 0 then
        begin
          aRetVal := fText;
        end;
      UIA_LiveSettingPropertyId:
        if fLiveSetting <> 0 then
        begin
          aRetVal := fLiveSetting;
        end;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    TAccessibilityDiagnostics.LogBoundaryException('UIA GetPropertyValue', ExceptObject);
    aRetVal := Unassigned;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHintNotificationProvider.Get_HostRawElementProvider(
  out aRetVal: IRawElementProviderSimple): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_HostRawElementProvider');
    aRetVal := nil;
    if fApi <> nil then
    begin
      Exit(fApi.HostProviderFromHwnd(fHwnd, aRetVal));
    end;
    Result := UiaHostProviderFromHwnd(fHwnd, aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    TAccessibilityDiagnostics.LogBoundaryException('UIA Get_HostRawElementProvider', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

constructor TAccessibilityHintControlHook.Create(aObserver: TAccessibilityHintFormObserver; aControl: TWinControl);
begin
  inherited Create(nil);
  fObserver := aObserver;
  fControl := aControl;
  fOriginalWindowProc := aControl.WindowProc;
  fControl.FreeNotification(Self);
  fControl.WindowProc := WindowProc;
end;

destructor TAccessibilityHintControlHook.Destroy;
begin
  if fRetained then
  begin
    gRetainedHintControlHooks.Remove(Self); //PALOFF WARN44 membership is tracked by fRetained
  end;
  Detach;
  inherited Destroy;
end;

procedure TAccessibilityHintControlHook.Detach;
begin
  if fControl <> nil then
  begin
    if SameWndMethod(fControl.WindowProc, WindowProc) then
    begin
      fControl.WindowProc := fOriginalWindowProc;
    end;

    fControl.RemoveFreeNotification(Self);
    fControl := nil;
  end;
end;

procedure TAccessibilityHintControlHook.ReleaseIfUnchained;
begin
  if (fDispatchDepth = 0) and fPassive and
    ((fControl = nil) or SameWndMethod(fControl.WindowProc, WindowProc)) then
  begin
    Free; //FI:W515 - Safe after the hook's final dispatch returns.
  end;
end;

function TAccessibilityHintControlHook.IsDetached: Boolean;
begin
  Result := fControl = nil;
end;

procedure TAccessibilityHintControlHook.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fControl) then
  begin
    if SameWndMethod(fControl.WindowProc, WindowProc) then
    begin
      fControl.WindowProc := fOriginalWindowProc;
    end;

    if (fObserver <> nil) and (fObserver.fForm <> nil) then
    begin
      fObserver.fHooks.Remove(fControl);
      fObserver := nil;
      fPassive := True;
    end;
    fControl := nil;
    ReleaseIfUnchained;
  end;
end;

function TAccessibilityHintControlHook.Passivate: Boolean;
begin
  Result := False;
  fObserver := nil;
  if fDispatchDepth > 0 then
  begin
    if (fControl <> nil) and (not SameWndMethod(fControl.WindowProc, WindowProc)) then
    begin
      RetainPassively;
    end else begin
      if fControl <> nil then
      begin
        Detach;
      end;

      fPassive := True;
    end;

    Result := True;
    Exit;
  end;

  if fControl = nil then
  begin
    Exit;
  end;

  if SameWndMethod(fControl.WindowProc, WindowProc) then
  begin
    Detach;
  end else begin
    RetainPassively;
    Result := True;
  end;
end;

procedure TAccessibilityHintControlHook.RetainPassively;
begin
  fPassive := True;
  if gRetainedHintControlHooks = nil then
  begin
    gRetainedHintControlHooks := TList<TAccessibilityHintControlHook>.Create;
  end;

  if not fRetained then
  begin
    gRetainedHintControlHooks.Add(Self);
    fRetained := True;
  end;
end;

procedure TAccessibilityHintControlHook.WindowProc(var aMessage: TMessage);
var
  lOriginalWindowProc: TWndMethod;
begin
  Inc(fDispatchDepth);
  try
    lOriginalWindowProc := fOriginalWindowProc;

    if ((aMessage.Msg and $FF00) = CM_BASE) and (not fPassive) and (fObserver <> nil) then
    begin
      case aMessage.Msg of
        CM_MOUSEENTER, CM_MOUSELEAVE, CM_HINTSHOWPAUSE:
          begin
            fObserver.ControlHintMessage(fControl, aMessage, True);
            lOriginalWindowProc(aMessage);
            if (aMessage.Msg = CM_MOUSEENTER) and (not fPassive) and (fObserver <> nil) then
            begin
              fObserver.ControlHintMessage(fControl, aMessage, False);
            end;
            Exit;
          end;
        CM_CONTROLCHANGE:
          if aMessage.LParam <> 0 then
          begin
            fObserver.ControlInserted(TControl(aMessage.WParam));
          end;
      end;
    end;

    lOriginalWindowProc(aMessage);
  finally
    Dec(fDispatchDepth);
    if fPassive then
    begin
      ReleaseIfUnchained;
    end;
  end;
end;

constructor TAccessibilityHintFormObserver.Create(aController: TAccessibilityHintController; aForm: TCustomForm);
begin
  inherited Create(aForm);
  if aForm = nil then
  begin
    raise EArgumentException.Create('Form must not be nil.');
  end;

  fController := aController;
  fForm := aForm;
  fHooks := TObjectDictionary<TWinControl, TAccessibilityHintControlHook>.Create([]);
  Refresh;
end;

destructor TAccessibilityHintFormObserver.Destroy;
var
  lHook: TAccessibilityHintControlHook;
begin
  if fController <> nil then
  begin
    fController.RemoveObserver(fForm, Self);
  end;
  fController := nil;
  fForm := nil;

  for lHook in fHooks.Values do
  begin
    if not lHook.Passivate then
    begin
      lHook.Free;
    end;
  end;

  fHooks.Free;
  inherited Destroy;
end;

procedure TAccessibilityHintFormObserver.ControlInserted(aControl: TControl);
begin
  if aControl is TWinControl then
  begin
    HookWinControls(TWinControl(aControl));
  end;
end;

procedure TAccessibilityHintFormObserver.ControlHintMessage(aHookControl: TWinControl; const aMessage: TMessage;
  aBeforeDispatch: Boolean);
var
  lControl: TControl;
begin
  if (fController = nil) or (aHookControl = nil) then
  begin
    Exit;
  end;

  if (aMessage.LParam = 0) or (aMessage.Msg = CM_HINTSHOWPAUSE) then
  begin
    lControl := aHookControl;
  end else begin
    lControl := TControl(aMessage.LParam);
    if (lControl = nil) or (lControl is TWinControl) or (lControl.Parent <> aHookControl) then
    begin
      Exit;
    end;
  end;

  if aBeforeDispatch then
  begin
    if aMessage.Msg = CM_MOUSEENTER then
    begin
      if (fController.fProvider = nil) and (lControl.CustomHint <> nil) and lControl.ShowHint and
        (not (csDesigning in lControl.ComponentState)) and (lControl.Hint <> '') then
      begin
        fController.TrackBalloon(lControl, lControl.CustomHint);
      end;
    end else begin
      if aMessage.Msg = CM_MOUSELEAVE then
      begin
        fController.ControlHintCancelled(lControl);
      end else if (aMessage.WParam = 0) and (fController.fShownHintControl = lControl) then
      begin
        // CM_HINTSHOWPAUSE carries WasHintActive. An active hint can be
        // refreshed even after a synthetic mouse move over the same control.
        fController.ClearShownHint;
      end;
    end;
  end else if fController.fProvider <> nil then
  begin
    fController.NotifyControlCustomHint(lControl);
  end;
end;

procedure TAccessibilityHintFormObserver.HookWinControls(aControl: TWinControl);
var
  i: Integer;
  lHook: TAccessibilityHintControlHook;
begin
  if fHooks.TryGetValue(aControl, lHook) then
  begin
    if lHook.IsDetached then
    begin
      fHooks.Remove(aControl);
      lHook.Free;
      fHooks.Add(aControl, TAccessibilityHintControlHook.Create(Self, aControl));
    end;
  end else begin
    fHooks.Add(aControl, TAccessibilityHintControlHook.Create(Self, aControl));
  end;

  for i := 0 to Pred(aControl.ControlCount) do
  begin
    if aControl.Controls[i] is TWinControl then
    begin
      HookWinControls(TWinControl(aControl.Controls[i]));
    end;
  end;
end;

procedure TAccessibilityHintFormObserver.Refresh;
begin
  Inc(fRefreshCount);
  HookWinControls(fForm);
end;

class function TAccessibilityHintControllerInternals.ObserverCount(
  aController: TAccessibilityHintController): Integer;
begin
  if aController = nil then
  begin
    Exit(0);
  end;
  Result := aController.fObservedForms.Count;
end;

class function TAccessibilityHintControllerInternals.ObserverHookCount(
  aController: TAccessibilityHintController): Integer;
var
  lObserver: TComponent;
begin
  Result := 0;
  if aController = nil then
  begin
    Exit;
  end;

  for lObserver in aController.fObservedForms.Values do
  begin
    Inc(Result, (lObserver as TAccessibilityHintFormObserver).fHooks.Count);
  end;
end;

class function TAccessibilityHintControllerInternals.ObserverRefreshCount(
  aController: TAccessibilityHintController): Integer;
var
  lObserver: TComponent;
begin
  Result := 0;
  if aController = nil then
  begin
    Exit;
  end;

  for lObserver in aController.fObservedForms.Values do
  begin
    Inc(Result, (lObserver as TAccessibilityHintFormObserver).fRefreshCount);
  end;
end;

constructor TAccessibilityHintController.Create(aApplication: TApplication;
  const aProvider: IAccessibilityProviderNode; const aApi: IAccessibilityUiaApi);
begin
  inherited Create(nil);
  fApi := aApi;
  fApplication := aApplication;
  fObservedForms := TDictionary<Pointer, TComponent>.Create;
  fProvider := aProvider;
  if fApplication <> nil then
  begin
    fPreviousHint := fApplication.OnHint;
    fPreviousShowHint := fApplication.OnShowHint;
    fApplication.OnHint := ApplicationHint;
    fApplication.OnShowHint := ApplicationShowHint;
    fHookInstalled := True;
  end;
end;

destructor TAccessibilityHintController.Destroy;
begin
  if not fPassive then
  begin
    Detach;
  end;

  ClearBalloon;
  ClearShownHint;
  ReleaseObservers;
  fObservedForms.Free;
  DisconnectProvider;
  inherited Destroy;
end;

procedure TAccessibilityHintController.ApplicationHint(aSender: TObject);
begin
  BeginDispatch;
  try
    if Assigned(fPreviousHint) then
    begin
      fPreviousHint(aSender);
    end else begin
      FireDefaultHintAction;
    end;

    // Application.Hint supplies status text during idle, before a tooltip is shown.
    if (not fPassive) and (fApplication <> nil) and (fProvider <> nil) then
    begin
      NotifyVisibleHint(fApplication.Hint);
    end;
  finally
    EndDispatch;
  end;
end;

procedure TAccessibilityHintController.ApplicationShowHint(var aHintStr: string; var aCanShow: Boolean;
  var aHintInfo: Vcl.Controls.THintInfo);
var
  lCustomHint: TCustomHint;
  lDescription: string;
  lTitle: string;
begin
  BeginDispatch;
  try
    if Assigned(fPreviousShowHint) then
    begin
      fPreviousShowHint(aHintStr, aCanShow, aHintInfo);
    end;

    if fPassive then
    begin
      Exit;
    end;

    // TMS can put cell text in HintStr before VCL calls this event.
    if aCanShow and (aHintStr <> '') and not TAccessibilityEditProtection.ProcessAllowsReadback and
      (aHintInfo.HintControl is TStringGrid) and
      TAccessibilityGridText.HintCellIsMasked(aHintInfo.HintControl as TStringGrid, aHintInfo.CursorPos) then
    begin
      ClearShownHint;
      ClearPendingBalloonFollowUp;
      Exit;
    end;

    if fProvider = nil then
    begin
      if aCanShow and (aHintStr <> '') then
      begin
        NotifyShownHint(aHintInfo.HintControl, aHintStr);
      end else if fShownHintControl = aHintInfo.HintControl then
      begin
        ClearShownHint;
      end;
      Exit;
    end;

    if not aCanShow then
    begin
      Exit;
    end;

    if not TryBeginNotificationBatch then
    begin
      ClearPendingBalloonFollowUp;
      Exit;
    end;

    try
      lCustomHint := CustomHintFor(aHintInfo.HintControl);
      if lCustomHint <> nil then
      begin
        lTitle := TAccessibilityEditProtection.SafeHint(aHintInfo.HintControl,
          TAccessibilityText.Clean(lCustomHint.Title));
        lDescription := TAccessibilityEditProtection.SafeHint(aHintInfo.HintControl,
          TAccessibilityText.Clean(lCustomHint.Description));
        NotifyBalloonHint(lTitle, lDescription);
      end else if ShouldSuppressVisibleHint(aHintStr, aHintInfo) then
      begin
        Exit;
      end else begin
        NotifyVisibleHint(TAccessibilityEditProtection.SafeHint(aHintInfo.HintControl, aHintStr));
      end;
    finally
      TAccessibilityProviderEvents.EndEventBatch;
    end;
  finally
    EndDispatch;
  end;
end;

procedure TAccessibilityHintController.BeginDispatch;
begin
  Inc(fDispatchDepth);
end;

procedure TAccessibilityHintController.ClearPendingBalloonFollowUp;
begin
  fPendingBalloonFollowUpHint := '';
  fPendingBalloonFollowUpText := '';
end;

procedure TAccessibilityHintController.ClearBalloon;
begin
  TrackControl(fBalloonControl, nil);
  if fBalloonHint <> nil then
  begin
    fBalloonHint.RemoveFreeNotification(Self);
    fBalloonHint := nil;
  end;
  fBalloonWindow := 0;
  UpdateHintWindowHook;
end;

procedure TAccessibilityHintController.ClearShownHint;
begin
  TrackControl(fShownHintControl, nil);
  fShownHintText := '';
  fShownHintWindow := 0;
  UpdateHintWindowHook;
end;

procedure TAccessibilityHintController.ControlHintCancelled(aControl: TControl);
begin
  if fShownHintControl = aControl then
  begin
    ClearShownHint;
  end;
  if fBalloonControl = aControl then
  begin
    ClearBalloon;
  end;
end;

procedure TAccessibilityHintController.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited;
  if aOperation = opRemove then
  begin
    if fBalloonHint = aComponent then
    begin
      fBalloonHint := nil;
      ClearBalloon;
    end else if fBalloonControl = aComponent then
    begin
      fBalloonControl := nil;
      ClearBalloon;
    end;
    if fShownHintControl = aComponent then
    begin
      fShownHintControl := nil;
      ClearShownHint;
    end;
  end;
end;

procedure TAccessibilityHintController.TrackControl(var aTracked: TControl; aControl: TControl);
var
  lPrevious: TControl;
begin
  if aTracked = aControl then
  begin
    Exit;
  end;
  lPrevious := aTracked;
  aTracked := aControl;
  if (lPrevious <> nil) and (lPrevious <> fBalloonControl) and (lPrevious <> fShownHintControl) then
  begin
    lPrevious.RemoveFreeNotification(Self);
  end;
  if aControl <> nil then
  begin
    aControl.FreeNotification(Self);
  end;
end;

procedure TAccessibilityHintController.UpdateHintWindowHook;
begin
  if (fBalloonControl = nil) and (fShownHintControl = nil) then
  begin
    if fHintWindowHook <> 0 then
    begin
      gHintWindowController := nil;
      UnhookWindowsHookEx(fHintWindowHook);
      fHintWindowHook := 0;
    end;
  end else if (fHintWindowHook = 0) and (gHintWindowController = nil) then
  begin
    // Limit the hook to the VCL thread and to an active hint presentation.
    fHintWindowHook := SetWindowsHookEx(WH_CALLWNDPROCRET, HintWindowHook, 0, GetCurrentThreadId);
    if fHintWindowHook <> 0 then
    begin
      gHintWindowController := Self;
    end;
  end;
end;

procedure TAccessibilityHintController.TrackBalloon(aControl: TControl; aHint: TCustomHint);
begin
  if (aHint = nil) or (ObservedFormWindow(aControl) = 0) or
    (not TAccessibilityProviderEvents.ClientsAreListening(fApi)) then
  begin
    Exit;
  end;

  if fBalloonHint <> aHint then
  begin
    if fBalloonHint <> nil then
    begin
      fBalloonHint.RemoveFreeNotification(Self);
    end;
    fBalloonHint := aHint;
    fBalloonHint.FreeNotification(Self);
  end;
  TrackControl(fBalloonControl, aControl);
  fBalloonWindow := 0;
  UpdateHintWindowHook;
end;

procedure TAccessibilityHintController.ShowBalloonHint(aControl: TControl; aHint: TCustomHint);
begin
  if fProvider = nil then
  begin
    TrackBalloon(aControl, aHint);
  end;
  aHint.ShowHint(aControl);
end;

procedure TAccessibilityHintController.HintWindowChanged(aWindow: HWND; aMessage: Cardinal; aFlags: UINT);
var
  lBalloon: TCustomHintWindow;
  lFormWindow: HWND;
  lText: string;
  lWindow: TWinControl;
  lWindowResolved: Boolean;
begin
  if (aWindow = fShownHintWindow) and
    ((aMessage = WM_DESTROY) or ((aFlags and SWP_HIDEWINDOW) <> 0)) then
  begin
    ClearShownHint;
  end;
  if (aWindow = fBalloonWindow) and (aMessage = WM_DESTROY) then
  begin
    ClearBalloon;
  end;
  if aMessage <> WM_WINDOWPOSCHANGED then
  begin
    Exit;
  end;

  lWindow := nil;
  lWindowResolved := False;
  if (fShownHintControl <> nil) and (fShownHintWindow <> aWindow) and ((aFlags and SWP_SHOWWINDOW) <> 0) then
  begin
    lWindow := FindControl(aWindow);
    lWindowResolved := True;
    if lWindow is THintWindow then
    begin
      fShownHintWindow := aWindow;
    end;
  end;

  if (fBalloonControl = nil) or ((fBalloonWindow <> 0) and (fBalloonWindow <> aWindow)) then
  begin
    Exit;
  end;
  if not lWindowResolved then
  begin
    lWindow := FindControl(aWindow);
  end;
  if not (lWindow is TCustomHintWindow) then
  begin
    Exit;
  end;
  lBalloon := TCustomHintWindow(lWindow);
  if lBalloon.HintParent <> fBalloonHint then
  begin
    Exit;
  end;

  // VCL positions the popup while hidden, then shows that HWND after Delay.
  fBalloonWindow := aWindow;
  if ((aFlags and SWP_SHOWWINDOW) = 0) or not IsWindowVisible(aWindow) then
  begin
    Exit;
  end;

  BeginDispatch;
  try
    lFormWindow := ObservedFormWindow(fBalloonControl);
    if (lFormWindow <> 0) and TryBeginNotificationBatch then
    begin
      try
        // The listener query can reenter and clear or replace the tracked balloon.
        if fBalloonWindow = aWindow then
        begin
          lText := TAccessibilityEditProtection.SafeHint(fBalloonControl,
            PreparedBalloonDisplayText(CleanHintText(lBalloon.Title), CleanHintText(lBalloon.Description)));
          ClearBalloon;
          RaiseFormHint(lFormWindow, lText, 'vcl-balloon-hint');
        end;
      finally
        TAccessibilityProviderEvents.EndEventBatch;
      end;
    end else if fBalloonWindow = aWindow then
    begin
      ClearBalloon;
    end;
  finally
    EndDispatch;
  end;
end;

procedure TAccessibilityHintController.Detach;
begin
  if (fApplication <> nil) and fHookInstalled then
  begin
    if SameNotifyEvent(fApplication.OnHint, ApplicationHint) then
    begin
      fApplication.OnHint := fPreviousHint;
    end;

    if SameShowHintEvent(fApplication.OnShowHint, ApplicationShowHint) then
    begin
      fApplication.OnShowHint := fPreviousShowHint;
    end;
  end;

  fApplication := nil;
  fPreviousHint := nil;
  fPreviousShowHint := nil;
  fHookInstalled := False;
end;

procedure TAccessibilityHintController.DisconnectProvider;
var
  lProvider: IAccessibilityProviderNode;
begin
  // Clear the fields before Disconnect calls out, so a nested release finds nothing to disconnect again.
  lProvider := fProvider;
  fProvider := nil;
  fApi := nil;
  if lProvider <> nil then
  begin
    lProvider.Disconnect;
  end;
end;

procedure TAccessibilityHintController.EndDispatch;
var
  lReleaseAfterDispatch: Boolean;
begin
  Dec(fDispatchDepth);
  lReleaseAfterDispatch := (fDispatchDepth = 0) and fReleaseAfterDispatch;
  if lReleaseAfterDispatch then
  begin
    if gRetainedHintControllers <> nil then
    begin
      gRetainedHintControllers.Remove(Self);
      fRetained := False;
    end;

    Free; //FI:W515 - Safe after the retained controller's final dispatch returns.
  end;
end;

procedure TAccessibilityHintController.FireDefaultHintAction;
var
  lHintAction: THintAction;
begin
  if fApplication = nil then
  begin
    Exit;
  end;

  lHintAction := THintAction.Create(fApplication);
  try
    lHintAction.Hint := fApplication.Hint;
    lHintAction.Execute;
  finally
    lHintAction.Free;
  end;
end;

procedure TAccessibilityHintController.NotifyBalloonHintCore(const aTitle: string; const aDescription: string;
  const aFollowUpHint: string);
var
  lDescription: string;
  lFollowUpHint: string;
  lTitle: string;
begin
  if (fProvider = nil) or not TryBeginNotificationBatch then
  begin
    ClearPendingBalloonFollowUp;
    Exit;
  end;

  try
    lTitle := CleanHintText(aTitle);
    lDescription := CleanHintText(aDescription);
    if aFollowUpHint <> '' then
    begin
      lFollowUpHint := CleanHintText(aFollowUpHint);
    end else if lDescription <> '' then
    begin
      lFollowUpHint := lDescription;
    end else begin
      lFollowUpHint := lTitle;
    end;

    if not NotifyPreparedText(PreparedBalloonDisplayText(lTitle, lDescription), 'vcl-balloon-hint') then
    begin
      Exit;
    end;

    if lDescription <> '' then
    begin
      fPendingBalloonFollowUpText := lDescription;
    end else begin
      fPendingBalloonFollowUpText := lTitle;
    end;
    fPendingBalloonFollowUpHint := lFollowUpHint;
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;
end;

procedure TAccessibilityHintController.NotifyControlCustomHint(aControl: TControl);
var
  lDescription: string;
  lFollowUpHint: string;
  lHint: string;
  lTitle: string;
begin
  if (aControl = nil) or (not aControl.ShowHint) or (csDesigning in aControl.ComponentState) then
  begin
    Exit;
  end;

  if (aControl.CustomHint = nil) or (aControl.Hint = '') then
  begin
    Exit;
  end;

  if not TryBeginNotificationBatch then
  begin
    ClearPendingBalloonFollowUp;
    Exit;
  end;

  try
    lHint := TAccessibilityEditProtection.SafeHint(aControl, aControl.Hint);
    if lHint = '' then
    begin
      Exit;
    end;
    lTitle := GetShortHint(lHint);
    if Pos('|', lHint) <> 0 then
    begin
      lFollowUpHint := GetLongHint(lHint);
      lDescription := StripBalloonImageIndex(lFollowUpHint);
    end else begin
      lDescription := '';
      lFollowUpHint := lTitle;
    end;

    NotifyBalloonHintCore(lTitle, lDescription, lFollowUpHint);
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;
end;

function TAccessibilityHintController.NotifyPreparedText(const aText: string; const aActivityId: WideString): Boolean;
begin
  Result := False;
  if (aText = '') or (aText = fLastNotificationText) or (fProvider = nil) then
  begin
    Exit;
  end;

  Result := TAccessibilityProviderEvents.RaiseNotification(fProvider.RawElementProvider, NotificationKind_Other,
    NotificationProcessing_MostRecent, aText, aActivityId, fApi);
  if Result then
  begin
    fLastNotificationText := aText;
  end;
end;

procedure TAccessibilityHintController.NotifyShownHint(aControl: TControl; const aText: string);
var
  lHintSource: TControl;
  lHwnd: HWND;
  lText: string;
begin
  if (aControl = nil) or (aControl.CustomHint <> nil) then
  begin
    Exit;
  end;

  lHwnd := ObservedFormWindow(aControl);
  if (lHwnd = 0) or (not TAccessibilityProviderEvents.ClientsAreListening(fApi)) then
  begin
    Exit;
  end;

  // VCL passes the short part of the first nonempty Hint up the parent chain.
  // Preserve the callback's replacement text if it differs from that short part.
  lHintSource := aControl;
  while (lHintSource <> nil) and (lHintSource.Hint = '') do
  begin
    lHintSource := lHintSource.Parent;
  end;
  lText := aText;
  if (lHintSource <> nil) and (aText = GetShortHint(lHintSource.Hint)) then
  begin
    lText := lHintSource.Hint;
  end;
  lText := TAccessibilityEditProtection.SafeHint(aControl, HintDisplayText(lText));
  if (lText = '') or ((fShownHintControl = aControl) and (fShownHintText = lText)) then
  begin
    Exit;
  end;

  TrackControl(fShownHintControl, aControl);
  fShownHintText := lText;
  UpdateHintWindowHook;
  TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(True);
  try
    RaiseFormHint(lHwnd, lText, 'vcl-hint');
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;
end;

function TAccessibilityHintController.ObservedFormWindow(aControl: TControl): HWND;
var
  lForm: TCustomForm;
begin
  Result := 0;
  if aControl = nil then
  begin
    Exit;
  end;
  lForm := GetParentForm(aControl);
  if (lForm <> nil) and lForm.HandleAllocated and fObservedForms.ContainsKey(Pointer(lForm)) then
  begin
    Result := lForm.Handle;
  end;
end;

procedure TAccessibilityHintController.RaiseFormHint(aHwnd: HWND; const aText: string;
  const aActivityId: WideString);
var
  lSender: IRawElementProviderSimple;
begin
  if aText <> '' then
  begin
    // UIA can resolve the sender through the HWND host. The form's existing
    // fragment tree and the HWND's WM_GETOBJECT handlers keep their routing.
    lSender := CreateFormNotificationSender(aHwnd, fApi);
    if not TAccessibilityProviderEvents.RaiseNotification(lSender, NotificationKind_Other,
      NotificationProcessing_MostRecent, aText, aActivityId, fApi) then
    begin
      TAccessibilityDiagnostics.Log('UIA hint notification was not raised: ' + string(aActivityId));
    end;
  end;
end;

procedure TAccessibilityHintController.ObserveForm(aForm: TCustomForm);
var
  lObserver: TComponent;
begin
  if aForm = nil then
  begin
    raise EArgumentException.Create('Form must not be nil.');
  end;

  if fObservedForms.ContainsKey(Pointer(aForm)) then
  begin
    Exit;
  end;

  lObserver := TAccessibilityHintFormObserver.Create(Self, aForm);
  try
    fObservedForms.Add(Pointer(aForm), lObserver);
  except
    lObserver.Free;
    raise;
  end;
end;

procedure TAccessibilityHintController.RemoveObserver(aForm: TCustomForm; aObserver: TComponent);
var
  lObserver: TComponent;
begin
  if (aForm = nil) or (aObserver = nil) then
  begin
    Exit;
  end;

  if fObservedForms.TryGetValue(Pointer(aForm), lObserver) and (lObserver = aObserver) then
  begin
    fObservedForms.Remove(Pointer(aForm));
  end;
end;

function TAccessibilityHintController.Passivate: Boolean;
begin
  Result := False;
  ClearBalloon;
  ClearShownHint;
  DisconnectProvider;
  ReleaseObservers;
  if fDispatchDepth > 0 then
  begin
    Detach;
    fPassive := True;
    fReleaseAfterDispatch := True;
    Result := True;
    if gRetainedHintControllers = nil then
    begin
      gRetainedHintControllers := TList<TAccessibilityHintController>.Create;
    end;

    if not fRetained then
    begin
      gRetainedHintControllers.Add(Self);
      fRetained := True;
    end;
    Exit;
  end;

  if (fApplication = nil) or not fHookInstalled then
  begin
    Exit;
  end;

  if SameNotifyEvent(fApplication.OnHint, ApplicationHint) and
    SameShowHintEvent(fApplication.OnShowHint, ApplicationShowHint) then
  begin
    Detach;
  end else begin
    fPassive := True;
    Result := True;
    if gRetainedHintControllers = nil then
    begin
      gRetainedHintControllers := TList<TAccessibilityHintController>.Create;
    end;

    if not fRetained then
    begin
      gRetainedHintControllers.Add(Self);
      fRetained := True;
    end;
  end;
end;

procedure TAccessibilityHintController.ReleaseObservers;
var
  i: Integer;
  lObserver: TAccessibilityHintFormObserver;
  lObservers: TArray<TComponent>;
begin
  if fObservedForms.Count = 0 then
  begin
    Exit;
  end;

  lObservers := fObservedForms.Values.ToArray;
  fObservedForms.Clear;
  for i := 0 to High(lObservers) do
  begin
    lObserver := lObservers[i] as TAccessibilityHintFormObserver;
    lObserver.fController := nil;
    lObserver.Free;
  end;
end;

function TAccessibilityHintController.ShouldSuppressVisibleHint(const aHint: string;
  const aHintInfo: Vcl.Controls.THintInfo): Boolean;
var
  lLongHint: string;
  lShortHint: string;
begin
  Result := False;
  if aHintInfo.HintControl = nil then
  begin
    Exit;
  end;

  SplitVisibleHintParts(aHintInfo.HintControl.Hint, lShortHint, lLongHint);
  Result := (lShortHint <> '') and (lLongHint <> '') and (CleanHintText(aHint) = lShortHint) and
    (lLongHint = fLastNotificationText);
end;

procedure TAccessibilityHintController.NotifyBalloonHint(const aTitle: string; const aDescription: string);
begin
  NotifyBalloonHintCore(aTitle, aDescription, '');
end;

procedure TAccessibilityHintController.NotifyBalloonHint(aHint: TCustomHint);
begin
  if aHint = nil then
  begin
    NotifyBalloonHint('', '');
  end else begin
    NotifyBalloonHint(aHint.Title, aHint.Description);
  end;
end;

procedure TAccessibilityHintController.NotifyVisibleHint(const aHint: string);
var
  lCleanHint: string;
  lPendingFollowUpHint: string;
  lPendingFollowUpText: string;
  lStrippedHint: string;
  lSuppressAsBalloonFollowUp: Boolean;
  lText: string;
begin
  if (fProvider = nil) or not TryBeginNotificationBatch then
  begin
    ClearPendingBalloonFollowUp;
    Exit;
  end;

  try
    lText := HintDisplayText(aHint);
    lPendingFollowUpHint := fPendingBalloonFollowUpHint;
    lPendingFollowUpText := fPendingBalloonFollowUpText;
    lSuppressAsBalloonFollowUp := False;
    if (lText <> '') and ((lPendingFollowUpText <> '') or (lPendingFollowUpHint <> '')) then
    begin
      lCleanHint := CleanHintText(aHint);
      lStrippedHint := StripBalloonImageIndex(aHint);
      if lPendingFollowUpText <> '' then
      begin
        lSuppressAsBalloonFollowUp := (lText = lPendingFollowUpText) or (lCleanHint = lPendingFollowUpText) or
          (lStrippedHint = lPendingFollowUpText);
      end;
      if (not lSuppressAsBalloonFollowUp) and (lPendingFollowUpHint <> '') then
      begin
        lSuppressAsBalloonFollowUp := (lText = lPendingFollowUpHint) or (lCleanHint = lPendingFollowUpHint) or
          (lStrippedHint = lPendingFollowUpHint);
      end;
    end;
    if lText <> '' then
    begin
      ClearPendingBalloonFollowUp;
    end;

    if lSuppressAsBalloonFollowUp then
    begin
      Exit;
    end;

    NotifyPreparedText(lText, 'vcl-hint');
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;
end;

function TAccessibilityHintController.TryBeginNotificationBatch: Boolean;
begin
  Result := not fPassive and TAccessibilityProviderEvents.ClientsAreListening(fApi);
  if Result then
  begin
    TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(True);
  end;
end;

initialization

finalization
  ReleaseRetainedHintControlHooks;
  ReleaseRetainedHintControllers;
  FreeAndNil(gRetainedHintControlHooks);
  gRetainedHintControllers.Free;

end.
