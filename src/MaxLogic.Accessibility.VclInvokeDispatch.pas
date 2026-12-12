unit MaxLogic.Accessibility.VclInvokeDispatch;

interface

uses
  System.Classes,
  Winapi.Windows;

type
  // Internal lifecycle hooks for queued UIA/MSAA invoke dispatch.
  TAccessibilityVclInvokeDispatch = record
    class function IsAcceptingInvokes: Boolean; static;
    class function QueueInvoke(const aDispatch: TThreadProcedure): HResult; static;
    class procedure ReleaseIdleInvokeDispatch; static;
    class procedure RunUninstall(aUninstall: TThreadMethod); static;
    class procedure FinalizeDispatch; static;
  end;

implementation

uses
  System.Generics.Collections, System.SysUtils,
  Winapi.Messages,
  Vcl.Forms;

const
  cInvokeWindowClass = 'MaxLogic.Accessibility.InvokeDispatch';

type
  TPendingInvoke = record
    Sequence: WPARAM;
    Dispatch: TThreadProcedure;
  end;

var
  gInvokeWindow: HWND;
  gInvokeWindowClass: ATOM;
  gInvokeMessage: UINT;
  gInvokeSequence: WPARAM;
  gPendingInvokes: TList<TPendingInvoke>;
  gInvokeFinalized: Boolean;
  gInvokeUninstalling: Boolean;

function PendingInvokeSequence(aIndex: NativeInt): WPARAM;
begin
  // Release the managed item copy before a click can re-enter dispatch or uninstall.
  Result := gPendingInvokes[aIndex].Sequence;
end;

function InvokeWindowProc(aWindow: HWND; aMessage: UINT; aWParam: WPARAM; aLParam: LPARAM): LRESULT; stdcall;
var
  i: NativeInt;
  lPending: TPendingInvoke;
begin
  if (gInvokeMessage = 0) or (aMessage <> gInvokeMessage) then
  begin
    Exit(DefWindowProc(aWindow, aMessage, aWParam, aLParam));
  end;

  Result := 0;
  if (aWindow <> gInvokeWindow) or (gPendingInvokes = nil) then
  begin
    Exit;
  end;

  // A message acknowledges its exact entry. A discarded message is covered by the next live one.
  i := 0;
  while (i < gPendingInvokes.Count) and (PendingInvokeSequence(i) < aWParam) do
  begin
    Inc(i);
  end;
  if (i = gPendingInvokes.Count) or (PendingInvokeSequence(i) <> aWParam) then
  begin
    Exit;
  end;

  // A nested loop can dispatch more entries, and uninstall can destroy the window during a click.
  while (aWindow = gInvokeWindow) and (gPendingInvokes <> nil) and (gPendingInvokes.Count <> 0) and
    (PendingInvokeSequence(0) <= aWParam) do
  begin
    lPending := gPendingInvokes.ExtractAt(0);
    try
      try
        lPending.Dispatch();
      except
        Application.HandleException(nil);
      end;
    finally
      lPending.Dispatch := nil;
    end;
  end;
end;

function InvokeWindowError: HResult;
begin
  Result := HResultFromWin32(Integer(GetLastError));
  if Result = S_OK then
  begin
    Result := E_FAIL;
  end;
end;

function EnsureInvokeWindow: HResult;
var
  lWindowClass: TWndClass;
begin
  if gInvokeWindow = 0 then
  begin
    if gInvokeMessage = 0 then
    begin
      gInvokeMessage := RegisterWindowMessage(cInvokeWindowClass);
      if gInvokeMessage = 0 then
      begin
        Exit(InvokeWindowError);
      end;
    end;
    if gInvokeWindowClass = 0 then
    begin
      lWindowClass := Default(TWndClass);
      lWindowClass.hInstance := HInstance;
      lWindowClass.lpfnWndProc := @InvokeWindowProc;
      lWindowClass.lpszClassName := cInvokeWindowClass;
      gInvokeWindowClass := Winapi.Windows.RegisterClass(lWindowClass);
      if gInvokeWindowClass = 0 then
      begin
        Exit(InvokeWindowError);
      end;
    end;

    gInvokeWindow := CreateWindowEx(0, cInvokeWindowClass, nil, 0, 0, 0, 0, 0, HWND_MESSAGE, 0, HInstance, nil);
    if gInvokeWindow = 0 then
    begin
      Exit(InvokeWindowError);
    end;
  end;
  Result := S_OK;
end;

procedure CloseInvokeWindow;
var
  lPending: TList<TPendingInvoke>;
  lWindow: HWND;
begin
  lWindow := gInvokeWindow;
  gInvokeWindow := 0;
  lPending := gPendingInvokes;
  gPendingInvokes := nil;
  try
    if lWindow <> 0 then
    begin
      DestroyWindow(lWindow);
    end;
  finally
    lPending.Free;
  end;
end;

class function TAccessibilityVclInvokeDispatch.IsAcceptingInvokes: Boolean;
begin
  Result := not gInvokeFinalized and not gInvokeUninstalling;
end;

class function TAccessibilityVclInvokeDispatch.QueueInvoke(const aDispatch: TThreadProcedure): HResult;
var
  lPending: TPendingInvoke;
begin
  // Never reuse a sequence, even when the dispatcher window is recreated.
  if gInvokeSequence = High(WPARAM) then
  begin
    Exit(HResultFromWin32(ERROR_ARITHMETIC_OVERFLOW));
  end;
  Result := EnsureInvokeWindow;
  if Result <> S_OK then
  begin
    Exit;
  end;

  if gPendingInvokes = nil then
  begin
    gPendingInvokes := TList<TPendingInvoke>.Create;
  end;
  Inc(gInvokeSequence);
  lPending.Sequence := gInvokeSequence;
  lPending.Dispatch := aDispatch;
  gPendingInvokes.Add(lPending);
  if not PostMessage(gInvokeWindow, gInvokeMessage, lPending.Sequence, 0) then
  begin
    Result := InvokeWindowError;
    gPendingInvokes.Delete(gPendingInvokes.Count - 1);
  end;
end;

class procedure TAccessibilityVclInvokeDispatch.ReleaseIdleInvokeDispatch;
begin
  // Test hook: the first queued invoke creates the dispatcher window and its pending-invoke list, which stay until the
  // next uninstall. Close them when no invoke is pending, so a test leaves the process as it found it; a pending
  // invoke stays in place. Production code never calls this.
  if (gPendingInvokes = nil) or (gPendingInvokes.Count = 0) then
  begin
    CloseInvokeWindow;
  end;
end;

class procedure TAccessibilityVclInvokeDispatch.RunUninstall(aUninstall: TThreadMethod);
begin
  gInvokeUninstalling := True;
  try
    try
      CloseInvokeWindow;
    finally
      // Withdraw the window before teardown callouts, even when releasing a queued provider raises.
      aUninstall();
    end;
  finally
    gInvokeUninstalling := False;
  end;
end;

class procedure TAccessibilityVclInvokeDispatch.FinalizeDispatch;
begin
  gInvokeFinalized := True;
  try
    CloseInvokeWindow;
  finally
    if gInvokeWindowClass <> 0 then
    begin
      Winapi.Windows.UnregisterClass(cInvokeWindowClass, HInstance);
      gInvokeWindowClass := 0;
    end;
  end;
end;

initialization

finalization

TAccessibilityVclInvokeDispatch.FinalizeDispatch;

end.
