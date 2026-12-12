unit MaxLogic.Accessibility.ActionMenus;

interface

uses
  System.Classes, System.Generics.Collections,
  Winapi.Messages, Winapi.oleacc, Winapi.Windows,
  Vcl.ActnMan,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.UIAutomationCore;

type
  TActionMenuMsaaMarshal = function(aWParam: WPARAM; const aAccessible: IAccessible): LRESULT of object;
  TActionMenuMappedHwndCheck = function(aHwnd: HWND): Boolean of object;

  TAccessibilityActionMenuWindowHook = class(TComponent)
  private
    fActionBar: TCustomActionBar;
    fApi: IAccessibilityUiaApi;
    fDispatchDepth: Integer;
    fHasMappedProvider: TActionMenuMappedHwndCheck;
    fHwnd: HWND;
    fMsaaAccessible: IAccessible;
    fOriginalWindowProc: TWndMethod;
    fOwnerHooks: TObjectList<TAccessibilityActionMenuWindowHook>;
    fPassive: Boolean;
    fProvider: IAccessibilityProviderNode;
    fUiaProviderReturned: Boolean;
    procedure Detach;
    procedure EndDispatch;
    procedure EnsureProvider;
    procedure ReleaseProvider;
    function TryHandleAccessibilityMessage(var aMessage: TMessage): Boolean;
    function TryHandleMsaaRequest(var aMessage: TMessage): Boolean;
    function TryHandleUiaRequest(var aMessage: TMessage): Boolean;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(aActionBar: TCustomActionBar; const aApi: IAccessibilityUiaApi;
      aOwnerHooks: TObjectList<TAccessibilityActionMenuWindowHook>;
      const aHasMappedProvider: TActionMenuMappedHwndCheck); reintroduce;
    destructor Destroy; override;
    function HasMappedProviderForHwnd(aHwnd: HWND): Boolean;
    function Matches(aActionBar: TCustomActionBar): Boolean;
    procedure Passivate;
    function PublishSelection(const aCaption: string; aEnabled: Boolean): Boolean;
    procedure WindowProc(var aMessage: TMessage);
  end;

procedure SetActionMenuMsaaMarshal(const aMarshal: TActionMenuMsaaMarshal);

implementation

uses
  System.SysUtils,
  Vcl.Controls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.RuntimeSync,
  MaxLogic.Accessibility.Text, MaxLogic.Accessibility.WindowHooks, MaxLogic.Accessibility.WindowMessages;

var
  gActionMenuMsaaMarshal: TActionMenuMsaaMarshal;

procedure SetActionMenuMsaaMarshal(const aMarshal: TActionMenuMsaaMarshal);
begin
  gActionMenuMsaaMarshal := aMarshal;
end;

constructor TAccessibilityActionMenuWindowHook.Create(aActionBar: TCustomActionBar;
  const aApi: IAccessibilityUiaApi; aOwnerHooks: TObjectList<TAccessibilityActionMenuWindowHook>;
  const aHasMappedProvider: TActionMenuMappedHwndCheck);
begin
  inherited Create(nil);
  if aActionBar = nil then
  begin
    raise EArgumentException.Create('Action bar must not be nil.');
  end;

  fActionBar := aActionBar;
  fApi := aApi;
  fOwnerHooks := aOwnerHooks;
  fHasMappedProvider := aHasMappedProvider;
  fActionBar.FreeNotification(Self);
  fOriginalWindowProc := fActionBar.WindowProc;
  fActionBar.WindowProc := WindowProc;
end;

destructor TAccessibilityActionMenuWindowHook.Destroy;
begin
  Detach;
  try
    ReleaseProvider;
  finally
    inherited Destroy;
  end;
end;

procedure TAccessibilityActionMenuWindowHook.Detach;
begin
  if fActionBar <> nil then
  begin
    if SameWndMethod(fActionBar.WindowProc, WindowProc) then
    begin
      fActionBar.WindowProc := fOriginalWindowProc;
    end;
    fActionBar.RemoveFreeNotification(Self);
    fActionBar := nil;
  end;
end;

procedure TAccessibilityActionMenuWindowHook.EndDispatch;
begin
  Dec(fDispatchDepth);
  // The host can restore its saved procedure between calls. A covered hook
  // stays alive through the action bar's FreeNotification, including shutdown.
  if (fDispatchDepth = 0) and fPassive and
    ((fActionBar = nil) or SameWndMethod(fActionBar.WindowProc, WindowProc)) then
  begin
    Free; //FI:W515 - Safe after the final dispatch when passive and no longer covered by another hook.
  end;
end;

procedure TAccessibilityActionMenuWindowHook.EnsureProvider;
var
  lHwnd: HWND;
begin
  if (fActionBar = nil) or not fActionBar.HandleAllocated then
  begin
    Exit;
  end;

  lHwnd := fActionBar.Handle;
  if (fProvider <> nil) and (fHwnd = lHwnd) then
  begin
    Exit;
  end;

  ReleaseProvider;
  if fPassive or (fActionBar = nil) or not fActionBar.HandleAllocated or (fActionBar.Handle <> lHwnd) then
  begin
    Exit;
  end;

  fHwnd := lHwnd;
  fProvider := TAccessibilityProviderFactory.CreateRoot([4], fHwnd, fApi);
  fProvider.SetProperty(UIA_ControlTypePropertyId, UIA_MenuItemControlTypeId);
  fProvider.SetProperty(UIA_ClassNamePropertyId, fActionBar.ClassName);
  fProvider.SetProperty(UIA_FrameworkIdPropertyId, 'VCL');
  fProvider.SetProperty(UIA_IsContentElementPropertyId, True);
  fProvider.SetProperty(UIA_IsControlElementPropertyId, True);
  fProvider.SetProperty(UIA_IsOffscreenPropertyId, False);
  fProvider.SetProperty(UIA_IsKeyboardFocusablePropertyId, True);
end;

function TAccessibilityActionMenuWindowHook.HasMappedProviderForHwnd(aHwnd: HWND): Boolean;
begin
  Result := (fHwnd = aHwnd) and fUiaProviderReturned;
end;

function TAccessibilityActionMenuWindowHook.Matches(aActionBar: TCustomActionBar): Boolean;
begin
  Result := fActionBar = aActionBar;
end;

procedure TAccessibilityActionMenuWindowHook.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fActionBar) then
  begin
    Inc(fDispatchDepth);
    try
      if fOwnerHooks <> nil then
      begin
        fOwnerHooks.Extract(Self); //PALOFF WARN44 transfer ownership to the dispatch lifetime
        fOwnerHooks := nil;
      end;
      fPassive := True;
      Detach;
      ReleaseProvider;
    finally
      EndDispatch;
    end;
  end;
end;

procedure TAccessibilityActionMenuWindowHook.Passivate;
begin
  Inc(fDispatchDepth);
  try
    fPassive := True;
    fOwnerHooks := nil;
    try
      ReleaseProvider;
    finally
      fApi := nil;
    end;
  finally
    EndDispatch;
  end;
end;

function TAccessibilityActionMenuWindowHook.PublishSelection(const aCaption: string; aEnabled: Boolean): Boolean;
begin
  Result := False;
  Inc(fDispatchDepth);
  try
    EnsureProvider;
    if fProvider = nil then
    begin
      Exit;
    end;

    fProvider.SetProperty(UIA_NamePropertyId, aCaption);
    fProvider.SetProperty(UIA_IsEnabledPropertyId, aEnabled);
    fProvider.SetProperty(UIA_HasKeyboardFocusPropertyId, True);
    Result := not fPassive and (fActionBar <> nil);
  finally
    EndDispatch;
  end;
end;

procedure TAccessibilityActionMenuWindowHook.ReleaseProvider;
var
  lHwnd: HWND;
  lProvider: IAccessibilityProviderNode;
  lUiaProviderReturned: Boolean;
begin
  lHwnd := fHwnd;
  fHwnd := 0;
  lUiaProviderReturned := fUiaProviderReturned;
  fUiaProviderReturned := False;
  lProvider := fProvider;
  fProvider := nil;
  fMsaaAccessible := nil;
  try
    if lUiaProviderReturned then
    begin
      ReleaseUiaProviderWindowMapping(fApi, lHwnd);
    end;
  finally
    if lProvider <> nil then
    begin
      lProvider.Disconnect;
    end;
  end;
end;

function TAccessibilityActionMenuWindowHook.TryHandleAccessibilityMessage(var aMessage: TMessage): Boolean;
begin
  try
    Result := False;
    if (aMessage.Msg = WM_GETOBJECT) and (fProvider <> nil) and (fActionBar <> nil) then
    begin
      if GetObjectIdMatches(aMessage.LParam, DWORD(UiaRootObjectId)) then
      begin
        Result := TryHandleUiaRequest(aMessage);
      end else if GetObjectIdMatches(aMessage.LParam, OBJID_CLIENT) then
      begin
        Result := TryHandleMsaaRequest(aMessage);
      end;
    end;
  except
    // Let the previous WindowProc handle a request the action-menu provider could not complete.
    TAccessibilityDiagnostics.LogBoundaryException('Action menu provider WM_GETOBJECT', ExceptObject);
    aMessage.Result := 0;
    Result := False;
  end;
end;

procedure DiscardActionMenuMsaaResult(aResult: LRESULT; aWParam: WPARAM);
var
  lAccessible: IAccessible;
begin
  // Consume the marshal token instead of returning it to the client.
  ObjectFromLresult(aResult, IID_IAccessible, aWParam, lAccessible); //PALOFF WARN44 best-effort release
end;

function TAccessibilityActionMenuWindowHook.TryHandleMsaaRequest(var aMessage: TMessage): Boolean;
var
  lAccessible: IAccessible;
  lMarshal: TActionMenuMsaaMarshal;
  lProvider: IAccessibilityProviderNode;
  lResult: Winapi.Windows.LRESULT;
begin
  lProvider := fProvider;
  lAccessible := fMsaaAccessible;
  lMarshal := gActionMenuMsaaMarshal;
  if Assigned(lMarshal) then
  begin
    if lAccessible = nil then
    begin
      lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
    end;
    lResult := lMarshal(aMessage.WParam, lAccessible);
  end else if not TAccessibilityMsaaBridge.TryHandleGetObject(aMessage.WParam, aMessage.LParam,
    lProvider.RawElementProvider, lAccessible, lResult) then
  begin
    Exit(False);
  end;

  if fProvider <> lProvider then
  begin
    if not Assigned(lMarshal) and (lResult > 0) then
    begin
      DiscardActionMenuMsaaResult(lResult, aMessage.WParam);
    end;
    Exit(False);
  end;

  Result := lResult <> 0;
  if Result then
  begin
    fMsaaAccessible := lAccessible;
    aMessage.Result := lResult;
  end;
end;

function TAccessibilityActionMenuWindowHook.TryHandleUiaRequest(var aMessage: TMessage): Boolean;
var
  lApi: IAccessibilityUiaApi;
  lHwnd: HWND;
  lProvider: IAccessibilityProviderNode;
  lResult: Winapi.Windows.LRESULT;
begin
  lApi := fApi;
  lHwnd := fHwnd;
  lProvider := fProvider;
  if not TAccessibilityProviderWindowMessages.TryHandleGetObject(lHwnd, aMessage.WParam, aMessage.LParam,
    lProvider.RawElementProvider, lApi, lResult) then
  begin
    Exit(False);
  end;

  if fProvider <> lProvider then
  begin
    // Teardown can occur mid-handout. Preserve any mapping already returned
    // by a fresh hook on the same HWND.
    if not Assigned(fHasMappedProvider) or not fHasMappedProvider(lHwnd) then
    begin
      ReleaseUiaProviderWindowMapping(lApi, lHwnd);
    end;
    Exit(False);
  end;

  fUiaProviderReturned := True;
  aMessage.Result := lResult;
  Result := True;
end;

procedure TAccessibilityActionMenuWindowHook.WindowProc(var aMessage: TMessage);
var
  lDestroyingHandle: Boolean;
begin
  try
    Inc(fDispatchDepth);
    try
      if not fPassive and TryHandleAccessibilityMessage(aMessage) then
      begin
        Exit;
      end;

      lDestroyingHandle := aMessage.Msg = WM_NCDESTROY;
      try
        if fActionBar <> nil then
        begin
          fOriginalWindowProc(aMessage);
        end;
      finally
        if lDestroyingHandle and not fPassive then
        begin
          ReleaseProvider;
        end;
      end;
    finally
      EndDispatch;
    end;
  except
    if aMessage.Msg <> WM_GETOBJECT then
    begin
      raise;
    end;
    // The accessibility window message cannot propagate a Delphi exception to Windows.
    TAccessibilityDiagnostics.LogBoundaryException('Action menu WM_GETOBJECT', ExceptObject);
    aMessage.Result := 0;
  end;
end;


end.
