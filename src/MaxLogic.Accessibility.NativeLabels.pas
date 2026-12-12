unit MaxLogic.Accessibility.NativeLabels;

interface

uses
  System.Classes, System.Generics.Collections,
  Winapi.Windows,
  Vcl.Controls, Vcl.Forms,
  MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.Scanner;

type
  TNativeLabelNameEntry = record
    Control: TWinControl;
    Hwnd: HWND;
    IsCollection: Boolean;
    Text: string;
    AppliedText: string;
  end;

  TNativeLabelNameChange = record
    Entry: TNativeLabelNameEntry;
    Clear: Boolean;
    EstablishBaseline: Boolean;
    class function Create(const aEntry: TNativeLabelNameEntry; aClear: Boolean;
      aEstablishBaseline: Boolean = False): TNativeLabelNameChange; static;
  end;

  TNativeLabelCanAnnotateFunc = function(aControl: TWinControl): Boolean of object;
  TNativeLabelHookCollectionProc = procedure(aControl: TWinControl) of object;
  TNativeLabelMemoBaselineProc = procedure(aControl: TWinControl; const aAppliedText: string) of object;

  TNativeLabelHost = record
    Form: TCustomForm;
    CanAnnotateControl: TNativeLabelCanAnnotateFunc;
    HookCollectionControl: TNativeLabelHookCollectionProc;
    OnMemoBaselineApplied: TNativeLabelMemoBaselineProc;
    BeginDispatch: TThreadMethod;
    EndDispatch: TThreadMethod;
  end;

  TAccessibilityNativeLabelSync = class
  private
    fChanges: TList<TNativeLabelNameChange>;
    fEnabled: Boolean;
    fEntries: TDictionary<Pointer, TNativeLabelNameEntry>;
    fHost: TNativeLabelHost;
    fAnnotator: IAccessibilityNativeNameAnnotator;
    fUnavailableLogged: Boolean;
    procedure ApplyChange(const aChange: TNativeLabelNameChange; const aAnnotator: IAccessibilityNativeNameAnnotator);
    procedure ApplyChanges(const aChanges: array of TNativeLabelNameChange);
    procedure ApplyClear(const aEntry: TNativeLabelNameEntry; const aAnnotator: IAccessibilityNativeNameAnnotator);
    function TryBuildEntry(const aAssociation: TAccessibilityNativeLabelAssociation;
      out aEntry: TNativeLabelNameEntry): Boolean;
  public
    constructor Create(const aHost: TNativeLabelHost; aEnabled: Boolean);
    destructor Destroy; override;
    procedure Clear;
    procedure DisableWithoutClearing;
    function Enabled: Boolean;
    function IsApplyingChanges: Boolean;
    procedure RemoveControl(aControlKey: Pointer);
    procedure Synchronize(const aTree: IAccessibilityScanTree; aEstablishBaseline: Boolean = False);
    function TryGetAppliedText(aControlKey: Pointer; out aAppliedText: string): Boolean;
    procedure WindowCreated(aControl: TWinControl);
    procedure WindowDestroying(aControl: TWinControl);
  end;

function NativeLabelNamesDefaultEnabled: Boolean;
procedure SetNativeLabelNamesDefaultEnabled(aEnabled: Boolean);
procedure SetNativeNameAnnotatorOverride(const aAnnotator: IAccessibilityNativeNameAnnotator);

implementation

uses
  System.SysUtils,
  Winapi.Messages,
  Vcl.ComCtrls, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.RuntimeSync;

const
  cDefaultRichEditUiaName = 'RichEdit Control';
  cEmSetUiaName = WM_USER + 320;

var
  gNativeLabelNames: Boolean = True;
  gNativeNameAnnotator: IAccessibilityNativeNameAnnotator;

function NativeLabelNamesDefaultEnabled: Boolean;
begin
  Result := gNativeLabelNames;
end;

procedure SetNativeLabelNamesDefaultEnabled(aEnabled: Boolean);
begin
  gNativeLabelNames := aEnabled;
end;

procedure SetNativeNameAnnotatorOverride(const aAnnotator: IAccessibilityNativeNameAnnotator);
begin
  gNativeNameAnnotator := aAnnotator;
end;

class function TNativeLabelNameChange.Create(const aEntry: TNativeLabelNameEntry; aClear: Boolean;
  aEstablishBaseline: Boolean): TNativeLabelNameChange;
begin
  Result.Entry := aEntry;
  Result.Clear := aClear;
  Result.EstablishBaseline := aEstablishBaseline;
end;

constructor TAccessibilityNativeLabelSync.Create(const aHost: TNativeLabelHost; aEnabled: Boolean);
begin
  inherited Create;
  fHost := aHost;
  fEnabled := aEnabled;
  if fEnabled then
  begin
    fEntries := TDictionary<Pointer, TNativeLabelNameEntry>.Create;
  end;
end;

destructor TAccessibilityNativeLabelSync.Destroy;
begin
  Clear;
  FreeAndNil(fEntries);
  inherited Destroy;
end;

function TAccessibilityNativeLabelSync.Enabled: Boolean;
begin
  Result := fEnabled;
end;

function TAccessibilityNativeLabelSync.IsApplyingChanges: Boolean;
begin
  Result := fChanges <> nil;
end;

procedure TAccessibilityNativeLabelSync.DisableWithoutClearing;
begin
  fEnabled := False;
  if fEntries <> nil then
  begin
    fEntries.Clear;
  end;
end;

procedure TAccessibilityNativeLabelSync.RemoveControl(aControlKey: Pointer);
begin
  if fEntries <> nil then
  begin
    fEntries.Remove(aControlKey);
  end;
end;

function TAccessibilityNativeLabelSync.TryGetAppliedText(aControlKey: Pointer; out aAppliedText: string): Boolean;
var
  lEntry: TNativeLabelNameEntry;
begin
  aAppliedText := '';
  Result := (fEntries <> nil) and fEntries.TryGetValue(aControlKey, lEntry);
  if Result then
  begin
    aAppliedText := lEntry.AppliedText;
  end;
end;

function TAccessibilityNativeLabelSync.TryBuildEntry(const aAssociation: TAccessibilityNativeLabelAssociation;
  out aEntry: TNativeLabelNameEntry): Boolean;
begin
  aEntry := Default(TNativeLabelNameEntry);
  aEntry.Control := aAssociation.Control;
  aEntry.IsCollection := aAssociation.IsCollection;
  if csDestroying in aEntry.Control.ComponentState then
  begin
    Exit(False);
  end;
  if Assigned(fHost.CanAnnotateControl) and not fHost.CanAnnotateControl(aEntry.Control) then
  begin
    Exit(False);
  end;
  if aEntry.Control.HandleAllocated and not (csDestroyingHandle in aEntry.Control.ControlState) then
  begin
    aEntry.Hwnd := aEntry.Control.Handle;
  end;
  aEntry.Text := TAccessibilityTextExtractor.Extract(aAssociation.LabelControl).Name;
  Result := aEntry.Text <> '';
end;

procedure TAccessibilityNativeLabelSync.ApplyChange(const aChange: TNativeLabelNameChange;
  const aAnnotator: IAccessibilityNativeNameAnnotator);
var
  lEntry: TNativeLabelNameEntry;
  lRequested: TNativeLabelNameEntry;
begin
  lRequested := aChange.Entry;
  if not fEnabled or (fEntries = nil) or not fEntries.TryGetValue(lRequested.Control, lEntry) or
    (lEntry.Hwnd <> lRequested.Hwnd) or (lEntry.Text <> lRequested.Text) or
    (lEntry.AppliedText = lRequested.Text) then
  begin
    Exit;
  end;
  if aAnnotator.SetName(lRequested.Hwnd, lRequested.Text) <> S_OK then
  begin
    Exit;
  end;
  // RichEdit's native UIA provider ignores MSAA PROPID_ACC_NAME and reads EM_SETUIANAME instead.
  if (lRequested.Control is TCustomRichEdit) and (FindControl(lRequested.Hwnd) = lRequested.Control) then
  begin
    SendMessage(lRequested.Hwnd, cEmSetUiaName, 0, LPARAM(PWideChar(lRequested.Text)));
  end;
  // The callout may have passivated the form or destroyed the window.
  if fEntries.TryGetValue(lRequested.Control, lEntry) and (lEntry.Hwnd = lRequested.Hwnd) then
  begin
    lEntry.AppliedText := lRequested.Text;
    fEntries.AddOrSetValue(lRequested.Control, lEntry);
    // A newly annotated HWND already has this name when clients first discover it.
    if aChange.EstablishBaseline and (lEntry.Control is TCustomMemo) and Assigned(fHost.OnMemoBaselineApplied) then
    begin
      fHost.OnMemoBaselineApplied(lEntry.Control, lEntry.AppliedText);
    end;
    // Dynamic Annotation supplies the name but does not publish a NameChange WinEvent.
    if not aChange.EstablishBaseline and fEnabled and (lEntry.Text = lRequested.Text) and
      (FindControl(lEntry.Hwnd) = lEntry.Control) and lEntry.IsCollection then
    begin
      NotifyAccessibilityWinEvent(EVENT_OBJECT_NAMECHANGE, lEntry.Hwnd, cMsaaObjIdClient, CHILDID_SELF);
    end;
  end;
end;

procedure TAccessibilityNativeLabelSync.ApplyClear(const aEntry: TNativeLabelNameEntry;
  const aAnnotator: IAccessibilityNativeNameAnnotator);
var
  lEntry: TNativeLabelNameEntry;
begin
  if Succeeded(aAnnotator.ClearName(aEntry.Hwnd)) then
  begin
    if (aEntry.Control is TCustomRichEdit) and (FindControl(aEntry.Hwnd) = aEntry.Control) then
    begin
      // RICHEDIT50W ignores EM_SETUIANAME with lParam = 0 and treats '' as a custom empty name;
      // restore msftedit.dll's default UIA name when clearing our annotation.
      SendMessage(aEntry.Hwnd, cEmSetUiaName, 0, LPARAM(PWideChar(cDefaultRichEditUiaName)));
    end;
    if (fEntries <> nil) and fEntries.TryGetValue(aEntry.Control, lEntry) and (lEntry.Hwnd = aEntry.Hwnd) and
      (lEntry.Text = '') then
    begin
      fEntries.Remove(aEntry.Control);
      if fEnabled and (FindControl(aEntry.Hwnd) = aEntry.Control) and aEntry.IsCollection then
      begin
        NotifyAccessibilityWinEvent(EVENT_OBJECT_NAMECHANGE, aEntry.Hwnd, cMsaaObjIdClient, CHILDID_SELF);
      end;
    end;
  end;
end;

procedure TAccessibilityNativeLabelSync.ApplyChanges(const aChanges: array of TNativeLabelNameChange);
var
  i: Integer;
  lAnnotator: IAccessibilityNativeNameAnnotator;
  lChange: TNativeLabelNameChange;
  lChanges: TList<TNativeLabelNameChange>;
  lHResult: HRESULT;
begin
  if Length(aChanges) = 0 then
  begin
    Exit;
  end;
  if fChanges <> nil then
  begin
    // A window recreated by a callout joins this batch after the current operation returns.
    fChanges.AddRange(aChanges);
    Exit;
  end;

  lChanges := TList<TNativeLabelNameChange>.Create;
  if Assigned(fHost.BeginDispatch) then
  begin
    fHost.BeginDispatch();
  end;
  try
    lChanges.AddRange(aChanges);
    fChanges := lChanges;
    if fAnnotator = nil then
    begin
      fAnnotator := gNativeNameAnnotator;
      if fAnnotator = nil then
      begin
        fAnnotator := TAccessibilityMsaaBridge.CreateNativeNameAnnotator;
      end;
    end;
    lAnnotator := fAnnotator;
    lHResult := lAnnotator.BeginBatch;
    if lHResult <> S_OK then
    begin
      if not fUnavailableLogged and TAccessibilityDiagnostics.Enabled and (fHost.Form <> nil) then
      begin
        fUnavailableLogged := True;
        TAccessibilityDiagnostics.Log(Format('Native label names unavailable form=%s hr=$%x',
          [ControlDescription(fHost.Form), Cardinal(lHResult)]));
      end;
      Exit;
    end;

    try
      i := 0;
      while i < lChanges.Count do
      begin
        lChange := lChanges[i];
        Inc(i);
        // FindControl checks the live HWND and its owner without dereferencing the stored control.
        if FindControl(lChange.Entry.Hwnd) <> lChange.Entry.Control then
        begin
          Continue;
        end;
        if lChange.Clear then
        begin
          ApplyClear(lChange.Entry, lAnnotator);
        end else begin
          ApplyChange(lChange, lAnnotator);
        end;
      end;
    finally
      lAnnotator.EndBatch;
    end;
  finally
    fChanges := nil;
    lChanges.Free;
    try
      if not fEnabled and (fEntries <> nil) and (fEntries.Count > 0) then
      begin
        Clear;
      end;
    finally
      if Assigned(fHost.EndDispatch) then
      begin
        fHost.EndDispatch();
      end;
    end;
  end;
end;

procedure TAccessibilityNativeLabelSync.Synchronize(const aTree: IAccessibilityScanTree; aEstablishBaseline: Boolean);
var
  lChanges: TList<TNativeLabelNameChange>;
  lDesired: TDictionary<Pointer, TNativeLabelNameEntry>;
  lEntry: TNativeLabelNameEntry;
  lNativeLabels: IAccessibilityScanTreeNativeLabels;
  lOld: TNativeLabelNameEntry;
begin
  TAccessibilityDiagnosticsInternals.RecordNativeLabelNameSynchronization;
  if not fEnabled or (fEntries = nil) or not Supports(aTree, IAccessibilityScanTreeNativeLabels, lNativeLabels) then
  begin
    Exit;
  end;

  lDesired := TDictionary<Pointer, TNativeLabelNameEntry>.Create;
  try
    lChanges := TList<TNativeLabelNameChange>.Create;
    try
      for var lAssociation in lNativeLabels.NativeLabels do
      begin
        if TryBuildEntry(lAssociation, lEntry) then
        begin
          if lEntry.IsCollection and Assigned(fHost.HookCollectionControl) then
          begin
            // A native collection may have no framework fragment but still needs HWND lifetime notifications.
            fHost.HookCollectionControl(lEntry.Control);
          end;
          if fEntries.TryGetValue(lEntry.Control, lOld) and (lOld.Hwnd = lEntry.Hwnd) then
          begin
            lEntry.AppliedText := lOld.AppliedText;
          end;
          lDesired.AddOrSetValue(lEntry.Control, lEntry);
        end;
      end;
      for lOld in fEntries.Values do
      begin
        if lOld.AppliedText = '' then
        begin
          Continue;
        end;
        if not lDesired.TryGetValue(lOld.Control, lEntry) then
        begin
          if FindControl(lOld.Hwnd) <> lOld.Control then
          begin
            Continue;
          end;
          // An empty desired name keeps ownership of this annotation until a clear succeeds or the HWND dies.
          lEntry := lOld;
          lEntry.Text := '';
          lDesired.Add(lEntry.Control, lEntry);
          lChanges.Add(TNativeLabelNameChange.Create(lEntry, True));
        end else if lEntry.Hwnd <> lOld.Hwnd then
        begin
          lChanges.Add(TNativeLabelNameChange.Create(lOld, True));
        end;
      end;
      for lEntry in lDesired.Values do
      begin
        if (lEntry.Hwnd <> 0) and (lEntry.Text <> '') and (lEntry.AppliedText <> lEntry.Text) then
        begin
          lChanges.Add(TNativeLabelNameChange.Create(lEntry, False,
            aEstablishBaseline or (lEntry.IsCollection and (lEntry.AppliedText = ''))));
        end;
      end;

      // Publish the desired table before calling out. AppliedText keeps ownership of an older name
      // when replacing it fails, so uninstall can still clear it.
      fEntries.Free;
      fEntries := lDesired;
      lDesired := nil;
      ApplyChanges(lChanges.ToArray);
    finally
      lChanges.Free;
    end;
  finally
    lDesired.Free;
  end;
end;

procedure TAccessibilityNativeLabelSync.WindowCreated(aControl: TWinControl);
var
  lEntry: TNativeLabelNameEntry;
begin
  if fEnabled and (fEntries <> nil) and (aControl <> nil) and aControl.HandleAllocated and
    fEntries.TryGetValue(aControl, lEntry) and (lEntry.Hwnd = 0) and
    (not lEntry.IsCollection or ((fHost.Form <> nil) and fHost.Form.ContainsControl(aControl))) then
  begin
    lEntry.Hwnd := aControl.Handle;
    fEntries.AddOrSetValue(aControl, lEntry);
    ApplyChanges([TNativeLabelNameChange.Create(lEntry, False, True)]);
  end;
end;

procedure TAccessibilityNativeLabelSync.WindowDestroying(aControl: TWinControl);
var
  lEntry: TNativeLabelNameEntry;
  lOld: TNativeLabelNameEntry;
begin
  if fEnabled and (fEntries <> nil) and (aControl <> nil) and aControl.HandleAllocated and
    fEntries.TryGetValue(aControl, lEntry) and (lEntry.Hwnd = aControl.Handle) then
  begin
    lOld := lEntry;
    if lEntry.Text = '' then
    begin
      fEntries.Remove(aControl);
    end else begin
      lEntry.Hwnd := 0;
      lEntry.AppliedText := '';
      fEntries.AddOrSetValue(aControl, lEntry);
    end;
    if lOld.AppliedText <> '' then
    begin
      ApplyChanges([TNativeLabelNameChange.Create(lOld, True)]);
    end;
  end;
end;

procedure TAccessibilityNativeLabelSync.Clear;
var
  lChanges: TList<TNativeLabelNameChange>;
begin
  fEnabled := False;
  if (fChanges <> nil) or (fEntries = nil) or (fEntries.Count = 0) then
  begin
    Exit;
  end;

  lChanges := TList<TNativeLabelNameChange>.Create;
  try
    for var lEntry in fEntries.Values do
    begin
      if (lEntry.AppliedText <> '') and (FindControl(lEntry.Hwnd) = lEntry.Control) then
      begin
        lChanges.Add(TNativeLabelNameChange.Create(lEntry, True));
      end;
    end;
    fEntries.Clear;
    ApplyChanges(lChanges.ToArray);
  finally
    lChanges.Free;
  end;
end;

end.
