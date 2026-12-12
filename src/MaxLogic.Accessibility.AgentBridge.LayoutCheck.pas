unit MaxLogic.Accessibility.AgentBridge.LayoutCheck;

interface

uses
  System.Generics.Collections, System.JSON,
  Vcl.Forms;

function ParseLayoutCheckPpis(aRequest: TJSONObject; out aPpis: TArray<Integer>; out aError: string): Boolean;
function RunFormLayoutCheck(aForms: TList<TCustomForm>; const aPpis: TArray<Integer>;
  aMutationEnabled: Boolean; out aMutated: Boolean): TJSONObject;

implementation

uses
  System.Classes, System.Generics.Defaults, System.Math, System.SysUtils, System.Types,
  Winapi.Windows,
  Vcl.Buttons, Vcl.ComCtrls, Vcl.Controls, Vcl.Graphics, Vcl.StdCtrls,
  MaxLogic.Accessibility.AgentBridge.Properties;

const
  cLayoutCheckMinPpi = 96;
  cLayoutCheckMaxPpi = 480;

type
  TAgentBridgeControlAccess = class(TControl);
  TAgentBridgeFormAccess = class(TCustomForm);
  TAgentBridgeLabelAccess = class(TCustomLabel);
  TAgentBridgeStaticTextAccess = class(TCustomStaticText);
  TAgentBridgeWinControlAccess = class(TWinControl);

  TLayoutCheckControlSnapshot = record
    Bounds: TRect;
    ButtonHeight: Integer;
    ButtonWidth: Integer;
    Control: TControl;
    FontHeight: Integer;
    HasOwnFont: Boolean;
    HasPadding: Boolean;
    IsToolBar: Boolean;
    Margins: TRect;
    Padding: TRect;
    Path: string;
  end;

  TLayoutCheckFormSnapshot = record
    Bounds: TRect;
    ConstraintsMaxHeight: Integer;
    ConstraintsMaxWidth: Integer;
    ConstraintsMinHeight: Integer;
    ConstraintsMinWidth: Integer;
    FontHeight: Integer;
    Margins: TRect;
    Padding: TRect;
    ScaleFactor: Single;
  end;

function LayoutCheckSizeJson(aWidth: Integer; aHeight: Integer): TJSONObject;
begin
  Result := TJSONObject.Create;
  AddInt(Result, 'width', aWidth);
  AddInt(Result, 'height', aHeight);
end;

function LayoutCheckPairKey(aFirst: TControl; aSecond: TControl): string;
var
  lFirst: NativeUInt;
  lSecond: NativeUInt;
begin
  lFirst := NativeUInt(aFirst);
  lSecond := NativeUInt(aSecond);
  if lFirst < lSecond then
  begin
    Result := UIntToStr(lFirst) + ':' + UIntToStr(lSecond);
  end else begin
    Result := UIntToStr(lSecond) + ':' + UIntToStr(lFirst);
  end;
end;

function LayoutCheckControlPath(const aParentPath: string; aControl: TControl; aIndex: Integer): string;
var
  lSegment: string;
begin
  if aControl.Name <> '' then
  begin
    lSegment := aControl.Name;
  end else begin
    lSegment := aControl.ClassName + '[' + IntToStr(aIndex) + ']';
  end;

  if aParentPath <> '' then
  begin
    Result := aParentPath + '.' + lSegment;
  end else begin
    Result := lSegment;
  end;
end;

function TryGetLayoutCheckTextControl(aControl: TControl; out aCaption: string; out aShowAccelChar: Boolean): Boolean;
begin
  Result := False;
  aCaption := '';
  aShowAccelChar := True;
  if aControl = nil then
  begin
    Exit;
  end;

  if aControl is TCustomLabel then
  begin
    if TAgentBridgeLabelAccess(aControl).WordWrap or TAgentBridgeLabelAccess(aControl).AutoSize then
    begin
      Exit;
    end;
    aCaption := TAgentBridgeControlAccess(aControl).Caption;
    aShowAccelChar := TAgentBridgeLabelAccess(aControl).ShowAccelChar;
    Exit(True);
  end;

  if aControl is TCustomStaticText then
  begin
    aCaption := TAgentBridgeControlAccess(aControl).Caption;
    aShowAccelChar := TAgentBridgeStaticTextAccess(aControl).ShowAccelChar;
    Exit(True);
  end;

  if (aControl is TCustomButton) or (aControl is TSpeedButton) or (aControl is TCustomCheckBox) or
    (aControl is TRadioButton) then
  begin
    aCaption := TAgentBridgeControlAccess(aControl).Caption;
    Exit(True);
  end;
end;

function MeasureLayoutTextExtent(aBitmap: TBitmap; aFont: TFont; const aText: string;
  aShowAccelChar: Boolean): TSize;
var
  lDc: HDC;
  lFlags: UINT;
  lOldFont: HGDIOBJ;
  lRect: TRect;
begin
  Result := TSize.Create(0, 0);
  if (aBitmap = nil) or (aFont = nil) or (aText = '') then
  begin
    Exit;
  end;

  aBitmap.Canvas.Font.PixelsPerInch := aFont.PixelsPerInch;
  aBitmap.Canvas.Font.Assign(aFont);
  aBitmap.Canvas.Font.Height := aFont.Height;
  lRect := Rect(0, 0, 0, 0);
  lFlags := DT_CALCRECT;
  if not aShowAccelChar then
  begin
    lFlags := lFlags or DT_NOPREFIX;
  end;
  lDc := aBitmap.Canvas.Handle;
  lOldFont := SelectObject(lDc, aBitmap.Canvas.Font.Handle);
  try
    DrawText(lDc, PChar(aText), Length(aText), lRect, lFlags);
  finally
    SelectObject(lDc, lOldFont);
  end;
  Result := TSize.Create(lRect.Width, lRect.Height);
end;

function CreateLayoutFindingJson(const aKind: string; aForm: TCustomForm; aControl: TControl; const aPath: string;
  aPpi: Integer; const aRect: TRect; const aMeasured: TSize; const aAvailable: TSize): TJSONObject;
begin
  Result := TJSONObject.Create;
  try
    Result.AddPair('kind', aKind);
    Result.AddPair('form', aForm.Name);
    Result.AddPair('control', aControl.Name);
    Result.AddPair('path', aPath);
    Result.AddPair('className', aControl.ClassName);
    AddInt(Result, 'ppi', aPpi);
    Result.AddPair('rect', RectJson(aRect));
    Result.AddPair('measured', LayoutCheckSizeJson(aMeasured.cx, aMeasured.cy));
    Result.AddPair('available', LayoutCheckSizeJson(aAvailable.cx, aAvailable.cy));
  except
    Result.Free;
    raise;
  end;
end;

function ParseLayoutCheckPpis(aRequest: TJSONObject; out aPpis: TArray<Integer>; out aError: string): Boolean;
var
  i: Integer;
  j: Integer;
  lArray: TJSONArray;
  lDuplicate: Boolean;
  lItem: TJSONValue;
  lPpi: Integer;
  lPpisValue: TJSONValue;
  lResultList: TList<Integer>;
begin
  Result := False;
  aPpis := nil;
  aError := '';

  lPpisValue := aRequest.GetValue('ppis');
  if lPpisValue = nil then
  begin
    aPpis := [144, 192];
    Exit(True);
  end;

  if not (lPpisValue is TJSONArray) then
  begin
    aError := 'ppis must be a JSON array of integers in the range 96..480.';
    Exit;
  end;

  lArray := lPpisValue as TJSONArray;
  lResultList := TList<Integer>.Create;
  try
    for i := 0 to Pred(lArray.Count) do
    begin
      lItem := lArray.Items[i];
      if not (lItem is TJSONNumber) or (not TryStrToInt(lItem.Value, lPpi)) then
      begin
        aError := 'Each entry in ppis must be an integer in the range 96..480.';
        Exit;
      end;
      if (lPpi < cLayoutCheckMinPpi) or (lPpi > cLayoutCheckMaxPpi) then
      begin
        aError := Format('Requested PPI %d is outside the allowed range %d..%d.',
          [lPpi, cLayoutCheckMinPpi, cLayoutCheckMaxPpi]);
        Exit;
      end;

      lDuplicate := False;
      for j := 0 to Pred(lResultList.Count) do
      begin
        if lResultList[j] = lPpi then
        begin
          lDuplicate := True;
          Break;
        end;
      end;
      if not lDuplicate then
      begin
        lResultList.Add(lPpi);
      end;
    end;

    aPpis := lResultList.ToArray;
    Result := True;
  finally
    lResultList.Free;
  end;
end;

function CaptureLayoutFormSnapshot(aForm: TCustomForm): TLayoutCheckFormSnapshot;
begin
  Result := Default(TLayoutCheckFormSnapshot);
  Result.Bounds := aForm.BoundsRect;
  Result.FontHeight := aForm.Font.Height;
  Result.Margins := Rect(aForm.Margins.Left, aForm.Margins.Top, aForm.Margins.Right, aForm.Margins.Bottom);
  Result.Padding := Rect(aForm.Padding.Left, aForm.Padding.Top, aForm.Padding.Right, aForm.Padding.Bottom);
  Result.ConstraintsMinWidth := aForm.Constraints.MinWidth;
  Result.ConstraintsMinHeight := aForm.Constraints.MinHeight;
  Result.ConstraintsMaxWidth := aForm.Constraints.MaxWidth;
  Result.ConstraintsMaxHeight := aForm.Constraints.MaxHeight;
  Result.ScaleFactor := aForm.ScaleFactor;
end;

procedure CaptureLayoutControlSnapshots(aParent: TWinControl; const aParentPath: string;
  aSnapshots: TList<TLayoutCheckControlSnapshot>);
var
  k: Integer;
  lChild: TControl;
  lChildPath: string;
  lEntry: TLayoutCheckControlSnapshot;
  lToolBar: TToolBar;
  lWinChild: TWinControl;
begin
  for k := 0 to Pred(aParent.ControlCount) do
  begin
    lChild := aParent.Controls[k];
    lChildPath := LayoutCheckControlPath(aParentPath, lChild, k);
    lEntry := Default(TLayoutCheckControlSnapshot);
    lEntry.Control := lChild;
    lEntry.Path := lChildPath;
    lEntry.Bounds := lChild.BoundsRect;
    lEntry.Margins := Rect(lChild.Margins.Left, lChild.Margins.Top, lChild.Margins.Right, lChild.Margins.Bottom);
    lEntry.HasOwnFont := not TAgentBridgeControlAccess(lChild).ParentFont;
    if lEntry.HasOwnFont then
    begin
      lEntry.FontHeight := TAgentBridgeControlAccess(lChild).Font.Height;
    end;
    if lChild is TWinControl then
    begin
      lWinChild := TWinControl(lChild);
      lEntry.HasPadding := True;
      lEntry.Padding := Rect(lWinChild.Padding.Left, lWinChild.Padding.Top, lWinChild.Padding.Right,
        lWinChild.Padding.Bottom);
    end;
    if lChild is TToolBar then
    begin
      lToolBar := TToolBar(lChild);
      lEntry.IsToolBar := True;
      lEntry.ButtonWidth := lToolBar.ButtonWidth;
      lEntry.ButtonHeight := lToolBar.ButtonHeight;
    end;
    aSnapshots.Add(lEntry);
    if lChild is TWinControl then
    begin
      CaptureLayoutControlSnapshots(TWinControl(lChild), lChildPath, aSnapshots);
    end;
  end;
end;

function HasLayoutSnapshotDrift(aForm: TCustomForm; const aFormSnapshot: TLayoutCheckFormSnapshot;
  aSnapshots: TList<TLayoutCheckControlSnapshot>): Boolean;
var
  k: Integer;
  lRect: TRect;
  lSnapshot: TLayoutCheckControlSnapshot;
  lToolBar: TToolBar;
  lWinChild: TWinControl;
begin
  if (aForm.BoundsRect <> aFormSnapshot.Bounds) or (aForm.Font.Height <> aFormSnapshot.FontHeight) or
    (aForm.Constraints.MinWidth <> aFormSnapshot.ConstraintsMinWidth) or
    (aForm.Constraints.MinHeight <> aFormSnapshot.ConstraintsMinHeight) or
    (aForm.Constraints.MaxWidth <> aFormSnapshot.ConstraintsMaxWidth) or
    (aForm.Constraints.MaxHeight <> aFormSnapshot.ConstraintsMaxHeight) or
    (Abs(aForm.ScaleFactor - aFormSnapshot.ScaleFactor) > 1e-6) then
  begin
    Exit(True);
  end;
  lRect := Rect(aForm.Margins.Left, aForm.Margins.Top, aForm.Margins.Right, aForm.Margins.Bottom);
  if lRect <> aFormSnapshot.Margins then
  begin
    Exit(True);
  end;
  lRect := Rect(aForm.Padding.Left, aForm.Padding.Top, aForm.Padding.Right, aForm.Padding.Bottom);
  if lRect <> aFormSnapshot.Padding then
  begin
    Exit(True);
  end;

  for k := 0 to Pred(aSnapshots.Count) do
  begin
    lSnapshot := aSnapshots[k];
    if csDestroying in lSnapshot.Control.ComponentState then
    begin
      Continue;
    end;
    if lSnapshot.Control.BoundsRect <> lSnapshot.Bounds then
    begin
      Exit(True);
    end;
    if lSnapshot.HasOwnFont and (TAgentBridgeControlAccess(lSnapshot.Control).Font.Height <> lSnapshot.FontHeight) then
    begin
      Exit(True);
    end;
    lRect := Rect(lSnapshot.Control.Margins.Left, lSnapshot.Control.Margins.Top, lSnapshot.Control.Margins.Right,
      lSnapshot.Control.Margins.Bottom);
    if lRect <> lSnapshot.Margins then
    begin
      Exit(True);
    end;
    if lSnapshot.HasPadding and (lSnapshot.Control is TWinControl) then
    begin
      lWinChild := TWinControl(lSnapshot.Control);
      lRect := Rect(lWinChild.Padding.Left, lWinChild.Padding.Top, lWinChild.Padding.Right, lWinChild.Padding.Bottom);
      if lRect <> lSnapshot.Padding then
      begin
        Exit(True);
      end;
    end;
    if lSnapshot.IsToolBar and (lSnapshot.Control is TToolBar) then
    begin
      lToolBar := TToolBar(lSnapshot.Control);
      if (lToolBar.ButtonWidth <> lSnapshot.ButtonWidth) or (lToolBar.ButtonHeight <> lSnapshot.ButtonHeight) then
      begin
        Exit(True);
      end;
    end;
  end;

  Result := False;
end;

procedure RestoreLayoutFormState(aForm: TCustomForm; const aFormSnapshot: TLayoutCheckFormSnapshot);
var
  lRect: TRect;
begin
  lRect := Rect(aForm.Margins.Left, aForm.Margins.Top, aForm.Margins.Right, aForm.Margins.Bottom);
  if lRect <> aFormSnapshot.Margins then
  begin
    aForm.Margins.SetBounds(aFormSnapshot.Margins.Left, aFormSnapshot.Margins.Top, aFormSnapshot.Margins.Right,
      aFormSnapshot.Margins.Bottom);
  end;
  lRect := Rect(aForm.Padding.Left, aForm.Padding.Top, aForm.Padding.Right, aForm.Padding.Bottom);
  if lRect <> aFormSnapshot.Padding then
  begin
    aForm.Padding.SetBounds(aFormSnapshot.Padding.Left, aFormSnapshot.Padding.Top, aFormSnapshot.Padding.Right,
      aFormSnapshot.Padding.Bottom);
  end;
  if (aForm.Constraints.MinWidth <> aFormSnapshot.ConstraintsMinWidth) or
    (aForm.Constraints.MinHeight <> aFormSnapshot.ConstraintsMinHeight) or
    (aForm.Constraints.MaxWidth <> aFormSnapshot.ConstraintsMaxWidth) or
    (aForm.Constraints.MaxHeight <> aFormSnapshot.ConstraintsMaxHeight) then
  begin
    aForm.Constraints.MinWidth := 0;
    aForm.Constraints.MinHeight := 0;
    aForm.Constraints.MaxWidth := aFormSnapshot.ConstraintsMaxWidth;
    aForm.Constraints.MaxHeight := aFormSnapshot.ConstraintsMaxHeight;
    aForm.Constraints.MinWidth := aFormSnapshot.ConstraintsMinWidth;
    aForm.Constraints.MinHeight := aFormSnapshot.ConstraintsMinHeight;
  end;
  if Abs(aForm.ScaleFactor - aFormSnapshot.ScaleFactor) > 1e-6 then
  begin
    TAgentBridgeControlAccess(aForm).FScaleFactor := aFormSnapshot.ScaleFactor;
  end;
  if aForm.Font.Height <> aFormSnapshot.FontHeight then
  begin
    aForm.Font.Height := aFormSnapshot.FontHeight;
  end;
  if aForm.BoundsRect <> aFormSnapshot.Bounds then
  begin
    aForm.BoundsRect := aFormSnapshot.Bounds;
  end;
end;

procedure RestoreLayoutSnapshot(aForm: TCustomForm; const aFormSnapshot: TLayoutCheckFormSnapshot;
  aSnapshots: TList<TLayoutCheckControlSnapshot>);
var
  k: Integer;
  lDisabledContainers: TList<TWinControl>;
  lRect: TRect;
  lSnapshot: TLayoutCheckControlSnapshot;
  lToolBar: TToolBar;
  lWinChild: TWinControl;
begin
  lDisabledContainers := TList<TWinControl>.Create;
  try
    aForm.DisableAlign;
    lDisabledContainers.Add(aForm);
    for k := 0 to Pred(aSnapshots.Count) do
    begin
      lSnapshot := aSnapshots[k];
      if (not (csDestroying in lSnapshot.Control.ComponentState)) and (lSnapshot.Control is TWinControl) then
      begin
        lWinChild := TWinControl(lSnapshot.Control);
        lWinChild.DisableAlign;
        lDisabledContainers.Add(lWinChild);
      end;
    end;

    try
      RestoreLayoutFormState(aForm, aFormSnapshot);

      for k := 0 to Pred(aSnapshots.Count) do
      begin
        lSnapshot := aSnapshots[k];
        if csDestroying in lSnapshot.Control.ComponentState then
        begin
          Continue;
        end;

        lRect := Rect(lSnapshot.Control.Margins.Left, lSnapshot.Control.Margins.Top, lSnapshot.Control.Margins.Right,
          lSnapshot.Control.Margins.Bottom);
        if lRect <> lSnapshot.Margins then
        begin
          lSnapshot.Control.Margins.SetBounds(lSnapshot.Margins.Left, lSnapshot.Margins.Top, lSnapshot.Margins.Right,
            lSnapshot.Margins.Bottom);
        end;

        if lSnapshot.HasPadding and (lSnapshot.Control is TWinControl) then
        begin
          lWinChild := TWinControl(lSnapshot.Control);
          lRect := Rect(lWinChild.Padding.Left, lWinChild.Padding.Top, lWinChild.Padding.Right,
            lWinChild.Padding.Bottom);
          if lRect <> lSnapshot.Padding then
          begin
            lWinChild.Padding.SetBounds(lSnapshot.Padding.Left, lSnapshot.Padding.Top, lSnapshot.Padding.Right,
              lSnapshot.Padding.Bottom);
          end;
        end;

        if lSnapshot.IsToolBar and (lSnapshot.Control is TToolBar) then
        begin
          lToolBar := TToolBar(lSnapshot.Control);
          if lToolBar.ButtonWidth <> lSnapshot.ButtonWidth then
          begin
            lToolBar.ButtonWidth := lSnapshot.ButtonWidth;
          end;
          if lToolBar.ButtonHeight <> lSnapshot.ButtonHeight then
          begin
            lToolBar.ButtonHeight := lSnapshot.ButtonHeight;
          end;
        end;

        if lSnapshot.HasOwnFont and
          (TAgentBridgeControlAccess(lSnapshot.Control).Font.Height <> lSnapshot.FontHeight) then
        begin
          TAgentBridgeControlAccess(lSnapshot.Control).Font.Height := lSnapshot.FontHeight;
        end;

        if lSnapshot.Control.BoundsRect <> lSnapshot.Bounds then
        begin
          lSnapshot.Control.BoundsRect := lSnapshot.Bounds;
        end;
      end;
    finally
      for k := Pred(lDisabledContainers.Count) downto 0 do
      begin
        lDisabledContainers[k].EnableAlign;
      end;
    end;
  finally
    lDisabledContainers.Free;
  end;
end;


procedure CheckLayoutContainer(aForm: TCustomForm; aParent: TWinControl;
  const aParentPath: string; aPpi: Integer; aIsBaseline: Boolean; aBitmap: TBitmap;
  aBaselineOverlaps: THashSet<string>; aFindings: TJSONArray);
var
  k: Integer;
  m: Integer;
  lAvailable: TSize;
  lCaption: string;
  lChild: TControl;
  lChildPath: string;
  lChildRect: TRect;
  lExtent: TSize;
  lFinding: TJSONObject;
  lIntersect: TRect;
  lOther: TControl;
  lOtherPath: string;
  lOtherRect: TRect;
  lPairKey: string;
  lParentClient: TRect;
  lScrollEdge: Integer;
  lScrollParent: TScrollingWinControl;
  lShowAccelChar: Boolean;
  lVisibleChildren: TList<TControl>;
  lVisiblePaths: TList<string>;
begin
  lParentClient := Rect(0, 0, aParent.ClientWidth, aParent.ClientHeight);
  if aParent is TScrollingWinControl then
  begin
    lScrollParent := TScrollingWinControl(aParent);
    if lScrollParent.HorzScrollBar.Visible and
      ((lScrollParent.HorzScrollBar.Range > 0) or (lScrollParent.HorzScrollBar.Position > 0)) then
    begin
      lParentClient.Left := -lScrollParent.HorzScrollBar.Position;
      lScrollEdge := lScrollParent.HorzScrollBar.Range - lScrollParent.HorzScrollBar.Position;
      if lScrollEdge > lParentClient.Right then
      begin
        lParentClient.Right := lScrollEdge;
      end;
    end;
    if lScrollParent.VertScrollBar.Visible and
      ((lScrollParent.VertScrollBar.Range > 0) or (lScrollParent.VertScrollBar.Position > 0)) then
    begin
      lParentClient.Top := -lScrollParent.VertScrollBar.Position;
      lScrollEdge := lScrollParent.VertScrollBar.Range - lScrollParent.VertScrollBar.Position;
      if lScrollEdge > lParentClient.Bottom then
      begin
        lParentClient.Bottom := lScrollEdge;
      end;
    end;
  end;
  lVisibleChildren := TList<TControl>.Create;
  lVisiblePaths := TList<string>.Create;
  try
    for k := 0 to Pred(aParent.ControlCount) do
    begin
      lChild := aParent.Controls[k];
      if not ControlIsVisibleChildInActivePage(lChild) then
      begin
        Continue;
      end;

      lChildPath := LayoutCheckControlPath(aParentPath, lChild, k);
      lChildRect := lChild.BoundsRect;
      lVisibleChildren.Add(lChild);
      lVisiblePaths.Add(lChildPath);

      if (lChildRect.Left < lParentClient.Left) or (lChildRect.Top < lParentClient.Top) or
        (lChildRect.Right > lParentClient.Right) or (lChildRect.Bottom > lParentClient.Bottom) then
      begin
        lFinding := CreateLayoutFindingJson('OUTSIDE', aForm, lChild, lChildPath, aPpi, lChildRect,
          TSize.Create(lChildRect.Width, lChildRect.Height),
          TSize.Create(lParentClient.Width, lParentClient.Height));
        aFindings.AddElement(lFinding);
        lFinding.AddPair('parentControl', aParent.Name);
        lFinding.AddPair('parentRect', RectJson(lParentClient));
      end;

      if TryGetLayoutCheckTextControl(lChild, lCaption, lShowAccelChar) and (lCaption <> '') then
      begin
        lExtent := MeasureLayoutTextExtent(aBitmap, TAgentBridgeControlAccess(lChild).Font, lCaption,
          lShowAccelChar);
        lAvailable := TSize.Create(lChild.ClientWidth, lChild.ClientHeight);
        if lExtent.cx > lAvailable.cx then
        begin
          lFinding := CreateLayoutFindingJson('TEXT_WIDE', aForm, lChild, lChildPath, aPpi, lChildRect,
            lExtent, lAvailable);
          aFindings.AddElement(lFinding);
        end;
        if lExtent.cy > lAvailable.cy then
        begin
          lFinding := CreateLayoutFindingJson('TEXT_TALL', aForm, lChild, lChildPath, aPpi, lChildRect,
            lExtent, lAvailable);
          aFindings.AddElement(lFinding);
        end;
      end;

      if (lChild is TWinControl) and (TWinControl(lChild).ControlCount > 0) then
      begin
        CheckLayoutContainer(aForm, TWinControl(lChild), lChildPath, aPpi, aIsBaseline, aBitmap,
          aBaselineOverlaps, aFindings);
      end;
    end;

    for k := 0 to Pred(lVisibleChildren.Count) do
    begin
      lChild := lVisibleChildren[k];
      lChildRect := lChild.BoundsRect;
      for m := k + 1 to Pred(lVisibleChildren.Count) do
      begin
        lOther := lVisibleChildren[m];
        lOtherRect := lOther.BoundsRect;
        if IntersectRect(lIntersect, lChildRect, lOtherRect) then
        begin
          lPairKey := LayoutCheckPairKey(lChild, lOther);
          if aIsBaseline then
          begin
            aBaselineOverlaps.Add(lPairKey);
          end else if not aBaselineOverlaps.Contains(lPairKey) then
          begin
            lChildPath := lVisiblePaths[k];
            lOtherPath := lVisiblePaths[m];
            lFinding := CreateLayoutFindingJson('OVERLAP', aForm, lChild, lChildPath, aPpi, lChildRect,
              TSize.Create(lIntersect.Width, lIntersect.Height),
              TSize.Create(lChildRect.Width, lChildRect.Height));
            aFindings.AddElement(lFinding);
            lFinding.AddPair('otherControl', lOther.Name);
            lFinding.AddPair('otherPath', lOtherPath);
            lFinding.AddPair('otherClassName', lOther.ClassName);
            lFinding.AddPair('otherRect', RectJson(lOtherRect));
            lFinding.AddPair('intersectionRect', RectJson(lIntersect));
          end;
        end;
      end;
    end;
  finally
    lVisiblePaths.Free;
    lVisibleChildren.Free;
  end;
end;

function RunFormLayoutCheck(aForms: TList<TCustomForm>; const aPpis: TArray<Integer>;
  aMutationEnabled: Boolean; out aMutated: Boolean): TJSONObject;
var
  i: Integer;
  j: Integer;
  lAnyRestoreIncomplete: Boolean;
  lAttemptedPpi: Integer;
  lBaselineOverlaps: THashSet<string>;
  lBitmap: TBitmap;
  lCheckedPpis: TJSONArray;
  lControlDrift: TJSONObject;
  lControlDrifts: TJSONArray;
  lControlSnapshots: TList<TLayoutCheckControlSnapshot>;
  lCtrlBounds: TRect;
  lCtrlDriftFontHeight: Integer;
  lCtrlDriftHeight: Integer;
  lCtrlDriftLeft: Integer;
  lCtrlDriftTop: Integer;
  lCtrlDriftWidth: Integer;
  lDrift: TJSONObject;
  lDrifted: Boolean;
  lDriftFontHeight: Integer;
  lDriftHeight: Integer;
  lDriftLeft: Integer;
  lDriftPpi: Integer;
  lDriftTop: Integer;
  lDriftWidth: Integer;
  lFindings: TJSONArray;
  lFirstScaleError: string;
  lForm: TCustomForm;
  lFormEntry: TJSONObject;
  lFormPath: string;
  lFormsJson: TJSONArray;
  lNeedsMutation: Boolean;
  lOriginalBounds: TRect;
  lOriginalFormFontHeight: Integer;
  lOriginalFormSnapshot: TLayoutCheckFormSnapshot;
  lOriginalPpi: Integer;
  lPpi: Integer;
  lRestoreIncomplete: Boolean;
  lRestoredBounds: TRect;
  lRestoredPpi: Integer;
  lResponse: TJSONObject;
  lScaleError: string;
  lScaleSucceeded: Boolean;
  lSnapshot: TLayoutCheckControlSnapshot;
begin
    aMutated := False;
    lNeedsMutation := False;
    for i := 0 to Pred(aForms.Count) do
    begin
      lForm := aForms[i];
      lOriginalPpi := lForm.PixelsPerInch;
      for j := 0 to High(aPpis) do
      begin
        if aPpis[j] <> lOriginalPpi then
        begin
          lNeedsMutation := True;
          Break;
        end;
      end;
      if lNeedsMutation then
      begin
        Break;
      end;
    end;

    if lNeedsMutation and (not aMutationEnabled) then
    begin
      Exit(FailureJson('mutation_disabled',
        'Bridge mutations are disabled. Only current-PPI layout checks are allowed.'));
    end;

    lAnyRestoreIncomplete := False;
    lFirstScaleError := '';
    lResponse := nil;
    lFormsJson := nil;
    lBitmap := nil;
    lFindings := TJSONArray.Create;
    try
      lFormsJson := TJSONArray.Create;
      lBitmap := TBitmap.Create;
      lBitmap.SetSize(1, 1);
      for i := 0 to Pred(aForms.Count) do
      begin
        lForm := aForms[i];
        lOriginalPpi := lForm.PixelsPerInch;
        lOriginalFormSnapshot := CaptureLayoutFormSnapshot(lForm);
        lOriginalBounds := lOriginalFormSnapshot.Bounds;
        lOriginalFormFontHeight := lOriginalFormSnapshot.FontHeight;
        lFormPath := lForm.Name;
        if lFormPath = '' then
        begin
          lFormPath := lForm.ClassName;
        end;

        lRestoreIncomplete := False;
        lScaleError := '';
        lControlDrifts := nil;
        lDrift := nil;
        lFormEntry := nil;
        lCheckedPpis := nil;
        lControlSnapshots := nil;
        try
          lCheckedPpis := TJSONArray.Create;
          lControlSnapshots := TList<TLayoutCheckControlSnapshot>.Create;
          CaptureLayoutControlSnapshots(lForm, lFormPath, lControlSnapshots);
          lCheckedPpis.Add(lOriginalPpi);
          lBaselineOverlaps := THashSet<string>.Create(TStringComparer.Ordinal);
          try
            CheckLayoutContainer(lForm, lForm, lFormPath, lOriginalPpi, True, lBitmap, lBaselineOverlaps,
              lFindings);

            for j := 0 to High(aPpis) do
            begin
              lPpi := aPpis[j];
              if lPpi = lOriginalPpi then
              begin
                Continue;
              end;

              lAttemptedPpi := lPpi;
              lScaleSucceeded := False;
              try
                try
                  lForm.ScaleForPPI(lPpi);
                  lForm.Realign;
                  lScaleSucceeded := True;
                  lCheckedPpis.Add(lPpi);
                  CheckLayoutContainer(lForm, lForm, lFormPath, lPpi, False, lBitmap, lBaselineOverlaps,
                    lFindings);
                except
                  on lEx: Exception do
                  begin
                    lScaleError := lEx.ClassName + ': ' + lEx.Message;
                  end;
                end;
              finally
                if (lForm.PixelsPerInch <> lOriginalPpi) or (lAttemptedPpi <> lOriginalPpi) then
                begin
                  try
                    if lForm.PixelsPerInch <> lOriginalPpi then
                    begin
                      lForm.ScaleForPPI(lOriginalPpi);
                      lForm.Realign;
                      if HasLayoutSnapshotDrift(lForm, lOriginalFormSnapshot, lControlSnapshots) then
                      begin
                        RestoreLayoutSnapshot(lForm, lOriginalFormSnapshot, lControlSnapshots);
                      end;
                    end else if not lScaleSucceeded then
                    begin
                      // ScaleForPPI raised before updating FPixelsPerInch; child controls and bounds
                      // may already be partially scaled, so unwind what VCL allows and flag restoreIncomplete.
                      TAgentBridgeWinControlAccess(lForm).ScaleControlsForDpi(lOriginalPpi);
                      RestoreLayoutFormState(lForm, lOriginalFormSnapshot);
                      lForm.Realign;
                      lRestoreIncomplete := True;
                    end;
                  except
                    on lRestoreEx: Exception do
                    begin
                      lRestoreIncomplete := True;
                      if lScaleError <> '' then
                      begin
                        lScaleError := lScaleError + '; restore failed: ' + lRestoreEx.ClassName + ': ' +
                          lRestoreEx.Message;
                      end else begin
                        lScaleError := 'Restore failed: ' + lRestoreEx.ClassName + ': ' + lRestoreEx.Message;
                      end;
                    end;
                  end;
                end;
              end;

              if lForm.PixelsPerInch <> lOriginalPpi then
              begin
                lRestoreIncomplete := True;
              end;
              if lScaleError <> '' then
              begin
                Break;
              end;
            end;
          finally
            lBaselineOverlaps.Free;
          end;

          if lRestoreIncomplete then
          begin
            lAnyRestoreIncomplete := True;
          end;
          if (lScaleError <> '') and (lFirstScaleError = '') then
          begin
            lFirstScaleError := lScaleError;
          end;

          lRestoredPpi := lForm.PixelsPerInch;
          lRestoredBounds := lForm.BoundsRect;
          lDriftLeft := lRestoredBounds.Left - lOriginalBounds.Left;
          lDriftTop := lRestoredBounds.Top - lOriginalBounds.Top;
          lDriftWidth := lRestoredBounds.Width - lOriginalBounds.Width;
          lDriftHeight := lRestoredBounds.Height - lOriginalBounds.Height;
          lDriftPpi := lRestoredPpi - lOriginalPpi;
          lDriftFontHeight := lForm.Font.Height - lOriginalFormFontHeight;

          lControlDrifts := TJSONArray.Create;
          for j := 0 to Pred(lControlSnapshots.Count) do
          begin
            lSnapshot := lControlSnapshots[j];
            if csDestroying in lSnapshot.Control.ComponentState then
            begin
              Continue;
            end;
            lCtrlBounds := lSnapshot.Control.BoundsRect;
            lCtrlDriftLeft := lCtrlBounds.Left - lSnapshot.Bounds.Left;
            lCtrlDriftTop := lCtrlBounds.Top - lSnapshot.Bounds.Top;
            lCtrlDriftWidth := lCtrlBounds.Width - lSnapshot.Bounds.Width;
            lCtrlDriftHeight := lCtrlBounds.Height - lSnapshot.Bounds.Height;
            lCtrlDriftFontHeight := 0;
            if lSnapshot.HasOwnFont then
            begin
              lCtrlDriftFontHeight := TAgentBridgeControlAccess(lSnapshot.Control).Font.Height - lSnapshot.FontHeight;
            end;
            if (lCtrlDriftLeft <> 0) or (lCtrlDriftTop <> 0) or (lCtrlDriftWidth <> 0) or
              (lCtrlDriftHeight <> 0) or (lCtrlDriftFontHeight <> 0) then
            begin
              lControlDrift := TJSONObject.Create;
              lControlDrifts.AddElement(lControlDrift);
              lControlDrift.AddPair('control', lSnapshot.Control.Name);
              lControlDrift.AddPair('path', lSnapshot.Path);
              lControlDrift.AddPair('className', lSnapshot.Control.ClassName);
              AddInt(lControlDrift, 'left', lCtrlDriftLeft);
              AddInt(lControlDrift, 'top', lCtrlDriftTop);
              AddInt(lControlDrift, 'width', lCtrlDriftWidth);
              AddInt(lControlDrift, 'height', lCtrlDriftHeight);
              AddInt(lControlDrift, 'fontHeight', lCtrlDriftFontHeight);
            end;
          end;

          lDrift := TJSONObject.Create;
          AddInt(lDrift, 'left', lDriftLeft);
          AddInt(lDrift, 'top', lDriftTop);
          AddInt(lDrift, 'width', lDriftWidth);
          AddInt(lDrift, 'height', lDriftHeight);
          AddInt(lDrift, 'ppi', lDriftPpi);
          AddInt(lDrift, 'fontHeight', lDriftFontHeight);
          AddInt(lDrift, 'controlDriftCount', lControlDrifts.Count);
          lDrifted := (lDriftPpi <> 0) or (lDriftLeft <> 0) or (lDriftTop <> 0) or (lDriftWidth <> 0) or
            (lDriftHeight <> 0) or (lDriftFontHeight <> 0) or (lControlDrifts.Count > 0);
          lDrift.AddPair('controls', lControlDrifts);
          lControlDrifts := nil;
          AddBool(lDrift, 'drifted', lDrifted);

          lFormEntry := TJSONObject.Create;
          lFormEntry.AddPair('formName', lForm.Name);
          lFormEntry.AddPair('className', lForm.ClassName);
          AddInt(lFormEntry, 'originalPpi', lOriginalPpi);
          AddInt(lFormEntry, 'restoredPpi', lRestoredPpi);
          lFormEntry.AddPair('checkedPpis', lCheckedPpis);
          lCheckedPpis := nil;
          lFormEntry.AddPair('originalBounds', RectJson(lOriginalBounds));
          lFormEntry.AddPair('restoredBounds', RectJson(lRestoredBounds));
          lFormEntry.AddPair('drift', lDrift);
          lDrift := nil;
          AddBool(lFormEntry, 'restoreIncomplete', lRestoreIncomplete);
          if lScaleError <> '' then
          begin
            lFormEntry.AddPair('error', lScaleError);
          end;
          lFormsJson.AddElement(lFormEntry);
          lFormEntry := nil;
        finally
          lFormEntry.Free;
          lDrift.Free;
          lControlDrifts.Free;
          lControlSnapshots.Free;
          lCheckedPpis.Free;
        end;
      end;

      aMutated := lNeedsMutation;
      if lNeedsMutation then
      begin
        lResponse := SuccessMutationJson('form.layoutCheck', 'vcl-scale-for-ppi', True);
      end else begin
        lResponse := SuccessCommandJson('form.layoutCheck');
        AddBool(lResponse, 'snapshotInvalidated', False);
        AddBool(lResponse, 'mayBlockSynchronously', False);
      end;
      AddBool(lResponse, 'mutated', lNeedsMutation);
      AddBool(lResponse, 'restoreIncomplete', lAnyRestoreIncomplete);
      if lFirstScaleError <> '' then
      begin
        lResponse.AddPair('error', lFirstScaleError);
      end;
      AddInt(lResponse, 'formCount', lFormsJson.Count);
      lResponse.AddPair('forms', lFormsJson);
      lFormsJson := nil;
      AddInt(lResponse, 'findingCount', lFindings.Count);
      lResponse.AddPair('findings', lFindings);
      lFindings := nil;
      Result := lResponse;
      lResponse := nil;
    finally
      lResponse.Free;
      lBitmap.Free;
      lFormsJson.Free;
      lFindings.Free;
    end;

end;

end.
