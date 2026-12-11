unit MaxLogic.Accessibility.Msaa.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Msaa')]
  TAccessibilityMsaaTests = class
  private
    fDefaultActionCalls: Integer;
    procedure RecordDefaultAction(aSender: TObject);
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
    [Test]
    procedure MsaaHitTestReturnsPageControlTabHeader;
    [Test]
    procedure MsaaPageControlTabHeaderExposesSelectionStateAndDefaultAction;
    [Test]
    [Category('Msaa,A11y180')]
    [TestCase('Virtual speed button', 'True')]
    [TestCase('Windowed button fragment', 'False')]
    procedure MsaaButtonDefaultActionInvokesTheControl(aVirtual: Boolean);
    [Test]
    [Category('Msaa,A11y180')]
    [TestCase('Virtual on disabled HWND', 'True,modal')]
    [TestCase('Windowed on disabled HWND', 'False,modal')]
    [TestCase('Virtual on disabled panel', 'True,panel')]
    [TestCase('Windowed on disabled panel', 'False,panel')]
    [TestCase('Hidden virtual', 'True,hidden')]
    [TestCase('Hidden windowed', 'False,hidden')]
    [TestCase('Virtual on inactive tab', 'True,tab')]
    [TestCase('Windowed on inactive tab', 'False,tab')]
    procedure RetainedButtonActionsRefuseUnreachableControls(aVirtual: Boolean; const aBlock: string);
    [Test]
    [Category('Msaa,A11y180')]
    procedure GroupedSpeedButtonDefaultActionTogglesAndClicks;
    [Category('Msaa,QueuedInvoke')]
    [TestCase('UIA', 'False')]
    [TestCase('MSAA', 'True')]
    procedure ButtonInvokeReturnsBeforeModalClick(aUseMsaa: Boolean);
    [Category('Msaa,QueuedInvoke')]
    [TestCase('UIA destroyed', 'False,destroy')]
    [TestCase('MSAA destroyed', 'True,destroy')]
    [TestCase('UIA disabled', 'False,disable')]
    [TestCase('MSAA disabled', 'True,disable')]
    [TestCase('UIA uninstall', 'False,uninstall')]
    [TestCase('MSAA uninstall', 'True,uninstall')]
    procedure QueuedButtonInvokeDropsUnavailableTarget(aUseMsaa: Boolean; const aChange: string);
    [Category('Msaa,QueuedInvoke,PostedInvoke')]
    [TestCase('CheckSynchronize', 'False')]
    [TestCase('WaitFor', 'True')]
    procedure QueuedInvokeWaitsForPostedMessages(aWaitFor: Boolean);
    [Test]
    [Category('Msaa,QueuedInvoke,PostedInvoke')]
    procedure QueuedInvokesRunInOrderAndReleaseTheThrowingEntry;
    [Test]
    [Category('Msaa,QueuedInvoke,PostedInvoke')]
    procedure UninstallReleasesPendingInvokeBeforeMessageDispatch;
    [Test]
    [Category('Msaa,QueuedInvoke,PostedInvoke,InvokePostFailure')]
    procedure InvokeReportsPostMessageFailure;
    [Test]
    [Category('Msaa,QueuedInvoke,InvokeRepair')]
    procedure LaterInvokeRecoversADiscardedMessageInOrder;
    [Test]
    [Category('Msaa,QueuedInvoke,InvokeRepair')]
    procedure OffMainInvokeReturnsWrongThread;
    [Test]
    [Category('Msaa,QueuedInvoke,InvokeRepair')]
    procedure UninstallFromClickDropsLaterInvokes;
    [Test]
    [Category('Msaa,QueuedInvoke,InvokeRepair')]
    procedure ModalClickDispatchesNestedInvokeOnce;
    [Test]
    procedure MsaaGetChildReturnsFailureForProviderExceptions;
    [TestCase('Value', 'False')]
    [TestCase('Focus', 'True')]
    [Category('ProviderBoundaryFailures,ProviderBoundaryComFailures')]
    procedure MsaaQueryFailuresClearOutputs(aFocus: Boolean);
    [TestCase('Focus', 'True')]
    [TestCase('Default action', 'False')]
    [Category('ProviderBoundaryFailures,ProviderBridgeFailures')]
    procedure MsaaBridgePreservesUnderlyingProviderFailure(aFocus: Boolean);
    [Test]
    [Category('ProviderBoundaryFailures,ProviderBridgeFailures')]
    procedure MsaaHandoutFailureClearsResultAndNextRequestSucceeds;
    [Test]
    procedure MsaaChildNavigationDoesNotAliasReceiverAndOutParameter;
    [Test]
    procedure MsaaChildEnumerationUsesDirectProviderChildren;
    [Test]
    [Category('Msaa,A11Y203')]
    procedure MsaaNavigationMatchesLiveFrameworkChildOrder;
    [Test]
    [Category('Msaa,A11Y203')]
    procedure FrameworkKeyboardKeysReflectTheLiveCommandAndMnemonic;
    [Test]
    [Category('A11y190Integration')]
    procedure MaskedShortcutTextUsesTheProcessPolicy;
    [Test]
    [Category('A11y190Integration')]
    procedure ChecklistBooleanFlagDoesNotMaskItemNames;
    [Test]
    procedure MsaaFocusUsesDirectFocusedItemProvider;
    [Test]
    procedure MsaaFocusReturnsCurrentStringGridCell;
    [Category('Msaa,A11Y195')]
    [TestCase('Framework objects and active menus', 'Framework')]
    [TestCase('Toolbar clicked then edit focused', 'Toolbar')]
    [TestCase('Toolbar on inactive form', 'InactiveToolbar')]
    [TestCase('Main menu with open submenu', 'Submenu')]
    [TestCase('Closed main menu', 'ClosedMenu')]
    [TestCase('Retained action root during destruction', 'Destroying')]
    procedure MsaaFocusAgreesWithStateAcrossFrameworkObjects(const aScenario: string);
    [Category('Msaa,A11Y218,A11Y218MenuEntry')]
    [TestCase('Alt', 'Alt')]
    [TestCase('F10', 'F10')]
    [TestCase('Alt plus letter', 'Accelerator')]
    [TestCase('Mouse click', 'Mouse')]
    procedure MsaaMainMenuFocusEventMatchesImmediateState(const aInput: string);
    [Test]
    [Category('Msaa,A11Y218,WindowRoots')]
    procedure MsaaMainMenuSelectionLosesFocusBehindForegroundWindow;
    [Test]
    [Category('A11Y195')]
    procedure MsaaFocusDistinguishesUnfocusedLeafFromFocusedSelf;
    [Test]
    [Category('A11Y195')]
    procedure MsaaFocusReturnsSelfForFocusedFormWindow;
    [Category('A11Y195')]
    [TestCase('Form edit', 'Edit')]
    [TestCase('Form combo box', 'ComboBox')]
    [TestCase('Panel button', 'Panel')]
    [TestCase('Tab sheet button', 'TabSheet')]
    [TestCase('Grid with no visible rows', 'NoRows')]
    [TestCase('Grid with current row out of view', 'Scrolled')]
    [TestCase('Unrelated subtree', 'Unrelated')]
    [TestCase('Other form active', 'OtherForm')]
    procedure MsaaFocusTracksFocusedDescendantWindow(const aCase: string);
    [Test]
    procedure MsaaCheckboxAndRadioExposePlatformRoleAndState;
    [Test]
    procedure MsaaStateReadsDirectStatePropertiesWithoutPatternProbes;
    [Test]
    procedure MsaaCommonSpeechPropertiesUseDirectProviderAccess;
    [Test]
    procedure MsaaVclCaptionAndHelpStayCurrent;
    [Test]
    [Category('Msaa,A11y190')]
    procedure MsaaMaskedEditExposesProtectedStateAndGuardsText;
    [Test]
    procedure MsaaLocationUsesDirectProviderGeometry;
    [Test]
    procedure MsaaHitTestUsesDirectProviderRootAccess;
    [Test]
    procedure MsaaHitTestMissUsesDirectProviderRootAccess;
    [Test]
    procedure MsaaHitTestUsesDirectNestedProviderRootAccess;
    [Test]
    procedure MsaaDirectAccessIsResolvedOncePerAccessibleWrapper;
    [Test]
    procedure MsaaObjectCacheReusesWrapperUntilCleared;
    [Test]
    [Category('Msaa,A11Y242')]
    procedure ProviderDisconnectReleasesCrossApartmentMsaaStub;
    [Test]
    [Category('Msaa,A11Y242')]
    procedure ProviderDisconnectDetachesInApartmentMsaaWrapper;
    [Test]
    [Category('Msaa,A11Y242')]
    procedure DetachFromParentWithoutDisconnectDetachesMsaaWrapper;
    [Category('Msaa,A11Y245')]
    [TestCase('Grid cell', 'False')]
    [TestCase('List item', 'True')]
    procedure AdapterRemovalWithoutDisconnectCutsCrossApartmentMsaaStub(aListItem: Boolean);
  end;

implementation

uses
  System.Actions, System.Classes, System.Diagnostics, System.IOUtils, System.SyncObjs, System.SysUtils, System.Types,
  System.TypInfo, System.UITypes, System.Variants,
  Winapi.ActiveX, Winapi.Messages, Winapi.oleacc, Winapi.Windows,
  Vcl.ActnCtrls, Vcl.ActnList, Vcl.ActnMan, Vcl.ActnMenus, Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.Controls,
  Vcl.ExtCtrls, Vcl.Forms, Vcl.Grids, Vcl.Menus, Vcl.StdCtrls,
  AdvGrid,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Manager, MaxLogic.Accessibility.Msaa,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.TestProcessState,
  MaxLogic.Accessibility.TmsAdvStringGridAdapters, MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.UiaClientHarness, MaxLogic.Accessibility.VclAdapters;

const
  cQueueModalInvoke = WM_APP + $42;

type
  TCheckListWithPasswordFlag = class(TCheckListBox)
  private
    fPasswordMode: Boolean;
  published
    property PasswordMode: Boolean read fPasswordMode write fPasswordMode;
  end;

  TMsaaFocusMainMenu = class(TActionMainMenuBar)
  public
    procedure Start;
    procedure Stop;
  end;

  TMsaaFocusPopup = class(TCustomActionPopupMenu)
  public
    procedure Start(aRoot: TCustomActionMenuBar = nil);
    destructor Destroy; override;
  end;

  TMsaaToolbarButtonAccess = class(TCustomButtonControl);
  TMsaaWinControlAccess = class(TWinControl);

  TQueuedInvokeProbe = class(TComponent)
  private
    fClickCount: Integer;
    fClickThread: TThreadID;
    fDialog: TForm;
    fExceptionText: string;
    fOrder: string;
    fModalClosePosted: Boolean;
    fModalInvoke: IInvokeProvider;
    fModalInvokeResult: HResult;
    fModalWndProc: TWndMethod;
    fClickCountAtModalReturn: Integer;
    fUninstallOnFirstClick: Boolean;
    fWatchedButton: TSpeedButton;
    fRaiseOnFirstClick: Boolean;
    fModalResult: Integer;
    fReleased: Boolean;
    procedure CloseDialogAfterShow(aSender: TObject);
    procedure DialogWindowProc(var aMessage: TMessage);
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    procedure Click(aSender: TObject);
    procedure RecordException(aSender: TObject; aException: Exception);
    procedure WatchButton(aButton: TSpeedButton);
    property ClickOrder: string read fOrder;
    property ClickCountAtModalReturn: Integer read fClickCountAtModalReturn;
    property ModalInvoke: IInvokeProvider write fModalInvoke;
    property ModalInvokeResult: HResult read fModalInvokeResult;
    property UninstallOnFirstClick: Boolean write fUninstallOnFirstClick;
    property ModalClosePosted: Boolean read fModalClosePosted;
    property RaiseOnFirstClick: Boolean read fRaiseOnFirstClick write fRaiseOnFirstClick;
    property ClickCount: Integer read fClickCount;
    property ClickThread: TThreadID read fClickThread;
    property Dialog: TForm read fDialog write fDialog;
    property ExceptionText: string read fExceptionText;
    property ModalResult: Integer read fModalResult;
    property Released: Boolean read fReleased;
  end;

  TFailingMsaaChildProvider = class(TAccessibilityProviderRoot)
  protected
    procedure PrepareChildrenForNavigation; override;
  public
    constructor Create;
  end;

  TFailingMsaaBridgeRoot = class(TAccessibilityProviderRoot)
  private
    fChild: IAccessibilityProviderNode;
    fFail: Boolean;
  protected
    function DoGetFocus(out aProvider: IRawElementProviderFragment): HResult; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
  public
    constructor Create;
    property Fail: Boolean read fFail write fFail;
  end;

  TDirectFocusedMsaaRootProvider = class(TAccessibilityProviderRoot, IAccessibilityFocusedItemProvider)
  private
    fFocusedProvider: IAccessibilityProviderNode;
    fRaiseOnQuery: Boolean;
    fRootGetFocusCount: Integer;
  protected
    function DoGetFocus(out aProvider: IRawElementProviderFragment): HResult; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
  public
    constructor Create;
    function RootGetFocusCount: Integer;
    function TryGetFocusedItem(out aProvider: IRawElementProviderSimple; out aName: string): Boolean;
    property RaiseOnQuery: Boolean read fRaiseOnQuery write fRaiseOnQuery;
  end;

  TCountingMsaaStateProvider = class(TAccessibilityProviderNode)
  private
    fPatternProbeCount: Integer;
    fSelectionPropertyProbeCount: Integer;
    fTogglePropertyProbeCount: Integer;
  protected
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    constructor Create;
    function PatternProbeCount: Integer;
    function SelectionPropertyProbeCount: Integer;
    function TogglePropertyProbeCount: Integer;
  end;

  TCountingDirectAccessProvider = class(TObject, IInterface, IRawElementProviderSimple,
    IAccessibilityProviderDirectAccess)
  private
    fDirectAccessQueryCount: Integer;
    fFailHandout: Boolean;
  protected
    function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
  public
    function DirectAccessQueryCount: Integer;
    function Get_HostRawElementProvider(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_ProviderOptions(out aRetVal: ProviderOptions): HResult; stdcall;
    function GetPatternProvider(aPatternId: PATTERNID; out aRetVal: IUnknown): HResult; stdcall;
    function GetPropertyValue(aPropertyId: PROPERTYID; out aRetVal: OleVariant): HResult; stdcall;
    procedure ResetDirectAccessQueryCount;
    property FailHandout: Boolean read fFailHandout write fFailHandout;
    function SupportsPatternDirect(aPatternId: PATTERNID): Boolean;
    function TryGetIntegerProperty(aPropertyId: PROPERTYID; out aValue: Integer): Boolean;
    function TryGetNativeWindowHandle(out aValue: HWND): Boolean;
    function TryGetStringProperty(aPropertyId: PROPERTYID; out aValue: string): Boolean;
    function TryGetValueText(out aValue: string): Boolean;
  end;

constructor TFailingMsaaChildProvider.Create;
begin
  inherited CreateNode([1], 0, nil, nil);
end;

constructor TFailingMsaaBridgeRoot.Create;
begin
  inherited CreateNode([916], 0, nil, nil);
  fChild := TAccessibilityProviderFactory.CreateFragment([917]);
  AddChild(fChild);
end;

function TFailingMsaaBridgeRoot.DoGetFocus(out aProvider: IRawElementProviderFragment): HResult;
begin
  aProvider := fChild.FragmentProvider;
  if fFail then
  begin
    raise EInvalidOperation.Create('Synthetic fragment focus failure.');
  end;
  Result := S_OK;
end;

function TFailingMsaaBridgeRoot.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  if fFail then
  begin
    raise EInvalidOperation.Create('Synthetic default action pattern failure.');
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

constructor TDirectFocusedMsaaRootProvider.Create;
begin
  inherited CreateNode([914], 0, nil, nil);
  fFocusedProvider := TAccessibilityProviderFactory.CreateFragment([915]);
  fFocusedProvider.SetProperty(UIA_NamePropertyId, 'Focused child');
  AddChild(fFocusedProvider);
end;

function TDirectFocusedMsaaRootProvider.DoGetFocus(out aProvider: IRawElementProviderFragment): HResult;
begin
  Inc(fRootGetFocusCount);
  aProvider := nil;
  Result := S_OK;
end;

function TDirectFocusedMsaaRootProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  if fRaiseOnQuery then
  begin
    raise EInvalidOperation.Create('Synthetic MSAA value failure.');
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TDirectFocusedMsaaRootProvider.RootGetFocusCount: Integer;
begin
  Result := fRootGetFocusCount;
end;

function TDirectFocusedMsaaRootProvider.TryGetFocusedItem(out aProvider: IRawElementProviderSimple;
  out aName: string): Boolean;
begin
  aProvider := fFocusedProvider.RawElementProvider;
  if fRaiseOnQuery then
  begin
    raise EInvalidOperation.Create('Synthetic MSAA focus failure.');
  end;
  aName := 'Focused child';
  Result := True;
end;

constructor TCountingMsaaStateProvider.Create;
begin
  inherited CreateNode([932], 0, nil, nil);
end;

function TCountingMsaaStateProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Inc(fPatternProbeCount);
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TCountingMsaaStateProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_ControlTypePropertyId:
      aValue := UIA_CheckBoxControlTypeId;
    UIA_HasKeyboardFocusPropertyId:
      aValue := False;
    UIA_IsEnabledPropertyId:
      aValue := True;
    UIA_IsKeyboardFocusablePropertyId:
      aValue := True;
    UIA_IsOffscreenPropertyId:
      aValue := False;
    UIA_SelectionItemIsSelectedPropertyId:
      begin
        Inc(fSelectionPropertyProbeCount);
        Result := False;
      end;
    UIA_ToggleToggleStatePropertyId:
      begin
        Inc(fTogglePropertyProbeCount);
        aValue := Integer(ToggleState_On);
      end;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

function TCountingMsaaStateProvider.PatternProbeCount: Integer;
begin
  Result := fPatternProbeCount;
end;

function TCountingMsaaStateProvider.SelectionPropertyProbeCount: Integer;
begin
  Result := fSelectionPropertyProbeCount;
end;

function TCountingMsaaStateProvider.TogglePropertyProbeCount: Integer;
begin
  Result := fTogglePropertyProbeCount;
end;

function TCountingDirectAccessProvider._AddRef: Integer;
begin
  Result := -1;
end;

function TCountingDirectAccessProvider._Release: Integer;
begin
  Result := -1;
end;

function TCountingDirectAccessProvider.DirectAccessQueryCount: Integer;
begin
  Result := fDirectAccessQueryCount;
end;

function TCountingDirectAccessProvider.Get_HostRawElementProvider(out aRetVal: IRawElementProviderSimple): HResult;
begin
  aRetVal := nil;
  Result := S_FALSE;
end;

function TCountingDirectAccessProvider.Get_ProviderOptions(out aRetVal: ProviderOptions): HResult;
begin
  aRetVal := ProviderOptions_ServerSideProvider;
  Result := S_OK;
end;

function TCountingDirectAccessProvider.GetPatternProvider(aPatternId: PATTERNID; out aRetVal: IUnknown): HResult;
begin
  aRetVal := nil;
  Result := S_OK;
end;

function TCountingDirectAccessProvider.GetPropertyValue(aPropertyId: PROPERTYID; out aRetVal: OleVariant): HResult;
begin
  aRetVal := Unassigned;
  Result := S_OK;
end;

function TCountingDirectAccessProvider.QueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if fFailHandout and IsEqualGUID(IID, IAccessibilityProviderNodeInternal) then
  begin
    raise EInvalidOperation.Create('Synthetic MSAA handout failure.');
  end;

  if GetInterface(IID, Obj) then
  begin
    if IsEqualGUID(IID, GetTypeData(TypeInfo(IAccessibilityProviderDirectAccess))^.Guid) then
    begin
      Inc(fDirectAccessQueryCount);
    end;

    Exit(S_OK);
  end;

  Result := E_NOINTERFACE;
end;

procedure TCountingDirectAccessProvider.ResetDirectAccessQueryCount;
begin
  fDirectAccessQueryCount := 0;
end;

function TCountingDirectAccessProvider.SupportsPatternDirect(aPatternId: PATTERNID): Boolean;
begin
  Result := aPatternId = UIA_TogglePatternId;
end;

function TCountingDirectAccessProvider.TryGetIntegerProperty(aPropertyId: PROPERTYID; out aValue: Integer): Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_ControlTypePropertyId:
      aValue := UIA_CheckBoxControlTypeId;
    UIA_HasKeyboardFocusPropertyId:
      aValue := 0;
    UIA_IsEnabledPropertyId:
      aValue := 1;
    UIA_IsKeyboardFocusablePropertyId:
      aValue := 1;
    UIA_IsOffscreenPropertyId:
      aValue := 0;
    UIA_SelectionItemIsSelectedPropertyId:
      begin
        aValue := 0;
        Result := False;
      end;
    UIA_ToggleToggleStatePropertyId:
      aValue := Integer(ToggleState_On);
  else
    aValue := 0;
    Result := False;
  end;
end;

function TCountingDirectAccessProvider.TryGetNativeWindowHandle(out aValue: HWND): Boolean;
begin
  aValue := 0;
  Result := False;
end;

function TCountingDirectAccessProvider.TryGetStringProperty(aPropertyId: PROPERTYID; out aValue: string): Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_HelpTextPropertyId:
      aValue := 'Synthetic help';
    UIA_NamePropertyId:
      aValue := 'Synthetic checkbox';
  else
    aValue := '';
    Result := False;
  end;
end;

function TCountingDirectAccessProvider.TryGetValueText(out aValue: string): Boolean;
begin
  aValue := 'Synthetic value';
  Result := True;
end;

procedure CreateCountingDirectAccessProvider(out aProvider: TCountingDirectAccessProvider;
  out aSimple: IRawElementProviderSimple);
begin
  aProvider := TCountingDirectAccessProvider.Create;
  try
    aSimple := aProvider as IRawElementProviderSimple;
  except
    aProvider.Free;
    aProvider := nil;
    raise;
  end;
end;

procedure TFailingMsaaChildProvider.PrepareChildrenForNavigation;
begin
  raise Exception.Create('Synthetic provider failure while navigating MSAA children.');
end;

function FragmentFromProvider(const aProvider: IAccessibilityProviderNode): IRawElementProviderFragment;
begin
  Result := nil;
  Assert.IsTrue(Supports(aProvider.RawElementProvider, IRawElementProviderFragment, Result));
end;

function FirstChild(const aFragment: IRawElementProviderFragment): IRawElementProviderFragment;
begin
  Result := nil;
  Assert.AreEqual(S_OK, aFragment.Navigate(NavigateDirection_FirstChild, Result));
  Assert.IsNotNull(Result);
end;

function NextSibling(const aFragment: IRawElementProviderFragment): IRawElementProviderFragment;
begin
  Result := nil;
  Assert.AreEqual(S_OK, aFragment.Navigate(NavigateDirection_NextSibling, Result));
  Assert.IsNotNull(Result);
end;

function SimpleProvider(const aFragment: IRawElementProviderFragment): IRawElementProviderSimple;
begin
  Result := nil;
  Assert.IsTrue(Supports(aFragment, IRawElementProviderSimple, Result));
end;

function AccessibleFromDispatch(const aDispatch: IDispatch): IAccessible;
begin
  Result := nil;
  Assert.IsTrue(Supports(aDispatch, IAccessible, Result));
end;

function AccessibleFromObjectResult(aResult: LRESULT; aWParam: WPARAM): IAccessible;
begin
  Result := nil;
  Assert.IsTrue(aResult <> 0, 'MSAA WM_GETOBJECT did not return an object result.');
  Assert.AreEqual<HRESULT>(S_OK,
    ObjectFromLresult(aResult, IID_IAccessible, aWParam, Result));
  Assert.IsNotNull(Result);
end;

function SameAccessibleIdentity(const aFirst: IAccessible; const aSecond: IAccessible): Boolean;
var
  lFirstIdentity: IUnknown;
  lSecondIdentity: IUnknown;
begin
  lFirstIdentity := aFirst as IUnknown;
  lSecondIdentity := aSecond as IUnknown;
  Result := Pointer(lFirstIdentity) = Pointer(lSecondIdentity);
end;

function AccessibleFromProviderWithCache(const aProvider: IRawElementProviderSimple;
  var aCachedAccessible: IAccessible): IAccessible;
const
  cObjIdClient = LPARAM(OBJID_CLIENT);
var
  lResult: Winapi.Windows.LRESULT;
begin
  Assert.IsTrue(TAccessibilityMsaaBridge.TryHandleGetObject(0, cObjIdClient, aProvider, aCachedAccessible,
    lResult));
  Result := AccessibleFromObjectResult(lResult, 0);
end;

function AccessibleName(const aAccessible: IAccessible): string;
var
  lName: WideString;
begin
  lName := '';
  Assert.AreEqual(S_OK, aAccessible.Get_accName(CHILDID_SELF, lName));
  Result := string(lName);
end;

function AccessibleRole(const aAccessible: IAccessible): Integer;
var
  lRole: OleVariant;
begin
  lRole := Unassigned;
  Assert.AreEqual(S_OK, aAccessible.Get_accRole(CHILDID_SELF, lRole));
  Result := Integer(lRole);
end;

function AccessibleState(const aAccessible: IAccessible): Integer;
var
  lState: OleVariant;
begin
  lState := Unassigned;
  Assert.AreEqual(S_OK, aAccessible.Get_accState(CHILDID_SELF, lState));
  Result := Integer(lState);
end;

function AccessibleHitTestAt(const aAccessible: IAccessible; const aPoint: TPoint): IAccessible;
var
  lHit: OleVariant;
  lHitDispatch: IDispatch;
begin
  lHit := Unassigned;
  Assert.AreEqual(S_OK, aAccessible.accHitTest(aPoint.X, aPoint.Y, lHit));
  Assert.AreEqual(varDispatch, VarType(lHit));

  lHitDispatch := IDispatch(TVarData(lHit).VDispatch);
  Result := AccessibleFromDispatch(lHitDispatch);
end;

procedure TAccessibilityMsaaTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAccessibilityMsaaTests.MsaaHitTestReturnsPageControlTabHeader;
var
  lAccessible: IAccessible;
  lForm: TForm;
  lHit: OleVariant;
  lHitAccessible: IAccessible;
  lHitDispatch: IDispatch;
  lPageControl: TPageControl;
  lProvider: IAccessibilityProviderNode;
  lTabOrders: TTabSheet;
  lTabRect: TRect;
  lTabTms: TTabSheet;
  lPoint: TPoint;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 360, 200);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'Orders';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lPageControl.ActivePage := lTabOrders;
    lForm.HandleNeeded;
    lPageControl.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);

    lTabRect := lPageControl.TabRect(lTabTms.TabIndex);
    lPoint := lPageControl.ClientToScreen(lTabRect.CenterPoint);
    lHit := Unassigned;
    Assert.AreEqual(S_OK, lAccessible.accHitTest(lPoint.X, lPoint.Y, lHit));
    Assert.AreEqual(varDispatch, VarType(lHit));

    lHitDispatch := IDispatch(TVarData(lHit).VDispatch);
    lHitAccessible := AccessibleFromDispatch(lHitDispatch);
    Assert.AreEqual('TMS grid', AccessibleName(lHitAccessible));
    Assert.AreEqual(ROLE_SYSTEM_PAGETAB, AccessibleRole(lHitAccessible));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaPageControlTabHeaderExposesSelectionStateAndDefaultAction;
var
  lAccessible: IAccessible;
  lDefaultAction: WideString;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lOrdersAccessible: IAccessible;
  lOrdersRect: TRect;
  lPageControl: TPageControl;
  lProvider: IAccessibilityProviderNode;
  lState: Integer;
  lTabOrders: TTabSheet;
  lTabTms: TTabSheet;
  lTmsAccessible: IAccessible;
  lTmsRect: TRect;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 360, 200);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'Orders';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lPageControl.ActivePage := lTabOrders;
    lForm.HandleNeeded;
    lPageControl.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);

    lOrdersRect := lPageControl.TabRect(lTabOrders.TabIndex);
    lOrdersAccessible := AccessibleHitTestAt(lAccessible, lPageControl.ClientToScreen(lOrdersRect.CenterPoint));
    Assert.AreEqual('Orders', AccessibleName(lOrdersAccessible));
    lState := AccessibleState(lOrdersAccessible);
    Assert.IsTrue((lState and STATE_SYSTEM_SELECTABLE) <> 0);
    Assert.IsTrue((lState and STATE_SYSTEM_SELECTED) <> 0);

    lTmsRect := lPageControl.TabRect(lTabTms.TabIndex);
    lTmsAccessible := AccessibleHitTestAt(lAccessible, lPageControl.ClientToScreen(lTmsRect.CenterPoint));
    Assert.AreEqual('TMS grid', AccessibleName(lTmsAccessible));
    lState := AccessibleState(lTmsAccessible);
    Assert.IsTrue((lState and STATE_SYSTEM_SELECTABLE) <> 0);
    Assert.IsTrue((lState and STATE_SYSTEM_SELECTED) = 0);

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lDefaultAction := '';
      Assert.AreEqual(S_OK, lTmsAccessible.Get_accDefaultAction(CHILDID_SELF, lDefaultAction));
      Assert.AreEqual('Switch', string(lDefaultAction));
      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount,
        'MSAA tab default action should use direct pattern support checks for framework providers.');
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;

    Assert.AreEqual(S_OK, lTmsAccessible.accDoDefaultAction(CHILDID_SELF));
    Assert.AreSame(lTabTms, lPageControl.ActivePage);
    Assert.IsTrue((AccessibleState(lTmsAccessible) and STATE_SYSTEM_SELECTED) <> 0);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.RecordDefaultAction(aSender: TObject);
begin
  Assert.IsNotNull(aSender);
  Inc(fDefaultActionCalls);
end;

procedure TAccessibilityMsaaTests.MsaaButtonDefaultActionInvokesTheControl(aVirtual: Boolean);
var
  lAccessible: IAccessible;
  lButton: TButton;
  lChildDispatch: IDispatch;
  lControl: TControl;
  lDefaultAction: WideString;
  lForm: TForm;
  lProvider: IAccessibilityProviderNode;
  lRoot: IAccessible;
  lSpeedButton: TSpeedButton;
begin
  fDefaultActionCalls := 0;
  lForm := TForm.Create(nil);
  try
    if aVirtual then
    begin
      lSpeedButton := TSpeedButton.Create(lForm);
      lSpeedButton.Caption := 'Apply';
      lSpeedButton.OnClick := RecordDefaultAction;
      lControl := lSpeedButton;
    end else begin
      lButton := TButton.Create(lForm);
      lButton.Caption := 'Apply';
      lButton.OnClick := RecordDefaultAction;
      lControl := lButton;
    end;
    lControl.Parent := lForm;
    lForm.Show;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lRoot := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
    Assert.AreEqual(S_OK, lRoot.Get_accChild(1, lChildDispatch));
    lAccessible := AccessibleFromDispatch(lChildDispatch);
    Assert.AreEqual('Apply', AccessibleName(lAccessible));

    Assert.AreEqual(S_OK, lAccessible.accDoDefaultAction(CHILDID_SELF),
      'UI Automation uses the MSAA default action for the proxied button.');
    Assert.AreEqual(S_OK, lAccessible.accDoDefaultAction(CHILDID_SELF));
    DispatchPostedInvokes;
    Assert.AreEqual(2, fDefaultActionCalls);
    Assert.AreEqual(S_OK, lAccessible.Get_accDefaultAction(CHILDID_SELF, lDefaultAction));
    Assert.AreEqual('Press', string(lDefaultAction));

    lControl.Enabled := False;
    Assert.AreEqual(DISP_E_MEMBERNOTFOUND, lAccessible.accDoDefaultAction(CHILDID_SELF));
    Assert.AreEqual(DISP_E_MEMBERNOTFOUND, lAccessible.Get_accDefaultAction(CHILDID_SELF, lDefaultAction));
    Assert.AreEqual('', string(lDefaultAction));
    Assert.AreEqual(2, fDefaultActionCalls);
    Assert.AreEqual(E_INVALIDARG, lAccessible.accDoDefaultAction(1));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.RetainedButtonActionsRefuseUnreachableControls(aVirtual: Boolean;
  const aBlock: string);
var
  lAccessible: IAccessible;
  lButton: TButton;
  lControl: TControl;
  lDefaultAction: WideString;
  lDoResult: HRESULT;
  lForm: TForm;
  lGetResult: HRESULT;
  lInvoke: IInvokeProvider;
  lInvokeResult: HRESULT;
  lLookup: IAccessibilityVclProviderLookup;
  lOtherPage: TTabSheet;
  lPage: TTabSheet;
  lPageControl: TPageControl;
  lPanel: TPanel;
  lPattern: IUnknown;
  lRaw: IRawElementProviderSimple;
  lSpeedButton: TSpeedButton;
  lToggle: IToggleProvider;
  lToggleResult: HRESULT;
begin
  fDefaultActionCalls := 0;
  lForm := TForm.Create(nil);
  try
    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.Align := alClient;
    lPage := TTabSheet.Create(lForm);
    lPage.Caption := 'Actions';
    lPage.PageControl := lPageControl;
    lOtherPage := TTabSheet.Create(lForm);
    lOtherPage.Caption := 'Another page';
    lOtherPage.PageControl := lPageControl;
    lPageControl.ActivePage := lPage;
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lPage;
    lPanel.Align := alClient;
    if aVirtual then
    begin
      lSpeedButton := TSpeedButton.Create(lForm);
      lSpeedButton.Caption := 'Apply';
      lSpeedButton.GroupIndex := 1;
      lSpeedButton.AllowAllUp := True;
      lSpeedButton.OnClick := RecordDefaultAction;
      lControl := lSpeedButton;
    end else begin
      lButton := TButton.Create(lForm);
      lButton.Caption := 'Apply';
      lButton.OnClick := RecordDefaultAction;
      lControl := lButton;
    end;
    lControl.Parent := lPanel;
    lForm.Show;

    Assert.IsTrue(Supports(TAccessibilityVclProviderBuilder.BuildForm(lForm),
      IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lControl, lRaw));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRaw);
    Assert.AreEqual(S_OK, lRaw.GetPatternProvider(UIA_InvokePatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, IInvokeProvider, lInvoke));
    if aVirtual then
    begin
      Assert.AreEqual(S_OK, lRaw.GetPatternProvider(UIA_TogglePatternId, lPattern));
      Assert.IsTrue(Supports(lPattern, IToggleProvider, lToggle));
    end;

    lDefaultAction := '';
    Assert.AreEqual(S_OK, lAccessible.Get_accDefaultAction(CHILDID_SELF, lDefaultAction));
    if aBlock = 'modal' then
    begin
      // ShowModal disables the form's HWND without setting the VCL Enabled property.
      EnableWindow(lForm.Handle, False);
      Assert.IsTrue(lForm.Enabled);
      Assert.IsFalse(IsWindowEnabled(lForm.Handle));
    end else if aBlock = 'panel' then
    begin
      lPanel.Enabled := False;
    end else if aBlock = 'hidden' then
    begin
      lControl.Visible := False;
    end else if aBlock = 'tab' then
    begin
      lPageControl.ActivePage := lOtherPage;
    end else begin
      Assert.Fail('Unknown reachability case: ' + aBlock);
    end;
    Assert.IsTrue(lControl.Enabled);

    lGetResult := lAccessible.Get_accDefaultAction(CHILDID_SELF, lDefaultAction);
    lDoResult := lAccessible.accDoDefaultAction(CHILDID_SELF);
    lInvokeResult := lInvoke.Invoke;
    lToggleResult := UIA_E_ELEMENTNOTAVAILABLE;
    if aVirtual then
    begin
      lToggleResult := lToggle.Toggle;
    end;

    Assert.AreEqual(0, fDefaultActionCalls, 'An unreachable control must receive no clicks.');
    Assert.AreEqual(DISP_E_MEMBERNOTFOUND, lGetResult);
    Assert.AreEqual('', string(lDefaultAction));
    Assert.AreEqual(DISP_E_MEMBERNOTFOUND, lDoResult);
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lInvokeResult);
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lToggleResult);
    if lControl is TSpeedButton then
    begin
      Assert.IsFalse(TSpeedButton(lControl).Down);
    end;
  finally
    if aBlock = 'modal' then
    begin
      EnableWindow(lForm.Handle, True);
    end;
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.GroupedSpeedButtonDefaultActionTogglesAndClicks;
var
  lAccessible: IAccessible;
  lButton: TSpeedButton;
  lForm: TForm;
  lProvider: IAccessibilityProviderNode;
begin
  fDefaultActionCalls := 0;
  lForm := TForm.Create(nil);
  try
    lButton := TSpeedButton.Create(lForm);
    lButton.Caption := 'Pinned';
    lButton.GroupIndex := 1;
    lButton.AllowAllUp := True;
    lButton.OnClick := RecordDefaultAction;
    lButton.Parent := lForm;
    lForm.Show;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(
      SimpleProvider(FirstChild(lProvider.FragmentProvider)));

    Assert.IsFalse(lButton.Down);
    Assert.AreEqual(S_OK, lAccessible.accDoDefaultAction(CHILDID_SELF));
    Assert.AreEqual(1, fDefaultActionCalls);
    Assert.IsTrue(lButton.Down, 'The default action must also change the pressed state.');
  finally
    lForm.Free;
  end;
end;

procedure TQueuedInvokeProbe.Click(aSender: TObject);
begin
  Inc(fClickCount);
  fClickThread := GetCurrentThreadId;
  fOrder := fOrder + IntToStr((aSender as TSpeedButton).Tag);
  if fRaiseOnFirstClick and (fClickCount = 1) then
  begin
    raise EInvalidOperation.Create('queued click test exception');
  end;
  if fUninstallOnFirstClick and (fClickCount = 1) then
  begin
    TAccessibilityManager.Uninstall;
  end;
  if (fDialog <> nil) and (fClickCount = 1) then
  begin
    fDialog.OnShow := CloseDialogAfterShow;
    fModalWndProc := fDialog.WindowProc;
    fDialog.WindowProc := DialogWindowProc;
    try
      fModalResult := fDialog.ShowModal;
      fClickCountAtModalReturn := fClickCount;
    finally
      fDialog.WindowProc := fModalWndProc;
    end;
  end;
end;

procedure TQueuedInvokeProbe.DialogWindowProc(var aMessage: TMessage);
begin
  if aMessage.Msg = cQueueModalInvoke then
  begin
    fModalInvokeResult := fModalInvoke.Invoke;
    fModalClosePosted := PostMessage(fDialog.Handle, WM_CLOSE, 0, 0);
    if not fModalClosePosted then
    begin
      fDialog.ModalResult := mrAbort;
    end;
    aMessage.Result := 0;
    Exit;
  end;
  fModalWndProc(aMessage);
end;

procedure TQueuedInvokeProbe.CloseDialogAfterShow(aSender: TObject);
begin
  if fModalInvoke <> nil then
  begin
    // The window must finish showing before its button can accept an Invoke.
    fModalClosePosted := PostMessage(fDialog.Handle, cQueueModalInvoke, 0, 0);
  end else begin
    fModalClosePosted := PostMessage(fDialog.Handle, WM_CLOSE, 0, 0);
  end;
  if not fModalClosePosted then
  begin
    fDialog.ModalResult := mrAbort;
  end;
end;

procedure TQueuedInvokeProbe.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fWatchedButton) then
  begin
    fWatchedButton := nil;
    fReleased := True;
  end;
end;

procedure TQueuedInvokeProbe.WatchButton(aButton: TSpeedButton);
begin
  fWatchedButton := aButton;
  aButton.FreeNotification(Self);
end;

procedure TQueuedInvokeProbe.RecordException(aSender: TObject; aException: Exception);
begin
  fExceptionText := aException.ClassName + ': ' + aException.Message;
end;

procedure GetButtonActions(aForm: TForm; aButton: TSpeedButton; out aInvoke: IInvokeProvider;
  out aAccessible: IAccessible);
var
  lButtonProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lPattern: IUnknown;
  lRoot: IRawElementProviderSimple;
begin
  Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(aForm, lRoot));
  Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
  Assert.IsTrue(lLookup.TryFindProviderForControl(aButton, lButtonProvider));
  Assert.AreEqual(S_OK, lButtonProvider.GetPatternProvider(UIA_InvokePatternId, lPattern));
  Assert.IsTrue(Supports(lPattern, IInvokeProvider, aInvoke));
  aAccessible := TAccessibilityMsaaBridge.CreateAccessible(lButtonProvider);
end;

function InvokeButton(aUseMsaa: Boolean; const aInvoke: IInvokeProvider; const aAccessible: IAccessible): HRESULT;
begin
  if aUseMsaa then
  begin
    Exit(aAccessible.accDoDefaultAction(CHILDID_SELF));
  end;
  Result := aInvoke.Invoke;
end;

procedure TAccessibilityMsaaTests.ButtonInvokeReturnsBeforeModalClick(aUseMsaa: Boolean);
var
  lAccessible: IAccessible;
  lButton: TSpeedButton;
  lCallsBeforeDrain: Integer;
  lForm: TForm;
  lInvoke: IInvokeProvider;
  lProbe: TQueuedInvokeProbe;
  lResult: HRESULT;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  try
    lForm := TForm.Create(lProbe);
    lProbe.Dialog := TForm.Create(lProbe);
    lButton := TSpeedButton.Create(lForm);
    lButton.Caption := 'Open dialog';
    lButton.Parent := lForm;
    lButton.OnClick := lProbe.Click;
    lForm.Show;
    TAccessibilityManager.Install(lForm);
    GetButtonActions(lForm, lButton, lInvoke, lAccessible);

    lResult := InvokeButton(aUseMsaa, lInvoke, lAccessible);
    lCallsBeforeDrain := lProbe.ClickCount;
    DispatchPostedInvokes;

    Assert.AreEqual(S_OK, lResult);
    Assert.AreEqual(0, lCallsBeforeDrain, 'Invoke must return before OnClick runs.');
    Assert.AreEqual(1, lProbe.ClickCount, 'One Invoke must deliver exactly one click.');
    Assert.AreEqual(MainThreadID, lProbe.ClickThread);
    Assert.IsTrue(lProbe.ModalClosePosted, 'The modal close message must be posted successfully.');
    Assert.AreEqual<Integer>(mrCancel, lProbe.ModalResult);
  finally
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.QueuedButtonInvokeDropsUnavailableTarget(aUseMsaa: Boolean; const aChange: string);
var
  lAccessible: IAccessible;
  lButton: TSpeedButton;
  lForm: TForm;
  lInvoke: IInvokeProvider;
  lPreviousOnException: TExceptionEvent;
  lProbe: TQueuedInvokeProbe;
  lResult: HRESULT;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  lPreviousOnException := Application.OnException;
  try
    Application.OnException := lProbe.RecordException;
    lForm := TForm.Create(lProbe);
    lButton := TSpeedButton.Create(lForm);
    lButton.Caption := 'Run';
    lButton.Parent := lForm;
    lButton.OnClick := lProbe.Click;
    lForm.Show;
    TAccessibilityManager.Install(lForm);
    GetButtonActions(lForm, lButton, lInvoke, lAccessible);

    lResult := InvokeButton(aUseMsaa, lInvoke, lAccessible);
    if aChange = 'destroy' then
    begin
      lProbe.WatchButton(lButton);
      FreeAndNil(lButton);
      Assert.IsTrue(lProbe.Released, 'The queued target must be destroyed before dispatch.');
    end else if aChange = 'disable' then
    begin
      lButton.Enabled := False;
    end else begin
      TAccessibilityManager.Uninstall;
    end;
    DispatchPostedInvokes;

    Assert.AreEqual(S_OK, lResult);
    Assert.AreEqual(0, lProbe.ClickCount, 'A target that becomes unavailable must receive no queued click.');
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lInvoke.Invoke);
    if aChange = 'disable' then
    begin
      Assert.AreEqual(DISP_E_MEMBERNOTFOUND, lAccessible.accDoDefaultAction(CHILDID_SELF));
    end else begin
      Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, lAccessible.accDoDefaultAction(CHILDID_SELF));
    end;
    if (aChange = 'disable') and (lButton <> nil) then
    begin
      lButton.Enabled := True;
    end;
    DispatchPostedInvokes;
    Assert.AreEqual(0, lProbe.ClickCount, 'A rejected request must not queue a click.');
    Assert.AreEqual('', lProbe.ExceptionText, 'Queued dispatch must not raise an application exception.');
  finally
    Application.OnException := lPreviousOnException;
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

function InstallInvokeButton(aProbe: TQueuedInvokeProbe; out aForm: TForm): TSpeedButton;
begin
  aForm := TForm.Create(aProbe);
  Result := TSpeedButton.Create(aForm);
  Result.Parent := aForm;
  Result.Caption := 'Run';
  Result.OnClick := aProbe.Click;
  aForm.Show;
  TAccessibilityManager.Install(aForm);
end;

procedure TAccessibilityMsaaTests.QueuedInvokeWaitsForPostedMessages(aWaitFor: Boolean);
var
  lAccessible: IAccessible;
  lButton: TSpeedButton;
  lClicksBeforeDispatch: Integer;
  lForm: TForm;
  lInvoke: IInvokeProvider;
  lProbe: TQueuedInvokeProbe;
  lWorker: TThread;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  try
    lButton := InstallInvokeButton(lProbe, lForm);
    GetButtonActions(lForm, lButton, lInvoke, lAccessible);
    Assert.AreEqual(S_OK, lInvoke.Invoke);
    if aWaitFor then
    begin
      lWorker := TThread.CreateAnonymousThread(
        procedure
        begin
          TThread.Synchronize(nil,
            procedure
            begin
              // Keep the worker waiting until WaitFor services the synchronization queue.
            end);
        end);
      lWorker.FreeOnTerminate := False;
      try
        lWorker.Start;
        lWorker.WaitFor;
      finally
        lWorker.Free;
      end;
    end else begin
      CheckSynchronize;
    end;
    lClicksBeforeDispatch := lProbe.ClickCount;
    DispatchPostedInvokes;
    Assert.AreEqual(0, lClicksBeforeDispatch, 'Invoke must wait for posted window messages.');
    Assert.AreEqual(1, lProbe.ClickCount);
  finally
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.QueuedInvokesRunInOrderAndReleaseTheThrowingEntry;
var
  lAccessible: IAccessible;
  lFirst: TSpeedButton;
  lFirstInvoke: IInvokeProvider;
  lFirstNode: TAccessibilityProviderNode;
  lForm: TForm;
  lPreviousOnException: TExceptionEvent;
  lProbe: TQueuedInvokeProbe;
  lReferences: Integer;
  lSecond: TSpeedButton;
  lSecondInvoke: IInvokeProvider;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  lPreviousOnException := Application.OnException;
  try
    Application.OnException := lProbe.RecordException;
    lFirst := InstallInvokeButton(lProbe, lForm);
    lFirst.Tag := 1;
    lSecond := TSpeedButton.Create(lForm);
    lSecond.Parent := lForm;
    lSecond.Caption := 'Continue';
    lSecond.Tag := 2;
    lSecond.OnClick := lProbe.Click;
    TAccessibilityManager.Uninstall;
    TAccessibilityManager.Install(lForm);
    GetButtonActions(lForm, lFirst, lFirstInvoke, lAccessible);
    lAccessible := nil;
    lFirstNode := lFirstInvoke as TAccessibilityProviderNode;
    lReferences := lFirstNode.RefCount;
    GetButtonActions(lForm, lSecond, lSecondInvoke, lAccessible);
    lProbe.RaiseOnFirstClick := True;

    Assert.AreEqual(S_OK, lFirstInvoke.Invoke);
    Assert.AreEqual(S_OK, lSecondInvoke.Invoke);
    DispatchPostedInvokes;
    Assert.AreEqual('12', lProbe.ClickOrder, 'Both posted clicks must run in order.');
    Assert.AreEqual('EInvalidOperation: queued click test exception', lProbe.ExceptionText);
    Assert.AreEqual(lReferences, lFirstNode.RefCount, 'The throwing entry must release its reference.');
  finally
    Application.OnException := lPreviousOnException;
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.UninstallReleasesPendingInvokeBeforeMessageDispatch;
var
  lAccessible: IAccessible;
  lButton: TSpeedButton;
  lForm: TForm;
  lInvoke: IInvokeProvider;
  lNode: TAccessibilityProviderNode;
  lProbe: TQueuedInvokeProbe;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  try
    lButton := InstallInvokeButton(lProbe, lForm);
    GetButtonActions(lForm, lButton, lInvoke, lAccessible);
    lAccessible := nil;
    lNode := lInvoke as TAccessibilityProviderNode;
    Assert.AreEqual(S_OK, lInvoke.Invoke);
    TAccessibilityManager.Uninstall;
    Assert.AreEqual(1, lNode.RefCount, 'Only the caller reference may remain after uninstall.');
    Assert.AreEqual<HWND>(0, InvokeDispatchWindow, 'Uninstall must destroy the dispatcher window.');
    DispatchPostedInvokes;
    Assert.AreEqual(0, lProbe.ClickCount);
  finally
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.InvokeReportsPostMessageFailure;
var
  lAccessible: IAccessible;
  lButton: TSpeedButton;
  lForm: TForm;
  lInvoke: IInvokeProvider;
  lMsg: TMsg;
  lNode: TAccessibilityProviderNode;
  lProbe: TQueuedInvokeProbe;
  lReferences: Integer;
  lQuotaError: Cardinal;
  lResult: HResult;
  lTestMessage: Cardinal;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  try
    lButton := InstallInvokeButton(lProbe, lForm);
    GetButtonActions(lForm, lButton, lInvoke, lAccessible);
    // Create the dispatcher before exhausting this thread's own posted-message quota.
    Assert.AreEqual(S_OK, lInvoke.Invoke);
    DispatchPostedInvokes;
    lNode := lInvoke as TAccessibilityProviderNode;
    lReferences := lNode.RefCount;
    lTestMessage := RegisterWindowMessage('MaxLogic.Accessibility.Tests.QueuedInvokeQuota');
    Assert.AreNotEqual<Cardinal>(0, lTestMessage);
    lQuotaError := ERROR_SUCCESS;
    try
      for var i := 1 to 100000 do
      begin
        if not PostThreadMessage(MainThreadID, lTestMessage, 0, 0) then
        begin
          lQuotaError := GetLastError;
          Break;
        end;
      end;
      Assert.AreEqual<Cardinal>(ERROR_NOT_ENOUGH_QUOTA, lQuotaError);
      lResult := lInvoke.Invoke;
    finally
      while PeekMessage(lMsg, HWND(-1), lTestMessage, lTestMessage, PM_REMOVE) do
      begin
        // Discard only this test's thread messages.
      end;
    end;
    Assert.AreEqual(HResultFromWin32(ERROR_NOT_ENOUGH_QUOTA), lResult);
    Assert.AreEqual(lReferences, lNode.RefCount, 'A failed post must release the queued provider reference.');
    Assert.AreEqual(S_OK, lInvoke.Invoke);
    DispatchPostedInvokes;
    Assert.AreEqual(2, lProbe.ClickCount, 'Only the successful requests may dispatch.');
  finally
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure GetPairedInvokes(aProbe: TQueuedInvokeProbe; out aFirst, aSecond: IInvokeProvider);
var
  lAccessible: IAccessible;
  lFirst: TSpeedButton;
  lForm: TForm;
  lSecond: TSpeedButton;
begin
  lFirst := InstallInvokeButton(aProbe, lForm);
  lFirst.Tag := 1;
  lSecond := TSpeedButton.Create(lForm);
  lSecond.Parent := lForm;
  lSecond.Caption := 'Continue';
  lSecond.Tag := 2;
  lSecond.OnClick := aProbe.Click;
  TAccessibilityManager.Uninstall;
  TAccessibilityManager.Install(lForm);
  GetButtonActions(lForm, lFirst, aFirst, lAccessible);
  GetButtonActions(lForm, lSecond, aSecond, lAccessible);
end;

procedure TAccessibilityMsaaTests.LaterInvokeRecoversADiscardedMessageInOrder;
var
  lFirst: IInvokeProvider;
  lMessage: TMsg;
  lProbe: TQueuedInvokeProbe;
  lSecond: IInvokeProvider;
  lWindow: HWND;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  try
    GetPairedInvokes(lProbe, lFirst, lSecond);
    Assert.AreEqual(S_OK, lFirst.Invoke);
    lWindow := InvokeDispatchWindow;
    Assert.AreNotEqual<HWND>(0, lWindow);
    Assert.IsTrue(PeekMessage(lMessage, lWindow, 0, 0, PM_REMOVE), 'Remove the first posted message without dispatch.');
    Assert.AreEqual(S_OK, lSecond.Invoke);
    DispatchPostedInvokes;
    Assert.AreEqual('12', lProbe.ClickOrder);

    TAccessibilityManager.Uninstall;
    GetPairedInvokes(lProbe, lFirst, lSecond);
    Assert.AreEqual(S_OK, lSecond.Invoke);
    SendMessage(InvokeDispatchWindow, lMessage.message, lMessage.wParam, lMessage.lParam);
    Assert.AreEqual('12', lProbe.ClickOrder, 'A stale message must not consume the new window''s pending click.');
    DispatchPostedInvokes;
    Assert.AreEqual('122', lProbe.ClickOrder);
  finally
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.OffMainInvokeReturnsWrongThread;
var
  lAccessible: IAccessible;
  lButton: TSpeedButton;
  lForm: TForm;
  lInvoke: IInvokeProvider;
  lProbe: TQueuedInvokeProbe;
  lResult: HResult;
  lWorker: TThread;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  try
    lButton := InstallInvokeButton(lProbe, lForm);
    GetButtonActions(lForm, lButton, lInvoke, lAccessible);
    lResult := E_UNEXPECTED;
    lWorker := TThread.CreateAnonymousThread(
      procedure
      begin
        lResult := lInvoke.Invoke;
      end);
    lWorker.FreeOnTerminate := False;
    try
      lWorker.Start;
      lWorker.WaitFor;
      Assert.IsNull(lWorker.FatalException);
    finally
      lWorker.Free;
    end;
    Assert.AreEqual(RPC_E_WRONG_THREAD, lResult);
    DispatchPostedInvokes;
    Assert.AreEqual(0, lProbe.ClickCount);
  finally
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.UninstallFromClickDropsLaterInvokes;
var
  lFirst: IInvokeProvider;
  lPreviousOnException: TExceptionEvent;
  lProbe: TQueuedInvokeProbe;
  lSecond: IInvokeProvider;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  lPreviousOnException := Application.OnException;
  try
    Application.OnException := lProbe.RecordException;
    GetPairedInvokes(lProbe, lFirst, lSecond);
    lProbe.UninstallOnFirstClick := True;
    Assert.AreEqual(S_OK, lFirst.Invoke);
    Assert.AreEqual(S_OK, lSecond.Invoke);
    DispatchPostedInvokes;
    Assert.AreEqual('1', lProbe.ClickOrder);
    Assert.AreEqual('', lProbe.ExceptionText);
    Assert.AreEqual<HWND>(0, InvokeDispatchWindow);
  finally
    Application.OnException := lPreviousOnException;
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.ModalClickDispatchesNestedInvokeOnce;
var
  lAccessible: IAccessible;
  lDialog: TForm;
  lFirst: TSpeedButton;
  lFirstInvoke: IInvokeProvider;
  lForm: TForm;
  lPreviousOnException: TExceptionEvent;
  lProbe: TQueuedInvokeProbe;
  lSecond: TSpeedButton;
  lSecondInvoke: IInvokeProvider;
begin
  lProbe := TQueuedInvokeProbe.Create(nil);
  lPreviousOnException := Application.OnException;
  try
    Application.OnException := lProbe.RecordException;
    lFirst := InstallInvokeButton(lProbe, lForm);
    lFirst.Tag := 1;
    GetButtonActions(lForm, lFirst, lFirstInvoke, lAccessible);
    lDialog := TForm.Create(lProbe);
    lSecond := TSpeedButton.Create(lDialog);
    lSecond.Parent := lDialog;
    lSecond.Caption := 'Nested action';
    lSecond.Tag := 2;
    lSecond.OnClick := lProbe.Click;
    lDialog.HandleNeeded;
    TAccessibilityManager.Install(lDialog);
    GetButtonActions(lDialog, lSecond, lSecondInvoke, lAccessible);
    lProbe.Dialog := lDialog;
    lProbe.ModalInvoke := lSecondInvoke;

    Assert.AreEqual(S_OK, lFirstInvoke.Invoke);
    DispatchPostedInvokes;
    Assert.AreEqual('', lProbe.ExceptionText);
    Assert.IsTrue(lProbe.ModalClosePosted);
    Assert.AreEqual<Integer>(mrCancel, lProbe.ModalResult);
    Assert.AreEqual(S_OK, lProbe.ModalInvokeResult);
    Assert.AreEqual(2, lProbe.ClickCountAtModalReturn);
    Assert.AreEqual('12', lProbe.ClickOrder);
  finally
    Application.OnException := lPreviousOnException;
    TAccessibilityManager.Uninstall;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaGetChildReturnsFailureForProviderExceptions;
var
  lAccessible: IAccessible;
  lDispatch: IDispatch;
  lTarget: OleVariant;
  lProvider: IAccessibilityProviderNode;
begin
  lProvider := TFailingMsaaChildProvider.Create as IAccessibilityProviderNode;
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);

  lDispatch := nil;
  Assert.AreEqual(E_UNEXPECTED, lAccessible.Get_accChild(1, lDispatch));
  Assert.IsNull(lDispatch);
  lTarget := 77;
  Assert.AreEqual<HRESULT>(E_UNEXPECTED, lAccessible.accNavigate(NAVDIR_FIRSTCHILD, CHILDID_SELF, lTarget));
  Assert.IsTrue(VarIsEmpty(lTarget));
end;

procedure TAccessibilityMsaaTests.MsaaQueryFailuresClearOutputs(aFocus: Boolean);
var
  lAccessible: IAccessible;
  lChild: OleVariant;
  lProbe: TDirectFocusedMsaaRootProvider;
  lValue: WideString;
begin
  lProbe := TDirectFocusedMsaaRootProvider.Create;
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProbe.RawElementProvider);
  lProbe.RaiseOnQuery := True;
  if aFocus then
  begin
    lChild := CHILDID_SELF;
    Assert.AreEqual(E_UNEXPECTED, lAccessible.Get_accFocus(lChild));
    Assert.IsTrue(VarIsEmpty(lChild));
    lProbe.RaiseOnQuery := False;
    Assert.AreEqual(S_OK, lAccessible.Get_accFocus(lChild));
    Assert.AreEqual<Integer>(varDispatch, VarType(lChild));
  end else begin
    lValue := 'Stale value';
    Assert.AreEqual(E_UNEXPECTED, lAccessible.Get_accValue(CHILDID_SELF, lValue));
    Assert.AreEqual('', string(lValue));
    lProbe.RaiseOnQuery := False;
    Assert.AreEqual(S_FALSE, lAccessible.Get_accValue(CHILDID_SELF, lValue));
  end;
end;

procedure TAccessibilityMsaaTests.MsaaBridgePreservesUnderlyingProviderFailure(aFocus: Boolean);
var
  lAccessible: IAccessible;
  lChild: OleVariant;
  lExpectedFailure: string;
  lFailures: Integer;
  lLogFile: string;
  lRoot: TFailingMsaaBridgeRoot;
begin
  lRoot := TFailingMsaaBridgeRoot.Create;
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRoot.RawElementProvider);
  lLogFile := TPath.GetTempFileName;
  try
    TAccessibilityDiagnostics.Configure(lLogFile);
    lRoot.Fail := True;
    if aFocus then
    begin
      lExpectedFailure := 'UIA GetFocus failed: EInvalidOperation: Synthetic fragment focus failure.';
      lChild := CHILDID_SELF;
      Assert.AreEqual(E_UNEXPECTED, lAccessible.Get_accFocus(lChild));
      Assert.IsTrue(VarIsEmpty(lChild));
      lRoot.Fail := False;
      Assert.AreEqual(S_OK, lAccessible.Get_accFocus(lChild));
      Assert.AreEqual<Integer>(varDispatch, VarType(lChild));
    end else begin
      lExpectedFailure := 'UIA GetPatternProvider failed: EInvalidOperation: Synthetic default action pattern failure.';
      Assert.AreEqual(E_UNEXPECTED, lAccessible.accDoDefaultAction(CHILDID_SELF));
      lRoot.Fail := False;
      Assert.AreEqual(DISP_E_MEMBERNOTFOUND, lAccessible.accDoDefaultAction(CHILDID_SELF));
    end;

    RequireDiagnosticsFlush;
    TAccessibilityDiagnostics.Disable;
    lFailures := 0;
    for var lLine in TFile.ReadAllLines(lLogFile) do
    begin
      if lLine.Contains(' failed: ') then
      begin
        Inc(lFailures);
        Assert.IsTrue(lLine.EndsWith(lExpectedFailure), lLine);
      end;
    end;
    Assert.AreEqual(1, lFailures);
  finally
    TAccessibilityDiagnostics.Disable;
    TFile.Delete(lLogFile);
  end;
end;

procedure TAccessibilityMsaaTests.MsaaHandoutFailureClearsResultAndNextRequestSucceeds;
var
  lAccessible: IAccessible;
  lCache: IAccessible;
  lProbe: TCountingDirectAccessProvider;
  lProvider: IRawElementProviderSimple;
  lResult: Winapi.Windows.LRESULT;
begin
  CreateCountingDirectAccessProvider(lProbe, lProvider);
  try
    lProbe.FailHandout := True;
    lResult := 123;
    Assert.IsFalse(TAccessibilityMsaaBridge.TryHandleGetObject(0, LPARAM(OBJID_CLIENT), lProvider, lCache, lResult));
    Assert.AreEqual<Winapi.Windows.LRESULT>(0, lResult);
    Assert.IsNull(lCache);

    lProbe.FailHandout := False;
    Assert.IsTrue(TAccessibilityMsaaBridge.TryHandleGetObject(0, LPARAM(OBJID_CLIENT), lProvider, lCache, lResult));
    lAccessible := AccessibleFromObjectResult(lResult, 0);
    Assert.IsNotNull(lAccessible);
  finally
    lAccessible := nil;
    lCache := nil;
    lProvider := nil;
    lProbe.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaChildNavigationDoesNotAliasReceiverAndOutParameter;
var
  lAccessible: IAccessible;
  lChildAccessible: IAccessible;
  lChildCount: Integer;
  lChildDispatch: IDispatch;
  lFirstEdit: TEdit;
  lForm: TForm;
  lProvider: IAccessibilityProviderNode;
  lSecondEdit: TEdit;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lFirstEdit := TEdit.Create(lForm);
    lFirstEdit.Name := 'edtFirst';
    lFirstEdit.Text := 'First child';
    lFirstEdit.Parent := lForm;

    lSecondEdit := TEdit.Create(lForm);
    lSecondEdit.Name := 'edtSecond';
    lSecondEdit.Text := 'Second child';
    lSecondEdit.Parent := lForm;

    lForm.HandleNeeded;
    lFirstEdit.HandleNeeded;
    lSecondEdit.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);

    lChildCount := 0;
    Assert.AreEqual(S_OK, lAccessible.Get_accChildCount(lChildCount));
    Assert.AreEqual(2, lChildCount);

    lChildDispatch := nil;
    Assert.AreEqual(S_OK, lAccessible.Get_accChild(2, lChildDispatch));
    lChildAccessible := AccessibleFromDispatch(lChildDispatch);
    Assert.AreEqual('Second child', AccessibleName(lChildAccessible));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaChildEnumerationUsesDirectProviderChildren;
const
  cChildCount = 64;
var
  i: Integer;
  lAccessible: IAccessible;
  lChild: IAccessibilityProviderNode;
  lChildAccessible: IAccessible;
  lChildCount: Integer;
  lChildDispatch: IDispatch;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lProvider: IAccessibilityProviderNode;
begin
  lProvider := TAccessibilityProviderFactory.CreateRoot([1], 0);
  for i := 1 to cChildCount do
  begin
    lChild := TAccessibilityProviderFactory.CreateFragment([1000 + i]);
    lChild.SetProperty(UIA_NamePropertyId, Format('Child %.2d', [i]));
    lProvider.AddChild(lChild);
  end;

  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    lChildCount := 0;
    Assert.AreEqual(S_OK, lAccessible.Get_accChildCount(lChildCount));
    Assert.AreEqual(cChildCount, lChildCount);

    lChildDispatch := nil;
    Assert.AreEqual(S_OK, lAccessible.Get_accChild(cChildCount, lChildDispatch));
    lChildAccessible := AccessibleFromDispatch(lChildDispatch);
    Assert.AreEqual('Child 64', AccessibleName(lChildAccessible));

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.ProviderNavigateCount,
      'MSAA child enumeration should use direct provider-child access, not UIA Navigate callbacks.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaNavigationMatchesLiveFrameworkChildOrder;
var
  lForm: TForm;
  lGrid: TStringGrid;
  lGridAccessible: IAccessible;
  lGridId: Integer;
  lLeft, lRight: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lProvider: IAccessibilityProviderNode;
  lRoot: IAccessible;
  lSimple: IRawElementProviderSimple;
  lUiaFragment, lUiaResult: IRawElementProviderFragment;
  lId: PSafeArray;
  lWindowedButton: TButton;
  lEnd: OleVariant;

  function ChildAt(aIndex: Integer): IAccessible;
  var
    lDispatch: IDispatch;
  begin
    Assert.AreEqual<HRESULT>(S_OK, lRoot.Get_accChild(aIndex, lDispatch));
    Result := AccessibleFromDispatch(lDispatch);
  end;

  procedure AssertMove(const aStartObject: IAccessible; aDirection, aStart: Integer;
    const aExpectedName: string);
  var
    lTarget: IAccessible;
    lResult: OleVariant;
  begin
    lResult := 77;
    Assert.AreEqual<HRESULT>(S_OK, aStartObject.accNavigate(aDirection, aStart, lResult));
    Assert.AreEqual(varDispatch, VarType(lResult));
    lTarget := AccessibleFromDispatch(IDispatch(TVarData(lResult).VDispatch));
    Assert.AreEqual(aExpectedName, AccessibleName(lTarget));
  end;

  procedure AssertOrder(aExpectedCount: Integer);
  var
    i, lCount: Integer;
    lChild: IAccessible;
    lName: string;
  begin
    Assert.AreEqual<HRESULT>(S_OK, lRoot.Get_accChildCount(lCount));
    Assert.AreEqual(aExpectedCount, lCount);
    AssertMove(lRoot, NAVDIR_FIRSTCHILD, CHILDID_SELF, AccessibleName(ChildAt(1)));
    AssertMove(lRoot, NAVDIR_LASTCHILD, CHILDID_SELF, AccessibleName(ChildAt(lCount)));
    lGridId := 0;
    for i := 1 to lCount do
    begin
      lChild := ChildAt(i);
      if AccessibleName(lChild) = 'Grid' then
      begin
        lGridId := i;
        lGridAccessible := lChild;
      end;
      if i < lCount then
      begin
        lName := AccessibleName(ChildAt(i + 1));
        AssertMove(lRoot, NAVDIR_NEXT, i, lName);
        AssertMove(lChild, NAVDIR_NEXT, CHILDID_SELF, lName);
      end;
      if i > 1 then
      begin
        lName := AccessibleName(ChildAt(i - 1));
        AssertMove(lRoot, NAVDIR_PREVIOUS, i, lName);
        AssertMove(lChild, NAVDIR_PREVIOUS, CHILDID_SELF, lName);
      end;
    end;
    lEnd := 77;
    Assert.AreEqual<HRESULT>(S_FALSE, lRoot.accNavigate(NAVDIR_NEXT, lCount, lEnd));
    Assert.IsTrue(VarIsEmpty(lEnd));
    lEnd := 77;
    Assert.AreEqual<HRESULT>(S_FALSE, ChildAt(1).accNavigate(NAVDIR_PREVIOUS, CHILDID_SELF, lEnd));
    Assert.IsTrue(VarIsEmpty(lEnd));
  end;

begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(0, 0, 360, 300);
    lLeft := TLabel.Create(lForm);
    lLeft.Parent := lForm;
    lLeft.Caption := 'Before';
    lLeft.Top := 12;
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Name := 'Grid';
    lGrid.SetBounds(8, 34, 180, 100);
    lRight := TLabel.Create(lForm);
    lRight.Parent := lForm;
    lRight.Caption := 'After';
    lRight.Top := 152;
    lWindowedButton := TButton.Create(lForm);
    lWindowedButton.Parent := lForm;
    lWindowedButton.Caption := 'Windowed button';
    lWindowedButton.Top := 180;
    lForm.Show;
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lSimple));
    Assert.IsTrue(Supports(lSimple, IRawElementProviderFragment, lUiaFragment));
    lRoot := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);

    AssertOrder(4);
    Assert.IsTrue(lGridId > 0, 'The child order must include the hosted HWND grid.');
    Assert.AreEqual<HRESULT>(S_OK, lUiaFragment.Navigate(NavigateDirection_Parent, lUiaResult));
    Assert.IsNull(lUiaResult);
    Assert.AreEqual<HRESULT>(S_OK, lUiaFragment.Navigate(NavigateDirection_NextSibling, lUiaResult));
    Assert.IsNull(lUiaResult);
    Assert.AreEqual<HRESULT>(S_OK, lUiaFragment.Navigate(NavigateDirection_PreviousSibling, lUiaResult));
    Assert.IsNull(lUiaResult);
    Assert.AreEqual<HRESULT>(S_OK, lUiaFragment.GetRuntimeId(lId));
    Assert.IsTrue(lId = nil);

    lGrid.Parent := nil;
    TMsaaWinControlAccess(lWindowedButton).DestroyHandle;
    Assert.IsFalse(lGrid.HandleAllocated);
    Assert.IsFalse(lWindowedButton.HandleAllocated);
    AssertOrder(2);
    Assert.AreEqual(0, lGridId);
    lEnd := 77;
    Assert.AreEqual<HRESULT>(S_FALSE, lGridAccessible.accNavigate(NAVDIR_NEXT, CHILDID_SELF, lEnd));
    Assert.IsTrue(VarIsEmpty(lEnd));
    Assert.IsFalse(lGrid.HandleAllocated);
    Assert.IsFalse(lWindowedButton.HandleAllocated);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.FrameworkKeyboardKeysReflectTheLiveCommandAndMnemonic;
const
  cAcceleratorKeyPropertyId = 30006;
  cAccessKeyPropertyId = 30007;
var
  lAction: TAction;
  lActions: TActionList;
  lButton: TButton;
  lCommand, lMnemonic: string;
  lEdit: TEdit;
  lHwndAccessible: IAccessible;
  lHwndKey: WideString;
  lForm: TForm;
  lLabel: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lRoot: IRawElementProviderSimple;
  lSpeedButton: TSpeedButton;

  procedure AssertKeys(aControl: TControl; const aAccelerator, aAccess, aMsaa: string);
  var
    lAccessible: IAccessible;
    lKey: WideString;
    lSimple: IRawElementProviderSimple;
    lValue: OleVariant;
  begin
    Assert.IsTrue(lLookup.TryFindProviderForControl(aControl, lSimple));
    Assert.AreEqual<HRESULT>(S_OK, lSimple.GetPropertyValue(cAcceleratorKeyPropertyId, lValue));
    Assert.AreEqual(aAccelerator, VarToStr(lValue));
    Assert.AreEqual<HRESULT>(S_OK, lSimple.GetPropertyValue(cAccessKeyPropertyId, lValue));
    Assert.AreEqual(aAccess, VarToStr(lValue));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lSimple);
    if aMsaa = '' then
    begin
      Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accKeyboardShortcut(CHILDID_SELF, lKey));
    end else begin
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accKeyboardShortcut(CHILDID_SELF, lKey));
    end;
    Assert.AreEqual(aMsaa, string(lKey));
  end;

begin
  lForm := TForm.Create(nil);
  try
    lActions := TActionList.Create(lForm);
    lAction := TAction.Create(lActions);
    lAction.ActionList := lActions;
    lAction.Caption := '&Next';
    lAction.ShortCut := ShortCut(VK_F6, [ssCtrl, ssShift]);
    lAction.OnExecute := RecordDefaultAction;
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Action := lAction;
    lButton.Top := 28;
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := '&Name';
    lLabel.FocusControl := lButton;
    lLabel.ShowAccelChar := False;
    lSpeedButton := TSpeedButton.Create(lForm);
    lSpeedButton.Parent := lForm;
    lSpeedButton.Action := lAction;
    lSpeedButton.Top := 72;
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Top := 108;
    lEdit.PasswordChar := '*';
    lEdit.Action := lAction;
    lForm.Show;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));

    Assert.AreEqual<LRESULT>(0, SendMessage(lButton.Handle, WM_GETOBJECT, 0, UiaRootObjectId));
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lButton.Handle, OBJID_CLIENT,
      IID_IAccessible, lHwndAccessible));
    Assert.AreEqual<HRESULT>(S_OK, lHwndAccessible.Get_accKeyboardShortcut(CHILDID_SELF, lHwndKey));

    lMnemonic := ShortCutToText(ShortCut(Ord('N'), [ssAlt]));
    lCommand := ShortCutToText(lAction.ShortCut);
    Assert.IsTrue(SameText(lMnemonic, string(lHwndKey)));
    AssertKeys(lButton, '', '', '');
    AssertKeys(lLabel, '', '', '');
    AssertKeys(lSpeedButton, lCommand, lMnemonic, lCommand);
    AssertKeys(lEdit, '', '', '');

    lActions.State := asSuspended;
    AssertKeys(lSpeedButton, '', lMnemonic, lMnemonic);
    lActions.State := asNormal;
    lAction.ShortCut := 0;
    AssertKeys(lSpeedButton, '', lMnemonic, lMnemonic);
    lLabel.ShowAccelChar := True;
    AssertKeys(lLabel, '', lMnemonic, lMnemonic);
    lSpeedButton.Caption := 'Save && Close';
    AssertKeys(lSpeedButton, '', '', '');
    lButton.Enabled := False;
    AssertKeys(lButton, '', '', '');
    AssertKeys(lLabel, '', '', '');
    lSpeedButton.Caption := '&Run';
    lMnemonic := ShortCutToText(ShortCut(Ord('R'), [ssAlt]));
    AssertKeys(lSpeedButton, '', lMnemonic, lMnemonic);
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MaskedShortcutTextUsesTheProcessPolicy;
var
  lAccessible: IAccessible;
  lEdit: TEdit;
  lForm: TForm;
  lKey: WideString;
  lLabel: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lMnemonic: string;
  lProvider: IRawElementProviderSimple;
  lRoot: IAccessibilityProviderNode;
  lValue: OleVariant;
begin
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := '&Secret';
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Top := lLabel.Height;
    lLabel.FocusControl := lEdit;
    lForm.Show;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lProvider));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider);
    lMnemonic := ShortCutToText(ShortCut(Ord('S'), [ssAlt]));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accKeyboardShortcut(CHILDID_SELF, lKey));
    Assert.AreEqual(lMnemonic, string(lKey));

    lEdit.PasswordChar := '*';
    Assert.AreEqual<HRESULT>(S_OK, lProvider.GetPropertyValue(UIA_AccessKeyPropertyId, lValue));
    if not TAccessibilityEditProtection.ProcessAllowsReadback then
    begin
      Assert.AreEqual('', VarToStr(lValue));
      Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accKeyboardShortcut(CHILDID_SELF, lKey));
      Assert.AreEqual('', string(lKey));
    end else begin
      Assert.AreEqual(lMnemonic, VarToStr(lValue));
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accKeyboardShortcut(CHILDID_SELF, lKey));
      Assert.AreEqual(lMnemonic, string(lKey));
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.ChecklistBooleanFlagDoesNotMaskItemNames;
const
  cItemText = 'Ordinary checklist text';
var
  lAccessible: IAccessible;
  lChildAccess: IAccessibilityProviderChildAccess;
  lForm: TForm;
  lItem: IRawElementProviderSimple;
  lList: TCheckListWithPasswordFlag;
  lLookup: IAccessibilityVclProviderLookup;
  lName: WideString;
  lProvider: IRawElementProviderSimple;
  lRoot: IAccessibilityProviderNode;
  lValue: OleVariant;
begin
  lForm := TForm.Create(nil);
  try
    lList := TCheckListWithPasswordFlag.Create(lForm);
    lList.Parent := lForm;
    lList.Items.Add(cItemText);
    lForm.Show;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lList, lProvider));
    Assert.IsTrue(Supports(lProvider, IAccessibilityProviderChildAccess, lChildAccess));
    Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildAt(0, lItem));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lItem);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual(cItemText, string(lName));

    lList.PasswordMode := True;
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lList));
    Assert.AreEqual<HRESULT>(S_OK, lItem.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(cItemText, VarToStr(lValue));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual(cItemText, string(lName));
    Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildAt(0, lItem));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lItem);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual(cItemText, string(lName));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaFocusUsesDirectFocusedItemProvider;
var
  lAccessible: IAccessible;
  lDirectRoot: TDirectFocusedMsaaRootProvider;
  lFocus: OleVariant;
  lFocusAccessible: IAccessible;
  lFocusDispatch: IDispatch;
  lProvider: IAccessibilityProviderNode;
begin
  lDirectRoot := TDirectFocusedMsaaRootProvider.Create;
  lProvider := lDirectRoot as IAccessibilityProviderNode; //PALOFF WARN53 test also inspects the concrete root
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);

  lFocus := Unassigned;
  Assert.AreEqual(S_OK, lAccessible.Get_accFocus(lFocus));
  Assert.AreEqual(varDispatch, VarType(lFocus));

  lFocusDispatch := IDispatch(TVarData(lFocus).VDispatch);
  lFocusAccessible := AccessibleFromDispatch(lFocusDispatch);
  Assert.AreEqual('Focused child', AccessibleName(lFocusAccessible));
  Assert.AreEqual(0, lDirectRoot.RootGetFocusCount,
    'MSAA focus should use direct focused-item access before generic root GetFocus traversal.');
end;

procedure TMsaaFocusMainMenu.Start;
begin
  RootMenu := Self;
  AutoFocus := False;
  InitMenuLoop;
end;

procedure TMsaaFocusMainMenu.Stop;
begin
  if PopupStack <> nil then
  begin
    InMenuLoop := False;
    DoneMenuLoop;
  end;
end;

procedure TMsaaFocusPopup.Start(aRoot: TCustomActionMenuBar);
begin
  AutoFocus := False;
  if aRoot = nil then
  begin
    RootMenu := Self;
    InitMenuLoop;
  end else begin
    RootMenu := aRoot;
    InMenuLoop := True;
    aRoot.PopupStack.Push(Self);
  end;
end;

destructor TMsaaFocusPopup.Destroy;
begin
  if PopupStack <> nil then
  begin
    InMenuLoop := False;
    DoneMenuLoop;
  end;
  inherited Destroy;
end;

function MsaaChildIsFocused(const aAccessible: IAccessible; aChildId: Integer; const aContext: string): Boolean;
var
  lState: OleVariant;
begin
  Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accState(aChildId, lState), aContext);
  Result := (Integer(lState) and STATE_SYSTEM_FOCUSED) <> 0;
end;

procedure CheckMsaaFocus(const aAccessible: IAccessible; aWindow: HWND; const aContext: string;
  aLogicalSelf: Boolean = False; aSimpleChildId: Integer = 0; const aLogicalChild: IAccessible = nil);
var
  lActual: OleVariant;
  lExpectedWindow: THandle;
  lFocus: IAccessible;
  lFocusedWindow: HWND;
  lSelfFocused: Boolean;
begin
  lActual := CHILDID_SELF;
  lFocusedWindow := GetFocus;
  lSelfFocused := aLogicalSelf or ((aWindow <> 0) and (lFocusedWindow = aWindow));
  if aSimpleChildId > 0 then
  begin
    Assert.IsTrue(MsaaChildIsFocused(aAccessible, aSimpleChildId, aContext), aContext);
    Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accFocus(lActual), aContext + ' simple child focus');
    Assert.AreEqual(varInteger, VarType(lActual), aContext);
    Assert.AreEqual(aSimpleChildId, Integer(lActual), aContext);
  end else if aLogicalChild <> nil then
  begin
    Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accFocus(lActual), aContext + ' logical child focus');
    Assert.AreEqual(varDispatch, VarType(lActual), aContext);
    lFocus := AccessibleFromDispatch(IDispatch(lActual));
    Assert.AreEqual(AccessibleRole(aLogicalChild), AccessibleRole(lFocus), aContext);
    Assert.AreEqual(AccessibleName(aLogicalChild), AccessibleName(lFocus), aContext);
    Assert.IsTrue(MsaaChildIsFocused(lFocus, CHILDID_SELF, aContext), aContext);
  end else if lSelfFocused then
  begin
    Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accFocus(lActual), aContext + ' self focus');
    Assert.AreEqual(varInteger, VarType(lActual), aContext);
    Assert.AreEqual(CHILDID_SELF, Integer(lActual), aContext);
  end else if (aWindow <> 0) and (lFocusedWindow <> 0) and IsChild(aWindow, lFocusedWindow) then
  begin
    Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accFocus(lActual), aContext + ' descendant focus');
    Assert.AreEqual(varDispatch, VarType(lActual), aContext);
    lFocus := AccessibleFromDispatch(IDispatch(lActual));
    Assert.AreEqual(ROLE_SYSTEM_WINDOW, AccessibleRole(lFocus), aContext);
    Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(lFocus, lExpectedWindow), aContext);
    Assert.AreEqual<THandle>(lFocusedWindow, lExpectedWindow, aContext);
  end else begin
    Assert.AreEqual<HRESULT>(S_FALSE, aAccessible.Get_accFocus(lActual), aContext + ' empty focus');
    Assert.AreEqual(varEmpty, VarType(lActual), aContext);
  end;
  Assert.AreEqual(lSelfFocused, MsaaChildIsFocused(aAccessible, CHILDID_SELF, aContext), aContext);
end;

procedure CheckActionToolbarFocusInvariant(const aScenario: string);
var
  lAccessible: IAccessible;
  lAction: TAction;
  lBar: TActionToolBar;
  lBarItem: TActionBarItem;
  lEdit: TEdit;
  lForm: TForm;
  lManager: TActionManager;
  lOtherForm: TForm;
begin
  lForm := TForm.Create(nil);
  lOtherForm := nil;
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lBar := TActionToolBar.Create(lForm);
    lBar.Parent := lForm;
    lManager := TActionManager.Create(lForm);
    lBarItem := lManager.ActionBars.Add;
    lBarItem.ActionBar := lBar;
    lAction := TAction.Create(lForm);
    lAction.ActionList := lManager;
    lAction.Caption := 'Bold';
    lAction.DisableIfNoHandler := False;
    lBarItem.Items.Add.Action := lAction;
    lBar.RecreateControls;
    lForm.Show;
    Assert.IsTrue(TakeForegroundForFixture(lForm.Handle), 'The toolbar form must own the foreground');

    TAccessibilityManager.Install(Application);
    TMsaaToolbarButtonAccess(lBar.ActionControls[0]).Click;
    Application.ProcessMessages;
    Winapi.Windows.SetFocus(lEdit.Handle);
    Assert.AreEqual<HWND>(lEdit.Handle, GetFocus);
    Assert.IsTrue(lBar.ActionControls[0].Selected, 'The clicked toolbar button must retain its selection');
    Assert.AreEqual<HRESULT>(S_OK,
      AccessibleObjectFromWindow(lBar.Handle, OBJID_CLIENT, IID_IAccessible, lAccessible));
    Assert.AreEqual('Bold', AccessibleName(lAccessible));
    if aScenario = 'InactiveToolbar' then
    begin
      // Switch activation within this UI thread on a disconnected desktop.
      lOtherForm := TForm.Create(nil);
      lOtherForm.Show;
      Winapi.Windows.SetFocus(lOtherForm.Handle);
      Assert.AreEqual<HWND>(lOtherForm.Handle, GetActiveWindow, 'The toolbar form must lose activation');
      Assert.AreEqual<HWND>(lOtherForm.Handle, GetFocus);
    end;
    CheckMsaaFocus(lAccessible, lBar.Handle, aScenario);
    Assert.IsFalse(MsaaChildIsFocused(lAccessible, 1, aScenario));
  finally
    TAccessibilityManager.Uninstall;
    lOtherForm.Free;
    lForm.Free;
  end;
end;

procedure ConfigureMainMenuFixture(aForm: TForm; out aBar: TMsaaFocusMainMenu);
var
  lAction: TAction;
  lManager: TActionManager;
  lMenu: TActionClientItem;
  lBarItem: TActionBarItem;
begin
  aBar := TMsaaFocusMainMenu.Create(aForm);
  aBar.Parent := aForm;
  lManager := TActionManager.Create(aForm);
  lBarItem := lManager.ActionBars.Add;
  lBarItem.ActionBar := aBar;
  lAction := TAction.Create(aForm);
  lAction.ActionList := lManager;
  lAction.Caption := '&File';
  lAction.DisableIfNoHandler := False;
  lMenu := lBarItem.Items.Add;
  lMenu.Action := lAction;
  lAction := TAction.Create(aForm);
  lAction.ActionList := lManager;
  lAction.Caption := '&Open';
  lAction.DisableIfNoHandler := False;
  lMenu.Items.Add.Action := lAction;
  aBar.RecreateControls;
end;

var
  gMenuFocusWindow: HWND;
  gMenuFocusEventCount: Integer;
  gMenuEventState: HResult;
  gMenuEventFocused: Boolean;
  gMenuEventChild: Integer;

procedure ObserveMainMenuFocus(aHook: THandle; aEvent: DWORD; aWindow: HWND; aObjectId, aChildId: Longint;
  aThread, aEventTime: DWORD); stdcall;
var
  lAccessible: IAccessible;
  lState: OleVariant;
  lFocus: OleVariant;
begin
  if (aWindow <> gMenuFocusWindow) or (aObjectId <> Longint(OBJID_CLIENT)) or (aChildId <= 0) then
  begin
    Exit;
  end;
  Inc(gMenuFocusEventCount);
  gMenuEventState := AccessibleObjectFromWindow(aWindow, OBJID_CLIENT, IID_IAccessible, lAccessible);
  if gMenuEventState <> S_OK then
  begin
    Exit;
  end;
  gMenuEventState := lAccessible.Get_accState(aChildId, lState);
  if gMenuEventState <> S_OK then
  begin
    Exit;
  end;
  gMenuEventFocused := (Integer(lState) and STATE_SYSTEM_FOCUSED) <> 0;
  gMenuEventState := lAccessible.Get_accFocus(lFocus);
  if (gMenuEventState = S_OK) and (VarType(lFocus) = varInteger) then
  begin
    gMenuEventChild := Integer(lFocus);
  end;
end;

procedure TAccessibilityMsaaTests.MsaaMainMenuFocusEventMatchesImmediateState(const aInput: string);
var
  lBar: TMsaaFocusMainMenu;
  lEdit: TEdit;
  lForm: TForm;
  lHook: THandle;
  lItem: TCustomActionControl;
  lItemPoint: TPoint;
  lMessage: TMsg;
begin
  lForm := TForm.Create(nil);
  lHook := 0;
  try
    ConfigureMainMenuFixture(lForm, lBar);
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Top := 60;
    lForm.Show;
    Assert.IsTrue(TakeForegroundForFixture(lForm.Handle), 'The main menu form must own the foreground');
    lEdit.SetFocus;
    Application.ProcessMessages;
    TAccessibilityManager.Install(Application);
    // Ensure this in-context test hook can query the adapter even if Windows invokes it first.
    TAccessibilityManagerInternals.DispatchActionMenuFocus(lBar.Handle, 1);
    gMenuFocusWindow := lBar.Handle;
    gMenuFocusEventCount := 0;
    gMenuEventState := E_UNEXPECTED;
    gMenuEventFocused := False;
    gMenuEventChild := 0;
    lHook := SetWinEventHook(EVENT_OBJECT_FOCUS, EVENT_OBJECT_FOCUS, FindHInstance(@ObserveMainMenuFocus),
      ObserveMainMenuFocus, GetCurrentProcessId, GetCurrentThreadId, WINEVENT_INCONTEXT);
    Assert.IsTrue(lHook <> 0);
    if aInput = 'Mouse' then
    begin
      lItem := lBar.ActionControls[0];
      lItemPoint := Point(lItem.Left + lItem.Width div 2, lItem.Top + lItem.Height div 2);
      SendMessage(lBar.Handle, WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(lItemPoint.X, lItemPoint.Y));
      SendMessage(lBar.Handle, WM_LBUTTONUP, 0, MakeLParam(lItemPoint.X, lItemPoint.Y));
    end else if aInput = 'Accelerator' then
    begin
      SendMessage(lForm.Handle, WM_SYSCOMMAND, SC_KEYMENU, Ord('f'));
    end else if aInput = 'F10' then
    begin
      DefWindowProc(lForm.Handle, WM_KEYDOWN, VK_F10, 1);
      DefWindowProc(lForm.Handle, WM_KEYUP, VK_F10, LPARAM(Cardinal($C0000001)));
    end else begin
      DefWindowProc(lForm.Handle, WM_SYSKEYDOWN, VK_MENU, $20000001);
      DefWindowProc(lForm.Handle, WM_SYSKEYUP, VK_MENU, LPARAM(Cardinal($C0000001)));
    end;
    Assert.IsFalse(lBar.InMenuLoop, 'VCL has not dispatched the posted menu entry');
    Assert.AreEqual(1, gMenuFocusEventCount, 'The main menu item emitted a synchronous focus event');
    Assert.AreEqual<HResult>(S_OK, gMenuEventState, 'accFocus HRESULT read inside the focus event');
    Assert.IsTrue(gMenuEventFocused, 'The event target already has STATE_SYSTEM_FOCUSED');
    Assert.AreEqual(1, gMenuEventChild, 'accFocus identifies the event target');
  finally
    if lHook <> 0 then
    begin
      UnhookWinEvent(lHook);
    end;
    if gMenuFocusWindow <> 0 then
    begin
      PeekMessage(lMessage, gMenuFocusWindow, CM_ENTERMENULOOP, CM_ENTERMENULOOP, PM_REMOVE);
      PeekMessage(lMessage, gMenuFocusWindow, CM_ITEMCLICKED, CM_ITEMKEYED, PM_REMOVE);
      gMenuFocusWindow := 0;
    end;
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaMainMenuSelectionLosesFocusBehindForegroundWindow;
var
  lAccessible: IAccessible;
  lBar: TMsaaFocusMainMenu;
  lFocus: OleVariant;
  lForm: TForm;
  lForeground: HWND;
  lReady: TEvent;
  lStop: TEvent;
  lWorker: TThread;
begin
  lForm := TForm.Create(nil);
  lBar := nil;
  lReady := TEvent.Create(nil, True, False, '');
  lStop := TEvent.Create(nil, True, False, '');
  lForeground := 0;
  lWorker := nil;
  try
    ConfigureMainMenuFixture(lForm, lBar);
    lForm.Show;
    Assert.IsTrue(TakeForegroundForFixture(lForm.Handle), 'The main menu form must own the foreground');
    Assert.AreEqual<HWND>(lForm.Handle, GetForegroundWindow, 'This test requires the interactive desktop');
    TAccessibilityManager.Install(Application);
    lBar.Start;
    lBar.ActionControls[0].Selected := True;
    Assert.AreEqual<HRESULT>(S_OK,
      AccessibleObjectFromWindow(lBar.Handle, OBJID_CLIENT, IID_IAccessible, lAccessible));
    CheckMsaaFocus(lAccessible, lBar.Handle, 'Foreground main menu', True, 1);
    lWorker := TThread.CreateAnonymousThread(
      procedure
      var
        lMsg: TMsg;
        lStopHandle: THandle;
      begin
        lStopHandle := lStop.Handle;
        lForeground := CreateWindowEx(WS_EX_TOOLWINDOW, 'STATIC', 'Foreground test window',
          WS_OVERLAPPEDWINDOW, 0, 0, 180, 100, 0, 0, HInstance, nil);
        if lForeground <> 0 then
        begin
          ShowWindow(lForeground, SW_SHOWNOACTIVATE);
        end;
        lReady.SetEvent;
        if lForeground <> 0 then
        begin
          try
            while MsgWaitForMultipleObjects(1, lStopHandle, False, INFINITE, QS_ALLINPUT) = WAIT_OBJECT_0 + 1 do
            begin
              while PeekMessage(lMsg, 0, 0, 0, PM_REMOVE) do
              begin
                DispatchMessage(lMsg);
              end;
            end;
          finally
            DestroyWindow(lForeground);
          end;
        end;
      end);
    lWorker.FreeOnTerminate := False;
    lWorker.Start;
    Assert.AreEqual(wrSignaled, lReady.WaitFor(3000));
    Assert.IsTrue(lForeground <> 0, 'Create the foreground window on a separate input queue');
    Assert.IsTrue(TakeForegroundForFixture(lForeground), 'Activate the separate input queue');
    SetActiveWindow(lForm.Handle);
    Assert.AreEqual<HWND>(lForeground, GetForegroundWindow);
    Assert.AreEqual<HWND>(lForm.Handle, GetActiveWindow, 'The background input queue has a locally active form');
    lBar.CloseMenu;
    lBar.Stop;
    lBar.Start;
    lBar.ActionControls[0].Selected := True;
    Assert.AreEqual<HWND>(lForeground, GetForegroundWindow);
    Assert.AreEqual<HWND>(lForm.Handle, GetActiveWindow);
    Assert.IsTrue(lBar.InMenuLoop and lBar.ActionControls[0].Selected,
      'Menu-loop and selection checks alone would still report the menu item focused');
    Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accFocus(lFocus));
    Assert.IsFalse(MsaaChildIsFocused(lAccessible, 1, 'Background main menu item'));
  finally
    if lWorker <> nil then
    begin
      lStop.SetEvent;
      lWorker.WaitFor;
      lWorker.Free;
    end;
    lStop.Free;
    lReady.Free;
    if lBar <> nil then
    begin
      if lBar.InMenuLoop then
      begin
        lBar.CloseMenu;
      end;
      lBar.Stop;
    end;
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

procedure CheckActionMenuFocusInvariant(const aScenario: string);
var
  lAction: TAction;
  lBar: TMsaaFocusMainMenu;
  lBarItem: TActionBarItem;
  lEdit: TEdit;
  lForm: TForm;
  lManager: TActionManager;
  lMenu: TActionClientItem;
  lMenuAccessible: IAccessible;
  lFocus: OleVariant;
  lPopup: TMsaaFocusPopup;
  lPopupAccessible: IAccessible;
begin
  lForm := TForm.Create(nil);
  lBar := nil;
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lBar := TMsaaFocusMainMenu.Create(lForm);
    lBar.Parent := lForm;
    lManager := TActionManager.Create(lForm);
    lBarItem := lManager.ActionBars.Add;
    lBarItem.ActionBar := lBar;
    lAction := TAction.Create(lForm);
    lAction.ActionList := lManager;
    lAction.Caption := '&File';
    lMenu := lBarItem.Items.Add;
    lMenu.Action := lAction;
    lAction := TAction.Create(lForm);
    lAction.ActionList := lManager;
    lAction.Caption := '&Open';
    lMenu.Items.Add.Action := lAction;
    lAction := TAction.Create(lForm);
    lAction.ActionList := lManager;
    lAction.Caption := '&Save';
    lMenu.Items.Add.Action := lAction;
    lBar.RecreateControls;

    lForm.Show;
    Assert.IsTrue(TakeForegroundForFixture(lForm.Handle), 'The main menu form must own the foreground');
    lEdit.SetFocus;
    lPopup := TMsaaFocusPopup.Create(lBar);
    lPopup.Parent := lBar;
    lPopup.ActionClient := lMenu;
    lPopup.HandleNeeded;
    lPopup.Visible := False;
    TAccessibilityManager.Install(Application);
    lBar.Start;
    lBar.ActionControls[0].Selected := True;
    Application.ProcessMessages;
    Assert.AreEqual<HWND>(lEdit.Handle, GetFocus);
    Assert.AreEqual<HRESULT>(S_OK,
      AccessibleObjectFromWindow(lBar.Handle, OBJID_CLIENT, IID_IAccessible, lMenuAccessible));
    CheckMsaaFocus(lMenuAccessible, lBar.Handle, 'Action main menu with selected item', True, 1);
    if aScenario = 'ClosedMenu' then
    begin
      lBar.CloseMenu;
      Assert.IsFalse(lBar.ActionControls[0].Selected, 'VCL clears selection when it closes the menu');
      CheckMsaaFocus(lMenuAccessible, lBar.Handle, 'Closed main menu');
      Assert.IsFalse(MsaaChildIsFocused(lMenuAccessible, 1, 'Closed main menu item'));
      Exit;
    end;
    if aScenario = 'Destroying' then
    begin
      lBar.Stop;
      lBar.Destroying;
      Assert.IsTrue(IsWindow(lBar.Handle), 'The retained object must still have its HWND');
      CheckMsaaFocus(lMenuAccessible, lBar.Handle, 'Main menu during destruction');
      Exit;
    end;

    if aScenario = 'Submenu' then
    begin
      lPopup.Start(lBar);
    end else begin
      lBar.ActionControls[0].Selected := False;
      Assert.IsFalse(MsaaChildIsFocused(lMenuAccessible, 1, 'Deselected main menu item'));
      CheckMsaaFocus(lMenuAccessible, lBar.Handle, 'Action main menu after deselection');
      lBar.Stop;
      lPopup.Start;
    end;
    lPopup.ActionControls[0].Selected := True;
    Application.ProcessMessages;
    Assert.AreEqual<HWND>(lEdit.Handle, GetFocus);
    Assert.AreEqual<HRESULT>(S_OK,
      AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT, IID_IAccessible, lPopupAccessible));
    CheckMsaaFocus(lPopupAccessible, lPopup.Handle, 'Action popup with first item selected', True, 1);
    if aScenario = 'Submenu' then
    begin
      Assert.IsTrue(lBar.ActionControls[0].Selected, 'The parent item must remain selected');
      CheckMsaaFocus(lMenuAccessible, lBar.Handle, 'Main menu while the submenu holds focus');
      Assert.IsFalse(MsaaChildIsFocused(lMenuAccessible, 1, 'Selected main menu item with open submenu'));
      Exit;
    end;
    Assert.IsFalse(MsaaChildIsFocused(lPopupAccessible, 2, 'Unselected second popup item'));
    lPopup.ActionControls[1].Selected := True;
    Assert.IsFalse(MsaaChildIsFocused(lPopupAccessible, 1, 'Deselected first popup item'));
    CheckMsaaFocus(lPopupAccessible, lPopup.Handle, 'Action popup with second item selected', True, 2);
    lPopup.ActionControls[1].Selected := False;
    Assert.IsFalse(MsaaChildIsFocused(lPopupAccessible, 2, 'Deselected second popup item'));
    CheckMsaaFocus(lPopupAccessible, lPopup.Handle, 'Action popup after deselection');

    TAccessibilityManager.Uninstall;
    lFocus := 1;
    Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, lPopupAccessible.Get_accFocus(lFocus),
      'Disconnected retained action popup must return CO_E_OBJNOTCONNECTED.');
    Assert.IsTrue(VarIsEmpty(lFocus));
    lFocus := 1;
    Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, lMenuAccessible.Get_accFocus(lFocus),
      'Disconnected retained action main menu must return CO_E_OBJNOTCONNECTED.');
    Assert.IsTrue(VarIsEmpty(lFocus));
  finally
    TAccessibilityManager.Uninstall;
    if lBar <> nil then
    begin
      lBar.Stop;
    end;
    lForm.Free;
  end;
end;

function CheckMsaaProviderFocusTree(const aProvider: IRawElementProviderSimple; const aAccessible: IAccessible;
  const aScenario, aFocusedName: string; const aKinds: TStrings; const aFocusedKind: string = ''): IAccessible;
var
  i: Integer;
  lAccess: IAccessibilityProviderDirectAccess;
  lChild: IAccessible;
  lChildAccess: IAccessibilityProviderChildAccess;
  lChildCount: Integer;
  lChildDispatch: IDispatch;
  lChildFocus: IAccessible;
  lChildProvider: IRawElementProviderSimple;
  lContext: string;
  lKind: string;
  lLogicalSelf: Boolean;
  lName: WideString;
  lNode: IAccessibilityProviderNodeInternal;
  lRoot: IRawElementProviderFragmentRoot;
  lWindow: HWND;
begin
  Result := nil;
  Assert.IsTrue(Supports(aProvider, IAccessibilityProviderNodeInternal, lNode));
  lKind := lNode.ProviderObject.ClassName;
  aKinds.Add(lKind);
  lContext := aScenario + ' / ' + lKind;

  Assert.IsTrue(Supports(aProvider, IAccessibilityProviderDirectAccess, lAccess), lKind);
  lWindow := 0;
  if not lAccess.TryGetNativeWindowHandle(lWindow) then
  begin
    lWindow := 0;
  end;
  lLogicalSelf := (lWindow = 0) and (aFocusedName <> '') and
    ((aFocusedKind = '') or (lKind = aFocusedKind)) and (aAccessible.Get_accName(CHILDID_SELF, lName) = S_OK) and (string(lName) = aFocusedName);

  Assert.IsTrue(Supports(aProvider, IAccessibilityProviderChildAccess, lChildAccess), lKind);
  Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accChildCount(lChildCount), lContext + ' child count');
  for i := 1 to lChildCount do
  begin
    Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildAt(Pred(i), lChildProvider), lContext + ' provider child');
    Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accChild(i, lChildDispatch), lContext + ' accessible child');
    lChild := AccessibleFromDispatch(lChildDispatch);
    lChildFocus := CheckMsaaProviderFocusTree(lChildProvider, lChild, aScenario, aFocusedName, aKinds, aFocusedKind);
    if lChildFocus <> nil then
    begin
      Result := lChildFocus;
    end;
  end;

  if Supports(aProvider, IRawElementProviderFragmentRoot, lRoot) then
  begin
    CheckMsaaFocus(aAccessible, lWindow, lContext, lLogicalSelf, 0, Result);
  end else begin
    CheckMsaaFocus(aAccessible, lWindow, lContext, lLogicalSelf);
  end;
  if lLogicalSelf then
  begin
    Result := aAccessible;
  end;
end;

procedure CheckStandaloneMsaaFocus(const aProvider: IAccessibilityProviderNode; aWindow: HWND;
  const aContext: string);
var
  lAccessible: IAccessible;
  lFocus: OleVariant;
begin
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(aProvider.RawElementProvider);
  CheckMsaaFocus(lAccessible, aWindow, aContext + ' before logical focus');
  aProvider.SetProperty(UIA_HasKeyboardFocusPropertyId, True);
  CheckMsaaFocus(lAccessible, aWindow, aContext + ' with logical focus', True);
  aProvider.SetProperty(UIA_HasKeyboardFocusPropertyId, False);
  CheckMsaaFocus(lAccessible, aWindow, aContext + ' after logical focus');
  aProvider.Disconnect;
  lFocus := 1;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, lAccessible.Get_accFocus(lFocus),
    aContext + ' after disconnect must return CO_E_OBJNOTCONNECTED.');
  Assert.IsTrue(VarIsEmpty(lFocus), aContext + ' after disconnect must clear focus output.');
end;

procedure TAccessibilityMsaaTests.MsaaFocusAgreesWithStateAcrossFrameworkObjects(const aScenario: string);
var
  lAdvGrid: TAdvStringGrid;
  lButton: TButton;
  lCellGrid: TStringGrid;
  lCheckList: TCheckListBox;
  lEdit: TEdit;
  lForm: TForm;
  lKind: string;
  lKinds: TStringList;
  lList: TListBox;
  lMemo: TMemo;
  lPage: TPageControl;
  lPanel: TPanel;
  lProvider: IAccessibilityProviderNode;
  lRegistry: IAccessibilityAdapterRegistry;
  lRowGrid: TStringGrid;
  lSheet: TTabSheet;
  lSpeedButton: TSpeedButton;
  lStatus: TStatusBar;

  procedure CheckTree(aFocusedWindow: TWinControl; const aFocusedName: string = '';
    const aFocusedKind: string = '');
  var
    lFound: IAccessible;
  begin
    Winapi.Windows.SetFocus(aFocusedWindow.Handle);
    Assert.AreEqual<HWND>(aFocusedWindow.Handle, GetFocus, aFocusedWindow.ClassName);
    lFound := CheckMsaaProviderFocusTree(lProvider.RawElementProvider,
      TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider), aFocusedWindow.ClassName, aFocusedName,
      lKinds, aFocusedKind);
    Assert.AreEqual(aFocusedName <> '', lFound <> nil, aFocusedName);
  end;

begin
  if (aScenario = 'Toolbar') or (aScenario = 'InactiveToolbar') then
  begin
    CheckActionToolbarFocusInvariant(aScenario);
    Exit;
  end;
  CheckActionMenuFocusInvariant(aScenario);
  if aScenario <> 'Framework' then
  begin
    Exit;
  end;
  lForm := TForm.Create(nil);
  lKinds := TStringList.Create;
  try
    lKinds.Sorted := True;
    lKinds.Duplicates := dupIgnore;
    lForm.SetBounds(80, 80, 750, 580);
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Unrelated edit';
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.SetBounds(12, 40, 220, 170);
    lPanel.Caption := 'Container';
    lPage := TPageControl.Create(lForm);
    lPage.Parent := lPanel;
    lPage.Align := alClient;
    lSheet := TTabSheet.Create(lForm);
    lSheet.PageControl := lPage;
    lSheet.Caption := 'Page';
    lPage.ActivePage := lSheet;
    lButton := TButton.Create(lForm);
    lButton.Parent := lSheet;
    lButton.Caption := 'Windowed button';
    lSpeedButton := TSpeedButton.Create(lForm);
    lSpeedButton.Parent := lSheet;
    lSpeedButton.SetBounds(12, 55, 70, 24);
    lSpeedButton.Caption := 'Virtual button';
    lMemo := TMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.SetBounds(250, 40, 180, 70);
    lMemo.Lines.Add('First line');
    lMemo.Lines.Add('Second line');
    lList := TListBox.Create(lForm);
    lList.Parent := lForm;
    lList.SetBounds(250, 120, 140, 60);
    lList.Items.Add('First list item');
    lList.Items.Add('Second list item');
    lList.ItemIndex := 1;
    lCheckList := TCheckListBox.Create(lForm);
    lCheckList.Parent := lForm;
    lCheckList.SetBounds(400, 120, 145, 60);
    lCheckList.Items.Add('First checklist item');
    lCheckList.Items.Add('Second checklist item');
    lCheckList.ItemIndex := 0;
    lStatus := TStatusBar.Create(lForm);
    lStatus.Parent := lForm;
    lStatus.SimplePanel := True;
    lStatus.SimpleText := 'Status';
    lCellGrid := TStringGrid.Create(lForm);
    lCellGrid.Parent := lForm;
    lCellGrid.SetBounds(12, 235, 200, 100);
    lCellGrid.Options := lCellGrid.Options + [goEditing];
    lCellGrid.Cells[1, 1] := 'VCL focus cell';
    lRowGrid := TStringGrid.Create(lForm);
    lRowGrid.Parent := lForm;
    lRowGrid.SetBounds(225, 235, 200, 100);
    lRowGrid.Options := lRowGrid.Options + [goRowSelect];
    lRowGrid.Cells[1, 1] := 'VCL focus row';
    lAdvGrid := TAdvStringGrid.Create(lForm);
    lAdvGrid.Parent := lForm;
    lAdvGrid.SetBounds(440, 235, 200, 100);
    lAdvGrid.Cells[1, 1] := 'TMS focus cell';
    lAdvGrid.Col := 1;
    lAdvGrid.Row := 1;

    lForm.Show;
    lRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm, lRegistry);
    CheckTree(lEdit);
    lForm.ActiveControl := nil;
    CheckTree(lForm);
    CheckTree(lPanel);
    CheckTree(lPage);
    CheckTree(lSheet);
    CheckTree(lStatus);
    CheckTree(lButton);
    CheckTree(lMemo);
    CheckTree(lList, 'Second list item');
    CheckTree(lCheckList, 'First checklist item');
    CheckTree(lCellGrid, 'VCL focus cell');
    lCellGrid.EditorMode := True;
    Assert.IsTrue(IsChild(lCellGrid.Handle, GetFocus), 'The in-place editor must have keyboard focus.');
    Assert.IsNotNull(CheckMsaaProviderFocusTree(lProvider.RawElementProvider,
      TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider), 'Grid editor', 'VCL focus cell', lKinds));
    lCellGrid.EditorMode := False;
    CheckTree(lRowGrid, 'VCL focus row', 'TAccessibilityStringGridRowProvider');
    CheckTree(lAdvGrid, 'TMS focus cell');
    CheckTree(lEdit);
    for lKind in ['TAccessibilityVclFormProviderRoot', 'TAccessibilityVclControlProvider',
      'TAccessibilityMemoProvider', 'TAccessibilityMemoLineProvider', 'TAccessibilityListBoxProvider',
      'TAccessibilityListBoxItemProvider', 'TAccessibilityStatusBarProvider', 'TAccessibilityStringGridProvider',
      'TAccessibilityStringGridRowProvider', 'TAccessibilityStringGridCellProvider',
      'TAccessibilityAdvStringGridProvider', 'TAccessibilityAdvStringGridCellProvider'] do
    begin
      Assert.IsTrue(lKinds.IndexOf(lKind) >= 0, lKind);
    end;

    CheckStandaloneMsaaFocus(TAccessibilityProviderFactory.CreateFragment([960]), 0, 'Standalone virtual leaf');
    CheckStandaloneMsaaFocus(TAccessibilityProviderFactory.CreateRoot([961], lPanel.Handle), lPanel.Handle,
      'Standalone HWND root');
  finally
    lKinds.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaFocusDistinguishesUnfocusedLeafFromFocusedSelf;
var
  lAccessible: IAccessible;
  lFocus: OleVariant;
  lProvider: IAccessibilityProviderNode;
begin
  lProvider := TAccessibilityProviderFactory.CreateFragment([916]);
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
  lFocus := CHILDID_SELF;
  Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accFocus(lFocus));
  Assert.AreEqual(varEmpty, VarType(lFocus));

  lProvider.SetProperty(UIA_HasKeyboardFocusPropertyId, True);
  Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accFocus(lFocus));
  Assert.AreEqual(CHILDID_SELF, Integer(lFocus));
end;

procedure TAccessibilityMsaaTests.MsaaFocusReturnsSelfForFocusedFormWindow;
var
  lAccessible: IAccessible;
  lFocus: OleVariant;
  lForm: TForm;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Show;
    Winapi.Windows.SetFocus(lForm.Handle);
    Assert.AreEqual<HWND>(lForm.Handle, GetFocus, 'The form HWND must own keyboard focus.');
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);

    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accFocus(lFocus));
    Assert.AreEqual(CHILDID_SELF, Integer(lFocus));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaFocusTracksFocusedDescendantWindow(const aCase: string);
var
  lAccessible: IAccessible;
  lContainer: TWinControl;
  lFocus: OleVariant;
  lFocusedControl: TWinControl;
  lFocusedItem: IRawElementProviderFragment;
  lFocusWindow: THandle;
  lForm: TForm;
  lFormProvider: IRawElementProviderSimple;
  lGrid: TStringGrid;
  lLookup: IAccessibilityVclProviderLookup;
  lOtherForm: TForm;
  lPageControl: TPageControl;
  lPanel: TPanel;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderFragmentRoot;
  lSheet: TTabSheet;
  lStandard: IAccessible;

begin
  lForm := TForm.Create(nil);
  try
    lContainer := lForm;
    lOtherForm := nil;
    lGrid := nil;
    if (aCase = 'Panel') or (aCase = 'Unrelated') then
    begin
      lPanel := TPanel.Create(lForm);
      lPanel.Parent := lForm;
      lPanel.Caption := 'Focus container';
      lContainer := lPanel;
    end else if aCase = 'TabSheet' then
    begin
      lPageControl := TPageControl.Create(lForm);
      lPageControl.Parent := lForm;
      lSheet := TTabSheet.Create(lForm);
      lSheet.PageControl := lPageControl;
      lSheet.Caption := 'Focus page';
      lPageControl.ActivePage := lSheet;
      lContainer := lSheet;
    end;

    if (aCase = 'Panel') or (aCase = 'TabSheet') then
    begin
      lFocusedControl := TButton.Create(lForm);
      lFocusedControl.Parent := lContainer;
    end else if (aCase = 'NoRows') or (aCase = 'Scrolled') then
    begin
      lGrid := TStringGrid.Create(lForm);
      lGrid.Parent := lForm;
      lGrid.Options := lGrid.Options + [goRowSelect];
      lGrid.FixedRows := 0;
      if aCase = 'NoRows' then
      begin
        // VCL clamps RowCount to one. Make its only row inaccessible through the viewport.
        lGrid.RowCount := 1;
        lGrid.RowHeights[0] := 0;
      end else begin
        lGrid.RowCount := 32;
        lGrid.Row := 1;
        lGrid.TopRow := 20;
      end;
      lFocusedControl := lGrid;
    end else if aCase = 'ComboBox' then
    begin
      lFocusedControl := TComboBox.Create(lForm);
      TComboBox(lFocusedControl).Style := csDropDownList;
      lFocusedControl.Parent := lForm;
    end else begin
      if aCase = 'OtherForm' then
      begin
        lOtherForm := TForm.Create(lForm);
        lFocusedControl := TEdit.Create(lOtherForm);
        lFocusedControl.Parent := lOtherForm;
      end else begin
        lFocusedControl := TEdit.Create(lForm);
        lFocusedControl.Parent := lForm;
      end;
    end;

    lForm.Show;
    TAccessibilityManager.Install(lForm);
    if lOtherForm <> nil then
    begin
      lOtherForm.Show;
    end;
    Winapi.Windows.SetFocus(lFocusedControl.Handle);
    Assert.AreEqual<HWND>(lFocusedControl.Handle, GetFocus);
    if lOtherForm <> nil then
    begin
      Assert.AreEqual<HWND>(lOtherForm.Handle, GetActiveWindow);
    end;
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lFormProvider));
    Assert.IsTrue(Supports(lFormProvider, IAccessibilityVclProviderLookup, lLookup));
    if lGrid <> nil then
    begin
      Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lProvider));
      Assert.IsTrue(Supports(lProvider, IRawElementProviderFragmentRoot, lRoot));
      Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lFocusedItem));
      Assert.IsNull(lFocusedItem, 'The focused grid must have no accessible current item.');
      Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lGrid.Handle, OBJID_CLIENT,
        IID_IAccessible, lAccessible));
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accFocus(lFocus));
      Assert.AreEqual(CHILDID_SELF, Integer(lFocus));
    end;
    if lContainer = lForm then
    begin
      Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lForm.Handle, OBJID_CLIENT,
        IID_IAccessible, lAccessible));
    end else begin
      Assert.IsTrue(lLookup.TryFindProviderForControl(lContainer, lProvider),
        'The semantic tree must expose the queried container.');
      lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider);
    end;

    lFocus := CHILDID_SELF;
    if (aCase = 'Unrelated') or (aCase = 'OtherForm') then
    begin
      Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accFocus(lFocus));
      Assert.AreEqual(varEmpty, VarType(lFocus));
      Exit;
    end;

    Assert.IsTrue(IsChild(lContainer.Handle, lFocusedControl.Handle));
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lFocusedControl.Handle, OBJID_WINDOW,
      IID_IAccessible, lStandard));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accFocus(lFocus),
      'MSAA must report the focused descendant window.');
    Assert.AreEqual(varDispatch, VarType(lFocus));
    Assert.AreEqual(AccessibleRole(lStandard), AccessibleRole(IDispatch(lFocus) as IAccessible));
    lFocusWindow := 0;
    Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(IDispatch(lFocus) as IAccessible, lFocusWindow));
    Assert.AreEqual<THandle>(lFocusedControl.Handle, lFocusWindow);
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaFocusReturnsCurrentStringGridCell;
var
  lAccessible: IAccessible;
  lCellAccessible: IAccessible;
  lCellDispatch: IDispatch;
  lFocus: OleVariant;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(12, 12, 260, 120);
    lGrid.ColCount := 2;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Cells[1, 1] := 'Alice';
    lGrid.Cells[1, 2] := 'Contoso';
    lGrid.Col := 1;
    lGrid.Row := 2;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lGridFragment := FirstChild(FragmentFromProvider(lProvider));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lGridFragment));

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lFocus := Unassigned;
      Assert.AreEqual(S_OK, lAccessible.Get_accFocus(lFocus));
      Assert.AreEqual(varDispatch, VarType(lFocus));

      lCellDispatch := IDispatch(TVarData(lFocus).VDispatch);
      lCellAccessible := AccessibleFromDispatch(lCellDispatch);
      Assert.AreEqual('Contoso', AccessibleName(lCellAccessible));
      Assert.AreEqual(ROLE_SYSTEM_CELL, AccessibleRole(lCellAccessible));

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.ProviderRootGetFocusCount,
        'MSAA grid focus should use the provider direct focused-item path, not generic root GetFocus traversal.');
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaCheckboxAndRadioExposePlatformRoleAndState;
var
  lCheckedAccessible: IAccessible;
  lCheckedBox: TCheckBox;
  lCheckedFragment: IRawElementProviderFragment;
  lForm: TForm;
  lMixedAccessible: IAccessible;
  lMixedBox: TCheckBox;
  lMixedFragment: IRawElementProviderFragment;
  lProvider: IAccessibilityProviderNode;
  lRadioAccessible: IAccessible;
  lRadioFragment: IRawElementProviderFragment;
  lRadioSelected: TRadioButton;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lCheckedBox := TCheckBox.Create(lForm);
    lCheckedBox.Caption := 'Include archived rows';
    lCheckedBox.Checked := True;
    lCheckedBox.Parent := lForm;

    lMixedBox := TCheckBox.Create(lForm);
    lMixedBox.Caption := 'Partially available';
    lMixedBox.AllowGrayed := True;
    lMixedBox.State := cbGrayed;
    lMixedBox.Parent := lForm;

    lRadioSelected := TRadioButton.Create(lForm);
    lRadioSelected.Caption := 'Compact';
    lRadioSelected.Checked := True;
    lRadioSelected.Parent := lForm;

    lForm.HandleNeeded;
    lCheckedBox.HandleNeeded;
    lMixedBox.HandleNeeded;
    lRadioSelected.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lCheckedFragment := FirstChild(FragmentFromProvider(lProvider));
    lMixedFragment := NextSibling(lCheckedFragment);
    lRadioFragment := NextSibling(lMixedFragment);

    lCheckedAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lCheckedFragment));
    Assert.AreEqual('Include archived rows', AccessibleName(lCheckedAccessible));
    Assert.AreEqual(ROLE_SYSTEM_CHECKBUTTON, AccessibleRole(lCheckedAccessible));
    Assert.IsTrue((AccessibleState(lCheckedAccessible) and STATE_SYSTEM_CHECKED) <> 0);

    lMixedAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lMixedFragment));
    Assert.AreEqual(ROLE_SYSTEM_CHECKBUTTON, AccessibleRole(lMixedAccessible));
    Assert.IsTrue((AccessibleState(lMixedAccessible) and STATE_SYSTEM_MIXED) <> 0);

    lRadioAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lRadioFragment));
    Assert.AreEqual('Compact', AccessibleName(lRadioAccessible));
    Assert.AreEqual(ROLE_SYSTEM_RADIOBUTTON, AccessibleRole(lRadioAccessible));
    Assert.IsTrue((AccessibleState(lRadioAccessible) and STATE_SYSTEM_CHECKED) <> 0);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaStateReadsDirectStatePropertiesWithoutPatternProbes;
var
  lAccessible: IAccessible;
  lProvider: TCountingMsaaStateProvider;
  lState: OleVariant;
begin
  lProvider := TCountingMsaaStateProvider.Create;
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
  lState := Unassigned;

  Assert.AreEqual(S_OK, lAccessible.Get_accState(CHILDID_SELF, lState));

  Assert.IsTrue((Integer(lState) and STATE_SYSTEM_CHECKED) <> 0);
  Assert.AreEqual(1, lProvider.SelectionPropertyProbeCount,
    'MSAA state composition should test SelectionItem state with one direct property read.');
  Assert.AreEqual(1, lProvider.TogglePropertyProbeCount,
    'MSAA state composition should read Toggle state once, not once for support and again for state.');
  Assert.AreEqual(0, lProvider.PatternProbeCount,
    'MSAA state composition should not probe UIA pattern providers when direct state properties are available.');
end;

procedure TAccessibilityMsaaTests.MsaaCommonSpeechPropertiesUseDirectProviderAccess;
var
  lCheckBox: TCheckBox;
  lCheckBoxAccessible: IAccessible;
  lCheckBoxFragment: IRawElementProviderFragment;
  lEdit: TEdit;
  lEditAccessible: IAccessible;
  lEditFragment: IRawElementProviderFragment;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lName: WideString;
  lProvider: IAccessibilityProviderNode;
  lRole: OleVariant;
  lState: OleVariant;
  lValue: WideString;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lEdit := TEdit.Create(lForm);
    lEdit.Text := 'Search value';
    lEdit.Parent := lForm;

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Checked := True;
    lCheckBox.Parent := lForm;

    lForm.HandleNeeded;
    lEdit.HandleNeeded;
    lCheckBox.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lEditFragment := FirstChild(FragmentFromProvider(lProvider));
    lCheckBoxFragment := NextSibling(lEditFragment);
    lEditAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lEditFragment));
    lCheckBoxAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lCheckBoxFragment));

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lValue := '';
      Assert.AreEqual(S_OK, lEditAccessible.Get_accValue(CHILDID_SELF, lValue));
      Assert.AreEqual('Search value', string(lValue));

      lName := '';
      Assert.AreEqual(S_OK, lCheckBoxAccessible.Get_accName(CHILDID_SELF, lName));
      Assert.AreEqual('Include archived rows', string(lName));
      lRole := Unassigned;
      Assert.AreEqual(S_OK, lCheckBoxAccessible.Get_accRole(CHILDID_SELF, lRole));
      Assert.AreEqual(ROLE_SYSTEM_CHECKBUTTON, Integer(lRole));
      lState := Unassigned;
      Assert.AreEqual(S_OK, lCheckBoxAccessible.Get_accState(CHILDID_SELF, lState));
      Assert.IsTrue((Integer(lState) and STATE_SYSTEM_CHECKED) <> 0);

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.ProviderGetPropertyValueCount,
        'MSAA speech properties should read framework provider properties in-process.');
      Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount,
        'MSAA speech properties should read framework provider patterns in-process.');
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaLocationUsesDirectProviderGeometry;
var
  lAccessible: IAccessible;
  lButton: TButton;
  lButtonFragment: IRawElementProviderFragment;
  lForm: TForm;
  lHeight: Integer;
  lLeft: Integer; //PALOFF WARN46 output argument verifies the API call path
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lProvider: IAccessibilityProviderNode;
  lTop: Integer; //PALOFF WARN46 output argument verifies the API call path
  lWidth: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lButton := TButton.Create(lForm);
    lButton.Caption := 'Apply';
    lButton.SetBounds(24, 32, 88, 28);
    lButton.Parent := lForm;

    lForm.HandleNeeded;
    lButton.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lButtonFragment := FirstChild(FragmentFromProvider(lProvider));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lButtonFragment));

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lLeft := 0;
      lTop := 0;
      lWidth := 0;
      lHeight := 0;
      Assert.AreEqual(S_OK, lAccessible.accLocation(lLeft, lTop, lWidth, lHeight, CHILDID_SELF));
      Assert.IsTrue(lWidth > 0, 'MSAA location should expose a positive width.');
      Assert.IsTrue(lHeight > 0, 'MSAA location should expose a positive height.');

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.ProviderGetBoundingRectangleCount,
        'MSAA accLocation should read provider bounds through direct geometry access.');
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaVclCaptionAndHelpStayCurrent;
var
  lAccessible: IAccessible;
  lButton: TButton;
  lButtonFragment: IRawElementProviderFragment;
  lForm: TForm;
  lHelp: WideString;
  lName: WideString;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lButton := TButton.Create(lForm);
    lButton.Caption := 'Button initial';
    lButton.Hint := 'Button initial hint';
    lButton.Parent := lForm;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lButtonFragment := FirstChild(FragmentFromProvider(lProvider));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(lButtonFragment));

    lButton.Caption := 'Button updated';
    lButton.Hint := 'Button updated hint';

    lName := '';
    Assert.AreEqual(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual('Button updated', string(lName));
    lHelp := '';
    Assert.AreEqual(S_OK, lAccessible.Get_accHelp(CHILDID_SELF, lHelp));
    Assert.AreEqual('Button updated hint', string(lHelp));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaHitTestUsesDirectProviderRootAccess;
var
  lAccessible: IAccessible;
  lButton: TButton;
  lForm: TForm;
  lHit: OleVariant;
  lHitAccessible: IAccessible;
  lHitDispatch: IDispatch;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lButton := TButton.Create(lForm);
    lButton.Caption := 'Apply';
    lButton.SetBounds(24, 32, 88, 28);
    lButton.Parent := lForm;

    lForm.HandleNeeded;
    lButton.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
    lPoint := lButton.ClientToScreen(Point(lButton.Width div 2, lButton.Height div 2));

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lHit := Unassigned;
      Assert.AreEqual(S_OK, lAccessible.accHitTest(lPoint.X, lPoint.Y, lHit));
      Assert.AreEqual(varDispatch, VarType(lHit));

      lHitDispatch := IDispatch(TVarData(lHit).VDispatch);
      lHitAccessible := AccessibleFromDispatch(lHitDispatch);
      Assert.AreEqual('Apply', AccessibleName(lHitAccessible));

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.ProviderRootElementProviderFromPointCount,
        'MSAA hit testing should use direct framework root access instead of the public UIA hit-test callback.');
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaHitTestMissUsesDirectProviderRootAccess;
var
  lAccessible: IAccessible;
  lButton: TButton;
  lForm: TForm;
  lHit: OleVariant;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lButton := TButton.Create(lForm);
    lButton.Caption := 'Apply';
    lButton.SetBounds(24, 32, 88, 28);
    lButton.Parent := lForm;

    lForm.HandleNeeded;
    lButton.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
    lPoint := lForm.ClientToScreen(Point(220, 100));

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lHit := Unassigned;
      Assert.AreEqual(S_OK, lAccessible.accHitTest(lPoint.X, lPoint.Y, lHit));
      Assert.AreEqual(CHILDID_SELF, Integer(lHit));

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.ProviderRootElementProviderFromPointCount,
        'MSAA hit-test misses should not fall back to the public UIA root hit-test callback.');
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaHitTestUsesDirectNestedProviderRootAccess;
var
  lAccessible: IAccessible;
  lCellRect: TRect;
  lForm: TForm;
  lGrid: TStringGrid;
  lHit: OleVariant;
  lHitAccessible: IAccessible;
  lHitDispatch: IDispatch;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lPoint: TPoint;
  lProvider: IAccessibilityProviderNode;
begin
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(12, 12, 260, 120);
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lGrid.Cells[1, 1] := 'Grid item';

    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
    lCellRect := lGrid.CellRect(1, 1);
    lPoint := lGrid.ClientToScreen(lCellRect.CenterPoint);

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lHit := Unassigned;
      Assert.AreEqual(S_OK, lAccessible.accHitTest(lPoint.X, lPoint.Y, lHit));
      Assert.AreEqual(varDispatch, VarType(lHit));

      lHitDispatch := IDispatch(TVarData(lHit).VDispatch);
      lHitAccessible := AccessibleFromDispatch(lHitDispatch);
      Assert.AreEqual('Grid item', AccessibleName(lHitAccessible));
      Assert.AreEqual(ROLE_SYSTEM_CELL, AccessibleRole(lHitAccessible));

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.ProviderRootElementProviderFromPointCount,
        'MSAA nested hit testing should stay on direct framework root access.');
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaDirectAccessIsResolvedOncePerAccessibleWrapper;
var
  lAccessible: IAccessible;
  lHelp: WideString;
  lName: WideString;
  lProvider: TCountingDirectAccessProvider;
  lRole: OleVariant;
  lSimple: IRawElementProviderSimple;
  lState: OleVariant;
  lValue: WideString;
begin
  CreateCountingDirectAccessProvider(lProvider, lSimple);
  try
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lSimple);
    lProvider.ResetDirectAccessQueryCount;

    lName := '';
    Assert.AreEqual(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual('Synthetic checkbox', string(lName));

    lRole := Unassigned;
    Assert.AreEqual(S_OK, lAccessible.Get_accRole(CHILDID_SELF, lRole));
    Assert.AreEqual(ROLE_SYSTEM_CHECKBUTTON, Integer(lRole));

    lState := Unassigned;
    Assert.AreEqual(S_OK, lAccessible.Get_accState(CHILDID_SELF, lState));
    Assert.IsTrue((Integer(lState) and STATE_SYSTEM_CHECKED) <> 0);

    lValue := '';
    Assert.AreEqual(S_OK, lAccessible.Get_accValue(CHILDID_SELF, lValue));
    Assert.AreEqual('Synthetic value', string(lValue));

    lHelp := '';
    Assert.AreEqual(S_OK, lAccessible.Get_accHelp(CHILDID_SELF, lHelp));
    Assert.AreEqual('Synthetic help', string(lHelp));

    Assert.AreEqual(0, lProvider.DirectAccessQueryCount,
      'MSAA wrapper should cache direct provider access instead of querying the same interface per property.');
  finally
    lAccessible := nil;
    lSimple := nil;
    lProvider.Free;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaObjectCacheReusesWrapperUntilCleared;
var
  lCachedAccessible: IAccessible;
  lCoInit: HRESULT;
  lFirst: IAccessible;
  lProvider: TCountingDirectAccessProvider;
  lSecond: IAccessible;
  lSimple: IRawElementProviderSimple;
  lThird: IAccessible;
begin
  lCachedAccessible := nil;
  lCoInit := CoInitialize(nil);
  CreateCountingDirectAccessProvider(lProvider, lSimple);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lProvider.ResetDirectAccessQueryCount;

    lFirst := AccessibleFromProviderWithCache(lSimple, lCachedAccessible);
    lSecond := AccessibleFromProviderWithCache(lSimple, lCachedAccessible);
    Assert.IsTrue(SameAccessibleIdentity(lFirst, lSecond));
    Assert.AreEqual(1, lProvider.DirectAccessQueryCount,
      'Repeated requests must not resolve wrapper interfaces again.');

    lCachedAccessible := nil;
    lThird := AccessibleFromProviderWithCache(lSimple, lCachedAccessible);
    Assert.IsFalse(SameAccessibleIdentity(lFirst, lThird));
    Assert.AreEqual(2, lProvider.DirectAccessQueryCount,
      'Clearing the cache must release its wrapper and create one replacement on demand.');
  finally
    lCachedAccessible := nil;
    lFirst := nil;
    lSecond := nil;
    lSimple := nil;
    lThird := nil;
    lProvider.Free;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityMsaaTests.MsaaMaskedEditExposesProtectedStateAndGuardsText;
const
  cMarker = 'SyntheticMsaaMaskedMarker';
var
  lAccessible: IAccessible;
  lEdit: TEdit;
  lExposed: Boolean;
  lForm: TForm;
  lHelp: WideString;
  lName: WideString;
  lRoot: IAccessibilityProviderNode;
  lState: OleVariant;
  lValue: WideString;
begin
  lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Name := 'ProtectedEdit';
    lEdit.Text := cMarker;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(SimpleProvider(FirstChild(FragmentFromProvider(lRoot))));
    lEdit.PasswordChar := '*';

    Assert.AreEqual(S_OK, lAccessible.Get_accValue(CHILDID_SELF, lValue));
    Assert.AreEqual(lExposed, Pos(cMarker, string(lValue)) > 0);
    Assert.AreEqual(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual(lExposed, Pos(cMarker, string(lName)) > 0);
    Assert.AreEqual(S_OK, lAccessible.Get_accState(CHILDID_SELF, lState));
    Assert.IsTrue((Integer(lState) and STATE_SYSTEM_PROTECTED) <> 0);

    lEdit.PasswordChar := #0;
    Assert.AreEqual(S_OK, lAccessible.Get_accState(CHILDID_SELF, lState));
    Assert.IsFalse((Integer(lState) and STATE_SYSTEM_PROTECTED) <> 0);
    lEdit.Text := ' R&D team ';
    Assert.AreEqual(S_OK, lAccessible.Get_accValue(CHILDID_SELF, lValue));
    Assert.AreEqual(' R&D team ', string(lValue));
    lEdit.Text := '';
    lEdit.TextHint := 'Type a reference';
    Assert.AreEqual(S_OK, lAccessible.Get_accValue(CHILDID_SELF, lValue));
    Assert.AreEqual('', string(lValue));
    Assert.AreEqual(S_OK, lAccessible.Get_accHelp(CHILDID_SELF, lHelp));
    Assert.AreEqual('Type a reference', string(lHelp));
  finally
    lForm.Free;
  end;
end;

type
  TMsaaDisconnectProbeNode = class(TAccessibilityProviderNode)
  private
    fDestroyedFlag: PBoolean;
  public
    constructor CreateProbe(aDestroyedFlag: PBoolean);
    destructor Destroy; override;
    procedure RemoveChildWithoutDisconnect(const aChild: IAccessibilityProviderNode);
  end;

constructor TMsaaDisconnectProbeNode.CreateProbe(aDestroyedFlag: PBoolean);
begin
  fDestroyedFlag := aDestroyedFlag;
  inherited CreateNode([UiaAppendRuntimeId, 999001], 0, nil, nil);
end;

destructor TMsaaDisconnectProbeNode.Destroy;
begin
  if fDestroyedFlag <> nil then
  begin
    fDestroyedFlag^ := True;
  end;
  inherited Destroy;
end;

procedure TMsaaDisconnectProbeNode.RemoveChildWithoutDisconnect(const aChild: IAccessibilityProviderNode);
begin
  RemoveChildNode(aChild, False);
end;

// Releases a marshal packet that no apartment unmarshaled, then its stream. Call it on the apartment that marshaled
// the packet: releasing only the stream would leave the marshaled reference, and with it the stub, outstanding.
procedure ReleaseUnconsumedMarshalStream(var aStream: Pointer);
var
  lNewPosition: LargeUInt;
  lStream: IStream;
begin
  if aStream = nil then
  begin
    Exit;
  end;
  Pointer(lStream) := aStream;
  aStream := nil;
  if Succeeded(lStream.Seek(0, STREAM_SEEK_SET, lNewPosition)) then
  begin
    CoReleaseMarshalData(lStream);
  end;
end;

// Marshals aAccessible for another apartment and hands the stream reference to aStreamPtr before checking the result,
// so the cleanup of the caller sees every packet that exists.
function MarshalAccessibleToStream(const aAccessible: IAccessible; out aStreamPtr: Pointer): HRESULT;
var
  lStream: IStream;
begin
  aStreamPtr := nil;
  Result := CoMarshalInterThreadInterfaceInStream(IID_IAccessible, aAccessible, lStream);
  aStreamPtr := Pointer(lStream);
  Pointer(lStream) := nil;
end;

type
  // Holds a proxy to an MSAA wrapper on a multithreaded-apartment thread, as an out-of-process client would, until
  // CallAfterRelease calls it once more and releases it.
  TMtaAccessibleHolder = class
  private
    fCallResult: HRESULT;
    // Written only by the worker, before it signals fUnmarshaled; read it only after WaitUntilHeld succeeded.
    fError: string;
    fRelease: TEvent;
    fStreamPtr: Pointer;
    fUnmarshaled: TEvent;
    fWorker: TThread;
    function EndWorker(out aError: string): Boolean;
    procedure Run;
  public
    constructor Create;
    // Free only through Dispose: the worker uses this object until it ends.
    destructor Destroy; override;
    // Ends the worker, bounded, and frees aHolder. A worker that does not end even after its outgoing call was
    // cancelled is reported on the error output and abandoned with its holder instead of blocking the test run.
    class procedure Dispose(var aHolder: TMtaAccessibleHolder); static;
    function CallAfterRelease(out aResult: HRESULT): Boolean;
    function Hold(const aAccessible: IAccessible): HRESULT;
    function WaitUntilHeld: Boolean;
    property Error: string read fError;
  end;

const
  cMtaHolderTimeoutMs = 10000;

// Not declared by Winapi.ActiveX.
function CoCancelCall(dwThreadId: DWORD; ulTimeout: ULONG): HRESULT; stdcall; external 'ole32.dll';
function CoEnableCallCancellation(pReserved: Pointer): HRESULT; stdcall; external 'ole32.dll';

// Waits for aHandle while dispatching the messages that cross-apartment calls into this STA need. The deadline is
// checked before every message and each pass dispatches a bounded number, so a queue that never drains cannot hold
// the wait past it.
function PumpUntilSignaled(aHandle: THandle; aTimeoutMs: Cardinal): Boolean;
const
  cMaxMessagesPerPass = 100;
var
  lMsg: TMsg;
  lPumped: Integer;
  lStopwatch: TStopwatch;
begin
  lStopwatch := TStopwatch.StartNew;
  repeat
    if WaitForSingleObject(aHandle, 0) = WAIT_OBJECT_0 then
    begin
      Exit(True);
    end;
    lPumped := 0;
    while (lPumped < cMaxMessagesPerPass) and (lStopwatch.ElapsedMilliseconds < aTimeoutMs) and
      PeekMessage(lMsg, 0, 0, 0, PM_REMOVE) do
    begin
      TranslateMessage(lMsg);
      DispatchMessage(lMsg);
      Inc(lPumped);
    end;
    MsgWaitForMultipleObjects(1, aHandle, False, 10, QS_ALLINPUT);
  until lStopwatch.ElapsedMilliseconds >= aTimeoutMs;
  Result := WaitForSingleObject(aHandle, 0) = WAIT_OBJECT_0;
end;

constructor TMtaAccessibleHolder.Create;
begin
  inherited Create;
  fCallResult := S_OK;
  fRelease := TEvent.Create(nil, True, False, '');
  fUnmarshaled := TEvent.Create(nil, True, False, '');
end;

destructor TMtaAccessibleHolder.Destroy;
begin
  // Dispose has ended the worker. A packet it did not unmarshal is released on this, the marshaling apartment.
  ReleaseUnconsumedMarshalStream(fStreamPtr);
  fUnmarshaled.Free;
  fRelease.Free;
  inherited Destroy;
end;

class procedure TMtaAccessibleHolder.Dispose(var aHolder: TMtaAccessibleHolder);
var
  lError: string;
  lHolder: TMtaAccessibleHolder;
begin
  lHolder := aHolder;
  aHolder := nil;
  if lHolder = nil then
  begin
    Exit;
  end;
  if lHolder.EndWorker(lError) then
  begin
    lHolder.Free;
  end else begin
    // lError is local: the abandoned worker may still write the holder's fields.
    System.WriteLn(ErrOutput, 'TMtaAccessibleHolder: ' + lError +
      ' The worker thread and its holder are abandoned, not freed.');
  end;
end;

// Lets the worker make its last call and waits for it to end while pumping this STA, which the call may need. A
// worker still blocked after that, such as in a call this STA cannot answer, has its outgoing call cancelled and gets
// one more bounded wait. On a timeout the reason goes to aError only, never to a field the worker also writes.
function TMtaAccessibleHolder.EndWorker(out aError: string): Boolean;
begin
  aError := '';
  fRelease.SetEvent;
  if fWorker = nil then
  begin
    Exit(True);
  end;
  Result := PumpUntilSignaled(fWorker.Handle, cMtaHolderTimeoutMs);
  if not Result then
  begin
    CoCancelCall(fWorker.ThreadID, 0);
    Result := PumpUntilSignaled(fWorker.Handle, cMtaHolderTimeoutMs);
  end;
  if not Result then
  begin
    aError := Format('The MTA worker thread %d did not end within %d ms, even after its call was cancelled.',
      [fWorker.ThreadID, 2 * cMtaHolderTimeoutMs]);
    Exit;
  end;
  FreeAndNil(fWorker);
end;

function TMtaAccessibleHolder.CallAfterRelease(out aResult: HRESULT): Boolean;
var
  lError: string;
begin
  aResult := E_FAIL;
  Result := (fWorker <> nil) and EndWorker(lError);
  if Result then
  begin
    // The worker has ended, so its call result is final.
    aResult := fCallResult;
  end else if lError <> '' then
  begin
    System.WriteLn(ErrOutput, 'TMtaAccessibleHolder: ' + lError);
  end;
end;

function TMtaAccessibleHolder.Hold(const aAccessible: IAccessible): HRESULT;
begin
  Result := MarshalAccessibleToStream(aAccessible, fStreamPtr);
  if Succeeded(Result) then
  begin
    fWorker := TThread.CreateAnonymousThread(Run);
    fWorker.FreeOnTerminate := False;
    fWorker.Start;
  end;
end;

procedure TMtaAccessibleHolder.Run;
var
  lChildCount: Integer;
  lRemote: IAccessible;
  lResult: HRESULT;
begin
  lResult := CoInitializeEx(nil, COINIT_MULTITHREADED);
  if Failed(lResult) then
  begin
    fError := Format('CoInitializeEx failed: 0x%.8x', [Cardinal(lResult)]);
    fUnmarshaled.SetEvent;
    Exit;
  end;
  try
    // Lets EndWorker cancel a proxy call that this thread cannot complete.
    CoEnableCallCancellation(nil);
    lResult := CoGetInterfaceAndReleaseStream(IStream(fStreamPtr), IID_IAccessible, lRemote);
    fStreamPtr := nil;
    if Failed(lResult) then
    begin
      fError := Format('Unmarshal failed: 0x%.8x', [Cardinal(lResult)]);
    end;
    fUnmarshaled.SetEvent;
    fRelease.WaitFor(cMtaHolderTimeoutMs);
    if lRemote <> nil then
    begin
      lChildCount := -1;
      fCallResult := lRemote.Get_accChildCount(lChildCount);
    end;
    lRemote := nil;
  finally
    CoUninitialize;
  end;
end;

function TMtaAccessibleHolder.WaitUntilHeld: Boolean;
begin
  Result := (fWorker <> nil) and PumpUntilSignaled(fUnmarshaled.Handle, cMtaHolderTimeoutMs);
end;

procedure TAccessibilityMsaaTests.ProviderDisconnectReleasesCrossApartmentMsaaStub;
var
  lAccessible: IAccessible;
  lChildAccessible: IAccessible;
  lChildAccessible2: IAccessible;
  lChildDestroyed: Boolean;
  lChildNode: IAccessibilityProviderNode;
  lChildStreamPtr: Pointer;
  lChildStreamPtr2: Pointer;
  lDeadline: UInt64;
  lMsg: TMsg;
  lPostDisconnectChildHr: HRESULT;
  lPostDisconnectChildHr2: HRESULT;
  lPostDisconnectRootHr: HRESULT;
  lRawChild: IRawElementProviderSimple;
  lRawRoot: IRawElementProviderSimple;
  lReleaseRemote: TEvent;
  lRootDestroyed: Boolean;
  lRootNode: IAccessibilityProviderNode;
  lRootStreamPtr: Pointer;
  lTempAccessible: IAccessible;
  lUnmarshaled: TEvent;
  lWorker: TThread;
  lWorkerError: string;
begin
  lRootDestroyed := False;
  lChildDestroyed := False;
  lRootStreamPtr := nil;
  lChildStreamPtr := nil;
  lChildStreamPtr2 := nil;
  lPostDisconnectRootHr := S_OK;
  lPostDisconnectChildHr := S_OK;
  lPostDisconnectChildHr2 := S_OK;
  lWorkerError := '';
  lUnmarshaled := TEvent.Create(nil, True, False, '');
  lReleaseRemote := TEvent.Create(nil, True, False, '');
  lWorker := nil;
  try
    lRootNode := TMsaaDisconnectProbeNode.CreateProbe(@lRootDestroyed);
    lChildNode := TMsaaDisconnectProbeNode.CreateProbe(@lChildDestroyed);
    lRootNode.AddChild(lChildNode);
    lRawRoot := lRootNode.RawElementProvider;
    lRawChild := lChildNode.RawElementProvider;
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRawRoot);
    lTempAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRawChild);
    lChildAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRawChild);
    lTempAccessible := nil;
    lChildAccessible2 := TAccessibilityMsaaBridge.CreateAccessible(lRawChild);
    lRawRoot := nil;
    lRawChild := nil;
    Assert.AreEqual<HRESULT>(S_OK, MarshalAccessibleToStream(lAccessible, lRootStreamPtr));
    Assert.AreEqual<HRESULT>(S_OK, MarshalAccessibleToStream(lChildAccessible, lChildStreamPtr));
    Assert.AreEqual<HRESULT>(S_OK, MarshalAccessibleToStream(lChildAccessible2, lChildStreamPtr2));
    lChildNode := nil;
    lAccessible := nil;
    lChildAccessible := nil;
    lChildAccessible2 := nil;

    lWorker := TThread.CreateAnonymousThread(
      procedure
      var
        lChildCount: Integer;
        lRemoteChild: IAccessible;
        lRemoteChild2: IAccessible;
        lRemoteRoot: IAccessible;
        lResult: HRESULT;
      begin
        lResult := CoInitializeEx(nil, COINIT_MULTITHREADED);
        if Failed(lResult) then
        begin
          lWorkerError := Format('CoInitializeEx failed: 0x%.8x', [Cardinal(lResult)]);
          lUnmarshaled.SetEvent;
          Exit;
        end;
        try
          lResult := CoGetInterfaceAndReleaseStream(IStream(lRootStreamPtr), IID_IAccessible, lRemoteRoot);
          lRootStreamPtr := nil;
          if Failed(lResult) then
          begin
            lWorkerError := Format('Unmarshal root failed: 0x%.8x', [Cardinal(lResult)]);
          end else begin
            lResult := CoGetInterfaceAndReleaseStream(IStream(lChildStreamPtr), IID_IAccessible, lRemoteChild);
            lChildStreamPtr := nil;
            if Failed(lResult) then
            begin
              lWorkerError := Format('Unmarshal child failed: 0x%.8x', [Cardinal(lResult)]);
            end else begin
              lResult := CoGetInterfaceAndReleaseStream(IStream(lChildStreamPtr2), IID_IAccessible, lRemoteChild2);
              lChildStreamPtr2 := nil;
              if Failed(lResult) then
              begin
                lWorkerError := Format('Unmarshal second child failed: 0x%.8x', [Cardinal(lResult)]);
              end;
            end;
          end;
          lUnmarshaled.SetEvent;
          lReleaseRemote.WaitFor(5000);
          if lRemoteRoot <> nil then
          begin
            lChildCount := -1;
            lPostDisconnectRootHr := lRemoteRoot.Get_accChildCount(lChildCount);
          end;
          if lRemoteChild <> nil then
          begin
            lChildCount := -1;
            lPostDisconnectChildHr := lRemoteChild.Get_accChildCount(lChildCount);
          end;
          if lRemoteChild2 <> nil then
          begin
            lChildCount := -1;
            lPostDisconnectChildHr2 := lRemoteChild2.Get_accChildCount(lChildCount);
          end;
          lRemoteChild2 := nil;
          lRemoteChild := nil;
          lRemoteRoot := nil;
        finally
          CoUninitialize;
        end;
      end);
    lWorker.FreeOnTerminate := False;
    lWorker.Start;

    lDeadline := GetTickCount64 + 5000;
    while (lUnmarshaled.WaitFor(10) = wrTimeout) and (GetTickCount64 < lDeadline) do
    begin
      while PeekMessage(lMsg, 0, 0, 0, PM_REMOVE) do
      begin
        TranslateMessage(lMsg);
        DispatchMessage(lMsg);
      end;
    end;
    Assert.AreEqual(wrSignaled, lUnmarshaled.WaitFor(0), 'Worker thread timed out unmarshaling MSAA proxies.');
    Assert.AreEqual('', lWorkerError, 'Worker thread failed to unmarshal cross-apartment MSAA proxies.');

    lRootNode.Disconnect;
    lRootNode := nil;

    Assert.IsTrue(lChildDestroyed, 'Disconnect must release cross-apartment COM stubs on child MSAA wrappers.');
    Assert.IsTrue(lRootDestroyed, 'Disconnect must release cross-apartment COM stubs on root MSAA wrappers.');

    lReleaseRemote.SetEvent;
    lDeadline := GetTickCount64 + 5000;
    while (WaitForSingleObject(lWorker.Handle, 10) = WAIT_TIMEOUT) and (GetTickCount64 < lDeadline) do
    begin
      while PeekMessage(lMsg, 0, 0, 0, PM_REMOVE) do
      begin
        TranslateMessage(lMsg);
        DispatchMessage(lMsg);
      end;
    end;
    Assert.AreEqual<DWORD>(WAIT_OBJECT_0, WaitForSingleObject(lWorker.Handle, 0),
      'Worker thread timed out calling disconnected MSAA proxies.');
    Assert.IsTrue((lPostDisconnectRootHr = RPC_E_DISCONNECTED) or (lPostDisconnectRootHr = CO_E_OBJNOTCONNECTED),
      Format('Expected RPC_E_DISCONNECTED or CO_E_OBJNOTCONNECTED for root proxy after disconnect, got 0x%.8x.',
        [Cardinal(lPostDisconnectRootHr)]));
    Assert.IsTrue((lPostDisconnectChildHr = RPC_E_DISCONNECTED) or (lPostDisconnectChildHr = CO_E_OBJNOTCONNECTED),
      Format('Expected RPC_E_DISCONNECTED or CO_E_OBJNOTCONNECTED for child proxy after disconnect, got 0x%.8x.',
        [Cardinal(lPostDisconnectChildHr)]));
    Assert.IsTrue((lPostDisconnectChildHr2 = RPC_E_DISCONNECTED) or (lPostDisconnectChildHr2 = CO_E_OBJNOTCONNECTED),
      Format('Expected RPC_E_DISCONNECTED or CO_E_OBJNOTCONNECTED for second child proxy after disconnect, got 0x%.8x.',
        [Cardinal(lPostDisconnectChildHr2)]));
  finally
    lReleaseRemote.SetEvent;
    if lWorker <> nil then
    begin
      lDeadline := GetTickCount64 + 5000;
      while (WaitForSingleObject(lWorker.Handle, 10) = WAIT_TIMEOUT) and (GetTickCount64 < lDeadline) do
      begin
        while PeekMessage(lMsg, 0, 0, 0, PM_REMOVE) do
        begin
          TranslateMessage(lMsg);
          DispatchMessage(lMsg);
        end;
      end;
      lWorker.Free;
    end;
    // The worker has ended: packets it did not unmarshal are released here, on the apartment that marshaled them.
    ReleaseUnconsumedMarshalStream(lRootStreamPtr);
    ReleaseUnconsumedMarshalStream(lChildStreamPtr);
    ReleaseUnconsumedMarshalStream(lChildStreamPtr2);
    lReleaseRemote.Free;
    lUnmarshaled.Free;
    while PeekMessage(lMsg, 0, 0, 0, PM_REMOVE) do
    begin
      TranslateMessage(lMsg);
      DispatchMessage(lMsg);
    end;
  end;
end;

type
  TMsaaHostedDisconnectProbeNode = class(TAccessibilityHostedFragmentRoot)
  public
    class function CreateProbe(aHwnd: HWND): IAccessibilityProviderNode; static;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; override; stdcall;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; override; stdcall;
  end;

class function TMsaaHostedDisconnectProbeNode.CreateProbe(aHwnd: HWND): IAccessibilityProviderNode;
begin
  Result := TMsaaHostedDisconnectProbeNode.CreateNode([9991], aHwnd, nil, nil);
end;

function TMsaaHostedDisconnectProbeNode.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
begin
  aRetVal := nil;
  Result := S_OK;
end;

function TMsaaHostedDisconnectProbeNode.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
begin
  aRetVal := nil;
  Result := S_OK;
end;

procedure AssertDetachedMsaaWrapperReturnsNotConnected(const aAccessible: IAccessible);
var
  lChildCount: Integer;
  lDispatch: IDispatch;
  lDispId: TDispID;
  lDispParams: TDispParams;
  lHeight: Integer;
  lLeft: Integer;
  lName: WideString;
  lOleWindow: IOleWindow;
  lRole: OleVariant;
  lState: OleVariant;
  lTop: Integer;
  lTopicId: Integer;
  lTypeInfo: ITypeInfo;
  lTypeInfoCount: Integer;
  lVarResult: OleVariant;
  lWidth: Integer;
  lWindow: HWND;
begin
  lDispatch := aAccessible as IDispatch;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accParent(lDispatch));
  Assert.IsNull(lDispatch);
  lChildCount := 99;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accChildCount(lChildCount));
  Assert.AreEqual(0, lChildCount);
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accChild(1, lDispatch));
  Assert.IsNull(lDispatch);
  lName := 'stale';
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accName(CHILDID_SELF, lName));
  Assert.AreEqual('', string(lName));
  lName := 'stale';
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accValue(CHILDID_SELF, lName));
  Assert.AreEqual('', string(lName));
  lName := 'stale';
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accDescription(CHILDID_SELF, lName));
  Assert.AreEqual('', string(lName));
  lRole := 42;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accRole(CHILDID_SELF, lRole));
  Assert.IsTrue(VarIsEmpty(lRole));
  lState := 42;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accState(CHILDID_SELF, lState));
  Assert.IsTrue(VarIsEmpty(lState));
  lName := 'stale';
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accHelp(CHILDID_SELF, lName));
  Assert.AreEqual('', string(lName));
  lName := 'stale';
  lTopicId := 7;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accHelpTopic(lName, CHILDID_SELF, lTopicId));
  Assert.AreEqual('', string(lName));
  Assert.AreEqual(0, lTopicId);
  lName := 'stale';
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accKeyboardShortcut(CHILDID_SELF, lName));
  Assert.AreEqual('', string(lName));
  lRole := 42;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accFocus(lRole));
  Assert.IsTrue(VarIsEmpty(lRole));
  lRole := 42;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accSelection(lRole));
  Assert.IsTrue(VarIsEmpty(lRole));
  lName := 'stale';
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accDefaultAction(CHILDID_SELF, lName));
  Assert.AreEqual('', string(lName));
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.accSelect(SELFLAG_TAKEFOCUS, CHILDID_SELF));
  lLeft := 1;
  lTop := 2;
  lWidth := 3;
  lHeight := 4;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.accLocation(lLeft, lTop, lWidth, lHeight, CHILDID_SELF));
  Assert.AreEqual(0, lLeft);
  Assert.AreEqual(0, lTop);
  Assert.AreEqual(0, lWidth);
  Assert.AreEqual(0, lHeight);
  lRole := 42;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.accNavigate(NAVDIR_FIRSTCHILD, CHILDID_SELF, lRole));
  Assert.IsTrue(VarIsEmpty(lRole));
  lRole := 42;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.accHitTest(10, 10, lRole));
  Assert.IsTrue(VarIsEmpty(lRole));
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.accDoDefaultAction(CHILDID_SELF));
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Set_accName(CHILDID_SELF, 'x'));
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Set_accValue(CHILDID_SELF, 'x'));

  lDispId := 99;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.GetIDsOfNames(GUID_NULL, nil, 1, 0, @lDispId));
  Assert.AreEqual(0, lDispId);
  lTypeInfo := nil;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.GetTypeInfo(0, 0, lTypeInfo));
  Assert.IsNull(lTypeInfo);
  lTypeInfoCount := 99;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.GetTypeInfoCount(lTypeInfoCount));
  Assert.AreEqual(0, lTypeInfoCount);
  lDispParams := Default(TDispParams);
  lVarResult := 99;
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED,
    aAccessible.Invoke(0, GUID_NULL, 0, DISPATCH_METHOD, lDispParams, @lVarResult, nil, nil));
  Assert.IsTrue(VarIsEmpty(lVarResult));

  if Supports(aAccessible, IOleWindow, lOleWindow) then
  begin
    lWindow := HWND(1234);
    Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, lOleWindow.GetWindow(lWindow));
    Assert.AreEqual<HWND>(0, lWindow);
  end;
end;

procedure TAccessibilityMsaaTests.ProviderDisconnectDetachesInApartmentMsaaWrapper;
var
  lChildAccessible: IAccessible;
  lChildDestroyed: Boolean;
  lChildNode: IAccessibilityProviderNode;
  lHostedAccessible: IAccessible;
  lHostedNode: IAccessibilityProviderNode;
  lOleWindow: IOleWindow;
  lRawChild: IRawElementProviderSimple;
  lRawHosted: IRawElementProviderSimple;
  lRawRoot: IRawElementProviderSimple;
  lRootAccessible: IAccessible;
  lRootDestroyed: Boolean;
  lRootNode: IAccessibilityProviderNode;
  lWindow: HWND;
begin
  lRootDestroyed := False;
  lChildDestroyed := False;
  lRootNode := TMsaaDisconnectProbeNode.CreateProbe(@lRootDestroyed);
  lChildNode := TMsaaDisconnectProbeNode.CreateProbe(@lChildDestroyed);
  lRootNode.AddChild(lChildNode);
  lHostedNode := TMsaaHostedDisconnectProbeNode.CreateProbe(HWND(12345));
  lRawRoot := lRootNode.RawElementProvider;
  lRawChild := lChildNode.RawElementProvider;
  lRawHosted := lHostedNode.RawElementProvider;
  lRootAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRawRoot);
  lChildAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRawChild);
  lHostedAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRawHosted);
  Assert.IsTrue(Supports(lHostedAccessible, IOleWindow, lOleWindow));
  Assert.AreEqual<HRESULT>(S_OK, lOleWindow.GetWindow(lWindow));
  Assert.AreEqual<HWND>(HWND(12345), lWindow);
  lOleWindow := nil;
  lRawRoot := nil;
  lRawChild := nil;
  lRawHosted := nil;
  lChildNode := nil;

  lRootNode.Disconnect;
  lRootNode := nil;
  lHostedNode.Disconnect;
  lHostedNode := nil;
  Assert.IsTrue(lRootDestroyed,
    'Disconnecting a root must detach its in-apartment MSAA wrapper and release the root node.');
  Assert.IsTrue(lChildDestroyed,
    'Disconnecting a root must detach descendant in-apartment MSAA wrappers and release child nodes.');
  AssertDetachedMsaaWrapperReturnsNotConnected(lRootAccessible);
  AssertDetachedMsaaWrapperReturnsNotConnected(lChildAccessible);
  AssertDetachedMsaaWrapperReturnsNotConnected(lHostedAccessible);
  lHostedAccessible := nil;
  lChildAccessible := nil;
  lRootAccessible := nil;
end;

procedure TAccessibilityMsaaTests.DetachFromParentWithoutDisconnectDetachesMsaaWrapper;
var
  lChildAccessible: IAccessible;
  lChildDestroyed: Boolean;
  lChildNode: IAccessibilityProviderNode;
  lRawChild: IRawElementProviderSimple;
  lRootDestroyed: Boolean;
  lRootNode: IAccessibilityProviderNode;
  lRootObject: TMsaaDisconnectProbeNode;
begin
  lRootDestroyed := False;
  lChildDestroyed := False;
  lRootObject := TMsaaDisconnectProbeNode.CreateProbe(@lRootDestroyed);
  lRootNode := lRootObject;
  lChildNode := TMsaaDisconnectProbeNode.CreateProbe(@lChildDestroyed);
  lRootNode.AddChild(lChildNode);
  lRawChild := lChildNode.RawElementProvider;
  lChildAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRawChild);
  lRawChild := nil;

  lRootObject.RemoveChildWithoutDisconnect(lChildNode);
  lChildNode := nil;
  Assert.IsTrue(lChildDestroyed,
    'Removing a child without UIA disconnect must still detach its MSAA wrapper and release the node.');
  AssertDetachedMsaaWrapperReturnsNotConnected(lChildAccessible);
  lChildAccessible := nil;
  lRootNode.Disconnect;
  lRootNode := nil;
  Assert.IsTrue(lRootDestroyed);
end;

// Queries a pattern of aProvider. A helper keeps the compiler temporaries of the query out of the calling test, where
// they would keep provider nodes alive until the test returns.
function PatternOf(const aProvider: IRawElementProviderFragment; aPatternId: PATTERNID; const aIid: TGUID;
  out aPattern): Boolean;
var
  lPattern: IUnknown;
begin
  Result := Succeeded(SimpleProvider(aProvider).GetPatternProvider(aPatternId, lPattern)) and
    Supports(lPattern, aIid, aPattern);
end;

// Returns the single selected item of aSelection, or nil.
function SelectedItemProvider(const aSelection: ISelectionProvider): IRawElementProviderSimple;
var
  lIndex: Integer;
  lSelection: PSafeArray;
  lUnknown: IUnknown;
begin
  Result := nil;
  lSelection := nil;
  Assert.AreEqual<HRESULT>(S_OK, aSelection.GetSelection(lSelection));
  try
    lIndex := 0;
    if (lSelection <> nil) and Succeeded(SafeArrayGetElement(lSelection, lIndex, lUnknown)) then
    begin
      Supports(lUnknown, IRawElementProviderSimple, Result);
    end;
  finally
    if lSelection <> nil then
    begin
      SafeArrayDestroy(lSelection);
    end;
  end;
end;

// Adapters drop grid cells and list items with RemoveChildNode(..., False). A client in another apartment that still
// holds the MSAA wrapper of such an item must not keep the removed node alive, and its calls must fail as disconnected.
// Each case creates exactly one item provider and removes exactly that one without creating another, so the live node
// count drops by one exactly when the removed node is destroyed. (A [weak] reference would show the same, but the RTL
// weak-reference table it grows is reported as a leak.)
procedure TAccessibilityMsaaTests.AdapterRemovalWithoutDisconnectCutsCrossApartmentMsaaStub(aListItem: Boolean);
const
  cGridRows = 50;
var
  lAccessible: IAccessible;
  lChildAccess: IAccessibilityProviderChildAccess;
  lChildCount: Integer;
  lControlFragment: IRawElementProviderFragment;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridProvider: IGridProvider;
  lHolder: TMtaAccessibleHolder;
  lItem: IRawElementProviderSimple;
  lListBox: TListBox;
  lNodesBeforeRemoval: Integer;
  lProxyResult: HRESULT;
  lRoot: IAccessibilityProviderNode;
  lSelectionProvider: ISelectionProvider;
begin
  lGrid := nil;
  lListBox := nil;
  lHolder := TMtaAccessibleHolder.Create;
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 300);
    if aListItem then
    begin
      lListBox := TListBox.Create(lForm);
      lListBox.Parent := lForm;
      lListBox.SetBounds(16, 16, 240, 110);
      for var i := 0 to 999 do
      begin
        lListBox.Items.Add(Format('Item %d', [i]));
      end;
    end else begin
      lGrid := TStringGrid.Create(lForm);
      lGrid.Parent := lForm;
      lGrid.SetBounds(8, 8, 250, 115);
      lGrid.ColCount := 4;
      lGrid.RowCount := cGridRows;
      lGrid.Cells[2, cGridRows - 1] := 'Removed cell';
    end;
    lForm.HandleNeeded;
    for var i := 0 to Pred(lForm.ControlCount) do
    begin
      (lForm.Controls[i] as TWinControl).HandleNeeded;
    end;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lControlFragment := FirstChild(FragmentFromProvider(lRoot));
    if aListItem then
    begin
      // The selection query creates only the provider of the selected item.
      Assert.IsTrue(PatternOf(lControlFragment, UIA_SelectionPatternId, ISelectionProvider, lSelectionProvider));
      lListBox.ItemIndex := 0;
      lItem := SelectedItemProvider(lSelectionProvider);
    end else begin
      // A cell outside the viewport is created on its own by GetItem.
      Assert.IsTrue(PatternOf(lControlFragment, UIA_GridPatternId, IGridProvider, lGridProvider));
      Assert.AreEqual<HRESULT>(S_OK, lGridProvider.GetItem(cGridRows - 1, 2, lItem));
      lGridProvider := nil;
    end;
    Assert.IsNotNull(lItem);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lItem);
    lItem := nil;
    Assert.AreEqual<HRESULT>(S_OK, lHolder.Hold(lAccessible));
    lAccessible := nil;
    Assert.IsTrue(lHolder.WaitUntilHeld, 'The MTA thread must unmarshal the MSAA proxy in time.');
    Assert.AreEqual('', lHolder.Error);

    lNodesBeforeRemoval := TAccessibilityProviderCoreInternals.LiveNodeCount;
    if aListItem then
    begin
      // Without a selected item and scrolled far away, the next selection query prunes the item provider without a
      // UIA disconnect and creates none.
      lListBox.ItemIndex := -1;
      lListBox.TopIndex := 500;
      Assert.IsNull(SelectedItemProvider(lSelectionProvider));
    end else begin
      // Dropping the last row removes the cell in the next refresh without a UIA disconnect.
      lGrid.RowCount := cGridRows - 1;
      Assert.IsTrue(Supports(SimpleProvider(lControlFragment), IAccessibilityProviderChildAccess, lChildAccess));
      Assert.AreEqual<HRESULT>(S_OK, lChildAccess.DirectChildCount(lChildCount));
    end;
    Assert.AreEqual(lNodesBeforeRemoval - 1, TAccessibilityProviderCoreInternals.LiveNodeCount,
      'A node removed without disconnect must be destroyed although another apartment holds its MSAA wrapper.');

    Assert.IsTrue(lHolder.CallAfterRelease(lProxyResult), 'The MTA thread must finish its call in time.');
    Assert.IsTrue((lProxyResult = RPC_E_DISCONNECTED) or (lProxyResult = CO_E_OBJNOTCONNECTED),
      Format('Expected RPC_E_DISCONNECTED or CO_E_OBJNOTCONNECTED from the removed item proxy, got 0x%.8x.',
        [Cardinal(lProxyResult)]));
  finally
    lSelectionProvider := nil;
    lChildAccess := nil;
    lControlFragment := nil;
    lRoot := nil;
    TMtaAccessibleHolder.Dispose(lHolder);
    lForm.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityMsaaTests);

end.
