unit MaxLogic.Accessibility.VclHelpers;

interface

uses
  System.Types,
  Winapi.Windows,
  Vcl.Controls;

function ControlActionIsReachable(aControl: TControl): Boolean;
function ControlHasDirectCaption(aControl: TControl): Boolean;
function ControlIsInActiveVisibleTree(aControl: TControl; aRecordProbe: Boolean = True): Boolean;
function WindowControlOwnsFocus(aControl: TWinControl): Boolean;
function WindowOwnsFocus(aWindow: HWND): Boolean;
function WindowUnderPointMatchesControl(aControl: TControl; const aPoint: TPoint): Boolean;

implementation

uses
  Vcl.Buttons, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Forms, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics;

function ControlIsInActiveVisibleTree(aControl: TControl; aRecordProbe: Boolean): Boolean;
var
  lControl: TControl;
  lTabSheet: TTabSheet;
begin
  if aRecordProbe then
  begin
    TAccessibilityDiagnostics.RecordActiveVisibleTreeProbe;
  end;

  Result := False;
  lControl := aControl;
  while lControl <> nil do
  begin
    if not (lControl is TCustomForm) and not lControl.Visible then
    begin
      Exit;
    end;

    if lControl is TTabSheet then
    begin
      lTabSheet := TTabSheet(lControl);
      if (lTabSheet.PageControl <> nil) and (lTabSheet.PageControl.ActivePage <> lTabSheet) then
      begin
        Exit;
      end;
    end;

    lControl := lControl.Parent;
  end;

  Result := True;
end;

function ControlActionIsReachable(aControl: TControl): Boolean;
var
  lControl: TControl;
  lHwnd: HWND;
  lRoot: HWND;
  lWindow: TWinControl;
begin
  Result := False;
  if (aControl = nil) or not ControlIsInActiveVisibleTree(aControl) then
  begin
    Exit;
  end;

  lHwnd := 0;
  lControl := aControl;
  while lControl <> nil do
  begin
    if not lControl.Enabled then
    begin
      Exit;
    end;

    if lControl is TWinControl then
    begin
      lWindow := lControl as TWinControl;
      if not lWindow.Showing then
      begin
        Exit;
      end;
      if lHwnd = 0 then
      begin
        if not lWindow.HandleAllocated then
        begin
          Exit;
        end;
        lHwnd := lWindow.Handle;
      end;
    end;

    lControl := lControl.Parent;
  end;

  // ShowModal disables visible roots without changing VCL Enabled properties.
  // Follow HWND parents so hosted forms and top-level popups use their own roots.
  lRoot := GetAncestor(lHwnd, GA_ROOT);
  if (lRoot = 0) or not IsWindowVisible(lHwnd) then
  begin
    Exit;
  end;

  while lHwnd <> 0 do
  begin
    if not IsWindowEnabled(lHwnd) then
    begin
      Exit;
    end;
    if lHwnd = lRoot then
    begin
      Exit(True);
    end;
    lHwnd := GetAncestor(lHwnd, GA_PARENT);
  end;
end;

function ControlHasDirectCaption(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomLabel) or (aControl is TStaticText) or (aControl is TCustomButton) or
    (aControl is TCustomCheckBox) or (aControl is TRadioButton) or (aControl is TCustomGroupBox) or
    (aControl is TCustomPanel) or (aControl is TTabSheet) or (aControl is TToolButton) or
    (aControl is TSpeedButton) or (aControl is TCustomForm);
end;

function WindowOwnsFocus(aWindow: HWND): Boolean;
var
  lFocus: HWND;
begin
  lFocus := GetFocus;
  Result := (lFocus <> 0) and ((lFocus = aWindow) or IsChild(aWindow, lFocus));
end;

function WindowControlOwnsFocus(aControl: TWinControl): Boolean;
begin
  Result := (aControl <> nil) and aControl.HandleAllocated and WindowOwnsFocus(aControl.Handle);
end;

function WindowUnderPointMatchesControl(aControl: TControl; const aPoint: TPoint): Boolean;
var
  lControl: TWinControl;
  lWindow: TWinControl;
begin
  Result := True;
  if not (aControl is TWinControl) then
  begin
    Exit;
  end;

  lControl := aControl as TWinControl;
  if not lControl.HandleAllocated or not IsWindowVisible(lControl.Handle) then
  begin
    Exit;
  end;

  lWindow := FindVCLWindow(aPoint);
  Result := (lWindow = lControl) or ((lWindow <> nil) and lControl.ContainsControl(lWindow));
end;

end.
