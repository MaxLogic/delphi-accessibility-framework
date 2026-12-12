unit MaxLogic.Accessibility.AgentBridge.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('AgentBridge')]
  TAccessibilityAgentBridgeTests = class
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
    [Test]
    procedure HelloReportsFrameworkPresenceAndMutationGate;
    [Test]
    [Category('AgentBridge,AgentBridgeSnapshotRefs')]
    procedure SnapshotRefsAreGenerationQualifiedAndInvalidated;
    [Test]
    [Category('AgentBridge,AgentBridgeSnapshotRefs')]
    procedure MutationRefsAreInvalidatedBeforeAndAfterDispatch;
    [Test]
    [Category('AgentBridge,AgentBridgeNamedTargets')]
    procedure MutationsAcceptAtomicNameAndHandleTargetsWithoutSnapshot;
    [Test]
    [Category('AgentBridge,AgentBridgeNamedTargets')]
    procedure NamedTargetsRejectMalformedAmbiguousAndNonActionableRequests;
    [Test]
    procedure WindowInfoReturnsGeometryAndDpi;
    [Test]
    procedure FormMapReturnsSnapshotRefsAndTargetPoints;
    [Test]
    [Category('AgentBridge,GridFollowups,A11y190Matrix')]
    procedure ProviderMapUsesTheDescribedGridCellName;
    [Test]
    procedure FormMapAppliesConfiguredDepthAndChildBounds;
    [Test]
    [Category('AgentBridge,AgentBridgeSnapshotRefs')]
    procedure FormMapReferenceGenerationAvoidsFormatParser;
    [Test]
    procedure FormMapReturnsNativeAccessibilityRoleAndState;
    [Category('AgentBridge,A11y190')]
    [TestCase('Form map', 'form.map,False')]
    [TestCase('Transient provider map', 'provider.map,False')]
    [TestCase('Installed provider map', 'provider.map,True')]
    procedure MaskedTextMapOptInIsRequestLocal(const aCommand: string; aInstalled: Boolean);
    [Test]
    [Category('AgentBridge,A11y190')]
    procedure TypeTextAppendsToVerbatimEditText;
    [Test]
    [Category('AgentBridge,A11y190,A11y190Review')]
    procedure PublishedPasswordCharProtectsWrapperText;
    [Test]
    procedure ProviderMapReturnsInProcessProviderTreeWithVirtualChildren;
    [Test]
    procedure ProviderMapReusesInstalledManagerProviderWithoutRescanningForm;
    [Test]
    procedure ProviderMapQueriesDirectAccessOncePerNode;
    [Test]
    procedure ProviderMapWritesChildMetadataOnce;
    [Test]
    procedure FormMapCanSkipAccessibilityScanForFastNativeSnapshot;
    [Test]
    procedure FormMapCanReturnOnlyVisibleActivePageControls;
    [Test]
    procedure FormMapGeometryDetailSkipsTextAccessibilityAndState;
    [Test]
    procedure FormMapGeometryVisibleOnlyScalesOnDeepNestedControls;
    [Test]
    procedure FormMapGeometrySkipsClientOriginForLeafWindowedControls;
    [Test]
    procedure FormMapGeometryReadsFocusedHandleOnceForFlatWindowedControls;
    [Test]
    procedure FormMapFullCachesRepeatedRttiPropertyLookups;
    [Test]
    procedure FormMapFullAvoidsRttiForStandardVclStringProperties;
    [Test]
    procedure FormMapDoesNotAllocateHiddenControlHandles;
    [TestCase('Form summary', 'forms.list,False')]
    [TestCase('Window geometry', 'window.info,False')]
    [TestCase('Full form dump', 'form.map,False')]
    [TestCase('Full provider dump', 'provider.map,False')]
    [TestCase('Full form dump with tabs', 'form.map,True')]
    [TestCase('Full provider dump with tabs', 'provider.map,True')]
    [Category('AgentBridge,A11Y196')]
    procedure DiagnosticDumpLeavesUncreatedWindowsLazy(const aCommand: string; aWithPages: Boolean);
    [Test]
    procedure ControlInfoEnrichesOneSnapshotRefWithoutFullMapScan;
    [Test]
    procedure ControlResolveFindsNamedControlWithoutFullFormMap;
    [Test]
    procedure ControlResolveReportsMdiChildHostContext;
    [Test]
    [Category('AgentBridge,AgentBridgeNamedTargets')]
    procedure FocusRejectsDisabledAncestorBeforeMutation;
    [Test]
    [Category('AgentBridge,AgentBridgeNamedTargets')]
    procedure FocusFailureReportsEffectiveVclContext;
    [Test]
    procedure ControlInfoReusesSnapshotRectangleForMappedControl;
    [Test]
    procedure ControlsInfoBatchesSnapshotRefsWithOneFocusProbe;
    [Test]
    procedure HitTestReturnsControlFromLastSnapshot;
    [Test]
    procedure HitTestUsesSnapshotRectanglesForMappedControls;
    [Test]
    procedure HitTestSkipsSubtreesOutsideTheTargetPoint;
    [Test]
    procedure DiagnosticsCommandsExposeProviderHotspotMetrics;
    [Test]
    procedure KeyboardTabScalesWithTabStopCount;
    [Test]
    [Category('AgentBridge,AgentBridgeBackgroundActions')]
    procedure BackgroundInvokeSupportsVclAndActionControls;
    [Test]
    [Category('AgentBridge,AgentBridgeBackgroundActions')]
    [TestCase('Disabled button', 'disabled,control_disabled')]
    [TestCase('Hidden parent', 'hidden,control_hidden')]
    [TestCase('Detached button', 'detached,control_not_actionable')]
    procedure BackgroundInvokeRechecksControlEligibility(const aChange, aErrorCode: string);
    [Test]
    [Category('AgentBridge,AgentBridgeActionInvoke')]
    procedure BackgroundActionInvokeRunsNamedFormAction;
    [Test]
    [Category('AgentBridge,AgentBridgeActionInvoke')]
    procedure BackgroundActionInvokeRunsNamedMenuItem;
    [Test]
    [Category('AgentBridge,AgentBridgeActionInvoke')]
    procedure BackgroundActionInvokeSupportsHandleAndDataModuleOwners;
    [Test]
    [Category('AgentBridge,AgentBridgeActionInvoke')]
    procedure BackgroundActionInvokeRejectsQuotedFormHandle;
    [Test]
    [Category('AgentBridge,AgentBridgeActionInvoke,AgentBridgeNamedTargets')]
    procedure MutationFormHandleLookupLeavesUnrelatedFormUnallocated;
    [Test]
    [Category('AgentBridge,AgentBridgeActionInvoke')]
    procedure BackgroundActionInvokeReportsCapability;
    [Test]
    [Category('AgentBridge,AgentBridgeActionInvoke')]
    procedure BackgroundActionInvokeRevalidatesQueuedTargets;
    [Test]
    [Category('AgentBridge,AgentBridgeActionInvoke')]
    procedure BackgroundActionInvokeRejectsInvalidTargets;
    [Test]
    [Category('AgentBridge,AgentBridgeBackgroundActions')]
    procedure SetCheckedUsesDeterministicVclEvents;
    [Test]
    [Category('AgentBridge,AgentBridgeBackgroundActions')]
    procedure SelectUsesStockVclNotificationOncePerChange;
    [Test]
    [Category('AgentBridge,AgentBridgeMultiSelect')]
    procedure MultiSelectReplacesExactSetAndNotifiesOnce;
    [Test]
    [Category('AgentBridge,AgentBridgeMultiSelect')]
    procedure MultiSelectRejectsInvalidRequestsWithoutMutation;
    [Test]
    [Category('AgentBridge,AgentBridgeBackgroundActions')]
    procedure BackgroundActionsRejectInvalidOrUnsupportedRequests;
    [Test]
    [Category('AgentBridge,AgentBridgeQueuedOperations')]
    procedure QueuedInvokeReportsLifecycleFailureAndConsumption;
    [Test]
    [Category('AgentBridge,AgentBridgeQueuedOperations')]
    procedure QueuedInvokeCancelsDestroyedTargetsAndDisabledMutations;
    [Test]
    [Category('AgentBridge,AgentBridgeQueuedOperations')]
    procedure QueuedInvokeBoundsRegistryAndPreservesOtherCallbacks;
    [Test]
    [Category('AgentBridge,AgentBridgeQueuedOperations')]
    [TestCase('Control status consumption', 'False')]
    [TestCase('Action registry eviction', 'True')]
    procedure QueuedInvokeRetainsOperationDuringReentrantRemoval(aEvict: Boolean);
    [Test]
    [Category('AgentBridge,AgentBridgeQueuedOperations')]
    procedure QueuedInvokePreservesTargetDestructionWhenCallbackRaises;
    [Test]
    procedure MutationsAreGatedAndReportBackgroundSemantics;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure HelloReportsPropertyCommandAndCheckListCapabilities;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure GetPropertyReadsPublishedValuesDottedPathsAndEvents;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure GetPropertyMasksPasswordControlTextUnlessOptedIn;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure SetPropertyValidatesAndMutatesPublishedProperties;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure SetPropertyRefusesMaskingPropertiesWhileControlIsMasked;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure PropertyAccessWithRaisingGetterDoesNotLeak;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure AppCommandsListCallHandleExceptionsAndLifecycle;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure SetCheckedSupportsCheckListBoxItemsAndStateAnnotations;
    [Test]
    [Category('AgentBridge,A11Y226')]
    procedure FormAgentGuideIsReportedInFormsListAndFormMap;
    [Test]
    [Category('AgentBridge,A11Y230')]
    procedure FormLayoutCheckDetectsTextWideOverlapOutsideAndRestoresPpi;
    [Test]
    [Category('AgentBridge,A11Y230')]
    procedure FormLayoutCheckRespectsMutationGateWildcardAndValidation;
    [Test]
    [Category('AgentBridge,A11Y230')]
    procedure FormLayoutCheckRestoresOddCoordsAndFontWithoutChainDriftAndReportsDownUpDrift;
    [Test]
    [Category('AgentBridge,A11Y230')]
    procedure FormLayoutCheckRestoresHighDpi192FormExactlyAfterDefaultRoundTrip;
    [Test]
    [Category('AgentBridge,A11Y230')]
    procedure FormLayoutCheckRestoresAndReportsIncompleteWhenOnResizeRaises;
    [Test]
    [Category('AgentBridge,A11Y230')]
    procedure FormLayoutCheckSkipsOutsideInsideScrollingWinControl;
    [Test]
    [Category('AgentBridge,A11Y230')]
    procedure FormLayoutCheckRejectsAmbiguousFormName;
    [Test]
    [Category('AgentBridge,A11Y231')]
    procedure DBGridControlInfoReadsVisibleBufferRowsWithoutScrolling;
  end;

implementation

uses
  System.Classes, System.Diagnostics, System.Generics.Collections, System.IOUtils, System.JSON, System.Rtti,
  System.SyncObjs, System.SysUtils, System.Types, System.TypInfo, System.Variants,
  Data.DB, Datasnap.DBClient, MidasLib,
  Winapi.Messages, Winapi.oleacc, Winapi.Windows, Vcl.ActnList, Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.Controls,
  Vcl.DBGrids, Vcl.ExtCtrls, Vcl.Forms, Vcl.Graphics, Vcl.Grids, Vcl.Menus, Vcl.StdCtrls,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.AgentBridge.DBGrid, MaxLogic.Accessibility.Diagnostics,
  MaxLogic.Accessibility.Framework, MaxLogic.Accessibility.Manager, MaxLogic.Accessibility.Msaa,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.TestProcessState,
  MaxLogic.Accessibility.UIAutomationCore, MaxLogic.Accessibility.VclAdapters;

const
  cGridCellDescription = 'Synthetic described cell';

type
  TBridgeLayoutCheckTestForm = class(TForm)
  private
    fBtnA: TButton;
    fBtnB: TButton;
    fCleanEdit: TEdit;
    fHostPanel: TPanel;
    fNarrowLabel: TLabel;
    fPanelChild: TButton;
    procedure HandleFormResize(aSender: TObject);
  public
    constructor CreateNew(aOwner: TComponent; aDummy: Integer = 0); override;
  end;

  TBridgeRaisingResizeControl = class(TGraphicControl)
  public
    property OnResize;
  end;

  TBridgeLayoutCheckRaisingForm = class(TForm)
  private
    fChildButton: TButton;
    fPreGraphicControl: TShape;
    fRaisingControl: TBridgeRaisingResizeControl;
    fRaiseOnNextResize: Boolean;
    fRaiseCount: Integer;
    procedure HandleChildResize(aSender: TObject);
  public
    constructor CreateNew(aOwner: TComponent; aDummy: Integer = 0); override;
    property ChildButton: TButton read fChildButton;
    property PreGraphicControl: TShape read fPreGraphicControl;
    property RaiseCount: Integer read fRaiseCount;
    property RaiseOnNextResize: Boolean read fRaiseOnNextResize write fRaiseOnNextResize;
  end;

  TBridgeDBGridScrollCounter = class
  private
    fScrollCount: Integer;
  public
    procedure HandleScroll(aDataSet: TDataSet);
    property ScrollCount: Integer read fScrollCount write fScrollCount;
  end;

  TBridgePropertyTestForm = class(TForm)
  private
    fAgentGuide: string;
    fBigCounter: Int64;
    fCheckClicks: Integer;
    fRaiseOnGet: Boolean;
    fRaisingText: string;
    fRatio: Double;
    fReadOnlyTag: string;
    function GetRaisingText: string;
    procedure SetRaisingText(const aValue: string);
  published
    procedure ButtonClick(aSender: TObject);
    procedure CheckListClickCheck(aSender: TObject);
    property AgentGuide: string read fAgentGuide write fAgentGuide;
    property BigCounter: Int64 read fBigCounter write fBigCounter;
    property RaisingText: string read GetRaisingText write SetRaisingText;
    property Ratio: Double read fRatio write fRatio;
    property ReadOnlyTag: string read fReadOnlyTag;
  end;

  TVariantPasswordWrapper = class(TCustomControl)
  private
    fEditValue: Variant;
    fIsPassword: Boolean;
    fPassword: Boolean;
    fPasswordChar: Char;
    fPasswordMode: Integer;
  published
    property EditValue: Variant read fEditValue write fEditValue;
    property IsPassword: Boolean read fIsPassword write fIsPassword;
    property Password: Boolean read fPassword write fPassword;
    property PasswordChar: Char read fPasswordChar write fPasswordChar;
    property PasswordMode: Integer read fPasswordMode write fPasswordMode;
  end;

  TBridgeCheckListWinEventSink = class(TInterfacedObject, IAccessibilityWinEventSink)
  private
    fStateChangeChildIds: TList<Cardinal>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure NotifyEvent(aEvent: DWORD; aHwnd: HWND; aObjectId, aChildId: Cardinal);
    property StateChangeChildIds: TList<Cardinal> read fStateChangeChildIds;
  end;

  TBridgeAppExceptionTracker = class
  private
    fCount: Integer;
  public
    procedure HandleException(aSender: TObject; aError: Exception);
    property Count: Integer read fCount;
  end;

  TBridgeGridDescription = class
  public
    function Describe(aGrid: TDrawGrid; aCol, aRow: Integer): string;
  end;

  TPasswordWrapper = class(TCustomControl)
  private
    fPasswordChar: Char;
    fText: string;
  published
    property Caption: string read fText write fText;
    property PasswordChar: Char read fPasswordChar write fPasswordChar;
    property Text: string read fText write fText;
  end;

  TAgentBridgeClickRecorder = class
  private
    fClicks: Integer;
  public
    procedure Click(aSender: TObject);
    property Clicks: Integer read fClicks;
  end;

  TAgentBridgeRefProbe = class
  private
    fErrorCode: string;
    fProbeRef: string;
  public
    procedure Click(aSender: TObject);
    property ErrorCode: string read fErrorCode;
    property ProbeRef: string read fProbeRef write fProbeRef;
  end;

  TAgentBridgeFallbackTextControl = class(TCustomControl)
  private
    fFallbackText: string;
  published
    property Text: string read fFallbackText write fFallbackText;
  end;

  TAgentBridgeTabOrderProbeEdit = class(TEdit)
  private
    class var fTabOrderListCalls: Integer;
  protected
    procedure GetTabOrderList(aList: System.Classes.TList); override;
  public
    class function TabOrderListCalls: Integer; static;
    class procedure ResetTabOrderListCalls; static;
  end;

  TAgentBridgeFailingFocusEdit = class(TEdit)
  private
    fFailFocus: Boolean;
  public
    procedure SetFocus; override;
    property FailFocus: Boolean read fFailFocus write fFailFocus;
  end;

  TAgentBridgeFailingClickButton = class(TButton)
  public
    procedure Click; override;
  end;

  TAgentBridgeDestroyingClickButton = class(TButton)
  public
    procedure Click; override;
  end;

  TAgentBridgeOperationProbe = class
  private
    fClicks: Integer;
    fObservedStatus: string;
    fOperationId: string;
  public
    procedure Click(aSender: TObject);
    property Clicks: Integer read fClicks;
    property ObservedStatus: string read fObservedStatus;
    property OperationId: string read fOperationId write fOperationId;
  end;

  TAgentBridgeOperationLifetimeProbe = class(TComponent)
  private
    fEvict: Boolean;
    fOperation: TComponent;
    fOperationId: string;
    fReleased: Integer;
    fReleasedInCallback: Integer;
    fReplacementIds: TArray<string>;
    fRemovedStatus: string;
    procedure RemoveTerminalOperation;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    procedure Click(aSender: TObject);
    procedure Watch(aTarget: TComponent);
  end;

  TAgentBridgeQueuedProbe = class
  private
    fCalls: Integer;
  public
    procedure Run;
    property Calls: Integer read fCalls;
  end;

  TAgentBridgeProviderQueryMetrics = record
    ChildAccessQueries: Integer;
    DirectAccessQueries: Integer;
    GeometryAccessQueries: Integer;
    VclInfoQueries: Integer;
  end;

  PAgentBridgeProviderQueryMetrics = ^TAgentBridgeProviderQueryMetrics;

  TAgentBridgeCountingProvider = class(TObject, IInterface, IRawElementProviderSimple,
    IAccessibilityProviderDirectAccess, IAccessibilityProviderGeometryAccess, IAccessibilityProviderChildAccess,
    IAccessibilityVclControlProviderInfo)
  private
    fChild: IRawElementProviderSimple;
    fChildCountResult: HResult;
    fChildCountValue: Integer;
    fMetrics: PAgentBridgeProviderQueryMetrics;
    fRefCount: Integer;
  public
    constructor Create(aMetrics: PAgentBridgeProviderQueryMetrics; aChildCountResult: HResult;
      aChildCountValue: Integer; const aChild: IRawElementProviderSimple);
  protected
    function QueryInterface(const aIID: TGUID; out aObject): HResult; stdcall;
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
  public
    function Control: TControl;
    function DirectChildAt(aIndex: Integer; out aProvider: IRawElementProviderSimple): HResult;
    function DirectChildCount(out aCount: Integer): HResult;
    function Get_HostRawElementProvider(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_ProviderOptions(out aRetVal: ProviderOptions): HResult; stdcall;
    function GetPatternProvider(aPatternId: PATTERNID; out aRetVal: IUnknown): HResult; stdcall;
    function GetPropertyValue(aPropertyId: PROPERTYID; out aRetVal: OleVariant): HResult; stdcall;
    function SupportsPatternDirect(aPatternId: PATTERNID): Boolean;
    function TryGetBoundingRectangle(out aValue: UiaRect): Boolean;
    function TryGetIntegerProperty(aPropertyId: PROPERTYID; out aValue: Integer): Boolean;
    function TryGetNativeWindowHandle(out aValue: HWND): Boolean;
    function TryGetStringProperty(aPropertyId: PROPERTYID; out aValue: string): Boolean;
    function TryGetValueText(out aValue: string): Boolean;
  end;

procedure TAgentBridgeClickRecorder.Click(aSender: TObject);
begin
  Inc(fClicks);
end;

procedure TAgentBridgeTabOrderProbeEdit.GetTabOrderList(aList: System.Classes.TList);
begin
  Inc(fTabOrderListCalls);
  inherited GetTabOrderList(aList);
end;

class procedure TAgentBridgeTabOrderProbeEdit.ResetTabOrderListCalls;
begin
  fTabOrderListCalls := 0;
end;

class function TAgentBridgeTabOrderProbeEdit.TabOrderListCalls: Integer;
begin
  Result := fTabOrderListCalls;
end;

procedure TAgentBridgeFailingFocusEdit.SetFocus;
begin
  if fFailFocus then
  begin
    raise EInvalidOperation.Create('Expected bridge focus failure.');
  end;
  inherited SetFocus;
end;

procedure TAgentBridgeFailingClickButton.Click;
begin
  raise EInvalidOperation.Create('Expected queued invoke failure.');
end;

constructor TAgentBridgeCountingProvider.Create(aMetrics: PAgentBridgeProviderQueryMetrics;
  aChildCountResult: HResult; aChildCountValue: Integer; const aChild: IRawElementProviderSimple);
begin
  inherited Create;
  fChild := aChild;
  fChildCountResult := aChildCountResult;
  fChildCountValue := aChildCountValue;
  fMetrics := aMetrics;
end;

function TAgentBridgeCountingProvider._AddRef: Integer;
begin
  Result := TInterlocked.Increment(fRefCount);
end;

function TAgentBridgeCountingProvider._Release: Integer;
begin
  Result := TInterlocked.Decrement(fRefCount);
  if Result = 0 then
  begin
    Destroy;
  end;
end;

function TAgentBridgeCountingProvider.Control: TControl;
begin
  Result := nil;
end;

function TAgentBridgeCountingProvider.DirectChildAt(aIndex: Integer;
  out aProvider: IRawElementProviderSimple): HResult;
begin
  aProvider := nil;
  if (aIndex = 0) and (fChild <> nil) then
  begin
    aProvider := fChild;
    Exit(S_OK);
  end;

  Result := E_INVALIDARG;
end;

function TAgentBridgeCountingProvider.DirectChildCount(out aCount: Integer): HResult;
begin
  aCount := fChildCountValue;
  Result := fChildCountResult;
end;

function TAgentBridgeCountingProvider.Get_HostRawElementProvider(
  out aRetVal: IRawElementProviderSimple): HResult;
begin
  aRetVal := nil;
  Result := S_FALSE;
end;

function TAgentBridgeCountingProvider.Get_ProviderOptions(out aRetVal: ProviderOptions): HResult;
begin
  aRetVal := ProviderOptions_ServerSideProvider;
  Result := S_OK;
end;

function TAgentBridgeCountingProvider.GetPatternProvider(aPatternId: PATTERNID; out aRetVal: IUnknown): HResult;
begin
  aRetVal := nil;
  Result := S_OK;
end;

function TAgentBridgeCountingProvider.GetPropertyValue(aPropertyId: PROPERTYID;
  out aRetVal: OleVariant): HResult;
begin
  aRetVal := Unassigned;
  Result := S_OK;
end;

function TAgentBridgeCountingProvider.QueryInterface(const aIID: TGUID; out aObject): HResult;
begin
  if not GetInterface(aIID, aObject) then
  begin
    Exit(E_NOINTERFACE);
  end;

  if fMetrics <> nil then
  begin
    if IsEqualGUID(aIID, GetTypeData(TypeInfo(IAccessibilityProviderDirectAccess))^.Guid) then
    begin
      Inc(fMetrics^.DirectAccessQueries);
    end else if IsEqualGUID(aIID, GetTypeData(TypeInfo(IAccessibilityProviderGeometryAccess))^.Guid) then
    begin
      Inc(fMetrics^.GeometryAccessQueries);
    end else if IsEqualGUID(aIID, GetTypeData(TypeInfo(IAccessibilityProviderChildAccess))^.Guid) then
    begin
      Inc(fMetrics^.ChildAccessQueries);
    end else if IsEqualGUID(aIID, GetTypeData(TypeInfo(IAccessibilityVclControlProviderInfo))^.Guid) then
    begin
      Inc(fMetrics^.VclInfoQueries);
    end;
  end;

  Result := S_OK;
end;

function TAgentBridgeCountingProvider.SupportsPatternDirect(aPatternId: PATTERNID): Boolean;
begin
  Result := False;
end;

function TAgentBridgeCountingProvider.TryGetBoundingRectangle(out aValue: UiaRect): Boolean;
begin
  aValue.Left := 10;
  aValue.Top := 20;
  aValue.Width := 100;
  aValue.Height := 30;
  Result := True;
end;

function TAgentBridgeCountingProvider.TryGetIntegerProperty(aPropertyId: PROPERTYID;
  out aValue: Integer): Boolean;
begin
  aValue := 0;
  if aPropertyId = UIA_ControlTypePropertyId then
  begin
    aValue := UIA_ButtonControlTypeId;
    Exit(True);
  end;

  Result := False;
end;

function TAgentBridgeCountingProvider.TryGetNativeWindowHandle(out aValue: HWND): Boolean;
begin
  aValue := 0;
  Result := False;
end;

function TAgentBridgeCountingProvider.TryGetStringProperty(aPropertyId: PROPERTYID; out aValue: string): Boolean;
begin
  aValue := '';
  if aPropertyId = UIA_NamePropertyId then
  begin
    aValue := 'Counting provider';
    Exit(True);
  end;

  Result := False;
end;

function TAgentBridgeCountingProvider.TryGetValueText(out aValue: string): Boolean;
begin
  aValue := '';
  Result := False;
end;

function JsonObjectFrom(const aText: string): TJSONObject;
var
  lValue: TJSONValue;
begin
  lValue := TJSONObject.ParseJSONValue(aText, True, True);
  Assert.IsNotNull(lValue, 'JSON response was empty.');
  Assert.IsTrue(lValue is TJSONObject, 'JSON response is not an object.');
  Result := TJSONObject(lValue); //PALOFF STWA6 guarded by JSON type assertion
end;

function JsonObjectValue(aObject: TJSONObject; const aName: string): TJSONObject;
var
  lValue: TJSONValue;
begin
  lValue := aObject.GetValue(aName);
  Assert.IsNotNull(lValue, 'Missing object value: ' + aName);
  Assert.IsTrue(lValue is TJSONObject, 'Value is not an object: ' + aName);
  Result := TJSONObject(lValue); //PALOFF STWA6 guarded by JSON type assertion
end;

function JsonArrayValue(aObject: TJSONObject; const aName: string): TJSONArray;
var
  lValue: TJSONValue;
begin
  lValue := aObject.GetValue(aName);
  Assert.IsNotNull(lValue, 'Missing array value: ' + aName);
  Assert.IsTrue(lValue is TJSONArray, 'Value is not an array: ' + aName);
  Result := TJSONArray(lValue); //PALOFF STWA6 guarded by JSON type assertion
end;

function JsonText(aObject: TJSONObject; const aName: string): string;
var
  lValue: TJSONValue;
begin
  lValue := aObject.GetValue(aName);
  Assert.IsNotNull(lValue, 'Missing text value: ' + aName);
  Result := lValue.Value;
end;

function JsonInt(aObject: TJSONObject; const aName: string): Integer;
begin
  Result := StrToInt(JsonText(aObject, aName));
end;

function JsonHasValue(aObject: TJSONObject; const aName: string): Boolean;
begin
  Result := aObject.GetValue(aName) <> nil;
end;

procedure TAgentBridgeDestroyingClickButton.Click;
begin
  Free; //FI:W515 - The test destroys the target before raising without accessing it again.
  raise EInvalidOperation.Create('Intentional exception after destroying the queued target.');
end;

procedure TAgentBridgeOperationProbe.Click(aSender: TObject);
var
  lResponse: TJSONObject;
begin
  Inc(fClicks);
  lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
    '{"cmd":"operation.status","operationId":"' + fOperationId + '"}'));
  try
    if SameText(JsonText(lResponse, 'ok'), 'true') then
    begin
      fObservedStatus := JsonText(lResponse, 'status');
    end;
  finally
    lResponse.Free;
  end;
end;

procedure TAgentBridgeQueuedProbe.Run;
begin
  Inc(fCalls);
end;

procedure TAgentBridgeRefProbe.Click(aSender: TObject);
var
  lResponse: TJSONObject;
begin
  lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
    '{"cmd":"control.info","ref":"' + fProbeRef + '"}'));
  try
    fErrorCode := JsonText(lResponse, 'errorCode');
  finally
    lResponse.Free;
  end;
end;

function JsonPairCount(aObject: TJSONObject; const aName: string): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to Pred(aObject.Count) do
  begin
    if SameText(aObject.Pairs[i].JsonString.Value, aName) then
    begin
      Inc(Result);
    end;
  end;
end;

function CreateCountingProvider(var aMetrics: TAgentBridgeProviderQueryMetrics; aChildCountResult: HResult;
  aChildCountValue: Integer; const aChild: IRawElementProviderSimple): IRawElementProviderSimple;
begin
  Result := TAgentBridgeCountingProvider.Create(@aMetrics, aChildCountResult, aChildCountValue, aChild);
end;

function RepoRoot: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..'));
end;

function ReadRepoText(const aRelativePath: string): string;
var
  lPath: string;
begin
  lPath := TPath.Combine(RepoRoot, aRelativePath);
  Assert.IsTrue(TFile.Exists(lPath), aRelativePath + ' is missing.');
  Result := TFile.ReadAllText(lPath, TEncoding.UTF8);
end;

procedure BuildBridgeTestForm(out aForm: TForm; out aEdit: TEdit; out aButton: TButton);
begin
  aForm := TForm.Create(nil);
  aForm.Name := 'BridgeForm';
  aForm.Caption := 'Bridge Test Window';
  aForm.SetBounds(200, 150, 360, 200);

  aEdit := TEdit.Create(aForm);
  aEdit.Name := 'SearchEdit';
  aEdit.Hint := 'Search text';
  aEdit.TabOrder := 0;
  aEdit.SetBounds(20, 24, 140, 24);
  aEdit.Parent := aForm;

  aButton := TButton.Create(aForm);
  aButton.Name := 'ApplyButton';
  aButton.Caption := 'Apply';
  aButton.TabOrder := 1;
  aButton.SetBounds(20, 64, 90, 28);
  aButton.Parent := aForm;

  aForm.HandleNeeded;
  aEdit.HandleNeeded;
  aButton.HandleNeeded;
end;

function BuildTabOrderStressForm(aControlCount: Integer): TForm;
var
  i: Integer;
  lEdit: TAgentBridgeTabOrderProbeEdit;
begin
  Result := TForm.Create(nil);
  Result.Name := 'BridgeTabStressForm';
  Result.Caption := 'Bridge Tab Stress Window';
  Result.SetBounds(200, 150, 420, 280);

  for i := 0 to Pred(aControlCount) do
  begin
    lEdit := TAgentBridgeTabOrderProbeEdit.Create(Result);
    lEdit.Parent := Result;
    lEdit.TabOrder := Pred(aControlCount) - i;
    lEdit.SetBounds(8, 8, 120, 22);
  end;

  Result.HandleNeeded;
end;

function BuildDeepPanelMapForm(aDepth: Integer): TForm;
var
  i: Integer;
  lLabel: TLabel;
  lPanel: TPanel;
  lParent: TWinControl;
begin
  Result := TForm.Create(nil);
  Result.Name := 'BridgeDeepMapForm';
  Result.Caption := 'Bridge Deep Map Window';
  Result.SetBounds(200, 150, 420, 280);

  lParent := Result;
  for i := 0 to Pred(aDepth) do
  begin
    lPanel := TPanel.Create(Result);
    lPanel.Name := 'NestedPanel' + IntToStr(i);
    lPanel.SetBounds(1, 1, 240, 120);
    lPanel.Parent := lParent;

    lLabel := TLabel.Create(Result);
    lLabel.Name := 'NestedLabel' + IntToStr(i);
    lLabel.Caption := 'Nested label ' + IntToStr(i);
    lLabel.SetBounds(2, 2, 96, 17);
    lLabel.Parent := lPanel;

    lParent := lPanel;
  end;

  Result.HandleNeeded;
end;

function BuildHitTestBranchForm(aDepth: Integer; out aTargetButton: TButton): TForm;
var
  i: Integer;
  lPanel: TPanel;
  lParent: TWinControl;
begin
  Result := TForm.Create(nil);
  Result.Name := 'BridgeHitTestBranchForm';
  Result.Caption := 'Bridge Hit Test Branch Window';
  Result.SetBounds(200, 150, 640, 360);

  aTargetButton := TButton.Create(Result);
  aTargetButton.Name := 'TargetButton';
  aTargetButton.Caption := 'Target';
  aTargetButton.SetBounds(360, 40, 90, 28);
  aTargetButton.Parent := Result;

  lParent := Result;
  for i := 0 to Pred(aDepth) do
  begin
    lPanel := TPanel.Create(Result);
    lPanel.Name := 'IgnoredBranchPanel' + IntToStr(i);
    lPanel.SetBounds(1, 1, 220, 96);
    lPanel.Parent := lParent;
    lParent := lPanel;
  end;

  Result.HandleNeeded;
end;

function BuildFlatGeometryMapForm(aControlCount: Integer; aWindowed: Boolean): TForm;
var
  i: Integer;
  lEdit: TEdit;
  lLabel: TLabel;
begin
  Result := TForm.Create(nil);
  Result.Name := 'BridgeFlatMapForm';
  Result.Caption := 'Bridge Flat Map Window';
  Result.SetBounds(200, 150, 640, 480);

  for i := 0 to Pred(aControlCount) do
  begin
    if aWindowed then
    begin
      lEdit := TEdit.Create(Result);
      lEdit.Name := 'WindowedEdit' + IntToStr(i);
      lEdit.Parent := Result;
      lEdit.TabOrder := i;
      lEdit.SetBounds(8 + (i mod 20) * 28, 8 + (i div 20) * 20, 24, 18);
    end else begin
      lLabel := TLabel.Create(Result);
      lLabel.Name := 'NonWindowedLabel' + IntToStr(i);
      lLabel.Parent := Result;
      lLabel.SetBounds(8 + (i mod 20) * 28, 8 + (i div 20) * 20, 24, 18);
    end;
  end;

  Result.HandleNeeded;
  if aWindowed then
  begin
    for i := 0 to Pred(Result.ControlCount) do
    begin
      if Result.Controls[i] is TWinControl then
      begin
        TWinControl(Result.Controls[i]).HandleNeeded;
      end;
    end;
  end;
end;

function BuildFallbackTextMapForm(aControlCount: Integer): TForm;
var
  i: Integer;
  lControl: TAgentBridgeFallbackTextControl;
begin
  Result := TForm.Create(nil);
  Result.Name := 'BridgeFallbackTextMapForm';
  Result.Caption := 'Bridge Fallback Text Map Window';
  Result.SetBounds(200, 150, 640, 480);

  for i := 0 to Pred(aControlCount) do
  begin
    lControl := TAgentBridgeFallbackTextControl.Create(Result);
    lControl.Name := 'FallbackTextControl' + IntToStr(i);
    lControl.Text := 'Fallback text ' + IntToStr(i);
    lControl.Parent := Result;
    lControl.SetBounds(8 + (i mod 20) * 28, 8 + (i div 20) * 20, 24, 18);
  end;

  Result.HandleNeeded;
end;

function BuildStandardNativeStringMapForm: TForm;
var
  lButton: TButton;
  lCheckBox: TCheckBox;
  lComboBox: TComboBox;
  lEdit: TEdit;
  lGroupBox: TGroupBox;
  lLabel: TLabel;
  lListBox: TListBox;
  lPageControl: TPageControl;
  lSplitter: TSplitter;
  lStatusBar: TStatusBar;
  lStringGrid: TStringGrid;
  lTabSheet: TTabSheet;
  lToolBar: TToolBar;
begin
  Result := TForm.Create(nil);
  Result.Name := 'BridgeNativeStringMapForm';
  Result.Caption := 'Bridge Native String Map Window';
  Result.SetBounds(200, 150, 720, 420);

  lButton := TButton.Create(Result);
  lButton.Name := 'ActionButton';
  lButton.Caption := 'Apply';
  lButton.SetBounds(16, 16, 96, 28);
  lButton.Parent := Result;

  lCheckBox := TCheckBox.Create(Result);
  lCheckBox.Name := 'EnabledCheckBox';
  lCheckBox.Caption := 'Enabled';
  lCheckBox.Checked := True;
  lCheckBox.SetBounds(16, 56, 120, 24);
  lCheckBox.Parent := Result;

  lEdit := TEdit.Create(Result);
  lEdit.Name := 'SearchEdit';
  lEdit.Text := 'Query';
  lEdit.SetBounds(16, 88, 140, 24);
  lEdit.Parent := Result;

  lComboBox := TComboBox.Create(Result);
  lComboBox.Name := 'ModeComboBox';
  lComboBox.SetBounds(16, 120, 140, 24);
  lComboBox.Parent := Result;
  lComboBox.Items.Add('All');
  lComboBox.ItemIndex := 0;

  lListBox := TListBox.Create(Result);
  lListBox.Name := 'EventsListBox';
  lListBox.SetBounds(176, 16, 140, 96);
  lListBox.Parent := Result;
  lListBox.Items.Add('Created');
  lListBox.ItemIndex := 0;

  lLabel := TLabel.Create(Result);
  lLabel.Name := 'HeaderLabel';
  lLabel.Caption := 'Header';
  lLabel.SetBounds(176, 120, 120, 20);
  lLabel.Parent := Result;

  lGroupBox := TGroupBox.Create(Result);
  lGroupBox.Name := 'OptionsGroup';
  lGroupBox.Caption := 'Options';
  lGroupBox.SetBounds(336, 16, 160, 96);
  lGroupBox.Parent := Result;

  lPageControl := TPageControl.Create(Result);
  lPageControl.Name := 'Pages';
  lPageControl.SetBounds(336, 128, 180, 120);
  lPageControl.Parent := Result;

  lTabSheet := TTabSheet.Create(Result);
  lTabSheet.Name := 'SummaryPage';
  lTabSheet.Caption := 'Summary';
  lTabSheet.PageControl := lPageControl;

  lStringGrid := TStringGrid.Create(Result);
  lStringGrid.Name := 'DataGrid';
  lStringGrid.SetBounds(16, 160, 260, 110);
  lStringGrid.Parent := Result;
  lStringGrid.ColCount := 2;
  lStringGrid.RowCount := 2;
  lStringGrid.Cells[0, 0] := 'Name';
  lStringGrid.Cells[1, 1] := 'Value';

  lToolBar := TToolBar.Create(Result);
  lToolBar.Name := 'MainToolBar';
  lToolBar.SetBounds(16, 288, 260, 28);
  lToolBar.Parent := Result;

  lSplitter := TSplitter.Create(Result);
  lSplitter.Name := 'FilterSplitter';
  lSplitter.SetBounds(296, 288, 6, 96);
  lSplitter.Parent := Result;

  lStatusBar := TStatusBar.Create(Result);
  lStatusBar.Name := 'MainStatusBar';
  lStatusBar.SimpleText := 'Ready';
  lStatusBar.Parent := Result;

  Result.HandleNeeded;
end;

function MapForm(aForm: TCustomForm; aIncludeAccessibility: Boolean = True; aVisibleOnly: Boolean = False;
  const aDetail: string = ''): TJSONObject;
var
  lDetail: string;
  lIncludeAccessibility: string;
  lResponse: string;
  lVisibleOnly: string;
begin
  if aIncludeAccessibility then
  begin
    lIncludeAccessibility := 'true';
  end else begin
    lIncludeAccessibility := 'false';
  end;

  if aVisibleOnly then
  begin
    lVisibleOnly := 'true';
  end else begin
    lVisibleOnly := 'false';
  end;

  lDetail := '';
  if aDetail <> '' then
  begin
    lDetail := ',"detail":"' + aDetail + '"';
  end;

  lResponse := TAccessibilityAgentBridge.Execute(
    '{"cmd":"form.map","target":"handle","handle":' + UIntToStr(NativeUInt(aForm.Handle)) +
    ',"includeAccessibility":' + lIncludeAccessibility + ',"visibleOnly":' + lVisibleOnly + lDetail + '}');
  Result := JsonObjectFrom(lResponse);
end;

function ProviderMapForm(aForm: TCustomForm; const aDetail: string = 'full'; aMaxDepth: Integer = 3;
  aMaxChildren: Integer = 200): TJSONObject;
var
  lResponse: string;
begin
  lResponse := TAccessibilityAgentBridge.Execute(
    '{"cmd":"provider.map","target":"handle","handle":' + UIntToStr(NativeUInt(aForm.Handle)) +
    ',"detail":"' + aDetail + '","maxDepth":' + IntToStr(aMaxDepth) + ',"maxChildren":' +
    IntToStr(aMaxChildren) + '}');
  Result := JsonObjectFrom(lResponse);
end;

function ProviderNodeByName(aNode: TJSONObject; const aName: string): TJSONObject;
var
  i: Integer;
  lChild: TJSONObject;
  lChildren: TJSONArray;
begin
  if JsonHasValue(aNode, 'name') and (JsonText(aNode, 'name') = aName) then
  begin
    Exit(aNode);
  end;

  lChildren := JsonArrayValue(aNode, 'children');
  for i := 0 to Pred(lChildren.Count) do
  begin
    if not (lChildren.Items[i] is TJSONObject) then
    begin
      Continue;
    end;

    lChild := ProviderNodeByName(TJSONObject(lChildren.Items[i]), aName);
    if lChild <> nil then
    begin
      Exit(lChild);
    end;
  end;

  Result := nil;
end;

function ProviderNodeByVclName(aNode: TJSONObject; const aName: string): TJSONObject;
var
  i: Integer;
  lChild: TJSONObject;
  lChildren: TJSONArray;
begin
  if JsonHasValue(aNode, 'vclName') and (JsonText(aNode, 'vclName') = aName) then
  begin
    Exit(aNode);
  end;

  lChildren := JsonArrayValue(aNode, 'children');
  for i := 0 to Pred(lChildren.Count) do
  begin
    if not (lChildren.Items[i] is TJSONObject) then
    begin
      Continue;
    end;

    lChild := ProviderNodeByVclName(TJSONObject(lChildren.Items[i]), aName);
    if lChild <> nil then
    begin
      Exit(lChild);
    end;
  end;

  Result := nil;
end;

function RequireProviderNodeByName(aMap: TJSONObject; const aName: string): TJSONObject;
begin
  Result := ProviderNodeByName(JsonObjectValue(aMap, 'root'), aName);
  Assert.IsNotNull(Result, 'Provider node was not found in map: ' + aName);
end;

function RequireProviderNodeByVclName(aMap: TJSONObject; const aName: string): TJSONObject;
begin
  Result := ProviderNodeByVclName(JsonObjectValue(aMap, 'root'), aName);
  Assert.IsNotNull(Result, 'Provider node was not found in map by VCL name: ' + aName);
end;

function ControlByName(aMap: TJSONObject; const aName: string): TJSONObject;
var
  i: Integer;
  lControl: TJSONObject;
  lControls: TJSONArray;
begin
  lControls := JsonArrayValue(aMap, 'controls');
  for i := 0 to Pred(lControls.Count) do
  begin
    Assert.IsTrue(lControls.Items[i] is TJSONObject, 'Control entry is not an object.');
    lControl := TJSONObject(lControls.Items[i]);
    if JsonText(lControl, 'name') = aName then
    begin
      Exit(lControl);
    end;
  end;

  Assert.Fail('Control was not found in map: ' + aName);
  Result := nil;
end;

function ControlRefByName(aMap: TJSONObject; const aName: string): string;
begin
  Result := JsonText(ControlByName(aMap, aName), 'ref');
end;

function ControlExistsByName(aMap: TJSONObject; const aName: string): Boolean;
var
  i: Integer;
  lControl: TJSONObject;
  lControls: TJSONArray;
begin
  lControls := JsonArrayValue(aMap, 'controls');
  for i := 0 to Pred(lControls.Count) do
  begin
    if not (lControls.Items[i] is TJSONObject) then
    begin
      Continue;
    end;

    lControl := TJSONObject(lControls.Items[i]);
    if JsonText(lControl, 'name') = aName then
    begin
      Exit(True);
    end;
  end;

  Result := False;
end;

procedure AssertOk(aResponse: TJSONObject);
begin
  Assert.AreEqual('true', JsonText(aResponse, 'ok'), aResponse.ToJSON);
  Assert.AreEqual(2, JsonInt(aResponse, 'protocolVersion'), aResponse.ToJSON);
end;

procedure AssertFailure(aResponse: TJSONObject; const aErrorCode: string);
begin
  Assert.AreEqual('false', JsonText(aResponse, 'ok'), aResponse.ToJSON);
  Assert.AreEqual(aErrorCode, JsonText(aResponse, 'errorCode'), aResponse.ToJSON);
  Assert.AreEqual(2, JsonInt(aResponse, 'protocolVersion'), aResponse.ToJSON);
end;

function MeasureBestGeometryMapTicks(aDepth: Integer; aSamples: Integer): Int64;
var
  i: Integer;
  lForm: TForm;
  lMap: TJSONObject;
  lStopwatch: TStopwatch;
  lTicks: Int64;
begin
  Result := High(Int64);
  lForm := BuildDeepPanelMapForm(aDepth);
  try
    for i := 1 to aSamples do
    begin
      lStopwatch := TStopwatch.StartNew;
      lMap := MapForm(lForm, False, True, 'geometry');
      lStopwatch.Stop;
      try
        AssertOk(lMap);
      finally
        lMap.Free;
      end;

      lTicks := lStopwatch.ElapsedTicks;
      if lTicks < Result then
      begin
        Result := lTicks;
      end;
    end;

    if Result < 1 then
    begin
      Result := 1;
    end;
  finally
    lForm.Free;
  end;
end;

function MeasureBestHitTestTicks(aDepth: Integer; aSamples: Integer): Int64;
var
  i: Integer;
  lButton: TButton;
  lForm: TForm;
  lMap: TJSONObject;
  lPoint: TPoint;
  lResponse: TJSONObject;
  lStopwatch: TStopwatch;
  lTicks: Int64;
begin
  Result := High(Int64);
  lForm := BuildHitTestBranchForm(aDepth, lButton);
  try
    lMap := MapForm(lForm, False, True, 'geometry');
    try
      AssertOk(lMap);
    finally
      lMap.Free;
    end;

    lPoint := lButton.ClientToScreen(Point(lButton.Width div 2, lButton.Height div 2));
    for i := 1 to aSamples do
    begin
      lStopwatch := TStopwatch.StartNew;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        Format('{"cmd":"hitTest","x":%d,"y":%d}', [lPoint.X, lPoint.Y])));
      lStopwatch.Stop;
      try
        AssertOk(lResponse);
        Assert.AreEqual('TargetButton', JsonText(lResponse, 'name'));
      finally
        lResponse.Free;
      end;

      lTicks := lStopwatch.ElapsedTicks;
      if lTicks < Result then
      begin
        Result := lTicks;
      end;
    end;

    if Result < 1 then
    begin
      Result := 1;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAccessibilityAgentBridgeTests.HelloReportsFrameworkPresenceAndMutationGate;
var
  lResponse: TJSONObject;
begin
  TAccessibilityAgentBridge.SetMutationEnabled(False);
  lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"hello"}'));
  try
    AssertOk(lResponse);
    Assert.AreEqual(cAccessibilityFrameworkName, JsonText(lResponse, 'frameworkName'));
    Assert.AreEqual(2, JsonInt(lResponse, 'protocolVersion'));
    Assert.AreEqual('false', JsonText(lResponse, 'mutationEnabled'));
  finally
    lResponse.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.SnapshotRefsAreGenerationQualifiedAndInvalidated;
var
  lCapabilities: TJSONArray;
  lCurrentRef: string;
  lEdit: TEdit;
  lFirstRef: string;
  lForm: TForm;
  lMap: TJSONObject;
  lResponse: TJSONObject;
  lSnapshotId: Integer;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'GenerationBridgeForm';
    lEdit := TEdit.Create(lForm);
    lEdit.Name := 'GenerationEdit';
    lEdit.Parent := lForm;
    lForm.Show;
    Application.ProcessMessages;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"hello"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(2, JsonInt(lResponse, 'protocolVersion'));
      lCapabilities := JsonArrayValue(lResponse, 'capabilities');
      Assert.IsTrue(lCapabilities.ToJSON.Contains('"background-command-mode"'));
      Assert.IsTrue(lCapabilities.ToJSON.Contains('"snapshot-refs-v2"'));
      Assert.IsTrue(lCapabilities.ToJSON.Contains('"atomic-control-targets"'));
    finally
      lResponse.Free;
    end;

    lMap := MapForm(lForm);
    try
      lSnapshotId := JsonInt(lMap, 'snapshotId');
      lFirstRef := ControlRefByName(lMap, 'GenerationEdit');
      Assert.IsTrue(lFirstRef.StartsWith(Format('@s%da', [lSnapshotId])));
    finally
      lMap.Free;
    end;

    lMap := MapForm(lForm);
    try
      lSnapshotId := JsonInt(lMap, 'snapshotId');
      lCurrentRef := ControlRefByName(lMap, 'GenerationEdit');
      Assert.IsTrue(lCurrentRef.StartsWith(Format('@s%da', [lSnapshotId])));
      Assert.IsTrue(lFirstRef <> lCurrentRef, 'A remap must not reuse an older snapshot ref.');
    finally
      lMap.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lFirstRef + '"}'));
    try
      AssertFailure(lResponse, 'stale_ref');
    finally
      lResponse.Free;
    end;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","ref":"' + lCurrentRef + '","text":"changed"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(2, JsonInt(lResponse, 'protocolVersion'));
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lCurrentRef + '"}'));
    try
      AssertFailure(lResponse, 'stale_ref');
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{'));
    try
      AssertFailure(lResponse, 'invalid_json');
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.MutationRefsAreInvalidatedBeforeAndAfterDispatch;
var
  lButton: TButton;
  lButtonRef: string;
  lEdit: TEdit;
  lEditRef: string;
  lForm: TForm;
  lMap: TJSONObject;
  lProbe: TAgentBridgeRefProbe;
  lResponse: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  lForm.Show;
  Application.ProcessMessages;
  lProbe := TAgentBridgeRefProbe.Create;
  try
    lMap := MapForm(lForm);
    try
      lButtonRef := ControlRefByName(lMap, 'ApplyButton');
      lEditRef := ControlRefByName(lMap, 'SearchEdit');
    finally
      lMap.Free;
    end;

    lProbe.ProbeRef := lEditRef;
    lButton.OnClick := lProbe.Click;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.click","ref":"' + lButtonRef + '"}'));
      try
        AssertOk(lResponse);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
    Assert.AreEqual('stale_ref', lProbe.ErrorCode,
      'Snapshot refs must be invalid before a reentrant click handler runs.');

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lButtonRef + '"}'));
    try
      AssertFailure(lResponse, 'stale_ref');
    finally
      lResponse.Free;
    end;

    lMap := MapForm(lForm);
    try
      lEditRef := ControlRefByName(lMap, 'SearchEdit');
    finally
      lMap.Free;
    end;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"keyboard.tab"}'));
      try
        AssertOk(lResponse);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lEditRef + '"}'));
    try
      AssertFailure(lResponse, 'stale_ref');
    finally
      lResponse.Free;
    end;

    lMap := MapForm(lForm);
    try
      lEditRef := ControlRefByName(lMap, 'SearchEdit');
    finally
      lMap.Free;
    end;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.focus","ref":"' + lEditRef + '"}'));
      try
        AssertOk(lResponse);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lEditRef + '"}'));
    try
      AssertFailure(lResponse, 'stale_ref');
    finally
      lResponse.Free;
    end;

    lMap := MapForm(lForm);
    try
      lEditRef := ControlRefByName(lMap, 'SearchEdit');
    finally
      lMap.Free;
    end;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.typeText","ref":"' + lEditRef + '","text":"x"}'));
      try
        AssertOk(lResponse);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lEditRef + '"}'));
    try
      AssertFailure(lResponse, 'stale_ref');
    finally
      lResponse.Free;
    end;
  finally
    lProbe.Free;
    lForm.Free;
  end;
end;

function TBridgeGridDescription.Describe(aGrid: TDrawGrid; aCol, aRow: Integer): string;
begin
  Result := '';
  if (aGrid.Col = aCol) and (aGrid.Row = aRow) then
  begin
    Result := cGridCellDescription;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ProviderMapUsesTheDescribedGridCellName;
const
  cOrdinaryText = 'Synthetic ordinary grid value';
var
  lAccessible: IAccessible;
  lCell: IRawElementProviderSimple;
  lDescription: TBridgeGridDescription;
  lEditor: HWND;
  lExposed: Boolean;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridRoot: IRawElementProviderSimple;
  lGridProvider: IGridProvider;
  lLookup: IAccessibilityVclProviderLookup;
  lMap: TJSONObject;
  lName: WideString;
  lRequest: string;
  lRoot: IRawElementProviderSimple;
  lValue: OleVariant;
begin
  lForm := TForm.CreateNew(nil);
  lDescription := TBridgeGridDescription.Create;
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Name := 'DescribedGrid';
    lGrid.Parent := lForm;
    lGrid.Align := alClient;
    lGrid.Options := lGrid.Options + [goEditing];
    lGrid.Cells[lGrid.Col, lGrid.Row] := cOrdinaryText;
    lForm.Show;
    lGrid.SetFocus;
    TAccessibilityVclAdapters.SetGridCellDescription(lGrid, lDescription.Describe);
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridRoot));
    Assert.IsTrue(Supports(lGridRoot, IGridProvider, lGridProvider));
    Assert.AreEqual(S_OK, lGridProvider.GetItem(lGrid.Row, lGrid.Col, lCell));
    Assert.AreEqual(S_OK, lCell.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(cGridCellDescription, VarToStr(lValue));
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lCell);
    Assert.AreEqual(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual(cGridCellDescription, string(lName));

    lMap := ProviderMapForm(lForm);
    try
      AssertOk(lMap);
      Assert.IsNotNull(RequireProviderNodeByName(lMap, cGridCellDescription));
      Assert.IsNull(ProviderNodeByName(JsonObjectValue(lMap, 'root'), cOrdinaryText));
    finally
      lMap.Free;
    end;

    lGrid.EditorMode := True;
    lEditor := GetFocus;
    Assert.IsTrue(IsChild(lGrid.Handle, lEditor));
    SendMessage(lEditor, EM_SETPASSWORDCHAR, Ord('*'), 0);
    Assert.AreEqual<LRESULT>(Ord('*'), SendMessage(lEditor, EM_GETPASSWORDCHAR, 0, 0));
    lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
    lRequest := '{"cmd":"provider.map","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle));
    lMap := JsonObjectFrom(TAccessibilityAgentBridge.Execute(lRequest + '}'));
    try
      AssertOk(lMap);
      Assert.AreEqual(lExposed, ProviderNodeByName(JsonObjectValue(lMap, 'root'), cGridCellDescription) <> nil);
      if not lExposed then
      begin
        Assert.IsFalse(lMap.ToJSON.Contains(cOrdinaryText));
      end;
    finally
      lMap.Free;
    end;

    lMap := JsonObjectFrom(TAccessibilityAgentBridge.Execute(lRequest + ',"includeMaskedText":true}'));
    try
      AssertOk(lMap);
      Assert.AreEqual(lExposed, ProviderNodeByName(JsonObjectValue(lMap, 'root'), cGridCellDescription) <> nil,
        'Request-local readback applies to Value and does not enable protected descriptions.');
    finally
      lMap.Free;
    end;
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
    lDescription.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.MaskedTextMapOptInIsRequestLocal(const aCommand: string;
  aInstalled: Boolean);
const
  cMarker = 'SyntheticBridgeMaskedMarker';
var
  lButton: TButton;
  lEdit: TEdit;
  lExposed: Boolean;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lProvider: IRawElementProviderSimple;
  lRequest: string;
  lResponse: TJSONObject;
  lRoot: IRawElementProviderSimple;
  lTarget: TJSONObject;
  lValue: OleVariant;
begin
  lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lEdit.Hint := '';
    lEdit.PasswordChar := '*';
    lEdit.Text := cMarker;
    if aInstalled then
    begin
      TAccessibilityManager.Install(lForm);
      Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
      Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
      Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lProvider));
    end;
    lRequest := '{"cmd":"' + aCommand + '","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle));
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(lRequest + '}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(lExposed, Pos(cMarker, lResponse.ToJSON) > 0);
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(lRequest + ',"includeMaskedText":true}'));
    try
      AssertOk(lResponse);
      if aCommand = 'form.map' then
      begin
        lTarget := ControlByName(lResponse, 'SearchEdit');
      end else begin
        lTarget := RequireProviderNodeByVclName(lResponse, 'SearchEdit');
      end;
      Assert.AreEqual(cMarker, JsonText(lTarget, 'value'));
      Assert.AreEqual('true', JsonText(lTarget, 'isPassword'));
    finally
      lResponse.Free;
    end;

    if aInstalled then
    begin
      Assert.AreEqual(S_OK, lProvider.GetPropertyValue(UIA_ValueValuePropertyId, lValue));
      Assert.AreEqual(lExposed, Pos(cMarker, VarToStr(lValue)) > 0);
    end;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(lRequest + ',"includeMaskedText":"true"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(lExposed, Pos(cMarker, lResponse.ToJSON) > 0);
    finally
      lResponse.Free;
    end;
  finally
    if aInstalled then
    begin
      TAccessibilityManager.Uninstall;
    end;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.PublishedPasswordCharProtectsWrapperText;
const
  cMarker = 'SyntheticWrapperMaskedMarker';
var
  lAccessible: IAccessible;
  lExposed: Boolean;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lName: WideString;
  lNode: IAccessibilityScanNode;
  lProvider: IRawElementProviderSimple;
  lRequest: string;
  lResponse: TJSONObject;
  lRoot: IAccessibilityProviderNode;
  lValue: OleVariant;
  lWrapper: TPasswordWrapper;
begin
  lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
  lForm := TForm.CreateNew(nil);
  try
    lWrapper := TPasswordWrapper.Create(lForm);
    lWrapper.Parent := lForm;
    lWrapper.Name := 'PasswordWrapper';
    lWrapper.Text := cMarker;
    lNode := TAccessibilityScanner.ScanForm(lForm).FindNode(lWrapper);
    Assert.IsNotNull(lNode);
    Assert.AreEqual(cMarker, lNode.Name);
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lWrapper, lProvider));

    lWrapper.PasswordChar := '*';
    Assert.AreEqual(lExposed, Pos(cMarker, lNode.Name) > 0, 'Retained scanner Name');
    Assert.AreEqual(lExposed, Pos(cMarker, TAccessibilityTextExtractor.Extract(lWrapper).Name) > 0);
    Assert.AreEqual(S_OK, lProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(lExposed, Pos(cMarker, VarToStr(lValue)) > 0, 'UIA Name');
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider);
    Assert.AreEqual(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual(lExposed, Pos(cMarker, string(lName)) > 0, 'MSAA name');
    Assert.AreEqual(S_OK, lProvider.GetPropertyValue(UIA_IsPasswordPropertyId, lValue));
    Assert.IsTrue(Boolean(lValue));

    lRequest := ',"target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle));
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"form.map"' + lRequest + '}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(lExposed, Pos(cMarker, lResponse.ToJSON) > 0, 'Form map');
    finally
      lResponse.Free;
    end;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"provider.map"' + lRequest + '}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(lExposed, Pos(cMarker, lResponse.ToJSON) > 0, 'Provider map');
    finally
      lResponse.Free;
    end;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"provider.map"' + lRequest + ',"includeMaskedText":true}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(cMarker, JsonText(RequireProviderNodeByVclName(lResponse, lWrapper.Name), 'value'));
    finally
      lResponse.Free;
    end;

    lAccessible := nil;
    lProvider := nil;
    lLookup := nil;
    lRoot := nil;
    lWrapper.Free;
    if not lExposed then
    begin
      Assert.AreEqual('', lNode.Name, 'Retained node after its control is destroyed');
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.TypeTextAppendsToVerbatimEditText;
var
  lButton: TButton;
  lEdit: TEdit;
  lForm: TForm;
  lResponse: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lForm.Show;
    lEdit.Text := 'R&D ';
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.typeText","target":{"formName":"BridgeForm","controlName":"SearchEdit"},"text":"team"}'));
      try
        AssertOk(lResponse);
      finally
        lResponse.Free;
      end;
      Assert.AreEqual('R&D team', lEdit.Text);
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.map","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle)) +
      ',"includeMaskedText":true}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('R&D team', JsonText(ControlByName(lResponse, 'SearchEdit'), 'value'));
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.MutationsAcceptAtomicNameAndHandleTargetsWithoutSnapshot;
var
  lButton: TButton;
  lClickRecorder: TAgentBridgeClickRecorder;
  lEdit: TEdit;
  lForm: TForm;
  lHandle: string;
  lResponse: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  lForm.Show;
  Application.ProcessMessages;
  lHandle := UIntToStr(NativeUInt(lForm.Handle));
  lClickRecorder := TAgentBridgeClickRecorder.Create;
  try
    lButton.OnClick := lClickRecorder.Click;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.focus","target":{"formName":"BridgeForm","controlName":"SearchEdit"}}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreSame(lEdit, lForm.ActiveControl);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formHandle":' + lHandle +
        ',"controlName":"SearchEdit"},"text":"base"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('base', lEdit.Text);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.typeText","target":{"formName":"BridgeForm","controlName":"SearchEdit"},' +
        '"text":" plus"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('base plus', lEdit.Text);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.click","target":{"formHandle":' + lHandle +
        ',"controlName":"ApplyButton"}}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(1, lClickRecorder.Clicks);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lClickRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.NamedTargetsRejectMalformedAmbiguousAndNonActionableRequests;
var
  lButton: TButton;
  lDeadForm: TForm;
  lDeadHandle: string;
  lDuplicateForm: TForm;
  lDuplicateFormEdit: TEdit;
  lDuplicateText: string;
  lDuplicateOwner: TPanel;
  lEdit: TEdit;
  lEditText: string;
  lForeignEdit: TEdit;
  lForeignForm: TForm;
  lForeignText: string;
  lForm: TForm;
  lMap: TJSONObject;
  lRef: string;
  lResponse: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  lEditText := lEdit.Text;
  lForm.Show;
  Application.ProcessMessages;
  lDuplicateForm := nil;
  lForeignForm := nil;
  lDeadForm := TForm.Create(nil);
  try
    lDeadForm.Name := 'DeadBridgeForm';
    lDeadForm.HandleNeeded;
    lDeadHandle := UIntToStr(NativeUInt(lDeadForm.Handle));
  finally
    lDeadForm.Free;
  end;

  try
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":"BridgeForm"},"text":"bad"}'));
      try
        AssertFailure(lResponse, 'invalid_request');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":"BridgeForm","formHandle":' +
        UIntToStr(NativeUInt(lForm.Handle)) + ',"controlName":"SearchEdit"},"text":"bad"}'));
      try
        AssertFailure(lResponse, 'invalid_request');
      finally
        lResponse.Free;
      end;

      lMap := MapForm(lForm);
      try
        lRef := ControlRefByName(lMap, 'SearchEdit');
      finally
        lMap.Free;
      end;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","ref":"' + lRef +
        '","target":{"formName":"BridgeForm","controlName":"SearchEdit"},"text":"bad"}'));
      try
        AssertFailure(lResponse, 'invalid_request');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","ref":123,"text":"bad"}'));
      try
        AssertFailure(lResponse, 'invalid_request');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":123,"controlName":"SearchEdit"},' +
        '"text":"bad"}'));
      try
        AssertFailure(lResponse, 'invalid_request');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":"BridgeForm","controlName":123},' +
        '"text":"bad"}'));
      try
        AssertFailure(lResponse, 'invalid_request');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formHandle":"' +
        UIntToStr(NativeUInt(lForm.Handle)) + '","controlName":"SearchEdit"},"text":"bad"}'));
      try
        AssertFailure(lResponse, 'invalid_request');
        Assert.AreEqual(lEditText, lEdit.Text);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formHandle":' + UIntToStr(NativeUInt(lButton.Handle)) +
        ',"controlName":"SearchEdit"},"text":"bad"}'));
      try
        AssertFailure(lResponse, 'form_not_found');
        Assert.AreEqual(lEditText, lEdit.Text);
      finally
        lResponse.Free;
      end;

      lEdit.Visible := False;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":"BridgeForm","controlName":"SearchEdit"},' +
        '"text":"hidden"}'));
      try
        AssertFailure(lResponse, 'control_hidden');
        Assert.AreEqual(lEditText, lEdit.Text);
      finally
        lResponse.Free;
      end;
      lEdit.Visible := True;
      lEdit.Enabled := False;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":"BridgeForm","controlName":"SearchEdit"},' +
        '"text":"disabled"}'));
      try
        AssertFailure(lResponse, 'control_disabled');
        Assert.AreEqual(lEditText, lEdit.Text);
      finally
        lResponse.Free;
      end;
      lEdit.Enabled := True;

      lForeignForm := TForm.Create(nil);
      lForeignForm.Name := 'ForeignBridgeForm';
      lForeignEdit := TEdit.Create(lForm);
      lForeignEdit.Name := 'CrossFormEdit';
      lForeignEdit.Parent := lForeignForm;
      lForeignText := lForeignEdit.Text;
      lForeignForm.Show;
      Application.ProcessMessages;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":"BridgeForm","controlName":"CrossFormEdit"},' +
        '"text":"escaped"}'));
      try
        AssertFailure(lResponse, 'control_not_in_form');
        Assert.AreEqual(lForeignText, lForeignEdit.Text);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formHandle":' + lDeadHandle +
        ',"controlName":"SearchEdit"},"text":"dead"}'));
      try
        AssertFailure(lResponse, 'form_not_found');
      finally
        lResponse.Free;
      end;

      lDuplicateForm := TForm.Create(nil);
      lDuplicateForm.Name := 'BridgeForm';
      lDuplicateFormEdit := TEdit.Create(lDuplicateForm);
      lDuplicateFormEdit.Name := 'SearchEdit';
      lDuplicateFormEdit.Parent := lDuplicateForm;
      lDuplicateText := lDuplicateFormEdit.Text;
      lDuplicateForm.Show;
      Application.ProcessMessages;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":"BridgeForm","controlName":"SearchEdit"},' +
        '"text":"ambiguous"}'));
      try
        AssertFailure(lResponse, 'ambiguous_form');
        Assert.AreEqual(lEditText, lEdit.Text);
        Assert.AreEqual(lDuplicateText, lDuplicateFormEdit.Text);
      finally
        lResponse.Free;
      end;
      lDuplicateForm.Free;
      lDuplicateForm := nil;

      lDuplicateOwner := TPanel.Create(lForm);
      lDuplicateOwner.Parent := lForm;
      lDuplicateFormEdit := TEdit.Create(lDuplicateOwner);
      lDuplicateFormEdit.Name := 'SearchEdit';
      lDuplicateFormEdit.Parent := lDuplicateOwner;
      lDuplicateText := lDuplicateFormEdit.Text;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formName":"BridgeForm","controlName":"SearchEdit"},' +
        '"text":"ambiguous"}'));
      try
        AssertFailure(lResponse, 'ambiguous_control');
        Assert.AreEqual(lEditText, lEdit.Text);
        Assert.AreEqual(lDuplicateText, lDuplicateFormEdit.Text);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lDuplicateForm.Free;
    lForm.Free;
    lForeignForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.WindowInfoReturnsGeometryAndDpi;
var
  lButton: TButton;
  lClientRect: TJSONObject;
  lClientScreenRect: TJSONObject;
  lEdit: TEdit;
  lForm: TForm;
  lPoint: TPoint;
  lResponse: TJSONObject;
  lWindow: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"window.info","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle)) + '}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('window.info', JsonText(lResponse, 'cmd'));
      Assert.AreEqual(2, JsonInt(lResponse, 'protocolVersion'));

      lWindow := JsonObjectValue(lResponse, 'window');
      Assert.AreEqual('BridgeForm', JsonText(lWindow, 'name'));
      Assert.AreEqual(UIntToStr(NativeUInt(lForm.Handle)), JsonText(lWindow, 'handle'));
      Assert.AreEqual(lForm.PixelsPerInch, JsonInt(lWindow, 'pixelsPerInch'));

      lClientRect := JsonObjectValue(lWindow, 'clientRect');
      Assert.AreEqual(0, JsonInt(lClientRect, 'left'));
      Assert.AreEqual(0, JsonInt(lClientRect, 'top'));
      Assert.AreEqual(lForm.ClientWidth, JsonInt(lClientRect, 'width'));
      Assert.AreEqual(lForm.ClientHeight, JsonInt(lClientRect, 'height'));

      lClientScreenRect := JsonObjectValue(lWindow, 'clientScreenRect');
      lPoint := lForm.ClientToScreen(Point(0, 0));
      Assert.AreEqual(lPoint.X, JsonInt(lClientScreenRect, 'left'));
      Assert.AreEqual(lPoint.Y, JsonInt(lClientScreenRect, 'top'));
      Assert.AreEqual(lForm.ClientWidth, JsonInt(lClientScreenRect, 'width'));
      Assert.AreEqual(lForm.ClientHeight, JsonInt(lClientScreenRect, 'height'));
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapReturnsSnapshotRefsAndTargetPoints;
var
  lButton: TButton;
  lCenter: TJSONObject;
  lEdit: TEdit;
  lEditEntry: TJSONObject;
  lForm: TForm;
  lMap: TJSONObject;
  lPoint: TPoint;
  lRoot: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lMap := MapForm(lForm);
    try
      AssertOk(lMap);
      Assert.AreEqual('snapshot', JsonText(lMap, 'refModel'));
      Assert.IsTrue(JsonInt(lMap, 'snapshotId') > 0, 'Snapshot id should be positive.');
      Assert.IsTrue(JsonHasValue(lMap, 'elapsedMs'), 'form.map should report in-process elapsed milliseconds.');
      Assert.IsTrue(JsonHasValue(lMap, 'elapsedTicks'), 'form.map should report in-process elapsed ticks.');
      Assert.IsTrue(JsonInt(lMap, 'elapsedMs') >= 0, 'form.map elapsed milliseconds should be non-negative.');
      Assert.IsTrue(JsonInt(lMap, 'stopwatchFrequency') > 0, 'form.map should report the stopwatch frequency.');
      Assert.IsTrue(JsonInt(lMap, 'maxDepth') > 0, 'form.map should report a bounded default depth.');
      Assert.IsTrue(JsonInt(lMap, 'maxChildren') > 0, 'form.map should report a bounded default child count.');
      Assert.IsTrue(JsonInt(lMap, 'maxControls') > 0, 'form.map should report a bounded default control count.');

      lRoot := JsonObjectValue(lMap, 'form');
      Assert.AreEqual(Format('@s%da0', [JsonInt(lMap, 'snapshotId')]), JsonText(lRoot, 'ref'));
      Assert.AreEqual('BridgeForm', JsonText(lRoot, 'name'));
      Assert.AreEqual('TForm', JsonText(lRoot, 'className'));
      Assert.AreEqual('Bridge Test Window', JsonText(lRoot, 'caption'));

      lEditEntry := ControlByName(lMap, 'SearchEdit');
      Assert.AreEqual(Format('@s%da1', [JsonInt(lMap, 'snapshotId')]), JsonText(lEditEntry, 'ref'));
      Assert.AreEqual(Format('@s%da0', [JsonInt(lMap, 'snapshotId')]), JsonText(lEditEntry, 'parentRef'));
      Assert.AreEqual('TEdit', JsonText(lEditEntry, 'className'));
      Assert.AreEqual('Search text', JsonText(lEditEntry, 'hint'));
      Assert.AreEqual('true', JsonText(lEditEntry, 'visible'));
      Assert.AreEqual('true', JsonText(lEditEntry, 'enabled'));
      Assert.AreEqual('true', JsonText(lEditEntry, 'tabStop'));
      Assert.AreEqual(0, JsonInt(lEditEntry, 'tabOrder'));

      lCenter := JsonObjectValue(JsonObjectValue(lEditEntry, 'targetPoints'), 'center');
      lPoint := lForm.ClientToScreen(Point(lEdit.Left + (lEdit.Width div 2), lEdit.Top + (lEdit.Height div 2)));
      Assert.AreEqual(lPoint.X, JsonInt(lCenter, 'x'));
      Assert.AreEqual(lPoint.Y, JsonInt(lCenter, 'y'));

      Assert.AreEqual(Format('@s%da2', [JsonInt(lMap, 'snapshotId')]), ControlRefByName(lMap, 'ApplyButton'));
    finally
      lMap.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapAppliesConfiguredDepthAndChildBounds;
var
  lChildEdit: TEdit;
  lControls: TJSONArray;
  lForm: TForm;
  lPanel: TPanel;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'BoundedBridgeForm';
    lPanel := TPanel.Create(lForm);
    lPanel.Name := 'FirstPanel';
    lPanel.Parent := lForm;
    lChildEdit := TEdit.Create(lForm);
    lChildEdit.Name := 'NestedEdit';
    lChildEdit.Parent := lPanel;
    lPanel := TPanel.Create(lForm);
    lPanel.Name := 'SecondPanel';
    lPanel.Parent := lForm;
    lForm.HandleNeeded;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.map","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle)) +
      ',"includeAccessibility":false,"detail":"geometry","maxDepth":1,"maxChildren":1}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(1, JsonInt(lResponse, 'maxDepth'));
      Assert.AreEqual(1, JsonInt(lResponse, 'maxChildren'));
      Assert.AreEqual('true', JsonText(lResponse, 'depthTruncated'));
      Assert.AreEqual('true', JsonText(lResponse, 'childrenTruncated'));
      lControls := JsonArrayValue(lResponse, 'controls');
      Assert.AreEqual(1, lControls.Count);
      Assert.AreEqual('FirstPanel', JsonText(TJSONObject(lControls.Items[0]), 'name'));
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.map","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle)) +
      ',"includeAccessibility":false,"detail":"geometry","maxDepth":2,"maxChildren":2,"maxControls":1}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(1, JsonInt(lResponse, 'maxControls'));
      Assert.AreEqual('true', JsonText(lResponse, 'controlsTruncated'));
      Assert.AreEqual(1, JsonArrayValue(lResponse, 'controls').Count);
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapReferenceGenerationAvoidsFormatParser;
var
  lSourceText: string;
begin
  lSourceText := ReadRepoText('src\bridge\MaxLogic.Accessibility.AgentBridge.pas');

  Assert.IsFalse(Pos('Format(''@a%d''', lSourceText) > 0,
    'Agent bridge refs are generated for every mapped control; avoid Format parser and variant allocation here.');
  Assert.Contains(lSourceText, 'SnapshotId: UInt64;', 'Snapshot generations must not wrap at signed 32-bit range.');
  Assert.Contains(lSourceText, 'fSnapshotId: UInt64;', 'Bridge generation state must use the same 64-bit type.');
  Assert.Contains(lSourceText, 'UIntToStr(fSnapshotId)', 'Generation-qualified refs must serialize UInt64 safely.');
end;

procedure TAccessibilityAgentBridgeTests.ProviderMapQueriesDirectAccessOncePerNode;
var
  lChild: IRawElementProviderSimple;
  lChildJson: TJSONObject;
  lChildMetrics: TAgentBridgeProviderQueryMetrics;
  lChildren: TJSONArray;
  lGeometryJson: TJSONObject;
  lGeometryMetrics: TAgentBridgeProviderQueryMetrics;
  lGeometryProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
  lRootJson: TJSONObject;
  lRootMetrics: TAgentBridgeProviderQueryMetrics;
begin
  lChildMetrics := Default(TAgentBridgeProviderQueryMetrics);
  lRootMetrics := Default(TAgentBridgeProviderQueryMetrics);
  lChild := CreateCountingProvider(lChildMetrics, E_FAIL, 0, nil);
  lRoot := CreateCountingProvider(lRootMetrics, S_OK, 1, lChild);

  lRootJson := JsonObjectFrom(TAccessibilityAgentBridgeInternals.SerializeProviderNode(lRoot, True, 2, 10));
  try
    Assert.AreEqual(1, lRootMetrics.DirectAccessQueries, 'Root direct access should be queried once.');
    Assert.AreEqual(1, lRootMetrics.GeometryAccessQueries, 'Root geometry access should be queried once.');
    Assert.AreEqual(1, lRootMetrics.VclInfoQueries, 'Root VCL info should be queried once in full detail.');
    Assert.AreEqual(1, lRootMetrics.ChildAccessQueries, 'Root child access should be queried once.');

    lChildren := JsonArrayValue(lRootJson, 'children');
    Assert.AreEqual(1, lChildren.Count);
    Assert.IsTrue(lChildren.Items[0] is TJSONObject);
    lChildJson := TJSONObject(lChildren.Items[0]);
    Assert.AreEqual('Counting provider', JsonText(lChildJson, 'name'));
    Assert.AreEqual(1, lChildMetrics.DirectAccessQueries, 'Child direct access should be queried once.');
    Assert.AreEqual(1, lChildMetrics.GeometryAccessQueries, 'Child geometry access should be queried once.');
    Assert.AreEqual(1, lChildMetrics.VclInfoQueries, 'Child VCL info should be queried once in full detail.');
    Assert.AreEqual(1, lChildMetrics.ChildAccessQueries, 'Child child-access support should be queried once.');
  finally
    lRootJson.Free;
  end;

  lGeometryMetrics := Default(TAgentBridgeProviderQueryMetrics);
  lGeometryProvider := CreateCountingProvider(lGeometryMetrics, S_OK, 0, nil);
  lGeometryJson := JsonObjectFrom(
    TAccessibilityAgentBridgeInternals.SerializeProviderNode(lGeometryProvider, False, 0, 10));
  try
    Assert.AreEqual(1, lGeometryMetrics.DirectAccessQueries,
      'Geometry detail should still query direct control-type access once.');
    Assert.AreEqual(1, lGeometryMetrics.GeometryAccessQueries,
      'Geometry detail should query geometry access once.');
    Assert.AreEqual(0, lGeometryMetrics.VclInfoQueries,
      'Geometry detail should not query VCL text metadata.');
    Assert.AreEqual(0, lGeometryMetrics.ChildAccessQueries,
      'A depth-truncated geometry node should not query child access.');
  finally
    lGeometryJson.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ProviderMapWritesChildMetadataOnce;
var
  lChild: IRawElementProviderSimple;
  lChildMetrics: TAgentBridgeProviderQueryMetrics;
  lChildren: TJSONArray;
  lDepthJson: TJSONObject;
  lDepthMetrics: TAgentBridgeProviderQueryMetrics;
  lDepthProvider: IRawElementProviderSimple;
  lFailureJson: TJSONObject;
  lFailureMetrics: TAgentBridgeProviderQueryMetrics;
  lFailureProvider: IRawElementProviderSimple;
  lTruncatedJson: TJSONObject;
  lTruncatedMetrics: TAgentBridgeProviderQueryMetrics;
  lTruncatedProvider: IRawElementProviderSimple;
begin
  lFailureMetrics := Default(TAgentBridgeProviderQueryMetrics);
  lFailureProvider := CreateCountingProvider(lFailureMetrics, E_FAIL, 73, nil);
  lFailureJson := JsonObjectFrom(
    TAccessibilityAgentBridgeInternals.SerializeProviderNode(lFailureProvider, False, 2, 10));
  try
    Assert.AreEqual(1, JsonPairCount(lFailureJson, 'childCount'));
    Assert.AreEqual(1, JsonPairCount(lFailureJson, 'childrenTruncated'));
    Assert.AreEqual(0, JsonInt(lFailureJson, 'childCount'),
      'A failed child-count query must not publish an undefined out value.');
    Assert.AreEqual('false', JsonText(lFailureJson, 'childrenTruncated'));
  finally
    lFailureJson.Free;
  end;

  lDepthMetrics := Default(TAgentBridgeProviderQueryMetrics);
  lDepthProvider := CreateCountingProvider(lDepthMetrics, S_OK, 4, nil);
  lDepthJson := JsonObjectFrom(TAccessibilityAgentBridgeInternals.SerializeProviderNode(lDepthProvider, False, 0, 10));
  try
    Assert.AreEqual(1, JsonPairCount(lDepthJson, 'childCount'));
    Assert.AreEqual(1, JsonPairCount(lDepthJson, 'childrenTruncated'));
    Assert.AreEqual(0, JsonInt(lDepthJson, 'childCount'));
    Assert.AreEqual('false', JsonText(lDepthJson, 'childrenTruncated'));
    Assert.AreEqual('true', JsonText(lDepthJson, 'depthTruncated'));
    Assert.AreEqual(0, lDepthMetrics.ChildAccessQueries,
      'Depth-truncated nodes should not query child access.');
  finally
    lDepthJson.Free;
  end;

  lChildMetrics := Default(TAgentBridgeProviderQueryMetrics);
  lTruncatedMetrics := Default(TAgentBridgeProviderQueryMetrics);
  lChild := CreateCountingProvider(lChildMetrics, E_FAIL, 0, nil);
  lTruncatedProvider := CreateCountingProvider(lTruncatedMetrics, S_OK, 2, lChild);
  lTruncatedJson := JsonObjectFrom(
    TAccessibilityAgentBridgeInternals.SerializeProviderNode(lTruncatedProvider, False, 2, 1));
  try
    Assert.AreEqual(1, JsonPairCount(lTruncatedJson, 'childCount'));
    Assert.AreEqual(1, JsonPairCount(lTruncatedJson, 'childrenTruncated'));
    Assert.AreEqual(2, JsonInt(lTruncatedJson, 'childCount'));
    Assert.AreEqual('true', JsonText(lTruncatedJson, 'childrenTruncated'));
    lChildren := JsonArrayValue(lTruncatedJson, 'children');
    Assert.AreEqual(1, lChildren.Count, 'The configured child cap should limit serialized children.');
  finally
    lTruncatedJson.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapReturnsNativeAccessibilityRoleAndState;
var
  lCheckBox: TCheckBox;
  lCheckBoxEntry: TJSONObject;
  lCheckBoxState: TJSONObject;
  lForm: TForm;
  lListBox: TListBox;
  lListBoxEntry: TJSONObject;
  lListBoxState: TJSONObject;
  lMap: TJSONObject;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'NativeStateForm';
    lForm.Caption := 'Native State Test';
    lForm.SetBounds(200, 150, 420, 240);

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Name := 'ArchivedCheckBox';
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Checked := True;
    lCheckBox.SetBounds(20, 20, 180, 24);
    lCheckBox.Parent := lForm;

    lListBox := TListBox.Create(lForm);
    lListBox.Name := 'EventsListBox';
    lListBox.Parent := lForm;
    lListBox.Items.Add('Queued order');
    lListBox.Items.Add('Audit warning');
    lListBox.ItemIndex := 1;
    lListBox.SetBounds(20, 60, 220, 90);

    lForm.HandleNeeded;
    lCheckBox.HandleNeeded;
    lListBox.HandleNeeded;

    lMap := MapForm(lForm);
    try
      lCheckBoxEntry := ControlByName(lMap, 'ArchivedCheckBox');
      Assert.AreEqual(UIA_CheckBoxControlTypeId, JsonInt(lCheckBoxEntry, 'uiaControlTypeId'));
      Assert.AreEqual('CheckBox', JsonText(lCheckBoxEntry, 'uiaControlType'));
      lCheckBoxState := JsonObjectValue(lCheckBoxEntry, 'state');
      Assert.AreEqual('true', JsonText(lCheckBoxState, 'checked'));
      Assert.AreEqual('on', JsonText(lCheckBoxState, 'toggleState'));

      lListBoxEntry := ControlByName(lMap, 'EventsListBox');
      Assert.AreEqual(UIA_ListControlTypeId, JsonInt(lListBoxEntry, 'uiaControlTypeId'));
      Assert.AreEqual('List', JsonText(lListBoxEntry, 'uiaControlType'));
      lListBoxState := JsonObjectValue(lListBoxEntry, 'state');
      Assert.AreEqual(2, JsonInt(lListBoxState, 'itemCount'));
      Assert.AreEqual(1, JsonInt(lListBoxState, 'itemIndex'));
      Assert.AreEqual('Audit warning', JsonText(lListBoxState, 'selectedText'));
    finally
      lMap.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ProviderMapReturnsInProcessProviderTreeWithVirtualChildren;
var
  lCellNode: TJSONObject;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridNode: TJSONObject;
  lMap: TJSONObject;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'ProviderTreeForm';
    lForm.Caption := 'Provider Tree Test';
    lForm.SetBounds(200, 150, 420, 260);

    lGrid := TStringGrid.Create(lForm);
    lGrid.Name := 'OrdersGrid';
    lGrid.Parent := lForm;
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lGrid.FixedCols := 0;
    lGrid.FixedRows := 0;
    lGrid.Cells[0, 0] := 'Queued order';
    lGrid.Cells[1, 0] := 'Audit warning';
    lGrid.SetBounds(20, 20, 220, 96);

    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      lMap := ProviderMapForm(lForm, 'full', 3, 20);
      try
        AssertOk(lMap);
        Assert.AreEqual('provider.map', JsonText(lMap, 'cmd'));
        Assert.AreEqual('maxlogic-provider', JsonText(lMap, 'source'));
        Assert.AreEqual('full', JsonText(lMap, 'detail'));
        Assert.IsTrue(JsonInt(lMap, 'nodeCount') >= 4, 'Provider map should include virtual grid cells.');

        lGridNode := RequireProviderNodeByVclName(lMap, 'OrdersGrid');
        Assert.AreEqual(UIA_DataGridControlTypeId, JsonInt(lGridNode, 'uiaControlTypeId'));
        Assert.AreEqual('DataGrid', JsonText(lGridNode, 'uiaControlType'));
        Assert.IsTrue(JsonInt(lGridNode, 'childCount') >= 2);

        lCellNode := RequireProviderNodeByName(lMap, 'Audit warning');
        Assert.AreEqual(UIA_DataItemControlTypeId, JsonInt(lCellNode, 'uiaControlTypeId'));
      finally
        lMap.Free;
      end;

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.ProviderNavigateCount,
        'provider.map should use in-process direct child access, not TreeWalker-style Navigate traversal.');
      Assert.AreEqual(0, lMetrics.ProviderGetBoundingRectangleCount,
        'provider.map should use provider direct geometry access, not UIA bounding rectangle callbacks.');
      Assert.AreEqual(4, lMetrics.ProviderGetPropertyValueCount,
        'provider.map should only call public UIA GetPropertyValue for on-demand grid cell names.');
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ProviderMapReusesInstalledManagerProviderWithoutRescanningForm;
var
  lButton: TButton;
  lForm: TForm;
  lMap: TJSONObject;
  lMetrics: TAccessibilityScannerMetrics;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'InstalledProviderMapForm';
    lForm.Caption := 'Installed Provider Map Test';
    lForm.SetBounds(200, 150, 420, 260);

    lButton := TButton.Create(lForm);
    lButton.Name := 'ApplyButton';
    lButton.Caption := 'Apply';
    lButton.Parent := lForm;
    lButton.SetBounds(20, 20, 120, 28);

    lForm.HandleNeeded;
    lButton.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableScannerMetrics;
    TAccessibilityDiagnostics.ResetScannerMetrics;
    try
      lMap := ProviderMapForm(lForm, 'geometry', 2, 20);
      try
        AssertOk(lMap);
        Assert.AreEqual('installed', JsonText(lMap, 'providerTreeSource'));
        Assert.IsTrue(JsonInt(lMap, 'nodeCount') >= 2, 'Provider map should still return the installed tree.');
      finally
        lMap.Free;
      end;

      lMetrics := TAccessibilityDiagnostics.ScannerMetrics;
      Assert.AreEqual(0, lMetrics.SortedChildrenCallCount,
        'provider.map should reuse the installed manager provider instead of scanning the form again.');
      Assert.AreEqual(0, lMetrics.RttiPropertyLookupCount,
        'provider.map should not do scanner RTTI reads when the installed provider is reused.');
    finally
      TAccessibilityDiagnostics.DisableScannerMetrics;
      TAccessibilityManager.Uninstall;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapCanSkipAccessibilityScanForFastNativeSnapshot;
var
  lButton: TButton;
  lEdit: TEdit;
  lEditEntry: TJSONObject;
  lForm: TForm;
  lMap: TJSONObject;
  lRoot: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lMap := MapForm(lForm, False);
    try
      AssertOk(lMap);
      Assert.AreEqual('false', JsonText(lMap, 'includeAccessibility'));

      lRoot := JsonObjectValue(lMap, 'form');
      Assert.AreEqual('BridgeForm', JsonText(lRoot, 'name'));
      Assert.AreEqual('Bridge Test Window', JsonText(lRoot, 'caption'));
      Assert.AreEqual('', JsonText(lRoot, 'accessibleName'));
      Assert.AreEqual('', JsonText(lRoot, 'helpText'));

      lEditEntry := ControlByName(lMap, 'SearchEdit');
      Assert.AreEqual(Format('@s%da1', [JsonInt(lMap, 'snapshotId')]), JsonText(lEditEntry, 'ref'));
      Assert.AreEqual('TEdit', JsonText(lEditEntry, 'className'));
      Assert.AreEqual('Search text', JsonText(lEditEntry, 'hint'));
      Assert.AreEqual('', JsonText(lEditEntry, 'accessibleName'));
      Assert.AreEqual('', JsonText(lEditEntry, 'helpText'));
    finally
      lMap.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapCanReturnOnlyVisibleActivePageControls;
var
  lActiveEdit: TEdit;
  lActivePage: TTabSheet;
  lButton: TButton;
  lControls: TJSONArray;
  lHiddenEdit: TEdit;
  lHiddenPage: TTabSheet;
  lForm: TForm;
  lMap: TJSONObject;
  lPageControl: TPageControl;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'VisibleMapForm';
    lForm.Caption := 'Visible Map Test';
    lForm.SetBounds(200, 150, 420, 260);

    lButton := TButton.Create(lForm);
    lButton.Name := 'TopButton';
    lButton.Caption := 'Top action';
    lButton.SetBounds(16, 16, 96, 28);
    lButton.Parent := lForm;

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Name := 'Pages';
    lPageControl.SetBounds(16, 56, 360, 160);
    lPageControl.Parent := lForm;

    lActivePage := TTabSheet.Create(lForm);
    lActivePage.Name := 'ActivePage';
    lActivePage.Caption := 'Active';
    lActivePage.PageControl := lPageControl;

    lHiddenPage := TTabSheet.Create(lForm);
    lHiddenPage.Name := 'HiddenPage';
    lHiddenPage.Caption := 'Hidden';
    lHiddenPage.PageControl := lPageControl;

    lActiveEdit := TEdit.Create(lForm);
    lActiveEdit.Name := 'ActiveEdit';
    lActiveEdit.Text := 'Visible value';
    lActiveEdit.SetBounds(20, 24, 160, 24);
    lActiveEdit.Parent := lActivePage;

    lHiddenEdit := TEdit.Create(lForm);
    lHiddenEdit.Name := 'HiddenEdit';
    lHiddenEdit.Text := 'Inactive value';
    lHiddenEdit.SetBounds(20, 24, 160, 24);
    lHiddenEdit.Parent := lHiddenPage;

    lPageControl.ActivePage := lActivePage;
    lForm.HandleNeeded;
    lButton.HandleNeeded;
    lPageControl.HandleNeeded;
    lActiveEdit.HandleNeeded;
    lHiddenEdit.HandleNeeded;

    lMap := MapForm(lForm, False, True);
    try
      AssertOk(lMap);
      Assert.AreEqual('false', JsonText(lMap, 'includeAccessibility'));
      Assert.AreEqual('true', JsonText(lMap, 'visibleOnly'));
      lControls := JsonArrayValue(lMap, 'controls');
      Assert.IsTrue(lControls.Count < 5, 'Visible map should skip inactive page descendants.');
      ControlByName(lMap, 'TopButton');
      ControlByName(lMap, 'Pages');
      ControlByName(lMap, 'ActivePage');
      ControlByName(lMap, 'ActiveEdit');
      Assert.IsFalse(ControlExistsByName(lMap, 'HiddenEdit'));
    finally
      lMap.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapGeometryDetailSkipsTextAccessibilityAndState;
var
  lButton: TButton;
  lButtonEntry: TJSONObject;
  lEdit: TEdit;
  lForm: TForm;
  lMap: TJSONObject;
  lRoot: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lButton.Hint := 'Runs the action';
    lMap := MapForm(lForm, True, True, 'geometry');
    try
      AssertOk(lMap);
      Assert.AreEqual('geometry', JsonText(lMap, 'detail'));
      Assert.AreEqual('false', JsonText(lMap, 'includeAccessibility'));
      Assert.AreEqual('true', JsonText(lMap, 'visibleOnly'));

      lRoot := JsonObjectValue(lMap, 'form');
      Assert.AreEqual('BridgeForm', JsonText(lRoot, 'name'));
      Assert.AreEqual('Window', JsonText(lRoot, 'uiaControlType'));
      Assert.IsTrue(JsonHasValue(lRoot, 'screenRect'));
      Assert.IsFalse(JsonHasValue(lRoot, 'caption'), 'Geometry detail should skip Caption RTTI.');
      Assert.IsFalse(JsonHasValue(lRoot, 'accessibleName'), 'Geometry detail should skip accessibility scanning.');
      Assert.IsFalse(JsonHasValue(lRoot, 'state'), 'Geometry detail should skip role-specific native state.');

      lButtonEntry := ControlByName(lMap, 'ApplyButton');
      Assert.AreEqual('Button', JsonText(lButtonEntry, 'uiaControlType'));
      Assert.AreEqual(UIntToStr(NativeUInt(lButton.Handle)), JsonText(lButtonEntry, 'handle'));
      Assert.IsTrue(JsonHasValue(lButtonEntry, 'targetPoints'));
      Assert.IsFalse(JsonHasValue(lButtonEntry, 'caption'), 'Geometry detail should not read captions.');
      Assert.IsFalse(JsonHasValue(lButtonEntry, 'value'), 'Geometry detail should not read values.');
      Assert.IsFalse(JsonHasValue(lButtonEntry, 'hint'), 'Geometry detail should not read hints.');
      Assert.IsFalse(JsonHasValue(lButtonEntry, 'helpText'), 'Geometry detail should not read help text.');
      Assert.IsFalse(JsonHasValue(lButtonEntry, 'state'), 'Geometry detail should not read role state.');
    finally
      lMap.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapGeometryVisibleOnlyScalesOnDeepNestedControls;
const
  cSmallDepth = 120;
  cLargeDepth = 600;
  cMaxTickGrowth = 7;
  cSampleCount = 3;
var
  lLargeTicks: Int64;
  lSmallTicks: Int64;
begin
  lSmallTicks := MeasureBestGeometryMapTicks(cSmallDepth, cSampleCount);
  lLargeTicks := MeasureBestGeometryMapTicks(cLargeDepth, cSampleCount);

  Assert.IsTrue(lLargeTicks < lSmallTicks * cMaxTickGrowth,
    Format('Visible geometry map should scale close to control count. small=%d large=%d', [lSmallTicks, lLargeTicks]));
end;

procedure TAccessibilityAgentBridgeTests.FormMapGeometrySkipsClientOriginForLeafWindowedControls;
const
  cControlCount = 700;
var
  lForm: TForm;
  lMap: TJSONObject;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    lForm := BuildFlatGeometryMapForm(cControlCount, True);
    try
      lMap := MapForm(lForm, False, True, 'geometry');
      try
        AssertOk(lMap);
      finally
        lMap.Free;
      end;

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(1, lMetrics.AgentBridgeChildClientOriginProbeCount,
        'Leaf windowed controls should not compute child client origins beyond the form root.');
    finally
      lForm.Free;
    end;

  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapGeometryReadsFocusedHandleOnceForFlatWindowedControls;
const
  cControlCount = 700;
var
  lForm: TForm;
  lMap: TJSONObject;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    lForm := BuildFlatGeometryMapForm(cControlCount, True);
    try
      lMap := MapForm(lForm, False, True, 'geometry');
      try
        AssertOk(lMap);
      finally
        lMap.Free;
      end;

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(1, lMetrics.AgentBridgeFocusProbeCount,
        'Flat windowed geometry maps should read the focused HWND once, not once per control.');
    finally
      lForm.Free;
    end;

  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapFullCachesRepeatedRttiPropertyLookups;
const
  cControlCount = 150;
  cMaxRttiLookups = 6;
var
  lForm: TForm;
  lMap: TJSONObject;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    lForm := BuildFallbackTextMapForm(cControlCount);
    try
      lMap := MapForm(lForm, False, False);
      try
        AssertOk(lMap);
      finally
        lMap.Free;
      end;

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.IsTrue(lMetrics.AgentBridgeRttiPropertyLookupCount <= cMaxRttiLookups,
        Format('Full bridge map should cache RTTI property lookups by class/property; got %d lookups for %d controls.',
        [lMetrics.AgentBridgeRttiPropertyLookupCount, cControlCount]));
    finally
      lForm.Free;
    end;
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapFullAvoidsRttiForStandardVclStringProperties;
var
  lForm: TForm;
  lMap: TJSONObject;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    lForm := BuildStandardNativeStringMapForm;
    try
      lMap := MapForm(lForm, False, True);
      try
        AssertOk(lMap);
      finally
        lMap.Free;
      end;

      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      Assert.AreEqual(0, lMetrics.AgentBridgeRttiPropertyLookupCount,
        'Standard VCL bridge maps should use typed VCL access or known-empty string fast paths, not RTTI misses.');
    finally
      lForm.Free;
    end;
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormMapDoesNotAllocateHiddenControlHandles;
var
  lActivePage: TTabSheet;
  lForm: TForm;
  lHiddenEdit: TEdit;
  lHiddenEditEntry: TJSONObject;
  lHiddenPage: TTabSheet;
  lMap: TJSONObject;
  lPageControl: TPageControl;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'HandleLazyMapForm';
    lForm.SetBounds(220, 180, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Name := 'Pages';
    lPageControl.SetBounds(16, 16, 360, 180);
    lPageControl.Parent := lForm;

    lActivePage := TTabSheet.Create(lForm);
    lActivePage.Name := 'ActivePage';
    lActivePage.Caption := 'Active';
    lActivePage.PageControl := lPageControl;

    lHiddenPage := TTabSheet.Create(lForm);
    lHiddenPage.Name := 'HiddenPage';
    lHiddenPage.Caption := 'Hidden';
    lHiddenPage.PageControl := lPageControl;

    lHiddenEdit := TEdit.Create(lForm);
    lHiddenEdit.Name := 'HiddenEdit';
    lHiddenEdit.Text := 'Inactive value';
    lHiddenEdit.SetBounds(20, 24, 160, 24);
    lHiddenEdit.Parent := lHiddenPage;

    lPageControl.ActivePage := lActivePage;
    lForm.HandleNeeded;
    Assert.IsFalse(lHiddenEdit.HandleAllocated, 'Test setup should keep the inactive edit handle lazy.');

    lMap := MapForm(lForm, False, False, 'geometry');
    try
      AssertOk(lMap);
      lHiddenEditEntry := ControlByName(lMap, 'HiddenEdit');
      Assert.AreEqual('0', JsonText(lHiddenEditEntry, 'handle'));
      Assert.IsFalse(lHiddenEdit.HandleAllocated, 'form.map should not allocate HWNDs for hidden controls.');
    finally
      lMap.Free;
    end;
  finally
    lForm.Free;
  end;
end;

function AllocatedFixtureWindowCount(const aWindows: array of TWinControl): Integer;
var
  lControl: TWinControl;
begin
  Result := 0;
  for lControl in aWindows do
  begin
    if lControl.HandleAllocated then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TAccessibilityAgentBridgeTests.DiagnosticDumpLeavesUncreatedWindowsLazy(const aCommand: string;
  aWithPages: Boolean);
var
  lActivePage: TTabSheet;
  lBefore: Integer;
  lCombo: TComboBox;
  lEdit: TEdit;
  lForm: TForm;
  lInactiveEdit: TEdit;
  lInactivePage: TTabSheet;
  lList: TListBox;
  lMemo: TMemo;
  lPages: TPageControl;
  lResponse: TJSONObject;
  lWindows: TArray<TWinControl>;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'DiagnosticLazyForm';
    lEdit := TEdit.Create(lForm);
    lEdit.Visible := False;
    lEdit.Parent := lForm;
    lEdit.Text := 'Synthetic hidden value';
    lList := TListBox.Create(lForm);
    lList.Parent := lForm;
    lMemo := TMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.Text := 'Synthetic memo line';
    lCombo := TComboBox.Create(lForm);
    lCombo.Parent := lForm;
    lWindows := [lForm, lEdit, lList, lMemo, lCombo];
    if aWithPages then
    begin
      lPages := TPageControl.Create(lForm);
      lPages.Parent := lForm;
      lActivePage := TTabSheet.Create(lForm);
      lActivePage.PageControl := lPages;
      lInactivePage := TTabSheet.Create(lForm);
      lInactivePage.PageControl := lPages;
      lPages.ActivePage := lActivePage;
      lInactiveEdit := TEdit.Create(lForm);
      lInactiveEdit.Parent := lInactivePage;
      lWindows := lWindows + [lPages, lActivePage, lInactivePage, lInactiveEdit];
      Assert.IsFalse(lInactiveEdit.HandleAllocated);
    end else begin
      Assert.IsFalse(lForm.HandleAllocated);
    end;
    Assert.IsFalse(lEdit.HandleAllocated);
    Assert.IsFalse(lList.HandleAllocated);
    Assert.IsFalse(lMemo.HandleAllocated);
    Assert.IsFalse(lCombo.HandleAllocated);
    lBefore := AllocatedFixtureWindowCount(lWindows);

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(Format(
      '{"cmd":"%s","target":"name","name":"DiagnosticLazyForm","detail":"full","maxDepth":6}', [aCommand])));
    try
      AssertOk(lResponse);
      Assert.AreEqual(lBefore, AllocatedFixtureWindowCount(lWindows), 'Fixture HWNDs after ' + aCommand + '.');
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ControlInfoEnrichesOneSnapshotRefWithoutFullMapScan;
var
  lButton: TButton;
  lButtonRef: string;
  lControl: TJSONObject;
  lEdit: TEdit;
  lForm: TForm;
  lMap: TJSONObject;
  lResponse: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lMap := MapForm(lForm, False, True, 'geometry');
    try
      lButtonRef := ControlRefByName(lMap, 'ApplyButton');
      Assert.IsFalse(JsonHasValue(ControlByName(lMap, 'ApplyButton'), 'caption'),
        'Geometry map should not read caption text for every control.');
    finally
      lMap.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lButtonRef + '"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('control.info', JsonText(lResponse, 'cmd'));
      Assert.AreEqual('full', JsonText(lResponse, 'detail'));
      Assert.AreEqual('false', JsonText(lResponse, 'includeAccessibility'));

      lControl := JsonObjectValue(lResponse, 'control');
      Assert.AreEqual(lButtonRef, JsonText(lControl, 'ref'));
      Assert.AreEqual('ApplyButton', JsonText(lControl, 'name'));
      Assert.AreEqual('Apply', JsonText(lControl, 'caption'));
      Assert.AreEqual('', JsonText(lControl, 'accessibleName'));
      Assert.AreEqual('', JsonText(lControl, 'helpText'));
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ControlResolveReportsMdiChildHostContext;
var
  lButton: TButton;
  lChild: TForm;
  lControl: TJSONObject;
  lHost: TForm;
  lResponse: TJSONObject;
begin
  lHost := nil;
  Application.CreateForm(TForm, lHost);
  lHost.Name := 'MdiHostForm';
  lHost.FormStyle := fsMDIForm;
  lHost.Show;
  lChild := TForm.Create(Application);
  try
    lChild.Name := 'MdiChildForm';
    lChild.FormStyle := fsMDIChild;
    lButton := TButton.Create(lChild);
    lButton.Name := 'MdiApplyButton';
    lButton.Parent := lChild;
    lChild.Show;
    Application.ProcessMessages;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.resolve","target":{"formName":"MdiChildForm","controlName":"MdiApplyButton"},' +
      '"detail":"target"}'));
    try
      AssertOk(lResponse);
      lControl := JsonObjectValue(lResponse, 'control');
      Assert.AreEqual('true', JsonText(lControl, 'mdiChild'));
      Assert.AreEqual(UIntToStr(NativeUInt(lChild.Handle)), JsonText(lControl, 'formHandle'));
      Assert.AreEqual(UIntToStr(NativeUInt(lHost.Handle)), JsonText(lControl, 'rootHandle'));
    finally
      lResponse.Free;
    end;
  finally
    lChild.Free;
    lHost.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ControlResolveFindsNamedControlWithoutFullFormMap;
var
  lButton: TButton;
  lControl: TJSONObject;
  lEdit: TEdit;
  lForm: TForm;
  lRef: string;
  lResponse: TJSONObject;
  lSnapshotId: Integer;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  lForm.Show;
  Application.ProcessMessages;
  try
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.resolve","target":{"formName":"BridgeForm","controlName":"ApplyButton"},' +
      '"detail":"target"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('control.resolve', JsonText(lResponse, 'cmd'));
      Assert.AreEqual('snapshot', JsonText(lResponse, 'refModel'));
      Assert.AreEqual('true', JsonText(lResponse, 'snapshotReplaced'));
      Assert.IsFalse(JsonHasValue(lResponse, 'controls'), 'A narrow resolve must not serialize a full form map.');
      lSnapshotId := JsonInt(lResponse, 'snapshotId');
      Assert.IsTrue(lSnapshotId > 0);

      lControl := JsonObjectValue(lResponse, 'control');
      lRef := JsonText(lControl, 'ref');
      Assert.AreEqual(Format('@s%da0', [lSnapshotId]), lRef);
      Assert.AreEqual('ApplyButton', JsonText(lControl, 'name'));
      Assert.AreEqual('TButton', JsonText(lControl, 'className'));
      Assert.AreEqual('BridgeForm', JsonText(lControl, 'formName'));
      Assert.AreEqual(UIntToStr(NativeUInt(lForm.Handle)), JsonText(lControl, 'formHandle'));
      Assert.AreEqual(UIntToStr(NativeUInt(GetAncestor(lForm.Handle, GA_ROOT))), JsonText(lControl, 'rootHandle'));
      Assert.AreEqual(lForm.PixelsPerInch, JsonInt(lControl, 'pixelsPerInch'));
      Assert.AreEqual('screen-physical-pixels', JsonText(lControl, 'coordinateSpace'));
      Assert.AreEqual('true', JsonText(lControl, 'valid'));
      Assert.IsTrue(JsonHasValue(lControl, 'canFocus'));
      Assert.IsTrue(JsonHasValue(lControl, 'activeForm'));
      Assert.IsTrue(JsonHasValue(lControl, 'screenRect'));
      Assert.IsTrue(JsonHasValue(lControl, 'targetPoints'));
      Assert.IsFalse(JsonHasValue(lControl, 'caption'), 'Target detail must not read full control state.');
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.resolve","ref":"' + lRef + '","detail":"target"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('false', JsonText(lResponse, 'snapshotReplaced'));
      Assert.AreEqual(lSnapshotId, JsonInt(lResponse, 'snapshotId'));
      Assert.AreEqual(lRef, JsonText(JsonObjectValue(lResponse, 'control'), 'ref'));
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FocusRejectsDisabledAncestorBeforeMutation;
var
  lEdit: TEdit;
  lForm: TForm;
  lPanel: TPanel;
  lPriorActiveControl: TWinControl;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  lForm.Name := 'FocusContextForm';
  lForm.SetBounds(200, 150, 360, 200);
  lPanel := TPanel.Create(lForm);
  lPanel.Name := 'DisabledParent';
  lPanel.SetBounds(8, 8, 240, 80);
  lPanel.Parent := lForm;
  lEdit := TEdit.Create(lForm);
  lEdit.Name := 'BlockedEdit';
  lEdit.SetBounds(8, 8, 140, 24);
  lEdit.Parent := lPanel;
  lForm.Show;
  Application.ProcessMessages;
  lPanel.Enabled := False;
  lPriorActiveControl := lForm.ActiveControl;
  try
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.focus","target":{"formName":"FocusContextForm","controlName":"BlockedEdit"}}'));
      try
        AssertFailure(lResponse, 'control_disabled');
        Assert.IsTrue(lForm.ActiveControl = lPriorActiveControl);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FocusFailureReportsEffectiveVclContext;
var
  lAncestors: TJSONArray;
  lButton: TButton;
  lControl: TJSONObject;
  lEdit: TAgentBridgeFailingFocusEdit;
  lFailureRef: string;
  lForm: TForm;
  lRef: string;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'FocusFailureForm';
    lForm.SetBounds(200, 150, 360, 200);
    lButton := TButton.Create(lForm);
    lButton.Name := 'SafeFocusButton';
    lButton.Parent := lForm;
    lButton.TabOrder := 0;
    lEdit := TAgentBridgeFailingFocusEdit.Create(lForm);
    lEdit.Name := 'FailingFocusEdit';
    lEdit.Parent := lForm;
    lEdit.TabOrder := 1;
    lForm.Show;
    lForm.ActiveControl := lButton;
    Application.ProcessMessages;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.resolve","target":{"formName":"FocusFailureForm",' +
      '"controlName":"FailingFocusEdit"},"detail":"target"}'));
    try
      AssertOk(lResponse);
      lRef := JsonText(JsonObjectValue(lResponse, 'control'), 'ref');
    finally
      lResponse.Free;
    end;

    lEdit.FailFocus := True;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.focus","ref":"' + lRef + '"}'));
      try
        AssertFailure(lResponse, 'focus_failed');
        Assert.IsTrue(Pos('Expected bridge focus failure', JsonText(lResponse, 'message')) > 0);
        Assert.IsTrue(Pos('guarded OS click', JsonText(lResponse, 'recommendedFallback')) > 0);
        lControl := JsonObjectValue(lResponse, 'control');
        lFailureRef := JsonText(lControl, 'ref');
        Assert.IsTrue(lFailureRef <> lRef, 'Failure diagnostics must not resurrect the invalidated ref.');
        Assert.AreEqual('FailingFocusEdit', JsonText(lControl, 'name'));
        Assert.AreEqual('true', JsonText(lControl, 'visible'));
        Assert.AreEqual('true', JsonText(lControl, 'enabled'));
        Assert.AreEqual('true', JsonText(lControl, 'canFocus'));
        Assert.AreEqual(UIntToStr(NativeUInt(lEdit.Handle)), JsonText(lControl, 'handle'));
        Assert.AreEqual(UIntToStr(NativeUInt(GetAncestor(lForm.Handle, GA_ROOT))), JsonText(lControl, 'rootHandle'));
        lAncestors := JsonArrayValue(lResponse, 'ancestors');
        Assert.IsTrue(lAncestors.Count >= 1);
        Assert.AreEqual('FocusFailureForm', JsonText(TJSONObject(lAncestors.Items[0]), 'name'));
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.info","ref":"' + lRef + '"}'));
      try
        AssertFailure(lResponse, 'stale_ref');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.info","ref":"' + lFailureRef + '"}'));
      try
        AssertOk(lResponse);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
      lEdit.FailFocus := False;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ControlInfoReusesSnapshotRectangleForMappedControl;
var
  lButton: TButton;
  lButtonRef: string;
  lEdit: TEdit;
  lForm: TForm;
  lMap: TJSONObject;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lResponse: TJSONObject;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lMap := MapForm(lForm, False, True, 'geometry');
    try
      AssertOk(lMap);
      lButtonRef := ControlRefByName(lMap, 'ApplyButton');
    finally
      lMap.Free;
    end;

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lButtonRef + '"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('ApplyButton', JsonText(JsonObjectValue(lResponse, 'control'), 'name'));
    finally
      lResponse.Free;
    end;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.AgentBridgeScreenRectProbeCount,
      'control.info should reuse screen rectangles from the current form.map snapshot.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityAgentBridgeTests.ControlsInfoBatchesSnapshotRefsWithOneFocusProbe;
var
  lButton: TButton;
  lButtonRef: string;
  lControls: TJSONArray;
  lEdit: TEdit;
  lEditRef: string;
  lForm: TForm;
  lMap: TJSONObject;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lResponse: TJSONObject;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lMap := MapForm(lForm, False, True, 'geometry');
    try
      AssertOk(lMap);
      lEditRef := ControlRefByName(lMap, 'SearchEdit');
      lButtonRef := ControlRefByName(lMap, 'ApplyButton');
    finally
      lMap.Free;
    end;

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"controls.info","refs":["' + lEditRef + '","' + lButtonRef + '"]}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('controls.info', JsonText(lResponse, 'cmd'));
      Assert.AreEqual('full', JsonText(lResponse, 'detail'));
      Assert.AreEqual('false', JsonText(lResponse, 'includeAccessibility'));
      lControls := JsonArrayValue(lResponse, 'controls');
      Assert.AreEqual(2, lControls.Count);
      Assert.AreEqual('SearchEdit', JsonText(TJSONObject(lControls.Items[0]), 'name'));
      Assert.AreEqual('ApplyButton', JsonText(TJSONObject(lControls.Items[1]), 'name'));
      Assert.AreEqual('Apply', JsonText(TJSONObject(lControls.Items[1]), 'caption'));
    finally
      lResponse.Free;
    end;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(1, lMetrics.AgentBridgeFocusProbeCount,
      'controls.info should read the focused HWND once for the whole batch.');
    Assert.AreEqual(0, lMetrics.AgentBridgeScreenRectProbeCount,
      'controls.info should reuse screen rectangles from the current form.map snapshot.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityAgentBridgeTests.HitTestReturnsControlFromLastSnapshot;
var
  lButton: TButton;
  lEdit: TEdit;
  lEditRef: string;
  lForm: TForm;
  lHit: TJSONObject;
  lMap: TJSONObject;
  lPoint: TPoint;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lMap := MapForm(lForm);
    try
      AssertOk(lMap);
      lEditRef := ControlRefByName(lMap, 'SearchEdit');
    finally
      lMap.Free;
    end;

    lPoint := lEdit.ClientToScreen(Point(lEdit.Width div 2, lEdit.Height div 2));
    lHit := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      Format('{"cmd":"hitTest","x":%d,"y":%d}', [lPoint.X, lPoint.Y])));
    try
      AssertOk(lHit);
      Assert.AreEqual(lEditRef, JsonText(lHit, 'ref'));
      Assert.AreEqual('SearchEdit', JsonText(lHit, 'name'));
      Assert.AreEqual('TEdit', JsonText(lHit, 'className'));
    finally
      lHit.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.HitTestUsesSnapshotRectanglesForMappedControls;
var
  lButton: TButton;
  lEdit: TEdit;
  lForm: TForm;
  lHit: TJSONObject;
  lMap: TJSONObject;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lPoint: TPoint;
begin
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  BuildBridgeTestForm(lForm, lEdit, lButton);
  try
    lMap := MapForm(lForm, False, True, 'geometry');
    try
      AssertOk(lMap);
    finally
      lMap.Free;
    end;

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lPoint := lEdit.ClientToScreen(Point(lEdit.Width div 2, lEdit.Height div 2));
    lHit := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      Format('{"cmd":"hitTest","x":%d,"y":%d}', [lPoint.X, lPoint.Y])));
    try
      AssertOk(lHit);
      Assert.AreEqual('SearchEdit', JsonText(lHit, 'name'));
    finally
      lHit.Free;
    end;

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.AgentBridgeScreenRectProbeCount,
      'hitTest should reuse screen rectangles from the current form.map snapshot.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityAgentBridgeTests.HitTestSkipsSubtreesOutsideTheTargetPoint;
const
  cSmallDepth = 30;
  cLargeDepth = 600;
  cMaxTickGrowth = 6;
  cSampleCount = 3;
var
  lLargeTicks: Int64;
  lSmallTicks: Int64;
begin
  lSmallTicks := MeasureBestHitTestTicks(cSmallDepth, cSampleCount);
  lLargeTicks := MeasureBestHitTestTicks(cLargeDepth, cSampleCount);

  Assert.IsTrue(lLargeTicks <= lSmallTicks * cMaxTickGrowth,
    Format('hitTest should reject off-point child branches before descending. small=%d large=%d',
    [lSmallTicks, lLargeTicks]));
end;

procedure TAccessibilityAgentBridgeTests.DiagnosticsCommandsExposeProviderHotspotMetrics;
var
  lMetrics: TJSONObject;
  lResponse: TJSONObject;
begin
  TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  try
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"diagnostics.providerHotspots.enable"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('diagnostics.providerHotspots.enable', JsonText(lResponse, 'cmd'));
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"diagnostics.providerHotspots.reset"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('diagnostics.providerHotspots.reset', JsonText(lResponse, 'cmd'));
    finally
      lResponse.Free;
    end;

    TAccessibilityDiagnostics.RecordProviderBoundaryCall(pbcNavigate);
    TAccessibilityDiagnostics.RecordProviderBoundaryCall(pbcGetPropertyValue);
    TAccessibilityDiagnostics.RecordAgentBridgeChildClientOriginProbe;
    TAccessibilityDiagnostics.RecordAgentBridgeFocusProbe;
    TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
    TAccessibilityDiagnostics.RecordAgentBridgeScreenRectProbe;
    TAccessibilityDiagnostics.RecordManagerRetainedHookPassivation(7);
    TAccessibilityDiagnostics.RecordProviderRuntimeIdBlockCopy(3);
    TAccessibilityDiagnostics.RecordProviderRuntimeIdElementCopy(5);

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"diagnostics.providerHotspots"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('diagnostics.providerHotspots', JsonText(lResponse, 'cmd'));
      lMetrics := JsonObjectValue(lResponse, 'metrics');
      Assert.AreEqual('true', JsonText(lMetrics, 'enabled'));
      Assert.AreEqual(1, JsonInt(lMetrics, 'providerNavigateCount'));
      Assert.AreEqual(1, JsonInt(lMetrics, 'providerGetPropertyValueCount'));
      Assert.AreEqual(1, JsonInt(lMetrics, 'agentBridgeChildClientOriginProbeCount'));
      Assert.AreEqual(1, JsonInt(lMetrics, 'agentBridgeFocusProbeCount'));
      Assert.AreEqual(1, JsonInt(lMetrics, 'agentBridgeRttiPropertyLookupCount'));
      Assert.AreEqual(1, JsonInt(lMetrics, 'agentBridgeScreenRectProbeCount'));
      Assert.AreEqual(1, JsonInt(lMetrics, 'managerRetainedHookPassivateCount'));
      Assert.AreEqual(7, JsonInt(lMetrics, 'managerRetainedHookLinearScanCount'));
      Assert.AreEqual(1, JsonInt(lMetrics, 'providerRuntimeIdBlockCopyCount'));
      Assert.AreEqual(3, JsonInt(lMetrics, 'providerRuntimeIdBlockCopyElementCount'));
      Assert.AreEqual(5, JsonInt(lMetrics, 'providerRuntimeIdElementCopyCount'));
    finally
      lResponse.Free;
    end;
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
  end;
end;

procedure TAccessibilityAgentBridgeTests.KeyboardTabScalesWithTabStopCount;
const
  cControlCount = 400;
var
  lExpectedTabOrder: Integer;
  lForm: TForm;
  lMap: TJSONObject;
  lResponse: TJSONObject;
begin
  lForm := BuildTabOrderStressForm(cControlCount);
  try
    lForm.Show;
    Application.ProcessMessages;
    lMap := MapForm(lForm, False, True, 'geometry');
    try
      AssertOk(lMap);
    finally
      lMap.Free;
    end;

    if lForm.ActiveControl = nil then
    begin
      lExpectedTabOrder := 0;
    end else begin
      lExpectedTabOrder := (lForm.ActiveControl.TabOrder + 1) mod cControlCount;
    end;
    TAgentBridgeTabOrderProbeEdit.ResetTabOrderListCalls;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"keyboard.tab"}'));
      try
        AssertOk(lResponse);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;

    Assert.AreEqual(cControlCount, TAgentBridgeTabOrderProbeEdit.TabOrderListCalls,
      'keyboard.tab must traverse the flat tab-order list exactly once.');
    Assert.IsNotNull(lForm.ActiveControl);
    Assert.AreEqual(lExpectedTabOrder, Integer(lForm.ActiveControl.TabOrder),
      'keyboard.tab must focus the next control in VCL tab order.');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.QueuedInvokeReportsLifecycleFailureAndConsumption;
var
  lFailingButton: TAgentBridgeFailingClickButton;
  lFailedOperationId: string;
  lForm: TForm;
  lOperationId: string;
  lProbe: TAgentBridgeOperationProbe;
  lProbeButton: TButton;
  lResponse: TJSONObject;
  lStatus: string;
  lStopwatch: TStopwatch;
begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeQueuedOperationForm';
  lProbe := TAgentBridgeOperationProbe.Create;
  try
    lProbeButton := TButton.Create(lForm);
    lProbeButton.Name := 'QueuedButton';
    lProbeButton.OnClick := lProbe.Click;
    lProbeButton.Parent := lForm;

    lFailingButton := TAgentBridgeFailingClickButton.Create(lForm);
    lFailingButton.Name := 'FailingButton';
    lFailingButton.Parent := lForm;

    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.invoke","target":{"formName":"BridgeQueuedOperationForm",' +
        '"controlName":"QueuedButton"}}'));
      try
        AssertOk(lResponse);
        lOperationId := JsonText(lResponse, 'operationId');
        Assert.AreEqual('queued', JsonText(lResponse, 'status'));
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual(0, lProbe.Clicks, 'Queued invoke must not execute inline.');
      finally
        lResponse.Free;
      end;

      lProbe.OperationId := lOperationId;
      lStopwatch := TStopwatch.StartNew;
      while (lProbe.Clicks = 0) and (lStopwatch.ElapsedMilliseconds < 1000) do
      begin
        CheckSynchronize(10);
      end;
      Assert.AreEqual(1, lProbe.Clicks);
      Assert.AreEqual('running', lProbe.ObservedStatus,
        'The operation must expose running state while its VCL action executes.');

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationId + '","consume":true}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('succeeded', JsonText(lResponse, 'status'));
        Assert.AreEqual('true', JsonText(lResponse, 'terminal'));
        Assert.AreEqual('true', JsonText(lResponse, 'consumed'));
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationId + '"}'));
      try
        AssertFailure(lResponse, 'operation_not_found');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.invoke","target":{"formName":"BridgeQueuedOperationForm",' +
        '"controlName":"FailingButton"}}'));
      try
        AssertOk(lResponse);
        lFailedOperationId := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;

      lStopwatch := TStopwatch.StartNew;
      repeat
        CheckSynchronize(10);
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"operation.status","operationId":"' + lFailedOperationId + '","consume":false}'));
        try
          AssertOk(lResponse);
          lStatus := JsonText(lResponse, 'status');
        finally
          lResponse.Free;
        end;
      until (lStatus = 'failed') or (lStopwatch.ElapsedMilliseconds >= 1000);
      Assert.AreEqual('failed', lStatus, 'The failing queued invoke did not reach a terminal state.');
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lFailedOperationId + '","consume":true}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('failed', JsonText(lResponse, 'status'));
        Assert.AreEqual('invoke_failed', JsonText(lResponse, 'operationErrorCode'));
        Assert.IsTrue(Pos('Expected queued invoke failure', JsonText(lResponse, 'operationMessage')) > 0);
        Assert.AreEqual('true', JsonText(lResponse, 'consumed'));
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lProbe.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.QueuedInvokeCancelsDestroyedTargetsAndDisabledMutations;
var
  lButton: TButton;
  lClickRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lMap: TJSONObject;
  lOperationId: string;
  lRef: string;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeQueuedLifetimeForm';
  lClickRecorder := TAgentBridgeClickRecorder.Create;
  try
    lButton := TButton.Create(lForm);
    lButton.Name := 'MappedQueuedButton';
    lButton.OnClick := lClickRecorder.Click;
    lButton.Parent := lForm;
    lForm.Show;
    Application.ProcessMessages;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lMap := MapForm(lForm);
      try
        lRef := ControlRefByName(lMap, 'MappedQueuedButton');
      finally
        lMap.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.invoke","ref":"' + lRef + '"}'));
      try
        AssertOk(lResponse);
        lOperationId := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;

      lMap := MapForm(lForm);
      lMap.Free;
      lButton.Free;
      lButton := TButton.Create(lForm);
      lButton.Name := 'MappedQueuedButton';
      lButton.OnClick := lClickRecorder.Click;
      lButton.Parent := lForm;
      CheckSynchronize(10);

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationId + '"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('failed', JsonText(lResponse, 'status'));
        Assert.AreEqual('target_destroyed', JsonText(lResponse, 'operationErrorCode'));
        Assert.AreEqual(0, lClickRecorder.Clicks);
      finally
        lResponse.Free;
      end;

      lButton := TButton.Create(lForm);
      lButton.Name := 'DisabledQueuedButton';
      lButton.OnClick := lClickRecorder.Click;
      lButton.Parent := lForm;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.invoke","target":{"formName":"BridgeQueuedLifetimeForm",' +
        '"controlName":"DisabledQueuedButton"}}'));
      try
        AssertOk(lResponse);
        lOperationId := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;

      TAccessibilityAgentBridge.SetMutationEnabled(False);
      CheckSynchronize(10);
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationId + '"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('failed', JsonText(lResponse, 'status'));
        Assert.AreEqual('mutation_disabled', JsonText(lResponse, 'operationErrorCode'));
        Assert.AreEqual(0, lClickRecorder.Clicks);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lClickRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAgentBridgeOperationLifetimeProbe.Watch(aTarget: TComponent);
var
  lContext: TRttiContext;
  lField: TRttiField;
  lNotifies: TList<TComponent>;
  lObserver: TComponent;
begin
  // Attach a real TComponent release notification without adding a production test API.
  lContext := TRttiContext.Create;
  try
    lField := lContext.GetType(TComponent).GetField('FFreeNotifies');
    Assert.IsNotNull(lField, 'The RTL must expose component notification RTTI for this release probe.');
    lNotifies := lField.GetValue(aTarget).AsType<TList<TComponent>>;
    Assert.IsNotNull(lNotifies, 'The queued operation must observe its target.');
    for lObserver in lNotifies do
    begin
      if lObserver.ClassNameIs('TAgentBridgeOperation') then
      begin
        fOperation := lObserver;
        Break;
      end;
    end;
    Assert.IsNotNull(fOperation, 'The target must have a queued operation observer.');
    fOperation.FreeNotification(Self);
  finally
    lContext.Free;
  end;
end;

procedure TAgentBridgeOperationLifetimeProbe.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fOperation) then
  begin
    Inc(fReleased);
    fOperation := nil;
  end;
end;

procedure TAgentBridgeOperationLifetimeProbe.Click(aSender: TObject);
begin
  aSender.Free;
  TThread.ForceQueue(nil, RemoveTerminalOperation);
  CheckSynchronize;
  fReleasedInCallback := fReleased;
end;

procedure TAgentBridgeOperationLifetimeProbe.RemoveTerminalOperation;
const
  cMaxProbeSubmissions = 64;
var
  lResponse: TJSONObject;
  lStatusRequest: string;
begin
  lStatusRequest := '{"cmd":"operation.status","operationId":"' + fOperationId + '"';
  if fEvict then
  begin
    while Length(fReplacementIds) < cMaxProbeSubmissions do
    begin
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.invoke","target":{"formName":"BridgeLifetimeForm","controlName":"Replacement"}}'));
      try
        if JsonText(lResponse, 'ok') <> 'true' then
        begin
          fRemovedStatus := JsonText(lResponse, 'errorCode');
          Exit;
        end;
        fReplacementIds := fReplacementIds + [JsonText(lResponse, 'operationId')];
      finally
        lResponse.Free;
      end;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(lStatusRequest + ',"consume":false}'));
      try
        if JsonText(lResponse, 'ok') <> 'true' then
        begin
          fRemovedStatus := JsonText(lResponse, 'errorCode');
          Exit;
        end;
      finally
        lResponse.Free;
      end;
    end;
  end else begin
    fRemovedStatus := TAccessibilityAgentBridge.Execute(lStatusRequest + '}');
  end;
end;

procedure TAccessibilityAgentBridgeTests.QueuedInvokeRetainsOperationDuringReentrantRemoval(aEvict: Boolean);
var
  lButton: TButton;
  lForm: TForm;
  lMenuItem: TMenuItem;
  lOperationId: string;
  lProbe: TAgentBridgeOperationLifetimeProbe;
  lRequest: string;
  lResponse: TJSONObject;
  lTarget: TComponent;
begin
  lForm := TForm.Create(nil);
  lProbe := TAgentBridgeOperationLifetimeProbe.Create(nil);
  try
    lForm.Name := 'BridgeLifetimeForm';
    lButton := TButton.Create(lForm);
    lButton.Name := 'Replacement';
    lButton.Parent := lForm;
    if aEvict then
    begin
      lMenuItem := TMenuItem.Create(lForm);
      lMenuItem.Name := 'LifetimeTarget';
      lMenuItem.OnClick := lProbe.Click;
      lTarget := lMenuItem;
      lRequest := '{"cmd":"action.invoke","target":{"formName":"BridgeLifetimeForm","componentName":"LifetimeTarget"}}';
    end else begin
      lButton := TButton.Create(lForm);
      lButton.Name := 'LifetimeTarget';
      lButton.OnClick := lProbe.Click;
      lButton.Parent := lForm;
      lTarget := lButton;
      lRequest := '{"cmd":"control.invoke","target":{"formName":"BridgeLifetimeForm","controlName":"LifetimeTarget"}}';
    end;
    lProbe.fEvict := aEvict;
    lForm.Show;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(lRequest));
      try
        AssertOk(lResponse);
        lProbe.fOperationId := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;
      lProbe.Watch(lTarget);
      CheckSynchronize;

      if aEvict then
      begin
        Assert.AreEqual('operation_not_found', lProbe.fRemovedStatus, 'The nested submissions must evict the record.');
      end else begin
        lResponse := JsonObjectFrom(lProbe.fRemovedStatus);
        try
          AssertOk(lResponse);
          Assert.AreEqual('failed', JsonText(lResponse, 'status'));
          Assert.AreEqual('target_destroyed', JsonText(lResponse, 'operationErrorCode'));
          Assert.AreEqual('true', JsonText(lResponse, 'consumed'));
        finally
          lResponse.Free;
        end;
      end;
      Assert.AreEqual(0, lProbe.fReleasedInCallback, 'Operation released before its VCL callback returned.');
      Assert.AreEqual(1, lProbe.fReleased, 'Dispatcher must release the operation after its VCL callback returns.');
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lProbe.fOperationId + '"}'));
      try
        Assert.AreEqual('operation_not_found', JsonText(lResponse, 'errorCode'));
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
      for lOperationId in lProbe.fReplacementIds do
      begin
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"operation.status","operationId":"' + lOperationId + '"}'));
        lResponse.Free;
      end;
    end;
  finally
    lProbe.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.QueuedInvokePreservesTargetDestructionWhenCallbackRaises;
var
  lButton: TAgentBridgeDestroyingClickButton;
  lForm: TForm;
  lId: string;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  try
    lForm.Name := 'BridgeDestructionForm';
    lButton := TAgentBridgeDestroyingClickButton.Create(lForm);
    lButton.Name := 'DestroyingTarget';
    lButton.Parent := lForm;
    lForm.Show;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.invoke","target":{"formName":"BridgeDestructionForm","controlName":"DestroyingTarget"}}'));
      try
        AssertOk(lResponse);
        lId := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;
      CheckSynchronize;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lId + '"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('failed', JsonText(lResponse, 'status'));
        Assert.AreEqual('target_destroyed', JsonText(lResponse, 'operationErrorCode'));
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.QueuedInvokeBoundsRegistryAndPreservesOtherCallbacks;
const
  cOperationCount = 33;
var
  i: Integer;
  lButton: TButton;
  lClickRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lOperationIds: array[0..Pred(cOperationCount)] of string;
  lQueuedProbe: TAgentBridgeQueuedProbe;
  lResponse: TJSONObject;
  lStopwatch: TStopwatch;

  procedure AssertStatusFailure(const aJson: string; const aErrorCode: string);
  var
    lStatusResponse: TJSONObject;
  begin
    lStatusResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(aJson));
    try
      Assert.AreEqual('false', JsonText(lStatusResponse, 'ok'), aJson);
      Assert.AreEqual(aErrorCode, JsonText(lStatusResponse, 'errorCode'), aJson);
    finally
      lStatusResponse.Free;
    end;
  end;

begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeQueuedRegistryForm';
  lClickRecorder := TAgentBridgeClickRecorder.Create;
  lQueuedProbe := TAgentBridgeQueuedProbe.Create;
  try
    lButton := TButton.Create(lForm);
    lButton.Name := 'QueuedRegistryButton';
    lButton.OnClick := lClickRecorder.Click;
    lButton.Parent := lForm;
    lForm.Show;
    Application.ProcessMessages;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      TThread.ForceQueue(nil, lQueuedProbe.Run);
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.invoke","target":{"formName":"BridgeQueuedRegistryForm",' +
        '"controlName":"QueuedRegistryButton"}}'));
      try
        AssertOk(lResponse);
        lOperationIds[0] := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;
      TAccessibilityAgentBridge.SetMutationEnabled(False);
      CheckSynchronize(10);
      Assert.AreEqual(1, lQueuedProbe.Calls,
        'Disabling bridge mutations must not remove unrelated queued callbacks.');
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationIds[0] + '"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('mutation_disabled', JsonText(lResponse, 'operationErrorCode'));
      finally
        lResponse.Free;
      end;

      AssertStatusFailure('{"cmd":"operation.status"}', 'invalid_request');
      AssertStatusFailure('{"cmd":"operation.status","operationId":1}', 'invalid_request');
      AssertStatusFailure('{"cmd":"operation.status","operationId":""}', 'invalid_request');
      AssertStatusFailure(
        '{"cmd":"operation.status","operationId":"missing","consume":"yes"}', 'invalid_request');

      TAccessibilityAgentBridge.SetMutationEnabled(True);
      for i := 0 to Pred(cOperationCount) do
      begin
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"control.invoke","target":{"formName":"BridgeQueuedRegistryForm",' +
          '"controlName":"QueuedRegistryButton"}}'));
        try
          AssertOk(lResponse);
          lOperationIds[i] := JsonText(lResponse, 'operationId');
        finally
          lResponse.Free;
        end;
        CheckSynchronize(10);
      end;

      lStopwatch := TStopwatch.StartNew;
      while (lClickRecorder.Clicks < cOperationCount) and (lStopwatch.ElapsedMilliseconds < 1000) do
      begin
        CheckSynchronize(10);
      end;
      Assert.AreEqual(cOperationCount, lClickRecorder.Clicks);

      AssertStatusFailure(
        '{"cmd":"operation.status","operationId":"' + lOperationIds[0] + '"}', 'operation_not_found');
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationIds[Pred(cOperationCount)] +
        '","consume":false}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('succeeded', JsonText(lResponse, 'status'));
        Assert.AreEqual('false', JsonText(lResponse, 'consumed'));
      finally
        lResponse.Free;
      end;

      for i := 1 to Pred(cOperationCount) do
      begin
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"operation.status","operationId":"' + lOperationIds[i] + '"}'));
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lQueuedProbe.Free;
    lClickRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundInvokeRechecksControlEligibility(
  const aChange, aErrorCode: string);
var
  lButton: TButton;
  lForm: TForm;
  lOperationId: string;
  lPanel: TPanel;
  lRecorder: TAgentBridgeClickRecorder;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  lRecorder := TAgentBridgeClickRecorder.Create;
  try
    lForm.Name := 'BridgeEligibilityForm';
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lButton := TButton.Create(lForm);
    lButton.Name := 'EligibilityTarget';
    lButton.Parent := lPanel;
    lButton.OnClick := lRecorder.Click;
    lForm.Show;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.invoke","target":{"formName":"BridgeEligibilityForm","controlName":"EligibilityTarget"}}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('queued', JsonText(lResponse, 'status'));
        lOperationId := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;

      if aChange = 'disabled' then
      begin
        lButton.Enabled := False;
      end else if aChange = 'hidden' then
      begin
        lPanel.Hide;
      end else begin
        lButton.Parent := nil;
      end;
      CheckSynchronize;

      Assert.AreEqual(0, lRecorder.Clicks, 'An ineligible target must not be clicked.');
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationId + '"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('failed', JsonText(lResponse, 'status'));
        Assert.AreEqual('true', JsonText(lResponse, 'terminal'));
        Assert.AreEqual(aErrorCode, JsonText(lResponse, 'operationErrorCode'));
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundInvokeSupportsVclAndActionControls;
var
  lAction: TAction;
  lActionRecorder: TAgentBridgeClickRecorder;
  lButton: TButton;
  lButtonRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lPanel: TPanel;
  lSpeedButton: TSpeedButton;
  lSpeedButtonRecorder: TAgentBridgeClickRecorder;

  procedure InvokeAndWait(const aControlName: string; aRecorder: TAgentBridgeClickRecorder;
    aExpectedClicks: Integer);
  var
    lOperationId: string;
    lResponse: TJSONObject;
    lStatus: string;
    lStopwatch: TStopwatch;
  begin
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.invoke","target":{"formName":"BridgeBackgroundActionForm",' +
      '"controlName":"' + aControlName + '"}}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
      Assert.AreEqual('queued-vcl-event-invocation', JsonText(lResponse, 'mutationSemantics'));
      Assert.AreEqual('false', JsonText(lResponse, 'humanEquivalent'));
      Assert.AreEqual('false', JsonText(lResponse, 'userInputEventsGenerated'));
      Assert.AreEqual('false', JsonText(lResponse, 'mayBlockSynchronously'));
      Assert.AreEqual(Pred(aExpectedClicks), aRecorder.Clicks, 'Queued invoke must not execute inline.');
      lOperationId := JsonText(lResponse, 'operationId');
    finally
      lResponse.Free;
    end;

    lStatus := 'queued';
    lStopwatch := TStopwatch.StartNew;
    repeat
      CheckSynchronize(10);
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationId + '","consume":false}'));
      try
        AssertOk(lResponse);
        lStatus := JsonText(lResponse, 'status');
      finally
        lResponse.Free;
      end;
    until (lStatus = 'succeeded') or (lStatus = 'failed') or (lStopwatch.ElapsedMilliseconds >= 1000);
    Assert.AreEqual('succeeded', lStatus);
    Assert.AreEqual(aExpectedClicks, aRecorder.Clicks);

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"operation.status","operationId":"' + lOperationId + '"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('succeeded', JsonText(lResponse, 'status'));
      Assert.AreEqual('true', JsonText(lResponse, 'consumed'));
    finally
      lResponse.Free;
    end;
  end;

begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeBackgroundActionForm';
  lButtonRecorder := TAgentBridgeClickRecorder.Create;
  lSpeedButtonRecorder := TAgentBridgeClickRecorder.Create;
  lActionRecorder := TAgentBridgeClickRecorder.Create;
  try
    lButton := TButton.Create(lForm);
    lButton.Name := 'InvokeButton';
    lButton.OnClick := lButtonRecorder.Click;
    lButton.Parent := lForm;

    lSpeedButton := TSpeedButton.Create(lForm);
    lSpeedButton.Name := 'InvokeSpeedButton';
    lSpeedButton.OnClick := lSpeedButtonRecorder.Click;
    lSpeedButton.Parent := lForm;

    lAction := TAction.Create(lForm);
    lAction.OnExecute := lActionRecorder.Click;
    lPanel := TPanel.Create(lForm);
    lPanel.Name := 'ActionPanel';
    lPanel.Action := lAction;
    lPanel.Parent := lForm;

    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      InvokeAndWait('InvokeButton', lButtonRecorder, 1);
      InvokeAndWait('InvokeSpeedButton', lSpeedButtonRecorder, 1);
      InvokeAndWait('ActionPanel', lActionRecorder, 1);
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lActionRecorder.Free;
    lSpeedButtonRecorder.Free;
    lButtonRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundActionInvokeRunsNamedFormAction;
var
  lAction: TAction;
  lActionRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lOperationId: string;
  lResponse: TJSONObject;
  lStatus: string;
  lStopwatch: TStopwatch;
begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeNamedActionForm';
  lActionRecorder := TAgentBridgeClickRecorder.Create;
  try
    lAction := TAction.Create(lForm);
    lAction.Name := 'SaveAction';
    lAction.OnExecute := lActionRecorder.Click;
    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"action.invoke","target":{"formName":"BridgeNamedActionForm",' +
        '"componentName":"SaveAction"}}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual('queued-vcl-action-invocation', JsonText(lResponse, 'mutationSemantics'));
        Assert.AreEqual('false', JsonText(lResponse, 'mayBlockSynchronously'));
        Assert.AreEqual(0, lActionRecorder.Clicks, 'Queued action invocation must not execute inline.');
        lOperationId := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;

      lStatus := 'queued';
      lStopwatch := TStopwatch.StartNew;
      repeat
        CheckSynchronize(10);
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"operation.status","operationId":"' + lOperationId + '","consume":false}'));
        try
          AssertOk(lResponse);
          lStatus := JsonText(lResponse, 'status');
        finally
          lResponse.Free;
        end;
      until (lStatus = 'succeeded') or (lStatus = 'failed') or (lStopwatch.ElapsedMilliseconds >= 1000);
      Assert.AreEqual('succeeded', lStatus);
      Assert.AreEqual(1, lActionRecorder.Clicks);

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationId + '"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('true', JsonText(lResponse, 'consumed'));
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lActionRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundActionInvokeRunsNamedMenuItem;
var
  lClickRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lMenuItem: TMenuItem;
  lOperationId: string;
  lResponse: TJSONObject;
  lStatus: string;
  lStopwatch: TStopwatch;
begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeNamedMenuForm';
  lClickRecorder := TAgentBridgeClickRecorder.Create;
  try
    lMenuItem := TMenuItem.Create(lForm);
    lMenuItem.Name := 'RefreshMenuItem';
    lMenuItem.OnClick := lClickRecorder.Click;
    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"action.invoke","target":{"formName":"BridgeNamedMenuForm",' +
        '"componentName":"RefreshMenuItem"}}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(0, lClickRecorder.Clicks, 'Queued menu invocation must not execute inline.');
        lOperationId := JsonText(lResponse, 'operationId');
      finally
        lResponse.Free;
      end;

      lStatus := 'queued';
      lStopwatch := TStopwatch.StartNew;
      repeat
        CheckSynchronize(10);
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"operation.status","operationId":"' + lOperationId + '","consume":false}'));
        try
          AssertOk(lResponse);
          lStatus := JsonText(lResponse, 'status');
        finally
          lResponse.Free;
        end;
      until (lStatus = 'succeeded') or (lStatus = 'failed') or (lStopwatch.ElapsedMilliseconds >= 1000);
      Assert.AreEqual('succeeded', lStatus);
      Assert.AreEqual(1, lClickRecorder.Clicks);
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lClickRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundActionInvokeSupportsHandleAndDataModuleOwners;
var
  lDataAction: TAction;
  lDataModule: TDataModule;
  lDataRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lFormAction: TAction;
  lFormRecorder: TAgentBridgeClickRecorder;

  procedure InvokeAndWait(const aTargetJson: string; aRecorder: TAgentBridgeClickRecorder);
  var
    lOperationId: string;
    lResponse: TJSONObject;
    lStatus: string;
    lStopwatch: TStopwatch;
  begin
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"action.invoke","target":' + aTargetJson + '}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual(0, aRecorder.Clicks, 'Queued action invocation must not execute inline.');
      lOperationId := JsonText(lResponse, 'operationId');
    finally
      lResponse.Free;
    end;

    lStatus := 'queued';
    lStopwatch := TStopwatch.StartNew;
    repeat
      CheckSynchronize(10);
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"operation.status","operationId":"' + lOperationId + '"}'));
      try
        AssertOk(lResponse);
        lStatus := JsonText(lResponse, 'status');
      finally
        lResponse.Free;
      end;
    until (lStatus = 'succeeded') or (lStatus = 'failed') or (lStopwatch.ElapsedMilliseconds >= 1000);
    Assert.AreEqual('succeeded', lStatus);
    Assert.AreEqual(1, aRecorder.Clicks);
  end;

begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeHandleActionForm';
  lDataModule := TDataModule.Create(nil);
  lDataModule.Name := 'BridgeActionDataModule';
  lFormRecorder := TAgentBridgeClickRecorder.Create;
  lDataRecorder := TAgentBridgeClickRecorder.Create;
  try
    lFormAction := TAction.Create(lForm);
    lFormAction.Name := 'HandleAction';
    lFormAction.OnExecute := lFormRecorder.Click;
    lDataAction := TAction.Create(lDataModule);
    lDataAction.Name := 'DataAction';
    lDataAction.OnExecute := lDataRecorder.Click;
    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      InvokeAndWait('{"formHandle":' + UIntToStr(NativeUInt(lForm.Handle)) +
        ',"componentName":"HandleAction"}', lFormRecorder);
      InvokeAndWait('{"dataModuleName":"BridgeActionDataModule","componentName":"DataAction"}', lDataRecorder);
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lDataRecorder.Free;
    lFormRecorder.Free;
    lDataModule.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundActionInvokeRejectsQuotedFormHandle;
var
  lAction: TAction;
  lForm: TForm;
  lRecorder: TAgentBridgeClickRecorder;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  lRecorder := TAgentBridgeClickRecorder.Create;
  try
    lAction := TAction.Create(lForm);
    lAction.Name := 'HandleAction';
    lAction.OnExecute := lRecorder.Click;
    lForm.Show;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"action.invoke","target":{"componentName":"HandleAction","formHandle":"' +
        UIntToStr(NativeUInt(lForm.Handle)) + '"}}'));
      try
        CheckSynchronize;
        AssertFailure(lResponse, 'invalid_request');
        Assert.AreEqual(0, lRecorder.Clicks);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.MutationFormHandleLookupLeavesUnrelatedFormUnallocated;
var
  lButton: TButton;
  lForm: TForm;
  lNonFormHandle: string;
  lResponse: TJSONObject;
  lUnrelatedForm: TForm;
begin
  lForm := TForm.Create(nil);
  try
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lNonFormHandle := UIntToStr(NativeUInt(lButton.Handle));
    lUnrelatedForm := TForm.Create(nil);
    try
      Assert.IsFalse(lUnrelatedForm.HandleAllocated, 'The unrelated form must begin without a window.');
      TAccessibilityAgentBridge.SetMutationEnabled(True);
      try
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"control.invoke","target":{"controlName":"Target","formHandle":' + lNonFormHandle + '}}'));
        try
          AssertFailure(lResponse, 'form_not_found');
          Assert.IsFalse(lUnrelatedForm.HandleAllocated, 'Control lookup must not allocate other HWNDs.');
        finally
          lResponse.Free;
        end;
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"action.invoke","target":{"componentName":"Target","formHandle":' + lNonFormHandle + '}}'));
        try
          AssertFailure(lResponse, 'form_not_found');
          Assert.IsFalse(lUnrelatedForm.HandleAllocated, 'Action lookup must not allocate other HWNDs.');
        finally
          lResponse.Free;
        end;
      finally
        TAccessibilityAgentBridge.SetMutationEnabled(False);
      end;
    finally
      lUnrelatedForm.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundActionInvokeReportsCapability;
var
  lCapabilities: TJSONArray;
  lResponse: TJSONObject;
begin
  lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"hello"}'));
  try
    AssertOk(lResponse);
    lCapabilities := JsonArrayValue(lResponse, 'capabilities');
    Assert.IsTrue(lCapabilities.ToJSON.Contains('"action-invoke"'), lResponse.ToJSON);
  finally
    lResponse.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundActionInvokeRevalidatesQueuedTargets;
var
  lAction: TAction;
  lClickRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lMenuItem: TMenuItem;
  lOperationId: string;
  lResponse: TJSONObject;

  function QueueTarget(const aComponentName: string): string;
  var
    lQueueResponse: TJSONObject;
  begin
    lQueueResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"action.invoke","target":{"formName":"BridgeQueuedActionForm",' +
      '"componentName":"' + aComponentName + '"}}'));
    try
      AssertOk(lQueueResponse);
      Result := JsonText(lQueueResponse, 'operationId');
    finally
      lQueueResponse.Free;
    end;
  end;

  procedure AssertFailed(const aOperationId: string; const aErrorCode: string);
  begin
    CheckSynchronize(10);
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"operation.status","operationId":"' + aOperationId + '"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('failed', JsonText(lResponse, 'status'));
      Assert.AreEqual(aErrorCode, JsonText(lResponse, 'operationErrorCode'));
    finally
      lResponse.Free;
    end;
  end;

begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeQueuedActionForm';
  lClickRecorder := TAgentBridgeClickRecorder.Create;
  try
    lAction := TAction.Create(lForm);
    lAction.Name := 'QueuedAction';
    lAction.OnExecute := lClickRecorder.Click;
    lMenuItem := TMenuItem.Create(lForm);
    lMenuItem.Name := 'QueuedMenuItem';
    lMenuItem.OnClick := lClickRecorder.Click;
    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lOperationId := QueueTarget('QueuedAction');
      lAction.Enabled := False;
      AssertFailed(lOperationId, 'action_not_actionable');
      Assert.AreEqual(0, lClickRecorder.Clicks);

      lOperationId := QueueTarget('QueuedMenuItem');
      lMenuItem.Visible := False;
      AssertFailed(lOperationId, 'action_not_actionable');
      Assert.AreEqual(0, lClickRecorder.Clicks);

      lAction.Enabled := True;
      lOperationId := QueueTarget('QueuedAction');
      lAction.Free;
      AssertFailed(lOperationId, 'target_destroyed');
      Assert.AreEqual(0, lClickRecorder.Clicks);
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lClickRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundActionInvokeRejectsInvalidTargets;
var
  lAction: TAction;
  lBranch: TComponent;
  lButton: TButton;
  lDuplicateAction: TAction;
  lForm: TForm;
  lMenuItem: TMenuItem;
  lResponse: TJSONObject;

  procedure AssertRequestFailure(const aRequestJson: string; const aErrorCode: string);
  begin
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(aRequestJson));
    try
      AssertFailure(lResponse, aErrorCode);
    finally
      lResponse.Free;
    end;
  end;

begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeActionValidationForm';
  try
    lAction := TAction.Create(lForm);
    lAction.Name := 'DisabledAction';
    lAction.Enabled := False;
    lDuplicateAction := TAction.Create(lForm);
    lDuplicateAction.Name := 'HiddenAction';
    lDuplicateAction.Visible := False;
    lButton := TButton.Create(lForm);
    lButton.Name := 'UnsupportedButton';
    lButton.Parent := lForm;
    lMenuItem := TMenuItem.Create(lForm);
    lMenuItem.Name := 'EmptyMenuItem';
    lBranch := TComponent.Create(lForm);
    lBranch.Name := 'FirstActionBranch';
    lDuplicateAction := TAction.Create(lBranch);
    lDuplicateAction.Name := 'DuplicateAction';
    lBranch := TComponent.Create(lForm);
    lBranch.Name := 'SecondActionBranch';
    lDuplicateAction := TAction.Create(lBranch);
    lDuplicateAction.Name := 'DuplicateAction';
    lForm.Show;
    Application.ProcessMessages;

    TAccessibilityAgentBridge.SetMutationEnabled(False);
    AssertRequestFailure(
      '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
      '"componentName":"DisabledAction"}}', 'mutation_disabled');
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      AssertRequestFailure('{"cmd":"action.invoke","target":{"componentName":"DisabledAction"}}',
        'invalid_request');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
        '"dataModuleName":"Unknown","componentName":"DisabledAction"}}', 'invalid_request');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
        '"componentName":"DisabledAction","controlName":"UnsupportedButton"}}', 'invalid_request');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":1,"componentName":"DisabledAction"}}',
        'invalid_request');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formHandle":0,"componentName":"DisabledAction"}}',
        'invalid_request');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"dataModuleName":"Unknown",' +
        '"componentName":"DisabledAction"}}', 'data_module_not_found');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
        '"componentName":"MissingAction"}}', 'component_not_found');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
        '"componentName":"DisabledAction"}}', 'action_not_actionable');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
        '"componentName":"HiddenAction"}}', 'action_not_actionable');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
        '"componentName":"UnsupportedButton"}}', 'unsupported_component');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
        '"componentName":"EmptyMenuItem"}}', 'unsupported_component');
      AssertRequestFailure(
        '{"cmd":"action.invoke","target":{"formName":"BridgeActionValidationForm",' +
        '"componentName":"DuplicateAction"}}', 'ambiguous_component');
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.SetCheckedUsesDeterministicVclEvents;
var
  lCheckBox: TCheckBox;
  lCheckRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lRadioButton: TRadioButton;
  lRadioRecorder: TAgentBridgeClickRecorder;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeCheckedActionForm';
  lCheckRecorder := TAgentBridgeClickRecorder.Create;
  lRadioRecorder := TAgentBridgeClickRecorder.Create;
  try
    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Name := 'OptionsCheckBox';
    lCheckBox.State := cbGrayed;
    lCheckBox.OnClick := lCheckRecorder.Click;
    lCheckBox.Parent := lForm;

    lRadioButton := TRadioButton.Create(lForm);
    lRadioButton.Name := 'ModeRadioButton';
    lRadioButton.Checked := True;
    lRadioButton.OnClick := lRadioRecorder.Click;
    lRadioButton.Parent := lForm;

    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeCheckedActionForm",' +
        '"controlName":"OptionsCheckBox"},"checked":false}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual('vcl-checked-state', JsonText(lResponse, 'mutationSemantics'));
        Assert.AreEqual(cbUnchecked, lCheckBox.State);
        Assert.AreEqual(1, lCheckRecorder.Clicks);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeCheckedActionForm",' +
        '"controlName":"OptionsCheckBox"},"checked":false}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(1, lCheckRecorder.Clicks, 'An idempotent checkbox request must not fire OnClick.');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeCheckedActionForm",' +
        '"controlName":"OptionsCheckBox"},"checked":true}'));
      try
        AssertOk(lResponse);
        Assert.IsTrue(lCheckBox.Checked);
        Assert.AreEqual(2, lCheckRecorder.Clicks);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeCheckedActionForm",' +
        '"controlName":"ModeRadioButton"},"checked":false}'));
      try
        AssertOk(lResponse);
        Assert.IsFalse(lRadioButton.Checked);
        Assert.AreEqual(1, lRadioRecorder.Clicks);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeCheckedActionForm",' +
        '"controlName":"ModeRadioButton"},"checked":false}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(1, lRadioRecorder.Clicks, 'An idempotent radio request must not fire OnClick.');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeCheckedActionForm",' +
        '"controlName":"ModeRadioButton"},"checked":true}'));
      try
        AssertOk(lResponse);
        Assert.IsTrue(lRadioButton.Checked);
        Assert.AreEqual(2, lRadioRecorder.Clicks);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lRadioRecorder.Free;
    lCheckRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.SelectUsesStockVclNotificationOncePerChange;
var
  lComboBox: TComboBox;
  lComboClickRecorder: TAgentBridgeClickRecorder;
  lComboRecorder: TAgentBridgeClickRecorder;
  lForm: TForm;
  lListBox: TListBox;
  lListRecorder: TAgentBridgeClickRecorder;
  lResponse: TJSONObject;
begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeSelectionActionForm';
  lListRecorder := TAgentBridgeClickRecorder.Create;
  lComboClickRecorder := TAgentBridgeClickRecorder.Create;
  lComboRecorder := TAgentBridgeClickRecorder.Create;
  try
    lListBox := TListBox.Create(lForm);
    lListBox.Name := 'OptionsListBox';
    lListBox.Parent := lForm;
    lListBox.Items.Add('One');
    lListBox.Items.Add('Two');
    lListBox.Items.Add('Three');
    lListBox.ItemIndex := 0;
    lListBox.OnClick := lListRecorder.Click;

    lComboBox := TComboBox.Create(lForm);
    lComboBox.Name := 'OptionsComboBox';
    lComboBox.Parent := lForm;
    lComboBox.Items.Assign(lListBox.Items);
    lComboBox.ItemIndex := 0;
    lComboBox.OnClick := lComboClickRecorder.Click;
    lComboBox.OnSelect := lComboRecorder.Click;

    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.select","target":{"formName":"BridgeSelectionActionForm",' +
        '"controlName":"OptionsListBox"},"index":1}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual('vcl-selection-notification', JsonText(lResponse, 'mutationSemantics'));
        Assert.AreEqual(1, lListBox.ItemIndex);
        Assert.AreEqual(1, lListRecorder.Clicks);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.select","target":{"formName":"BridgeSelectionActionForm",' +
        '"controlName":"OptionsListBox"},"index":1}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(1, lListRecorder.Clicks, 'An idempotent list selection must not fire OnClick.');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.select","target":{"formName":"BridgeSelectionActionForm",' +
        '"controlName":"OptionsListBox"},"text":"Three"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(2, lListBox.ItemIndex);
        Assert.AreEqual(2, lListRecorder.Clicks);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.select","target":{"formName":"BridgeSelectionActionForm",' +
        '"controlName":"OptionsComboBox"},"text":"Two"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(1, lComboBox.ItemIndex);
        Assert.AreEqual(1, lComboClickRecorder.Clicks);
        Assert.AreEqual(1, lComboRecorder.Clicks);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.select","target":{"formName":"BridgeSelectionActionForm",' +
        '"controlName":"OptionsComboBox"},"text":"Two"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(1, lComboClickRecorder.Clicks, 'An idempotent combo selection must not fire OnClick.');
        Assert.AreEqual(1, lComboRecorder.Clicks, 'An idempotent combo selection must not fire OnSelect.');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.select","target":{"formName":"BridgeSelectionActionForm",' +
        '"controlName":"OptionsComboBox"},"index":2}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(2, lComboBox.ItemIndex);
        Assert.AreEqual(2, lComboClickRecorder.Clicks);
        Assert.AreEqual(2, lComboRecorder.Clicks);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lComboRecorder.Free;
    lComboClickRecorder.Free;
    lListRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.MultiSelectReplacesExactSetAndNotifiesOnce;
var
  lForm: TForm;
  lListBox: TListBox;
  lListRecorder: TAgentBridgeClickRecorder;
  lResponse: TJSONObject;

  procedure Select(const aSelectorJson: string);
  begin
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.select","target":{"formName":"BridgeMultiSelectForm",' +
      '"controlName":"OptionsListBox"},' + aSelectorJson + '}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('vcl-selection-notification', JsonText(lResponse, 'mutationSemantics'));
    finally
      lResponse.Free;
    end;
  end;

  procedure AssertSelection(aFirst: Boolean; aSecond: Boolean; aThird: Boolean; aFourth: Boolean);
  begin
    Assert.AreEqual(aFirst, lListBox.Selected[0], 'Unexpected selection at index 0.');
    Assert.AreEqual(aSecond, lListBox.Selected[1], 'Unexpected selection at index 1.');
    Assert.AreEqual(aThird, lListBox.Selected[2], 'Unexpected selection at index 2.');
    Assert.AreEqual(aFourth, lListBox.Selected[3], 'Unexpected selection at index 3.');
  end;

begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeMultiSelectForm';
  lListRecorder := TAgentBridgeClickRecorder.Create;
  try
    lListBox := TListBox.Create(lForm);
    lListBox.Name := 'OptionsListBox';
    lListBox.MultiSelect := True;
    lListBox.Parent := lForm;
    lListBox.Items.Add('Alpha');
    lListBox.Items.Add('Beta');
    lListBox.Items.Add('Gamma');
    lListBox.Items.Add('Delta');
    lForm.Show;
    Application.ProcessMessages;
    lListBox.Selected[0] := True;
    lListBox.Selected[2] := True;
    lListBox.OnClick := lListRecorder.Click;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      Select('"indices":[1,3]');
      AssertSelection(False, True, False, True);
      Assert.AreEqual(1, lListRecorder.Clicks);

      Select('"indices":[1,3]');
      AssertSelection(False, True, False, True);
      Assert.AreEqual(1, lListRecorder.Clicks, 'An idempotent exact-set request must not fire OnClick.');

      Select('"texts":["Alpha","Gamma"]');
      AssertSelection(True, False, True, False);
      Assert.AreEqual(2, lListRecorder.Clicks);

      Select('"indices":[]');
      AssertSelection(False, False, False, False);
      Assert.AreEqual(3, lListRecorder.Clicks);

      Select('"indices":[]');
      Assert.AreEqual(3, lListRecorder.Clicks, 'Clearing an empty selection must not fire OnClick.');
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lListRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.MultiSelectRejectsInvalidRequestsWithoutMutation;
var
  lForm: TForm;
  lListBox: TListBox;
  lListRecorder: TAgentBridgeClickRecorder;
  lSingleListBox: TListBox;
  lResponse: TJSONObject;

  procedure AssertSelectionFailure(const aControlName: string; const aSelectorJson: string;
    const aErrorCode: string);
  begin
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.select","target":{"formName":"BridgeMultiSelectErrorForm",' +
      '"controlName":"' + aControlName + '"},' + aSelectorJson + '}'));
    try
      Assert.AreEqual('false', JsonText(lResponse, 'ok'), aSelectorJson + ': ' + lResponse.ToJSON);
      Assert.AreEqual(aErrorCode, JsonText(lResponse, 'errorCode'), aSelectorJson);
      Assert.AreEqual(2, JsonInt(lResponse, 'protocolVersion'), aSelectorJson);
    finally
      lResponse.Free;
    end;
  end;

begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeMultiSelectErrorForm';
  lListRecorder := TAgentBridgeClickRecorder.Create;
  try
    lListBox := TListBox.Create(lForm);
    lListBox.Name := 'MultiListBox';
    lListBox.MultiSelect := True;
    lListBox.Parent := lForm;
    lListBox.Items.Add('Alpha');
    lListBox.Items.Add('Beta');
    lListBox.Items.Add('Alpha');
    lListBox.Items.Add('Gamma');
    lSingleListBox := TListBox.Create(lForm);
    lSingleListBox.Name := 'SingleListBox';
    lSingleListBox.Parent := lForm;
    lSingleListBox.Items.Assign(lListBox.Items);
    lForm.Show;
    Application.ProcessMessages;
    lListBox.Selected[1] := True;
    lListBox.Selected[3] := True;
    lListBox.OnClick := lListRecorder.Click;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      AssertSelectionFailure('MultiListBox', '"indices":[1,"3"]', 'invalid_request');
      AssertSelectionFailure('MultiListBox', '"indices":[1,3.0]', 'invalid_request');
      AssertSelectionFailure('MultiListBox', '"indices":[1,4]', 'index_out_of_bounds');
      AssertSelectionFailure('MultiListBox', '"indices":[-1]', 'index_out_of_bounds');
      AssertSelectionFailure('MultiListBox', '"texts":["Beta",1]', 'invalid_request');
      AssertSelectionFailure('MultiListBox', '"texts":["Missing"]', 'item_not_found');
      AssertSelectionFailure('MultiListBox', '"texts":["Alpha"]', 'ambiguous_item_text');
      AssertSelectionFailure('MultiListBox', '"indices":[1],"texts":["Gamma"]', 'invalid_request');
      AssertSelectionFailure('SingleListBox', '"indices":[1]', 'invalid_request');
      AssertSelectionFailure('SingleListBox', '"text":1', 'invalid_request');

      Assert.IsFalse(lListBox.Selected[0]);
      Assert.IsTrue(lListBox.Selected[1]);
      Assert.IsFalse(lListBox.Selected[2]);
      Assert.IsTrue(lListBox.Selected[3]);
      Assert.AreEqual(0, lListRecorder.Clicks, 'Rejected selection requests must not fire OnClick.');
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lListRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.BackgroundActionsRejectInvalidOrUnsupportedRequests;
var
  lButton: TButton;
  lCheckBox: TCheckBox;
  lCheckRecorder: TAgentBridgeClickRecorder;
  lEdit: TEdit;
  lForm: TForm;
  lListBox: TListBox;
  lListRecorder: TAgentBridgeClickRecorder;
  lMultiListBox: TListBox;

  procedure AssertCommandFailure(const aJson: string; const aErrorCode: string);
  var
    lResponse: TJSONObject;
  begin
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(aJson));
    try
      AssertFailure(lResponse, aErrorCode);
    finally
      lResponse.Free;
    end;
  end;

begin
  lForm := TForm.Create(nil);
  lForm.Name := 'BridgeBackgroundErrorForm';
  lCheckRecorder := TAgentBridgeClickRecorder.Create;
  lListRecorder := TAgentBridgeClickRecorder.Create;
  try
    lButton := TButton.Create(lForm);
    lButton.Name := 'DisabledButton';
    lButton.Enabled := False;
    lButton.Parent := lForm;

    lEdit := TEdit.Create(lForm);
    lEdit.Name := 'UnsupportedEdit';
    lEdit.Parent := lForm;

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Name := 'OptionsCheckBox';
    lCheckBox.OnClick := lCheckRecorder.Click;
    lCheckBox.Parent := lForm;

    lListBox := TListBox.Create(lForm);
    lListBox.Name := 'OptionsListBox';
    lListBox.Parent := lForm;
    lListBox.Items.Add('Alpha');
    lListBox.Items.Add('Beta');
    lListBox.ItemIndex := 0;
    lListBox.OnClick := lListRecorder.Click;

    lMultiListBox := TListBox.Create(lForm);
    lMultiListBox.Name := 'MultiListBox';
    lMultiListBox.MultiSelect := True;
    lMultiListBox.Parent := lForm;
    lMultiListBox.Items.Assign(lListBox.Items);
    lMultiListBox.ItemIndex := 0;

    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      AssertCommandFailure(
        '{"cmd":"control.invoke","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"DisabledButton"}}', 'control_disabled');
      AssertCommandFailure(
        '{"cmd":"control.invoke","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"UnsupportedEdit"}}', 'unsupported_control');

      AssertCommandFailure(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"OptionsCheckBox"},"checked":"true"}', 'invalid_request');
      AssertCommandFailure(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"OptionsCheckBox"}}', 'invalid_request');
      AssertCommandFailure(
        '{"cmd":"control.setChecked","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"UnsupportedEdit"},"checked":true}', 'unsupported_control');
      Assert.IsFalse(lCheckBox.Checked);
      Assert.AreEqual(0, lCheckRecorder.Clicks);

      AssertCommandFailure(
        '{"cmd":"control.select","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"OptionsListBox"}}', 'invalid_request');
      AssertCommandFailure(
        '{"cmd":"control.select","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"OptionsListBox"},"index":1,"text":"Beta"}', 'invalid_request');
      AssertCommandFailure(
        '{"cmd":"control.select","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"OptionsListBox"},"index":"1"}', 'invalid_request');
      AssertCommandFailure(
        '{"cmd":"control.select","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"OptionsListBox"},"index":2}', 'index_out_of_bounds');
      AssertCommandFailure(
        '{"cmd":"control.select","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"OptionsListBox"},"text":"beta"}', 'item_not_found');
      AssertCommandFailure(
        '{"cmd":"control.select","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"UnsupportedEdit"},"index":0}', 'unsupported_control');
      AssertCommandFailure(
        '{"cmd":"control.select","target":{"formName":"BridgeBackgroundErrorForm",' +
        '"controlName":"MultiListBox"},"index":1}', 'unsupported_control');
      Assert.AreEqual(0, lListBox.ItemIndex);
      Assert.AreEqual(0, lListRecorder.Clicks);
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;

    AssertCommandFailure(
      '{"cmd":"control.invoke","target":{"formName":"BridgeBackgroundErrorForm",' +
      '"controlName":"UnsupportedEdit"}}', 'mutation_disabled');
  finally
    lListRecorder.Free;
    lCheckRecorder.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.MutationsAreGatedAndReportBackgroundSemantics;
var
  lButton: TButton;
  lClickRecorder: TAgentBridgeClickRecorder;
  lEdit: TEdit;
  lEditRef: string;
  lForm: TForm;
  lHandle: string;
  lMap: TJSONObject;
  lResponse: TJSONObject;
begin
  BuildBridgeTestForm(lForm, lEdit, lButton);
  lForm.Show;
  Application.ProcessMessages;
  lHandle := UIntToStr(NativeUInt(lForm.Handle));
  lClickRecorder := TAgentBridgeClickRecorder.Create;
  try
    lButton.OnClick := lClickRecorder.Click;
    lMap := MapForm(lForm);
    try
      lEditRef := ControlRefByName(lMap, 'SearchEdit');
    finally
      lMap.Free;
    end;

    lForm.ActiveControl := lButton;
    TAccessibilityAgentBridge.SetMutationEnabled(False);
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.focus","ref":"' + lEditRef + '"}'));
    try
      AssertFailure(lResponse, 'mutation_disabled');
      Assert.AreSame(lButton, lForm.ActiveControl);
    finally
      lResponse.Free;
    end;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.focus","ref":"' + lEditRef + '"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('true', JsonText(lResponse, 'snapshotInvalidated'));
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual('vcl-focus-request', JsonText(lResponse, 'mutationSemantics'));
        Assert.AreEqual('false', JsonText(lResponse, 'humanEquivalent'));
        Assert.AreEqual('false', JsonText(lResponse, 'userInputEventsGenerated'));
        Assert.AreSame(lEdit, lForm.ActiveControl);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setText","target":{"formHandle":' + lHandle +
        ',"controlName":"SearchEdit"},"text":"base"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual('raw-property-assignment', JsonText(lResponse, 'mutationSemantics'));
        Assert.AreEqual('false', JsonText(lResponse, 'humanEquivalent'));
        Assert.AreEqual('false', JsonText(lResponse, 'userInputEventsGenerated'));
        Assert.AreEqual('base', lEdit.Text);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.typeText","target":{"formName":"BridgeForm","controlName":"SearchEdit"},' +
        '"text":" plus"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual('raw-property-assignment', JsonText(lResponse, 'mutationSemantics'));
        Assert.AreEqual('false', JsonText(lResponse, 'humanEquivalent'));
        Assert.AreEqual('false', JsonText(lResponse, 'userInputEventsGenerated'));
        Assert.AreEqual('base plus', lEdit.Text);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"keyboard.tab"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual('keyboard-equivalent-navigation', JsonText(lResponse, 'mutationSemantics'));
        Assert.AreEqual('false', JsonText(lResponse, 'humanEquivalent'));
        Assert.AreEqual('false', JsonText(lResponse, 'userInputEventsGenerated'));
        Assert.AreSame(lButton, lForm.ActiveControl);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.click","target":{"formName":"BridgeForm","controlName":"ApplyButton"}}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('background-command', JsonText(lResponse, 'driveMode'));
        Assert.AreEqual('vcl-event-invocation', JsonText(lResponse, 'mutationSemantics'));
        Assert.AreEqual('false', JsonText(lResponse, 'humanEquivalent'));
        Assert.AreEqual('false', JsonText(lResponse, 'userInputEventsGenerated'));
        Assert.AreEqual('true', JsonText(lResponse, 'mayBlockSynchronously'));
        Assert.AreEqual(1, lClickRecorder.Clicks);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lClickRecorder.Free;
    lForm.Free;
  end;
end;

procedure TBridgePropertyTestForm.ButtonClick(aSender: TObject);
begin
  if aSender = nil then
  begin
    Exit;
  end;
end;

procedure TBridgePropertyTestForm.CheckListClickCheck(aSender: TObject);
begin
  if aSender <> nil then
  begin
    Inc(fCheckClicks);
  end;
end;

function TBridgePropertyTestForm.GetRaisingText: string;
begin
  if fRaiseOnGet then
  begin
    raise EInvalidOperation.Create('Simulated raising property getter.');
  end;
  Result := fRaisingText;
end;

procedure TBridgePropertyTestForm.SetRaisingText(const aValue: string);
begin
  fRaisingText := aValue;
  if aValue = 'trip' then
  begin
    fRaiseOnGet := True;
  end;
end;

constructor TBridgeCheckListWinEventSink.Create;
begin
  inherited Create;
  fStateChangeChildIds := TList<Cardinal>.Create;
end;

destructor TBridgeCheckListWinEventSink.Destroy;
begin
  fStateChangeChildIds.Free;
  inherited Destroy;
end;

procedure TBridgeCheckListWinEventSink.NotifyEvent(aEvent: DWORD; aHwnd: HWND; aObjectId, aChildId: Cardinal);
begin
  if (aEvent = EVENT_OBJECT_STATECHANGE) and (aHwnd <> 0) and (aObjectId = Cardinal(OBJID_CLIENT)) then
  begin
    fStateChangeChildIds.Add(aChildId);
  end;
end;

procedure TBridgeAppExceptionTracker.HandleException(aSender: TObject; aError: Exception);
begin
  if (aSender <> nil) or (aError <> nil) then
  begin
    Inc(fCount);
  end;
end;

procedure TAccessibilityAgentBridgeTests.HelloReportsPropertyCommandAndCheckListCapabilities;
var
  lCapabilities: TJSONArray;
  lHasAppCommands: Boolean;
  lHasCheckList: Boolean;
  lHasProperties: Boolean;
  lResponse: TJSONObject;
  i: Integer;
begin
  lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"hello"}'));
  try
    AssertOk(lResponse);
    lCapabilities := lResponse.GetValue<TJSONArray>('capabilities');
    lHasProperties := False;
    lHasAppCommands := False;
    lHasCheckList := False;
    for i := 0 to Pred(lCapabilities.Count) do
    begin
      if lCapabilities.Items[i].Value = 'control-properties' then
      begin
        lHasProperties := True;
      end else if lCapabilities.Items[i].Value = 'app-commands' then
      begin
        lHasAppCommands := True;
      end else if lCapabilities.Items[i].Value = 'checklist-set-checked' then
      begin
        lHasCheckList := True;
      end;
    end;
    Assert.IsTrue(lHasProperties, 'hello should advertise control-properties');
    Assert.IsTrue(lHasAppCommands, 'hello should advertise app-commands');
    Assert.IsTrue(lHasCheckList, 'hello should advertise checklist-set-checked');
  finally
    lResponse.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.GetPropertyReadsPublishedValuesDottedPathsAndEvents;
var
  i: Integer;
  lAvailable: TJSONArray;
  lButton: TButton;
  lForm: TBridgePropertyTestForm;
  lFoundCaption: Boolean;
  lResponse: TJSONObject;
begin
  lForm := TBridgePropertyTestForm.CreateNew(nil);
  try
    lForm.Name := 'PropTestForm';
    lForm.Caption := 'Property Form';
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Name := 'btnSave';
    lButton.Caption := '&Save';
    lButton.Font.Size := 11;
    lButton.Align := alNone;
    lButton.Anchors := [akLeft, akTop];
    lButton.OnClick := lForm.ButtonClick;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm","controlName":"btnSave"},"name":"Caption"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('&Save', JsonText(lResponse, 'value'));
      Assert.AreEqual('string', JsonText(lResponse, 'kind'));
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm","controlName":"btnSave"},"name":"Font.Size"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('integer', JsonText(lResponse, 'kind'));
      Assert.AreEqual(11, lResponse.GetValue<Integer>('value'));
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm","controlName":"btnSave"},"name":"Align"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('enumeration', JsonText(lResponse, 'kind'));
      Assert.AreEqual('alNone', JsonText(lResponse, 'value'));
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm","controlName":"btnSave"},"name":"Anchors"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('set', JsonText(lResponse, 'kind'));
      Assert.AreEqual('[akLeft,akTop]', JsonText(lResponse, 'value'));
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm","controlName":"btnSave"},"name":"OnClick"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('method', JsonText(lResponse, 'kind'));
      Assert.AreEqual('TBridgePropertyTestForm.ButtonClick', JsonText(lResponse, 'value'));
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm","controlName":"btnSave"},"name":"OnEnter"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('method', JsonText(lResponse, 'kind'));
      Assert.IsTrue(lResponse.GetValue('value') is TJSONNull, 'Unassigned event should return null');
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm","controlName":"btnSave"},"name":"NoSuchProp"}'));
    try
      AssertFailure(lResponse, 'property_not_found');
      lAvailable := lResponse.GetValue<TJSONArray>('availableProperties');
      Assert.IsNotNull(lAvailable);
      lFoundCaption := False;
      for i := 0 to Pred(lAvailable.Count) do
      begin
        if lAvailable.Items[i].Value = 'Caption' then
        begin
          lFoundCaption := True;
          Break;
        end;
      end;
      Assert.IsTrue(lFoundCaption, 'availableProperties should list published properties such as Caption');
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm"},"name":"Caption"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('Property Form', JsonText(lResponse, 'value'));
      Assert.AreEqual('string', JsonText(lResponse, 'kind'));
    finally
      lResponse.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"PropTestForm","controlName":""},"name":"Caption"}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('Property Form', JsonText(lResponse, 'value'));
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.GetPropertyMasksPasswordControlTextUnlessOptedIn;
var
  lControlInfo: TJSONObject;
  lEdit: TEdit;
  lEditRef: string;
  lForm: TForm;
  lMap: TJSONObject;
  lResponse: TJSONObject;
  lVariantRef: string;
  lVariantWrapper: TVariantPasswordWrapper;
begin
  lForm := TForm.CreateNew(nil);
  try
    lForm.Name := 'MaskPropForm';
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Name := 'edtSecret';
    lEdit.PasswordChar := '*';
    lEdit.Text := 'TopSecret42';

    lVariantWrapper := TVariantPasswordWrapper.Create(lForm);
    lVariantWrapper.Parent := lForm;
    lVariantWrapper.Name := 'edtVariantSecret';
    lVariantWrapper.PasswordChar := '*';
    lVariantWrapper.EditValue := 'VariantSecret99';

    lMap := MapForm(lForm);
    try
      lEditRef := ControlRefByName(lMap, 'edtSecret');
      lVariantRef := ControlRefByName(lMap, 'edtVariantSecret');
    finally
      lMap.Free;
    end;

    lControlInfo := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lEditRef + '"}'));
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"MaskPropForm","controlName":"edtSecret"},"name":"Text"}'));
    try
      AssertOk(lControlInfo);
      AssertOk(lResponse);
      Assert.AreEqual('string', JsonText(lResponse, 'kind'));
      Assert.AreEqual(JsonText(lControlInfo.GetValue<TJSONObject>('control'), 'value'),
        JsonText(lResponse, 'value'));
      Assert.IsFalse(Pos('TopSecret42', lResponse.ToJSON) > 0, 'Masked text must not leak without opt-in');
    finally
      lResponse.Free;
      lControlInfo.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"MaskPropForm","controlName":"edtSecret"},' +
      '"name":"Text","includeMaskedText":true}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('TopSecret42', JsonText(lResponse, 'value'));
    finally
      lResponse.Free;
    end;

    lControlInfo := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lVariantRef + '"}'));
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"MaskPropForm","controlName":"edtVariantSecret"},' +
      '"name":"EditValue"}'));
    try
      AssertOk(lControlInfo);
      AssertOk(lResponse);
      Assert.AreEqual('variant', JsonText(lResponse, 'kind'));
      Assert.AreEqual(JsonText(lControlInfo.GetValue<TJSONObject>('control'), 'value'),
        JsonText(lResponse, 'value'));
      Assert.IsFalse(Pos('VariantSecret99', lResponse.ToJSON) > 0, 'Masked Variant text must not leak without opt-in');
    finally
      lResponse.Free;
      lControlInfo.Free;
    end;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"MaskPropForm","controlName":"edtVariantSecret"},' +
      '"name":"EditValue","includeMaskedText":true}'));
    try
      AssertOk(lResponse);
      Assert.AreEqual('VariantSecret99', JsonText(lResponse, 'value'));
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.SetPropertyValidatesAndMutatesPublishedProperties;
var
  lButton: TButton;
  lEdit: TEdit;
  lForm: TBridgePropertyTestForm;
  lResponse: TJSONObject;
begin
  lForm := TBridgePropertyTestForm.CreateNew(nil);
  try
    lForm.Name := 'SetPropForm';
    lForm.Caption := 'Before';
    lForm.fReadOnlyTag := 'fixed';
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Name := 'edtQty';
    lEdit.MaxLength := 0;
    lEdit.Color := clWindow;
    lEdit.Align := alNone;
    lEdit.Anchors := [akLeft, akTop];

    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Name := 'btnRun';
    lButton.OnClick := lForm.ButtonClick;

    TAccessibilityAgentBridge.SetMutationEnabled(False);
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
      '"name":"MaxLength","value":10}'));
    try
      AssertFailure(lResponse, 'mutation_disabled');
      Assert.AreEqual(0, lEdit.MaxLength);
    finally
      lResponse.Free;
    end;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"MaxLength","value":10}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('true', JsonText(lResponse, 'snapshotInvalidated'));
        Assert.AreEqual(0, lResponse.GetValue<Integer>('oldValue'));
        Assert.AreEqual(10, lResponse.GetValue<Integer>('newValue'));
        Assert.AreEqual(10, lEdit.MaxLength);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"Color","value":"clRed"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(Integer(clRed), Integer(lEdit.Color));
        Assert.AreEqual(Integer(clRed), lResponse.GetValue<Integer>('newValue'));
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"Color","value":255}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(255, Integer(lEdit.Color));
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"Align","value":"alTop"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(Ord(alTop), Ord(lEdit.Align));
        Assert.AreEqual('alTop', JsonText(lResponse, 'newValue'));
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"Anchors","value":"[akLeft,akRight]"}'));
      try
        AssertOk(lResponse);
        Assert.IsTrue(lEdit.Anchors = [akLeft, akRight]);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"Font.Size","value":14}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(14, lEdit.Font.Size);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm"},"name":"Caption","value":"After"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('After', lForm.Caption);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm"},"name":"ReadOnlyTag","value":"changed"}'));
      try
        AssertFailure(lResponse, 'property_readonly');
        Assert.AreEqual('fixed', lForm.ReadOnlyTag);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"Font","value":"TFont"}'));
      try
        AssertFailure(lResponse, 'unsupported_property_kind');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"btnRun"},' +
        '"name":"OnClick","value":"OtherClick"}'));
      try
        AssertFailure(lResponse, 'unsupported_property_kind');
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"MaxLength","value":"not-a-number"}'));
      try
        AssertFailure(lResponse, 'invalid_property_value');
        Assert.AreEqual(10, lEdit.MaxLength);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"Enabled","value":"false"}'));
      try
        AssertFailure(lResponse, 'invalid_property_value');
        Assert.IsTrue(lEdit.Enabled);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm","controlName":"edtQty"},' +
        '"name":"Enabled","value":false}'));
      try
        AssertOk(lResponse);
        Assert.IsFalse(lEdit.Enabled);
        Assert.IsTrue(lResponse.GetValue<Boolean>('oldValue'));
        Assert.IsFalse(lResponse.GetValue<Boolean>('newValue'));
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm"},"name":"Ratio","value":1.5}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(Double(1.5), lForm.Ratio, 1e-9);
        Assert.AreEqual(Double(1.5), lResponse.GetValue<Double>('newValue'), 1e-9);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"SetPropForm"},"name":"BigCounter","value":5000000000}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(Int64(5000000000), lForm.BigCounter);
        Assert.AreEqual(Int64(5000000000), lResponse.GetValue<Int64>('newValue'));
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.SetPropertyRefusesMaskingPropertiesWhileControlIsMasked;
var
  lEdit: TEdit;
  lForm: TForm;
  lResponse: TJSONObject;
  lWrapper: TVariantPasswordWrapper;
begin
  lForm := TForm.CreateNew(nil);
  try
    lForm.Name := 'MaskWriteForm';
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Name := 'edtSecret';
    lEdit.PasswordChar := '*';
    lEdit.Text := 'KeepHidden';

    lWrapper := TVariantPasswordWrapper.Create(lForm);
    lWrapper.Parent := lForm;
    lWrapper.Name := 'edtWrapper';
    lWrapper.Password := True;
    lWrapper.IsPassword := True;
    lWrapper.PasswordMode := 1;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"MaskWriteForm","controlName":"edtSecret"},' +
        '"name":"PasswordChar","value":""}'));
      try
        AssertFailure(lResponse, 'masked_property_protected');
        Assert.AreEqual('*', lEdit.PasswordChar);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"MaskWriteForm","controlName":"edtWrapper"},' +
        '"name":"Password","value":false}'));
      try
        AssertFailure(lResponse, 'masked_property_protected');
        Assert.IsTrue(lWrapper.Password);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"MaskWriteForm","controlName":"edtWrapper"},' +
        '"name":"IsPassword","value":false}'));
      try
        AssertFailure(lResponse, 'masked_property_protected');
        Assert.IsTrue(lWrapper.IsPassword);
      finally
        lResponse.Free;
      end;

      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"MaskWriteForm","controlName":"edtWrapper"},' +
        '"name":"PasswordMode","value":0}'));
      try
        AssertFailure(lResponse, 'masked_property_protected');
        Assert.AreEqual(1, lWrapper.PasswordMode);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.PropertyAccessWithRaisingGetterDoesNotLeak;
var
  lForm: TBridgePropertyTestForm;
  lResponse: TJSONObject;
begin
  lForm := TBridgePropertyTestForm.CreateNew(nil);
  try
    lForm.Name := 'RaisePropForm';
    lForm.fRaiseOnGet := True;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.getProperty","target":{"formName":"RaisePropForm"},"name":"RaisingText"}'));
    try
      AssertFailure(lResponse, 'exception');
    finally
      lResponse.Free;
    end;

    lForm.fRaiseOnGet := False;
    lForm.fRaisingText := 'initial';
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setProperty","target":{"formName":"RaisePropForm"},"name":"RaisingText","value":"trip"}'));
      try
        AssertFailure(lResponse, 'exception');
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.AppCommandsListCallHandleExceptionsAndLifecycle;
var
  i: Integer;
  lCommands: TJSONArray;
  lEntry: TJSONObject;
  lFound: Boolean;
  lOldOnException: TExceptionEvent;
  lResponse: TJSONObject;
  lTracker: TBridgeAppExceptionTracker;
begin
  lTracker := TBridgeAppExceptionTracker.Create;
  lOldOnException := Application.OnException;
  Application.OnException := lTracker.HandleException;
  try
    TAccessibilityAgentBridge.RegisterCommand('demo.echo', 'Echo args',
      function(const aArgs: TJSONObject): TJSONValue
      var
        lOut: TJSONObject;
      begin
        lOut := TJSONObject.Create;
        lOut.AddPair('echo', aArgs.GetValue<string>('msg', ''));
        Result := lOut;
      end);
    TAccessibilityAgentBridge.RegisterCommand('demo.fail', 'Raise exception',
      function(const aArgs: TJSONObject): TJSONValue
      begin
        raise EInvalidOperation.Create('boom');
      end);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"app.commands"}'));
      try
        AssertOk(lResponse);
        lCommands := lResponse.GetValue<TJSONArray>('commands');
        lFound := False;
        for i := 0 to Pred(lCommands.Count) do
        begin
          lEntry := lCommands.Items[i] as TJSONObject;
          if JsonText(lEntry, 'name') = 'demo.echo' then
          begin
            Assert.AreEqual('Echo args', JsonText(lEntry, 'description'));
            lFound := True;
          end;
        end;
        Assert.IsTrue(lFound, 'app.commands should list demo.echo');
      finally
        lResponse.Free;
      end;

      TAccessibilityAgentBridge.SetMutationEnabled(False);
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"app.call","name":"demo.echo","args":{"msg":"hi"}}'));
      try
        AssertFailure(lResponse, 'mutation_disabled');
      finally
        lResponse.Free;
      end;

      TAccessibilityAgentBridge.SetMutationEnabled(True);
      try
        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"app.call","name":"demo.echo","args":{"msg":"hi"}}'));
        try
          AssertOk(lResponse);
          Assert.AreEqual('true', JsonText(lResponse, 'snapshotInvalidated'));
          Assert.AreEqual('true', JsonText(lResponse, 'mayBlockSynchronously'));
          Assert.AreEqual('hi', lResponse.GetValue<TJSONObject>('result').GetValue<string>('echo'));
        finally
          lResponse.Free;
        end;

        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"app.call","name":"demo.unknown","args":{}}'));
        try
          AssertFailure(lResponse, 'command_not_found');
        finally
          lResponse.Free;
        end;

        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"app.call","name":"demo.fail","args":{}}'));
        try
          AssertFailure(lResponse, 'command_failed');
          Assert.AreEqual('EInvalidOperation', JsonText(lResponse, 'exceptionClass'));
          Assert.AreEqual('boom', JsonText(lResponse, 'exceptionMessage'));
          Assert.AreEqual(0, lTracker.Count, 'Application.OnException must not be called');
        finally
          lResponse.Free;
        end;

        // Duplicate registration replaces previous handler and description.
        TAccessibilityAgentBridge.RegisterCommand('demo.echo', 'Echo v2',
          function(const aArgs: TJSONObject): TJSONValue
          begin
            Result := TJSONString.Create('v2:' + aArgs.GetValue<string>('msg', ''));
          end);

        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"app.call","name":"demo.echo","args":{"msg":"ok"}}'));
        try
          AssertOk(lResponse);
          Assert.AreEqual('v2:ok', JsonText(lResponse, 'result'));
        finally
          lResponse.Free;
        end;

        Assert.IsTrue(TAccessibilityAgentBridge.UnregisterCommand('demo.echo'));
        Assert.IsFalse(TAccessibilityAgentBridge.UnregisterCommand('demo.echo'));

        lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
          '{"cmd":"app.call","name":"demo.echo","args":{}}'));
        try
          AssertFailure(lResponse, 'command_not_found');
        finally
          lResponse.Free;
        end;
      finally
        TAccessibilityAgentBridge.SetMutationEnabled(False);
      end;
    finally
      TAccessibilityAgentBridge.UnregisterCommand('demo.echo');
      TAccessibilityAgentBridge.UnregisterCommand('demo.fail');
    end;
  finally
    Application.OnException := lOldOnException;
    lTracker.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.SetCheckedSupportsCheckListBoxItemsAndStateAnnotations;
var
  lCheckList: TCheckListBox;
  lForm: TBridgePropertyTestForm;
  lResponse: TJSONObject;
  lSink: TBridgeCheckListWinEventSink;
  lSinkIntf: IAccessibilityWinEventSink;
begin
  lForm := TBridgePropertyTestForm.CreateNew(nil);
  lSink := TBridgeCheckListWinEventSink.Create;
  lSinkIntf := lSink;
  try
    lForm.Name := 'CheckListBridgeForm';
    lForm.SetBounds(40, 40, 320, 240);
    lCheckList := TCheckListBox.Create(lForm);
    lCheckList.Parent := lForm;
    lCheckList.Name := 'chkList';
    lCheckList.Items.Add('First');
    lCheckList.Items.Add('Second');
    lCheckList.Items.Add('Third');
    lCheckList.OnClickCheck := lForm.CheckListClickCheck;
    lForm.Visible := True;
    lCheckList.HandleNeeded;

    TAccessibilityManagerInternals.SetWinEventSink(lSinkIntf);
    TAccessibilityManager.Install(lForm);
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"CheckListBridgeForm","controlName":"chkList"},' +
        '"index":1,"checked":true}'));
      try
        AssertOk(lResponse);
        Assert.IsTrue(lCheckList.Checked[1]);
        Assert.AreEqual(1, lForm.fCheckClicks);
        Assert.AreEqual(1, Integer(lSink.StateChangeChildIds.Count));
        Assert.AreEqual(Cardinal(2), lSink.StateChangeChildIds[0]);
      finally
        lResponse.Free;
      end;

      // Idempotent request fires neither OnClickCheck nor a duplicate MSAA event.
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"CheckListBridgeForm","controlName":"chkList"},' +
        '"index":1,"checked":true}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(1, lForm.fCheckClicks);
        Assert.AreEqual(1, Integer(lSink.StateChangeChildIds.Count));
      finally
        lResponse.Free;
      end;

      // Out of range index is refused.
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"CheckListBridgeForm","controlName":"chkList"},' +
        '"index":5,"checked":true}'));
      try
        AssertFailure(lResponse, 'index_out_of_bounds');
        Assert.AreEqual(1, lForm.fCheckClicks);
      finally
        lResponse.Free;
      end;

      // Grayed refused when AllowGrayed is False.
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"CheckListBridgeForm","controlName":"chkList"},' +
        '"index":1,"state":"grayed"}'));
      try
        AssertFailure(lResponse, 'invalid_request');
        Assert.AreEqual(Ord(cbChecked), Ord(lCheckList.State[1]));
      finally
        lResponse.Free;
      end;

      // Grayed accepted when AllowGrayed is True.
      lCheckList.AllowGrayed := True;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.setChecked","target":{"formName":"CheckListBridgeForm","controlName":"chkList"},' +
        '"index":1,"state":"grayed"}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(Ord(cbGrayed), Ord(lCheckList.State[1]));
        Assert.AreEqual(2, lForm.fCheckClicks);
        Assert.AreEqual(2, Integer(lSink.StateChangeChildIds.Count));
        Assert.AreEqual(Cardinal(2), lSink.StateChangeChildIds[1]);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
      TAccessibilityManager.Uninstall;
      TAccessibilityManagerInternals.SetWinEventSink(nil);
    end;
  finally
    lSinkIntf := nil;
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormAgentGuideIsReportedInFormsListAndFormMap;
var
  i: Integer;
  lEntry: TJSONObject;
  lForms: TJSONArray;
  lFoundGuided: Boolean;
  lFoundPlain: Boolean;
  lGuidedForm: TBridgePropertyTestForm;
  lMap: TJSONObject;
  lPlainForm: TForm;
  lResponse: TJSONObject;
begin
  lGuidedForm := TBridgePropertyTestForm.CreateNew(nil);
  lPlainForm := TForm.CreateNew(nil);
  try
    lGuidedForm.Name := 'GuidedForm';
    lGuidedForm.AgentGuide := 'Enter quantity then click Save.';
    lGuidedForm.Visible := True;

    lPlainForm.Name := 'PlainForm';
    lPlainForm.Visible := True;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"forms.list"}'));
    try
      AssertOk(lResponse);
      lForms := lResponse.GetValue<TJSONArray>('forms');
      lFoundGuided := False;
      lFoundPlain := False;
      for i := 0 to Pred(lForms.Count) do
      begin
        lEntry := lForms.Items[i] as TJSONObject;
        if JsonText(lEntry, 'name') = 'GuidedForm' then
        begin
          Assert.AreEqual('Enter quantity then click Save.', JsonText(lEntry, 'guide'));
          lFoundGuided := True;
        end else if JsonText(lEntry, 'name') = 'PlainForm' then
        begin
          Assert.IsNull(lEntry.GetValue('guide'), 'Forms without AgentGuide must omit guide');
          lFoundPlain := True;
        end;
      end;
      Assert.IsTrue(lFoundGuided);
      Assert.IsTrue(lFoundPlain);
    finally
      lResponse.Free;
    end;

    lMap := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.map","target":"name","name":"GuidedForm","includeAccessibility":false}'));
    try
      AssertOk(lMap);
      Assert.AreEqual('Enter quantity then click Save.',
        JsonText(lMap.GetValue<TJSONObject>('form'), 'guide'));
    finally
      lMap.Free;
    end;

    lMap := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.map","target":"name","name":"PlainForm","includeAccessibility":false}'));
    try
      AssertOk(lMap);
      Assert.IsNull(lMap.GetValue<TJSONObject>('form').GetValue('guide'),
        'Forms without AgentGuide must omit guide in form.map');
    finally
      lMap.Free;
    end;
  finally
    lPlainForm.Free;
    lGuidedForm.Free;
  end;
end;

constructor TBridgeLayoutCheckTestForm.CreateNew(aOwner: TComponent; aDummy: Integer);
begin
  inherited CreateNew(aOwner, aDummy);
  Name := 'LayoutCheckTestForm';
  AutoScroll := False;
  Scaled := True;
  ScalingFlags := [];
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  ClientWidth := 400;
  ClientHeight := 300;

  fNarrowLabel := TLabel.Create(Self);
  fNarrowLabel.Parent := Self;
  fNarrowLabel.Name := 'NarrowLabel';
  fNarrowLabel.AutoSize := False;
  fNarrowLabel.WordWrap := False;
  fNarrowLabel.Caption := 'Customer number';
  fNarrowLabel.SetBounds(10, 10, 140, 22);

  fBtnA := TButton.Create(Self);
  fBtnA.Parent := Self;
  fBtnA.Name := 'BtnA';
  fBtnA.Caption := 'OK';
  fBtnA.SetBounds(10, 50, 80, 25);

  fBtnB := TButton.Create(Self);
  fBtnB.Parent := Self;
  fBtnB.Name := 'BtnB';
  fBtnB.Caption := 'Cancel';
  fBtnB.SetBounds(92, 50, 80, 25);

  fHostPanel := TPanel.Create(Self);
  fHostPanel.Parent := Self;
  fHostPanel.Name := 'HostPanel';
  fHostPanel.Caption := '';
  fHostPanel.SetBounds(10, 100, 150, 80);

  fPanelChild := TButton.Create(Self);
  fPanelChild.Parent := fHostPanel;
  fPanelChild.Name := 'PanelChild';
  fPanelChild.Caption := 'Go';
  fPanelChild.SetBounds(10, 10, 100, 25);

  fCleanEdit := TEdit.Create(Self);
  fCleanEdit.Parent := Self;
  fCleanEdit.Name := 'CleanEdit';
  fCleanEdit.Text := 'OK';
  fCleanEdit.SetBounds(10, 200, 120, 24);

  OnResize := HandleFormResize;
end;

procedure TBridgeLayoutCheckTestForm.HandleFormResize(aSender: TObject);
begin
  // Deliberately simulate unscaled hardcoded pixel assignments in OnResize,
  // which are clean at 96 PPI but break at 192 PPI.
  if fNarrowLabel <> nil then
  begin
    fNarrowLabel.Width := 140;
  end;
  if fBtnB <> nil then
  begin
    fBtnB.Left := 92;
  end;
  if fHostPanel <> nil then
  begin
    fHostPanel.Width := 150;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormLayoutCheckDetectsTextWideOverlapOutsideAndRestoresPpi;
var
  i: Integer;
  lEntry: TJSONObject;
  lFindings: TJSONArray;
  lForm: TBridgeLayoutCheckTestForm;
  lFormEntry: TJSONObject;
  lForms: TJSONArray;
  lFoundCleanEdit: Boolean;
  lFoundOutside192: Boolean;
  lFoundOverlap192: Boolean;
  lFoundTextWide192: Boolean;
  lKind: string;
  lOriginalBounds: TRect;
  lOriginalPpi: Integer;
  lPpi: Integer;
  lResponse: TJSONObject;
  lControlName: string;
begin
  lForm := TBridgeLayoutCheckTestForm.CreateNew(nil);
  try
    lForm.Visible := True;
    lOriginalPpi := lForm.PixelsPerInch;
    lOriginalBounds := lForm.BoundsRect;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"form.layoutCheck","target":"name","name":"LayoutCheckTestForm","ppis":[192]}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual('form.layoutCheck', JsonText(lResponse, 'cmd'));
        Assert.IsTrue(lResponse.GetValue<Boolean>('mutated'));
        Assert.IsTrue(lResponse.GetValue<Boolean>('snapshotInvalidated'));
        Assert.IsTrue(lResponse.GetValue<Boolean>('mayBlockSynchronously'));
        Assert.AreEqual(1, JsonInt(lResponse, 'formCount'));

        lForms := lResponse.GetValue<TJSONArray>('forms');
        Assert.AreEqual(1, lForms.Count);
        lFormEntry := lForms.Items[0] as TJSONObject;
        Assert.AreEqual('LayoutCheckTestForm', JsonText(lFormEntry, 'formName'));
        Assert.AreEqual(lOriginalPpi, JsonInt(lFormEntry, 'originalPpi'));
        Assert.AreEqual(lOriginalPpi, JsonInt(lFormEntry, 'restoredPpi'));
        Assert.IsNotNull(lFormEntry.GetValue<TJSONObject>('drift'));

        lFindings := lResponse.GetValue<TJSONArray>('findings');
        lFoundTextWide192 := False;
        lFoundOverlap192 := False;
        lFoundOutside192 := False;
        lFoundCleanEdit := False;

        for i := 0 to Pred(lFindings.Count) do
        begin
          lEntry := lFindings.Items[i] as TJSONObject;
          lKind := JsonText(lEntry, 'kind');
          lControlName := JsonText(lEntry, 'control');
          lPpi := JsonInt(lEntry, 'ppi');

          if lControlName = 'CleanEdit' then
          begin
            lFoundCleanEdit := True;
          end;

          if (lKind = 'TEXT_WIDE') and (lControlName = 'NarrowLabel') and (lPpi = 192) then
          begin
            lFoundTextWide192 := True;
            Assert.IsTrue(JsonInt(lEntry.GetValue<TJSONObject>('measured'), 'width') >
              JsonInt(lEntry.GetValue<TJSONObject>('available'), 'width'));
            Assert.AreEqual('LayoutCheckTestForm.NarrowLabel', JsonText(lEntry, 'path'));
          end else if (lKind = 'OVERLAP') and (lPpi = 192) and
            (((lControlName = 'BtnA') and (JsonText(lEntry, 'otherControl') = 'BtnB')) or
             ((lControlName = 'BtnB') and (JsonText(lEntry, 'otherControl') = 'BtnA'))) then
          begin
            lFoundOverlap192 := True;
          end else if (lKind = 'OUTSIDE') and (lControlName = 'PanelChild') and (lPpi = 192) then
          begin
            lFoundOutside192 := True;
            Assert.AreEqual('HostPanel', JsonText(lEntry, 'parentControl'));
          end;
        end;

        Assert.IsTrue(lFoundTextWide192, 'Expected TEXT_WIDE finding for NarrowLabel at 192 PPI');
        Assert.IsTrue(lFoundOverlap192, 'Expected OVERLAP finding for BtnA/BtnB at 192 PPI');
        Assert.IsTrue(lFoundOutside192, 'Expected OUTSIDE finding for PanelChild at 192 PPI');
        Assert.IsFalse(lFoundCleanEdit, 'CleanEdit must not produce any layout finding');

        Assert.AreEqual(lForm.BoundsRect.Width - lOriginalBounds.Width,
          JsonInt(lFormEntry.GetValue<TJSONObject>('drift'), 'width'),
          'Reported width drift must match actual bounds difference');
        Assert.AreEqual(lForm.BoundsRect.Height - lOriginalBounds.Height,
          JsonInt(lFormEntry.GetValue<TJSONObject>('drift'), 'height'),
          'Reported height drift must match actual bounds difference');
        Assert.AreEqual(lForm.BoundsRect <> lOriginalBounds,
          lFormEntry.GetValue<TJSONObject>('drift').GetValue<Boolean>('drifted'),
          'drifted flag must match whether bounds differed after restore');
      finally
        lResponse.Free;
      end;

      Assert.AreEqual(lOriginalPpi, lForm.PixelsPerInch, 'Form PixelsPerInch must be restored');
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormLayoutCheckRespectsMutationGateWildcardAndValidation;
var
  i: Integer;
  lCaps: TJSONArray;
  lEntry: TJSONObject;
  lFormA: TForm;
  lFormB: TForm;
  lForms: TJSONArray;
  lFoundA: Boolean;
  lFoundB: Boolean;
  lFoundCap: Boolean;
  lFoundOutside: Boolean;
  lHiddenForm: TForm;
  lOriginalPpi: Integer;
  lOutBtn: TButton;
  lResponse: TJSONObject;
begin
  lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute('{"cmd":"hello"}'));
  try
    AssertOk(lResponse);
    lCaps := lResponse.GetValue<TJSONArray>('capabilities');
    lFoundCap := False;
    for i := 0 to Pred(lCaps.Count) do
    begin
      if lCaps.Items[i].Value = 'form-layout-check' then
      begin
        lFoundCap := True;
        Break;
      end;
    end;
    Assert.IsTrue(lFoundCap, 'hello must advertise form-layout-check');
  finally
    lResponse.Free;
  end;

  lFormA := TForm.CreateNew(nil);
  lFormB := TForm.CreateNew(nil);
  lHiddenForm := TForm.CreateNew(nil);
  try
    lFormA.Name := 'LayoutWildcardA';
    lFormA.Scaled := True;
    lFormA.ClientWidth := 200;
    lFormA.ClientHeight := 120;
    lOutBtn := TButton.Create(lFormA);
    lOutBtn.Parent := lFormA;
    lOutBtn.Name := 'OverflowBtn';
    lOutBtn.SetBounds(180, 10, 80, 25);
    lFormA.Visible := True;

    lFormB.Name := 'LayoutWildcardB';
    lFormB.Scaled := True;
    lFormB.ClientWidth := 200;
    lFormB.ClientHeight := 120;
    lFormB.Visible := True;

    lHiddenForm.Name := 'LayoutWildcardHidden';
    lHiddenForm.Visible := False;

    lOriginalPpi := lFormA.PixelsPerInch;
    TAccessibilityAgentBridge.SetMutationEnabled(False);

    // Non-current PPI must be refused when mutations are disabled.
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.layoutCheck","form":"LayoutWildcardA","ppis":[192]}'));
    try
      AssertFailure(lResponse, 'mutation_disabled');
    finally
      lResponse.Free;
    end;
    Assert.AreEqual(lOriginalPpi, lFormA.PixelsPerInch);

    // Current-layout check (empty ppis) still succeeds when mutations are disabled.
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.layoutCheck","form":"LayoutWildcardA","ppis":[]}'));
    try
      AssertOk(lResponse);
      Assert.IsFalse(lResponse.GetValue<Boolean>('mutated'));
      Assert.IsFalse(lResponse.GetValue<Boolean>('snapshotInvalidated'));
      lFoundOutside := False;
      lForms := lResponse.GetValue<TJSONArray>('findings');
      for i := 0 to Pred(lForms.Count) do
      begin
        lEntry := lForms.Items[i] as TJSONObject;
        if (JsonText(lEntry, 'kind') = 'OUTSIDE') and (JsonText(lEntry, 'control') = 'OverflowBtn') then
        begin
          lFoundOutside := True;
          Break;
        end;
      end;
      Assert.IsTrue(lFoundOutside, 'Current-layout check must still detect OUTSIDE without mutation');
    finally
      lResponse.Free;
    end;

    // Out-of-range PPI is rejected with invalid_request.
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.layoutCheck","form":"LayoutWildcardA","ppis":[72]}'));
    try
      AssertFailure(lResponse, 'invalid_request');
    finally
      lResponse.Free;
    end;

    // Wildcard form='*' checks all visible named forms and skips hidden forms.
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"form.layoutCheck","form":"*","ppis":[144]}'));
      try
        AssertOk(lResponse);
        lForms := lResponse.GetValue<TJSONArray>('forms');
        lFoundA := False;
        lFoundB := False;
        for i := 0 to Pred(lForms.Count) do
        begin
          lEntry := lForms.Items[i] as TJSONObject;
          if JsonText(lEntry, 'formName') = 'LayoutWildcardA' then
          begin
            lFoundA := True;
          end else if JsonText(lEntry, 'formName') = 'LayoutWildcardB' then
          begin
            lFoundB := True;
          end else if JsonText(lEntry, 'formName') = 'LayoutWildcardHidden' then
          begin
            Assert.Fail('Hidden form must not be checked by form="*"');
          end;
        end;
        Assert.IsTrue(lFoundA, 'LayoutWildcardA must be included in form="*"');
        Assert.IsTrue(lFoundB, 'LayoutWildcardB must be included in form="*"');
      finally
        lResponse.Free;
      end;
      Assert.AreEqual(lOriginalPpi, lFormA.PixelsPerInch);
      Assert.AreEqual(lOriginalPpi, lFormB.PixelsPerInch);
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lHiddenForm.Free;
    lFormB.Free;
    lFormA.Free;
  end;
end;

constructor TBridgeLayoutCheckRaisingForm.CreateNew(aOwner: TComponent; aDummy: Integer);
begin
  inherited CreateNew(aOwner, aDummy);
  Name := 'LayoutCheckRaisingForm';
  AutoScroll := False;
  Scaled := True;
  ScalingFlags := [];
  ClientWidth := 320;
  ClientHeight := 200;

  fChildButton := TButton.Create(Self);
  fChildButton.Parent := Self;
  fChildButton.Name := 'ChildBtn';
  fChildButton.Caption := 'OK';
  fChildButton.SetBounds(12, 16, 80, 24);

  fPreGraphicControl := TShape.Create(Self);
  fPreGraphicControl.Parent := Self;
  fPreGraphicControl.Name := 'PreScaleShape';
  fPreGraphicControl.SetBounds(7, 11, 53, 21);

  fRaisingControl := TBridgeRaisingResizeControl.Create(Self);
  fRaisingControl.Parent := Self;
  fRaisingControl.Name := 'RaisingResizeCtrl';
  fRaisingControl.SetBounds(12, 56, 120, 60);
  fRaisingControl.OnResize := HandleChildResize;
end;

procedure TBridgeLayoutCheckRaisingForm.HandleChildResize(aSender: TObject);
begin
  if fRaiseOnNextResize then
  begin
    fRaiseOnNextResize := False;
    Inc(fRaiseCount);
    raise Exception.Create('Simulated resize failure');
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormLayoutCheckRestoresOddCoordsAndFontWithoutChainDriftAndReportsDownUpDrift;
var
  lDrift: TJSONObject;
  lForm: TForm;
  lFormEntry: TJSONObject;
  lOddButton: TButton;
  lOrigBtnBounds: TRect;
  lOrigOwnFontHeight: Integer;
  lOwnFontLabel: TLabel;
  lResponse: TJSONObject;
begin
  lForm := TForm.CreateNew(nil);
  try
    lForm.Name := 'LayoutOddDriftForm';
    lForm.AutoScroll := False;
    lForm.Scaled := True;
    lForm.Font.Name := 'Tahoma';
    lForm.Font.Height := -11;
    lForm.ClientWidth := 300;
    lForm.ClientHeight := 200;

    lOddButton := TButton.Create(lForm);
    lOddButton.Parent := lForm;
    lOddButton.Name := 'OddBtn';
    lOddButton.Caption := 'OK';
    lOddButton.SetBounds(7, 11, 83, 23);

    lOwnFontLabel := TLabel.Create(lForm);
    lOwnFontLabel.Parent := lForm;
    lOwnFontLabel.Name := 'OwnFontLbl';
    lOwnFontLabel.AutoSize := False;
    lOwnFontLabel.ParentFont := False;
    lOwnFontLabel.Font.Name := 'Tahoma';
    lOwnFontLabel.Font.Height := -11;
    lOwnFontLabel.Caption := 'Label';
    lOwnFontLabel.SetBounds(7, 45, 71, 17);

    lForm.Visible := True;
    lOrigBtnBounds := lOddButton.BoundsRect;
    lOrigOwnFontHeight := lOwnFontLabel.Font.Height;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      // Default ppis ([144, 192]) must scale original->target->original per PPI so no chain drift occurs.
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"form.layoutCheck","form":"LayoutOddDriftForm"}'));
      try
        AssertOk(lResponse);
        Assert.IsFalse(lResponse.GetValue<Boolean>('restoreIncomplete'));
        lFormEntry := lResponse.GetValue<TJSONArray>('forms').Items[0] as TJSONObject;
        lDrift := lFormEntry.GetValue<TJSONObject>('drift');
        Assert.IsFalse(lDrift.GetValue<Boolean>('drifted'),
          'Default [144, 192] check from 96 PPI must restore Tahoma -11 and odd coords without drift: ' +
          lDrift.ToJSON);
        Assert.AreEqual(0, JsonInt(lDrift, 'fontHeight'));
        Assert.AreEqual(0, JsonInt(lDrift, 'controlDriftCount'));
        Assert.AreEqual(-11, lForm.Font.Height, 'Form Tahoma font height must restore to -11');
        Assert.AreEqual(lOrigOwnFontHeight, lOwnFontLabel.Font.Height, 'Own-font height must restore exactly');
        Assert.AreEqual(lOrigBtnBounds.Left, lOddButton.Left, 'OddButton Left must restore exactly');
        Assert.AreEqual(lOrigBtnBounds.Width, lOddButton.Width, 'OddButton Width must restore exactly');
      finally
        lResponse.Free;
      end;

      // Down-then-up case: form at 144 PPI with odd coords checked at 96 PPI must restore snapshot exactly.
      lForm.ScaleForPPI(144);
      lOddButton.SetBounds(7, 11, 83, 23);
      lOwnFontLabel.Font.Height := -16;
      lOrigBtnBounds := lOddButton.BoundsRect;
      lOrigOwnFontHeight := lOwnFontLabel.Font.Height;
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"form.layoutCheck","form":"LayoutOddDriftForm","ppis":[96]}'));
      try
        AssertOk(lResponse);
        lFormEntry := lResponse.GetValue<TJSONArray>('forms').Items[0] as TJSONObject;
        lDrift := lFormEntry.GetValue<TJSONObject>('drift');
        Assert.IsFalse(lDrift.GetValue<Boolean>('drifted'),
          '144->96->144 round trip must restore snapshot exactly with drift.drifted = False: ' + lDrift.ToJSON);
        Assert.AreEqual(0, JsonInt(lDrift, 'fontHeight'));
        Assert.AreEqual(0, JsonInt(lDrift, 'controlDriftCount'));
        Assert.AreEqual(lOrigBtnBounds.Left, lOddButton.Left, 'OddButton Left must restore after 144->96->144');
        Assert.AreEqual(lOrigBtnBounds.Top, lOddButton.Top, 'OddButton Top must restore after 144->96->144');
        Assert.AreEqual(lOrigBtnBounds.Width, lOddButton.Width, 'OddButton Width must restore after 144->96->144');
        Assert.AreEqual(lOrigBtnBounds.Height, lOddButton.Height, 'OddButton Height must restore after 144->96->144');
        Assert.AreEqual(lOrigOwnFontHeight, lOwnFontLabel.Font.Height,
          'Own-font height must restore after 144->96->144');
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormLayoutCheckRestoresHighDpi192FormExactlyAfterDefaultRoundTrip;
var
  lChildBtn: TButton;
  lDrift: TJSONObject;
  lForm: TForm;
  lFormEntry: TJSONObject;
  lOwnFontLabel: TLabel;
  lOrigChildBounds: TRect;
  lOrigFormBounds: TRect;
  lOrigFormFontHeight: Integer;
  lOrigFormMarginLeft: Integer;
  lOrigLabelBounds: TRect;
  lOrigLabelFontHeight: Integer;
  lOrigPanelBounds: TRect;
  lOrigTitleBounds: TRect;
  lPanel: TPanel;
  lResponse: TJSONObject;
  lTitleLabel: TLabel;
begin
  lForm := TForm.CreateNew(nil);
  try
    lForm.Name := 'Layout192RestoreForm';
    lForm.AutoScroll := False;
    lForm.Scaled := True;
    lForm.Font.Name := 'Tahoma';
    lForm.Font.Height := -11;
    lForm.ClientWidth := 320;
    lForm.ClientHeight := 210;
    lForm.Margins.SetBounds(3, 5, 7, 9);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Name := 'OddPanel';
    lPanel.Align := alTop;
    lPanel.Height := 51;

    lTitleLabel := TLabel.Create(lForm);
    lTitleLabel.Parent := lPanel;
    lTitleLabel.Name := 'AlignedTitleLbl';
    lTitleLabel.Align := alLeft;
    lTitleLabel.AutoSize := True;
    lTitleLabel.Caption := 'Command Bar Title';

    lChildBtn := TButton.Create(lForm);
    lChildBtn.Parent := lForm;
    lChildBtn.Name := 'Odd192Btn';
    lChildBtn.Caption := 'Apply';
    lChildBtn.Anchors := [akRight, akBottom];
    lChildBtn.SetBounds(17, 73, 91, 27);

    lOwnFontLabel := TLabel.Create(lForm);
    lOwnFontLabel.Parent := lForm;
    lOwnFontLabel.Name := 'OwnFont192Lbl';
    lOwnFontLabel.AutoSize := False;
    lOwnFontLabel.ParentFont := False;
    lOwnFontLabel.Font.Name := 'Tahoma';
    lOwnFontLabel.Font.Height := -11;
    lOwnFontLabel.Caption := 'Custom Font Label';
    lOwnFontLabel.SetBounds(13, 115, 137, 21);

    lForm.Visible := True;
    lForm.ScaleForPPI(192);
    // Apply odd bounds at 192 PPI so 192->144->192 would otherwise suffer MulDiv rounding drift.
    lChildBtn.SetBounds(17, 139, 173, 53);
    lOwnFontLabel.SetBounds(13, 219, 271, 41);

    lOrigFormBounds := lForm.BoundsRect;
    lOrigFormFontHeight := lForm.Font.Height;
    lOrigFormMarginLeft := lForm.Margins.Left;
    lOrigPanelBounds := lPanel.BoundsRect;
    lOrigTitleBounds := lTitleLabel.BoundsRect;
    lOrigChildBounds := lChildBtn.BoundsRect;
    lOrigLabelBounds := lOwnFontLabel.BoundsRect;
    lOrigLabelFontHeight := lOwnFontLabel.Font.Height;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"form.layoutCheck","form":"Layout192RestoreForm"}'));
      try
        AssertOk(lResponse);
        Assert.IsFalse(lResponse.GetValue<Boolean>('restoreIncomplete'));
        lFormEntry := lResponse.GetValue<TJSONArray>('forms').Items[0] as TJSONObject;
        lDrift := lFormEntry.GetValue<TJSONObject>('drift');
        Assert.IsFalse(lDrift.GetValue<Boolean>('drifted'),
          '192->144->192 default round trip must restore snapshot with drift.drifted = False: ' + lDrift.ToJSON);
        Assert.AreEqual(0, JsonInt(lDrift, 'fontHeight'));
        Assert.AreEqual(0, JsonInt(lDrift, 'controlDriftCount'));
        Assert.AreEqual(192, lForm.PixelsPerInch, 'Form PPI must restore to 192');
        Assert.AreEqual(lOrigFormFontHeight, lForm.Font.Height, 'Form Tahoma Font.Height must restore exactly');
        Assert.AreEqual(lOrigFormBounds.Width, lForm.Width, 'Form Width must restore exactly');
        Assert.AreEqual(lOrigFormBounds.Height, lForm.Height, 'Form Height must restore exactly');
        Assert.AreEqual(lOrigFormMarginLeft, Integer(lForm.Margins.Left), 'Form Margins.Left must restore exactly');
        Assert.AreEqual(lOrigPanelBounds.Left, lPanel.Left, 'Panel Left must restore exactly');
        Assert.AreEqual(lOrigPanelBounds.Top, lPanel.Top, 'Panel Top must restore exactly');
        Assert.AreEqual(lOrigPanelBounds.Width, lPanel.Width, 'Panel Width must restore exactly');
        Assert.AreEqual(lOrigPanelBounds.Height, lPanel.Height, 'Panel Height must restore exactly');
        Assert.AreEqual(lOrigTitleBounds.Left, lTitleLabel.Left, 'AlignedTitleLbl Left must restore exactly');
        Assert.AreEqual(lOrigTitleBounds.Top, lTitleLabel.Top, 'AlignedTitleLbl Top must restore exactly');
        Assert.AreEqual(lOrigTitleBounds.Width, lTitleLabel.Width, 'AlignedTitleLbl Width must restore exactly');
        Assert.AreEqual(lOrigTitleBounds.Height, lTitleLabel.Height, 'AlignedTitleLbl Height must restore exactly');
        Assert.AreEqual(lOrigChildBounds.Left, lChildBtn.Left, 'Odd192Btn Left must restore exactly');
        Assert.AreEqual(lOrigChildBounds.Top, lChildBtn.Top, 'Odd192Btn Top must restore exactly');
        Assert.AreEqual(lOrigChildBounds.Width, lChildBtn.Width, 'Odd192Btn Width must restore exactly');
        Assert.AreEqual(lOrigChildBounds.Height, lChildBtn.Height, 'Odd192Btn Height must restore exactly');
        Assert.AreEqual(lOrigLabelBounds.Left, lOwnFontLabel.Left, 'OwnFont192Lbl Left must restore exactly');
        Assert.AreEqual(lOrigLabelBounds.Top, lOwnFontLabel.Top, 'OwnFont192Lbl Top must restore exactly');
        Assert.AreEqual(lOrigLabelBounds.Width, lOwnFontLabel.Width, 'OwnFont192Lbl Width must restore exactly');
        Assert.AreEqual(lOrigLabelBounds.Height, lOwnFontLabel.Height, 'OwnFont192Lbl Height must restore exactly');
        Assert.AreEqual(lOrigLabelFontHeight, lOwnFontLabel.Font.Height,
          'OwnFont192Lbl Font.Height must restore exactly');
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormLayoutCheckRestoresAndReportsIncompleteWhenOnResizeRaises;
var
  i: Integer;
  lCtrlDrift: TJSONObject;
  lCtrlDrifts: TJSONArray;
  lDrift: TJSONObject;
  lForm: TBridgeLayoutCheckRaisingForm;
  lFormEntry: TJSONObject;
  lFoundRaisingDrift: Boolean;
  lOrigBounds: TRect;
  lOrigChildBounds: TRect;
  lOrigPpi: Integer;
  lOrigPreBounds: TRect;
  lResponse: TJSONObject;
begin
  lForm := TBridgeLayoutCheckRaisingForm.CreateNew(nil);
  try
    lForm.Visible := True;
    lOrigPpi := lForm.PixelsPerInch;
    lOrigBounds := lForm.BoundsRect;
    lOrigChildBounds := lForm.ChildButton.BoundsRect;
    lOrigPreBounds := lForm.PreGraphicControl.BoundsRect;
    lForm.RaiseOnNextResize := True;

    TAccessibilityAgentBridge.SetMutationEnabled(True);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"form.layoutCheck","form":"LayoutCheckRaisingForm","ppis":[192]}'));
      try
        AssertOk(lResponse);
        Assert.AreEqual(1, lForm.RaiseCount, 'OnResize should have raised once');
        Assert.IsTrue(lResponse.GetValue<Boolean>('restoreIncomplete'),
          'Top-level response must report restoreIncomplete when ScaleForPPI raises partway');
        Assert.Contains(JsonText(lResponse, 'error'), 'Simulated resize failure');

        lFormEntry := lResponse.GetValue<TJSONArray>('forms').Items[0] as TJSONObject;
        Assert.IsTrue(lFormEntry.GetValue<Boolean>('restoreIncomplete'),
          'Form entry must report restoreIncomplete');
        Assert.Contains(JsonText(lFormEntry, 'error'), 'Simulated resize failure');

        Assert.AreEqual(lOrigPpi, lForm.PixelsPerInch, 'Form PixelsPerInch must remain at original PPI');
        Assert.AreEqual(lOrigBounds.Width, lForm.Width, 'Form width must be restored after partial scale');
        Assert.AreEqual(lOrigChildBounds.Width, lForm.ChildButton.Width,
          'Child control width must be restored back from partial 192 PPI scaling');

        Assert.AreEqual(lOrigPreBounds.Left, lForm.PreGraphicControl.Left,
          'Pre-raise graphic control Left must be unwound back to original bounds');
        Assert.AreEqual(lOrigPreBounds.Top, lForm.PreGraphicControl.Top,
          'Pre-raise graphic control Top must be unwound back to original bounds');
        Assert.AreEqual(lOrigPreBounds.Width, lForm.PreGraphicControl.Width,
          'Pre-raise graphic control Width must be unwound back to original bounds');
        Assert.AreEqual(lOrigPreBounds.Height, lForm.PreGraphicControl.Height,
          'Pre-raise graphic control Height must be unwound back to original bounds');

        lDrift := lFormEntry.GetValue<TJSONObject>('drift');
        Assert.IsTrue(lDrift.GetValue<Boolean>('drifted'),
          'Raising control remains partially scaled and must be reported in drift');
        lCtrlDrifts := lDrift.GetValue<TJSONArray>('controls');
        lFoundRaisingDrift := False;
        for i := 0 to Pred(lCtrlDrifts.Count) do
        begin
          lCtrlDrift := lCtrlDrifts.Items[i] as TJSONObject;
          if JsonText(lCtrlDrift, 'control') = 'RaisingResizeCtrl' then
          begin
            lFoundRaisingDrift := True;
            Break;
          end;
        end;
        Assert.IsTrue(lFoundRaisingDrift,
          'drift.controls must include RaisingResizeCtrl (stays scaled after partial unwind): ' + lDrift.ToJSON);
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityAgentBridge.SetMutationEnabled(False);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormLayoutCheckSkipsOutsideInsideScrollingWinControl;
var
  i: Integer;
  lBeyondBtn: TButton;
  lEntry: TJSONObject;
  lFindings: TJSONArray;
  lForm: TForm;
  lFoundBeyondOutside: Boolean;
  lResponse: TJSONObject;
  lScrollBox: TScrollBox;
  lTopBtn: TButton;
begin
  lForm := TForm.CreateNew(nil);
  try
    lForm.Name := 'LayoutScrollBoxForm';
    lForm.AutoScroll := False;
    lForm.Scaled := True;
    lForm.ClientWidth := 300;
    lForm.ClientHeight := 220;

    lScrollBox := TScrollBox.Create(lForm);
    lScrollBox.Parent := lForm;
    lScrollBox.Name := 'ContentScrollBox';
    lScrollBox.SetBounds(10, 10, 140, 100);

    lTopBtn := TButton.Create(lForm);
    lTopBtn.Parent := lScrollBox;
    lTopBtn.Name := 'TopScrollBtn';
    lTopBtn.Caption := 'Top';
    lTopBtn.SetBounds(8, 8, 80, 24);

    lBeyondBtn := TButton.Create(lForm);
    lBeyondBtn.Parent := lScrollBox;
    lBeyondBtn.Name := 'BeyondScrollBtn';
    lBeyondBtn.Caption := 'Beyond';
    lBeyondBtn.SetBounds(8, 160, 180, 24);

    lForm.Visible := True;
    lScrollBox.VertScrollBar.Position := 40;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.layoutCheck","form":"LayoutScrollBoxForm","ppis":[]}'));
    try
      AssertOk(lResponse);
      lFindings := lResponse.GetValue<TJSONArray>('findings');
      for i := 0 to Pred(lFindings.Count) do
      begin
        lEntry := lFindings.Items[i] as TJSONObject;
        if JsonText(lEntry, 'kind') = 'OUTSIDE' then
        begin
          Assert.Fail('Unexpected OUTSIDE finding inside TScrollBox: ' + JsonText(lEntry, 'control'));
        end;
      end;
    finally
      lResponse.Free;
    end;

    lScrollBox.AutoScroll := False;
    lScrollBox.HorzScrollBar.Visible := False;
    lScrollBox.VertScrollBar.Visible := False;
    lScrollBox.VertScrollBar.Position := 0;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.layoutCheck","form":"LayoutScrollBoxForm","ppis":[]}'));
    try
      AssertOk(lResponse);
      lFindings := lResponse.GetValue<TJSONArray>('findings');
      lFoundBeyondOutside := False;
      for i := 0 to Pred(lFindings.Count) do
      begin
        lEntry := lFindings.Items[i] as TJSONObject;
        if (JsonText(lEntry, 'kind') = 'OUTSIDE') and (JsonText(lEntry, 'control') = 'BeyondScrollBtn') then
        begin
          lFoundBeyondOutside := True;
          Break;
        end;
      end;
      Assert.IsTrue(lFoundBeyondOutside,
        'TScrollBox with AutoScroll=False and hidden scroll bars must report OUTSIDE for BeyondScrollBtn');
    finally
      lResponse.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityAgentBridgeTests.FormLayoutCheckRejectsAmbiguousFormName;
var
  lFormA: TForm;
  lFormB: TForm;
  lResponse: TJSONObject;
begin
  lFormA := TForm.CreateNew(nil);
  lFormB := TForm.CreateNew(nil);
  try
    lFormA.Name := 'AmbiguousLayoutForm';
    lFormB.Name := 'AmbiguousLayoutForm';
    lFormA.Visible := True;
    lFormB.Visible := True;

    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.layoutCheck","form":"AmbiguousLayoutForm","ppis":[]}'));
    try
      AssertFailure(lResponse, 'ambiguous_form');
    finally
      lResponse.Free;
    end;
  finally
    lFormB.Free;
    lFormA.Free;
  end;
end;

procedure TBridgeDBGridScrollCounter.HandleScroll(aDataSet: TDataSet);
begin
  Inc(fScrollCount);
end;

function MaskCustomerFieldPolicy(aGrid: TCustomDBGrid; aColumn: TColumn; aField: TField): Boolean;
begin
  Result := (aField <> nil) and SameText(aField.FieldName, 'Name');
end;

procedure TAccessibilityAgentBridgeTests.DBGridControlInfoReadsVisibleBufferRowsWithoutScrolling;
var
  lCol: TColumn;
  lColumns: TJSONArray;
  lControl: TJSONObject;
  lDataSet: TClientDataSet;
  lDataSource: TDataSource;
  lForm: TForm;
  lGrid: TDBGrid;
  lGridRef: string;
  lMap: TJSONObject;
  lResponse: TJSONObject;
  lRow0: TJSONArray;
  lRow1: TJSONArray;
  lRow2: TJSONArray;
  lRows: TJSONArray;
  lScrollCounter: TBridgeDBGridScrollCounter;
  lState: TJSONObject;
  lValue: string;
begin
  lForm := TForm.CreateNew(nil);
  lScrollCounter := TBridgeDBGridScrollCounter.Create;
  try
    lForm.Name := 'DBGridTestForm';
    lForm.ClientWidth := 420;
    lForm.ClientHeight := 260;

    lDataSet := TClientDataSet.Create(lForm);
    lDataSet.FieldDefs.Add('Id', ftInteger);
    lDataSet.FieldDefs.Add('Name', ftString, 40);
    lDataSet.FieldDefs.Add('Pin', ftString, 16);
    lDataSet.CreateDataSet;
    lDataSet.FieldByName('Pin').EditMask := '!9999;1;_';

    lDataSet.AppendRecord([1, 'Alice', '1111']);
    lDataSet.AppendRecord([2, 'Bob', '2222']);
    lDataSet.AppendRecord([3, 'Cara', '3333']);
    lDataSet.First;

    lDataSource := TDataSource.Create(lForm);
    lDataSource.DataSet := lDataSet;

    lGrid := TDBGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Name := 'CustomersGrid';
    lGrid.SetBounds(10, 10, 400, 220);
    lGrid.DataSource := lDataSource;

    lCol := lGrid.Columns.Add;
    lCol.FieldName := 'Id';
    lCol.Title.Caption := 'ID';
    lCol := lGrid.Columns.Add;
    lCol.FieldName := 'Name';
    lCol.Title.Caption := 'Customer';
    lCol := lGrid.Columns.Add;
    lCol.FieldName := 'Pin';
    lCol.Title.Caption := 'PIN';

    lForm.Visible := True;
    lGrid.HandleNeeded;

    lDataSet.RecNo := 2;
    lDataSet.BeforeScroll := lScrollCounter.HandleScroll;
    lDataSet.AfterScroll := lScrollCounter.HandleScroll;

    lMap := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"form.map","target":"name","name":"DBGridTestForm","detail":"geometry"}'));
    try
      AssertOk(lMap);
      lGridRef := ControlRefByName(lMap, 'CustomersGrid');
      Assert.AreNotEqual('', lGridRef, 'CustomersGrid must be present in form.map');
    finally
      lMap.Free;
    end;

    // Default read: column titles, 3 visible rows, currentRow=1, Pin masked, zero dataset scrolling.
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lGridRef + '"}'));
    try
      AssertOk(lResponse);
      lControl := lResponse.GetValue<TJSONObject>('control');
      Assert.AreEqual('DataGrid', JsonText(lControl, 'uiaControlType'));
      Assert.IsTrue(lControl.GetValue<Boolean>('isPassword'), 'Grid with EditMask field must report isPassword');

      lState := lControl.GetValue<TJSONObject>('state');
      lColumns := lState.GetValue<TJSONArray>('columns');
      Assert.AreEqual(3, lColumns.Count);
      Assert.AreEqual('ID', lColumns.Items[0].Value);
      Assert.AreEqual('Customer', lColumns.Items[1].Value);
      Assert.AreEqual('PIN', lColumns.Items[2].Value);

      lRows := lState.GetValue<TJSONArray>('rows');
      Assert.AreEqual(3, lRows.Count);
      lRow0 := lRows.Items[0] as TJSONArray;
      lRow1 := lRows.Items[1] as TJSONArray;
      lRow2 := lRows.Items[2] as TJSONArray;
      Assert.AreEqual('1', lRow0.Items[0].Value);
      Assert.AreEqual('Alice', lRow0.Items[1].Value);
      Assert.AreEqual('', lRow0.Items[2].Value, 'Masked PIN column must be redacted by default');
      Assert.AreEqual('2', lRow1.Items[0].Value);
      Assert.AreEqual('Bob', lRow1.Items[1].Value);
      Assert.AreEqual('', lRow1.Items[2].Value);
      Assert.AreEqual('3', lRow2.Items[0].Value);
      Assert.AreEqual('Cara', lRow2.Items[1].Value);
      Assert.AreEqual('', lRow2.Items[2].Value);

      Assert.AreEqual(1, JsonInt(lState, 'currentRow'));

      lValue := JsonText(lControl, 'value');
      Assert.IsTrue(lValue.StartsWith('ID'#9'Customer'#9'PIN'#10'1'#9'Alice'#9),
        'Tab-separated value must start with titles and first row: ' + lValue);
      Assert.IsFalse(lValue.Contains('1111'), 'Default value must not leak masked PIN');
      Assert.IsFalse(lValue.Contains('2222'), 'Default value must not leak masked PIN');
      Assert.IsFalse(lValue.Contains('3333'), 'Default value must not leak masked PIN');
    finally
      lResponse.Free;
    end;
    Assert.AreEqual(2, lDataSet.RecNo, 'Reading DBGrid must not change dataset RecNo');
    Assert.AreEqual(0, lScrollCounter.ScrollCount, 'Reading DBGrid must not scroll the dataset');

    // Request-local includeMaskedText opt-in exposes masked PIN values.
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lGridRef + '","includeMaskedText":true}'));
    try
      AssertOk(lResponse);
      lControl := lResponse.GetValue<TJSONObject>('control');
      lState := lControl.GetValue<TJSONObject>('state');
      lRows := lState.GetValue<TJSONArray>('rows');
      Assert.AreEqual('1111', (lRows.Items[0] as TJSONArray).Items[2].Value);
      Assert.AreEqual('2222', (lRows.Items[1] as TJSONArray).Items[2].Value);
      Assert.AreEqual('3333', (lRows.Items[2] as TJSONArray).Items[2].Value);
      Assert.IsTrue(JsonText(lControl, 'value').Contains('2222'));
    finally
      lResponse.Free;
    end;
    Assert.AreEqual(2, lDataSet.RecNo);
    Assert.AreEqual(0, lScrollCounter.ScrollCount);

    // Host field mask policy also masks matching columns.
    TAccessibilityDBGridBridge.RegisterFieldMaskPolicy(MaskCustomerFieldPolicy);
    try
      lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
        '{"cmd":"control.info","ref":"' + lGridRef + '"}'));
      try
        AssertOk(lResponse);
        lControl := lResponse.GetValue<TJSONObject>('control');
        lRows := lControl.GetValue<TJSONObject>('state').GetValue<TJSONArray>('rows');
        Assert.AreEqual('', (lRows.Items[0] as TJSONArray).Items[1].Value,
          'Host-marked protected column must be redacted');
      finally
        lResponse.Free;
      end;
    finally
      TAccessibilityDBGridBridge.RegisterFieldMaskPolicy(nil);
    end;

    // Closed dataset returns empty rows and currentRow=-1 without error.
    lDataSet.BeforeScroll := nil;
    lDataSet.AfterScroll := nil;
    lDataSet.Close;
    lResponse := JsonObjectFrom(TAccessibilityAgentBridge.Execute(
      '{"cmd":"control.info","ref":"' + lGridRef + '"}'));
    try
      AssertOk(lResponse);
      lControl := lResponse.GetValue<TJSONObject>('control');
      lState := lControl.GetValue<TJSONObject>('state');
      Assert.AreEqual(0, lState.GetValue<TJSONArray>('rows').Count);
      Assert.AreEqual(-1, JsonInt(lState, 'currentRow'));
      Assert.AreEqual('', JsonText(lControl, 'value'));
    finally
      lResponse.Free;
    end;
  finally
    lScrollCounter.Free;
    lForm.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityAgentBridgeTests);

end.
