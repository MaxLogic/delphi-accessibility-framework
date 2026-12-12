unit MaxLogic.Accessibility.WindowHooks;

interface

uses
  System.Classes,
  Winapi.Messages,
  Vcl.Controls;

type
  TWindowProcHookKind = (whkManagerForm, whkManagerControl, whkScanner, whkHint);
  TWindowProcHookKinds = set of TWindowProcHookKind;

  TAccessibilityWindowProcHook = class(TComponent)
  private
    fHookKind: TWindowProcHookKind;
    procedure RetainPassively;
  protected
    fControl: TWinControl;
    fDispatchDepth: Integer;
    fOriginalWindowProc: TWndMethod;
    fPassive: Boolean;
    fRetained: Boolean;
    procedure AttachWindowProc(aControl: TWinControl);
    procedure DetachWindowProc;
    function PassivateWindowProc: Boolean;
    function WindowProcIsActiveOnControl: Boolean; inline;
  public
    constructor CreateHook(aKind: TWindowProcHookKind);
    destructor Destroy; override;
    procedure ReleaseIfUnchained;
    procedure WindowProc(var aMessage: TMessage); virtual; abstract;
    class procedure ReleaseRetainedHooks(aKinds: TWindowProcHookKinds); static;
    class procedure ResetProcessCaches; static;
  end;

function SameWndMethod(const aLeft: TWndMethod; const aRight: TWndMethod): Boolean; inline;

implementation

uses
  System.Generics.Collections, System.SysUtils,
  MaxLogic.Accessibility.Diagnostics;

var
  gRetainedWindowHooks: TList<TAccessibilityWindowProcHook>;

function SameWndMethod(const aLeft: TWndMethod; const aRight: TWndMethod): Boolean;
begin
  Result := (TMethod(aLeft).Code = TMethod(aRight).Code) and (TMethod(aLeft).Data = TMethod(aRight).Data);
end;

constructor TAccessibilityWindowProcHook.CreateHook(aKind: TWindowProcHookKind);
begin
  inherited Create(nil);
  fHookKind := aKind;
end;

destructor TAccessibilityWindowProcHook.Destroy;
begin
  if fRetained and (gRetainedWindowHooks <> nil) then
  begin
    gRetainedWindowHooks.Remove(Self); //PALOFF WARN44 membership is tracked by fRetained
    fRetained := False;
  end;
  DetachWindowProc;
  inherited Destroy;
end;

procedure TAccessibilityWindowProcHook.AttachWindowProc(aControl: TWinControl);
begin
  fControl := aControl;
  fControl.FreeNotification(Self);
  fOriginalWindowProc := fControl.WindowProc;
  fControl.WindowProc := WindowProc;
end;

procedure TAccessibilityWindowProcHook.DetachWindowProc;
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

function TAccessibilityWindowProcHook.WindowProcIsActiveOnControl: Boolean;
begin
  Result := (fControl <> nil) and SameWndMethod(fControl.WindowProc, WindowProc);
end;

procedure TAccessibilityWindowProcHook.RetainPassively;
begin
  fPassive := True;
  if gRetainedWindowHooks = nil then
  begin
    gRetainedWindowHooks := TList<TAccessibilityWindowProcHook>.Create;
  end;
  if fHookKind in [whkManagerForm, whkManagerControl] then
  begin
    TAccessibilityDiagnostics.RecordManagerRetainedHookPassivation(0);
  end;
  if not fRetained then
  begin
    gRetainedWindowHooks.Add(Self);
    fRetained := True;
  end;
end;

function TAccessibilityWindowProcHook.PassivateWindowProc: Boolean;
begin
  if fControl = nil then
  begin
    fPassive := fDispatchDepth > 0;
    Exit(fPassive);
  end;

  if SameWndMethod(fControl.WindowProc, WindowProc) then
  begin
    DetachWindowProc;
    fPassive := fDispatchDepth > 0;
    Exit(fPassive);
  end;

  RetainPassively;
  Result := True;
end;

procedure TAccessibilityWindowProcHook.ReleaseIfUnchained;
begin
  if (fDispatchDepth = 0) and fPassive and not (csDestroying in ComponentState) and
    ((fControl = nil) or SameWndMethod(fControl.WindowProc, WindowProc)) then
  begin
    Free; //FI:W515 - Safe when the retired hook is idle and detached or ready to restore its predecessor.
  end;
end;

class procedure TAccessibilityWindowProcHook.ReleaseRetainedHooks(aKinds: TWindowProcHookKinds);
var
  i: Integer;
  lHook: TAccessibilityWindowProcHook;
begin
  if gRetainedWindowHooks = nil then
  begin
    Exit;
  end;

  for i := Pred(gRetainedWindowHooks.Count) downto 0 do
  begin
    lHook := gRetainedWindowHooks[i];
    if not (lHook.fHookKind in aKinds) then
    begin
      Continue;
    end;
    gRetainedWindowHooks.Delete(i);
    lHook.fRetained := False;
    // VCL destroys live controls after this unit finalizes. Covered hooks
    // stay callable until the control is destroyed or the chain unwinds.
    lHook.ReleaseIfUnchained;
  end;
end;

class procedure TAccessibilityWindowProcHook.ResetProcessCaches;
begin
  if (gRetainedWindowHooks <> nil) and (gRetainedWindowHooks.Count = 0) then
  begin
    FreeAndNil(gRetainedWindowHooks);
  end;
end;

initialization

finalization
  TAccessibilityWindowProcHook.ReleaseRetainedHooks([whkManagerForm, whkManagerControl, whkScanner, whkHint]);
  FreeAndNil(gRetainedWindowHooks);

end.
