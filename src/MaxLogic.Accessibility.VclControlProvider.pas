unit MaxLogic.Accessibility.VclControlProvider;

interface

uses
  System.Classes, System.Generics.Collections, System.Types, System.TypInfo,
  Winapi.ActiveX, Winapi.Windows,
  Vcl.Buttons, Vcl.ComCtrls, Vcl.Controls,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.UIAutomationCore;

type
  IAccessibilityVclControlProviderInfo = interface
    ['{2A10CDB2-64DC-4553-A53C-A9F6345E6F74}']
    function Control: TControl;
  end;

  THitTestCandidates = record
    TabHeader: IRawElementProviderFragment;
    VisibleControl: IRawElementProviderFragment;
  end;

  TAccessibilityVclOwnedProvider = class(TAccessibilityProviderNode)
  protected
    procedure DetachReparentedChildren(aOwner: TControl);
  end;

  TAccessibilityVclControlProvider = class(TAccessibilityVclOwnedProvider, IAccessibilityVclControlProviderInfo,
    IInvokeProvider, IToggleProvider, IValueProvider, ISelectionItemProvider)
  private
    fControl: TControl;
    fHelpText: string;
    fLabeledByDirectAccess: IAccessibilityProviderDirectAccess;
    fLabeledByProvider: IRawElementProviderSimple;
    fLiveHelpText: Boolean;
    fLiveName: Boolean;
    fCheckStoredName: Boolean;
    fName: string;
    class function CheckBoxToggleState(aControl: TControl): ToggleState; static;
    class function ControlSupportsToggle(aControl: TControl): Boolean; static;
    function CurrentHelpText: string;
    function CurrentName: string;
    function TryGetLabeledByProperty(out aValue: OleVariant): Boolean;
    procedure UpdateScannerName(const aName: string);
    class function SpeedButtonSupportsToggle(aButton: TSpeedButton): Boolean; static;
    class function SupportsValue(aControl: TControl): Boolean; static;
    class function ToggleCheckBox(aControl: TControl): Boolean; static;
    function SelectCore: HResult;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetHitTestRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    procedure PrepareForOwnerDisconnect; override;
  public
    constructor Create(aControl: TControl; const aRuntimeId: array of Integer; aControlTypeId: Integer;
      const aName: string; const aHelpText: string; const aApi: IAccessibilityUiaApi);
    function AddToSelection: HResult; stdcall;
    function Control: TControl;
    procedure EnableNativeWindowHandlePublication;
    function Get_IsReadOnly(out aRetVal: BOOL): HResult; stdcall;
    function Get_IsSelected(out aRetVal: BOOL): HResult; stdcall;
    function Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_ToggleState(out aRetVal: ToggleState): HResult; stdcall;
    function Get_Value(out aRetVal: WideString): HResult; stdcall;
    function Invoke: HResult; stdcall;
    function RemoveFromSelection: HResult; stdcall;
    function Select: HResult; stdcall;
    procedure SetLabeledByProvider(const aProvider: IRawElementProviderSimple);
    function SetValue(aValue: PWideChar): HResult; stdcall;
    procedure SyncScannerName(const aName: string);
    function Toggle: HResult; stdcall;
    function TryGetValueText(out aValue: string): Boolean; override;
    function UpdateLabeledByProvider(const aProvider: IRawElementProviderSimple;
      out aOldProvider: IRawElementProviderSimple): Boolean;
  end;

function ControlHasDirectCaption(aControl: TControl): Boolean;
function ControlHasDirectText(aControl: TControl): Boolean;
function TryReadDirectObjectProperty(aObject: TObject; const aPropertyName: string; out aValue: TObject): Boolean;
function TryReadDirectStringProperty(aObject: TObject; const aPropertyName: string; out aValue: string): Boolean;
function LookupRttiProperty(aObject: TObject; const aPropertyName: string): PPropInfo;
function ReadObjectProperty(aObject: TObject; const aPropertyName: string): TObject;
function ReadStringProperty(aObject: TObject; const aPropertyName: string): string;
function ReadBooleanProperty(aObject: TObject; const aPropertyName: string): Boolean;
function WriteBooleanProperty(aObject: TObject; const aPropertyName: string; aValue: Boolean): Boolean;
function ReadOrdinalProperty(aObject: TObject; const aPropertyName: string; out aValue: Integer): Boolean;
function WriteStringProperty(aObject: TObject; const aPropertyName: string; const aValue: string): Boolean;
function WriteOrdinalProperty(aObject: TObject; const aPropertyName: string; aValue: Integer): Boolean;
function TabSheetHeaderIsVisible(aTabSheet: TTabSheet): Boolean;
function ControlTypeFor(aControl: TControl): Integer;
function ShouldPublishNativeWindowHandle(aControl: TControl): Boolean;
function IsVisibleCellRect(const aCellRect: TRect): Boolean;
function UiaRectContainsPoint(const aRect: UiaRect; aX: Double; aY: Double): Boolean;
function TryGetControlBoundingRectangle(aControl: TControl; out aValue: UiaRect;
  aClipToAncestors: Boolean = False): Boolean;
function TryProviderDirectChildAt(const aFragment: IRawElementProviderFragment; aIndex: Integer;
  out aChild: IRawElementProviderFragment): Boolean;
function TryProviderDirectChildCount(const aFragment: IRawElementProviderFragment; out aCount: Integer): Boolean;
procedure FindHitTestCandidatesFromPoint(const aFragment: IRawElementProviderFragment; aX: Double; aY: Double;
  const aScreenPoint: TPoint; var aCandidates: THitTestCandidates);
procedure ResetVclAdapterRttiPropertyCache;
function CreateStatusBarProvider(aStatusBar: TCustomStatusBar; const aRuntimeId: array of Integer;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
function StatusBarAccessibleText(aStatusBar: TCustomStatusBar): string;

implementation

uses
  System.Actions, System.Math, System.SysUtils, System.Variants,
  Winapi.CommCtrl, Winapi.Messages,
  Vcl.ActnList, Vcl.CheckLst, Vcl.ExtCtrls, Vcl.Forms, Vcl.Grids, Vcl.Menus, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclHelpers, MaxLogic.Accessibility.VclInvokeDispatch;

type
  TAccessibilityVclCheckBoxAccess = class(TCustomCheckBox);
  TAccessibilityVclCheckListAccess = class(TCustomCheckListBox);
  TAccessibilityVclControlAccess = class(TControl);
  TAccessibilityVclLabelAccess = class(TCustomLabel);
  TAccessibilityVclStaticTextAccess = class(TCustomStaticText);

  TAccessibilityStatusBarProvider = class(TAccessibilityVclOwnedProvider, IAccessibilityVclControlProviderInfo)
  private
    fHelpText: string;
    fLiveHelpText: Boolean;
    fStatusBar: TCustomStatusBar;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    procedure PrepareForOwnerDisconnect; override;
  public
    constructor Create(aStatusBar: TCustomStatusBar; const aRuntimeId: array of Integer; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    function Control: TControl;
  end;
  TAccessibilityVclWinControlAccess = class(TWinControl);

  TVclAdapterRttiPropertyCache = class
  private
    fPropsByClass: TObjectDictionary<NativeUInt, TDictionary<string, PPropInfo>>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Lookup(aObject: TObject; const aPropertyName: string): PPropInfo;
  end;

var
  gVclAdapterRttiPropertyCache: TVclAdapterRttiPropertyCache;

procedure ResetVclAdapterRttiPropertyCache;
begin
  if gVclAdapterRttiPropertyCache <> nil then
  begin
    gVclAdapterRttiPropertyCache.Clear;
  end;
end;

function ControlHasDirectCaption(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomForm) or (aControl is TCustomLabel) or (aControl is TStaticText) or
    (aControl is TCustomButton) or (aControl is TCustomCheckBox) or (aControl is TRadioButton) or
    (aControl is TCustomGroupBox) or (aControl is TCustomPanel) or (aControl is TTabSheet) or
    (aControl is TSpeedButton) or (aControl is TToolButton);
end;

function ControlHasDirectText(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomEdit) or (aControl is TCustomMemo) or (aControl is TCustomComboBox);
end;

function TryReadDirectObjectProperty(aObject: TObject; const aPropertyName: string; out aValue: TObject): Boolean;
begin
  Result := False;
  aValue := nil;
  if (aPropertyName = 'Action') and (aObject is TControl) then
  begin
    aValue := TAccessibilityVclControlAccess(aObject).Action;
    Exit(True);
  end;
end;

function TryReadDirectStringProperty(aObject: TObject; const aPropertyName: string; out aValue: string): Boolean;
var
  lControl: TControl;
begin
  Result := False;
  aValue := '';
  if not (aObject is TControl) then
  begin
    Exit;
  end;

  lControl := TControl(aObject); //PALOFF STWA6 guarded by is TControl
  if (aPropertyName = 'Caption') and ControlHasDirectCaption(lControl) then
  begin
    aValue := TAccessibilityText.Clean(TAccessibilityVclControlAccess(lControl).Caption);
    Exit(True);
  end;

  if (aPropertyName = 'Text') and
    ((lControl is TCustomEdit) or (lControl is TCustomMemo) or (lControl is TCustomComboBox)) then
  begin
    aValue := TAccessibilityText.Clean(TAccessibilityVclControlAccess(lControl).Text);
    Exit(True);
  end;

  if aPropertyName = 'Hint' then
  begin
    aValue := TAccessibilityText.Clean(lControl.Hint);
    Exit(True);
  end;

  if aPropertyName = 'TextHint' then
  begin
    if lControl is TCustomEdit then
    begin
      aValue := TAccessibilityText.Clean(TCustomEdit(lControl).TextHint);
      Exit(True);
    end;

    if lControl is TCustomComboBox then
    begin
      aValue := TAccessibilityText.Clean(TCustomComboBox(lControl).TextHint);
      Exit(True);
    end;
  end;
end;

function IsVisibleCellRect(const aCellRect: TRect): Boolean;
begin
  Result := (aCellRect.Right > aCellRect.Left) and (aCellRect.Bottom > aCellRect.Top);
end;

function ReadObjectProperty(aObject: TObject; const aPropertyName: string): TObject;
var
  lPropInfo: PPropInfo;
begin
  Result := nil;
  if TryReadDirectObjectProperty(aObject, aPropertyName, Result) then
  begin
    Exit;
  end;

  lPropInfo := LookupRttiProperty(aObject, aPropertyName);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind = tkClass) then //PALOFF STWA5 nil guard precedes dereference
  begin
    Result := GetObjectProp(aObject, lPropInfo);
  end;
end;

function ReadStringProperty(aObject: TObject; const aPropertyName: string): string;
var
  lPropInfo: PPropInfo;
begin
  Result := '';
  if TryReadDirectStringProperty(aObject, aPropertyName, Result) then
  begin
    Exit;
  end;

  lPropInfo := LookupRttiProperty(aObject, aPropertyName);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind in [tkString, tkLString, tkWString, tkUString]) then //PALOFF STWA5 nil guard precedes dereference
  begin
    Result := TAccessibilityText.Clean(GetStrProp(aObject, lPropInfo));
  end;
end;


function ReadBooleanProperty(aObject: TObject; const aPropertyName: string): Boolean;
var
  lPropInfo: PPropInfo;
begin
  Result := False;
  if aPropertyName = 'Checked' then
  begin
    if aObject is TCustomCheckBox then
    begin
      Exit(TAccessibilityVclCheckBoxAccess(aObject).Checked);
    end;

    if aObject is TRadioButton then
    begin
      Exit(TRadioButton(aObject).Checked);
    end;
  end;

  if aPropertyName = 'ReadOnly' then
  begin
    if aObject is TCustomEdit then
    begin
      Exit(TCustomEdit(aObject).ReadOnly);
    end;

    if aObject is TCustomMemo then
    begin
      Exit(TCustomMemo(aObject).ReadOnly);
    end;
  end;

  if (aPropertyName = 'AllowGrayed') and (aObject is TCustomCheckBox) then
  begin
    Exit(TAccessibilityVclCheckBoxAccess(aObject).AllowGrayed);
  end;

  lPropInfo := LookupRttiProperty(aObject, aPropertyName);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind = tkEnumeration) then //PALOFF STWA5 nil guard precedes dereference
  begin
    Result := GetOrdProp(aObject, lPropInfo) <> 0;
  end;
end;

function WriteBooleanProperty(aObject: TObject; const aPropertyName: string; aValue: Boolean): Boolean;
var
  lPropInfo: PPropInfo;
begin
  Result := False;
  if aPropertyName = 'Checked' then
  begin
    if aObject is TCustomCheckBox then
    begin
      TAccessibilityVclCheckBoxAccess(aObject).Checked := aValue;
      Exit(True);
    end;

    if aObject is TRadioButton then
    begin
      TRadioButton(aObject).Checked := aValue;
      Exit(True);
    end;
  end;

  lPropInfo := LookupRttiProperty(aObject, aPropertyName);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind = tkEnumeration) then //PALOFF STWA5 nil guard precedes dereference
  begin
    SetOrdProp(aObject, lPropInfo, Ord(aValue));
    Result := True;
  end;
end;

function ReadOrdinalProperty(aObject: TObject; const aPropertyName: string; out aValue: Integer): Boolean;
var
  lPropInfo: PPropInfo;
begin
  aValue := 0;
  Result := False;
  if (aPropertyName = 'State') and (aObject is TCustomCheckBox) then
  begin
    aValue := Ord(TAccessibilityVclCheckBoxAccess(aObject).State);
    Exit(True);
  end;

  lPropInfo := LookupRttiProperty(aObject, aPropertyName);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind = tkEnumeration) then //PALOFF STWA5 nil guard precedes dereference
  begin
    aValue := GetOrdProp(aObject, lPropInfo);
    Result := True;
  end;
end;

function WriteStringProperty(aObject: TObject; const aPropertyName: string; const aValue: string): Boolean;
var
  lPropInfo: PPropInfo;
begin
  Result := False;
  if (aPropertyName = 'Text') and (aObject is TControl) and
    ((aObject is TCustomEdit) or (aObject is TCustomMemo) or (aObject is TCustomComboBox)) then
  begin
    TAccessibilityVclControlAccess(aObject).Text := aValue;
    Exit(True);
  end;

  lPropInfo := LookupRttiProperty(aObject, aPropertyName);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind in [tkString, tkLString, tkWString, tkUString]) then //PALOFF STWA5 nil guard precedes dereference
  begin
    SetStrProp(aObject, lPropInfo, aValue);
    Result := True;
  end;
end;

function WriteOrdinalProperty(aObject: TObject; const aPropertyName: string; aValue: Integer): Boolean;
var
  lPropInfo: PPropInfo;
begin
  Result := False;
  if (aPropertyName = 'State') and (aObject is TCustomCheckBox) then
  begin
    TAccessibilityVclCheckBoxAccess(aObject).State := TCheckBoxState(aValue); //PALOFF STWA6 validated enum conversion
    Exit(True);
  end;

  lPropInfo := LookupRttiProperty(aObject, aPropertyName);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind = tkEnumeration) then //PALOFF STWA5 nil guard precedes dereference
  begin
    SetOrdProp(aObject, lPropInfo, aValue);
    Result := True;
  end;
end;

function TabSheetHeaderIsVisible(aTabSheet: TTabSheet): Boolean;
var
  lTabRect: TRect;
begin
  Result := False;
  if (aTabSheet = nil) or (aTabSheet.PageControl = nil) or not aTabSheet.PageControl.HandleAllocated or
    (aTabSheet.TabIndex < 0) or not ControlIsInActiveVisibleTree(aTabSheet.PageControl) then
  begin
    Exit;
  end;

  lTabRect := aTabSheet.PageControl.TabRect(aTabSheet.TabIndex);
  Result := IsVisibleCellRect(lTabRect);
end;


function ControlTypeFor(aControl: TControl): Integer;
begin
  if aControl is TRadioButton then
  begin
    Exit(UIA_RadioButtonControlTypeId);
  end;

  if aControl is TCustomCheckBox then
  begin
    Exit(UIA_CheckBoxControlTypeId);
  end;

  if aControl is TCustomComboBox then
  begin
    Exit(UIA_ComboBoxControlTypeId);
  end;

  if aControl is TCustomListBox then
  begin
    Exit(UIA_ListControlTypeId);
  end;

  if aControl is TCustomStatusBar then
  begin
    Exit(UIA_StatusBarControlTypeId);
  end;

  if aControl is TCustomEdit then
  begin
    Exit(UIA_EditControlTypeId);
  end;

  if (aControl is TSpeedButton) or (aControl is TCustomButton) or (aControl is TToolButton) then
  begin
    Exit(UIA_ButtonControlTypeId);
  end;

  if aControl is TToolBar then
  begin
    Exit(UIA_ToolBarControlTypeId);
  end;

  if aControl is TPageControl then
  begin
    Exit(UIA_TabControlTypeId);
  end;

  if aControl is TCustomGroupBox then
  begin
    Exit(UIA_GroupControlTypeId);
  end;

  if aControl is TCustomPanel then
  begin
    Exit(UIA_PaneControlTypeId);
  end;

  if aControl is TTabSheet then
  begin
    Exit(UIA_TabItemControlTypeId);
  end;

  Result := UIA_TextControlTypeId;
end;

function ShouldPublishNativeWindowHandle(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomGroupBox) or (aControl is TPageControl) or ((aControl is TRadioButton) and
    ((aControl.Parent is TRadioGroup) or (aControl.Parent is TCustomGroupBox)));
end;


constructor TVclAdapterRttiPropertyCache.Create;
begin
  inherited Create;
  fPropsByClass := TObjectDictionary<NativeUInt, TDictionary<string, PPropInfo>>.Create([doOwnsValues]);
end;

destructor TVclAdapterRttiPropertyCache.Destroy;
begin
  fPropsByClass.Free;
  inherited Destroy;
end;

function TVclAdapterRttiPropertyCache.Lookup(aObject: TObject; const aPropertyName: string): PPropInfo;
var
  lClassInfo: PTypeInfo;
  lClassKey: NativeUInt;
  lProperties: TDictionary<string, PPropInfo>;
begin
  Result := nil;
  if aObject = nil then
  begin
    Exit;
  end;

  lClassInfo := aObject.ClassInfo;
  if lClassInfo = nil then
  begin
    Exit;
  end;

  System.TMonitor.Enter(Self);
  try
    lClassKey := NativeUInt(lClassInfo);
    if not fPropsByClass.TryGetValue(lClassKey, lProperties) then
    begin
      lProperties := TDictionary<string, PPropInfo>.Create;
      fPropsByClass.Add(lClassKey, lProperties);
    end;

    if not lProperties.TryGetValue(aPropertyName, Result) then
    begin
      TAccessibilityDiagnostics.RecordVclAdapterRttiPropertyLookup;
      Result := GetPropInfo(lClassInfo, aPropertyName);
      lProperties.Add(aPropertyName, Result);
    end;
  finally
    System.TMonitor.Exit(Self);
  end;
end;

procedure TVclAdapterRttiPropertyCache.Clear;
begin
  System.TMonitor.Enter(Self);
  try
    fPropsByClass.Clear;
  finally
    System.TMonitor.Exit(Self);
  end;
end;


function LookupRttiProperty(aObject: TObject; const aPropertyName: string): PPropInfo;
begin
  Result := nil;
  if aObject = nil then
  begin
    Exit;
  end;

  if gVclAdapterRttiPropertyCache <> nil then
  begin
    Exit(gVclAdapterRttiPropertyCache.Lookup(aObject, aPropertyName));
  end;

  TAccessibilityDiagnostics.RecordVclAdapterRttiPropertyLookup;
  Result := GetPropInfo(aObject.ClassInfo, aPropertyName);
end;

function UiaRectContainsPoint(const aRect: UiaRect; aX: Double; aY: Double): Boolean;
begin
  Result := (aX >= aRect.Left) and (aY >= aRect.Top) and (aX < aRect.Left + aRect.Width) and
    (aY < aRect.Top + aRect.Height);
end;

function TryGetControlBoundingRectangle(aControl: TControl; out aValue: UiaRect;
  aClipToAncestors: Boolean = False): Boolean;
var
  lBounds: TRect;
  lPageControl: TPageControl;
  lParent: TWinControl;
  lPoint: TPoint;
  lTabRect: TRect;
  lTabSheet: TTabSheet;
  lWindowControl: TControl;
begin
  aValue := Default(UiaRect);
  Result := False;
  if aControl = nil then
  begin
    Exit;
  end;

  if aControl is TTabSheet then
  begin
    lTabSheet := TTabSheet(aControl);
    lPageControl := lTabSheet.PageControl;
    if not TabSheetHeaderIsVisible(lTabSheet) then
    begin
      Exit;
    end;

    lTabRect := lPageControl.TabRect(lTabSheet.TabIndex);
    if not IsVisibleCellRect(lTabRect) then
    begin
      Exit;
    end;

    lPoint := lPageControl.ClientToScreen(lTabRect.TopLeft);
    aValue.Left := lPoint.X;
    aValue.Top := lPoint.Y;
    aValue.Width := lTabRect.Width;
    aValue.Height := lTabRect.Height;
    Exit(True);
  end;

  lParent := aControl.Parent;
  if ((aControl is TCustomGrid) and not TCustomGrid(aControl).HandleAllocated) or
    not ControlIsInActiveVisibleTree(aControl) then
  begin
    Exit;
  end;

  if not aClipToAncestors then
  begin
    lWindowControl := aControl;
    if aControl is TGraphicControl then
    begin
      lWindowControl := aControl.Parent;
    end;
    if TAccessibilityScanner.AllocatedControlHandle(lWindowControl) = 0 then
    begin
      Exit;
    end;
    // Preserve the VCL client origin used for reported bounds and location events.
    lPoint := aControl.ClientToScreen(Point(0, 0));
  end else if lParent = nil then
  begin
    if not (aControl is TWinControl) or not TWinControl(aControl).HandleAllocated then
    begin
      Exit;
    end;
    lPoint := aControl.ClientToScreen(Point(0, 0));
  end else begin
    if (lParent = nil) or not lParent.HandleAllocated then
    begin
      Exit;
    end;
    // Clipping uses the layout rectangle and never creates the child window.
    lPoint := lParent.ClientToScreen(Point(aControl.Left, aControl.Top));
  end;
  lBounds := Rect(lPoint.X, lPoint.Y, lPoint.X + aControl.Width, lPoint.Y + aControl.Height);
  while aClipToAncestors and (lParent <> nil) and not lBounds.IsEmpty do
  begin
    if not lParent.HandleAllocated then
    begin
      Exit;
    end;
    lBounds.Intersect(lParent.ClientToScreen(lParent.ClientRect));
    lParent := lParent.Parent;
  end;
  if aClipToAncestors and lBounds.IsEmpty then
  begin
    Exit;
  end;
  aValue.Left := lBounds.Left;
  aValue.Top := lBounds.Top;
  aValue.Width := lBounds.Width;
  aValue.Height := lBounds.Height;
  Result := True;
end;

function TryProviderDirectChildAt(const aFragment: IRawElementProviderFragment; aIndex: Integer;
  out aChild: IRawElementProviderFragment): Boolean;
var
  lChildAccess: IAccessibilityProviderChildAccess;
  lSimple: IRawElementProviderSimple;
begin
  aChild := nil;
  lSimple := nil;
  Result := Supports(aFragment, IAccessibilityProviderChildAccess, lChildAccess) and
    (lChildAccess.DirectChildAt(aIndex, lSimple) = S_OK) and
    Supports(lSimple, IRawElementProviderFragment, aChild);
end;

function TryProviderDirectChildCount(const aFragment: IRawElementProviderFragment; out aCount: Integer): Boolean;
var
  lChildAccess: IAccessibilityProviderChildAccess;
begin
  aCount := 0;
  Result := Supports(aFragment, IAccessibilityProviderChildAccess, lChildAccess) and
    (lChildAccess.DirectChildCount(aCount) = S_OK);
end;

procedure FindHitTestCandidatesFromPoint(const aFragment: IRawElementProviderFragment; aX: Double; aY: Double;
  const aScreenPoint: TPoint; var aCandidates: THitTestCandidates);
var
  i: Integer;
  lBounds: UiaRect;
  lChild: IRawElementProviderFragment;
  lChildCount: Integer;
  lControl: TControl;
  lInfo: IAccessibilityVclControlProviderInfo;
  lNextChild: IRawElementProviderFragment;
  lNode: IAccessibilityProviderNode;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lScreenRect: TRect;
  lTabRect: TRect;
  lTabSheet: TTabSheet;
begin
  if aFragment = nil then
  begin
    Exit;
  end;

  lControl := nil;
  if Supports(aFragment, IAccessibilityVclControlProviderInfo, lInfo) then
  begin
    lControl := lInfo.Control;
    if lControl is TTabSheet then
    begin
      lTabSheet := TTabSheet(lControl);
      lPageControl := lTabSheet.PageControl;
      if TabSheetHeaderIsVisible(lTabSheet) then
      begin
        lTabRect := lPageControl.TabRect(lTabSheet.TabIndex);
        lPoint := lPageControl.ClientToScreen(lTabRect.TopLeft);
        lScreenRect := Rect(lPoint.X, lPoint.Y, lPoint.X + lTabRect.Width, lPoint.Y + lTabRect.Height);
        if PtInRect(lScreenRect, aScreenPoint) then
        begin
          aCandidates.TabHeader := aFragment;
          Exit;
        end;
      end;
    end;
  end;

  if TryProviderDirectChildCount(aFragment, lChildCount) then
  begin
    for i := 0 to Pred(lChildCount) do
    begin
      lChild := nil;
      if not TryProviderDirectChildAt(aFragment, i, lChild) then
      begin
        Continue;
      end;

      FindHitTestCandidatesFromPoint(lChild, aX, aY, aScreenPoint, aCandidates);
      if aCandidates.TabHeader <> nil then
      begin
        Exit;
      end;
    end;
  end else if aFragment.Navigate(NavigateDirection_FirstChild, lChild) = S_OK then
  begin
    while lChild <> nil do
    begin
      FindHitTestCandidatesFromPoint(lChild, aX, aY, aScreenPoint, aCandidates);
      if aCandidates.TabHeader <> nil then
      begin
        Exit;
      end;

      lNextChild := nil;
      if lChild.Navigate(NavigateDirection_NextSibling, lNextChild) <> S_OK then
      begin
        Break;
      end;
      lChild := lNextChild;
    end;
  end;

  if (aCandidates.VisibleControl = nil) and (lControl <> nil) then
  begin
    if Supports(aFragment, IAccessibilityProviderNode, lNode) and lNode.IsDisconnected then
    begin
      Exit;
    end;

    if TryGetControlBoundingRectangle(lControl, lBounds, True) and
      UiaRectContainsPoint(lBounds, aX, aY) then
    begin
      aCandidates.VisibleControl := aFragment;
    end;
  end;
end;


constructor TAccessibilityVclControlProvider.Create(aControl: TControl; const aRuntimeId: array of Integer;
  aControlTypeId: Integer; const aName: string; const aHelpText: string; const aApi: IAccessibilityUiaApi);
var
  lPublishNativeWindowHandle: Boolean;
  lTextInfo: TAccessibilityTextInfo;
begin
  inherited CreateNode(aRuntimeId, TAccessibilityScanner.AllocatedControlHandle(aControl), aApi, aControl);
  NativeWindowOwner := aControl;
  fControl := aControl;
  fName := aName;
  fHelpText := aHelpText;
  fCheckStoredName := TAccessibilityEditProtection.MustCheckStoredName(aControl);
  lTextInfo := TAccessibilityTextExtractor.Extract(aControl);
  fLiveName := (ControlHasDirectCaption(aControl) or ControlHasDirectText(aControl) or
    TAccessibilityEditProtection.CanMask(aControl)) and SameText(fName, lTextInfo.Name);
  fLiveHelpText := SameText(fHelpText, lTextInfo.HelpText);
  SetIntegerProperty(UIA_ControlTypePropertyId, aControlTypeId);
  SetStringProperty(UIA_ClassNamePropertyId, aControl.ClassName);
  lPublishNativeWindowHandle := ShouldPublishNativeWindowHandle(aControl);
  SetOverrideNativeProvider(lPublishNativeWindowHandle);
  if lPublishNativeWindowHandle then
  begin
    SetPublishNativeWindowHandle(True);
  end;
end;

function TAccessibilityVclControlProvider.Control: TControl;
begin
  Result := fControl;
end;

function TAccessibilityVclControlProvider.CurrentHelpText: string;
begin
  if fLiveHelpText then
  begin
    Exit(TAccessibilityTextExtractor.Extract(fControl).HelpText);
  end;
  Result := TAccessibilityEditProtection.SafeHint(fControl, fHelpText);
end;

function TAccessibilityVclControlProvider.CurrentName: string;
var
  lValue: OleVariant;
begin
  if TAccessibilityEditProtection.InplaceEditorTextIsUnavailable(fControl) then
  begin
    Exit('');
  end;
  if fLabeledByProvider <> nil then
  begin
    if (fLabeledByDirectAccess <> nil) and
      fLabeledByDirectAccess.TryGetStringProperty(UIA_NamePropertyId, Result) then
    begin
      Exit;
    end;

    if (fLabeledByProvider.GetPropertyValue(UIA_NamePropertyId, lValue) = S_OK) and
      not VarIsEmpty(lValue) and not VarIsNull(lValue) then
    begin
      Exit(VarToStr(lValue));
    end;
  end;

  if fLiveName or (fCheckStoredName and TAccessibilityEditProtection.IsMasked(fControl)) then
  begin
    if fLiveName and (fControl <> nil) and
      ((fControl.ClassType = TLabel) or (fControl.ClassType = TButton) or (fControl.ClassType = TCheckBox) or
      (fControl.ClassType = TRadioButton) or (fControl.ClassType = TStaticText)) and
      (TAccessibilityVclControlAccess(fControl).Action = nil) then
    begin
      Result := TAccessibilityText.Clean(TAccessibilityVclControlAccess(fControl).Caption);
      if (Result <> '') and not TAccessibilityText.IsIconFontOnly(Result) then
      begin
        Exit;
      end;
    end;
    Exit(TAccessibilityTextExtractor.Extract(fControl).Name);
  end;
  Result := fName;
end;

procedure TAccessibilityVclControlProvider.SetLabeledByProvider(const aProvider: IRawElementProviderSimple);
begin
  fLabeledByProvider := aProvider;
  fLabeledByDirectAccess := nil;
  Supports(aProvider, IAccessibilityProviderDirectAccess, fLabeledByDirectAccess);
end;

function TAccessibilityVclControlProvider.UpdateLabeledByProvider(
  const aProvider: IRawElementProviderSimple; out aOldProvider: IRawElementProviderSimple): Boolean;
var
  lCurrentIdentity: IUnknown;
  lNewIdentity: IUnknown;
begin
  aOldProvider := fLabeledByProvider;
  lCurrentIdentity := nil;
  lNewIdentity := nil;
  if fLabeledByProvider <> nil then
  begin
    lCurrentIdentity := fLabeledByProvider as IUnknown;
  end;
  if aProvider <> nil then
  begin
    lNewIdentity := aProvider as IUnknown;
  end;
  Result := lCurrentIdentity <> lNewIdentity;
  if Result then
  begin
    SetLabeledByProvider(aProvider);
  end;
end;

procedure TAccessibilityVclControlProvider.UpdateScannerName(const aName: string);
var
  lTextInfo: TAccessibilityTextInfo;
begin
  fName := aName;
  fCheckStoredName := TAccessibilityEditProtection.MustCheckStoredName(fControl);
  lTextInfo := TAccessibilityTextExtractor.Extract(fControl);
  fLiveName := (ControlHasDirectCaption(fControl) or ControlHasDirectText(fControl) or
    TAccessibilityEditProtection.CanMask(fControl)) and SameText(fName, lTextInfo.Name);
end;

function TAccessibilityVclControlProvider.TryGetLabeledByProperty(out aValue: OleVariant): Boolean;
begin
  Result := fLabeledByProvider <> nil;
  if Result then
  begin
    aValue := fLabeledByProvider as IUnknown;
  end else begin
    Result := inherited DoGetPropertyValue(UIA_LabeledByPropertyId, aValue);
  end;
end;

function TAccessibilityVclControlProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
begin
  aValue := Default(UiaRect);
  Result := False;
  if (fControl = nil) or IsDisconnected then
  begin
    Exit;
  end;

  Result := TryGetControlBoundingRectangle(fControl, aValue);
end;

function TAccessibilityVclControlProvider.DoGetHitTestRectangle(out aValue: UiaRect): Boolean;
begin
  Result := TryGetControlBoundingRectangle(fControl, aValue, True);
end;

function TAccessibilityVclControlProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := nil;
  if IsDisconnected then
  begin
    Exit;
  end;

  if (aPatternId = UIA_ValuePatternId) and SupportsValue(fControl) then
  begin
    Exit(Self as IValueProvider);
  end;

  if (aPatternId = UIA_SelectionItemPatternId) and ((fControl is TTabSheet) or (fControl is TRadioButton)) then
  begin
    Exit(Self as ISelectionItemProvider);
  end;

  if (aPatternId = UIA_InvokePatternId) and
    ((fControl is TSpeedButton) or (fControl is TCustomButton) or (fControl is TToolButton)) then
  begin
    Exit(Self as IInvokeProvider);
  end;

  if (aPatternId = UIA_TogglePatternId) and ControlSupportsToggle(fControl) then
  begin
    Exit(Self as IToggleProvider);
  end;
end;

function KeyboardTextIsProtected(aControl: TControl): Boolean;
begin
  Result := not TAccessibilityEditProtection.ProcessAllowsReadback and TAccessibilityEditProtection.IsMasked(aControl);
end;

function LabelMnemonicCaption(aLabel: TControl; aTarget: TWinControl): string;
begin
  Result := '';
  if (aTarget = nil) or not ControlActionIsReachable(aTarget) or not aTarget.CanFocus or
    not ControlActionIsReachable(aLabel) or KeyboardTextIsProtected(aLabel) or
    KeyboardTextIsProtected(aTarget) then
  begin
    Exit;
  end;
  if (aLabel is TCustomLabel) and TAccessibilityVclLabelAccess(aLabel).ShowAccelChar and
    (TAccessibilityVclLabelAccess(aLabel).FocusControl = aTarget) then
  begin
    Result := TAccessibilityVclLabelAccess(aLabel).Caption;
  end else if (aLabel is TCustomStaticText) and TAccessibilityVclStaticTextAccess(aLabel).ShowAccelChar and
    (TAccessibilityVclStaticTextAccess(aLabel).FocusControl = aTarget) then
  begin
    Result := TAccessibilityVclStaticTextAccess(aLabel).Caption;
  end;
end;

function LocalizedMnemonic(const aCaption: string): string;
var
  lAlt: string;
  lKey: string;
begin
  Result := '';
  lKey := GetHotkey(aCaption);
  if (Length(lKey) <> 1) or (lKey[1] <= ' ') or
    (VkKeyScanExW(lKey[1], GetKeyboardLayout(0)) = -1) then
  begin
    Exit;
  end;
  lAlt := ShortCutToText(ShortCut(Ord('A'), [ssAlt]));
  Result := Copy(lAlt, 1, Pred(Length(lAlt))) + AnsiUpperCase(lKey);
end;

function FrameworkKeyboardKey(aControl: TControl; aPropertyId: PROPERTYID): string;
var
  i: Integer;
  lAction: TCustomAction;
  lCaption: string;
  lIsLabelAccessKey: Boolean;
  lIsShortcutTarget: Boolean;
  lParent: TWinControl;
begin
  Result := '';
  if aControl = nil then
  begin
    Exit;
  end;

  lIsShortcutTarget := (aControl is TSpeedButton) or (aControl is TToolButton) or
    ((aControl is TRadioButton) and ShouldPublishNativeWindowHandle(aControl));
  lIsLabelAccessKey := (not lIsShortcutTarget) and (aPropertyId = UIA_AccessKeyPropertyId) and
    (aControl is TCustomLabel);
  if (not lIsShortcutTarget) and (not lIsLabelAccessKey) then
  begin
    Exit;
  end;

  if not ControlActionIsReachable(aControl) then
  begin
    Exit;
  end;

  if lIsShortcutTarget then
  begin
    if KeyboardTextIsProtected(aControl) then
    begin
      Exit;
    end;
    if aPropertyId = UIA_AcceleratorKeyPropertyId then
    begin
      if aControl.Action is TCustomAction then
      begin
        lAction := aControl.Action as TCustomAction;
        if lAction.Enabled and (lAction.ActionList <> nil) and (lAction.ActionList.State = asNormal) then
        begin
          Result := ShortCutToText(lAction.ShortCut);
        end;
      end;
      Exit;
    end;

    if (aControl is TSpeedButton) or ((aControl is TWinControl) and TWinControl(aControl).CanFocus) then
    begin
      Result := LocalizedMnemonic(TAccessibilityVclControlAccess(aControl).Caption);
    end;
    if (Result = '') and (aControl is TWinControl) and (aControl.Parent <> nil) then
    begin
      lParent := aControl.Parent;
      for i := 0 to Pred(lParent.ControlCount) do
      begin
        lCaption := LabelMnemonicCaption(lParent.Controls[i], TWinControl(aControl));
        Result := LocalizedMnemonic(lCaption);
        if Result <> '' then
        begin
          Exit;
        end;
      end;
    end;
  end else begin
    Result := LocalizedMnemonic(LabelMnemonicCaption(aControl, TAccessibilityVclLabelAccess(aControl).FocusControl));
  end;
end;

function EditIsEffectivelyEnabled(aControl: TControl): Boolean; forward;

function TAccessibilityVclControlProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
var
  lBounds: UiaRect;
  lTabSheet: TTabSheet;
  lValue: string;
begin
  Result := True;
  case aPropertyId of
    UIA_AcceleratorKeyPropertyId, UIA_AccessKeyPropertyId:
      begin
        lValue := FrameworkKeyboardKey(fControl, aPropertyId);
        if lValue <> '' then
        begin
          aValue := lValue;
        end else begin
          Result := inherited DoGetPropertyValue(aPropertyId, aValue);
        end;
      end;
    UIA_HasKeyboardFocusPropertyId:
      aValue := (fControl is TWinControl) and TWinControl(fControl).Focused;
    UIA_IsEnabledPropertyId:
      if SupportsValue(fControl) then
      begin
        aValue := EditIsEffectivelyEnabled(fControl);
      end else begin
        aValue := (fControl <> nil) and fControl.Enabled;
      end;
    UIA_IsKeyboardFocusablePropertyId:
      aValue := (fControl is TWinControl) and TWinControl(fControl).TabStop;
    UIA_IsOffscreenPropertyId:
      if fControl is TTabSheet then
      begin
        aValue := not TabSheetHeaderIsVisible(TTabSheet(fControl));
      end else begin
        aValue := not TryGetControlBoundingRectangle(fControl, lBounds, True);
      end;
    UIA_IsPasswordPropertyId:
      if TAccessibilityEditProtection.IsMasked(fControl) then
      begin
        aValue := True;
      end else if TAccessibilityEditProtection.CanMask(fControl) then
      begin
        aValue := False;
      end else begin
        Result := inherited DoGetPropertyValue(aPropertyId, aValue);
      end;
    UIA_ValueValuePropertyId:
      begin
        Result := TryGetValueText(lValue);
        aValue := lValue;
      end;
    UIA_LabeledByPropertyId: Result := TryGetLabeledByProperty(aValue);
    UIA_HelpTextPropertyId: aValue := CurrentHelpText;
    UIA_NamePropertyId: aValue := CurrentName;
    UIA_SelectionItemIsSelectedPropertyId:
      if fControl is TRadioButton then
      begin
        aValue := ReadBooleanProperty(fControl, 'Checked');
      end else if fControl is TTabSheet then
      begin
        lTabSheet := TTabSheet(fControl);
        aValue := (lTabSheet.PageControl <> nil) and (lTabSheet.PageControl.ActivePage = lTabSheet);
      end else begin
        Result := inherited DoGetPropertyValue(aPropertyId, aValue);
      end;
    UIA_ToggleToggleStatePropertyId:
      if ControlSupportsToggle(fControl) then
      begin
        if fControl is TCustomCheckBox then
        begin
          aValue := Integer(CheckBoxToggleState(fControl));
        end else if TSpeedButton(fControl).Down then
        begin
          aValue := Integer(ToggleState_On);
        end else begin
          aValue := Integer(ToggleState_Off);
        end;
      end else begin
        Result := inherited DoGetPropertyValue(aPropertyId, aValue);
      end;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

procedure TAccessibilityVclOwnedProvider.DetachReparentedChildren(aOwner: TControl);
var
  i: Integer;
  lChild: IAccessibilityProviderNode;
  lChildControl: TControl;
  lChildInfo: IAccessibilityVclControlProviderInfo;
  lHierarchy: IAccessibilityProviderHierarchyInternal;
  lParent: TWinControl;
begin
  for i := Pred(ExistingChildCount) downto 0 do
  begin
    lChild := ExistingChildProviderAt(i);
    if (lChild = nil) or lChild.IsDisconnected or
      not Supports(lChild, IAccessibilityVclControlProviderInfo, lChildInfo) then
    begin
      Continue;
    end;

    lChildControl := lChildInfo.Control;
    if (lChildControl <> nil) and (csDestroying in lChildControl.ComponentState) then
    begin
      Continue;
    end;
    lParent := nil;
    if lChildControl <> nil then
    begin
      lParent := lChildControl.Parent;
    end;
    while (lParent <> nil) and (lParent <> aOwner) do
    begin
      lParent := lParent.Parent;
    end;
    if (lParent = nil) and Supports(lChild, IAccessibilityProviderHierarchyInternal, lHierarchy) then
    begin
      lHierarchy.DetachFromParent(False);
    end;
  end;
end;

procedure TAccessibilityVclControlProvider.PrepareForOwnerDisconnect;
begin
  DetachReparentedChildren(fControl);
  inherited PrepareForOwnerDisconnect;
end;

function TAccessibilityVclControlProvider.AddToSelection: HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('AddToSelection');
    Result := SelectCore;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA AddToSelection', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityVclControlProvider.Get_IsReadOnly(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsReadOnly');
    aRetVal := False;
    if IsDisconnected or not SupportsValue(fControl) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := not EditIsEffectivelyEnabled(fControl) or ReadBooleanProperty(fControl, 'ReadOnly');
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsReadOnly', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityVclControlProvider.Get_IsSelected(out aRetVal: BOOL): HResult;
var
  lTabSheet: TTabSheet;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelected');
    aRetVal := False;
    if IsDisconnected or not ((fControl is TTabSheet) or (fControl is TRadioButton)) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if fControl is TRadioButton then
    begin
      aRetVal := ReadBooleanProperty(fControl, 'Checked');
      Exit(S_OK);
    end;

    lTabSheet := fControl as TTabSheet;
    if (lTabSheet.PageControl <> nil) and (lTabSheet.PageControl.ActivePage = lTabSheet) then
    begin
      aRetVal := True;
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsSelected', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityVclControlProvider.Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_SelectionContainer');
    aRetVal := nil;
    if IsDisconnected or not ((fControl is TTabSheet) or (fControl is TRadioButton)) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := ParentRawElementProvider;
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_SelectionContainer', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityVclControlProvider.Get_ToggleState(out aRetVal: ToggleState): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ToggleState');
    aRetVal := ToggleState_Off;
    if IsDisconnected or not ControlSupportsToggle(fControl) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if fControl is TCustomCheckBox then
    begin
      aRetVal := CheckBoxToggleState(fControl);
    end else if TSpeedButton(fControl).Down then
    begin
      aRetVal := ToggleState_On;
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ToggleState', ExceptObject);
    aRetVal := ToggleState_Off;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityVclControlProvider.Get_Value(out aRetVal: WideString): HResult;
var
  lValue: string;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_Value');
    aRetVal := '';
    if not TryGetValueText(lValue) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := lValue;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_Value', ExceptObject);
    aRetVal := '';
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityVclControlProvider.TryGetValueText(out aValue: string): Boolean;
begin
  aValue := '';
  Result := (not IsDisconnected) and SupportsValue(fControl);
  if not Result then
  begin
    Exit;
  end;

  if not TAccessibilityEditProtection.InplaceEditorTextIsUnavailable(fControl) and
    (TAccessibilityEditProtection.ProcessAllowsReadback or not TAccessibilityEditProtection.IsMasked(fControl)) then
  begin
    aValue := TAccessibilityVclControlAccess(fControl).Text;
  end;
end;


function TAccessibilityVclControlProvider.Invoke: HResult;
var
  lProvider: IAccessibilityProviderNode;
begin
  try
    if not TAccessibilityVclInvokeDispatch.IsAcceptingInvokes then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    TAccessibilityDiagnostics.CheckProviderThread('Invoke');
    if GetCurrentThreadId <> MainThreadID then
    begin
      Exit(RPC_E_WRONG_THREAD);
    end;
    if IsDisconnected or not ((fControl is TSpeedButton) or (fControl is TCustomButton) or
      (fControl is TToolButton)) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not ControlActionIsReachable(fControl) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    // Keep the provider alive until the queued action runs.
    lProvider := Self;
    Result := TAccessibilityVclInvokeDispatch.QueueInvoke(
      procedure
      begin
        if not lProvider.IsDisconnected and ControlActionIsReachable(fControl) then
        begin
          if fControl is TSpeedButton then
          begin
            TSpeedButton(fControl).Click;
          end else if fControl is TToolButton then
          begin
            TToolButton(fControl).Click;
          end else begin
            (fControl as TCustomButton).Click;
          end;
        end;
      end);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Invoke', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

class function TAccessibilityVclControlProvider.CheckBoxToggleState(aControl: TControl): ToggleState;
var
  lState: Integer;
begin
  Result := ToggleState_Off;
  if not (aControl is TCustomCheckBox) then
  begin
    Exit;
  end;

  if ReadOrdinalProperty(aControl, 'State', lState) then
  begin
    case lState of
      Ord(cbChecked):
        Result := ToggleState_On;
      Ord(cbGrayed):
        Result := ToggleState_Indeterminate;
    else
      Result := ToggleState_Off;
    end;
    Exit;
  end;

  if ReadBooleanProperty(aControl, 'Checked') then
  begin
    Result := ToggleState_On;
  end;
end;

class function TAccessibilityVclControlProvider.ControlSupportsToggle(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomCheckBox) or ((aControl is TSpeedButton) and
    SpeedButtonSupportsToggle(aControl as TSpeedButton));
end;

class function TAccessibilityVclControlProvider.SpeedButtonSupportsToggle(aButton: TSpeedButton): Boolean;
begin
  Result := (aButton <> nil) and ((aButton.GroupIndex <> 0) or aButton.AllowAllUp or aButton.Down);
end;

function TAccessibilityVclControlProvider.RemoveFromSelection: HResult;
begin
  TAccessibilityDiagnostics.CheckProviderThread('RemoveFromSelection');
  if IsDisconnected or not ((fControl is TTabSheet) or (fControl is TRadioButton)) then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  Result := E_NOTIMPL;
end;

function TAccessibilityVclControlProvider.Select: HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Select');
    Result := SelectCore;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Select', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityVclControlProvider.SelectCore: HResult;
var
  lTabSheet: TTabSheet;
begin
  if IsDisconnected or not ((fControl is TTabSheet) or (fControl is TRadioButton)) then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  if fControl is TRadioButton then
  begin
    if not fControl.Enabled then
    begin
      Exit(S_OK);
    end;

    if WriteBooleanProperty(fControl, 'Checked', True) then
    begin
      Exit(S_OK);
    end;

    Exit(E_NOTIMPL);
  end;

  lTabSheet := fControl as TTabSheet;
  if (lTabSheet.PageControl = nil) or not TabSheetHeaderIsVisible(lTabSheet) then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  lTabSheet.PageControl.ActivePage := lTabSheet;
  Result := S_OK;
end;

function EditIsEffectivelyEnabled(aControl: TControl): Boolean;
var
  lControl: TControl;
  lWindow: TWinControl;
begin
  lControl := aControl;
  while lControl <> nil do
  begin
    if not lControl.Enabled then
    begin
      Exit(False);
    end;
    if lControl is TWinControl then
    begin
      lWindow := TWinControl(lControl);
      if lWindow.HandleAllocated and not IsWindowEnabled(lWindow.Handle) then
      begin
        Exit(False);
      end;
    end;
    lControl := lControl.Parent;
  end;
  Result := True;
end;

function TAccessibilityVclControlProvider.SetValue(aValue: PWideChar): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('SetValue');
    if IsDisconnected or not SupportsValue(fControl) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not EditIsEffectivelyEnabled(fControl) then
    begin
      Exit(UIA_E_ELEMENTNOTENABLED);
    end;

    if ReadBooleanProperty(fControl, 'ReadOnly') then
    begin
      Exit(UIA_E_INVALIDOPERATION);
    end;

    if not WriteStringProperty(fControl, 'Text', string(aValue)) then
    begin
      Exit(E_NOTIMPL);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA SetValue', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

class function TAccessibilityVclControlProvider.SupportsValue(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomEdit) or (aControl is TCustomComboBox);
end;

class function TAccessibilityVclControlProvider.ToggleCheckBox(aControl: TControl): Boolean;
var
  lAllowGrayed: Boolean;
  lNewState: TCheckBoxState;
  lState: Integer;
begin
  Result := False;
  if not (aControl is TCustomCheckBox) then
  begin
    Exit;
  end;

  if not ReadOrdinalProperty(aControl, 'State', lState) then
  begin
    Exit;
  end;

  lAllowGrayed := ReadBooleanProperty(aControl, 'AllowGrayed');
  case lState of
    Ord(cbUnchecked):
      if lAllowGrayed then
      begin
        lNewState := cbGrayed;
      end else begin
        lNewState := cbChecked;
      end;
    Ord(cbChecked):
      lNewState := cbUnchecked;
  else
    lNewState := cbChecked;
  end;

  Result := WriteOrdinalProperty(aControl, 'State', Ord(lNewState));
end;

function TAccessibilityVclControlProvider.Toggle: HResult;
var
  lButton: TSpeedButton;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Toggle');
    if IsDisconnected or not ControlSupportsToggle(fControl) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not ControlActionIsReachable(fControl) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if fControl is TCustomCheckBox then
    begin
      if ToggleCheckBox(fControl) then
      begin
        Exit(S_OK);
      end;

      Exit(E_NOTIMPL);
    end;

    lButton := fControl as TSpeedButton;
    if lButton.Down and not lButton.AllowAllUp then
    begin
      lButton.Down := True;
    end else begin
      lButton.Down := not lButton.Down;
    end;

    lButton.Click;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Toggle', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;


procedure TAccessibilityVclControlProvider.EnableNativeWindowHandlePublication;
begin
  SetPublishNativeWindowHandle(True);
end;

procedure TAccessibilityVclControlProvider.SyncScannerName(const aName: string);
begin
  if (aName <> fName) or fCheckStoredName then
  begin
    UpdateScannerName(aName);
  end;
end;

function StatusBarAccessibleText(aStatusBar: TCustomStatusBar): string;
var
  i: Integer;
  lPanelText: string;
begin
  Result := '';
  if aStatusBar = nil then
  begin
    Exit;
  end;

  if aStatusBar.SimplePanel or (aStatusBar.Panels.Count = 0) then
  begin
    Exit(TAccessibilityText.Clean(aStatusBar.SimpleText));
  end;

  for i := 0 to Pred(aStatusBar.Panels.Count) do
  begin
    lPanelText := TAccessibilityText.Clean(aStatusBar.Panels[i].Text);
    if lPanelText <> '' then
    begin
      if Result <> '' then
      begin
        Result := Result + ' ';
      end;
      Result := Result + lPanelText;
    end;
  end;
end;

constructor TAccessibilityStatusBarProvider.Create(aStatusBar: TCustomStatusBar; const aRuntimeId: array of Integer;
  const aHelpText: string; const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode(aRuntimeId, TAccessibilityScanner.AllocatedControlHandle(aStatusBar), aApi, aStatusBar);
  NativeWindowOwner := aStatusBar;
  SetPublishNativeWindowHandle(True);
  fStatusBar := aStatusBar;
  fHelpText := aHelpText;
  fLiveHelpText := SameText(fHelpText, TAccessibilityTextExtractor.Extract(aStatusBar).HelpText);
end;

function TAccessibilityStatusBarProvider.Control: TControl;
begin
  Result := fStatusBar;
end;

function TAccessibilityStatusBarProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lPoint: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if IsDisconnected or (fStatusBar = nil) or not fStatusBar.HandleAllocated or
    not ControlIsInActiveVisibleTree(fStatusBar) then
  begin
    Exit;
  end;

  lPoint := fStatusBar.ClientToScreen(Point(0, 0));
  aValue.Left := lPoint.X;
  aValue.Top := lPoint.Y;
  aValue.Width := fStatusBar.Width;
  aValue.Height := fStatusBar.Height;
  Result := True;
end;

function TAccessibilityStatusBarProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
const
  cStatusBarControlTypeId = 50017;
begin
  Result := True;
  case aPropertyId of
    UIA_NamePropertyId:
      aValue := StatusBarAccessibleText(fStatusBar);
    UIA_ControlTypePropertyId:
      aValue := cStatusBarControlTypeId;
    UIA_ClassNamePropertyId:
      aValue := fStatusBar.ClassName;
    UIA_HelpTextPropertyId:
      if fLiveHelpText then
      begin
        aValue := TAccessibilityTextExtractor.Extract(fStatusBar).HelpText;
      end else begin
        aValue := fHelpText;
      end;
    UIA_IsEnabledPropertyId:
      aValue := (fStatusBar <> nil) and fStatusBar.Enabled;
    UIA_IsKeyboardFocusablePropertyId,
    UIA_HasKeyboardFocusPropertyId:
      aValue := False;
    UIA_IsOffscreenPropertyId:
      aValue := (fStatusBar = nil) or not ControlIsInActiveVisibleTree(fStatusBar);
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

procedure TAccessibilityStatusBarProvider.PrepareForOwnerDisconnect;
begin
  DetachReparentedChildren(fStatusBar);
  inherited PrepareForOwnerDisconnect;
end;

function CreateStatusBarProvider(aStatusBar: TCustomStatusBar; const aRuntimeId: array of Integer;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityStatusBarProvider.Create(aStatusBar, aRuntimeId, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

initialization

gVclAdapterRttiPropertyCache := TVclAdapterRttiPropertyCache.Create;

finalization

FreeAndNil(gVclAdapterRttiPropertyCache);

end.
