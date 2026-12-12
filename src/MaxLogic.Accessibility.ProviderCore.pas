unit MaxLogic.Accessibility.ProviderCore;

interface

uses
  System.Classes, System.Generics.Collections, System.Variants, Winapi.ActiveX, Winapi.Windows,
  MaxLogic.Accessibility.UIAutomationCore;

const
  UIA_E_ELEMENTNOTENABLED = HResult($80040200);
  UIA_E_ELEMENTNOTAVAILABLE = HResult($80040201);
  UIA_E_INVALIDOPERATION = HResult($80131509);
  UIA_E_NOTSUPPORTED = HResult($80040204);

function CurrentThreadIsSta: Boolean;

type
  IAccessibilityUiaApi = interface
    ['{0D97D749-B366-42C6-BF8B-6418D3931A0A}']
    function ClientsAreListening: Boolean;
    function DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
    function HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
    function RaiseAutomationEvent(const aProvider: IRawElementProviderSimple; aEventId: EVENTID): HRESULT;
    function RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID;
      const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
    function RaiseNotification(const aProvider: IRawElementProviderSimple; aNotificationKind: NotificationKind;
      aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
      const aActivityId: WideString): HRESULT;
    function RaiseStructureChanged(const aProvider: IRawElementProviderSimple; aStructureChangeType: StructureChangeType;
      const aRuntimeId: TArray<Integer>): HRESULT;
    function ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
      const aProvider: IRawElementProviderSimple): LRESULT;
  end;

  IAccessibilityProviderNode = interface
    ['{7D1F126D-C0E6-4422-80FE-912A0AC61222}']
    procedure AddChild(const aChild: IAccessibilityProviderNode);
    procedure Disconnect;
    function FragmentProvider: IRawElementProviderFragment;
    function IsDisconnected: Boolean;
    function RawElementProvider: IRawElementProviderSimple;
    procedure SetProperty(aPropertyId: PROPERTYID; const aValue: OleVariant);
  end;

  IAccessibilityProviderNodeInternal = interface
    ['{DA516143-0A60-4B0C-BF3D-7897E9FA5AF0}']
    function ProviderObject: TObject;
  end;

  IAccessibilityMsaaWrapperDetachInternal = interface
    ['{D7E6A3B1-2B4C-4F9A-9D81-7A6E5C3B2F10}']
    procedure DetachFromDisconnectedProvider;
  end;

  IAccessibilityProviderMsaaDisconnectInternal = interface
    ['{7E3D89A4-2F6C-4D5A-9B18-8A4C6E3F10B2}']
    procedure RegisterMsaaWrapper(aWrapper: TInterfacedObject);
    procedure UnregisterMsaaWrapper(aWrapper: TInterfacedObject);
  end;

  IAccessibilityProviderHierarchyInternal = interface
    ['{C5218702-CC97-4F05-A319-997E41FA26AC}']
    function ChildIndexOf(const aChild: IAccessibilityProviderNode): Integer;
    procedure DetachFromParent(aDisconnect: Boolean);
    procedure InsertChildAt(aIndex: Integer; const aChild: IAccessibilityProviderNode);
  end;

  IAccessibilityProviderNativeWindow = interface
    ['{FD5C427A-0B84-441D-9398-1DFA3788A584}']
    function NativeWindowHandle: HWND;
  end;

  IAccessibilityProviderDirectAccess = interface
    ['{962B6E10-54B5-4F13-95EA-0DF6E2143395}']
    function SupportsPatternDirect(aPatternId: PATTERNID): Boolean;
    function TryGetIntegerProperty(aPropertyId: PROPERTYID; out aValue: Integer): Boolean;
    function TryGetNativeWindowHandle(out aValue: HWND): Boolean;
    function TryGetStringProperty(aPropertyId: PROPERTYID; out aValue: string): Boolean;
    function TryGetValueText(out aValue: string): Boolean;
  end;

  IAccessibilityProviderGeometryAccess = interface
    ['{B49967A9-3BD6-48DB-9075-66331A5BB61C}']
    function TryGetBoundingRectangle(out aValue: UiaRect): Boolean;
  end;

  IAccessibilityProviderSpeechAccess = interface
    ['{3AA71304-A8B5-466E-B05B-49D13B102E1F}']
    function TryGetSpeechProperties(out aName: string; out aValueText: string; out aHelpText: string): Boolean;
  end;

  IAccessibilityProviderChildAccess = interface
    ['{A69455DC-A28F-4195-8549-524B7B76D672}']
    function DirectChildAt(aIndex: Integer; out aProvider: IRawElementProviderSimple): HResult;
    function DirectChildCount(out aCount: Integer): HResult;
  end;

  IAccessibilityFocusedItemProvider = interface
    ['{FFE47D9F-23E1-4E9C-8CD9-CA67E5E3E22B}']
    function TryGetFocusedItem(out aProvider: IRawElementProviderSimple; out aName: string): Boolean;
  end;

  IAccessibilityProviderRootAccess = interface
    ['{3C3B52F9-8A8E-44A9-A365-5BA77D3E40CB}']
    function DirectElementProviderFromPoint(aX: Double; aY: Double; out aProvider: IRawElementProviderSimple):
      HResult;
  end;

  // A client request can obtain an application name without changing internal property snapshots.
  IAccessibilityOnDemandName = interface
    ['{19FE386B-A986-47A4-9B94-2E21E4AD1EFF}']
    function TryGetOnDemandName(out aName: string): Boolean;
  end;

  TAccessibilityProviderNode = class(TInterfacedObject, IAccessibilityProviderNode,
    IAccessibilityProviderNodeInternal, IAccessibilityProviderMsaaDisconnectInternal,
    IAccessibilityProviderHierarchyInternal, IAccessibilityProviderNativeWindow,
    IAccessibilityProviderDirectAccess, IAccessibilityProviderGeometryAccess, IAccessibilityProviderSpeechAccess,
    IAccessibilityProviderChildAccess, IRawElementProviderSimple, IRawElementProviderFragment)
  private
    fApi: IAccessibilityUiaApi;
    fAutomationIdProperty: string;
    fBoolPropsPresent: Byte;
    fBoolPropsValue: Byte;
    fChildNodes: TArray<TAccessibilityProviderNode>;
    fChildren: TList<IAccessibilityProviderNode>;
    fChildrenPreparedForNavigation: Boolean;
    fClassNameProperty: string;
    fControlTypeProperty: Integer;
    fDisconnected: Boolean;
    fDisconnectingUiaProvider: Boolean;
    fDisconnectNotificationPending: Boolean;
    fExposedToUia: Boolean;
    fFrameworkIdProperty: string;
    fFragmentRootNode: TAccessibilityProviderNode;
    fHasAutomationIdProperty: Boolean;
    fHostProviderCacheResult: HResult;
    fHostProviderCacheValid: Boolean;
    fHostRawElementProvider: IRawElementProviderSimple;
    fHasClassNameProperty: Boolean;
    fHasControlTypeProperty: Boolean;
    fHasFrameworkIdProperty: Boolean;
    fHasHelpTextProperty: Boolean;
    fHasItemStatusProperty: Boolean;
    fHasItemTypeProperty: Boolean;
    fHasNameProperty: Boolean;
    fHelpTextProperty: string;
    fHwnd: HWND;
    fInlineRuntimeId: array[0..3] of Integer;
    fInlineRuntimeIdLength: Byte;
    fItemStatusProperty: string;
    fItemTypeProperty: string;
    fMsaaChildrenAreVirtual: Boolean;
    fMsaaWrapper: TInterfacedObject;
    fMsaaWrappers: TList<TInterfacedObject>;
    fNameProperty: string;
    fNativeWindowOwner: TComponent;
    fOnDemandNameState: Byte;
    fOwnerLink: TComponent;
    fOverrideNativeProvider: Boolean;
    fParent: TAccessibilityProviderNode;
    fParentIndex: Integer;
    fPublishNativeWindowHandle: Boolean;
    fProperties: TDictionary<PROPERTYID, OleVariant>;
    fRuntimeId: TArray<Integer>;
    fUseHostRawElementProvider: Boolean;
    class function FromNode(const aNode: IAccessibilityProviderNode): TAccessibilityProviderNode; static;
    function BuildChildRemovalFlags(const aChildren: TArray<IAccessibilityProviderNode>;
      out aRemovedCount: Integer): TArray<Boolean>;
    function ChildCount: Integer;
    function ChildIndex(aChild: TAccessibilityProviderNode): Integer;
    function ChildProviderAt(aIndex: Integer): IAccessibilityProviderNode;
    procedure ClearHostProviderCache;
    procedure ClearRemovedChildParents(const aChildNodes: TArray<TAccessibilityProviderNode>; aCount: Integer;
      const aRemovalFlags: TArray<Boolean>);
    function CreateRetainedChildren(const aRemovalFlags: TArray<Boolean>; aRemovedCount: Integer;
      out aRetainedNodes: TArray<TAccessibilityProviderNode>): TList<IAccessibilityProviderNode>;
    function CreateRuntimeIdSafeArray: PSafeArray;
    procedure DeleteChildNodeAt(aIndex: Integer);
    procedure DetachChildrenFromParentDestruction;
    procedure DetachFromParentDestruction;
    procedure DisconnectMsaaWrappers;
    function EnsureChildren: TList<IAccessibilityProviderNode>;
    procedure FinalizeRemovedChildren(aChildren: TList<IAccessibilityProviderNode>;
      const aChildNodes: TArray<TAccessibilityProviderNode>; const aRemovalFlags: TArray<Boolean>;
      aDisconnect: Boolean);
    function FragmentRootNode: TAccessibilityProviderNode;
    function FragmentRootNodeCachedOrComputed: TAccessibilityProviderNode;
    procedure InsertChildNodeEntry(aIndex: Integer; aChild: TAccessibilityProviderNode; aNewCount: Integer);
    procedure MarkDisconnectedRecursive;
    procedure NotifyDisconnectedRecursive(var aFirstException: TObject);
    procedure RegisterMsaaWrapper(aWrapper: TInterfacedObject);
    procedure UnregisterMsaaWrapper(aWrapper: TInterfacedObject);
    class procedure RaiseCapturedException(var aException: TObject); static;
    procedure RefreshChildIndexesFrom(aStartIndex: Integer);
    procedure RemoveFallbackProperty(aPropertyId: PROPERTYID);
    procedure SetOwnerLink(aOwnerLink: TComponent);
    procedure SetFallbackProperty(aPropertyId: PROPERTYID; const aValue: OleVariant);
    procedure SetTypedBooleanProperty(aPropertyId: PROPERTYID; aMask: Byte; const aValue: OleVariant);
    procedure SetTypedIntegerProperty(aPropertyId: PROPERTYID; const aValue: OleVariant; var aStorage: Integer;
      var aHasStorage: Boolean);
    procedure SetTypedStringProperty(aPropertyId: PROPERTYID; const aValue: OleVariant; var aStorage: string;
      var aHasStorage: Boolean);
    function TryGetFallbackProperty(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean;
    function TryGetStoredPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean;
    function TryGetPropertyValueDirect(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean;
    procedure UpdateFragmentRootCacheRecursive(aNearestRoot: TAccessibilityProviderNode);
  protected
    constructor CreateNode(const aRuntimeId: array of Integer; aHwnd: HWND; const aApi: IAccessibilityUiaApi; //PALOFF WARN43 protected construction enforces provider factories
      aOwner: TComponent); virtual;
    procedure AssignApiRecursive(const aApi: IAccessibilityUiaApi);
    function BoundaryMessageIsProtected: Boolean; virtual;
    function CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean; virtual;
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; virtual;
    function DoGetHitTestRectangle(out aValue: UiaRect): Boolean; virtual;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; virtual;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; virtual;
    function DoSetFocus: HResult; virtual;
    function ExistingChildCount: Integer;
    procedure RefreshNativeWindowHandle(aHwnd: HWND);
    function ExistingChildProviderAt(aIndex: Integer): IAccessibilityProviderNode;
    function FindDescendantFromPoint(aX: Double; aY: Double; out aProvider: IRawElementProviderFragment): Boolean;
    function HasCurrentChildIndex(aChild: TAccessibilityProviderNode): Boolean;
    procedure InsertChildNode(aIndex: Integer; const aChild: IAccessibilityProviderNode);
    procedure InsertChildIntoList(aChildren: TList<IAccessibilityProviderNode>; aIndex: Integer;
      const aChild: IAccessibilityProviderNode); virtual;
    function ParentRawElementProvider: IRawElementProviderSimple;
    function IsHostedFragmentRoot: Boolean; virtual;
    procedure PrepareForOwnerDisconnect; virtual;
    procedure PrepareChildrenForNavigation; virtual;
    procedure RemoveChildNode(const aChild: IAccessibilityProviderNode; aDisconnect: Boolean);
    procedure RemoveChildNodes(const aChildren: TArray<IAccessibilityProviderNode>; aDisconnect: Boolean);
    function RemoveChildNodesByIndexFlags(const aRemovalFlags: TArray<Boolean>;
      aRemovedCount: Integer; aDisconnect: Boolean): Boolean;
    procedure SetMsaaChildrenAreVirtual;
    procedure SetOverrideNativeProvider(aValue: Boolean);
    procedure SetPublishNativeWindowHandle(aValue: Boolean);
    procedure SetUseHostRawElementProvider(aValue: Boolean);
    // Built-in window-backed fragments opt in before an HWND exists. The manager binds it on WM_NCCREATE.
    property NativeWindowOwner: TComponent read fNativeWindowOwner write fNativeWindowOwner;
  public
    destructor Destroy; override;
    procedure AddChild(const aChild: IAccessibilityProviderNode);
    function ChildIndexOf(const aChild: IAccessibilityProviderNode): Integer;
    procedure DetachFromParent(aDisconnect: Boolean);
    procedure Disconnect;
    function DirectChildAt(aIndex: Integer; out aProvider: IRawElementProviderSimple): HResult;
    function DirectChildCount(out aCount: Integer): HResult;
    function FragmentProvider: IRawElementProviderFragment;
    function Get_BoundingRectangle(out aRetVal: UiaRect): HResult; stdcall;
    function Get_FragmentRoot(out aRetVal: IRawElementProviderFragmentRoot): HResult; stdcall;
    function Get_HostRawElementProvider(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_ProviderOptions(out aRetVal: ProviderOptions): HResult; stdcall;
    function GetEmbeddedFragmentRoots(out aRetVal: PSafeArray): HResult; stdcall;
    function GetPatternProvider(aPatternId: PATTERNID; out aRetVal: IUnknown): HResult; stdcall;
    function GetPropertyValue(aPropertyId: PROPERTYID; out aRetVal: OleVariant): HResult; stdcall;
    function GetRuntimeId(out aRetVal: PSafeArray): HResult; stdcall;
    function IsDisconnected: Boolean; virtual;
    procedure ReportBoundaryException(const aBoundary: string; aError: TObject);
    procedure InsertChildAt(aIndex: Integer; const aChild: IAccessibilityProviderNode);
    function Navigate(aDirection: NavigateDirection; out aRetVal: IRawElementProviderFragment): HResult; stdcall;
    function NativeWindowHandle: HWND;
    function ProviderObject: TObject;
    function RawElementProvider: IRawElementProviderSimple;
    function SemanticChildIndex(const aChild: IRawElementProviderSimple): Integer;
    function SemanticParentProvider: IRawElementProviderSimple;
    property MsaaChildrenAreVirtual: Boolean read fMsaaChildrenAreVirtual;
    function SetFocus: HResult; stdcall;
    function SupportsPatternDirect(aPatternId: PATTERNID): Boolean;
    procedure SetBooleanProperty(aPropertyId: PROPERTYID; aValue: Boolean);
    procedure SetIntegerProperty(aPropertyId: PROPERTYID; aValue: Integer);
    procedure SetProperty(aPropertyId: PROPERTYID; const aValue: OleVariant);
    procedure SetStringProperty(aPropertyId: PROPERTYID; const aValue: string);
    function TryGetBooleanProperty(aPropertyId: PROPERTYID; out aValue: Boolean): Boolean;
    function TryGetIntegerProperty(aPropertyId: PROPERTYID; out aValue: Integer): Boolean;
    function TryGetBoundingRectangle(out aValue: UiaRect): Boolean;
    function TryGetNativeWindowHandle(out aValue: HWND): Boolean;
    function TryGetScreenScaleWindow(out aWindow: HWND): Boolean;
    function TryGetStringProperty(aPropertyId: PROPERTYID; out aValue: string): Boolean;
    function TryGetSpeechProperties(out aName: string; out aValueText: string; out aHelpText: string): Boolean;
    function TryGetValueText(out aValue: string): Boolean; virtual;
  end;

  // A child HWND owns its UIA fragment while remaining in the form's semantic tree.
  TAccessibilityHostedFragmentRoot = class abstract(TAccessibilityProviderNode, IRawElementProviderFragmentRoot)
  protected
    constructor CreateNode(const aRuntimeId: array of Integer; aHwnd: HWND; const aApi: IAccessibilityUiaApi; //PALOFF WARN43 protected construction enforces provider factories
      aOwner: TComponent); override;
    function IsHostedFragmentRoot: Boolean; override;
  public
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; virtual; stdcall; abstract;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; virtual; stdcall; abstract;
    function SemanticParent: IRawElementProviderSimple;
  end;

  TAccessibilityProviderRoot = class(TAccessibilityProviderNode, IAccessibilityProviderRootAccess,
    IRawElementProviderFragmentRoot)
  protected
    function DoElementProviderFromPoint(aX: Double; aY: Double; out aProvider: IRawElementProviderFragment): HResult;
      virtual;
    function DoGetFocus(out aProvider: IRawElementProviderFragment): HResult; virtual;
  public
    function DirectElementProviderFromPoint(aX: Double; aY: Double; out aProvider: IRawElementProviderSimple):
      HResult;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment): HResult;
      stdcall;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; stdcall;
  end;

  TAccessibilityProviderFactory = record
  public
    class function CreateFragment(const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi = nil;
      aOwner: TComponent = nil): IAccessibilityProviderNode; static;
    class function CreateRoot(const aRuntimeId: array of Integer; aHwnd: HWND = 0;
      const aApi: IAccessibilityUiaApi = nil; aOwner: TComponent = nil): IAccessibilityProviderNode; static;
  end;

  TAccessibilityProviderEvents = record
  public
    class procedure BeginEventBatch; static;
    class procedure BeginEventBatchWithKnownClientState(aClientsAreListening: Boolean); static;
    class function ClientsAreListening(const aApi: IAccessibilityUiaApi = nil): Boolean; static;
    class procedure EndEventBatch; static;
    class function RaiseAutomationEvent(const aProvider: IRawElementProviderSimple; aEventId: EVENTID;
      const aApi: IAccessibilityUiaApi = nil): Boolean; static;
    class function RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID;
      const aOldValue: OleVariant; const aNewValue: OleVariant; const aApi: IAccessibilityUiaApi = nil): Boolean; static;
    class function RaiseNotification(const aProvider: IRawElementProviderSimple; aNotificationKind: NotificationKind;
      aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString; const aActivityId: WideString;
      const aApi: IAccessibilityUiaApi = nil): Boolean; static;
    class function RaiseNotificationResult(const aProvider: IRawElementProviderSimple;
      aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
      const aActivityId: WideString; const aApi: IAccessibilityUiaApi): HResult; static;
    class function RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
      aStructureChangeType: StructureChangeType; const aRuntimeId: array of Integer;
      const aApi: IAccessibilityUiaApi = nil): Boolean; static;
  end;

  TAccessibilityProviderWindowMessages = record
  public
    class function TryHandleGetObject(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
      const aProvider: IRawElementProviderSimple; const aApi: IAccessibilityUiaApi;
      out aResult: LRESULT): Boolean; static;
  end;

  TAccessibilityProviderCoreInternals = record
  public
    class function CreateProviderSafeArray(const aProvider: IRawElementProviderSimple): PSafeArray; overload; static;
    class function CreateProviderSafeArray(const aProviders: TList<IRawElementProviderSimple>;
      out aRetVal: PSafeArray): HResult; overload; static;
    class function LiveNodeCount: Integer; static;
    class procedure MarkProviderExposedToUia(const aProvider: IUnknown); static;
    class procedure MarkVariantProviderExposedToUia(const aValue: OleVariant); static;
    class procedure SetDefaultUiaApiOverride(const aApi: IAccessibilityUiaApi); static;
  end;

procedure LogProviderBoundaryException(const aProvider: IRawElementProviderSimple;
  const aBoundary: string; aError: TObject);

implementation

uses
  System.Diagnostics, System.SysUtils, System.Win.ComObj,
  Vcl.Controls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.WindowMessages;

type
  TAccessibilityUiaApi = class(TInterfacedObject, IAccessibilityUiaApi)
  public
    function ClientsAreListening: Boolean;
    function DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
    function HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
    function RaiseAutomationEvent(const aProvider: IRawElementProviderSimple; aEventId: EVENTID): HRESULT;
    function RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID;
      const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
    function RaiseNotification(const aProvider: IRawElementProviderSimple; aNotificationKind: NotificationKind;
      aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
      const aActivityId: WideString): HRESULT;
    function RaiseStructureChanged(const aProvider: IRawElementProviderSimple; aStructureChangeType: StructureChangeType;
      const aRuntimeId: TArray<Integer>): HRESULT;
    function ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
      const aProvider: IRawElementProviderSimple): LRESULT;
  end;

  TAccessibilityProviderOwnerLink = class(TComponent)
  private
    fOwnerComponent: TComponent;
    fProvider: TAccessibilityProviderNode;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(aOwnerComponent: TComponent; aProvider: TAccessibilityProviderNode); reintroduce;
    destructor Destroy; override;
  end;

var
  gDefaultUiaApi: IAccessibilityUiaApi;
  gDefaultUiaApiOverride: IAccessibilityUiaApi;
  gLiveProviderNodeCount: Integer;

threadvar
  gEventBatchClientsAreListening: Boolean;
  gEventBatchDepth: Integer;
  gEventBatchHasClientsAreListening: Boolean;
  gHostProviderBypassHwnd: HWND;

function CurrentThreadIsSta: Boolean;
var
  lApartmentType: Integer;
  lApartmentQualifier: Integer;
begin
  Result := Succeeded(CoGetApartmentType(lApartmentType, lApartmentQualifier)) and
    ((lApartmentType = APTTYPE_STA) or (lApartmentType = APTTYPE_MAINSTA));
end;

procedure StartProviderBoundaryTiming(const aMethodName: string; out aStopwatch: TStopwatch;
  out aMetricsEnabled: Boolean);
begin
  TAccessibilityDiagnostics.CheckProviderThread(aMethodName);
  aMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if aMetricsEnabled then
  begin
    aStopwatch := TStopwatch.StartNew;
  end;
end;

procedure FinishProviderBoundaryTiming(aCall: TAccessibilityProviderBoundaryCall; const aStopwatch: TStopwatch;
  aMetricsEnabled: Boolean);
begin
  if aMetricsEnabled then
  begin
    TAccessibilityDiagnostics.RecordProviderBoundaryCall(aCall, aStopwatch.ElapsedTicks);
  end;
end;

function DirectStatePropertyForPattern(aPatternId: PATTERNID; out aPropertyId: PROPERTYID): Boolean;
begin
  Result := True;
  case aPatternId of
    UIA_SelectionItemPatternId:
      aPropertyId := UIA_SelectionItemIsSelectedPropertyId;
    UIA_TogglePatternId:
      aPropertyId := UIA_ToggleToggleStatePropertyId;
  else
    aPropertyId := 0;
    Result := False;
  end;
end;

procedure CopyRuntimeIdBlock(const aRuntimeId: array of Integer; var aTarget: TArray<Integer>);
begin
  SetLength(aTarget, Length(aRuntimeId));
  if Length(aRuntimeId) > 0 then
  begin
    Move(aRuntimeId[0], aTarget[0], Length(aRuntimeId) * SizeOf(Integer));
    TAccessibilityDiagnostics.RecordProviderRuntimeIdBlockCopy(Length(aRuntimeId));
  end;
end;

function CopyRuntimeId(const aRuntimeId: array of Integer): TArray<Integer>;
begin
  CopyRuntimeIdBlock(aRuntimeId, Result);
end;

function DefaultUiaApi: IAccessibilityUiaApi;
begin
  if gDefaultUiaApiOverride <> nil then
  begin
    Exit(gDefaultUiaApiOverride);
  end;

  if gDefaultUiaApi = nil then
  begin
    gDefaultUiaApi := TAccessibilityUiaApi.Create;
  end;

  Result := gDefaultUiaApi;
end;

class function TAccessibilityProviderCoreInternals.CreateProviderSafeArray(
  const aProvider: IRawElementProviderSimple): PSafeArray;
var
  lData: Pointer;
  lUnknown: IUnknown;
begin
  if aProvider = nil then
  begin
    Exit(SafeArrayCreateVector(VT_UNKNOWN, 0, 0));
  end;

  Result := SafeArrayCreateVector(VT_UNKNOWN, 0, 1);
  if Result = nil then
  begin
    Exit;
  end;

  lData := nil;
  if (SafeArrayAccessData(Result, lData) <> S_OK) or (lData = nil) then
  begin
    SafeArrayDestroy(Result);
    Result := nil;
    Exit;
  end;

  try
    MarkProviderExposedToUia(aProvider);
    lUnknown := aProvider as IUnknown;
    PPointer(lData)^ := Pointer(lUnknown);
    lUnknown._AddRef;
  finally
    SafeArrayUnaccessData(Result);
  end;
end;

class function TAccessibilityProviderCoreInternals.CreateProviderSafeArray(
  const aProviders: TList<IRawElementProviderSimple>; out aRetVal: PSafeArray): HResult;
var
  lArray: PSafeArray;
  lCount: Integer;
  lData: Pointer;
  lElement: PPointer;
  lProvider: IRawElementProviderSimple;
begin
  aRetVal := nil;
  lCount := 0;
  if aProviders <> nil then
  begin
    lCount := aProviders.Count;
  end;

  lArray := SafeArrayCreateVector(VT_UNKNOWN, 0, lCount);
  if lArray = nil then
  begin
    Exit(E_OUTOFMEMORY);
  end;
  try
    if (aProviders <> nil) and (lCount > 0) then
    begin
      Result := SafeArrayAccessData(lArray, lData);
      if Failed(Result) then
      begin
        Exit;
      end;
      try
        lElement := PPointer(lData);
        for lProvider in aProviders do
        begin
          MarkProviderExposedToUia(lProvider);
          lProvider._AddRef;
          lElement^ := Pointer(lProvider);
          Inc(lElement);
        end;
      finally
        SafeArrayUnaccessData(lArray);
      end;
    end;
    aRetVal := lArray;
    lArray := nil;
    Result := S_OK;
  finally
    if lArray <> nil then
    begin
      SafeArrayDestroy(lArray);
    end;
  end;
end;

class function TAccessibilityProviderCoreInternals.LiveNodeCount: Integer;
begin
  Result := AtomicCmpExchange(gLiveProviderNodeCount, 0, 0);
end;

class procedure TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(const aProvider: IUnknown);
var
  lInternal: IAccessibilityProviderNodeInternal;
begin
  if (aProvider <> nil) and Supports(aProvider, IAccessibilityProviderNodeInternal, lInternal) and
    (lInternal.ProviderObject is TAccessibilityProviderNode) then
  begin
    TAccessibilityProviderNode(lInternal.ProviderObject).fExposedToUia := True;
  end;
end;

class procedure TAccessibilityProviderCoreInternals.MarkVariantProviderExposedToUia(const aValue: OleVariant);
var
  lUnknown: IUnknown;
begin
  if (TVarData(aValue).VType = varUnknown) and (TVarData(aValue).VUnknown <> nil) then
  begin
    lUnknown := IUnknown(TVarData(aValue).VUnknown);
    MarkProviderExposedToUia(lUnknown);
  end;
end;

class procedure TAccessibilityProviderCoreInternals.SetDefaultUiaApiOverride(const aApi: IAccessibilityUiaApi);
begin
  gDefaultUiaApiOverride := aApi;
end;

function ResolveApi(const aApi: IAccessibilityUiaApi): IAccessibilityUiaApi;
begin
  Result := aApi;
  if Result = nil then
  begin
    Result := DefaultUiaApi;
  end;
end;

function ResolveEventApiAndCheckClientsAreListening(const aApi: IAccessibilityUiaApi;
  out aResolvedApi: IAccessibilityUiaApi): Boolean;
begin
  aResolvedApi := ResolveApi(aApi);
  if gEventBatchDepth <= 0 then
  begin
    Exit(aResolvedApi.ClientsAreListening);
  end;

  if not gEventBatchHasClientsAreListening then
  begin
    gEventBatchClientsAreListening := aResolvedApi.ClientsAreListening;
    gEventBatchHasClientsAreListening := True;
  end;

  Result := gEventBatchClientsAreListening;
end;

function SignedDWordHex(aValue: Int64): string;
var
  lRawValue: Int64;
begin
  lRawValue := aValue and $00000000FFFFFFFF;
  Result := IntToHex(lRawValue, 8);
end;

function UiaRectContainsPoint(const aRect: UiaRect; aX: Double; aY: Double): Boolean;
begin
  Result := (aRect.Width > 0) and (aRect.Height > 0) and (aX >= aRect.Left) and (aY >= aRect.Top) and
    (aX < aRect.Left + aRect.Width) and (aY < aRect.Top + aRect.Height);
end;

const
  cBoolPropIsControlElement = 1 shl 0;
  cBoolPropIsContentElement = 1 shl 1;
  cBoolPropIsEnabled = 1 shl 2;
  cBoolPropIsKeyboardFocusable = 1 shl 3;
  cBoolPropHasKeyboardFocus = 1 shl 4;
  cBoolPropIsOffscreen = 1 shl 5;
  cBoolPropIsPassword = 1 shl 6;

function BoolPropMask(aPropertyId: PROPERTYID): Byte; inline;
begin
  case aPropertyId of
    UIA_IsControlElementPropertyId:
      Result := cBoolPropIsControlElement;
    UIA_IsContentElementPropertyId:
      Result := cBoolPropIsContentElement;
    UIA_IsEnabledPropertyId:
      Result := cBoolPropIsEnabled;
    UIA_IsKeyboardFocusablePropertyId:
      Result := cBoolPropIsKeyboardFocusable;
    UIA_HasKeyboardFocusPropertyId:
      Result := cBoolPropHasKeyboardFocus;
    UIA_IsOffscreenPropertyId:
      Result := cBoolPropIsOffscreen;
    UIA_IsPasswordPropertyId:
      Result := cBoolPropIsPassword;
  else
    Result := 0;
  end;
end;

function TryVariantToStaticInteger(const aValue: OleVariant; out aInteger: Integer): Boolean;
var
  lVarType: TVarType;
begin
  aInteger := 0;
  if VarIsEmpty(aValue) or VarIsNull(aValue) then
  begin
    Exit(False);
  end;

  lVarType := VarType(aValue) and varTypeMask;
  Result := lVarType in [varSmallint, varInteger, varShortInt, varByte, varWord];
  if Result then
  begin
    aInteger := Integer(aValue);
  end;
end;

function TryVariantToStaticString(const aValue: OleVariant; out aText: string): Boolean;
begin
  aText := '';
  Result := VarIsStr(aValue);
  if Result then
  begin
    aText := string(aValue);
  end;
end;

function TAccessibilityUiaApi.ClientsAreListening: Boolean;
begin
  Result := UiaClientsAreListening <> BOOL(False);
end;

function TAccessibilityUiaApi.DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
begin
  Result := UiaDisconnectProvider(aProvider);
end;

function TAccessibilityUiaApi.HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
begin
  Result := UiaHostProviderFromHwnd(aHwnd, aProvider);
end;

function TAccessibilityUiaApi.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple;
  aEventId: EVENTID): HRESULT;
begin
  Result := UiaRaiseAutomationEvent(aProvider, aEventId);
end;

function TAccessibilityUiaApi.RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID; const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
begin
  Result := UiaRaiseAutomationPropertyChangedEvent(aProvider, aPropertyId, aOldValue, aNewValue);
end;

function TAccessibilityUiaApi.RaiseNotification(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
  const aActivityId: WideString): HRESULT;
begin
  Result := UiaRaiseNotificationEvent(aProvider, aNotificationKind, aNotificationProcessing, aDisplayString, aActivityId);
end;

function TAccessibilityUiaApi.RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
  aStructureChangeType: StructureChangeType; const aRuntimeId: TArray<Integer>): HRESULT;
var
  lRuntimeId: PInteger;
begin
  lRuntimeId := nil;
  if Length(aRuntimeId) > 0 then
  begin
    lRuntimeId := @aRuntimeId[0];
  end;

  Result := UiaRaiseStructureChangedEvent(aProvider, aStructureChangeType, lRuntimeId, Length(aRuntimeId));
end;

function TAccessibilityUiaApi.ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple): LRESULT;
begin
  Result := UiaReturnRawElementProvider(aHwnd, aWParam, aLParam, aProvider);
end;

constructor TAccessibilityProviderOwnerLink.Create(aOwnerComponent: TComponent; aProvider: TAccessibilityProviderNode);
begin
  inherited Create(nil);
  fOwnerComponent := aOwnerComponent;
  fProvider := aProvider;
  if fOwnerComponent <> nil then
  begin
    fOwnerComponent.FreeNotification(Self);
  end;
end;

destructor TAccessibilityProviderOwnerLink.Destroy;
begin
  if fOwnerComponent <> nil then
  begin
    fOwnerComponent.RemoveFreeNotification(Self);
  end;

  inherited Destroy;
end;

procedure TAccessibilityProviderOwnerLink.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fOwnerComponent) then
  begin
    fOwnerComponent := nil;
    if fProvider <> nil then
    begin
      try
        fProvider.PrepareForOwnerDisconnect;
      finally
        fProvider.Disconnect;
      end;
    end;
  end;
end;

procedure LogProviderBoundaryException(const aProvider: IRawElementProviderSimple;
  const aBoundary: string; aError: TObject);
var
  lInternal: IAccessibilityProviderNodeInternal;
  lProvider: TObject;
begin
  try
    if Supports(aProvider, IAccessibilityProviderNodeInternal, lInternal) then
    begin
      lProvider := lInternal.ProviderObject;
      if lProvider is TAccessibilityProviderNode then
      begin
        (lProvider as TAccessibilityProviderNode).ReportBoundaryException(aBoundary, aError);
        Exit;
      end;
    end;
  except
    // A failing provider may also fail while resolving its owner.
    TAccessibilityDiagnostics.LogBoundaryException(aBoundary, aError, True);
    Exit;
  end;
  TAccessibilityDiagnostics.LogBoundaryException(aBoundary, aError);
end;

function TAccessibilityProviderNode.BoundaryMessageIsProtected: Boolean;
var
  lOwner: TComponent;
begin
  if fOwnerLink = nil then
  begin
    Exit((fParent <> nil) and fParent.BoundaryMessageIsProtected);
  end;
  lOwner := (fOwnerLink as TAccessibilityProviderOwnerLink).fOwnerComponent;
  Result := (lOwner is TControl) and TAccessibilityEditProtection.BoundaryMessageIsProtected(lOwner as TControl);
end;

procedure TAccessibilityProviderNode.ReportBoundaryException(const aBoundary: string; aError: TObject);
var
  lMasked: Boolean;
begin
  try
    lMasked := BoundaryMessageIsProtected;
  except
    // A failed protection lookup must also stay inside the boundary.
    lMasked := True;
  end;
  TAccessibilityDiagnostics.LogBoundaryException(aBoundary, aError, lMasked);
end;

constructor TAccessibilityProviderNode.CreateNode(const aRuntimeId: array of Integer; aHwnd: HWND;
  const aApi: IAccessibilityUiaApi; aOwner: TComponent);
begin
  inherited Create;
  AtomicIncrement(gLiveProviderNodeCount);
  if Length(aRuntimeId) = 0 then
  begin
    raise EArgumentException.Create('Runtime ID must not be empty.');
  end;

  fApi := aApi;
  fHostProviderCacheResult := S_FALSE;
  fHwnd := aHwnd;
  fOverrideNativeProvider := aHwnd <> 0;
  fParentIndex := -1;
  fUseHostRawElementProvider := True;
  if Length(aRuntimeId) <= Length(fInlineRuntimeId) then
  begin
    fInlineRuntimeIdLength := Byte(Length(aRuntimeId));
    Move(aRuntimeId[0], fInlineRuntimeId[0], Length(aRuntimeId) * SizeOf(Integer));
    TAccessibilityDiagnostics.RecordProviderRuntimeIdBlockCopy(Length(aRuntimeId));
  end else begin
    fInlineRuntimeIdLength := 0;
    CopyRuntimeIdBlock(aRuntimeId, fRuntimeId);
  end;

  if aOwner <> nil then
  begin
    SetOwnerLink(TAccessibilityProviderOwnerLink.Create(aOwner, Self));
  end;
end;

destructor TAccessibilityProviderNode.Destroy;
begin
  ClearHostProviderCache;
  DetachChildrenFromParentDestruction;
  fMsaaWrapper := nil;
  fMsaaWrappers.Free;
  fOwnerLink.Free;
  fProperties.Free;
  fChildren.Free;
  inherited Destroy;
  AtomicDecrement(gLiveProviderNodeCount);
end;

function TAccessibilityProviderNode.DirectChildAt(aIndex: Integer; out aProvider: IRawElementProviderSimple):
  HResult;
begin
  aProvider := nil;
  if aIndex < 0 then
  begin
    Exit(E_INVALIDARG);
  end;

  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  PrepareChildrenForNavigation;
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  if aIndex >= ChildCount then
  begin
    Exit(S_FALSE);
  end;

  aProvider := fChildNodes[aIndex];
  Result := S_OK;
end;

function TAccessibilityProviderNode.DirectChildCount(out aCount: Integer): HResult;
begin
  aCount := 0;
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  PrepareChildrenForNavigation;
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  aCount := ChildCount;
  Result := S_OK;
end;

procedure TAccessibilityProviderNode.AddChild(const aChild: IAccessibilityProviderNode);
begin
  InsertChildNode(ChildCount, aChild);
end;

function TAccessibilityProviderNode.ChildIndexOf(const aChild: IAccessibilityProviderNode): Integer;
var
  lChild: TAccessibilityProviderNode;
begin
  lChild := FromNode(aChild);
  if lChild.fParent <> Self then
  begin
    Exit(-1);
  end;

  Result := ChildIndex(lChild);
end;

procedure TAccessibilityProviderNode.DetachFromParent(aDisconnect: Boolean);
var
  lIndex: Integer;
  lParent: TAccessibilityProviderNode;
begin
  lParent := fParent;
  if lParent = nil then
  begin
    if aDisconnect then
    begin
      Disconnect;
    end;
    Exit;
  end;

  if aDisconnect then
  begin
    lParent.RemoveChildNode(Self, True);
    Exit;
  end;

  lIndex := lParent.ChildIndex(Self);
  if lIndex < 0 then
  begin
    raise EInvalidOperation.Create('Provider parent does not contain its child.');
  end;
  lParent.fChildren.Delete(lIndex);
  lParent.DeleteChildNodeAt(lIndex);
  lParent.fChildrenPreparedForNavigation := False;
  fParent := nil;
  fParentIndex := -1;
  UpdateFragmentRootCacheRecursive(nil);
  lParent.RefreshChildIndexesFrom(lIndex);
end;

procedure TAccessibilityProviderNode.DeleteChildNodeAt(aIndex: Integer);
var
  lRemaining: Integer;
begin
  lRemaining := fChildren.Count - aIndex;
  if lRemaining > 0 then
  begin
    Move(fChildNodes[aIndex + 1], fChildNodes[aIndex], lRemaining * SizeOf(TAccessibilityProviderNode));
  end;
  fChildNodes[fChildren.Count] := nil;
end;

procedure TAccessibilityProviderNode.InsertChildNodeEntry(aIndex: Integer; aChild: TAccessibilityProviderNode;
  aNewCount: Integer);
var
  lTailCount: Integer;
begin
  if Length(fChildNodes) < aNewCount then
  begin
    SetLength(fChildNodes, fChildren.Capacity);
  end;
  lTailCount := (aNewCount - 1) - aIndex;
  if lTailCount > 0 then
  begin
    Move(fChildNodes[aIndex], fChildNodes[aIndex + 1], lTailCount * SizeOf(TAccessibilityProviderNode));
  end;
  fChildNodes[aIndex] := aChild;
end;

procedure TAccessibilityProviderNode.InsertChildNode(aIndex: Integer;
  const aChild: IAccessibilityProviderNode);
var
  lChild: TAccessibilityProviderNode;
  lChildren: TList<IAccessibilityProviderNode>;
  lInsertedIndex: Integer;
  lNearestRoot: TAccessibilityProviderNode;
begin
  lChild := FromNode(aChild);
  if lChild.fParent <> nil then
  begin
    raise EInvalidOperation.Create('Provider node already has a parent.');
  end;

  lChildren := EnsureChildren;
  if (aIndex < 0) or (aIndex > lChildren.Count) then
  begin
    raise EArgumentOutOfRangeException.CreateFmt('Child index %d is outside 0..%d.',
      [aIndex, lChildren.Count]);
  end;

  try
    InsertChildIntoList(lChildren, aIndex, aChild);
    InsertChildNodeEntry(aIndex, lChild, lChildren.Count);
    if (lChild.fApi <> fApi) or (lChild.fChildren <> nil) then
    begin
      lChild.AssignApiRecursive(fApi);
    end;
    lNearestRoot := FragmentRootNodeCachedOrComputed;
    if (lChild.fFragmentRootNode <> lNearestRoot) or (lChild.fChildren <> nil) or
      (lChild is TAccessibilityProviderRoot) or lChild.IsHostedFragmentRoot then
    begin
      lChild.UpdateFragmentRootCacheRecursive(lNearestRoot);
    end;
    lChild.fParent := Self;
    if aIndex = Pred(lChildren.Count) then
    begin
      lChild.fParentIndex := aIndex;
    end else begin
      RefreshChildIndexesFrom(aIndex);
    end;
  except
    lChild.fParent := nil;
    lChild.fParentIndex := -1;
    lChild.UpdateFragmentRootCacheRecursive(nil);
    lInsertedIndex := lChildren.IndexOf(aChild);
    if lInsertedIndex >= 0 then
    begin
      lChildren.Delete(lInsertedIndex);
      if lInsertedIndex < Length(fChildNodes) then
      begin
        DeleteChildNodeAt(lInsertedIndex);
      end;
      RefreshChildIndexesFrom(lInsertedIndex);
    end;
    raise;
  end;
end;

procedure TAccessibilityProviderNode.InsertChildIntoList(aChildren: TList<IAccessibilityProviderNode>;
  aIndex: Integer; const aChild: IAccessibilityProviderNode);
begin
  aChildren.Insert(aIndex, aChild);
end;

procedure TAccessibilityProviderNode.AssignApiRecursive(const aApi: IAccessibilityUiaApi);
var
  i: Integer;
  lEffectiveApi: IAccessibilityUiaApi;
begin
  if fApi = nil then
  begin
    fApi := aApi;
  end;

  lEffectiveApi := fApi;
  if fChildren = nil then
  begin
    Exit;
  end;

  for i := 0 to Pred(fChildren.Count) do
  begin
    fChildNodes[i].AssignApiRecursive(lEffectiveApi);
  end;
end;

procedure TAccessibilityProviderNode.ClearHostProviderCache;
begin
  fHostRawElementProvider := nil;
  fHostProviderCacheResult := S_FALSE;
  fHostProviderCacheValid := False;
end;

function TAccessibilityProviderNode.ChildCount: Integer;
begin
  if fChildren = nil then
  begin
    Exit(0);
  end;

  Result := fChildren.Count;
end;

function TAccessibilityProviderNode.ChildIndex(aChild: TAccessibilityProviderNode): Integer;
var
  i: Integer;
begin
  if (aChild = nil) or (fChildren = nil) then
  begin
    if aChild <> nil then
    begin
      aChild.fParentIndex := -1;
    end;
    Exit(-1);
  end;

  Result := aChild.fParentIndex;
  if (Result >= 0) and (Result < fChildren.Count) and (fChildNodes[Result] = aChild) then
  begin
    Exit;
  end;

  for i := 0 to Pred(fChildren.Count) do
  begin
    if fChildNodes[i] = aChild then
    begin
      aChild.fParentIndex := i;
      Exit(i);
    end;
  end;

  aChild.fParentIndex := -1;
  Result := -1;
end;

function TAccessibilityProviderNode.ChildProviderAt(aIndex: Integer): IAccessibilityProviderNode;
begin
  if (fChildren = nil) or (aIndex < 0) or (aIndex >= fChildren.Count) then
  begin
    Exit(nil);
  end;

  Result := fChildren[aIndex];
end;

function TAccessibilityProviderNode.CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean;
begin
  Result := fChildrenPreparedForNavigation and HasCurrentChildIndex(aChild);
end;

function TAccessibilityProviderNode.HasCurrentChildIndex(aChild: TAccessibilityProviderNode): Boolean;
begin
  Result := (fChildren <> nil) and (aChild <> nil) and (aChild.fParent = Self) and (aChild.fParentIndex >= 0) and
    (aChild.fParentIndex < fChildren.Count) and (fChildNodes[aChild.fParentIndex] = aChild);
end;

function TAccessibilityProviderNode.SemanticChildIndex(const aChild: IRawElementProviderSimple): Integer;
var
  lInternal: IAccessibilityProviderNodeInternal;
  lNode: TAccessibilityProviderNode;
begin
  Result := -1;
  if Supports(aChild, IAccessibilityProviderNodeInternal, lInternal) and
    (lInternal.ProviderObject is TAccessibilityProviderNode) then
  begin
    lNode := lInternal.ProviderObject as TAccessibilityProviderNode;
    if HasCurrentChildIndex(lNode) then
    begin
      Result := lNode.fParentIndex;
    end;
  end;
end;

function TAccessibilityProviderNode.SemanticParentProvider: IRawElementProviderSimple;
begin
  Result := ParentRawElementProvider;
end;

function TAccessibilityProviderNode.ParentRawElementProvider: IRawElementProviderSimple;
begin
  Result := nil;
  if IsDisconnected or (fParent = nil) then
  begin
    Exit;
  end;

  Result := fParent.RawElementProvider;
end;

function TAccessibilityProviderNode.CreateRuntimeIdSafeArray: PSafeArray;
var
  lData: Pointer;
  lLen: Integer;
begin
  if fInlineRuntimeIdLength > 0 then
  begin
    lLen := fInlineRuntimeIdLength;
  end else begin
    lLen := Length(fRuntimeId);
  end;

  Result := SafeArrayCreateVector(VT_I4, 0, lLen + 1);
  if Result = nil then
  begin
    Exit;
  end;

  lData := nil;
  if (SafeArrayAccessData(Result, lData) <> S_OK) or (lData = nil) then
  begin
    SafeArrayDestroy(Result);
    Exit(nil);
  end;

  try
    PInteger(lData)^ := UiaAppendRuntimeId;
    if lLen > 0 then
    begin
      if fInlineRuntimeIdLength > 0 then
      begin
        Move(fInlineRuntimeId[0], PInteger(NativeUInt(lData) + SizeOf(Integer))^, lLen * SizeOf(Integer));
      end else begin
        Move(fRuntimeId[0], PInteger(NativeUInt(lData) + SizeOf(Integer))^, lLen * SizeOf(Integer));
      end;
    end;
  finally
    SafeArrayUnaccessData(Result);
  end;
end;

procedure TAccessibilityProviderNode.DetachChildrenFromParentDestruction;
var
  i: Integer;
begin
  fChildrenPreparedForNavigation := False;
  if fChildren = nil then
  begin
    Exit;
  end;

  for i := 0 to Pred(fChildren.Count) do
  begin
    fChildNodes[i].DetachFromParentDestruction;
  end;
end;

procedure TAccessibilityProviderNode.DetachFromParentDestruction;
begin
  fParent := nil;
  fParentIndex := -1;
  fFragmentRootNode := nil;
  fDisconnected := True;
  fChildrenPreparedForNavigation := False;
  ClearHostProviderCache;
  DetachChildrenFromParentDestruction;
  DisconnectMsaaWrappers;
end;

procedure TAccessibilityProviderNode.Disconnect;
var
  lFirstException: TObject;
begin
  if fDisconnected then
  begin
    Exit;
  end;

  lFirstException := nil;
  MarkDisconnectedRecursive;
  try
    NotifyDisconnectedRecursive(lFirstException);
    RaiseCapturedException(lFirstException);
  finally
    lFirstException.Free;
  end;
end;

function TAccessibilityProviderNode.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
begin
  aValue := Default(UiaRect);
  Result := False;
end;

function TAccessibilityProviderNode.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := nil;
end;

function TAccessibilityProviderNode.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean;
begin
  aValue := Unassigned;
  Result := True;
  case aPropertyId of
    UIA_NativeWindowHandlePropertyId:
      if fPublishNativeWindowHandle and (fHwnd <> 0) then
      begin
        // UIA_NativeWindowHandlePropertyId expects VT_I4 on both platforms.
        aValue := LongInt(fHwnd);
      end else begin
        Result := False;
      end;
  else
    Result := False;
  end;
end;

function TAccessibilityProviderNode.DoSetFocus: HResult;
begin
  Result := S_OK;
end;

procedure TAccessibilityProviderNode.InsertChildAt(aIndex: Integer;
  const aChild: IAccessibilityProviderNode);
begin
  InsertChildNode(aIndex, aChild);
end;

function TAccessibilityProviderNode.ExistingChildCount: Integer;
begin
  Result := ChildCount;
end;

function TAccessibilityProviderNode.ExistingChildProviderAt(aIndex: Integer): IAccessibilityProviderNode;
begin
  Result := ChildProviderAt(aIndex);
end;

function TAccessibilityProviderNode.FragmentProvider: IRawElementProviderFragment;
begin
  Result := Self;
end;

function TAccessibilityProviderNode.DoGetHitTestRectangle(out aValue: UiaRect): Boolean;
begin
  Result := DoGetBoundingRectangle(aValue);
end;

function TAccessibilityProviderNode.FindDescendantFromPoint(aX: Double; aY: Double;
  out aProvider: IRawElementProviderFragment): Boolean;
var
  i: Integer;
  lBounds: UiaRect;
  lChild: TAccessibilityProviderNode;
  lChildCount: Integer;
  lDeeperProvider: IRawElementProviderFragment;
begin
  aProvider := nil;
  Result := False;
  if IsDisconnected then
  begin
    Exit;
  end;

  PrepareChildrenForNavigation;
  lChildCount := ChildCount;
  for i := Pred(lChildCount) downto 0 do
  begin
    lChild := fChildNodes[i];
    if lChild.IsDisconnected or not lChild.DoGetHitTestRectangle(lBounds) or
      not UiaRectContainsPoint(lBounds, aX, aY) then
    begin
      Continue;
    end;

    if lChild.FindDescendantFromPoint(aX, aY, lDeeperProvider) then
    begin
      aProvider := lDeeperProvider;
    end else begin
      aProvider := lChild; //PALOFF WARN53 internal node exposes its UIA interface
    end;
    Exit(True);
  end;
end;

class function TAccessibilityProviderNode.FromNode(const aNode: IAccessibilityProviderNode): TAccessibilityProviderNode;
var
  lInternal: IAccessibilityProviderNodeInternal;
begin
  if not Supports(aNode, IAccessibilityProviderNodeInternal, lInternal) then
  begin
    raise EInvalidCast.Create('Unknown accessibility provider node implementation.');
  end;

  Result := TAccessibilityProviderNode(lInternal.ProviderObject);
end;

function TAccessibilityProviderNode.FragmentRootNode: TAccessibilityProviderNode;
var
  lCandidate: TAccessibilityProviderNode;
  lRoot: IRawElementProviderFragmentRoot;
begin
  lCandidate := Self;
  while lCandidate <> nil do
  begin
    if (lCandidate is TAccessibilityProviderRoot) or lCandidate.IsHostedFragmentRoot or
      Supports(lCandidate, IRawElementProviderFragmentRoot, lRoot) then
    begin
      Exit(lCandidate);
    end;

    lCandidate := lCandidate.fParent;
  end;

  Result := nil;
end;

function TAccessibilityProviderNode.FragmentRootNodeCachedOrComputed: TAccessibilityProviderNode;
begin
  Result := fFragmentRootNode;
  if Result = nil then
  begin
    Result := FragmentRootNode;
  end;
end;

function TAccessibilityProviderNode.EnsureChildren: TList<IAccessibilityProviderNode>;
begin
  if fChildren = nil then
  begin
    fChildren := TList<IAccessibilityProviderNode>.Create;
    TAccessibilityDiagnostics.RecordProviderChildListAllocation;
  end;

  Result := fChildren;
end;

function TAccessibilityProviderNode.Get_BoundingRectangle(out aRetVal: UiaRect): HResult;
var
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  lMetricsEnabled := False;
  try
    StartProviderBoundaryTiming('Get_BoundingRectangle', lStopwatch, lMetricsEnabled);
    aRetVal := Default(UiaRect);
    if IsDisconnected then
    begin
      Result := UIA_E_ELEMENTNOTAVAILABLE;
    end else begin
      DoGetBoundingRectangle(aRetVal);
      Result := S_OK;
    end;
    if lMetricsEnabled then
    begin
      FinishProviderBoundaryTiming(pbcGetBoundingRectangle, lStopwatch, True);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    if lMetricsEnabled then
    begin
      FinishProviderBoundaryTiming(pbcGetBoundingRectangle, lStopwatch, True);
    end;
    ReportBoundaryException('UIA Get_BoundingRectangle', ExceptObject);
    aRetVal := Default(UiaRect);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.Get_FragmentRoot(out aRetVal: IRawElementProviderFragmentRoot): HResult;
var
  lMetricsEnabled: Boolean;
  lRootNode: TAccessibilityProviderNode;
  lStopwatch: TStopwatch;
begin
  try
    StartProviderBoundaryTiming('Get_FragmentRoot', lStopwatch, lMetricsEnabled);
    try
      aRetVal := nil;
      if IsDisconnected and not fDisconnectingUiaProvider then
      begin
        Exit(UIA_E_ELEMENTNOTAVAILABLE);
      end;

      lRootNode := FragmentRootNodeCachedOrComputed;
      // The cached root describes the hosted hierarchy when its HWND is live.
      // During recreation, the semantic parent supplies a temporary fragment root.
      while (lRootNode <> nil) and (lRootNode.fHwnd = 0) and lRootNode.IsHostedFragmentRoot do
      begin
        if lRootNode.fParent = nil then
        begin
          lRootNode := nil;
        end else begin
          lRootNode := lRootNode.fParent.FragmentRootNodeCachedOrComputed;
        end;
      end;
      if (lRootNode <> nil) and Supports(lRootNode, IRawElementProviderFragmentRoot, aRetVal) then
      begin
        if not fDisconnectingUiaProvider then
        begin
          TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
        end;
        Result := S_OK;
      end else begin
        Result := S_FALSE;
      end;
    finally
      FinishProviderBoundaryTiming(pbcGetFragmentRoot, lStopwatch, lMetricsEnabled);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_FragmentRoot', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.Get_HostRawElementProvider(out aRetVal: IRawElementProviderSimple): HResult;
var
  lMetricsEnabled: Boolean;
  lPreviousBypassHwnd: HWND;
  lStopwatch: TStopwatch;
begin
  try
    StartProviderBoundaryTiming('Get_HostRawElementProvider', lStopwatch, lMetricsEnabled);
    try
      aRetVal := nil;
      if IsDisconnected and not fDisconnectingUiaProvider then
      begin
        Exit(UIA_E_ELEMENTNOTAVAILABLE);
      end;

      if (not fPublishNativeWindowHandle) or (not fUseHostRawElementProvider) or (fHwnd = 0) or
        ((fApi = nil) and not IsHostedFragmentRoot) then
      begin
        Exit(S_FALSE);
      end;

      if fHostProviderCacheValid then
      begin
        aRetVal := fHostRawElementProvider;
        if (fHostProviderCacheResult = S_OK) and (aRetVal <> nil) and not fDisconnectingUiaProvider then
        begin
          TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
        end;
        Exit(fHostProviderCacheResult);
      end;

      lPreviousBypassHwnd := gHostProviderBypassHwnd;
      gHostProviderBypassHwnd := fHwnd;
      try
        Result := ResolveApi(fApi).HostProviderFromHwnd(fHwnd, aRetVal);
        fHostProviderCacheResult := Result;
        fHostRawElementProvider := aRetVal;
        fHostProviderCacheValid := True;
        if (Result = S_OK) and (aRetVal <> nil) and not fDisconnectingUiaProvider then
        begin
          TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
        end;
      finally
        gHostProviderBypassHwnd := lPreviousBypassHwnd;
      end;
    finally
      FinishProviderBoundaryTiming(pbcGetHostRawElementProvider, lStopwatch, lMetricsEnabled);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_HostRawElementProvider', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.Get_ProviderOptions(out aRetVal: ProviderOptions): HResult;
var
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  try
    StartProviderBoundaryTiming('Get_ProviderOptions', lStopwatch, lMetricsEnabled);
    try
      aRetVal := ProviderOptions_ServerSideProvider or ProviderOptions_UseComThreading;
      if IsDisconnected and not fDisconnectingUiaProvider then
      begin
        Exit(UIA_E_ELEMENTNOTAVAILABLE);
      end;

      if fOverrideNativeProvider and (fHwnd <> 0) then
      begin
        aRetVal := aRetVal or ProviderOptions_OverrideProvider;
      end;

      Result := S_OK;
    finally
      FinishProviderBoundaryTiming(pbcGetProviderOptions, lStopwatch, lMetricsEnabled);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ProviderOptions', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.GetEmbeddedFragmentRoots(out aRetVal: PSafeArray): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetEmbeddedFragmentRoots');
    aRetVal := nil;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetEmbeddedFragmentRoots', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.GetPatternProvider(aPatternId: PATTERNID; out aRetVal: IUnknown): HResult;
var
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  try
    StartProviderBoundaryTiming('GetPatternProvider', lStopwatch, lMetricsEnabled);
    try
      aRetVal := nil;
      if IsDisconnected then
      begin
        Exit(UIA_E_ELEMENTNOTAVAILABLE);
      end;

      aRetVal := DoGetPatternProvider(aPatternId);
      Result := S_OK;
    finally
      FinishProviderBoundaryTiming(pbcGetPatternProvider, lStopwatch, lMetricsEnabled);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetPatternProvider', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.GetPropertyValue(aPropertyId: PROPERTYID; out aRetVal: OleVariant): HResult;
var
  lMetricsEnabled: Boolean;
  lName: string;
  lOnDemand: IAccessibilityOnDemandName;
  lStopwatch: TStopwatch;
begin
  lMetricsEnabled := False;
  try
    StartProviderBoundaryTiming('GetPropertyValue', lStopwatch, lMetricsEnabled);
    aRetVal := Unassigned;
    if IsDisconnected then
    begin
      Result := UIA_E_ELEMENTNOTAVAILABLE;
    end else begin
      if aPropertyId = UIA_NamePropertyId then
      begin
        if fOnDemandNameState = 0 then
        begin
          if Supports(Self, IAccessibilityOnDemandName, lOnDemand) then
          begin
            fOnDemandNameState := 2;
          end else begin
            fOnDemandNameState := 1;
          end;
        end else if fOnDemandNameState = 2 then
        begin
          Supports(Self, IAccessibilityOnDemandName, lOnDemand);
        end;

        if (lOnDemand <> nil) and lOnDemand.TryGetOnDemandName(lName) then
        begin
          aRetVal := lName;
          if lMetricsEnabled then
          begin
            FinishProviderBoundaryTiming(pbcGetPropertyValue, lStopwatch, True);
          end;
          Exit(S_OK);
        end;
        if IsDisconnected then
        begin
          if lMetricsEnabled then
          begin
            FinishProviderBoundaryTiming(pbcGetPropertyValue, lStopwatch, True);
          end;
          Exit(UIA_E_ELEMENTNOTAVAILABLE);
        end;
      end;

      if TryGetPropertyValueDirect(aPropertyId, aRetVal) and
        (TVarData(aRetVal).VType = varUnknown) then
      begin
        TAccessibilityProviderCoreInternals.MarkVariantProviderExposedToUia(aRetVal);
      end;

      Result := S_OK;
    end;
    if lMetricsEnabled then
    begin
      FinishProviderBoundaryTiming(pbcGetPropertyValue, lStopwatch, True);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    if lMetricsEnabled then
    begin
      FinishProviderBoundaryTiming(pbcGetPropertyValue, lStopwatch, True);
    end;
    ReportBoundaryException('UIA GetPropertyValue', ExceptObject);
    aRetVal := Unassigned;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.GetRuntimeId(out aRetVal: PSafeArray): HResult;
var
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  aRetVal := nil;
  try
    StartProviderBoundaryTiming('GetRuntimeId', lStopwatch, lMetricsEnabled);
    try
      if IsDisconnected and not fDisconnectingUiaProvider then
      begin
        Exit(UIA_E_ELEMENTNOTAVAILABLE);
      end;

      // UI Automation supplies the runtime ID while the hosted root has an HWND.
      if (fHwnd <> 0) and IsHostedFragmentRoot then
      begin
        Exit(S_OK);
      end;

      aRetVal := CreateRuntimeIdSafeArray;
      if aRetVal = nil then
      begin
        Result := E_UNEXPECTED;
      end else begin
        Result := S_OK;
      end;
    finally
      FinishProviderBoundaryTiming(pbcGetRuntimeId, lStopwatch, lMetricsEnabled);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetRuntimeId', ExceptObject);
    if aRetVal <> nil then
    begin
      SafeArrayDestroy(aRetVal); //PALOFF WARN44 release the unreturned array
      aRetVal := nil;
    end;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.IsDisconnected: Boolean;
begin
  Result := fDisconnected;
end;

function TAccessibilityProviderNode.IsHostedFragmentRoot: Boolean;
begin
  Result := False;
end;

function TAccessibilityProviderNode.Navigate(aDirection: NavigateDirection;
  out aRetVal: IRawElementProviderFragment): HResult;
var
  lChildCount: Integer;
  lIndex: Integer;
  lMetricsEnabled: Boolean;
  lParent: TAccessibilityProviderNode;
  lStopwatch: TStopwatch;
  lTargetNode: TAccessibilityProviderNode;
begin
  lMetricsEnabled := False;
  try
    StartProviderBoundaryTiming('Navigate', lStopwatch, lMetricsEnabled);
    aRetVal := nil;
    if IsDisconnected then
    begin
      if lMetricsEnabled then
      begin
        FinishProviderBoundaryTiming(pbcNavigate, lStopwatch, True);
      end;
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if (fHwnd <> 0) and IsHostedFragmentRoot and
      (aDirection in [NavigateDirection_Parent, NavigateDirection_PreviousSibling, NavigateDirection_NextSibling]) then
    begin
      if lMetricsEnabled then
      begin
        FinishProviderBoundaryTiming(pbcNavigate, lStopwatch, True);
      end;
      Exit(S_OK);
    end;

    lTargetNode := nil;
    case aDirection of
      NavigateDirection_Parent:
        lTargetNode := fParent;
      NavigateDirection_NextSibling:
        if fParent <> nil then
        begin
          lParent := fParent;
          if not lParent.CanUsePreparedSiblingNavigation(Self) then
          begin
            lParent.PrepareChildrenForNavigation;
            if IsDisconnected or (fParent <> lParent) then
            begin
              if lMetricsEnabled then
              begin
                FinishProviderBoundaryTiming(pbcNavigate, lStopwatch, True);
              end;
              Exit(S_OK);
            end;
          end;

          lIndex := lParent.ChildIndex(Self);
          lChildCount := lParent.ChildCount;
          if (lIndex >= 0) and (lIndex < Pred(lChildCount)) then
          begin
            lTargetNode := lParent.fChildNodes[lIndex + 1];
          end;
        end;
      NavigateDirection_PreviousSibling:
        if fParent <> nil then
        begin
          lParent := fParent;
          if not lParent.CanUsePreparedSiblingNavigation(Self) then
          begin
            lParent.PrepareChildrenForNavigation;
            if IsDisconnected or (fParent <> lParent) then
            begin
              if lMetricsEnabled then
              begin
                FinishProviderBoundaryTiming(pbcNavigate, lStopwatch, True);
              end;
              Exit(S_OK);
            end;
          end;

          lIndex := lParent.ChildIndex(Self);
          if lIndex > 0 then
          begin
            lTargetNode := lParent.fChildNodes[lIndex - 1];
          end;
        end;
      NavigateDirection_FirstChild:
        begin
          PrepareChildrenForNavigation;
          if ChildCount > 0 then
          begin
            lTargetNode := fChildNodes[0];
          end;
        end;
      NavigateDirection_LastChild:
        begin
          PrepareChildrenForNavigation;
          lChildCount := ChildCount;
          if lChildCount > 0 then
          begin
            lTargetNode := fChildNodes[Pred(lChildCount)];
          end;
        end;
    else
      if lMetricsEnabled then
      begin
        FinishProviderBoundaryTiming(pbcNavigate, lStopwatch, True);
      end;
      Exit(E_INVALIDARG);
    end;

    if lTargetNode <> nil then
    begin
      aRetVal := lTargetNode; //PALOFF WARN53 internal node exposes its UIA interface
      lTargetNode.fExposedToUia := True;
    end;

    Result := S_OK;
    if lMetricsEnabled then
    begin
      FinishProviderBoundaryTiming(pbcNavigate, lStopwatch, True);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    if lMetricsEnabled then
    begin
      FinishProviderBoundaryTiming(pbcNavigate, lStopwatch, True);
    end;
    ReportBoundaryException('UIA Navigate', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.NativeWindowHandle: HWND;
begin
  Result := fHwnd;
end;

function TAccessibilityProviderNode.ProviderObject: TObject;
begin
  Result := Self;
end;

procedure TAccessibilityProviderNode.RefreshNativeWindowHandle(aHwnd: HWND);
begin
  if fDisconnected or (fHwnd = aHwnd) then
  begin
    Exit;
  end;

  fHwnd := aHwnd;
  ClearHostProviderCache;
end;

procedure TAccessibilityProviderNode.PrepareForOwnerDisconnect;
begin
end;

procedure TAccessibilityProviderNode.PrepareChildrenForNavigation;
begin
  fChildrenPreparedForNavigation := True;
end;

function TAccessibilityProviderNode.BuildChildRemovalFlags(
  const aChildren: TArray<IAccessibilityProviderNode>; out aRemovedCount: Integer): TArray<Boolean>;
var
  lChild: IAccessibilityProviderNode;
  lChildNode: TAccessibilityProviderNode;
  lIndex: Integer;
begin
  SetLength(Result, fChildren.Count);
  aRemovedCount := 0;
  for lChild in aChildren do
  begin
    if lChild = nil then
    begin
      Continue;
    end;

    lChildNode := FromNode(lChild);
    if lChildNode.fParent <> Self then
    begin
      Continue;
    end;
    lIndex := ChildIndex(lChildNode);
    if (lIndex >= 0) and not Result[lIndex] then
    begin
      Result[lIndex] := True;
      Inc(aRemovedCount);
    end;
  end;
end;

procedure TAccessibilityProviderNode.ClearRemovedChildParents(
  const aChildNodes: TArray<TAccessibilityProviderNode>; aCount: Integer; const aRemovalFlags: TArray<Boolean>);
var
  i: Integer;
  lChildNode: TAccessibilityProviderNode;
begin
  for i := 0 to Pred(aCount) do
  begin
    if aRemovalFlags[i] then
    begin
      lChildNode := aChildNodes[i];
      lChildNode.fParent := nil;
      lChildNode.fParentIndex := -1;
    end;
  end;
end;

function TAccessibilityProviderNode.CreateRetainedChildren(
  const aRemovalFlags: TArray<Boolean>; aRemovedCount: Integer;
  out aRetainedNodes: TArray<TAccessibilityProviderNode>): TList<IAccessibilityProviderNode>;
var
  i: Integer;
  lWriteIdx: Integer;
begin
  Result := TList<IAccessibilityProviderNode>.Create;
  try
    Result.Capacity := fChildren.Count - aRemovedCount;
    SetLength(aRetainedNodes, fChildren.Count - aRemovedCount);
    lWriteIdx := 0;
    for i := 0 to Pred(fChildren.Count) do
    begin
      if not aRemovalFlags[i] then
      begin
        Result.Add(fChildren[i]);
        aRetainedNodes[lWriteIdx] := fChildNodes[i];
        Inc(lWriteIdx);
      end;
    end;
  except
    Result.Free;
    raise;
  end;
end;

procedure TAccessibilityProviderNode.FinalizeRemovedChildren(
  aChildren: TList<IAccessibilityProviderNode>; const aChildNodes: TArray<TAccessibilityProviderNode>;
  const aRemovalFlags: TArray<Boolean>; aDisconnect: Boolean);
var
  i: Integer;
  lFirstException: TObject;
begin
  if aDisconnect then
  begin
    for i := 0 to Pred(aChildren.Count) do
    begin
      if aRemovalFlags[i] then
      begin
        aChildNodes[i].MarkDisconnectedRecursive;
      end;
    end;

    lFirstException := nil;
    try
      for i := 0 to Pred(aChildren.Count) do
      begin
        if aRemovalFlags[i] then
        begin
          aChildNodes[i].NotifyDisconnectedRecursive(lFirstException);
        end;
      end;
      RaiseCapturedException(lFirstException);
    finally
      lFirstException.Free;
    end;
    Exit;
  end;

  for i := 0 to Pred(aChildren.Count) do
  begin
    if aRemovalFlags[i] then
    begin
      aChildNodes[i].DetachFromParentDestruction;
    end;
  end;
end;

procedure TAccessibilityProviderNode.MarkDisconnectedRecursive;
var
  i: Integer;
begin
  if fDisconnected then
  begin
    Exit;
  end;

  fDisconnected := True;
  fNativeWindowOwner := nil;
  fDisconnectNotificationPending := (fApi <> nil) or fExposedToUia;
  fFragmentRootNode := nil;
  fChildrenPreparedForNavigation := False;
  if not fDisconnectNotificationPending then
  begin
    ClearHostProviderCache;
  end;
  if fChildren <> nil then
  begin
    for i := 0 to Pred(fChildren.Count) do
    begin
      fChildNodes[i].MarkDisconnectedRecursive;
    end;
  end;
end;

procedure TAccessibilityProviderNode.DisconnectMsaaWrappers;
var
  i: Integer;
  lCount: Integer;
  lDetach: IAccessibilityMsaaWrapperDetachInternal;
  lIndex: Integer;
  lSingleWrapper: IUnknown;
  lWrappers: TArray<IUnknown>;
begin
  if (fMsaaWrappers = nil) or (fMsaaWrappers.Count = 0) then
  begin
    FreeAndNil(fMsaaWrappers);
    lSingleWrapper := fMsaaWrapper;
    fMsaaWrapper := nil;
    if lSingleWrapper <> nil then
    begin
      if Supports(lSingleWrapper, IAccessibilityMsaaWrapperDetachInternal, lDetach) then
      begin
        lDetach.DetachFromDisconnectedProvider;
        lDetach := nil;
      end;
      CoDisconnectObject(lSingleWrapper, 0);
    end;
    Exit;
  end;

  lCount := fMsaaWrappers.Count;
  if fMsaaWrapper <> nil then
  begin
    Inc(lCount);
  end;
  SetLength(lWrappers, lCount);
  lIndex := 0;
  if fMsaaWrapper <> nil then
  begin
    lWrappers[lIndex] := fMsaaWrapper;
    Inc(lIndex);
    fMsaaWrapper := nil;
  end;
  for i := 0 to Pred(fMsaaWrappers.Count) do
  begin
    lWrappers[lIndex] := fMsaaWrappers[i];
    Inc(lIndex);
  end;
  FreeAndNil(fMsaaWrappers);

  for i := Low(lWrappers) to High(lWrappers) do
  begin
    if lWrappers[i] <> nil then
    begin
      if Supports(lWrappers[i], IAccessibilityMsaaWrapperDetachInternal, lDetach) then
      begin
        lDetach.DetachFromDisconnectedProvider;
        lDetach := nil;
      end;
      CoDisconnectObject(lWrappers[i], 0);
    end;
  end;
end;

procedure TAccessibilityProviderNode.NotifyDisconnectedRecursive(var aFirstException: TObject);
var
  i: Integer;
begin
  if fChildren <> nil then
  begin
    for i := 0 to Pred(fChildren.Count) do
    begin
      fChildNodes[i].NotifyDisconnectedRecursive(aFirstException);
    end;
  end;

  DisconnectMsaaWrappers;

  if not fDisconnectNotificationPending then
  begin
    Exit;
  end;

  fDisconnectNotificationPending := False;
  fDisconnectingUiaProvider := True;
  try
    try
      ResolveApi(fApi).DisconnectProvider(RawElementProvider);
      if fApi = nil then
      begin
        CoDisconnectObject(RawElementProvider, 0);
      end;
    except
      if aFirstException = nil then
      begin
        aFirstException := AcquireExceptionObject;
      end;
    end;
  finally
    fDisconnectingUiaProvider := False;
    ClearHostProviderCache;
  end;
end;

procedure TAccessibilityProviderNode.RegisterMsaaWrapper(aWrapper: TInterfacedObject);
begin
  if (aWrapper = nil) or fDisconnected then
  begin
    Exit;
  end;
  if fMsaaWrapper = nil then
  begin
    fMsaaWrapper := aWrapper;
    Exit;
  end;
  if fMsaaWrappers = nil then
  begin
    fMsaaWrappers := TList<TInterfacedObject>.Create;
  end;
  fMsaaWrappers.Add(aWrapper);
end;

procedure TAccessibilityProviderNode.UnregisterMsaaWrapper(aWrapper: TInterfacedObject);
begin
  if aWrapper = nil then
  begin
    Exit;
  end;
  if fMsaaWrapper = aWrapper then
  begin
    fMsaaWrapper := nil;
    Exit;
  end;
  if fMsaaWrappers <> nil then
  begin
    fMsaaWrappers.Remove(aWrapper);
  end;
end;

class procedure TAccessibilityProviderNode.RaiseCapturedException(var aException: TObject);
var
  lException: TObject;
begin
  lException := aException;
  aException := nil;
  if lException <> nil then
  begin
    raise lException;
  end;
end;

procedure TAccessibilityProviderNode.RemoveChildNode(const aChild: IAccessibilityProviderNode;
  aDisconnect: Boolean);
var
  lChild: TAccessibilityProviderNode;
  lIndex: Integer;
begin
  if (aChild = nil) or (fChildren = nil) then
  begin
    Exit;
  end;

  lChild := FromNode(aChild);
  lIndex := ChildIndex(lChild);
  if lIndex < 0 then
  begin
    Exit;
  end;

  fChildren.Delete(lIndex);
  DeleteChildNodeAt(lIndex);
  fChildrenPreparedForNavigation := False;
  lChild.fParent := nil;
  lChild.fParentIndex := -1;
  RefreshChildIndexesFrom(lIndex);
  if aDisconnect then
  begin
    aChild.Disconnect;
  end else begin
    lChild.DetachFromParentDestruction;
  end;
end;

procedure TAccessibilityProviderNode.RemoveChildNodes(const aChildren: TArray<IAccessibilityProviderNode>;
  aDisconnect: Boolean);
var
  lRemovalFlags: TArray<Boolean>;
  lRemovedCount: Integer;
begin
  if (Length(aChildren) = 0) or (fChildren = nil) then
  begin
    Exit;
  end;

  lRemovalFlags := BuildChildRemovalFlags(aChildren, lRemovedCount);
  if lRemovedCount = 0 then
  begin
    Exit;
  end;

  if not RemoveChildNodesByIndexFlags(lRemovalFlags, lRemovedCount, aDisconnect) then
  begin
    raise EInvalidOperation.Create('Provider child removal flags no longer match the child list.');
  end;
end;

function TAccessibilityProviderNode.RemoveChildNodesByIndexFlags(
  const aRemovalFlags: TArray<Boolean>; aRemovedCount: Integer; aDisconnect: Boolean): Boolean;
var
  lOldChildren: TList<IAccessibilityProviderNode>;
  lOldNodes: TArray<TAccessibilityProviderNode>;
  lRetainedChildren: TList<IAccessibilityProviderNode>;
  lRetainedNodes: TArray<TAccessibilityProviderNode>;
begin
  Result := (fChildren <> nil) and (aRemovedCount >= 0) and
    (aRemovedCount <= fChildren.Count) and
    (Length(aRemovalFlags) = fChildren.Count);
  if not Result or (aRemovedCount = 0) then
  begin
    Exit;
  end;

  lRetainedChildren := nil;
  try
    lRetainedChildren := CreateRetainedChildren(aRemovalFlags, aRemovedCount, lRetainedNodes);
    lOldChildren := fChildren;
    lOldNodes := fChildNodes;
    fChildren := lRetainedChildren;
    fChildNodes := lRetainedNodes;
    lRetainedChildren := nil;
    try
      ClearRemovedChildParents(lOldNodes, lOldChildren.Count, aRemovalFlags);
      fChildrenPreparedForNavigation := False;
      RefreshChildIndexesFrom(0);
      FinalizeRemovedChildren(lOldChildren, lOldNodes, aRemovalFlags, aDisconnect);
    finally
      lOldChildren.Free;
    end;
  finally
    lRetainedChildren.Free;
  end;
end;

procedure TAccessibilityProviderNode.RefreshChildIndexesFrom(aStartIndex: Integer);
var
  i: Integer;
begin
  if fChildren = nil then
  begin
    Exit;
  end;

  for i := aStartIndex to Pred(fChildren.Count) do
  begin
    fChildNodes[i].fParentIndex := i;
  end;
end;

function TAccessibilityProviderNode.RawElementProvider: IRawElementProviderSimple;
begin
  Result := Self;
end;

function TAccessibilityProviderNode.SetFocus: HResult;
var
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  try
    StartProviderBoundaryTiming('SetFocus', lStopwatch, lMetricsEnabled);
    try
      if IsDisconnected then
      begin
        Exit(UIA_E_ELEMENTNOTAVAILABLE);
      end;

      Result := DoSetFocus;
    finally
      FinishProviderBoundaryTiming(pbcSetFocus, lStopwatch, lMetricsEnabled);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA SetFocus', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderNode.SupportsPatternDirect(aPatternId: PATTERNID): Boolean;
var
  lPattern: IUnknown;
  lPropertyId: PROPERTYID;
  lValue: OleVariant;
begin
  Result := False;
  if IsDisconnected then
  begin
    Exit;
  end;

  if DirectStatePropertyForPattern(aPatternId, lPropertyId) and TryGetPropertyValueDirect(lPropertyId, lValue) and
    (not VarIsEmpty(lValue)) and (not VarIsNull(lValue)) then
  begin
    Exit(True);
  end;

  lPattern := DoGetPatternProvider(aPatternId);
  Result := lPattern <> nil;
end;

procedure TAccessibilityProviderNode.SetOwnerLink(aOwnerLink: TComponent);
begin
  fOwnerLink.Free;
  fOwnerLink := aOwnerLink;
end;

procedure TAccessibilityProviderNode.RemoveFallbackProperty(aPropertyId: PROPERTYID);
begin
  if fProperties <> nil then
  begin
    fProperties.Remove(aPropertyId);
  end;
end;

procedure TAccessibilityProviderNode.SetFallbackProperty(aPropertyId: PROPERTYID; const aValue: OleVariant);
begin
  if fProperties = nil then
  begin
    fProperties := TDictionary<PROPERTYID, OleVariant>.Create;
  end;

  fProperties.AddOrSetValue(aPropertyId, aValue);
end;

procedure TAccessibilityProviderNode.SetTypedIntegerProperty(aPropertyId: PROPERTYID; const aValue: OleVariant;
  var aStorage: Integer; var aHasStorage: Boolean);
var
  lValue: Integer;
begin
  if TryVariantToStaticInteger(aValue, lValue) then
  begin
    aStorage := lValue;
    aHasStorage := True;
    RemoveFallbackProperty(aPropertyId);
  end else begin
    aStorage := 0;
    aHasStorage := False;
    SetFallbackProperty(aPropertyId, aValue);
  end;
end;

procedure TAccessibilityProviderNode.SetTypedStringProperty(aPropertyId: PROPERTYID; const aValue: OleVariant;
  var aStorage: string; var aHasStorage: Boolean);
var
  lValue: string;
begin
  if TryVariantToStaticString(aValue, lValue) then
  begin
    aStorage := lValue;
    aHasStorage := True;
    RemoveFallbackProperty(aPropertyId);
  end else begin
    aStorage := '';
    aHasStorage := False;
    SetFallbackProperty(aPropertyId, aValue);
  end;
end;

function TAccessibilityProviderNode.TryGetFallbackProperty(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
begin
  Result := (fProperties <> nil) and fProperties.TryGetValue(aPropertyId, aValue);
end;

procedure TAccessibilityProviderNode.SetMsaaChildrenAreVirtual;
begin
  fMsaaChildrenAreVirtual := True;
end;

procedure TAccessibilityProviderNode.SetOverrideNativeProvider(aValue: Boolean);
begin
  fOverrideNativeProvider := aValue;
end;

procedure TAccessibilityProviderNode.SetPublishNativeWindowHandle(aValue: Boolean);
begin
  if fPublishNativeWindowHandle <> aValue then
  begin
    ClearHostProviderCache;
  end;

  if aValue then
  begin
    SetOverrideNativeProvider(True);
  end;

  fPublishNativeWindowHandle := aValue;
end;

procedure TAccessibilityProviderNode.SetUseHostRawElementProvider(aValue: Boolean);
begin
  if fUseHostRawElementProvider <> aValue then
  begin
    ClearHostProviderCache;
  end;

  fUseHostRawElementProvider := aValue;
end;

procedure TAccessibilityProviderNode.SetTypedBooleanProperty(aPropertyId: PROPERTYID; aMask: Byte;
  const aValue: OleVariant);
begin
  if TVarData(aValue).VType = varBoolean then
  begin
    fBoolPropsPresent := fBoolPropsPresent or aMask;
    if TVarData(aValue).VBoolean then
    begin
      fBoolPropsValue := fBoolPropsValue or aMask;
    end else begin
      fBoolPropsValue := fBoolPropsValue and not aMask;
    end;
    RemoveFallbackProperty(aPropertyId);
  end else begin
    fBoolPropsPresent := fBoolPropsPresent and not aMask;
    fBoolPropsValue := fBoolPropsValue and not aMask;
    SetFallbackProperty(aPropertyId, aValue);
  end;
end;

procedure TAccessibilityProviderNode.SetBooleanProperty(aPropertyId: PROPERTYID; aValue: Boolean);
var
  lMask: Byte;
begin
  lMask := BoolPropMask(aPropertyId);
  if lMask <> 0 then
  begin
    fBoolPropsPresent := fBoolPropsPresent or lMask;
    if aValue then
    begin
      fBoolPropsValue := fBoolPropsValue or lMask;
    end else begin
      fBoolPropsValue := fBoolPropsValue and not lMask;
    end;
    RemoveFallbackProperty(aPropertyId);
  end else begin
    SetFallbackProperty(aPropertyId, aValue);
  end;
end;

procedure TAccessibilityProviderNode.SetIntegerProperty(aPropertyId: PROPERTYID; aValue: Integer);
begin
  if aPropertyId = UIA_ControlTypePropertyId then
  begin
    fControlTypeProperty := aValue;
    fHasControlTypeProperty := True;
    RemoveFallbackProperty(aPropertyId);
  end else begin
    SetFallbackProperty(aPropertyId, aValue);
  end;
end;

procedure TAccessibilityProviderNode.SetStringProperty(aPropertyId: PROPERTYID; const aValue: string);
begin
  case aPropertyId of
    UIA_AutomationIdPropertyId:
      begin
        fAutomationIdProperty := aValue;
        fHasAutomationIdProperty := True;
        RemoveFallbackProperty(aPropertyId);
      end;
    UIA_ClassNamePropertyId:
      begin
        fClassNameProperty := aValue;
        fHasClassNameProperty := True;
        RemoveFallbackProperty(aPropertyId);
      end;
    UIA_FrameworkIdPropertyId:
      begin
        fFrameworkIdProperty := aValue;
        fHasFrameworkIdProperty := True;
        RemoveFallbackProperty(aPropertyId);
      end;
    UIA_HelpTextPropertyId:
      begin
        fHelpTextProperty := aValue;
        fHasHelpTextProperty := True;
        RemoveFallbackProperty(aPropertyId);
      end;
    UIA_ItemStatusPropertyId:
      begin
        fItemStatusProperty := aValue;
        fHasItemStatusProperty := True;
        RemoveFallbackProperty(aPropertyId);
      end;
    UIA_ItemTypePropertyId:
      begin
        fItemTypeProperty := aValue;
        fHasItemTypeProperty := True;
        RemoveFallbackProperty(aPropertyId);
      end;
    UIA_NamePropertyId:
      begin
        fNameProperty := aValue;
        fHasNameProperty := True;
        RemoveFallbackProperty(aPropertyId);
      end;
  else
    SetFallbackProperty(aPropertyId, aValue);
  end;
end;

procedure TAccessibilityProviderNode.SetProperty(aPropertyId: PROPERTYID; const aValue: OleVariant);
var
  lMask: Byte;
begin
  case aPropertyId of
    UIA_AutomationIdPropertyId:
      SetTypedStringProperty(aPropertyId, aValue, fAutomationIdProperty, fHasAutomationIdProperty);
    UIA_ClassNamePropertyId:
      SetTypedStringProperty(aPropertyId, aValue, fClassNameProperty, fHasClassNameProperty);
    UIA_ControlTypePropertyId:
      SetTypedIntegerProperty(aPropertyId, aValue, fControlTypeProperty, fHasControlTypeProperty);
    UIA_FrameworkIdPropertyId:
      SetTypedStringProperty(aPropertyId, aValue, fFrameworkIdProperty, fHasFrameworkIdProperty);
    UIA_HelpTextPropertyId:
      SetTypedStringProperty(aPropertyId, aValue, fHelpTextProperty, fHasHelpTextProperty);
    UIA_ItemStatusPropertyId:
      SetTypedStringProperty(aPropertyId, aValue, fItemStatusProperty, fHasItemStatusProperty);
    UIA_ItemTypePropertyId:
      SetTypedStringProperty(aPropertyId, aValue, fItemTypeProperty, fHasItemTypeProperty);
    UIA_NamePropertyId:
      SetTypedStringProperty(aPropertyId, aValue, fNameProperty, fHasNameProperty);
  else
    lMask := BoolPropMask(aPropertyId);
    if lMask <> 0 then
    begin
      SetTypedBooleanProperty(aPropertyId, lMask, aValue);
    end else begin
      SetFallbackProperty(aPropertyId, aValue);
    end;
  end;
end;

procedure TAccessibilityProviderNode.UpdateFragmentRootCacheRecursive(aNearestRoot: TAccessibilityProviderNode);
var
  i: Integer;
  lRootNode: TAccessibilityProviderNode;
begin
  lRootNode := aNearestRoot;
  if (Self is TAccessibilityProviderRoot) or IsHostedFragmentRoot then
  begin
    lRootNode := Self;
  end;

  fFragmentRootNode := lRootNode;
  if fChildren = nil then
  begin
    Exit;
  end;

  for i := 0 to Pred(fChildren.Count) do
  begin
    fChildNodes[i].UpdateFragmentRootCacheRecursive(lRootNode);
  end;
end;

function TAccessibilityProviderNode.TryGetBooleanProperty(aPropertyId: PROPERTYID; out aValue: Boolean): Boolean;
var
  lMask: Byte;
  lValue: OleVariant;
begin
  aValue := False;
  if IsDisconnected then
  begin
    Exit(False);
  end;

  lMask := BoolPropMask(aPropertyId);
  if (lMask <> 0) and ((fBoolPropsPresent and lMask) <> 0) then
  begin
    aValue := (fBoolPropsValue and lMask) <> 0;
    Exit(True);
  end;

  Result := TryGetPropertyValueDirect(aPropertyId, lValue) and not VarIsEmpty(lValue) and not VarIsNull(lValue);
  if Result then
  begin
    aValue := Boolean(lValue);
  end;
end;

function TAccessibilityProviderNode.TryGetScreenScaleWindow(out aWindow: HWND): Boolean;
var
  lRootNode: TAccessibilityProviderNode;
begin
  aWindow := 0;
  if IsDisconnected then
  begin
    Exit(False);
  end;

  if fHwnd <> 0 then
  begin
    aWindow := fHwnd;
    Exit(True);
  end;

  lRootNode := FragmentRootNodeCachedOrComputed;
  while (lRootNode <> nil) and (lRootNode.fHwnd = 0) and lRootNode.IsHostedFragmentRoot do
  begin
    if lRootNode.fParent = nil then
    begin
      lRootNode := nil;
    end else begin
      lRootNode := lRootNode.fParent.FragmentRootNodeCachedOrComputed;
    end;
  end;

  Result := (lRootNode <> nil) and (lRootNode.fHwnd <> 0);
  if Result then
  begin
    aWindow := lRootNode.fHwnd;
  end;
end;

function TAccessibilityProviderNode.TryGetIntegerProperty(aPropertyId: PROPERTYID; out aValue: Integer): Boolean;
var
  lValue: OleVariant;
begin
  aValue := 0;
  if IsDisconnected then
  begin
    Exit(False);
  end;

  if (aPropertyId = UIA_ControlTypePropertyId) and fHasControlTypeProperty then
  begin
    aValue := fControlTypeProperty;
    Exit(True);
  end;

  Result := TryGetPropertyValueDirect(aPropertyId, lValue) and not VarIsEmpty(lValue) and not VarIsNull(lValue);
  if Result then
  begin
    aValue := Integer(lValue);
  end;
end;

function TAccessibilityProviderNode.TryGetBoundingRectangle(out aValue: UiaRect): Boolean;
begin
  aValue := Default(UiaRect);
  Result := not IsDisconnected;
  if Result then
  begin
    DoGetBoundingRectangle(aValue);
  end;
end;

function TAccessibilityProviderNode.TryGetNativeWindowHandle(out aValue: HWND): Boolean;
begin
  aValue := 0;
  Result := (not IsDisconnected) and (fHwnd <> 0);
  if Result then
  begin
    aValue := fHwnd;
  end;
end;

function TAccessibilityProviderNode.TryGetStoredPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
begin
  aValue := Unassigned;
  case aPropertyId of
    UIA_AutomationIdPropertyId:
      begin
        Result := fHasAutomationIdProperty;
        if Result then
        begin
          aValue := fAutomationIdProperty;
        end else begin
          Result := TryGetFallbackProperty(aPropertyId, aValue);
        end;
      end;
    UIA_ClassNamePropertyId:
      begin
        Result := fHasClassNameProperty;
        if Result then
        begin
          aValue := fClassNameProperty;
        end else begin
          Result := TryGetFallbackProperty(aPropertyId, aValue);
        end;
      end;
    UIA_ControlTypePropertyId:
      begin
        Result := fHasControlTypeProperty;
        if Result then
        begin
          aValue := fControlTypeProperty;
        end else begin
          Result := TryGetFallbackProperty(aPropertyId, aValue);
        end;
      end;
    UIA_FrameworkIdPropertyId:
      begin
        Result := fHasFrameworkIdProperty;
        if Result then
        begin
          aValue := fFrameworkIdProperty;
        end else begin
          Result := TryGetFallbackProperty(aPropertyId, aValue);
        end;
      end;
    UIA_HelpTextPropertyId:
      begin
        Result := fHasHelpTextProperty;
        if Result then
        begin
          aValue := fHelpTextProperty;
        end else begin
          Result := TryGetFallbackProperty(aPropertyId, aValue);
        end;
      end;
    UIA_ItemStatusPropertyId:
      begin
        Result := fHasItemStatusProperty;
        if Result then
        begin
          aValue := fItemStatusProperty;
        end else begin
          Result := TryGetFallbackProperty(aPropertyId, aValue);
        end;
      end;
    UIA_ItemTypePropertyId:
      begin
        Result := fHasItemTypeProperty;
        if Result then
        begin
          aValue := fItemTypeProperty;
        end else begin
          Result := TryGetFallbackProperty(aPropertyId, aValue);
        end;
      end;
    UIA_NamePropertyId:
      begin
        Result := fHasNameProperty;
        if Result then
        begin
          aValue := fNameProperty;
        end else begin
          Result := TryGetFallbackProperty(aPropertyId, aValue);
        end;
      end;
  else
    begin
      if (fBoolPropsPresent <> 0) then
      begin
        case aPropertyId of
          UIA_IsControlElementPropertyId:
            if (fBoolPropsPresent and cBoolPropIsControlElement) <> 0 then
            begin
              aValue := (fBoolPropsValue and cBoolPropIsControlElement) <> 0;
              Exit(True);
            end;
          UIA_IsContentElementPropertyId:
            if (fBoolPropsPresent and cBoolPropIsContentElement) <> 0 then
            begin
              aValue := (fBoolPropsValue and cBoolPropIsContentElement) <> 0;
              Exit(True);
            end;
          UIA_IsEnabledPropertyId:
            if (fBoolPropsPresent and cBoolPropIsEnabled) <> 0 then
            begin
              aValue := (fBoolPropsValue and cBoolPropIsEnabled) <> 0;
              Exit(True);
            end;
          UIA_IsKeyboardFocusablePropertyId:
            if (fBoolPropsPresent and cBoolPropIsKeyboardFocusable) <> 0 then
            begin
              aValue := (fBoolPropsValue and cBoolPropIsKeyboardFocusable) <> 0;
              Exit(True);
            end;
          UIA_HasKeyboardFocusPropertyId:
            if (fBoolPropsPresent and cBoolPropHasKeyboardFocus) <> 0 then
            begin
              aValue := (fBoolPropsValue and cBoolPropHasKeyboardFocus) <> 0;
              Exit(True);
            end;
          UIA_IsOffscreenPropertyId:
            if (fBoolPropsPresent and cBoolPropIsOffscreen) <> 0 then
            begin
              aValue := (fBoolPropsValue and cBoolPropIsOffscreen) <> 0;
              Exit(True);
            end;
          UIA_IsPasswordPropertyId:
            if (fBoolPropsPresent and cBoolPropIsPassword) <> 0 then
            begin
              aValue := (fBoolPropsValue and cBoolPropIsPassword) <> 0;
              Exit(True);
            end;
        end;
      end;
      Result := TryGetFallbackProperty(aPropertyId, aValue);
    end;
  end;
end;

function TAccessibilityProviderNode.TryGetPropertyValueDirect(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
begin
  aValue := Unassigned;
  if IsDisconnected then
  begin
    Exit(False);
  end;

  Result := TryGetStoredPropertyValue(aPropertyId, aValue) or DoGetPropertyValue(aPropertyId, aValue);
end;

function TAccessibilityProviderNode.TryGetStringProperty(aPropertyId: PROPERTYID; out aValue: string): Boolean;
var
  lValue: OleVariant;
begin
  aValue := '';
  if IsDisconnected then
  begin
    Exit(False);
  end;

  case aPropertyId of
    UIA_AutomationIdPropertyId:
      if fHasAutomationIdProperty then
      begin
        aValue := fAutomationIdProperty;
        Exit(True);
      end;
    UIA_ClassNamePropertyId:
      if fHasClassNameProperty then
      begin
        aValue := fClassNameProperty;
        Exit(True);
      end;
    UIA_FrameworkIdPropertyId:
      if fHasFrameworkIdProperty then
      begin
        aValue := fFrameworkIdProperty;
        Exit(True);
      end;
    UIA_HelpTextPropertyId:
      if fHasHelpTextProperty then
      begin
        aValue := fHelpTextProperty;
        Exit(True);
      end;
    UIA_ItemStatusPropertyId:
      if fHasItemStatusProperty then
      begin
        aValue := fItemStatusProperty;
        Exit(True);
      end;
    UIA_ItemTypePropertyId:
      if fHasItemTypeProperty then
      begin
        aValue := fItemTypeProperty;
        Exit(True);
      end;
    UIA_NamePropertyId:
      if fHasNameProperty then
      begin
        aValue := fNameProperty;
        Exit(True);
      end;
  end;

  Result := TryGetPropertyValueDirect(aPropertyId, lValue) and not VarIsEmpty(lValue) and not VarIsNull(lValue);
  if Result then
  begin
    aValue := string(lValue);
  end;
end;

function TAccessibilityProviderNode.TryGetSpeechProperties(out aName: string; out aValueText: string;
  out aHelpText: string): Boolean;
begin
  aName := '';
  aValueText := '';
  aHelpText := '';
  Result := not IsDisconnected;
  if not Result then
  begin
    Exit;
  end;

  if fHasNameProperty then
  begin
    aName := fNameProperty;
  end else begin
    TryGetStringProperty(UIA_NamePropertyId, aName);
  end;

  TryGetValueText(aValueText);
  if fHasHelpTextProperty then
  begin
    aHelpText := fHelpTextProperty;
  end else begin
    TryGetStringProperty(UIA_HelpTextPropertyId, aHelpText);
  end;
end;

function TAccessibilityProviderNode.TryGetValueText(out aValue: string): Boolean;
var
  lPattern: IUnknown;
  lPreviousFailures: NativeUInt;
  lValue: WideString;
  lValueProvider: IValueProvider;
begin
  aValue := '';
  Result := False;
  if IsDisconnected then
  begin
    Exit;
  end;

  lPattern := DoGetPatternProvider(UIA_ValuePatternId);
  if (lPattern = nil) or not Supports(lPattern, IValueProvider, lValueProvider) then
  begin
    Exit;
  end;

  lValue := '';
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  Result := TAccessibilityDiagnostics.ProviderCallSucceeded(lValueProvider.Get_Value(lValue), lPreviousFailures,
    'Provider Get_Value', True);
  if Result then
  begin
    aValue := string(lValue);
  end;
end;

function TAccessibilityProviderRoot.DoElementProviderFromPoint(aX: Double; aY: Double;
  out aProvider: IRawElementProviderFragment): HResult;
begin
  aProvider := nil;
  FindDescendantFromPoint(aX, aY, aProvider);
  Result := S_OK;
end;

constructor TAccessibilityHostedFragmentRoot.CreateNode(const aRuntimeId: array of Integer; aHwnd: HWND;
  const aApi: IAccessibilityUiaApi; aOwner: TComponent);
begin
  inherited CreateNode(aRuntimeId, aHwnd, aApi, aOwner);
  SetPublishNativeWindowHandle(True);
  SetOverrideNativeProvider(False);
end;

function TAccessibilityHostedFragmentRoot.IsHostedFragmentRoot: Boolean;
begin
  Result := True;
end;

function TAccessibilityHostedFragmentRoot.SemanticParent: IRawElementProviderSimple;
begin
  Result := ParentRawElementProvider;
end;

function TAccessibilityProviderRoot.DoGetFocus(out aProvider: IRawElementProviderFragment): HResult;
begin
  aProvider := nil;
  Result := S_OK;
end;

function TAccessibilityProviderRoot.DirectElementProviderFromPoint(aX: Double; aY: Double;
  out aProvider: IRawElementProviderSimple): HResult;
var
  lProvider: IRawElementProviderFragment;
begin
  aProvider := nil;
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  lProvider := nil;
  Result := DoElementProviderFromPoint(aX, aY, lProvider);
  if (Result = S_OK) and (lProvider <> nil) and not Supports(lProvider, IRawElementProviderSimple, aProvider) then
  begin
    Result := E_NOINTERFACE;
  end;
end;

function TAccessibilityProviderRoot.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
var
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  try
    StartProviderBoundaryTiming('ElementProviderFromPoint', lStopwatch, lMetricsEnabled);
    try
      aRetVal := nil;
      if IsDisconnected then
      begin
        if TAccessibilityDiagnostics.Enabled then
        begin
          TAccessibilityDiagnostics.Log(Format(
            'UIA ElementProviderFromPoint x=%.0f y=%.0f result=UIA_E_ELEMENTNOTAVAILABLE', [aX, aY]));
        end;
        Exit(UIA_E_ELEMENTNOTAVAILABLE);
      end;

      Result := DoElementProviderFromPoint(aX, aY, aRetVal);
      if (Result = S_OK) and (aRetVal <> nil) then
      begin
        TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
      end;
      if TAccessibilityDiagnostics.Enabled then
      begin
        TAccessibilityDiagnostics.Log(Format(
          'UIA ElementProviderFromPoint x=%.0f y=%.0f hresult=$%s providerPresent=%s',
          [aX, aY, SignedDWordHex(Result), BoolToStr(aRetVal <> nil, True)]));
      end;
    finally
      FinishProviderBoundaryTiming(pbcRootElementProviderFromPoint, lStopwatch, lMetricsEnabled);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA ElementProviderFromPoint', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityProviderRoot.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
var
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  try
    StartProviderBoundaryTiming('GetFocus', lStopwatch, lMetricsEnabled);
    try
      aRetVal := nil;
      if IsDisconnected then
      begin
        Exit(UIA_E_ELEMENTNOTAVAILABLE);
      end;

      Result := DoGetFocus(aRetVal);
      if (Result = S_OK) and (aRetVal <> nil) then
      begin
        TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
      end;
    finally
      FinishProviderBoundaryTiming(pbcRootGetFocus, lStopwatch, lMetricsEnabled);
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetFocus', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

class function TAccessibilityProviderFactory.CreateFragment(const aRuntimeId: array of Integer;
  const aApi: IAccessibilityUiaApi; aOwner: TComponent): IAccessibilityProviderNode;
begin
  Result := TAccessibilityProviderNode.CreateNode(aRuntimeId, 0, aApi, aOwner);
end;

class function TAccessibilityProviderFactory.CreateRoot(const aRuntimeId: array of Integer; aHwnd: HWND;
  const aApi: IAccessibilityUiaApi; aOwner: TComponent): IAccessibilityProviderNode;
var
  lRootNode: TAccessibilityProviderNode;
begin
  lRootNode := TAccessibilityProviderRoot.CreateNode(aRuntimeId, aHwnd, ResolveApi(aApi), aOwner);
  lRootNode.UpdateFragmentRootCacheRecursive(nil);
  Result := lRootNode; //PALOFF WARN53 factory returns the node interface
end;

class procedure TAccessibilityProviderEvents.BeginEventBatch;
begin
  if gEventBatchDepth = 0 then
  begin
    gEventBatchClientsAreListening := False;
    gEventBatchHasClientsAreListening := False;
    TAccessibilityDiagnostics.RecordProviderEventBatch;
  end;

  Inc(gEventBatchDepth);
end;

class procedure TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(aClientsAreListening: Boolean);
begin
  BeginEventBatch;
  if gEventBatchDepth = 1 then
  begin
    gEventBatchClientsAreListening := aClientsAreListening;
    gEventBatchHasClientsAreListening := True;
  end;
end;

class function TAccessibilityProviderEvents.ClientsAreListening(const aApi: IAccessibilityUiaApi): Boolean;
var
  lApi: IAccessibilityUiaApi;
begin
  Result := ResolveEventApiAndCheckClientsAreListening(aApi, lApi);
end;

class procedure TAccessibilityProviderEvents.EndEventBatch;
begin
  if gEventBatchDepth <= 0 then
  begin
    Exit;
  end;

  Dec(gEventBatchDepth);
  if gEventBatchDepth = 0 then
  begin
    gEventBatchClientsAreListening := False;
    gEventBatchHasClientsAreListening := False;
  end;
end;

class function TAccessibilityProviderEvents.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple;
  aEventId: EVENTID; const aApi: IAccessibilityUiaApi): Boolean;
var
  lApi: IAccessibilityUiaApi;
begin
  Result := False;
  if aProvider = nil then
  begin
    Exit;
  end;

  if not ResolveEventApiAndCheckClientsAreListening(aApi, lApi) then
  begin
    Exit;
  end;

  Result := lApi.RaiseAutomationEvent(aProvider, aEventId) = S_OK;
  if Result then
  begin
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aProvider);
    TAccessibilityDiagnostics.RecordSupplementalUiaAutomationEvent(aEventId);
  end;
end;

class function TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(
  const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID; const aOldValue: OleVariant;
  const aNewValue: OleVariant; const aApi: IAccessibilityUiaApi): Boolean;
var
  lApi: IAccessibilityUiaApi;
begin
  Result := False;
  if aProvider = nil then
  begin
    Exit;
  end;

  if not ResolveEventApiAndCheckClientsAreListening(aApi, lApi) then
  begin
    Exit;
  end;

  Result := lApi.RaiseAutomationPropertyChanged(aProvider, aPropertyId, aOldValue, aNewValue) = S_OK;
  if Result then
  begin
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aProvider);
    TAccessibilityProviderCoreInternals.MarkVariantProviderExposedToUia(aOldValue);
    TAccessibilityProviderCoreInternals.MarkVariantProviderExposedToUia(aNewValue);
    TAccessibilityDiagnostics.RecordSupplementalUiaPropertyChangedEvent(aPropertyId);
  end;
end;

class function TAccessibilityProviderEvents.RaiseNotification(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
  const aActivityId: WideString; const aApi: IAccessibilityUiaApi): Boolean;
begin
  Result := RaiseNotificationResult(aProvider, aNotificationKind, aNotificationProcessing, aDisplayString,
    aActivityId, aApi) = S_OK;
end;

class function TAccessibilityProviderEvents.RaiseNotificationResult(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
  const aActivityId: WideString; const aApi: IAccessibilityUiaApi): HResult;
var
  lApi: IAccessibilityUiaApi;
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  Result := S_FALSE;
  if aProvider = nil then
  begin
    Exit;
  end;

  if not ResolveEventApiAndCheckClientsAreListening(aApi, lApi) then
  begin
    Exit;
  end;

  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;
  try
    Result := lApi.RaiseNotification(aProvider, aNotificationKind, aNotificationProcessing, aDisplayString,
      aActivityId);
  finally
    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordProviderNotification(lStopwatch.ElapsedTicks);
    end;
  end;
  if Result = S_OK then
  begin
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aProvider);
    TAccessibilityDiagnostics.RecordSupplementalUiaNotificationEvent;
  end;
end;

class function TAccessibilityProviderEvents.RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
  aStructureChangeType: StructureChangeType; const aRuntimeId: array of Integer;
  const aApi: IAccessibilityUiaApi): Boolean;
var
  lApi: IAccessibilityUiaApi;
begin
  Result := False;
  if aProvider = nil then
  begin
    Exit;
  end;

  if not ResolveEventApiAndCheckClientsAreListening(aApi, lApi) then
  begin
    Exit;
  end;

  Result := lApi.RaiseStructureChanged(aProvider, aStructureChangeType, CopyRuntimeId(aRuntimeId)) = S_OK;
  if Result then
  begin
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aProvider);
    TAccessibilityDiagnostics.RecordSupplementalUiaStructureChangedEvent;
  end;
end;

class function TAccessibilityProviderWindowMessages.TryHandleGetObject(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple; const aApi: IAccessibilityUiaApi; out aResult: LRESULT): Boolean;
var
  lApi: IAccessibilityUiaApi;
  lIsUiaRoot: Boolean;
begin
  aResult := 0;
  Result := False;
  lIsUiaRoot := GetObjectIdMatches(aLParam, DWORD(UiaRootObjectId));
  if lIsUiaRoot and (gHostProviderBypassHwnd <> 0) and (aHwnd = gHostProviderBypassHwnd) then
  begin
    if TAccessibilityDiagnostics.Enabled then
    begin
      TAccessibilityDiagnostics.Log(Format('WM_GETOBJECT bypassed for native host provider hwnd=%d', [aHwnd]));
    end;
    Exit;
  end;

  if (not lIsUiaRoot) or (aProvider = nil) then
  begin
    if TAccessibilityDiagnostics.Enabled then
    begin
      TAccessibilityDiagnostics.Log(Format('WM_GETOBJECT ignored hwnd=%d lParam=%d providerPresent=%s',
        [aHwnd, aLParam, BoolToStr(aProvider <> nil, True)]));
    end;
    Exit;
  end;

  try
    lApi := ResolveApi(aApi);
    aResult := lApi.ReturnRawElementProvider(aHwnd, aWParam, aLParam, aProvider);
  except
    // Continue to the previous WindowProc when the UIA handout fails.
    LogProviderBoundaryException(aProvider, 'UIA WM_GETOBJECT', ExceptObject);
    Exit;
  end;
  if TAccessibilityDiagnostics.Enabled then
  begin
    TAccessibilityDiagnostics.Log(Format(
      'WM_GETOBJECT returned framework provider hwnd=%d wParam=%d lParam=%d lResult=$%s',
      [aHwnd, aWParam, aLParam, SignedDWordHex(aResult)])); //PALOFF WARN63 WinAPI result formatting
  end;
  if aResult < 0 then
  begin
    if TAccessibilityDiagnostics.Enabled then
    begin
      TAccessibilityDiagnostics.Log(Format('WM_GETOBJECT framework provider rejected hwnd=%d; falling back to native',
        [aHwnd]));
    end;
    aResult := 0;
    Exit;
  end;

  TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aProvider);
  Result := True;
end;

end.
