unit MaxLogic.Accessibility.RuntimeSync;

interface

uses
  System.Classes, System.Types,
  Winapi.Messages, Winapi.Windows,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.UIAutomationCore;

const
  cMaxHoverMissChildCount = 128;
  cMsaaObjIdClient = Cardinal($FFFFFFFC);

type
  IAccessibilityWinEventSink = interface
    ['{2D8FF811-0624-4FD3-8E2A-5CB8D3829C41}']
    procedure NotifyEvent(aEvent: DWORD; aHwnd: HWND; aObjectId: Cardinal; aChildId: Cardinal);
  end;

  TProviderStateKind = (pskNone, pskToggle, pskSelectionItem);

  TProviderStateSnapshot = record
    Kind: TProviderStateKind;
    IsSelected: Boolean;
    ToggleState: ToggleState;
  end;

  TRuntimeGridItemSnapshot = record
    GridKey: Pointer;
    Name: string;
    ProtectedEdit: Boolean;
  end;

  TRuntimeProviderSnapshot = record
    Bounds: UiaRect;
    ColumnCount: Integer;
    Enabled: Boolean;
    HasBounds: Boolean;
    HasEnabled: Boolean;
    HasGridShape: Boolean;
    HasHelpText: Boolean;
    HasName: Boolean;
    HasOffscreen: Boolean;
    HasValue: Boolean;
    HelpText: string;
    Name: string;
    Offscreen: Boolean;
    Provider: IRawElementProviderSimple;
    ProtectedEdit: Boolean;
    RowCount: Integer;
    Value: string;
  end;

  THoverChildGeometry = record
    Bounds: TRect;
    Control: TControl;
    Visible: Boolean;
  end;

  THoverPoints = record
    Client: TPoint;
    Screen: TPoint;
  end;

  THoverResolution = record
    Announcement: string;
    HasLeafBounds: Boolean;
    HasMissBounds: Boolean;
    HitProvider: IRawElementProviderSimple;
    LeafBounds: UiaRect;
    MissBounds: TRect;
    MissChildren: TArray<THoverChildGeometry>;
  end;

  THoverCache = record
    Announcement: string;
    HasLeafBounds: Boolean;
    HasMissBounds: Boolean;
    LeafBounds: UiaRect;
    MissBounds: TRect;
    MissChildren: TArray<THoverChildGeometry>;
    procedure Clear;
    procedure ClearMiss;
    function Matches(aControl: TWinControl; const aPoints: THoverPoints): Boolean;
    procedure RememberHitBounds(const aResolution: THoverResolution);
    procedure RememberMiss(const aResolution: THoverResolution);
  end;

procedure SetAccessibilityWinEventSink(const aSink: IAccessibilityWinEventSink);
procedure NotifyAccessibilityWinEvent(aEvent: DWORD; aHwnd: HWND; aObjectId: Cardinal; aChildId: Cardinal);
procedure ReleaseUiaProviderWindowMapping(const aApi: IAccessibilityUiaApi; aHwnd: HWND);
function TryProviderDirectChildAt(const aProvider: IRawElementProviderSimple; aIndex: Integer;
  out aChild: IRawElementProviderSimple): Boolean;
function TryProviderDirectChildCount(const aProvider: IRawElementProviderSimple; out aCount: Integer): Boolean;
function TryNavigateProvider(const aFragment: IRawElementProviderFragment; aDirection: NavigateDirection;
  out aChild: IRawElementProviderFragment): Boolean;
function TryReadProviderProperty(const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
function TryReadProviderPattern(const aProvider: IRawElementProviderSimple; aPatternId: PATTERNID;
  out aPattern: IUnknown): Boolean;
function TryReadProviderFocus(const aRoot: IRawElementProviderFragmentRoot;
  out aFocus: IRawElementProviderFragment): Boolean;
function ProviderHasChildren(const aProvider: IRawElementProviderSimple): Boolean;
function ProviderIsGrid(const aProvider: IRawElementProviderSimple): Boolean;
function ShouldHookMissingWindowControl(aControl: TWinControl): Boolean;
function ShouldPreserveNativeWindowAccessibility(aControl: TWinControl): Boolean;
function MouseCoordinateWord(aValue: Integer): Word;
function SignedMouseCoordinate(aValue: Word): Integer;
function MouseLParamLowWord(aValue: LPARAM): Word;
function MouseLParamHighWord(aValue: LPARAM): Word;
function PointToMouseLParam(const aPoint: TPoint): LPARAM;
function MouseMoveClientLParam(aControl: TWinControl; const aMessage: TMessage): LPARAM;
function MouseClientPoint(aLParam: LPARAM): TPoint;
function MouseHoverPoints(aControl: TWinControl; aLParam: LPARAM): THoverPoints;
function UiaRectContainsScreenPoint(const aRect: UiaRect; const aPoint: TPoint): Boolean;
function TryGetVclControlBounds(aControl: TControl; out aBounds: UiaRect): Boolean;
function TryGetVclLeafControlBounds(aControl: TControl; out aBounds: UiaRect): Boolean;
function TryGetVclLeafProviderBounds(const aProvider: IRawElementProviderSimple; out aBounds: UiaRect): Boolean;
function HoverChildGeometryMatches(aControl: TWinControl; const aChildren: TArray<THoverChildGeometry>): Boolean;
function HoverMissCacheInvalidatingMessage(aMessageId: Cardinal): Boolean;
function RuntimePropertyDirtyingMessage(aMessageId: Cardinal): Boolean;
function ShouldInstallForm(aForm: TCustomForm): Boolean;
function ProviderSupportsPattern(const aProvider: IRawElementProviderSimple; aPatternId: PATTERNID): Boolean;
function ProvidersAreSame(const aLeft: IRawElementProviderSimple; const aRight: IRawElementProviderSimple): Boolean;
function TryGetProviderBounds(const aProvider: IRawElementProviderSimple; out aBounds: UiaRect): Boolean;
procedure UpdateHoverLeafCache(const aProvider: IRawElementProviderSimple; var aHasLeafBounds: Boolean;
  var aLeafBounds: UiaRect);
function ProviderHelpText(const aProvider: IRawElementProviderSimple): string;
function ProviderName(const aProvider: IRawElementProviderSimple): string;
function ProviderControlType(const aProvider: IRawElementProviderSimple): Integer;
function ProviderNativeWindowHandle(const aProvider: IRawElementProviderSimple): HWND;
procedure RefreshProviderNativeWindowHandle(const aProvider: IRawElementProviderSimple; aHwnd: HWND);
function ProviderPublishesNativeWindowHandleForHwnd(const aProvider: IRawElementProviderSimple; aHwnd: HWND): Boolean;
procedure NotifyProviderNativeFocusAndState(const aProvider: IRawElementProviderSimple; aFallbackHwnd: HWND);
function ProviderValueText(const aProvider: IRawElementProviderSimple): string;
function ProviderFocusAnnouncementText(const aProvider: IRawElementProviderSimple): string;
function ProviderHoverAnnouncementText(const aProvider: IRawElementProviderSimple): string;
function ProviderHoverResolutionText(const aProvider: IRawElementProviderSimple): string;
procedure RaiseProviderAnnouncement(const aProvider: IRawElementProviderSimple; const aActivityId: string;
  const aApi: IAccessibilityUiaApi);
function ProviderUsesPlatformStateEvents(const aProvider: IRawElementProviderSimple): Boolean;
function ProviderUsesHoverFocusEvent(const aProvider: IRawElementProviderSimple): Boolean;
function ProviderWrapsRadioGroupButton(const aProvider: IRawElementProviderSimple): Boolean;
function ProviderWrapsGroupBoxRadioButton(const aProvider: IRawElementProviderSimple): Boolean;
function ProviderNeedsSupplementalRadioAnnouncements(const aProvider: IRawElementProviderSimple): Boolean;
function TryFindProviderForControl(const aProvider: IRawElementProviderSimple; aControl: TControl;
  out aControlProvider: IRawElementProviderSimple): Boolean;
function TryCaptureProviderState(const aProvider: IRawElementProviderSimple; out aState: TProviderStateSnapshot): Boolean;
function ProviderStateMessageMayChangeState(const aMessage: TMessage): Boolean;
function RadioNavigationMessageMayChangeSelection(aControl: TWinControl; const aMessage: TMessage): Boolean;
function ProviderStatesEqual(const aLeft: TProviderStateSnapshot; const aRight: TProviderStateSnapshot): Boolean;
procedure RaiseProviderStateChanged(const aProvider: IRawElementProviderSimple;
  const aOldState: TProviderStateSnapshot; const aNewState: TProviderStateSnapshot; const aApi: IAccessibilityUiaApi);
procedure RaiseProviderHover(const aProvider: IRawElementProviderSimple; const aAnnouncementText: string;
  const aApi: IAccessibilityUiaApi);
function TryResolveHoverProvider(aControl: TWinControl; const aProvider: IRawElementProviderSimple;
  const aPoints: THoverPoints; out aResolution: THoverResolution): Boolean;
function TryGetFocusedGridCell(const aProvider: IRawElementProviderSimple; out aCol: Integer;
  out aRow: Integer): Boolean;
function TryGetGridCell(aControl: TControl; const aProvider: IRawElementProviderSimple; out aCol: Integer;
  out aRow: Integer): Boolean;
function IsGridNavigationKey(aKey: WPARAM): Boolean;
function IsListBoxNavigationKey(aKey: WPARAM): Boolean;
function ListBoxMessageMayChangeSelection(const aMessage: TMessage): Boolean;
function ListBoxCurrentItemText(aListBox: TCustomListBox): string;
function ControlDescription(aControl: TControl): string;
function SameUiaRect(const aLeft: UiaRect; const aRight: UiaRect): Boolean;
function UiaRectVariant(const aBounds: UiaRect): OleVariant;

implementation

uses
  System.Character, System.Diagnostics, System.Generics.Collections, System.SysUtils, System.Variants,
  Vcl.CheckLst, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Grids,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclAdapters, MaxLogic.Accessibility.WindowMessages;

type
  TAccessibilityProviderNodeAccess = class(TAccessibilityProviderNode);

var
  gWinEventSink: IAccessibilityWinEventSink;

procedure SetAccessibilityWinEventSink(const aSink: IAccessibilityWinEventSink);
begin
  gWinEventSink := aSink;
end;

procedure NotifyAccessibilityWinEvent(aEvent: DWORD; aHwnd: HWND; aObjectId: Cardinal; aChildId: Cardinal);
begin
  TAccessibilityDiagnostics.RecordSupplementalMsaaEvent(aEvent);
  if gWinEventSink <> nil then
  begin
    gWinEventSink.NotifyEvent(aEvent, aHwnd, aObjectId, aChildId);
  end else begin
    NotifyWinEvent(aEvent, aHwnd, aObjectId, aChildId);
  end;
end;

procedure ReleaseUiaProviderWindowMapping(const aApi: IAccessibilityUiaApi; aHwnd: HWND);
begin
  if aHwnd = 0 then
  begin
    Exit;
  end;

  if aApi <> nil then
  begin
    aApi.ReturnRawElementProvider(aHwnd, 0, 0, nil); //PALOFF WARN44 lifecycle cleanup result is non-actionable
  end else begin
    UiaReturnRawElementProvider(aHwnd, 0, 0, nil); //PALOFF WARN44 lifecycle cleanup result is non-actionable
  end;
end;


function TryProviderDirectChildAt(const aProvider: IRawElementProviderSimple; aIndex: Integer;
  out aChild: IRawElementProviderSimple): Boolean;
var
  lChildAccess: IAccessibilityProviderChildAccess;
begin
  aChild := nil;
  Result := Supports(aProvider, IAccessibilityProviderChildAccess, lChildAccess) and
    (lChildAccess.DirectChildAt(aIndex, aChild) = S_OK) and (aChild <> nil); //PALOFF WARN61 out value is written by DirectChildAt
end;

function TryProviderDirectChildCount(const aProvider: IRawElementProviderSimple; out aCount: Integer): Boolean;
var
  lChildAccess: IAccessibilityProviderChildAccess;
begin
  aCount := 0;
  Result := Supports(aProvider, IAccessibilityProviderChildAccess, lChildAccess) and
    (lChildAccess.DirectChildCount(aCount) = S_OK);
end;

function TryNavigateProvider(const aFragment: IRawElementProviderFragment; aDirection: NavigateDirection;
  out aChild: IRawElementProviderFragment): Boolean;
var
  lPreviousFailures: NativeUInt;
begin
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  Result := TAccessibilityDiagnostics.ProviderCallSucceeded(aFragment.Navigate(aDirection, aChild),
    lPreviousFailures, 'Manager Navigate');
end;

function TryReadProviderProperty(const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
var
  lPreviousFailures: NativeUInt;
begin
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  Result := TAccessibilityDiagnostics.ProviderCallSucceeded(aProvider.GetPropertyValue(aPropertyId, aValue),
    lPreviousFailures, 'Manager GetPropertyValue');
end;

function TryReadProviderPattern(const aProvider: IRawElementProviderSimple; aPatternId: PATTERNID;
  out aPattern: IUnknown): Boolean;
var
  lPreviousFailures: NativeUInt;
begin
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  Result := TAccessibilityDiagnostics.ProviderCallSucceeded(aProvider.GetPatternProvider(aPatternId, aPattern),
    lPreviousFailures, 'Manager GetPatternProvider');
end;

function TryReadProviderFocus(const aRoot: IRawElementProviderFragmentRoot;
  out aFocus: IRawElementProviderFragment): Boolean;
var
  lPreviousFailures: NativeUInt;
begin
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  Result := TAccessibilityDiagnostics.ProviderCallSucceeded(aRoot.GetFocus(aFocus),
    lPreviousFailures, 'Manager GetFocus');
end;

function ProviderHasChildren(const aProvider: IRawElementProviderSimple): Boolean;
var
  lChild: IRawElementProviderFragment;
  lCount: Integer;
  lFragment: IRawElementProviderFragment;
begin
  Result := False;
  if TryProviderDirectChildCount(aProvider, lCount) then
  begin
    Exit(lCount > 0);
  end;

  if Supports(aProvider, IRawElementProviderFragment, lFragment) then
  begin
    Result := TryNavigateProvider(lFragment, NavigateDirection_FirstChild, lChild) and (lChild <> nil);
  end;
end;

function ProviderIsGrid(const aProvider: IRawElementProviderSimple): Boolean;
var
  lGrid: IGridProvider;
begin
  Result := Supports(aProvider, IGridProvider, lGrid);
end;

function ShouldHookMissingWindowControl(aControl: TWinControl): Boolean;
begin
  Result := (aControl is TPageControl) or (aControl is TRadioGroup) or
    ((not aControl.TabStop) and (aControl.ControlCount > 0));
end;

function ShouldPreserveNativeWindowAccessibility(aControl: TWinControl): Boolean;
begin
  Result := (aControl is TCustomCheckBox) or ((aControl is TRadioButton) and
    not ((aControl.Parent is TRadioGroup) or (aControl.Parent is TCustomGroupBox)));
end;

function MouseCoordinateWord(aValue: Integer): Word;
begin
  Result := Word(aValue and $FFFF);
end;

function SignedMouseCoordinate(aValue: Word): Integer;
begin
  Result := aValue;
  if (aValue and $8000) <> 0 then
  begin
    Dec(Result, $10000);
  end;
end;

function MouseLParamLowWord(aValue: LPARAM): Word;
var
  lRawValue: Int64;
begin
  lRawValue := Int64(aValue) and $00000000FFFFFFFF; //PALOFF WARN63 explicit unsigned normalization
  Result := Word(lRawValue and $FFFF); //PALOFF WARN52 explicit low-word extraction
end;

function MouseLParamHighWord(aValue: LPARAM): Word;
var
  lRawValue: Int64;
begin
  lRawValue := Int64(aValue) and $00000000FFFFFFFF; //PALOFF WARN63 explicit unsigned normalization
  Result := Word((lRawValue shr 16) and $FFFF); //PALOFF WARN52 explicit high-word extraction
end;

function PointToMouseLParam(const aPoint: TPoint): LPARAM;
var
  lValue: Int64;
begin
  lValue := Int64(MouseCoordinateWord(aPoint.X)) or (Int64(MouseCoordinateWord(aPoint.Y)) shl 16); //PALOFF WARN63 Win32 LPARAM packing
  if (lValue and $80000000) <> 0 then
  begin
    Dec(lValue, $100000000);
  end;

  Result := LPARAM(lValue); //PALOFF STWA6 explicit LPARAM conversion
end;

function MouseMoveClientLParam(aControl: TWinControl; const aMessage: TMessage): LPARAM;
var
  lPoint: TPoint;
begin
  Result := aMessage.LParam;
  if (aControl = nil) or (aMessage.Msg <> WM_NCMOUSEMOVE) then
  begin
    Exit;
  end;

  lPoint := Point(SignedMouseCoordinate(MouseLParamLowWord(aMessage.LParam)),
    SignedMouseCoordinate(MouseLParamHighWord(aMessage.LParam)));
  lPoint := aControl.ScreenToClient(lPoint);
  Result := PointToMouseLParam(lPoint);
end;

function MouseClientPoint(aLParam: LPARAM): TPoint;
begin
  Result := Point(SignedMouseCoordinate(MouseLParamLowWord(aLParam)),
    SignedMouseCoordinate(MouseLParamHighWord(aLParam)));
end;

function MouseHoverPoints(aControl: TWinControl; aLParam: LPARAM): THoverPoints;
begin
  Result.Client := MouseClientPoint(aLParam);
  Result.Screen := Result.Client;
  if aControl <> nil then
  begin
    Result.Screen := aControl.ClientToScreen(Result.Screen);
  end;
end;

function UiaRectContainsScreenPoint(const aRect: UiaRect; const aPoint: TPoint): Boolean;
begin
  Result := (aPoint.X >= aRect.Left) and (aPoint.Y >= aRect.Top) and (aPoint.X < aRect.Left + aRect.Width) and
    (aPoint.Y < aRect.Top + aRect.Height);
end;

function TryGetVclControlBounds(aControl: TControl; out aBounds: UiaRect): Boolean;
var
  lPoint: TPoint;
begin
  aBounds := Default(UiaRect);
  Result := False;
  if (aControl = nil) or (aControl.Width <= 0) or (aControl.Height <= 0) then
  begin
    Exit;
  end;

  lPoint := aControl.ClientToScreen(Point(0, 0));
  aBounds.Left := lPoint.X;
  aBounds.Top := lPoint.Y;
  aBounds.Width := aControl.Width;
  aBounds.Height := aControl.Height;
  Result := True;
end;

function TryGetVclLeafControlBounds(aControl: TControl; out aBounds: UiaRect): Boolean;
begin
  aBounds := Default(UiaRect);
  Result := False;
  if (aControl is TWinControl) and (TWinControl(aControl).ControlCount > 0) then
  begin
    Exit;
  end;

  Result := TryGetVclControlBounds(aControl, aBounds);
end;

function TryGetVclLeafProviderBounds(const aProvider: IRawElementProviderSimple; out aBounds: UiaRect): Boolean;
var
  lControl: TControl;
  lInfo: IAccessibilityVclControlProviderInfo;
begin
  aBounds := Default(UiaRect);
  Result := False;
  if not Supports(aProvider, IAccessibilityVclControlProviderInfo, lInfo) then
  begin
    Exit;
  end;

  lControl := lInfo.Control;
  Result := TryGetVclLeafControlBounds(lControl, aBounds);
end;

procedure THoverCache.Clear;
begin
  Announcement := '';
  HasLeafBounds := False;
  ClearMiss;
end;

procedure THoverCache.ClearMiss;
begin
  HasMissBounds := False;
  MissChildren := nil;
end;

function HoverChildGeometryMatches(aControl: TWinControl;
  const aChildren: TArray<THoverChildGeometry>): Boolean;
var
  i: Integer;
  lBounds: TRect;
  lChild: TControl;
begin
  Result := False;
  if (aControl = nil) or (aControl.ControlCount <> Length(aChildren)) then
  begin
    Exit;
  end;

  for i := 0 to Pred(aControl.ControlCount) do
  begin
    lChild := aControl.Controls[i];
    lBounds := lChild.BoundsRect;
    if (lChild <> aChildren[i].Control) or (lChild.Visible <> aChildren[i].Visible) or
      not System.Types.EqualRect(lBounds, aChildren[i].Bounds) then
    begin
      Exit;
    end;
  end;

  Result := True;
end;

function THoverCache.Matches(aControl: TWinControl; const aPoints: THoverPoints): Boolean;
begin
  Result := (Announcement <> '') and HasLeafBounds and UiaRectContainsScreenPoint(LeafBounds, aPoints.Screen);
  if Result or not HasMissBounds or not PtInRect(MissBounds, aPoints.Client) then
  begin
    Exit;
  end;

  Result := HoverChildGeometryMatches(aControl, MissChildren);
end;

procedure THoverCache.RememberMiss(const aResolution: THoverResolution);
begin
  Clear;
  if not aResolution.HasMissBounds then
  begin
    Exit;
  end;

  HasMissBounds := True;
  MissBounds := aResolution.MissBounds;
  MissChildren := aResolution.MissChildren;
end;

function HoverMissCacheInvalidatingMessage(aMessageId: Cardinal): Boolean;
begin
  case aMessageId of
    CM_CHANGED, CM_CONTROLCHANGE, CM_CONTROLLISTCHANGE, CM_ENABLEDCHANGED, CM_ENTER, CM_EXIT, CM_FOCUSCHANGED,
    CM_SHOWINGCHANGED, CM_TEXTCHANGED, CM_VISIBLECHANGED, WM_ENABLE, WM_KILLFOCUS, WM_MOVE, WM_SETFOCUS,
    WM_SETTEXT, WM_SHOWWINDOW, WM_SIZE, WM_WINDOWPOSCHANGED:
      Result := True;
  else
    Result := False;
  end;
end;

function RuntimePropertyDirtyingMessage(aMessageId: Cardinal): Boolean;
begin
  case aMessageId of
    CM_ENABLEDCHANGED, CM_SHOWINGCHANGED, CM_TEXTCHANGED, CM_VISIBLECHANGED,
    WM_ENABLE, WM_MOVE, WM_SETTEXT, WM_SHOWWINDOW, WM_SIZE, WM_WINDOWPOSCHANGED:
      Result := True;
  else
    Result := False;
  end;
end;

function ShouldInstallForm(aForm: TCustomForm): Boolean;
begin
  // VCL keeps this sentinel in Screen.Forms when no real form is active.
  Result := (aForm <> nil) and not SameText(aForm.ClassName, 'TNoActiveForm');
end;

function ProviderSupportsPattern(const aProvider: IRawElementProviderSimple; aPatternId: PATTERNID): Boolean;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lPattern: IUnknown;
begin
  Result := False;
  if aProvider = nil then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess) then
  begin
    Exit(lDirectAccess.SupportsPatternDirect(aPatternId));
  end;

  lPattern := nil;
  Result := TryReadProviderPattern(aProvider, aPatternId, lPattern) and (lPattern <> nil);
end;

function ProvidersAreSame(const aLeft: IRawElementProviderSimple;
  const aRight: IRawElementProviderSimple): Boolean;
var
  lLeft: IUnknown;
  lRight: IUnknown;
begin
  if Pointer(aLeft) = Pointer(aRight) then
  begin
    Exit(True);
  end;
  if (aLeft = nil) or (aRight = nil) then
  begin
    Exit(False);
  end;

  lLeft := aLeft as IUnknown;
  lRight := aRight as IUnknown;
  Result := lLeft = lRight;
end;

function TryGetProviderBounds(const aProvider: IRawElementProviderSimple; out aBounds: UiaRect): Boolean;
var
  lFragment: IRawElementProviderFragment;
  lGeometryAccess: IAccessibilityProviderGeometryAccess;
  lPreviousFailures: NativeUInt;
begin
  aBounds := Default(UiaRect);
  if Supports(aProvider, IAccessibilityProviderGeometryAccess, lGeometryAccess) and
    lGeometryAccess.TryGetBoundingRectangle(aBounds) then
  begin
    Exit((aBounds.Width > 0) and (aBounds.Height > 0));
  end;

  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  Result := Supports(aProvider, IRawElementProviderFragment, lFragment) and
    TAccessibilityDiagnostics.ProviderCallSucceeded(lFragment.Get_BoundingRectangle(aBounds),
      lPreviousFailures, 'Manager Get_BoundingRectangle') and (aBounds.Width > 0) and (aBounds.Height > 0);
end;

procedure UpdateHoverLeafCache(const aProvider: IRawElementProviderSimple; var aHasLeafBounds: Boolean;
  var aLeafBounds: UiaRect);
var
  lBounds: UiaRect;
begin
  aHasLeafBounds := False;
  if aProvider = nil then
  begin
    Exit;
  end;

  if not TryGetVclLeafProviderBounds(aProvider, lBounds) then
  begin
    if ProviderHasChildren(aProvider) or not TryGetProviderBounds(aProvider, lBounds) then
    begin
      Exit;
    end;
  end;

  aLeafBounds := lBounds;
  aHasLeafBounds := True;
end;

procedure THoverCache.RememberHitBounds(const aResolution: THoverResolution);
begin
  ClearMiss;
  if aResolution.HasLeafBounds then
  begin
    LeafBounds := aResolution.LeafBounds;
    HasLeafBounds := True;
  end else begin
    UpdateHoverLeafCache(aResolution.HitProvider, HasLeafBounds, LeafBounds);
  end;
end;

function ProviderHelpText(const aProvider: IRawElementProviderSimple): string;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lValue: OleVariant;
begin
  Result := '';
  if aProvider = nil then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess) and
    lDirectAccess.TryGetStringProperty(UIA_HelpTextPropertyId, Result) then
  begin
    Exit;
  end;

  if TryReadProviderProperty(aProvider, UIA_HelpTextPropertyId, lValue) then
  begin
    Result := string(lValue);
  end;
end;

function ProviderName(const aProvider: IRawElementProviderSimple): string;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lValue: OleVariant;
begin
  Result := '';
  if aProvider = nil then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess) and
    lDirectAccess.TryGetStringProperty(UIA_NamePropertyId, Result) then
  begin
    Exit;
  end;

  if TryReadProviderProperty(aProvider, UIA_NamePropertyId, lValue) then
  begin
    Result := string(lValue);
  end;
end;

function ProviderControlType(const aProvider: IRawElementProviderSimple): Integer;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lValue: OleVariant;
begin
  Result := UIA_CustomControlTypeId;
  if aProvider = nil then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess) and
    lDirectAccess.TryGetIntegerProperty(UIA_ControlTypePropertyId, Result) then
  begin
    Exit;
  end;

  if TryReadProviderProperty(aProvider, UIA_ControlTypePropertyId, lValue) then
  begin
    Result := Integer(lValue);
  end;
end;

function ProviderNativeWindowHandle(const aProvider: IRawElementProviderSimple): HWND;
var
  lNativeWindow: IAccessibilityProviderNativeWindow;
  lValue: OleVariant;
begin
  Result := 0;
  if aProvider = nil then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityProviderNativeWindow, lNativeWindow) then
  begin
    Exit(lNativeWindow.NativeWindowHandle);
  end;

  if TryReadProviderProperty(aProvider, UIA_NativeWindowHandlePropertyId, lValue) and not VarIsEmpty(lValue) and
    not VarIsNull(lValue) then
  begin
    Result := HWND(NativeInt(lValue));
  end;
end;

procedure RefreshProviderNativeWindowHandle(const aProvider: IRawElementProviderSimple; aHwnd: HWND);
var
  lInternal: IAccessibilityProviderNodeInternal;
  lProviderObject: TObject;
begin
  if not Supports(aProvider, IAccessibilityProviderNodeInternal, lInternal) then
  begin
    Exit;
  end;

  lProviderObject := lInternal.ProviderObject;
  if lProviderObject is TAccessibilityProviderNode then
  begin
    TAccessibilityProviderNodeAccess(lProviderObject).RefreshNativeWindowHandle(aHwnd);
  end;
end;

function ProviderPublishesNativeWindowHandleForHwnd(const aProvider: IRawElementProviderSimple; aHwnd: HWND): Boolean;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lNativeWindowHandle: Integer;
  lValue: OleVariant;
begin
  Result := False;
  if (aProvider = nil) or (aHwnd = 0) then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess) then
  begin
    if not lDirectAccess.TryGetIntegerProperty(UIA_NativeWindowHandlePropertyId, lNativeWindowHandle) then
    begin
      Exit(False);
    end;

    Exit(HWND(lNativeWindowHandle) = aHwnd);
  end;

  if not TryReadProviderProperty(aProvider, UIA_NativeWindowHandlePropertyId, lValue) then
  begin
    Exit;
  end;

  if VarIsEmpty(lValue) or VarIsNull(lValue) then
  begin
    Exit;
  end;

  Result := HWND(NativeInt(lValue)) = aHwnd;
end;

procedure NotifyProviderNativeFocusAndState(const aProvider: IRawElementProviderSimple; aFallbackHwnd: HWND);
var
  lHwnd: HWND;
begin
  lHwnd := ProviderNativeWindowHandle(aProvider);
  if lHwnd = 0 then
  begin
    lHwnd := aFallbackHwnd;
  end;

  if lHwnd <> 0 then
  begin
    NotifyAccessibilityWinEvent(EVENT_OBJECT_FOCUS, lHwnd, cMsaaObjIdClient, CHILDID_SELF);
    NotifyAccessibilityWinEvent(EVENT_OBJECT_STATECHANGE, lHwnd, cMsaaObjIdClient, CHILDID_SELF);
  end;
end;

function ProviderValueText(const aProvider: IRawElementProviderSimple): string;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lPattern: IUnknown;
  lPreviousFailures: NativeUInt;
  lValue: WideString;
  lValueProvider: IValueProvider;
begin
  Result := '';
  if aProvider = nil then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess) then
  begin
    if lDirectAccess.TryGetValueText(Result) then
    begin
      Exit;
    end;

    if not lDirectAccess.SupportsPatternDirect(UIA_ValuePatternId) then
    begin
      Exit;
    end;
  end;

  lPattern := nil;
  if (not TryReadProviderPattern(aProvider, UIA_ValuePatternId, lPattern)) or
    not Supports(lPattern, IValueProvider, lValueProvider) then
  begin
    Exit;
  end;

  lValue := '';
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  if TAccessibilityDiagnostics.ProviderCallSucceeded(lValueProvider.Get_Value(lValue), lPreviousFailures,
    'Manager Get_Value') then
  begin
    Result := string(lValue);
  end;
end;

function ProviderFocusAnnouncementText(const aProvider: IRawElementProviderSimple): string;
var
  lDetailProbeCount: Integer;
  lHelpText: string;
  lMetricsEnabled: Boolean;
  lName: string;
  lSpeechAccess: IAccessibilityProviderSpeechAccess;
  lStopwatch: TStopwatch;
  lValueText: string;
begin
  lDetailProbeCount := 0;
  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;
  try
    lName := '';
    lValueText := '';
    lHelpText := '';
    if Supports(aProvider, IAccessibilityProviderSpeechAccess, lSpeechAccess) and
      lSpeechAccess.TryGetSpeechProperties(lName, lValueText, lHelpText) then
    begin
      Inc(lDetailProbeCount);
    end else begin
      lName := ProviderName(aProvider);
      Inc(lDetailProbeCount);
      lValueText := ProviderValueText(aProvider);
      Inc(lDetailProbeCount);
      lHelpText := ProviderHelpText(aProvider);
      Inc(lDetailProbeCount);
    end;
    lHelpText := TAccessibilityText.RemoveLeadingDuplicate(lHelpText, lValueText);

    Result := '';
    if lName <> '' then
    begin
      Result := lName;
    end;

    if (lValueText <> '') and (CompareText(Result, lValueText) <> 0) then
    begin
      if Result <> '' then
      begin
        Result := Result + ' ';
      end;
      Result := Result + lValueText;
    end;

    if (lHelpText <> '') and (CompareText(Result, lHelpText) <> 0) then
    begin
      if Result <> '' then
      begin
        Result := Result + '. ';
      end;
      Result := Result + lHelpText;
    end;
  finally
    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordProviderFocusAnnouncementText(lDetailProbeCount, lStopwatch.ElapsedTicks);
    end;
  end;
end;

function ProviderHoverAnnouncementText(const aProvider: IRawElementProviderSimple): string;
begin
  Result := ProviderFocusAnnouncementText(aProvider);
end;

function ProviderHoverResolutionText(const aProvider: IRawElementProviderSimple): string;
begin
  if ProviderUsesPlatformStateEvents(aProvider) and not ProviderNeedsSupplementalRadioAnnouncements(aProvider) then
  begin
    Exit(ProviderName(aProvider));
  end;

  Result := ProviderHoverAnnouncementText(aProvider);
end;

function HoverTargetControlFromClientPoint(aControl: TWinControl; const aClientPoint: TPoint): TControl;
begin
  Result := nil;
  if aControl = nil then
  begin
    Exit;
  end;

  if not PtInRect(aControl.ClientRect, aClientPoint) then
  begin
    Exit;
  end;

  Result := aControl.ControlAtPos(aClientPoint, True, True, True);
  if Result = nil then
  begin
    Result := aControl;
  end;
end;

function ExcludeHoverChildBounds(const aChildBounds: TRect; const aClientPoint: TPoint;
  var aRegion: TRect): Boolean;
begin
  if PtInRect(aChildBounds, aClientPoint) then
  begin
    Exit(False);
  end;

  if aClientPoint.X < aChildBounds.Left then
  begin
    if aChildBounds.Left < aRegion.Right then
    begin
      aRegion.Right := aChildBounds.Left;
    end;
  end else if aClientPoint.X >= aChildBounds.Right then
  begin
    if aChildBounds.Right > aRegion.Left then
    begin
      aRegion.Left := aChildBounds.Right;
    end;
  end else if aClientPoint.Y < aChildBounds.Top then
  begin
    if aChildBounds.Top < aRegion.Bottom then
    begin
      aRegion.Bottom := aChildBounds.Top;
    end;
  end else if aClientPoint.Y >= aChildBounds.Bottom then
  begin
    if aChildBounds.Bottom > aRegion.Top then
    begin
      aRegion.Top := aChildBounds.Bottom;
    end;
  end else begin
    Exit(False);
  end;

  Result := True;
end;

function TryGetVclHoverMissBounds(aTargetControl: TControl; const aProvider: IRawElementProviderSimple;
  const aClientPoint: TPoint; out aBounds: TRect; out aChildren: TArray<THoverChildGeometry>): Boolean;
var
  i: Integer;
  lChild: TControl;
  lPartition: IAccessibilityVclHoverGeometryPartition;
  lWinControl: TWinControl;
begin
  aBounds := TRect.Empty;
  aChildren := nil;
  Result := False;
  if (aTargetControl = nil) or
    not ((aTargetControl is TCustomForm) or (aTargetControl is TCustomPanel) or
    (aTargetControl is TCustomGroupBox)) or
    not Supports(aProvider, IAccessibilityVclHoverGeometryPartition, lPartition) or
    not lPartition.VclGeometryPartitionsHoverTargets then
  begin
    Exit;
  end;

  lWinControl := aTargetControl as TWinControl;
  aBounds := lWinControl.ClientRect;
  if not PtInRect(aBounds, aClientPoint) then
  begin
    Exit;
  end;

  if lWinControl.ControlCount > cMaxHoverMissChildCount then
  begin
    Exit;
  end;

  SetLength(aChildren, lWinControl.ControlCount);
  for i := 0 to Pred(lWinControl.ControlCount) do
  begin
    lChild := lWinControl.Controls[i];
    aChildren[i].Bounds := lChild.BoundsRect;
    aChildren[i].Control := lChild;
    aChildren[i].Visible := lChild.Visible;
    if not lChild.Visible then
    begin
      Continue;
    end;

    if not ExcludeHoverChildBounds(lChild.BoundsRect, aClientPoint, aBounds) then
    begin
      aChildren := nil;
      Exit;
    end;
  end;

  Result := not aBounds.IsEmpty and PtInRect(aBounds, aClientPoint);
  if not Result then
  begin
    aChildren := nil;
  end;
end;

function ProviderIsFragmentRoot(const aProvider: IRawElementProviderSimple): Boolean;
var
  lRoot: IRawElementProviderFragmentRoot;
begin
  Result := Supports(aProvider, IRawElementProviderFragmentRoot, lRoot);
end;

function TryResolveHoverProviderFromVclLookup(aTargetControl: TControl;
  const aProvider: IRawElementProviderSimple; out aHitProvider: IRawElementProviderSimple; out aAnnouncementText: string;
  out aHasLeafBounds: Boolean; out aLeafBounds: UiaRect): Boolean;
var
  lHitProvider: IRawElementProviderSimple;
  lInfo: IAccessibilityVclControlProviderInfo;
  lLeafControl: TControl;
  lLookup: IAccessibilityVclProviderLookup;
begin
  aHitProvider := nil;
  aAnnouncementText := '';
  aHasLeafBounds := False;
  aLeafBounds := Default(UiaRect);
  Result := False;
  if not Supports(aProvider, IAccessibilityVclProviderLookup, lLookup) then
  begin
    Exit;
  end;

  if (aTargetControl = nil) or (aTargetControl is TPageControl) or (aTargetControl is TTabSheet) then
  begin
    Exit;
  end;

  lHitProvider := nil;
  if not lLookup.TryFindProviderForControl(aTargetControl, lHitProvider) or (lHitProvider = nil) or
    ProvidersAreSame(aProvider, lHitProvider) or ProviderIsGrid(lHitProvider) or
    ProviderIsFragmentRoot(lHitProvider) or ProviderSupportsPattern(lHitProvider, UIA_GridItemPatternId) then
  begin
    Exit;
  end;

  aAnnouncementText := ProviderHoverResolutionText(lHitProvider);
  if aAnnouncementText = '' then
  begin
    Exit;
  end;

  aHitProvider := lHitProvider;
  lLeafControl := aTargetControl;
  if Supports(lHitProvider, IAccessibilityVclControlProviderInfo, lInfo) and (lInfo.Control <> nil) then
  begin
    lLeafControl := lInfo.Control;
  end;

  aHasLeafBounds := TryGetVclLeafControlBounds(lLeafControl, aLeafBounds);
  Result := True;
end;

procedure RaiseProviderAnnouncement(const aProvider: IRawElementProviderSimple; const aActivityId: string;
  const aApi: IAccessibilityUiaApi);
var
  lAnnouncementText: string;
begin
  if not TAccessibilityProviderEvents.ClientsAreListening(aApi) then
  begin
    Exit;
  end;

  lAnnouncementText := ProviderFocusAnnouncementText(aProvider);
  if lAnnouncementText = '' then
  begin
    Exit;
  end;

  TAccessibilityProviderEvents.RaiseNotification(aProvider, NotificationKind_Other,
    NotificationProcessing_MostRecent, lAnnouncementText, aActivityId, aApi);
end;

function ProviderUsesPlatformStateEvents(const aProvider: IRawElementProviderSimple): Boolean;
var
  lControlType: Integer;
begin
  lControlType := ProviderControlType(aProvider);
  Result := (lControlType = UIA_CheckBoxControlTypeId) or (lControlType = UIA_RadioButtonControlTypeId);
end;

function ProviderUsesHoverFocusEvent(const aProvider: IRawElementProviderSimple): Boolean;
begin
  Result := ProviderControlType(aProvider) = UIA_GroupControlTypeId;
end;

function ProviderWrapsRadioGroupButton(const aProvider: IRawElementProviderSimple): Boolean;
var
  lControl: TControl;
  lInfo: IAccessibilityVclControlProviderInfo;
begin
  Result := False;
  if not Supports(aProvider, IAccessibilityVclControlProviderInfo, lInfo) then
  begin
    Exit;
  end;

  lControl := lInfo.Control;
  Result := (lControl is TRadioButton) and (lControl.Parent is TRadioGroup);
end;

function ProviderWrapsGroupBoxRadioButton(const aProvider: IRawElementProviderSimple): Boolean;
var
  lControl: TControl;
  lInfo: IAccessibilityVclControlProviderInfo;
begin
  Result := False;
  if not Supports(aProvider, IAccessibilityVclControlProviderInfo, lInfo) then
  begin
    Exit;
  end;

  lControl := lInfo.Control;
  Result := (lControl is TRadioButton) and (lControl.Parent is TCustomGroupBox);
end;

function ProviderNeedsSupplementalRadioAnnouncements(const aProvider: IRawElementProviderSimple): Boolean;
begin
  Result := ProviderWrapsRadioGroupButton(aProvider) or ProviderWrapsGroupBoxRadioButton(aProvider);
end;

function TryFindProviderForControl(const aProvider: IRawElementProviderSimple; aControl: TControl;
  out aControlProvider: IRawElementProviderSimple): Boolean;
var
  lChild: IRawElementProviderFragment;
  lDirectChildCount: Integer;
  lChildProvider: IRawElementProviderSimple;
  lFragment: IRawElementProviderFragment;
  lInfo: IAccessibilityVclControlProviderInfo;
  lLookup: IAccessibilityVclProviderLookup;
  lNextChild: IRawElementProviderFragment;
  i: Integer;
begin
  aControlProvider := nil;
  Result := False;
  if (aProvider = nil) or (aControl = nil) then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityVclProviderLookup, lLookup) and
    lLookup.TryFindProviderForControl(aControl, aControlProvider) then
  begin
    Exit(True);
  end;

  if ProviderIsGrid(aProvider) then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityVclControlProviderInfo, lInfo) and (lInfo.Control = aControl) then
  begin
    aControlProvider := aProvider;
    Exit(True);
  end;

  if TryProviderDirectChildCount(aProvider, lDirectChildCount) then
  begin
    for i := 0 to Pred(lDirectChildCount) do
    begin
      if TryProviderDirectChildAt(aProvider, i, lChildProvider) and
        TryFindProviderForControl(lChildProvider, aControl, aControlProvider) then
      begin
        Exit(True);
      end;
    end;
    Exit;
  end;

  if not Supports(aProvider, IRawElementProviderFragment, lFragment) then
  begin
    Exit;
  end;

  if not TryNavigateProvider(lFragment, NavigateDirection_FirstChild, lChild) then
  begin
    Exit;
  end;

  while lChild <> nil do
  begin
    lChildProvider := nil;
    if Supports(lChild, IRawElementProviderSimple, lChildProvider) and
      TryFindProviderForControl(lChildProvider, aControl, aControlProvider) then
    begin
      Exit(True);
    end;

    lNextChild := nil;
    if not TryNavigateProvider(lChild, NavigateDirection_NextSibling, lNextChild) then
    begin
      Exit;
    end;
    lChild := lNextChild;
  end;
end;

function TryCaptureProviderState(const aProvider: IRawElementProviderSimple; out aState: TProviderStateSnapshot):
  Boolean;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lCanProbeSelectionItem: Boolean;
  lCanProbeToggle: Boolean;
  lIsSelected: BOOL;
  lPattern: IUnknown;
  lPreviousFailures: NativeUInt;
  lPropertyValue: Integer;
  lSelectionItem: ISelectionItemProvider;
  lToggle: IToggleProvider;
  lToggleState: ToggleState;
begin
  aState := Default(TProviderStateSnapshot);
  Result := False;
  if aProvider = nil then
  begin
    Exit;
  end;

  lCanProbeSelectionItem := True;
  lCanProbeToggle := True;
  if Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess) then
  begin
    if lDirectAccess.TryGetIntegerProperty(UIA_ToggleToggleStatePropertyId, lPropertyValue) then
    begin
      aState.Kind := pskToggle;
      aState.ToggleState := lPropertyValue; //PALOFF WARN52 Variant-to-enum UIA value
      Exit(True);
    end;

    if lDirectAccess.TryGetIntegerProperty(UIA_SelectionItemIsSelectedPropertyId, lPropertyValue) then
    begin
      aState.Kind := pskSelectionItem;
      aState.IsSelected := lPropertyValue <> 0;
      Exit(True);
    end;

    lCanProbeToggle := lDirectAccess.SupportsPatternDirect(UIA_TogglePatternId);
    lCanProbeSelectionItem := lDirectAccess.SupportsPatternDirect(UIA_SelectionItemPatternId);
    if not lCanProbeToggle and not lCanProbeSelectionItem then
    begin
      Exit(False);
    end;
  end;

  lPattern := nil;
  if lCanProbeToggle and TryReadProviderPattern(aProvider, UIA_TogglePatternId, lPattern) and
    Supports(lPattern, IToggleProvider, lToggle) then
  begin
    lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    if TAccessibilityDiagnostics.ProviderCallSucceeded(lToggle.Get_ToggleState(lToggleState), lPreviousFailures,
      'Manager Get_ToggleState') then
    begin
      aState.Kind := pskToggle;
      aState.ToggleState := lToggleState;
      Exit(True);
    end;
  end;

  lPattern := nil;
  if lCanProbeSelectionItem and TryReadProviderPattern(aProvider, UIA_SelectionItemPatternId, lPattern) and
    Supports(lPattern, ISelectionItemProvider, lSelectionItem) then
  begin
    lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    if TAccessibilityDiagnostics.ProviderCallSucceeded(lSelectionItem.Get_IsSelected(lIsSelected), lPreviousFailures,
      'Manager Get_IsSelected') then
    begin
      aState.Kind := pskSelectionItem;
      aState.IsSelected := lIsSelected;
      Exit(True);
    end;
  end;
end;

function ProviderStateMessageMayChangeState(const aMessage: TMessage): Boolean;
begin
  case aMessage.Msg of
    BM_CLICK, WM_LBUTTONUP:
      Result := True;
    WM_KEYDOWN:
      case aMessage.WParam of
        VK_LEFT, VK_UP, VK_RIGHT, VK_DOWN:
          Result := True;
      else
        Result := False;
      end;
    WM_KEYUP:
      case aMessage.WParam of
        VK_SPACE:
          Result := True;
      else
        Result := False;
      end;
  else
    Result := False;
  end;
end;

function RadioNavigationMessageMayChangeSelection(aControl: TWinControl; const aMessage: TMessage): Boolean;
begin
  Result := False;
  if not ((aControl is TRadioButton) and ((TRadioButton(aControl).Parent is TRadioGroup) or
    (TRadioButton(aControl).Parent is TCustomGroupBox)) and (aMessage.Msg = WM_KEYDOWN)) then
  begin
    Exit;
  end;

  case aMessage.WParam of
    VK_LEFT, VK_UP, VK_RIGHT, VK_DOWN:
      Result := True;
  end;
end;

function ProviderStatesEqual(const aLeft: TProviderStateSnapshot; const aRight: TProviderStateSnapshot): Boolean;
begin
  Result := False;
  if aLeft.Kind <> aRight.Kind then
  begin
    Exit;
  end;

  case aLeft.Kind of
    pskToggle:
      Result := aLeft.ToggleState = aRight.ToggleState;
    pskSelectionItem:
      Result := aLeft.IsSelected = aRight.IsSelected;
  else
    Result := True;
  end;
end;

procedure RaiseProviderStateChanged(const aProvider: IRawElementProviderSimple;
  const aOldState: TProviderStateSnapshot; const aNewState: TProviderStateSnapshot; const aApi: IAccessibilityUiaApi);
var
  lChanged: Boolean;
  lHwnd: HWND;
begin
  if (aProvider = nil) or (aOldState.Kind <> aNewState.Kind) then
  begin
    Exit;
  end;

  lChanged := False;
  TAccessibilityProviderEvents.BeginEventBatch;
  try
    case aNewState.Kind of //PALOFF WARN57 pskNone has no state-change event
      pskToggle:
        if aOldState.ToggleState <> aNewState.ToggleState then
        begin
          lChanged := True;
          TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(aProvider, UIA_ToggleToggleStatePropertyId,
            Integer(aOldState.ToggleState), Integer(aNewState.ToggleState), aApi);
        end;
      pskSelectionItem:
        if aOldState.IsSelected <> aNewState.IsSelected then
        begin
          lChanged := True;
          TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(aProvider,
            UIA_SelectionItemIsSelectedPropertyId, aOldState.IsSelected, aNewState.IsSelected, aApi);
          if aNewState.IsSelected then
          begin
            TAccessibilityProviderEvents.RaiseAutomationEvent(aProvider, UIA_SelectionItem_ElementSelectedEventId,
              aApi);
          end;
        end;
    end;
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;

  if lChanged then
  begin
    lHwnd := ProviderNativeWindowHandle(aProvider);
    if lHwnd <> 0 then
    begin
      NotifyAccessibilityWinEvent(EVENT_OBJECT_STATECHANGE, lHwnd, cMsaaObjIdClient, CHILDID_SELF);
    end;
  end;
end;

procedure RaiseProviderHover(const aProvider: IRawElementProviderSimple; const aAnnouncementText: string;
  const aApi: IAccessibilityUiaApi);
var
  lHwnd: HWND;
begin
  TAccessibilityProviderEvents.BeginEventBatch;
  try
    if ProviderUsesPlatformStateEvents(aProvider) then
    begin
      TAccessibilityProviderEvents.RaiseAutomationEvent(aProvider, UIA_AutomationFocusChangedEventId, aApi);
      lHwnd := ProviderNativeWindowHandle(aProvider);
      if lHwnd <> 0 then
      begin
        NotifyAccessibilityWinEvent(EVENT_OBJECT_FOCUS, lHwnd, cMsaaObjIdClient, CHILDID_SELF);
        NotifyAccessibilityWinEvent(EVENT_OBJECT_STATECHANGE, lHwnd, cMsaaObjIdClient, CHILDID_SELF);
        if not ProviderNeedsSupplementalRadioAnnouncements(aProvider) then
        begin
          Exit;
        end;
      end;
    end;

    if ProviderUsesHoverFocusEvent(aProvider) then
    begin
      TAccessibilityProviderEvents.RaiseAutomationEvent(aProvider, UIA_AutomationFocusChangedEventId, aApi);
    end;

    TAccessibilityProviderEvents.RaiseNotification(aProvider, NotificationKind_Other,
      NotificationProcessing_MostRecent, aAnnouncementText, 'vcl-hover', aApi);
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;
end;

procedure CaptureHoverMiss(aControl: TWinControl; aTargetControl: TControl;
  const aProvider: IRawElementProviderSimple; const aClientPoint: TPoint; var aResolution: THoverResolution);
begin
  if aTargetControl = aControl then
  begin
    aResolution.HasMissBounds := TryGetVclHoverMissBounds(aTargetControl, aProvider, aClientPoint,
      aResolution.MissBounds, aResolution.MissChildren);
  end;
end;

function TryResolveHoverProvider(aControl: TWinControl; const aProvider: IRawElementProviderSimple;
  const aPoints: THoverPoints; out aResolution: THoverResolution): Boolean;
var
  lHit: IRawElementProviderFragment;
  lPreviousFailures: NativeUInt;
  lRoot: IRawElementProviderFragmentRoot;
  lTargetControl: TControl;
begin
  Result := False;
  if (aControl = nil) or (aProvider = nil) or ProviderIsGrid(aProvider) then
  begin
    Exit;
  end;

  lTargetControl := HoverTargetControlFromClientPoint(aControl, aPoints.Client);
  if TryResolveHoverProviderFromVclLookup(lTargetControl, aProvider, aResolution.HitProvider,
    aResolution.Announcement, aResolution.HasLeafBounds, aResolution.LeafBounds) then
  begin
    Exit(True);
  end;

  if not Supports(aProvider, IRawElementProviderFragmentRoot, lRoot) then
  begin
    aResolution.Announcement := ProviderHoverResolutionText(aProvider);
    if aResolution.Announcement <> '' then
    begin
      aResolution.HitProvider := aProvider;
      aResolution.HasLeafBounds := TryGetVclLeafProviderBounds(aProvider, aResolution.LeafBounds);
      Exit(True);
    end;

    CaptureHoverMiss(aControl, lTargetControl, aProvider, aPoints.Client, aResolution);
    Exit;
  end;

  lHit := nil;
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  if not TAccessibilityDiagnostics.ProviderCallSucceeded(
    lRoot.ElementProviderFromPoint(aPoints.Screen.X, aPoints.Screen.Y, lHit),
    lPreviousFailures, 'Manager ElementProviderFromPoint') or (lHit = nil) or
    not Supports(lHit, IRawElementProviderSimple, aResolution.HitProvider) then
  begin
    CaptureHoverMiss(aControl, lTargetControl, aProvider, aPoints.Client, aResolution);
    Exit;
  end;

  if ProvidersAreSame(aProvider, aResolution.HitProvider) or ProviderIsGrid(aResolution.HitProvider) or
    ProviderSupportsPattern(aResolution.HitProvider, UIA_GridItemPatternId) then
  begin
    aResolution.HitProvider := nil;
    CaptureHoverMiss(aControl, lTargetControl, aProvider, aPoints.Client, aResolution);
    Exit;
  end;

  aResolution.Announcement := ProviderHoverResolutionText(aResolution.HitProvider);
  Result := aResolution.Announcement <> '';
  if Result then
  begin
    aResolution.HasLeafBounds := TryGetVclLeafProviderBounds(aResolution.HitProvider, aResolution.LeafBounds);
  end else begin
    CaptureHoverMiss(aControl, lTargetControl, aProvider, aPoints.Client, aResolution);
  end;
end;

function TryGetFocusedGridCell(const aProvider: IRawElementProviderSimple; out aCol: Integer;
  out aRow: Integer): Boolean;
var
  lCell: IGridItemProvider;
  lFocus: IRawElementProviderFragment;
  lRoot: IRawElementProviderFragmentRoot;
begin
  aCol := 0;
  aRow := 0;
  Result := False;
  if not ProviderIsGrid(aProvider) or not Supports(aProvider, IRawElementProviderFragmentRoot, lRoot) then
  begin
    Exit;
  end;

  if not TryReadProviderFocus(lRoot, lFocus) or (lFocus = nil) or not Supports(lFocus, IGridItemProvider, lCell) then
  begin
    Exit;
  end;

  if (lCell.Get_Column(aCol) <> S_OK) or (lCell.Get_Row(aRow) <> S_OK) then
  begin
    Exit;
  end;

  Result := True;
end;

function TryGetGridCell(aControl: TControl; const aProvider: IRawElementProviderSimple; out aCol: Integer;
  out aRow: Integer): Boolean;
begin
  aCol := 0;
  aRow := 0;
  if aControl is TStringGrid then
  begin
    aCol := TStringGrid(aControl).Col;
    aRow := TStringGrid(aControl).Row;
    Exit(True);
  end;

  Result := TryGetFocusedGridCell(aProvider, aCol, aRow);
end;

function IsGridNavigationKey(aKey: WPARAM): Boolean;
begin
  case Integer(aKey) of
    VK_LEFT, VK_UP, VK_RIGHT, VK_DOWN, VK_HOME, VK_END, VK_PRIOR, VK_NEXT:
      Result := True;
  else
    Result := False;
  end;
end;

function IsListBoxNavigationKey(aKey: WPARAM): Boolean;
begin
  case Integer(aKey) of
    VK_LEFT, VK_UP, VK_RIGHT, VK_DOWN, VK_HOME, VK_END, VK_PRIOR, VK_NEXT:
      Result := True;
  else
    Result := False;
  end;
end;

function ListBoxMessageMayChangeSelection(const aMessage: TMessage): Boolean;
begin
  case aMessage.Msg of
    WM_KEYDOWN, WM_CHAR, WM_LBUTTONDOWN, WM_LBUTTONUP, WM_LBUTTONDBLCLK, CM_CHANGED, CN_COMMAND,
    LB_ADDSTRING, LB_INSERTSTRING, LB_DELETESTRING, LB_SELITEMRANGEEX, LB_RESETCONTENT, LB_SETSEL,
    LB_SETCURSEL, LB_SELITEMRANGE, LB_SETCOUNT:
      Result := True;
  else
    Result := False;
  end;
end;

function ListBoxCurrentItemText(aListBox: TCustomListBox): string;
var
  lItemIndex: Integer;
begin
  Result := '';
  if aListBox = nil then
  begin
    Exit;
  end;

  lItemIndex := aListBox.ItemIndex;
  if (lItemIndex < 0) or (lItemIndex >= aListBox.Items.Count) then
  begin
    Exit;
  end;

  Result := TAccessibilityText.Clean(aListBox.Items[lItemIndex]);
end;

function ControlDescription(aControl: TControl): string;
begin
  if aControl = nil then
  begin
    Exit('nil');
  end;

  Result := Format('%s(%s)', [aControl.Name, aControl.ClassName]);
end;


function SameUiaRect(const aLeft: UiaRect; const aRight: UiaRect): Boolean;
begin
  Result := (aLeft.Left = aRight.Left) and (aLeft.Top = aRight.Top) and
    (aLeft.Width = aRight.Width) and (aLeft.Height = aRight.Height);
end;

function UiaRectVariant(const aBounds: UiaRect): OleVariant;
begin
  Result := VarArrayCreate([0, 3], varDouble);
  Result[0] := aBounds.Left;
  Result[1] := aBounds.Top;
  Result[2] := aBounds.Width;
  Result[3] := aBounds.Height;
end;


end.
