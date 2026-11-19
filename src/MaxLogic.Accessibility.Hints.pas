unit MaxLogic.Accessibility.Hints;

interface

uses
  System.Classes, System.Generics.Collections, Vcl.Controls, Vcl.Forms,
  MaxLogic.Accessibility.ProviderCore;

type
  TAccessibilityHintController = class(TComponent)
  private
    fApi: IAccessibilityUiaApi;
    fApplication: TApplication;
    fDispatchDepth: Integer;
    fHookInstalled: Boolean;
    fLastNotificationText: string;
    fObservedForms: TDictionary<Pointer, TComponent>;
    fPassive: Boolean;
    fPendingBalloonFollowUpText: string;
    fPreviousHint: TNotifyEvent;
    fPreviousShowHint: TShowHintEvent;
    fProvider: IAccessibilityProviderNode;
    fPendingBalloonFollowUpHint: string;
    fReleaseAfterDispatch: Boolean;
    fRetained: Boolean;
    procedure ApplicationHint(aSender: TObject);
    procedure ApplicationShowHint(var aHintStr: string; var aCanShow: Boolean;
      var aHintInfo: Vcl.Controls.THintInfo);
    procedure BeginDispatch;
    function CanRaiseNotification: Boolean;
    procedure ClearPendingBalloonFollowUp;
    procedure Detach;
    procedure DisconnectProvider;
    procedure EndDispatch;
    procedure FireDefaultHintAction;
    function NotifyBalloonHintCore(const aTitle: string; const aDescription: string;
      const aFollowUpHint: string): Boolean;
    procedure NotifyControlCustomHint(aControl: TControl);
    function NotifyPreparedText(const aText: string; const aActivityId: WideString): Boolean;
    procedure RemoveObserver(aForm: TCustomForm; aObserver: TComponent);
    procedure ReleaseObservers;
    function ShouldSuppressVisibleHint(const aHint: string; const aHintInfo: Vcl.Controls.THintInfo): Boolean;
    function TryBeginNotificationBatch: Boolean;
  public
    constructor Create(aApplication: TApplication; const aProvider: IAccessibilityProviderNode;
      const aApi: IAccessibilityUiaApi); reintroduce;
    destructor Destroy; override;
    function Passivate: Boolean;
    procedure NotifyBalloonHint(const aTitle: string; const aDescription: string); overload;
    procedure NotifyBalloonHint(aHint: TCustomHint); overload;
    procedure NotifyVisibleHint(const aHint: string);
    procedure ObserveForm(aForm: TCustomForm);
  end;

  TAccessibilityHintControllerInternals = record
  public
    class function ObserverCount(aController: TAccessibilityHintController): Integer; static;
    class function ObserverHookCount(aController: TAccessibilityHintController): Integer; static;
    class function ObserverRefreshCount(aController: TAccessibilityHintController): Integer; static;
    class procedure ReleaseRetainedControlHooks; static;
  end;

implementation

uses
  System.SysUtils, Winapi.Messages, Vcl.StdActns,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Text, MaxLogic.Accessibility.UIAutomationCore;

type
  TAccessibilityHintFormObserver = class;

  TAccessibilityHintControlHook = class(TComponent)
  private
    fControl: TWinControl;
    fDispatchDepth: Integer;
    fObserver: TAccessibilityHintFormObserver;
    fOriginalWindowProc: TWndMethod;
    fPassive: Boolean;
    fRetained: Boolean;
    procedure BeginDispatch;
    procedure Detach;
    procedure EndDispatch;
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
    procedure ControlMouseEnter(aHookControl: TWinControl; const aMessage: TMessage);
    procedure Refresh;
  end;

var
  gRetainedHintControllers: TList<TAccessibilityHintController>;
  gRetainedHintControlHooks: TList<TAccessibilityHintControlHook>;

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
  Result := CleanHintText(aDescription);
  lDelimiter := Pos('|', Result);
  if lDelimiter > 0 then
  begin
    Result := CleanHintText(Copy(Result, 1, Pred(lDelimiter)));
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

procedure TAccessibilityHintControlHook.BeginDispatch;
begin
  Inc(fDispatchDepth);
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

procedure TAccessibilityHintControlHook.EndDispatch;
begin
  Dec(fDispatchDepth);
  ReleaseIfUnchained;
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
  BeginDispatch;
  try
    lOriginalWindowProc := fOriginalWindowProc;

    if (not fPassive) and (fObserver <> nil) and (aMessage.Msg = CM_MOUSEENTER) then
    begin
      lOriginalWindowProc(aMessage);
      if (not fPassive) and (fObserver <> nil) and (fControl <> nil) then
      begin
        fObserver.ControlMouseEnter(fControl, aMessage);
      end;
      Exit;
    end;

    if (not fPassive) and (fObserver <> nil) and
      (aMessage.Msg = CM_CONTROLCHANGE) and (aMessage.LParam <> 0) then
    begin
      fObserver.ControlInserted(TControl(aMessage.WParam));
    end;

    lOriginalWindowProc(aMessage);
  finally
    EndDispatch;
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

procedure TAccessibilityHintFormObserver.ControlMouseEnter(aHookControl: TWinControl; const aMessage: TMessage);
var
  lControl: TControl;
begin
  if (fController = nil) or (aHookControl = nil) then
  begin
    Exit;
  end;

  if aMessage.LParam = 0 then
  begin
    lControl := aHookControl;
  end else begin
    lControl := TControl(aMessage.LParam);
    if (lControl = nil) or (lControl is TWinControl) or (lControl.Parent <> aHookControl) then
    begin
      Exit;
    end;
  end;

  fController.NotifyControlCustomHint(lControl);
end;

procedure TAccessibilityHintFormObserver.HookWinControls(aControl: TWinControl);
var
  i: Integer;
  lHook: TAccessibilityHintControlHook;
begin
  if fHooks.TryGetValue(aControl, lHook) and lHook.IsDetached then
  begin
    fHooks.Remove(aControl);
    lHook.Free;
  end;

  if not fHooks.ContainsKey(aControl) then
  begin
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

    if (not fPassive) and (fApplication <> nil) then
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
begin
  BeginDispatch;
  try
    if Assigned(fPreviousShowHint) then
    begin
      fPreviousShowHint(aHintStr, aCanShow, aHintInfo);
    end;

    if fPassive or not aCanShow then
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
        NotifyBalloonHint(lCustomHint);
      end else if ShouldSuppressVisibleHint(aHintStr, aHintInfo) then
      begin
        Exit;
      end else begin
        NotifyVisibleHint(aHintStr);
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

function TAccessibilityHintController.CanRaiseNotification: Boolean;
begin
  Result := (fProvider <> nil) and TAccessibilityProviderEvents.ClientsAreListening(fApi);
end;

procedure TAccessibilityHintController.ClearPendingBalloonFollowUp;
begin
  fPendingBalloonFollowUpHint := '';
  fPendingBalloonFollowUpText := '';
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
begin
  if fProvider <> nil then
  begin
    fProvider.Disconnect;
    fProvider := nil;
  end;

  fApi := nil;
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

function TAccessibilityHintController.NotifyBalloonHintCore(const aTitle: string; const aDescription: string;
  const aFollowUpHint: string): Boolean;
var
  lDescription: string;
  lFollowUpHint: string;
  lTitle: string;
begin
  Result := False;
  if not TryBeginNotificationBatch then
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

    Result := NotifyPreparedText(PreparedBalloonDisplayText(lTitle, lDescription), 'vcl-balloon-hint');
    if not Result then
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
  lHint: TCustomHint;
  lTitle: string;
begin
  if (aControl = nil) or (not aControl.ShowHint) or (csDesigning in aControl.ComponentState) then
  begin
    Exit;
  end;

  lHint := CustomHintFor(aControl);
  if lHint = nil then
  begin
    Exit;
  end;

  if aControl.Hint = '' then
  begin
    Exit;
  end;

  if not TryBeginNotificationBatch then
  begin
    ClearPendingBalloonFollowUp;
    Exit;
  end;

  try
    lTitle := GetShortHint(aControl.Hint);
    if Pos('|', aControl.Hint) <> 0 then
    begin
      lFollowUpHint := GetLongHint(aControl.Hint);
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
  lComponent: TComponent;
  lObserver: TAccessibilityHintFormObserver;
begin
  while fObservedForms.Count > 0 do
  begin
    lObserver := nil;
    for lComponent in fObservedForms.Values do
    begin
      lObserver := lComponent as TAccessibilityHintFormObserver;
      Break;
    end;
    if lObserver = nil then
    begin
      Exit;
    end;

    fObservedForms.Remove(Pointer(lObserver.fForm));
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
  if not TryBeginNotificationBatch then
  begin
    ClearPendingBalloonFollowUp;
    Exit;
  end;

  try
    lText := HintDisplayText(aHint);
    lCleanHint := CleanHintText(aHint);
    lStrippedHint := StripBalloonImageIndex(aHint);
    lPendingFollowUpHint := fPendingBalloonFollowUpHint;
    lPendingFollowUpText := fPendingBalloonFollowUpText;
    lSuppressAsBalloonFollowUp := (lText <> '') and (lPendingFollowUpText <> '') and
      ((lText = lPendingFollowUpText) or (lCleanHint = lPendingFollowUpText) or
      (lStrippedHint = lPendingFollowUpText));
    if (not lSuppressAsBalloonFollowUp) and (lText <> '') and (lPendingFollowUpHint <> '') then
    begin
      lSuppressAsBalloonFollowUp := (lText = lPendingFollowUpHint) or (lCleanHint = lPendingFollowUpHint) or
        (lStrippedHint = lPendingFollowUpHint);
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
  Result := CanRaiseNotification;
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
