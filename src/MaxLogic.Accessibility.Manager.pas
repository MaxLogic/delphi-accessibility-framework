unit MaxLogic.Accessibility.Manager;

interface

uses
  System.Classes,
  Winapi.oleacc, Winapi.Windows,
  Vcl.Controls, Vcl.Forms,
  MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner,
  MaxLogic.Accessibility.UIAutomationCore;

type
  IAccessibilityFormInstaller = interface
    ['{F0C5F5C3-2916-4C87-8709-54148F1C31D6}']
    procedure InstallForm(aForm: TCustomForm);
  end;

  IAccessibilityWinEventSink = interface
    ['{2D8FF811-0624-4FD3-8E2A-5CB8D3829C41}']
    procedure NotifyEvent(aEvent: DWORD; aHwnd: HWND; aObjectId: Cardinal; aChildId: Cardinal);
  end;

  TAccessibilityAnnouncementPriority = (apNormal, apUrgent);

  TAccessibilityManager = record
  public
    class procedure Install(aApplication: TApplication); overload; static;
    class procedure Install(aApplication: TApplication; const aRegistry: IAccessibilityAdapterRegistry); overload; static;
    class procedure Install(aApplication: TApplication;
      const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar); overload; static;
    class procedure Install(aForm: TCustomForm); overload; static;
    class procedure Install(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry); overload; static;
    class procedure Install(aForm: TCustomForm;
      const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar); overload; static;
    // Returns the native label naming setting for subsequent form installations. Defaults to True.
    class function NativeLabelNames: Boolean; static;
    class procedure Run(aApplication: TApplication); static;
    // Enables or disables native label names for subsequent form installations.
    class procedure SetNativeLabelNames(aEnabled: Boolean); static;
    // Display a VCL balloon for an explicit action and announce it when it appears.
    class procedure ShowBalloonHint(aControl: TControl; aHint: TCustomHint); static;
    class function TryAnnounce(aForm: TCustomForm; const aText: string): Boolean; overload; static;
    class function TryAnnounce(aForm: TCustomForm; const aText: string; aPriority: TAccessibilityAnnouncementPriority;
      const aActivityId: string = 'vcl-announcement'): Boolean; overload; static;
    class procedure Uninstall; static;
  end;

  TActionMenuMsaaMarshal = function(aWParam: WPARAM; const aAccessible: IAccessible): LRESULT of object;

  TAccessibilityManagerInternals = record
  public
    class function ApplicationInstalled: Boolean; static;
    class procedure DispatchActionMenuFocus(aHwnd: HWND; aChildId: Integer); static;
    class function GridDescriptionReadsSuppressed: Boolean; static;
    class function InstalledFormCount: Integer; static;
    class function ListMaintenanceWindow: HWND; static;
    class procedure NotifyCheckListStateChanged(aList: TWinControl; aIndex: Integer;
      aBeforeOrd, aAfterOrd: Integer); static;
    class procedure NotifyDrawGridDescriptionChanged(aGrid: TWinControl); static;
    class procedure NotifyGridHeadersChanged(aGrid: TWinControl); static;
    class function ReadHintController: TComponent; static;
    class procedure ReadInstalledWindowHooks(aForm: TCustomForm; aChild: TComponent;
      out aFormHook, aChildHook: TComponent); static;
    class procedure ReleaseRetainedWindowHooks; static;
    class procedure ResetProcessCaches; static;
    class procedure SetActionMenuMsaaMarshal(const aMarshal: TActionMenuMsaaMarshal); static;
    class procedure SetFormInstaller(const aInstaller: IAccessibilityFormInstaller); static;
    // Supplies the annotator for subsequent form installations. Nil restores the default.
    class procedure SetNativeNameAnnotator(const aAnnotator: IAccessibilityNativeNameAnnotator); static;
    class procedure SetNativeCheckListStateAnnotator(
      const aAnnotator: IAccessibilityNativeCheckListStateAnnotator); static;
    class procedure SetUiaApi(const aApi: IAccessibilityUiaApi); static;
    class procedure SetWinEventSink(const aSink: IAccessibilityWinEventSink); static;
    class function TryGetInstalledFormProvider(aForm: TCustomForm; out aProvider: IRawElementProviderSimple):
      Boolean; static;
  end;

implementation

uses
  System.Character, System.Diagnostics, System.Generics.Collections, System.SysUtils, System.Types, System.Variants,
  Winapi.Messages,
  Vcl.ActnMan, Vcl.ActnMenus, Vcl.CheckLst, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Grids, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Hints, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclAdapters, MaxLogic.Accessibility.WindowMessages;

const
  cInstallDuringOperationMessage = 'TAccessibilityManager.Install cannot run while an accessibility install or ' +
    'uninstall is in progress; call it after the current call returns.';
  cMaxHoverMissChildCount = 128;
  cHostedGridFocusCheckMessageName = 'MaxLogic.Accessibility.HostedGridFocusCheck';
  cRetryHostedGridFocusTimer = 1;
  cHostedGridFocusRetryIntervalMs = 30;
  // Bounds for install work that callouts can keep adding: forms activated during an install, and scan passes
  // repeated because a callout created, destroyed or reordered forms.
  cMaxPendingActiveFormInstalls = 8;
  cMaxScanPasses = 4;
  cMsaaObjIdClient = Cardinal($FFFFFFFC);
  cListSilentMaintenanceDelayMs = 100;
  cListSilentMaintenanceMessage = WM_APP + 1;
  cListSilentMaintenanceTimer = 1;

type
  TAccessibilityActionMenuWindowHook = class;
  TAccessibilityControlWindowHook = class;
  TAccessibilityFormWindowHook = class;
  TAccessibilityProviderNodeAccess = class(TAccessibilityProviderNode);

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

  TAccessibilityInstalledFormMarker = class(TComponent)
  private
    fHook: TAccessibilityFormWindowHook;
    fFormKey: Pointer;
    fRegistry: IAccessibilityAdapterRegistry;
    fAdapterRegistrars: TArray<TAccessibilityAdapterRegistrar>;
    fUsesAdapterRegistrars: Boolean;
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;
    class function FindOn(aForm: TCustomForm): TAccessibilityInstalledFormMarker; static;
    procedure InstallProvider(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
      const aApi: IAccessibilityUiaApi);
    function AdapterRegistrarsMatch(const aRegistrars: array of TAccessibilityAdapterRegistrar): Boolean;
    procedure RememberAdapterRegistrars(const aRegistrars: array of TAccessibilityAdapterRegistrar);
    procedure RememberRegistry(const aRegistry: IAccessibilityAdapterRegistry);
    function Registry: IAccessibilityAdapterRegistry;
    function RegistryMatches(const aRegistry: IAccessibilityAdapterRegistry): Boolean;
  end;

  TAccessibilityActionMenuWindowHook = class(TComponent)
  private
    fActionBar: TCustomActionBar;
    fApi: IAccessibilityUiaApi;
    fDispatchDepth: Integer;
    fHwnd: HWND;
    fMsaaAccessible: IAccessible;
    fOriginalWindowProc: TWndMethod;
    fOwnerHooks: TObjectList<TAccessibilityActionMenuWindowHook>;
    fPassive: Boolean;
    fProvider: IAccessibilityProviderNode;
    fUiaProviderReturned: Boolean;
    procedure Detach;
    procedure EndDispatch;
    procedure EnsureProvider;
    procedure ReleaseProvider;
    function TryHandleAccessibilityMessage(var aMessage: TMessage): Boolean;
    function TryHandleMsaaRequest(var aMessage: TMessage): Boolean;
    function TryHandleUiaRequest(var aMessage: TMessage): Boolean;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(aActionBar: TCustomActionBar; const aApi: IAccessibilityUiaApi;
      aOwnerHooks: TObjectList<TAccessibilityActionMenuWindowHook>); reintroduce;
    destructor Destroy; override;
    function Matches(aActionBar: TCustomActionBar): Boolean;
    procedure Passivate;
    function PublishSelection(const aCaption: string; aEnabled: Boolean): Boolean;
    procedure WindowProc(var aMessage: TMessage);
  end;

  THostedGridRecreation = class
  private
    fPending: TDictionary<WPARAM, TAccessibilityControlWindowHook>;
    fCheckMessage: UINT;
    fCheckPosted: Boolean;
    fRetryTimer: UINT_PTR;
    fSequence: WPARAM;
    fWindow: HWND;
    function ArmRetryTimer: Boolean;
    function PostCheck: Boolean;
    procedure RetryChecks;
    procedure StopRetryTimer;
    procedure StopWakeups;
    procedure WindowProc(var aMessage: TMessage);
  public
    destructor Destroy; override;
    procedure Cancel(aHook: TAccessibilityControlWindowHook);
    procedure CheckFocus(aToken: WPARAM);
    procedure Clear;
    // Frees the pending map while no check is pending and no wake-up window exists. Request creates it again.
    procedure ReleaseIdleStorage;
    procedure Request(aHook: TAccessibilityControlWindowHook);
  end;

  TAccessibilityFormWindowHook = class(TComponent)
  private
    fApi: IAccessibilityUiaApi;
    fChildHooks: TList<TAccessibilityControlWindowHook>;
    fChildHooksByControl: TDictionary<Pointer, TAccessibilityControlWindowHook>;
    fDirtyProviders: TDictionary<Pointer, IRawElementProviderSimple>;
    fForm: TCustomForm;
    fHoverCache: THoverCache;
    fMsaaAccessible: IAccessible;
    fNativeLabelNameChanges: TList<TNativeLabelNameChange>;
    fNativeLabelNames: TDictionary<Pointer, TNativeLabelNameEntry>;
    fNativeLabelNamesEnabled: Boolean;
    fNativeNameAnnotator: IAccessibilityNativeNameAnnotator;
    fNativeNameUnavailableLogged: Boolean;
    fObservedRevision: Integer;
    fObservedScan: IAccessibilityObservedFormScan;
    fOriginalWindowProc: TWndMethod;
    fPassive: Boolean;
    fProvider: IAccessibilityProviderNode;
    fRetained: Boolean;
    fRuntimeInternal: IAccessibilityVclProviderRuntimeInternal;
    fDispatchDepth: Integer;
    fRuntimeGridNames: TDictionary<IUnknown, TRuntimeGridItemSnapshot>;
    fRuntimeGridShapes: THashSet<Pointer>;
    fRuntimeGridVisited: TDictionary<IUnknown, Byte>;
    fRuntimeProperties: TDictionary<Pointer, TRuntimeProviderSnapshot>;
    fUiaProviderReturned: Boolean;
    procedure ApplyNativeLabelName(const aChange: TNativeLabelNameChange;
      const aAnnotator: IAccessibilityNativeNameAnnotator);
    procedure ApplyNativeLabelNameChanges(const aChanges: array of TNativeLabelNameChange);
    procedure ApplyNativeLabelNameClear(const aEntry: TNativeLabelNameEntry;
      const aAnnotator: IAccessibilityNativeNameAnnotator);
    procedure ClearNativeLabelNames;
    function ControlIsHooked(aControl: TWinControl): Boolean;
    function TryGetLiveControlHook(aControl: TWinControl; out aHook: TAccessibilityControlWindowHook): Boolean;
    procedure Detach;
    procedure HandleActiveWindowMessage(var aMessage: TMessage);
    procedure ReleaseIfUnchained;
    procedure DisconnectProvider;
    procedure HookChildProviderWindows;
    procedure HookControlWindow(aControl: TWinControl; const aProvider: IRawElementProviderSimple;
      aPreserveNativeWindowAccessibility: Boolean; aDirectGridEditor: Boolean = False);
    function HookGridEditor(aControl: TWinControl): Boolean;
    procedure HookMissingWindowControls(aParent: TWinControl);
    procedure HookProviderWindow(const aProvider: IRawElementProviderSimple);
    procedure HookRadioGroupButtonWindows(aRadioGroup: TRadioGroup; const aProvider: IRawElementProviderSimple);
    procedure NativeLabelNameWindowCreated(aControl: TWinControl);
    procedure NativeLabelNameWindowDestroying(aControl: TWinControl);
    procedure SynchronizeNativeLabelNames(const aTree: IAccessibilityScanTree;
      aEstablishBaseline: Boolean = False);
    procedure MaybeRaiseProviderHoverPoints(const aPoints: THoverPoints; aClientsKnown: Boolean;
      aClientsListening: Boolean);
    procedure NotifyProviderWinEvent(const aProvider: IRawElementProviderSimple; aEvent: DWORD);
    procedure PruneRuntimeGridNames(aGridKey: Pointer = nil);
    procedure PruneRuntimePropertySnapshots(const aTree: IAccessibilityScanTree);
    function RuntimeSyncActive: Boolean;
    function PublishAnnouncement(const aText, aActivityId: string;
      aPriority: TAccessibilityAnnouncementPriority): Boolean;
    function ReconcileRuntimeHierarchy(aPublishChanges: Boolean): Boolean;
    function Passivate: Boolean;
    procedure ReleaseChildHooks;
    procedure ReleaseObsoleteChildHooks;
    procedure RefreshRuntimeProperties(aPublishChanges: Boolean);
    function TryQueueChangedRuntimeGrids: Boolean;
    procedure MarkRuntimePropertiesDirty(const aProvider: IRawElementProviderSimple);
    procedure SynchronizeProviderProperties(const aProvider: IRawElementProviderSimple; aIsRoot: Boolean;
      aPublishChanges: Boolean; aRecurseChildren: Boolean; aGridKey: Pointer = nil);
    procedure SynchronizeRuntimeProperties;
    function TryGetNativeLabelName(const aAssociation: TAccessibilityNativeLabelAssociation;
      out aEntry: TNativeLabelNameEntry): Boolean;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    class procedure ReleaseRetainedHooks; static;
    constructor Create(aForm: TCustomForm; const aProvider: IAccessibilityProviderNode;
      const aRegistry: IAccessibilityAdapterRegistry; const aApi: IAccessibilityUiaApi;
      const aObservedScan: IAccessibilityObservedFormScan = nil;
      const aInitialTree: IAccessibilityScanTree = nil); reintroduce;
    destructor Destroy; override;
    procedure WindowProc(var aMessage: TMessage);
  end;

  TControlHookFlag = (
    chfListBox,
    chfCheckListBox,
    chfCombo,
    chfEdit,
    chfMemo,
    chfTabControl,
    chfRadioGroup,
    chfRadioButton,
    chfInplaceEdit,
    chfDrawGrid
  );
  TControlHookFlags = set of TControlHookFlag;

  TAccessibilityControlWindowHook = class(TComponent)
  private
    fApi: IAccessibilityUiaApi;
    fControl: TWinControl;
    fControlFlags: TControlHookFlags;
    fControlKey: Pointer;
    fFocusPublished: Boolean;
    fFormHook: TAccessibilityFormWindowHook;
    fHasLastGridCell: Boolean;
    fHasLastListBoxIndex: Boolean;
    fHasLastRaisedProviderState: Boolean;
    fHoverCache: THoverCache;
    fLastFocusAnnouncement: string;
    fLastGridCol: Integer;
    fLastGridRow: Integer;
    fLastListBoxIndex: Integer;
    fLastRaisedProviderState: TProviderStateSnapshot;
    fListBoxSelectionTracker: IAccessibilityListBoxSelectionTracker;
    fMsaaAccessible: IAccessible;
    fNativeListDispatchActive: Boolean;
    fCheckListStateAnnotatedHwnd: HWND;
    fCheckListSpaceInProgress: Boolean;
    fOriginalWindowProc: TWndMethod;
    fPassive: Boolean;
    fPreserveNativeWindowAccessibility: Boolean;
    fProvider: IRawElementProviderSimple;
    fProviderIsGrid: Boolean;
    fDirectGridEditor: Boolean;
    fGridEditorLoadedCell: TPoint;
    fGridEditorReplacementCell: TPoint;
    fGridEditorLoadedMasked: Boolean;
    fProviderIsHostedGrid: Boolean;
    fHostedGridClickInProgress: Boolean;
    fHostedGridFocusToken: WPARAM;
    fHostedGridHadWindow: Boolean;
    fHostedGridWheelInProgress: Boolean;
    fProviderTracksControlWindow: Boolean;
    fProviderNativeWindowHandleCheckHwnd: HWND;
    fProviderNativeWindowHandleCheckValid: Boolean;
    fProviderPublishesNativeWindowHandle: Boolean;
    fProviderStateMessageDepth: Integer;
    fRetained: Boolean;
    fDispatchDepth: Integer;
    fRootProvider: IRawElementProviderSimple;
    fUiaProviderReturned: Boolean;
    procedure Detach;
    procedure HandleActiveWindowMessage(var aMessage: TMessage);
    procedure HandleGridEditorWindowMessage(var aMessage: TMessage);
    function CurrentGridEditorCell: TPoint;
    procedure RememberGridEditorLoad(const aCell: TPoint);
    procedure HandleHostedGridClick(var aMessage: TMessage);
    procedure CancelHostedGridFocusCheck;
    function HostedGridFormMarker: TAccessibilityInstalledFormMarker;
    function HostedGridIsRecreating(aIncludeWindowOwners: Boolean): Boolean;
    procedure ObserveHostedGridFocusMessage(const aMessage: TMessage);
    procedure RequestHostedGridFocusCheck;
    procedure PublishRecreatedHostedGridFocus;
    procedure HandleHostedGridWheel(var aMessage: TMessage);
    procedure AttachCheckListStateAnnotation(aHwnd: HWND);
    procedure DetachCheckListStateAnnotation;
    procedure HandleCheckListToggle(var aMessage: TMessage);
    procedure NotifyCheckListItemStateChange(aIndex: Integer; aBefore, aAfter: TCheckBoxState);
    procedure ReleaseIfUnchained;
    function FrameworkOwnsControlWindow: Boolean;
    function GridCellChanged: Boolean;
    procedure InitializeGridCellTracking;
    procedure InitializeListBoxItemTracking;
    function ListBoxItemChanged: Boolean;
    function NativeListBoxShouldHandleGetObject(const aMessage: TMessage): Boolean;
    function NativeListBoxShouldHandleNavigationMessage(const aMessage: TMessage): Boolean;
    function NativeFocusUsesOnlyNativeStateEvents: Boolean;
    function OwnsFocusWindow(aWindow: HWND): Boolean;
    procedure NotifyListBoxSelectionMayHaveChanged;
    function CanPublishStringGridFocus: Boolean;
    procedure MaybeRaiseGridFocusChanged(aUiaClientsListening: Boolean);
    procedure MaybeRaiseListBoxFocusChanged;
    procedure MaybeRaiseProviderHover(aLParam: LPARAM; aClientsKnown: Boolean; aClientsListening: Boolean);
    procedure MaybeRaiseProviderHoverPoints(const aPoints: THoverPoints; aClientsKnown: Boolean;
      aClientsListening: Boolean);
    procedure MaybeRaiseRadioNavigationChanged(aPreviousRadio: TRadioButton);
    function Passivate: Boolean;
    procedure RaiseResolvedProviderHover(const aResolution: THoverResolution; aClientsKnown: Boolean;
      aClientsListening: Boolean);
    function ProviderPublishesControlNativeWindowHandle: Boolean;
    procedure RefreshProviderWindowHandle(aHwnd: HWND);
    procedure RaiseFocusChanged;
    procedure NotifyFocusHint;
    procedure RaiseGridFocusChanged(aSelectionChanged: Boolean);
    procedure RaiseListBoxFocusChanged;
    procedure RaiseRadioNavigationChanged(aSelectedRadio: TRadioButton);
    function TryCurrentSelectedGroupedRadio(out aRadio: TRadioButton): Boolean;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    class procedure ReleaseRetainedHooks; static;
    constructor Create(aControl: TWinControl; const aProvider: IRawElementProviderSimple;
      const aApi: IAccessibilityUiaApi; const aRootProvider: IRawElementProviderSimple;
      aPreserveNativeWindowAccessibility: Boolean; aFormHook: TAccessibilityFormWindowHook;
      aDirectGridEditor: Boolean = False); reintroduce;
    destructor Destroy; override;
    procedure WindowProc(var aMessage: TMessage);
  end;

  // The install or uninstall body that is running. Nested public calls are serialized against it.
  TManagerOperation = (moNone, moInstall, moUninstall);

  TAccessibilityManagerState = class
  private
    fApplicationAdapterRegistrars: TArray<TAccessibilityAdapterRegistrar>;
    fActionMenuGeneration: UInt64;
    fActionMenuHooks: TObjectList<TAccessibilityActionMenuWindowHook>;
    fActionMenuWinEventDispatching: Boolean;
    fActionMenuWinEventHook: THandle;
    fActiveFormInstallPending: Boolean;
    fAppInstalled: Boolean;
    fApplicationRegistry: IAccessibilityAdapterRegistry;
    fApplicationUsesAdapterRegistrars: Boolean;
    fHintController: TAccessibilityHintController;
    fHintControllerAppWide: Boolean;
    fHostedGridRecreation: THostedGridRecreation;
    fIdleHookInstalled: Boolean;
    fIdleFormHooks: TList<TAccessibilityFormWindowHook>;
    fMaintenanceDue: UInt64;
    fMaintenancePosted: Boolean;
    fMaintenanceWindow: HWND;
    // One plus the enclosing list dispatch depth, or zero when no protected idle is pending.
    fNativeListProtectedIdleDepth: Integer;
    fSynchronizingForms: Boolean;
    fFormInstaller: IAccessibilityFormInstaller;
    fOperation: TManagerOperation;
    // Set when unit finalization released the state while an operation was in flight; that operation frees it.
    fReleaseWhenOperationEnds: Boolean;
    fScreenHookInstalled: Boolean;
    fUiaApi: IAccessibilityUiaApi;
    fUninstallDeferred: Boolean;
    class procedure ActiveFormChanged(aSender: TObject);
    function ActiveFormWithoutScreenHook: TCustomForm;
    procedure ActionMenuFocusChanged(aHwnd: HWND; aObjectId: Integer; aChildId: Integer);
    class procedure ApplicationIdle(aSender: TObject; var aDone: Boolean);
    procedure BeginInstall;
    procedure CancelListMaintenance;
    procedure DiscoverActiveForm;
    procedure DoInstallApplication(aApplication: TApplication; const aRegistry: IAccessibilityAdapterRegistry);
    procedure DoInstallApplicationWithRegistrars(aApplication: TApplication;
      const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar);
    procedure DoInstallFormWithRegistrars(aForm: TCustomForm;
      const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar);
    procedure DoInstallFormWithRegistry(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry);
    procedure DoUninstall;
    procedure EndInstall;
    procedure InstallPendingActiveForms;
    class procedure ForwardIdleBelow(aSender: TObject; var aDone: Boolean); static;
    procedure EnsureApplicationRegistry(const aRegistry: IAccessibilityAdapterRegistry);
    procedure EnsureFormRegistryAllowed(const aRegistry: IAccessibilityAdapterRegistry);
    procedure EnsureInstalledFormsRegistry(const aRegistry: IAccessibilityAdapterRegistry);
    function GetActionMenuHook(aActionBar: TCustomActionBar): TAccessibilityActionMenuWindowHook;
    function HasMappedActionMenuProvider(aHwnd: HWND): Boolean;
    procedure HookActionMenuWinEvents;
    procedure HookScreen;
    procedure HookApplicationIdle;
    procedure InstallHintController(aApplication: TApplication; aAppWide: Boolean);
    procedure RemoveInstalledMarkers;
    procedure ReleaseActionMenuHooks;
    procedure ReleaseAtFinalization;
    procedure ReleaseHintController;
    procedure RestoreActionMenuWinEventHook;
    procedure RestoreScreenHook;
    procedure RestoreApplicationIdleHook;
    procedure ScanCurrentForms;
    procedure ListMaintenanceWindowProc(var aMessage: TMessage);
    procedure ScheduleListMaintenance;
    procedure SynchronizeInstalledFormProperties;
  public
    constructor Create;
    destructor Destroy; override;
    function InstalledFormCount: Integer;
    procedure InstallApplication(aApplication: TApplication); overload;
    procedure InstallApplication(aApplication: TApplication; const aRegistry: IAccessibilityAdapterRegistry); overload;
    procedure InstallApplication(aApplication: TApplication;
      const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar); overload;
    procedure InstallForm(aForm: TCustomForm); overload;
    procedure InstallForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry); overload;
    procedure InstallForm(aForm: TCustomForm;
      const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar); overload;
    procedure SetFormInstaller(const aInstaller: IAccessibilityFormInstaller);
    procedure SetUiaApi(const aApi: IAccessibilityUiaApi);
    procedure Uninstall;
  end;

const
  // Bounds the idle chain. A handler assigned again cuts the chain above it, so only distinct handlers count; when
  // the chain is full, the oldest (bottom) handler is dropped.
  cMaxIdleHandlers = 32;

type
  // Unmanaged on purpose: a fixed array of method pointers is not finalized with the unit, so the class idle handler
  // still reaches the handlers below a foreign top during VCL shutdown after this unit has finalized.
  TIdleHandlerChain = record
    Count: Integer;
    Items: array[0..Pred(cMaxIdleHandlers)] of TIdleEvent;
  end;

var
  gActionMenuMsaaMarshal: TActionMenuMsaaMarshal;
  // The application's idle handlers that the framework's handler sits above, oldest (bottom) first. Item 0 is
  // usually the handler that preceded the framework; the others covered the framework's handler and were displaced
  // from the top by a later install. Per idle event the class handler calls the top one; a handler that forwards
  // back into it continues one step down, and one that does not forward drops everything below it.
  gIdleHandlers: TIdleHandlerChain;
  // Incremented on every change of gIdleHandlers, so a dispatch knows whether its snapshot is still current.
  gIdleGeneration: Cardinal;
  // The dispatch in progress: a snapshot of gIdleHandlers and its generation, the next index to call (-1: done), a
  // count of nested entries, and the lowest index a non-forwarding handler keeps.
  gIdleSnapshot: TIdleHandlerChain;
  gIdleSnapshotGeneration: Cardinal;
  gIdleEntries: Integer;
  // Guards the class idle handler: a nested entry continues the running dispatch instead of starting another.
  gIdleForwarding: Boolean;
  gIdleKeepFrom: Integer;
  gIdleNext: Integer;
  // Set as the first statement of finalization. Afterwards every public entry point does nothing.
  gManagerFinalized: Boolean;
  gManagerState: TAccessibilityManagerState;
  gNativeLabelNames: Boolean = True;
  gNativeListDispatchDepth: Integer;
  gNativeNameAnnotator: IAccessibilityNativeNameAnnotator;
  gNativeCheckListStateAnnotator: IAccessibilityNativeCheckListStateAnnotator;
  // The handler that preceded the framework's active-form handler. It outlives the state, so the class handler keeps
  // forwarding to it after an uninstall under a covering handler and after unit finalization.
  gPreviousActiveFormChange: TNotifyEvent;
  gRetainedControlHooks: TList<TAccessibilityControlWindowHook>;
  gRetainedFormHooks: TList<TAccessibilityFormWindowHook>;
  gWinEventSink: IAccessibilityWinEventSink;

procedure AccessibilityActionMenuWinEventProc(aHook: THandle; aEvent: DWORD; aHwnd: HWND; aObjectId,
  aChildId: Longint; aEventThread: DWORD; aEventTime: DWORD); stdcall;
begin
  try
    if (gManagerState <> nil) and (aEvent = EVENT_OBJECT_FOCUS) then
    begin
      gManagerState.ActionMenuFocusChanged(aHwnd, aObjectId, aChildId);
    end;
  except
    // An action-menu notification failure cannot unwind through the WinEvent hook.
    TAccessibilityDiagnostics.LogBoundaryException('Action menu WinEvent callback', ExceptObject);
  end;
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

function SameNotifyEvent(const aLeft: TNotifyEvent; const aRight: TNotifyEvent): Boolean;
begin
  Result := (TMethod(aLeft).Code = TMethod(aRight).Code) and (TMethod(aLeft).Data = TMethod(aRight).Data);
end;

function SameIdleEvent(const aLeft: TIdleEvent; const aRight: TIdleEvent): Boolean;
begin
  Result := (TMethod(aLeft).Code = TMethod(aRight).Code) and (TMethod(aLeft).Data = TMethod(aRight).Data);
end;

function IndexOfIdleHandler(const aHandler: TIdleEvent): Integer;
var
  i: Integer;
begin
  for i := Pred(gIdleHandlers.Count) downto 0 do
  begin
    if SameIdleEvent(gIdleHandlers.Items[i], aHandler) then
    begin
      Exit(i);
    end;
  end;
  Result := -1;
end;

// Keeps only the handlers at aFirst and above; the ones below are dropped and their references cleared.
procedure KeepIdleHandlersFrom(aFirst: Integer);
var
  i: Integer;
  lFirst: Integer;
begin
  lFirst := aFirst;
  if lFirst > gIdleHandlers.Count then
  begin
    lFirst := gIdleHandlers.Count;
  end;
  if lFirst <= 0 then
  begin
    Exit;
  end;
  for i := lFirst to Pred(gIdleHandlers.Count) do
  begin
    gIdleHandlers.Items[i - lFirst] := gIdleHandlers.Items[i];
  end;
  for i := gIdleHandlers.Count - lFirst to Pred(gIdleHandlers.Count) do
  begin
    gIdleHandlers.Items[i] := nil;
  end;
  gIdleHandlers.Count := gIdleHandlers.Count - lFirst;
  Inc(gIdleGeneration);
end;

// Keeps only the handlers below aCount; the ones at aCount and above are dropped and their references cleared.
procedure TruncateIdleHandlers(aCount: Integer);
var
  i: Integer;
begin
  for i := aCount to Pred(gIdleHandlers.Count) do
  begin
    gIdleHandlers.Items[i] := nil;
  end;
  if aCount < gIdleHandlers.Count then
  begin
    gIdleHandlers.Count := aCount;
  end;
  Inc(gIdleGeneration);
end;

procedure PushIdleHandler(const aHandler: TIdleEvent);
var
  lIndex: Integer;
begin
  // A handler of the chain assigned again becomes the top: the handlers above it are no longer reachable (the
  // application replaced them), so they are dropped instead of being called below it.
  lIndex := IndexOfIdleHandler(aHandler);
  if lIndex >= 0 then
  begin
    TruncateIdleHandlers(Succ(lIndex));
    Exit;
  end;
  if gIdleHandlers.Count = cMaxIdleHandlers then
  begin
    KeepIdleHandlersFrom(1);
  end;
  gIdleHandlers.Items[gIdleHandlers.Count] := aHandler;
  gIdleHandlers.Count := Succ(gIdleHandlers.Count);
  Inc(gIdleGeneration);
end;

function SameWndMethod(const aLeft: TWndMethod; const aRight: TWndMethod): Boolean;
begin
  Result := (TMethod(aLeft).Code = TMethod(aRight).Code) and (TMethod(aLeft).Data = TMethod(aRight).Data);
end;

function SameRegistry(const aLeft: IAccessibilityAdapterRegistry;
  const aRight: IAccessibilityAdapterRegistry): Boolean;
begin
  Result := aLeft = aRight;
end;

function CreateDefaultRegistryWithAdapters(
  const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar): IAccessibilityAdapterRegistry;
var
  i: Integer;
begin
  Result := TAccessibilityVclAdapters.CreateDefaultRegistry;
  for i := 0 to High(aAdditionalAdapters) do
  begin
    if not Assigned(aAdditionalAdapters[i]) then
    begin
      raise EArgumentException.Create('Additional adapter registrar must not be nil.');
    end;
    aAdditionalAdapters[i](Result);
  end;
end;

function CopyAdapterRegistrars(
  const aRegistrars: array of TAccessibilityAdapterRegistrar): TArray<TAccessibilityAdapterRegistrar>;
var
  i: Integer;
begin
  SetLength(Result, Length(aRegistrars));
  for i := 0 to High(aRegistrars) do
  begin
    Result[i] := aRegistrars[i];
  end;
end;

function SameAdapterRegistrars(const aLeft: TArray<TAccessibilityAdapterRegistrar>;
  const aRight: array of TAccessibilityAdapterRegistrar): Boolean;
var
  i: Integer;
begin
  Result := Length(aLeft) = Length(aRight);
  if not Result then
  begin
    Exit;
  end;

  for i := 0 to High(aLeft) do
  begin
    if PPointer(@aLeft[i])^ <> PPointer(@aRight[i])^ then
    begin
      Exit(False);
    end;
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
      not EqualRect(lBounds, aChildren[i].Bounds) then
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

function ProviderUsesPlatformStateEvents(const aProvider: IRawElementProviderSimple): Boolean; forward;
function ProviderNeedsSupplementalRadioAnnouncements(const aProvider: IRawElementProviderSimple): Boolean; forward;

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

function TryGetManagerState(out aState: TAccessibilityManagerState): Boolean;
begin
  // Never creates a state: after finalization a new one would install hooks that no unit finalization releases.
  if gManagerFinalized then
  begin
    aState := nil;
    Exit(False);
  end;
  aState := gManagerState;
  Result := aState <> nil;
end;

var
  gDefaultVclRegistry: IAccessibilityAdapterRegistry;
  gInstalledFormMarkers: TDictionary<Pointer, TAccessibilityInstalledFormMarker>;

function SharedDefaultVclRegistry: IAccessibilityAdapterRegistry;
begin
  if gDefaultVclRegistry = nil then
  begin
    gDefaultVclRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
  end;
  Result := gDefaultVclRegistry;
end;

constructor TAccessibilityInstalledFormMarker.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);
  if aOwner <> nil then
  begin
    fFormKey := Pointer(aOwner);
    if gInstalledFormMarkers = nil then
    begin
      gInstalledFormMarkers := TDictionary<Pointer, TAccessibilityInstalledFormMarker>.Create;
    end;
    gInstalledFormMarkers.AddOrSetValue(fFormKey, Self);
  end;
end;

destructor TAccessibilityInstalledFormMarker.Destroy;
var
  lCurrent: TAccessibilityInstalledFormMarker;
  lHook: TAccessibilityFormWindowHook;
  lState: TAccessibilityManagerState;
begin
  // The hook's provider disconnect can call out and re-enter Install or Uninstall. Leave the form first, so FindOn
  // and form destruction cannot reach this marker again, and release the hook only through a local reference.
  if (fFormKey <> nil) and (gInstalledFormMarkers <> nil) and
    gInstalledFormMarkers.TryGetValue(fFormKey, lCurrent) and (lCurrent = Self) then
  begin
    gInstalledFormMarkers.Remove(fFormKey);
  end;
  fFormKey := nil;
  if Owner <> nil then
  begin
    Owner.RemoveComponent(Self);
  end;

  lHook := fHook;
  fHook := nil;
  if lHook <> nil then
  begin
    // Finalization clears the global before uninstalling, after the last maintenance dispatch can start.
    if TryGetManagerState(lState) then
    begin
      lState.fIdleFormHooks.Remove(lHook); //PALOFF WARN44 removal is idempotent on failed installation
    end;
    if not lHook.Passivate then
    begin
      lHook.Free;
    end;
  end;

  inherited Destroy;
end;

class function TAccessibilityInstalledFormMarker.FindOn(aForm: TCustomForm): TAccessibilityInstalledFormMarker;
begin
  Result := nil;
  if (aForm = nil) or (gInstalledFormMarkers = nil) then
  begin
    Exit;
  end;

  if not gInstalledFormMarkers.TryGetValue(Pointer(aForm), Result) then
  begin
    Result := nil;
  end;
end;

procedure TAccessibilityInstalledFormMarker.InstallProvider(aForm: TCustomForm;
  const aRegistry: IAccessibilityAdapterRegistry; const aApi: IAccessibilityUiaApi);
var
  lEffectiveRegistry: IAccessibilityAdapterRegistry;
  lObservedScan: IAccessibilityObservedFormScan;
  lProvider: IAccessibilityProviderNode;
  lTree: IAccessibilityScanTree;
begin
  if fHook <> nil then
  begin
    Exit;
  end;

  fRegistry := aRegistry;
  lEffectiveRegistry := aRegistry;
  if lEffectiveRegistry = nil then
  begin
    lEffectiveRegistry := SharedDefaultVclRegistry;
  end;
  lObservedScan := TAccessibilityScanner.ObserveForm(aForm, lEffectiveRegistry, gNativeLabelNames);
  lTree := lObservedScan.Tree;
  lProvider := TAccessibilityVclAdaptersInternals.BuildFormFromTree(aForm, lTree, lEffectiveRegistry, aApi);
  fHook := TAccessibilityFormWindowHook.Create(aForm, lProvider, lEffectiveRegistry, aApi, lObservedScan, lTree);
end;

procedure TAccessibilityInstalledFormMarker.RememberRegistry(const aRegistry: IAccessibilityAdapterRegistry);
begin
  fRegistry := aRegistry;
end;

function TAccessibilityInstalledFormMarker.AdapterRegistrarsMatch(
  const aRegistrars: array of TAccessibilityAdapterRegistrar): Boolean;
begin
  Result := fUsesAdapterRegistrars and SameAdapterRegistrars(fAdapterRegistrars, aRegistrars);
end;

procedure TAccessibilityInstalledFormMarker.RememberAdapterRegistrars(
  const aRegistrars: array of TAccessibilityAdapterRegistrar);
begin
  fAdapterRegistrars := CopyAdapterRegistrars(aRegistrars);
  fUsesAdapterRegistrars := True;
end;

function TAccessibilityInstalledFormMarker.Registry: IAccessibilityAdapterRegistry;
begin
  Result := fRegistry;
end;

function TAccessibilityInstalledFormMarker.RegistryMatches(
  const aRegistry: IAccessibilityAdapterRegistry): Boolean;
begin
  Result := SameRegistry(fRegistry, aRegistry);
end;

constructor TAccessibilityActionMenuWindowHook.Create(aActionBar: TCustomActionBar;
  const aApi: IAccessibilityUiaApi; aOwnerHooks: TObjectList<TAccessibilityActionMenuWindowHook>);
begin
  inherited Create(nil);
  if aActionBar = nil then
  begin
    raise EArgumentException.Create('Action bar must not be nil.');
  end;

  fActionBar := aActionBar;
  fApi := aApi;
  fOwnerHooks := aOwnerHooks;
  fActionBar.FreeNotification(Self);
  fOriginalWindowProc := fActionBar.WindowProc;
  fActionBar.WindowProc := WindowProc;
end;

destructor TAccessibilityActionMenuWindowHook.Destroy;
begin
  Detach;
  try
    ReleaseProvider;
  finally
    inherited Destroy;
  end;
end;

procedure TAccessibilityActionMenuWindowHook.Detach;
begin
  if fActionBar <> nil then
  begin
    if SameWndMethod(fActionBar.WindowProc, WindowProc) then
    begin
      fActionBar.WindowProc := fOriginalWindowProc;
    end;
    fActionBar.RemoveFreeNotification(Self);
    fActionBar := nil;
  end;
end;

procedure TAccessibilityActionMenuWindowHook.EndDispatch;
begin
  Dec(fDispatchDepth);
  // The host can restore its saved procedure between calls. A covered hook
  // stays alive through the action bar's FreeNotification, including shutdown.
  if (fDispatchDepth = 0) and fPassive and
    ((fActionBar = nil) or SameWndMethod(fActionBar.WindowProc, WindowProc)) then
  begin
    Free; //FI:W515 - Safe after the final dispatch when passive and no longer covered by another hook.
  end;
end;

procedure TAccessibilityActionMenuWindowHook.EnsureProvider;
var
  lHwnd: HWND;
begin
  if (fActionBar = nil) or not fActionBar.HandleAllocated then
  begin
    Exit;
  end;

  lHwnd := fActionBar.Handle;
  if (fProvider <> nil) and (fHwnd = lHwnd) then
  begin
    Exit;
  end;

  ReleaseProvider;
  if fPassive or (fActionBar = nil) or not fActionBar.HandleAllocated or (fActionBar.Handle <> lHwnd) then
  begin
    Exit;
  end;

  fHwnd := lHwnd;
  fProvider := TAccessibilityProviderFactory.CreateRoot([4], fHwnd, fApi);
  fProvider.SetProperty(UIA_ControlTypePropertyId, UIA_MenuItemControlTypeId);
  fProvider.SetProperty(UIA_ClassNamePropertyId, fActionBar.ClassName);
  fProvider.SetProperty(UIA_FrameworkIdPropertyId, 'VCL');
  fProvider.SetProperty(UIA_IsContentElementPropertyId, True);
  fProvider.SetProperty(UIA_IsControlElementPropertyId, True);
  fProvider.SetProperty(UIA_IsOffscreenPropertyId, False);
  fProvider.SetProperty(UIA_IsKeyboardFocusablePropertyId, True);
end;

function TAccessibilityActionMenuWindowHook.Matches(aActionBar: TCustomActionBar): Boolean;
begin
  Result := fActionBar = aActionBar;
end;

procedure TAccessibilityActionMenuWindowHook.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fActionBar) then
  begin
    Inc(fDispatchDepth);
    try
      if fOwnerHooks <> nil then
      begin
        fOwnerHooks.Extract(Self); //PALOFF WARN44 transfer ownership to the dispatch lifetime
        fOwnerHooks := nil;
      end;
      fPassive := True;
      Detach;
      ReleaseProvider;
    finally
      EndDispatch;
    end;
  end;
end;

procedure TAccessibilityActionMenuWindowHook.Passivate;
begin
  Inc(fDispatchDepth);
  try
    fPassive := True;
    fOwnerHooks := nil;
    try
      ReleaseProvider;
    finally
      fApi := nil;
    end;
  finally
    EndDispatch;
  end;
end;

function TAccessibilityActionMenuWindowHook.PublishSelection(const aCaption: string; aEnabled: Boolean): Boolean;
begin
  Result := False;
  Inc(fDispatchDepth);
  try
    EnsureProvider;
    if fProvider = nil then
    begin
      Exit;
    end;

    fProvider.SetProperty(UIA_NamePropertyId, aCaption);
    fProvider.SetProperty(UIA_IsEnabledPropertyId, aEnabled);
    fProvider.SetProperty(UIA_HasKeyboardFocusPropertyId, True);
    Result := not fPassive and (fActionBar <> nil);
  finally
    EndDispatch;
  end;
end;

procedure TAccessibilityActionMenuWindowHook.ReleaseProvider;
var
  lHwnd: HWND;
  lProvider: IAccessibilityProviderNode;
  lUiaProviderReturned: Boolean;
begin
  lHwnd := fHwnd;
  fHwnd := 0;
  lUiaProviderReturned := fUiaProviderReturned;
  fUiaProviderReturned := False;
  lProvider := fProvider;
  fProvider := nil;
  fMsaaAccessible := nil;
  try
    if lUiaProviderReturned then
    begin
      ReleaseUiaProviderWindowMapping(fApi, lHwnd);
    end;
  finally
    if lProvider <> nil then
    begin
      lProvider.Disconnect;
    end;
  end;
end;

function TAccessibilityActionMenuWindowHook.TryHandleAccessibilityMessage(var aMessage: TMessage): Boolean;
begin
  try
    Result := False;
    if (aMessage.Msg = WM_GETOBJECT) and (fProvider <> nil) and (fActionBar <> nil) then
    begin
      if GetObjectIdMatches(aMessage.LParam, DWORD(UiaRootObjectId)) then
      begin
        Result := TryHandleUiaRequest(aMessage);
      end else if GetObjectIdMatches(aMessage.LParam, OBJID_CLIENT) then
      begin
        Result := TryHandleMsaaRequest(aMessage);
      end;
    end;
  except
    // Let the previous WindowProc handle a request the action-menu provider could not complete.
    TAccessibilityDiagnostics.LogBoundaryException('Action menu provider WM_GETOBJECT', ExceptObject);
    aMessage.Result := 0;
    Result := False;
  end;
end;

procedure DiscardActionMenuMsaaResult(aResult: LRESULT; aWParam: WPARAM);
var
  lAccessible: IAccessible;
begin
  // Consume the marshal token instead of returning it to the client.
  ObjectFromLresult(aResult, IID_IAccessible, aWParam, lAccessible); //PALOFF WARN44 best-effort release
end;

function TAccessibilityActionMenuWindowHook.TryHandleMsaaRequest(var aMessage: TMessage): Boolean;
var
  lAccessible: IAccessible;
  lMarshal: TActionMenuMsaaMarshal;
  lProvider: IAccessibilityProviderNode;
  lResult: Winapi.Windows.LRESULT;
begin
  lProvider := fProvider;
  lAccessible := fMsaaAccessible;
  lMarshal := gActionMenuMsaaMarshal;
  if Assigned(lMarshal) then
  begin
    if lAccessible = nil then
    begin
      lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider.RawElementProvider);
    end;
    lResult := lMarshal(aMessage.WParam, lAccessible);
  end else if not TAccessibilityMsaaBridge.TryHandleGetObject(aMessage.WParam, aMessage.LParam,
    lProvider.RawElementProvider, lAccessible, lResult) then
  begin
    Exit(False);
  end;

  if fProvider <> lProvider then
  begin
    if not Assigned(lMarshal) and (lResult > 0) then
    begin
      DiscardActionMenuMsaaResult(lResult, aMessage.WParam);
    end;
    Exit(False);
  end;

  Result := lResult <> 0;
  if Result then
  begin
    fMsaaAccessible := lAccessible;
    aMessage.Result := lResult;
  end;
end;

function TAccessibilityActionMenuWindowHook.TryHandleUiaRequest(var aMessage: TMessage): Boolean;
var
  lApi: IAccessibilityUiaApi;
  lHwnd: HWND;
  lProvider: IAccessibilityProviderNode;
  lResult: Winapi.Windows.LRESULT;
begin
  lApi := fApi;
  lHwnd := fHwnd;
  lProvider := fProvider;
  if not TAccessibilityProviderWindowMessages.TryHandleGetObject(lHwnd, aMessage.WParam, aMessage.LParam,
    lProvider.RawElementProvider, lApi, lResult) then
  begin
    Exit(False);
  end;

  if fProvider <> lProvider then
  begin
    // Teardown can occur mid-handout. Preserve any mapping already returned
    // by a fresh hook on the same HWND.
    if (gManagerState = nil) or not gManagerState.HasMappedActionMenuProvider(lHwnd) then
    begin
      ReleaseUiaProviderWindowMapping(lApi, lHwnd);
    end;
    Exit(False);
  end;

  fUiaProviderReturned := True;
  aMessage.Result := lResult;
  Result := True;
end;

procedure TAccessibilityActionMenuWindowHook.WindowProc(var aMessage: TMessage);
var
  lDestroyingHandle: Boolean;
begin
  try
    Inc(fDispatchDepth);
    try
      if not fPassive and TryHandleAccessibilityMessage(aMessage) then
      begin
        Exit;
      end;

      lDestroyingHandle := aMessage.Msg = WM_NCDESTROY;
      try
        if fActionBar <> nil then
        begin
          fOriginalWindowProc(aMessage);
        end;
      finally
        if lDestroyingHandle and not fPassive then
        begin
          ReleaseProvider;
        end;
      end;
    finally
      EndDispatch;
    end;
  except
    if aMessage.Msg <> WM_GETOBJECT then
    begin
      raise;
    end;
    // The accessibility window message cannot propagate a Delphi exception to Windows.
    TAccessibilityDiagnostics.LogBoundaryException('Action menu WM_GETOBJECT', ExceptObject);
    aMessage.Result := 0;
  end;
end;

constructor TAccessibilityFormWindowHook.Create(aForm: TCustomForm; const aProvider: IAccessibilityProviderNode;
  const aRegistry: IAccessibilityAdapterRegistry; const aApi: IAccessibilityUiaApi;
  const aObservedScan: IAccessibilityObservedFormScan; const aInitialTree: IAccessibilityScanTree);
var
  lNativeLabelNames: Boolean;
  lTree: IAccessibilityScanTree;
begin
  inherited Create(nil);
  if aForm = nil then
  begin
    raise EArgumentException.Create('Form must not be nil.');
  end;

  lNativeLabelNames := gNativeLabelNames;
  fApi := aApi;
  fChildHooks := TList<TAccessibilityControlWindowHook>.Create;
  fChildHooksByControl := TDictionary<Pointer, TAccessibilityControlWindowHook>.Create;
  fDirtyProviders := TDictionary<Pointer, IRawElementProviderSimple>.Create;
  fForm := aForm;
  fProvider := aProvider;
  Supports(fProvider, IAccessibilityVclProviderRuntimeInternal, fRuntimeInternal);
  fRuntimeGridNames := TDictionary<IUnknown, TRuntimeGridItemSnapshot>.Create;
  fRuntimeGridShapes := THashSet<Pointer>.Create;
  fRuntimeGridVisited := TDictionary<IUnknown, Byte>.Create;
  fRuntimeProperties := TDictionary<Pointer, TRuntimeProviderSnapshot>.Create;
  if aObservedScan <> nil then
  begin
    fObservedScan := aObservedScan;
    lTree := aInitialTree;
    if lTree <> nil then
    begin
      fObservedRevision := lTree.Revision;
    end else begin
      fObservedRevision := fObservedScan.Revision;
    end;
  end else begin
    fObservedScan := TAccessibilityScanner.ObserveForm(aForm, aRegistry, lNativeLabelNames);
    fObservedRevision := fObservedScan.Revision;
    lTree := nil;
  end;
  fOriginalWindowProc := aForm.WindowProc;
  HookChildProviderWindows;
  if aObservedScan = nil then
  begin
    ReconcileRuntimeHierarchy(False);
  end;
  RefreshRuntimeProperties(False);
  fForm.FreeNotification(Self);
  fForm.WindowProc := WindowProc;
  if TAccessibilityDiagnostics.Enabled then
  begin
    TAccessibilityDiagnostics.Log(Format('Installed form hook form=%s hwnd=%d childHooks=%d',
      [ControlDescription(aForm), TAccessibilityScanner.AllocatedControlHandle(aForm), fChildHooks.Count]));
  end;
  if lNativeLabelNames then
  begin
    fNativeLabelNames := TDictionary<Pointer, TNativeLabelNameEntry>.Create;
    fNativeLabelNamesEnabled := True;
    if lTree = nil then
    begin
      lTree := fObservedScan.Tree;
    end;
    SynchronizeNativeLabelNames(lTree, True);
  end;
end;

destructor TAccessibilityFormWindowHook.Destroy;
begin
  Destroying;
  if fRetained then
  begin
    gRetainedFormHooks.Remove(Self); //PALOFF WARN44 membership is tracked by fRetained
  end;
  ClearNativeLabelNames;
  FreeAndNil(fNativeLabelNames);
  Detach;

  fObservedScan := nil;
  fRuntimeInternal := nil;
  DisconnectProvider;
  ReleaseChildHooks;
  fRuntimeProperties.Free;
  fRuntimeGridVisited.Free;
  fRuntimeGridShapes.Free;
  fRuntimeGridNames.Free;
  fDirtyProviders.Free;
  fChildHooksByControl.Free;
  fChildHooks.Free;
  inherited Destroy;
end;

function TAccessibilityFormWindowHook.TryGetNativeLabelName(const aAssociation: TAccessibilityNativeLabelAssociation;
  out aEntry: TNativeLabelNameEntry): Boolean;
var
  lHook: TAccessibilityControlWindowHook;
begin
  aEntry := Default(TNativeLabelNameEntry);
  aEntry.Control := aAssociation.Control;
  aEntry.IsCollection := aAssociation.IsCollection;
  if csDestroying in aEntry.Control.ComponentState then
  begin
    Exit(False);
  end;
  if fChildHooksByControl.TryGetValue(aEntry.Control, lHook) and not lHook.fPreserveNativeWindowAccessibility and
    lHook.FrameworkOwnsControlWindow then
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

class function TNativeLabelNameChange.Create(const aEntry: TNativeLabelNameEntry;
  aClear: Boolean; aEstablishBaseline: Boolean): TNativeLabelNameChange;
begin
  Result.Entry := aEntry;
  Result.Clear := aClear;
  Result.EstablishBaseline := aEstablishBaseline;
end;

const
  cDefaultRichEditUiaName = 'RichEdit Control';
  cEmSetUiaName = WM_USER + 320;

procedure TAccessibilityFormWindowHook.ApplyNativeLabelName(const aChange: TNativeLabelNameChange;
  const aAnnotator: IAccessibilityNativeNameAnnotator);
var
  lEntry: TNativeLabelNameEntry;
  lRequested: TNativeLabelNameEntry;
  lSnapshot: TRuntimeProviderSnapshot;
begin
  lRequested := aChange.Entry;
  if not fNativeLabelNamesEnabled or not fNativeLabelNames.TryGetValue(lRequested.Control, lEntry) or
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
  if fNativeLabelNames.TryGetValue(lRequested.Control, lEntry) and (lEntry.Hwnd = lRequested.Hwnd) then
  begin
    lEntry.AppliedText := lRequested.Text;
    fNativeLabelNames.AddOrSetValue(lRequested.Control, lEntry);
    // A newly annotated HWND already has this name when clients first discover it.
    if aChange.EstablishBaseline and (lEntry.Control is TCustomMemo) and
      fRuntimeProperties.TryGetValue(lEntry.Control, lSnapshot) then
    begin
      lSnapshot.Name := lEntry.AppliedText;
      fRuntimeProperties.AddOrSetValue(lEntry.Control, lSnapshot);
    end;
    // Dynamic Annotation supplies the name but does not publish a NameChange WinEvent.
    if not aChange.EstablishBaseline and fNativeLabelNamesEnabled and (lEntry.Text = lRequested.Text) and
      (FindControl(lEntry.Hwnd) = lEntry.Control) and lEntry.IsCollection then
    begin
      NotifyAccessibilityWinEvent(EVENT_OBJECT_NAMECHANGE, lEntry.Hwnd, cMsaaObjIdClient, CHILDID_SELF);
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.ApplyNativeLabelNameClear(const aEntry: TNativeLabelNameEntry;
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
    if fNativeLabelNames.TryGetValue(aEntry.Control, lEntry) and (lEntry.Hwnd = aEntry.Hwnd) and
      (lEntry.Text = '') then
    begin
      fNativeLabelNames.Remove(aEntry.Control);
      if fNativeLabelNamesEnabled and (FindControl(aEntry.Hwnd) = aEntry.Control) and
        aEntry.IsCollection then
      begin
        NotifyAccessibilityWinEvent(EVENT_OBJECT_NAMECHANGE, aEntry.Hwnd, cMsaaObjIdClient, CHILDID_SELF);
      end;
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.ApplyNativeLabelNameChanges(const aChanges: array of TNativeLabelNameChange);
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
  if fNativeLabelNameChanges <> nil then
  begin
    // A window recreated by a callout joins this batch after the current operation returns.
    fNativeLabelNameChanges.AddRange(aChanges);
    Exit;
  end;

  lChanges := TList<TNativeLabelNameChange>.Create;
  Inc(fDispatchDepth);
  try
    lChanges.AddRange(aChanges);
    fNativeLabelNameChanges := lChanges;
    if fNativeNameAnnotator = nil then
    begin
      fNativeNameAnnotator := gNativeNameAnnotator;
      if fNativeNameAnnotator = nil then
      begin
        fNativeNameAnnotator := TAccessibilityMsaaBridge.CreateNativeNameAnnotator;
      end;
    end;
    lAnnotator := fNativeNameAnnotator;
    lHResult := lAnnotator.BeginBatch;
    if lHResult <> S_OK then
    begin
      if not fNativeNameUnavailableLogged and TAccessibilityDiagnostics.Enabled and (fForm <> nil) then
      begin
        fNativeNameUnavailableLogged := True;
        TAccessibilityDiagnostics.Log(Format('Native label names unavailable form=%s hr=$%x',
          [ControlDescription(fForm), Cardinal(lHResult)]));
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
          ApplyNativeLabelNameClear(lChange.Entry, lAnnotator);
        end else begin
          ApplyNativeLabelName(lChange, lAnnotator);
        end;
      end;
    finally
      lAnnotator.EndBatch;
    end;
  finally
    fNativeLabelNameChanges := nil;
    lChanges.Free;
    try
      if not fNativeLabelNamesEnabled and (fNativeLabelNames.Count > 0) then
      begin
        ClearNativeLabelNames;
      end;
    finally
      Dec(fDispatchDepth);
      ReleaseIfUnchained;
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.SynchronizeNativeLabelNames(const aTree: IAccessibilityScanTree;
  aEstablishBaseline: Boolean);
var
  lChanges: TList<TNativeLabelNameChange>;
  lDesired: TDictionary<Pointer, TNativeLabelNameEntry>;
  lEntry: TNativeLabelNameEntry;
  lNativeLabels: IAccessibilityScanTreeNativeLabels;
  lOld: TNativeLabelNameEntry;
begin
  TAccessibilityDiagnosticsInternals.RecordNativeLabelNameSynchronization;
  if not fNativeLabelNamesEnabled or not Supports(aTree, IAccessibilityScanTreeNativeLabels, lNativeLabels) then
  begin
    Exit;
  end;

  lDesired := TDictionary<Pointer, TNativeLabelNameEntry>.Create;
  try
    lChanges := TList<TNativeLabelNameChange>.Create;
    try
      for var lAssociation in lNativeLabels.NativeLabels do
      begin
        if TryGetNativeLabelName(lAssociation, lEntry) then
        begin
          if lEntry.IsCollection then
          begin
            // A native collection may have no framework fragment but still needs HWND lifetime notifications.
            HookControlWindow(lEntry.Control, nil, True);
          end;
          if fNativeLabelNames.TryGetValue(lEntry.Control, lOld) and (lOld.Hwnd = lEntry.Hwnd) then
          begin
            lEntry.AppliedText := lOld.AppliedText;
          end;
          lDesired.AddOrSetValue(lEntry.Control, lEntry);
        end;
      end;
      for lOld in fNativeLabelNames.Values do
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
      fNativeLabelNames.Free;
      fNativeLabelNames := lDesired;
      lDesired := nil;
      ApplyNativeLabelNameChanges(lChanges.ToArray);
    finally
      lChanges.Free;
    end;
  finally
    lDesired.Free;
  end;
end;

procedure TAccessibilityFormWindowHook.NativeLabelNameWindowCreated(aControl: TWinControl);
var
  lEntry: TNativeLabelNameEntry;
begin
  if fNativeLabelNamesEnabled and (aControl <> nil) and aControl.HandleAllocated and
    fNativeLabelNames.TryGetValue(aControl, lEntry) and (lEntry.Hwnd = 0) and
    (not lEntry.IsCollection or ((fForm <> nil) and fForm.ContainsControl(aControl))) then
  begin
    lEntry.Hwnd := aControl.Handle;
    fNativeLabelNames.AddOrSetValue(aControl, lEntry);
    ApplyNativeLabelNameChanges([TNativeLabelNameChange.Create(lEntry, False, True)]);
  end;
end;

procedure TAccessibilityFormWindowHook.NativeLabelNameWindowDestroying(aControl: TWinControl);
var
  lEntry: TNativeLabelNameEntry;
  lOld: TNativeLabelNameEntry;
begin
  if fNativeLabelNamesEnabled and (aControl <> nil) and aControl.HandleAllocated and
    fNativeLabelNames.TryGetValue(aControl, lEntry) and (lEntry.Hwnd = aControl.Handle) then
  begin
    lOld := lEntry;
    if lEntry.Text = '' then
    begin
      fNativeLabelNames.Remove(aControl);
    end else begin
      lEntry.Hwnd := 0;
      lEntry.AppliedText := '';
      fNativeLabelNames.AddOrSetValue(aControl, lEntry);
    end;
    if lOld.AppliedText <> '' then
    begin
      ApplyNativeLabelNameChanges([TNativeLabelNameChange.Create(lOld, True)]);
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.ClearNativeLabelNames;
var
  lChanges: TList<TNativeLabelNameChange>;
begin
  fNativeLabelNamesEnabled := False;
  if (fNativeLabelNameChanges <> nil) or (fNativeLabelNames = nil) or (fNativeLabelNames.Count = 0) then
  begin
    Exit;
  end;

  lChanges := TList<TNativeLabelNameChange>.Create;
  try
    for var lEntry in fNativeLabelNames.Values do
    begin
      if (lEntry.AppliedText <> '') and (FindControl(lEntry.Hwnd) = lEntry.Control) then
      begin
        lChanges.Add(TNativeLabelNameChange.Create(lEntry, True));
      end;
    end;
    fNativeLabelNames.Clear;
    ApplyNativeLabelNameChanges(lChanges.ToArray);
  finally
    lChanges.Free;
  end;
end;

procedure TAccessibilityFormWindowHook.Detach;
begin
  if fForm <> nil then
  begin
    if SameWndMethod(fForm.WindowProc, WindowProc) then
    begin
      fForm.WindowProc := fOriginalWindowProc;
    end;

    fObservedScan := nil;
    fForm.RemoveFreeNotification(Self);
    fForm := nil;
  end;
end;

procedure TAccessibilityFormWindowHook.DisconnectProvider;
var
  lProvider: IAccessibilityProviderNode;
begin
  fUiaProviderReturned := False;
  fMsaaAccessible := nil;
  fHoverCache.Clear;
  // Withdraw the provider before Disconnect calls out: a WM_GETOBJECT sent from the callout must not return it,
  // and a nested disconnect must find nothing to release.
  lProvider := fProvider;
  fProvider := nil;
  if lProvider <> nil then
  begin
    lProvider.Disconnect;
  end;
end;

function TAccessibilityFormWindowHook.ControlIsHooked(aControl: TWinControl): Boolean;
var
  lHook: TAccessibilityControlWindowHook;
begin
  Result := TryGetLiveControlHook(aControl, lHook);
end;

function TAccessibilityFormWindowHook.TryGetLiveControlHook(aControl: TWinControl;
  out aHook: TAccessibilityControlWindowHook): Boolean;
var
  lHook: TAccessibilityControlWindowHook;
  lProbeCount: Integer;
begin
  Result := False;
  aHook := nil;
  lProbeCount := 0;
  if aControl = nil then
  begin
    Exit;
  end;

  try
    Inc(lProbeCount);
    lHook := nil;
    Result := fChildHooksByControl.TryGetValue(Pointer(aControl), lHook) and (lHook <> nil) and
      (lHook.fControl = aControl);
    if Result then
    begin
      aHook := lHook;
    end else if lHook <> nil then
    begin
      fChildHooksByControl.Remove(Pointer(aControl));
    end;
  finally
    TAccessibilityDiagnostics.RecordManagerHookLookup(lProbeCount);
  end;
end;

procedure TAccessibilityFormWindowHook.HookChildProviderWindows;
begin
  if fProvider <> nil then
  begin
    HookProviderWindow(fProvider.RawElementProvider);
    HookMissingWindowControls(fForm);
  end;
end;

procedure TAccessibilityFormWindowHook.HookControlWindow(aControl: TWinControl;
  const aProvider: IRawElementProviderSimple; aPreserveNativeWindowAccessibility, aDirectGridEditor: Boolean);
var
  lHook: TAccessibilityControlWindowHook;
begin
  if (aControl = nil) or (aControl = fForm) or (fProvider = nil) then
  begin
    Exit;
  end;
  if ControlIsHooked(aControl) then
  begin
    lHook := fChildHooksByControl[aControl];
    if (lHook.fProvider <> nil) or (aProvider = nil) then
    begin
      Exit;
    end;
    // A control with a lifetime-only hook can acquire a framework fragment on a later scan.
    fChildHooksByControl.Remove(aControl);
    fChildHooks.Remove(lHook); //PALOFF WARN44 ControlIsHooked verified the owned hook
    if not lHook.Passivate then
    begin
      lHook.Free;
    end;
  end;

  lHook := TAccessibilityControlWindowHook.Create(aControl, aProvider, fApi, fProvider.RawElementProvider,
    aPreserveNativeWindowAccessibility, Self, aDirectGridEditor);
  fChildHooks.Add(lHook);
  fChildHooksByControl.AddOrSetValue(lHook.fControlKey, lHook);
end;

function TAccessibilityFormWindowHook.HookGridEditor(aControl: TWinControl): Boolean;
begin
  Result := (aControl is TInplaceEdit) and TAccessibilityGridText.IsTmsInplaceEditor(aControl as TInplaceEdit);
  if Result and not ControlIsHooked(aControl) then
  begin
    // A retained native edit object would expose the next password cell when TMS reuses this HWND.
    HookControlWindow(aControl, nil, False, True);
  end;
end;

procedure TAccessibilityFormWindowHook.HookMissingWindowControls(aParent: TWinControl);
var
  i: Integer;
  lChild: TControl;
  lWinControl: TWinControl;
begin
  if (aParent = nil) or (fProvider = nil) then
  begin
    Exit;
  end;

  for i := 0 to Pred(aParent.ControlCount) do
  begin
    lChild := aParent.Controls[i];
    if lChild is TWinControl then
    begin
      lWinControl := TWinControl(lChild);
      if lWinControl is TRadioGroup then
      begin
        HookRadioGroupButtonWindows(TRadioGroup(lWinControl), fProvider.RawElementProvider);
      end;
      if not HookGridEditor(lWinControl) and ShouldHookMissingWindowControl(lWinControl) then
      begin
        HookControlWindow(lWinControl, fProvider.RawElementProvider, False);
      end;
      HookMissingWindowControls(lWinControl);
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.HookProviderWindow(const aProvider: IRawElementProviderSimple);
var
  i: Integer;
  lChild: IRawElementProviderFragment;
  lChildProvider: IRawElementProviderSimple;
  lControl: TControl;
  lDirectChildCount: Integer;
  lFragment: IRawElementProviderFragment;
  lGridHook: TAccessibilityControlWindowHook;
  lInfo: IAccessibilityVclControlProviderInfo;
  lNextChild: IRawElementProviderFragment;
  lPreserveNativeAccessibility: Boolean;
  lWindowProvider: IRawElementProviderSimple;
  lWindowControl: TWinControl;
begin
  if not Supports(aProvider, IRawElementProviderFragment, lFragment) then
  begin
    Exit;
  end;

  if Supports(aProvider, IAccessibilityVclControlProviderInfo, lInfo) then
  begin
    lControl := lInfo.Control;
    if lControl is TRadioGroup then
    begin
      HookRadioGroupButtonWindows(TRadioGroup(lControl), aProvider);
    end;
    if (lControl is TWinControl) and (lControl <> fForm) then
    begin
      lWindowControl := TWinControl(lControl);
      lPreserveNativeAccessibility := ShouldPreserveNativeWindowAccessibility(lWindowControl);
      lWindowProvider := aProvider;
      if (not lPreserveNativeAccessibility) and not ProviderIsGrid(aProvider) and ProviderHasChildren(aProvider) and
        not (lControl is TCustomGroupBox) and (fProvider <> nil) and
        ((lControl is TPageControl) or not lWindowControl.TabStop) then
      begin
        lWindowProvider := fProvider.RawElementProvider;
      end;

      HookControlWindow(lWindowControl, lWindowProvider, lPreserveNativeAccessibility);
      if (lWindowControl is TCustomGrid) and fChildHooksByControl.TryGetValue(lWindowControl, lGridHook) and
        lGridHook.fProviderIsHostedGrid then
      begin
        for i := 0 to Pred(lWindowControl.ControlCount) do
        begin
          if lWindowControl.Controls[i] is TInplaceEdit then
          begin
            HookControlWindow(TInplaceEdit(lWindowControl.Controls[i]), nil, True);
          end;
        end;
      end;
    end;
  end;

  if ProviderIsGrid(aProvider) then
  begin
    Exit;
  end;

  if TryProviderDirectChildCount(aProvider, lDirectChildCount) then
  begin
    for i := 0 to Pred(lDirectChildCount) do
    begin
      if TryProviderDirectChildAt(aProvider, i, lChildProvider) then
      begin
        HookProviderWindow(lChildProvider);
      end;
    end;
    Exit;
  end;

  if not TryNavigateProvider(lFragment, NavigateDirection_FirstChild, lChild) then
  begin
    Exit;
  end;

  while lChild <> nil do
  begin
    lChildProvider := nil;
    if Supports(lChild, IRawElementProviderSimple, lChildProvider) then
    begin
      HookProviderWindow(lChildProvider);
    end;

    lNextChild := nil;
    if not TryNavigateProvider(lChild, NavigateDirection_NextSibling, lNextChild) then
    begin
      Exit;
    end;
    lChild := lNextChild;
  end;
end;

procedure TAccessibilityFormWindowHook.HookRadioGroupButtonWindows(aRadioGroup: TRadioGroup;
  const aProvider: IRawElementProviderSimple);
var
  i: Integer;
  lButton: TRadioButton;
  lButtonProvider: IRawElementProviderSimple;
begin
  if (aRadioGroup = nil) or (aProvider = nil) then
  begin
    Exit;
  end;

  for i := 0 to Pred(aRadioGroup.ControlCount) do
  begin
    if (aRadioGroup.Controls[i] is TRadioButton) and
      TryFindProviderForControl(aProvider, aRadioGroup.Controls[i], lButtonProvider) then
    begin
      lButton := TRadioButton(aRadioGroup.Controls[i]);
      HookControlWindow(lButton, lButtonProvider, False);
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.MaybeRaiseProviderHoverPoints(const aPoints: THoverPoints;
  aClientsKnown: Boolean; aClientsListening: Boolean);
var
  lClientsListening: Boolean;
  lResolution: THoverResolution;
begin
  lClientsListening := aClientsListening;
  if not aClientsKnown then
  begin
    lClientsListening := TAccessibilityProviderEvents.ClientsAreListening(fApi);
  end;
  if not lClientsListening then
  begin
    fHoverCache.Clear;
    Exit;
  end;

  if fProvider = nil then
  begin
    fHoverCache.Clear;
    Exit;
  end;

  if not TryResolveHoverProvider(fForm, fProvider.RawElementProvider, aPoints, lResolution) then
  begin
    fHoverCache.RememberMiss(lResolution);
    Exit;
  end;

  fHoverCache.RememberHitBounds(lResolution);
  if SameText(fHoverCache.Announcement, lResolution.Announcement) then
  begin
    Exit;
  end;

  fHoverCache.Announcement := lResolution.Announcement;
  RaiseProviderHover(lResolution.HitProvider, lResolution.Announcement, fApi);
end;

procedure TAccessibilityFormWindowHook.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fForm) then
  begin
    // The provider disconnect can call out; the dispatch guard keeps a nested uninstall from freeing this hook here.
    Inc(fDispatchDepth);
    try
      if SameWndMethod(fForm.WindowProc, WindowProc) then
      begin
        fForm.WindowProc := fOriginalWindowProc;
      end;

      fForm := nil;
      fObservedScan := nil;
      // VCL destroys the HWND and its children before sending the form's component notification.
      fNativeLabelNamesEnabled := False;
      if fNativeLabelNames <> nil then
      begin
        fNativeLabelNames.Clear;
      end;
      DisconnectProvider;
    finally
      Dec(fDispatchDepth);
    end;
    ReleaseIfUnchained;
  end;
end;

function TAccessibilityFormWindowHook.Passivate: Boolean;
begin
  DisconnectProvider;
  ClearNativeLabelNames;
  ReleaseChildHooks;
  fApi := nil;
  if fForm = nil then
  begin
    fPassive := fDispatchDepth > 0;
    Exit(fPassive);
  end;

  if SameWndMethod(fForm.WindowProc, WindowProc) then
  begin
    Detach;
    fPassive := fDispatchDepth > 0;
    Result := fPassive;
  end else begin
    fObservedScan := nil;
    fPassive := True;
    Result := True;
    if gRetainedFormHooks = nil then
    begin
      gRetainedFormHooks := TList<TAccessibilityFormWindowHook>.Create;
    end;

    TAccessibilityDiagnostics.RecordManagerRetainedHookPassivation(0);
    if not fRetained then
    begin
      gRetainedFormHooks.Add(Self);
      fRetained := True;
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.ReleaseChildHooks;
var
  lHook: TAccessibilityControlWindowHook;
begin
  if fChildHooks = nil then
  begin
    Exit;
  end;

  while fChildHooks.Count > 0 do
  begin
    lHook := fChildHooks[Pred(fChildHooks.Count)];
    fChildHooks.Delete(Pred(fChildHooks.Count));
    fChildHooksByControl.Remove(lHook.fControlKey);
    if not lHook.Passivate then
    begin
      lHook.Free;
    end;
  end;
  fChildHooksByControl.Clear;
end;

class procedure TAccessibilityFormWindowHook.ReleaseRetainedHooks;
var
  lHook: TAccessibilityFormWindowHook;
begin
  if gRetainedFormHooks = nil then
  begin
    Exit;
  end;

  while gRetainedFormHooks.Count > 0 do
  begin
    lHook := gRetainedFormHooks[Pred(gRetainedFormHooks.Count)];
    gRetainedFormHooks.Delete(Pred(gRetainedFormHooks.Count));
    lHook.fRetained := False;
    // VCL destroys live windows after this unit finalizes. A retained
    // predecessor stays callable until its control dies or its chain unwinds.
    lHook.ReleaseIfUnchained;
  end;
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

procedure TAccessibilityFormWindowHook.NotifyProviderWinEvent(
  const aProvider: IRawElementProviderSimple; aEvent: DWORD);
var
  lFragment: IRawElementProviderFragment;
  lHwnd: HWND;
  lNode: IAccessibilityProviderNode;
  lParent: IRawElementProviderFragment; //PALOFF OPTI10 explicit parent lifetime aids ancestor traversal
  lParentProvider: IRawElementProviderSimple;
begin
  lHwnd := ProviderNativeWindowHandle(aProvider);
  if (lHwnd = 0) and Supports(aProvider, IRawElementProviderFragment, lFragment) then
  begin
    while RuntimeSyncActive and TryNavigateProvider(lFragment, NavigateDirection_Parent, lParent) and
      (lParent <> nil) and RuntimeSyncActive do
    begin
      if Supports(lParent, IRawElementProviderSimple, lParentProvider) then
      begin
        lHwnd := ProviderNativeWindowHandle(lParentProvider);
        if lHwnd <> 0 then
        begin
          Break;
        end;
      end;
      lFragment := lParent;
    end;
  end;
  if not RuntimeSyncActive or
    (Supports(aProvider, IAccessibilityProviderNode, lNode) and lNode.IsDisconnected) then
  begin
    Exit;
  end;
  if (lHwnd = 0) and fForm.HandleAllocated then
  begin
    lHwnd := fForm.Handle;
  end;
  if lHwnd <> 0 then
  begin
    NotifyAccessibilityWinEvent(aEvent, lHwnd, cMsaaObjIdClient, CHILDID_SELF);
  end;
end;

procedure TAccessibilityFormWindowHook.ReleaseObsoleteChildHooks;
var
  i: Integer;
  lControl: TWinControl;
  lHook: TAccessibilityControlWindowHook;
  lNode: IAccessibilityProviderNode;
  lParent: TWinControl;
begin
  for i := Pred(fChildHooks.Count) downto 0 do
  begin
    lHook := fChildHooks[i];
    lControl := lHook.fControl;
    lParent := lControl;
    while (lParent <> nil) and (lParent <> fForm) do
    begin
      lParent := lParent.Parent;
    end;
    if (lControl <> nil) and (lParent = fForm) and
      (not Supports(lHook.fProvider, IAccessibilityProviderNode, lNode) or not lNode.IsDisconnected) then
    begin
      Continue;
    end;

    fChildHooks.Delete(i);
    fChildHooksByControl.Remove(lHook.fControlKey);
    if not lHook.Passivate then
    begin
      lHook.Free;
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.PruneRuntimePropertySnapshots(
  const aTree: IAccessibilityScanTree);
var
  i: Integer;
  lControlKey: Pointer;
  lLiveControls: THashSet<Pointer>;
  lNode: IAccessibilityScanNode;
  lStaleControls: TList<Pointer>;
begin
  if aTree = nil then
  begin
    Exit;
  end;

  lLiveControls := THashSet<Pointer>.Create;
  lStaleControls := TList<Pointer>.Create;
  try
    lLiveControls.Add(Pointer(fForm));
    for lNode in aTree.FlattenedNodes do
    begin
      if lNode.Control <> nil then
      begin
        lLiveControls.Add(Pointer(lNode.Control));
      end;
    end;
    for lControlKey in fRuntimeProperties.Keys do
    begin
      if not lLiveControls.Contains(lControlKey) then
      begin
        lStaleControls.Add(lControlKey);
      end;
    end;
    for i := 0 to Pred(lStaleControls.Count) do
    begin
      fRuntimeGridShapes.Remove(lStaleControls[i]); //PALOFF WARN44 optional grid membership
      fRuntimeProperties.Remove(lStaleControls[i]);
    end;
  finally
    lStaleControls.Free;
    lLiveControls.Free;
  end;
end;

procedure TAccessibilityFormWindowHook.PruneRuntimeGridNames(aGridKey: Pointer);
var
  lEntry: TPair<IUnknown, TRuntimeGridItemSnapshot>;
  lIdentity: IUnknown;
  lStaleIdentities: TList<IUnknown>;
begin
  lStaleIdentities := nil;
  try
    for lEntry in fRuntimeGridNames do
    begin
      if ((aGridKey = nil) or (aGridKey = lEntry.Value.GridKey)) and
        not fRuntimeGridVisited.ContainsKey(lEntry.Key) then
      begin
        if lStaleIdentities = nil then
        begin
          lStaleIdentities := TList<IUnknown>.Create;
        end;
        lStaleIdentities.Add(lEntry.Key);
      end;
    end;
    if lStaleIdentities <> nil then
    begin
      for lIdentity in lStaleIdentities do
      begin
        fRuntimeGridNames.Remove(lIdentity);
      end;
    end;
  finally
    lStaleIdentities.Free;
  end;
end;

procedure TAccessibilityFormWindowHook.MarkRuntimePropertiesDirty(
  const aProvider: IRawElementProviderSimple);
var
  lControlInfo: IAccessibilityVclControlProviderInfo;
  lKey: Pointer;
begin
  if fPassive or (aProvider = nil) then
  begin
    Exit;
  end;

  lKey := Pointer(fForm);
  if Supports(aProvider, IAccessibilityVclControlProviderInfo, lControlInfo) and
    (lControlInfo.Control <> nil) then
  begin
    lKey := Pointer(lControlInfo.Control);
  end;
  fDirtyProviders.AddOrSetValue(lKey, aProvider);
end;

function TAccessibilityFormWindowHook.PublishAnnouncement(const aText, aActivityId: string;
  aPriority: TAccessibilityAnnouncementPriority): Boolean;
var
  lHwnd: HWND;
  lLiveSetting: Integer;
  lProcessing: NotificationProcessing;
  lSender: IRawElementProviderSimple;
  lStatus: HResult;
begin
  Result := False;
  TAccessibilityProviderEvents.BeginEventBatch;
  try
    if not TAccessibilityProviderEvents.ClientsAreListening(fApi) or not RuntimeSyncActive then
    begin
      Exit;
    end;

    if aPriority = apUrgent then
    begin
      lProcessing := NotificationProcessing_ImportantMostRecent;
      lLiveSetting := UIA_LiveSetting_Assertive;
    end else begin
      lProcessing := NotificationProcessing_MostRecent;
      lLiveSetting := UIA_LiveSetting_Polite;
    end;

    lHwnd := TAccessibilityScanner.AllocatedControlHandle(fForm);
    if lHwnd = 0 then
    begin
      Exit;
    end;
    lSender := CreateFormNotificationSender(lHwnd, fApi);
    lStatus := TAccessibilityProviderEvents.RaiseNotificationResult(lSender,
      NotificationKind_Other, lProcessing, aText, aActivityId, fApi);
    if lStatus = S_OK then
    begin
      Exit(True);
    end;
    if ((lStatus <> UIA_E_NOTIFICATION_EXPORT_MISSING) and (lStatus <> E_NOTIMPL)) or
      not RuntimeSyncActive or (TAccessibilityScanner.AllocatedControlHandle(fForm) <> lHwnd) then
    begin
      Exit;
    end;

    // Only the event exposes this sender. Neither the form nor its provider tree owns it.
    lSender := CreateFormLiveRegionSender(lHwnd, fApi, aText, lLiveSetting);
    Result := TAccessibilityProviderEvents.RaiseAutomationEvent(lSender, UIA_LiveRegionChangedEventId, fApi);
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;
end;

function TAccessibilityFormWindowHook.RuntimeSyncActive: Boolean;
begin
  Result := not fPassive and (fForm <> nil) and (fProvider <> nil) and not fProvider.IsDisconnected;
end;

function TAccessibilityFormWindowHook.ReconcileRuntimeHierarchy(aPublishChanges: Boolean): Boolean;
var
  lHierarchyChanged: Boolean;
  lRevision: Integer;
  lRoot: IRawElementProviderSimple;
  lRuntime: IAccessibilityVclProviderRuntimeInternal;
  lTree: IAccessibilityScanTree;
begin
  Result := False;
  lRuntime := fRuntimeInternal;
  if (fObservedScan = nil) or not RuntimeSyncActive or (lRuntime = nil) then
  begin
    Exit;
  end;

  lTree := fObservedScan.Tree;
  lRevision := lTree.Revision;
  if lRevision = fObservedRevision then
  begin
    Exit;
  end;

  Result := True;
  if fNativeLabelNameChanges <> nil then
  begin
    // A nested idle during a window-lifetime callout leaves this revision for the next idle cycle.
    Exit;
  end;

  Inc(fDispatchDepth);
  try
    lHierarchyChanged := lRuntime.ReconcileProviderHierarchy(lTree);
    if not RuntimeSyncActive then
    begin
      Exit;
    end;
    fObservedRevision := lRevision;
    if lHierarchyChanged then
    begin
      PruneRuntimePropertySnapshots(lTree);
      ReleaseObsoleteChildHooks;
      if not RuntimeSyncActive then
      begin
        Exit;
      end;
      HookChildProviderWindows;
      if not RuntimeSyncActive then
      begin
        Exit;
      end;
      fHoverCache.Clear;
    end else if fNativeLabelNamesEnabled then
    begin
      // A native collection can leave the form without changing its provider hierarchy.
      ReleaseObsoleteChildHooks;
      if not RuntimeSyncActive then
      begin
        Exit;
      end;
    end;

    SynchronizeNativeLabelNames(lTree);
    if not RuntimeSyncActive then
    begin
      Exit;
    end;
    if lHierarchyChanged then
    begin
      TAccessibilityProviderEvents.BeginEventBatch;
    end;
    try
      if lHierarchyChanged then
      begin
        // Listener lookup and event delivery can each run application code.
        if TAccessibilityProviderEvents.ClientsAreListening(fApi) and RuntimeSyncActive then
        begin
          lRoot := fProvider.RawElementProvider;
          TAccessibilityProviderEvents.RaiseStructureChanged(lRoot, StructureChangeType_ChildrenInvalidated,
            [], fApi); //PALOFF WARN44 event result is non-actionable
        end;
        if RuntimeSyncActive and fForm.HandleAllocated then
        begin
          NotifyAccessibilityWinEvent(EVENT_OBJECT_REORDER, fForm.Handle, cMsaaObjIdClient, CHILDID_SELF);
        end;
      end;
      if aPublishChanges and RuntimeSyncActive then
      begin
        fDirtyProviders.Clear;
        RefreshRuntimeProperties(True);
      end;
    finally
      if lHierarchyChanged then
      begin
        TAccessibilityProviderEvents.EndEventBatch;
      end;
    end;
  finally
    Dec(fDispatchDepth);
    ReleaseIfUnchained;
  end;
end;

procedure TAccessibilityFormWindowHook.RefreshRuntimeProperties(aPublishChanges: Boolean);
begin
  if not RuntimeSyncActive then
  begin
    Exit;
  end;
  if aPublishChanges then
  begin
    TAccessibilityProviderEvents.BeginEventBatch;
  end;
  try
    fRuntimeGridVisited.Clear;
    SynchronizeProviderProperties(fProvider.RawElementProvider, True, aPublishChanges, True);
    if RuntimeSyncActive then
    begin
      PruneRuntimeGridNames;
    end;
  finally
    if aPublishChanges then
    begin
      TAccessibilityProviderEvents.EndEventBatch;
    end;
  end;
end;

procedure TAccessibilityFormWindowHook.SynchronizeProviderProperties(
  const aProvider: IRawElementProviderSimple; aIsRoot: Boolean; aPublishChanges: Boolean;
  aRecurseChildren: Boolean; aGridKey: Pointer);
var
  i: Integer;
  lChild: IRawElementProviderSimple;
  lChildAccess: IAccessibilityProviderChildAccess;
  lChildCount: Integer;
  lControl: TControl;
  lControlInfo: IAccessibilityVclControlProviderInfo;
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lGeometryAccess: IAccessibilityProviderGeometryAccess;
  lGridKey: Pointer;
  lGridPattern: IGridProvider;
  lGridItem: IGridItemProvider; //PALOFF OPTI10 explicit capability lifetime aids the guarded branch
  lIdentity: IUnknown; //PALOFF OPTI10 explicit canonical identity lifetime aids cache comparison
  lIntegerValue: Integer;
  lNativeLabel: TNativeLabelNameEntry;
  lNewGridItem: TRuntimeGridItemSnapshot;
  lOldGridItem: TRuntimeGridItemSnapshot;
  lNewSnapshot: TRuntimeProviderSnapshot;
  lNode: IAccessibilityProviderNode;
  lObject: TObject;
  lOldHelpText: string;
  lOldName: string;
  lOldSnapshot: TRuntimeProviderSnapshot;
  lOldValue: string;

  function ProviderIsCurrent: Boolean;
  begin
    Result := RuntimeSyncActive and ((lNode = nil) or not lNode.IsDisconnected);
  end;

  function CheckEventListeners: Boolean;
  begin
    Result := TAccessibilityProviderEvents.ClientsAreListening(fApi) and ProviderIsCurrent;
  end;

  function PublishProperty(aPropertyId: PROPERTYID; const aOldValue, aNewValue: OleVariant;
    aWinEvent: DWORD): Boolean;
  begin
    if CheckEventListeners then
    begin
      TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(aProvider, aPropertyId, aOldValue,
        aNewValue, fApi); //PALOFF WARN44 event result is non-actionable
    end;
    if ProviderIsCurrent then
    begin
      NotifyProviderWinEvent(aProvider, aWinEvent);
    end;
    Result := ProviderIsCurrent;
  end;

begin
  if not RuntimeSyncActive or (aProvider = nil) or
    not Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess) then
  begin
    Exit;
  end;

  Supports(aProvider, IAccessibilityProviderNode, lNode); //PALOFF WARN44 node support is optional
  if aIsRoot then
  begin
    lObject := fForm;
  end else if Supports(aProvider, IAccessibilityVclControlProviderInfo, lControlInfo) then
  begin
    lObject := lControlInfo.Control;
  end else if Supports(aProvider, IGridItemProvider, lGridItem) then
  begin
    lIdentity := aProvider as IUnknown;
    fRuntimeGridVisited.AddOrSetValue(lIdentity, 0);
    if (lNode <> nil) and lNode.IsDisconnected then
    begin
      fRuntimeGridNames.Remove(lIdentity);
      Exit;
    end;
    lNewGridItem.GridKey := aGridKey;
    if not lDirectAccess.TryGetStringProperty(UIA_NamePropertyId, lNewGridItem.Name) then
    begin
      lNewGridItem.Name := '';
    end;
    if not ProviderIsCurrent then
    begin
      Exit;
    end;
    lNewGridItem.ProtectedEdit := not TAccessibilityEditProtection.ProcessAllowsReadback and
      lDirectAccess.TryGetIntegerProperty(UIA_IsPasswordPropertyId, lIntegerValue) and (lIntegerValue <> 0);
    if not ProviderIsCurrent then
    begin
      Exit;
    end;
    // A registered callback owns Name on demand. Ordinary text changes are not Name events.
    if fRuntimeGridNames.TryGetValue(lIdentity, lOldGridItem) and aPublishChanges and
      (lOldGridItem.Name <> lNewGridItem.Name) and
      (not (TObject(aGridKey) is TDrawGrid) or
        (TAccessibilityGridDescriptionDeclaration.Find(TObject(aGridKey) as TDrawGrid) = nil)) then
    begin
      lOldName := TAccessibilityEditProtection.ProtectText(nil, lOldGridItem.Name,
        lNewGridItem.ProtectedEdit);
      if not PublishProperty(UIA_NamePropertyId, lOldName, lNewGridItem.Name, EVENT_OBJECT_NAMECHANGE) then
      begin
        Exit;
      end;
    end;
    fRuntimeGridNames.AddOrSetValue(lIdentity, lNewGridItem);
    Exit;
  end else begin
    Exit;
  end;
  if lObject = nil then
  begin
    Exit;
  end;
  if (lNode <> nil) and lNode.IsDisconnected then
  begin
    fRuntimeGridShapes.Remove(Pointer(lObject)); //PALOFF WARN44 optional grid membership
    fRuntimeProperties.Remove(Pointer(lObject));
    Exit;
  end;
  lNewSnapshot := Default(TRuntimeProviderSnapshot);
  lNewSnapshot.Provider := aProvider;
  if (lObject is TCustomMemo) and not ProviderPublishesNativeWindowHandleForHwnd(aProvider,
    ProviderNativeWindowHandle(aProvider)) then
  begin
    // The native edit publishes its own property changes. Dynamic Annotation is the only name we set.
    if (fNativeLabelNames <> nil) and fNativeLabelNames.TryGetValue(lObject, lNativeLabel) then
    begin
      lNewSnapshot.Name := lNativeLabel.AppliedText;
    end;
    if aPublishChanges and fRuntimeProperties.TryGetValue(Pointer(lObject), lOldSnapshot) and
      ProvidersAreSame(lOldSnapshot.Provider, aProvider) and (lOldSnapshot.Name <> lNewSnapshot.Name) then
    begin
      NotifyProviderWinEvent(aProvider, EVENT_OBJECT_NAMECHANGE);
    end;
    if ProviderIsCurrent then
    begin
      fRuntimeProperties.AddOrSetValue(Pointer(lObject), lNewSnapshot);
    end;
    Exit;
  end;

  lControl := nil;
  if not aIsRoot and (lObject is TControl) then
  begin
    lControl := lObject as TControl;
  end;
  lNewSnapshot.ProtectedEdit := (lControl <> nil) and not TAccessibilityEditProtection.ProcessAllowsReadback and
    TAccessibilityEditProtection.IsMasked(lControl);
  if not ProviderIsCurrent then
  begin
    Exit;
  end;
  lNewSnapshot.HasBounds := Supports(aProvider, IAccessibilityProviderGeometryAccess, lGeometryAccess) and
    lGeometryAccess.TryGetBoundingRectangle(lNewSnapshot.Bounds);
  if not ProviderIsCurrent then
  begin
    Exit;
  end;
  lNewSnapshot.HasEnabled := lDirectAccess.TryGetIntegerProperty(UIA_IsEnabledPropertyId,
    lIntegerValue);
  if not ProviderIsCurrent then
  begin
    Exit;
  end;
  if lNewSnapshot.HasEnabled then
  begin
    lNewSnapshot.Enabled := lIntegerValue <> 0;
  end;
  lNewSnapshot.HasOffscreen := lDirectAccess.TryGetIntegerProperty(UIA_IsOffscreenPropertyId,
    lIntegerValue);
  if not ProviderIsCurrent then
  begin
    Exit;
  end;
  if lNewSnapshot.HasOffscreen then
  begin
    lNewSnapshot.Offscreen := lIntegerValue <> 0;
  end;
  lNewSnapshot.HasHelpText := lDirectAccess.TryGetStringProperty(UIA_HelpTextPropertyId,
    lNewSnapshot.HelpText);
  if not ProviderIsCurrent then
  begin
    Exit;
  end;
  lNewSnapshot.HasName := lDirectAccess.TryGetStringProperty(UIA_NamePropertyId, lNewSnapshot.Name);
  if not ProviderIsCurrent then
  begin
    Exit;
  end;
  lNewSnapshot.HasValue := lDirectAccess.TryGetValueText(lNewSnapshot.Value);
  if not ProviderIsCurrent then
  begin
    Exit;
  end;
  if lNewSnapshot.ProtectedEdit then
  begin
    lNewSnapshot.Value := TAccessibilityEditProtection.ProtectText(lControl, lNewSnapshot.Value, True);
    lNewSnapshot.Name := TAccessibilityEditProtection.ProtectText(lControl, lNewSnapshot.Name, True, True);
    if not ProviderIsCurrent then
    begin
      Exit;
    end;
    lNewSnapshot.HelpText := TAccessibilityEditProtection.ProtectText(lControl, lNewSnapshot.HelpText, True, True);
  end;
  if not ProviderIsCurrent then
  begin
    Exit;
  end;
  lGridKey := aGridKey;
  if Supports(aProvider, IGridProvider, lGridPattern) then
  begin
    lGridKey := Pointer(lObject);
    lNewSnapshot.HasGridShape := (lGridPattern.Get_ColumnCount(lNewSnapshot.ColumnCount) = S_OK) and
      ProviderIsCurrent and (lGridPattern.Get_RowCount(lNewSnapshot.RowCount) = S_OK);
    if not ProviderIsCurrent then
    begin
      Exit;
    end;
  end;
  if fRuntimeProperties.TryGetValue(Pointer(lObject), lOldSnapshot) and aPublishChanges and
    ProvidersAreSame(lOldSnapshot.Provider, aProvider) then
  begin
    if (lOldSnapshot.HasGridShape <> lNewSnapshot.HasGridShape) or
      (lNewSnapshot.HasGridShape and ((lOldSnapshot.ColumnCount <> lNewSnapshot.ColumnCount) or
      (lOldSnapshot.RowCount <> lNewSnapshot.RowCount))) then
    begin
      if Supports(aProvider, IAccessibilityProviderChildAccess, lChildAccess) then
      begin
        lChildAccess.DirectChildCount(lChildCount); //PALOFF WARN44 refresh before publishing invalidation
      end;
      if not ProviderIsCurrent then
      begin
        Exit;
      end;
      if CheckEventListeners then
      begin
        TAccessibilityProviderEvents.RaiseStructureChanged(aProvider,
          StructureChangeType_ChildrenInvalidated, [], fApi); //PALOFF WARN44 event result is non-actionable
      end;
      if not ProviderIsCurrent then
      begin
        Exit;
      end;
      NotifyProviderWinEvent(aProvider, EVENT_OBJECT_REORDER);
      if not ProviderIsCurrent then
      begin
        Exit;
      end;
    end;

    if (lOldSnapshot.HasBounds <> lNewSnapshot.HasBounds) or
      (lNewSnapshot.HasBounds and not SameUiaRect(lOldSnapshot.Bounds, lNewSnapshot.Bounds)) then
    begin
      if CheckEventListeners then
      begin
        TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(aProvider, UIA_BoundingRectanglePropertyId,
          UiaRectVariant(lOldSnapshot.Bounds), UiaRectVariant(lNewSnapshot.Bounds), fApi); //PALOFF WARN44 event result is non-actionable
      end;
      if ProviderIsCurrent then
      begin
        NotifyProviderWinEvent(aProvider, EVENT_OBJECT_LOCATIONCHANGE);
      end;
      if not ProviderIsCurrent then
      begin
        Exit;
      end;
    end;

    if (lOldSnapshot.HasEnabled <> lNewSnapshot.HasEnabled) or
      (lNewSnapshot.HasEnabled and (lOldSnapshot.Enabled <> lNewSnapshot.Enabled)) then
    begin
      if not PublishProperty(UIA_IsEnabledPropertyId, lOldSnapshot.Enabled,
        lNewSnapshot.Enabled, EVENT_OBJECT_STATECHANGE) then
      begin
        Exit;
      end;
    end;

    if (lOldSnapshot.HasOffscreen <> lNewSnapshot.HasOffscreen) or
      (lNewSnapshot.HasOffscreen and (lOldSnapshot.Offscreen <> lNewSnapshot.Offscreen)) then
    begin
      if not PublishProperty(UIA_IsOffscreenPropertyId, lOldSnapshot.Offscreen,
        lNewSnapshot.Offscreen, EVENT_OBJECT_STATECHANGE) then
      begin
        Exit;
      end;
    end;

    if not aIsRoot and ((lOldSnapshot.HasName <> lNewSnapshot.HasName) or
      (lNewSnapshot.HasName and (lOldSnapshot.Name <> lNewSnapshot.Name))) then
    begin
      // The previous unmasked Name may have been derived from the edit text.
      lOldName := '';
      if lOldSnapshot.HasName then
      begin
        lOldName := TAccessibilityEditProtection.ProtectText(lControl, lOldSnapshot.Name,
          lNewSnapshot.ProtectedEdit and not lOldSnapshot.ProtectedEdit);
      end;
      if not PublishProperty(UIA_NamePropertyId, lOldName,
        lNewSnapshot.Name, EVENT_OBJECT_NAMECHANGE) then
      begin
        Exit;
      end;
    end;

    if (lOldSnapshot.HasHelpText <> lNewSnapshot.HasHelpText) or
      (lNewSnapshot.HasHelpText and (lOldSnapshot.HelpText <> lNewSnapshot.HelpText)) then
    begin
      lOldHelpText := '';
      if lOldSnapshot.HasHelpText then
      begin
        lOldHelpText := TAccessibilityEditProtection.ProtectText(lControl, lOldSnapshot.HelpText,
          lNewSnapshot.ProtectedEdit and not lOldSnapshot.ProtectedEdit);
      end;
      if not PublishProperty(UIA_HelpTextPropertyId, lOldHelpText,
        lNewSnapshot.HelpText, EVENT_OBJECT_DESCRIPTIONCHANGE) then
      begin
        Exit;
      end;
    end;

    if ((lOldSnapshot.HasValue <> lNewSnapshot.HasValue) or
      (lNewSnapshot.HasValue and (lOldSnapshot.Value <> lNewSnapshot.Value))) and
      not lNewSnapshot.ProtectedEdit then
    begin
      lOldValue := '';
      if lOldSnapshot.HasValue then
      begin
        lOldValue := lOldSnapshot.Value;
      end;
      if not PublishProperty(UIA_ValueValuePropertyId, lOldValue,
        lNewSnapshot.Value, EVENT_OBJECT_VALUECHANGE) then
      begin
        Exit;
      end;
    end;
  end;
  fRuntimeProperties.AddOrSetValue(Pointer(lObject), lNewSnapshot);
  if lNewSnapshot.HasGridShape then
  begin
    fRuntimeGridShapes.Add(Pointer(lObject)); //PALOFF WARN44 idempotent grid membership
  end else begin
    fRuntimeGridShapes.Remove(Pointer(lObject)); //PALOFF WARN44 optional grid membership
  end;

  if not aRecurseChildren or not Supports(aProvider, IAccessibilityProviderChildAccess, lChildAccess) or
    (lChildAccess.DirectChildCount(lChildCount) <> S_OK) then
  begin
    Exit;
  end;

  for i := 0 to Pred(lChildCount) do
  begin
    lChild := nil;
    if not ProviderIsCurrent then
    begin
      Exit;
    end;
    if (lChildAccess.DirectChildAt(i, lChild) = S_OK) and ProviderIsCurrent then
    begin
      SynchronizeProviderProperties(lChild, False, aPublishChanges, True, lGridKey);
    end;
  end;
end;

function TAccessibilityFormWindowHook.TryQueueChangedRuntimeGrids: Boolean;
var
  lChanged: Boolean;
  lColumnCount: Integer;
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lEntry: TPair<IUnknown, TRuntimeGridItemSnapshot>;
  lGridPattern: IGridProvider;
  lGridKey: Pointer;
  lName: string;
  lProvider: IRawElementProviderSimple;
  lRowCount: Integer;
  lSnapshot: TRuntimeProviderSnapshot;
begin
  if (fRuntimeGridNames.Count = 0) and (fRuntimeGridShapes.Count = 0) then
  begin
    Exit(True);
  end;
  for lEntry in fRuntimeGridNames do
  begin
    lGridKey := lEntry.Value.GridKey;
    if (lGridKey <> nil) and fDirtyProviders.ContainsKey(lGridKey) then
    begin
      Continue;
    end;
    TAccessibilityDiagnostics.RecordIdleProbe(aipGridName);
    lChanged := not Supports(lEntry.Key, IRawElementProviderSimple, lProvider) or
      not Supports(lProvider, IAccessibilityProviderDirectAccess, lDirectAccess) or
      not lDirectAccess.TryGetStringProperty(UIA_NamePropertyId, lName) or
      (lName <> lEntry.Value.Name);
    if not RuntimeSyncActive then
    begin
      Exit(False);
    end;
    if lChanged then
    begin
      if (lGridKey = nil) or not fRuntimeProperties.TryGetValue(lGridKey, lSnapshot) then
      begin
        // A custom grid item outside a mapped VCL grid has no targeted owner.
        Exit(False);
      end;
      MarkRuntimePropertiesDirty(lSnapshot.Provider);
    end;
  end;

  for lGridKey in fRuntimeGridShapes do
  begin
    if fDirtyProviders.ContainsKey(lGridKey) then
    begin
      Continue;
    end;
    TAccessibilityDiagnostics.RecordIdleProbe(aipPropertySnapshot);
    lSnapshot := fRuntimeProperties[lGridKey];
    TAccessibilityDiagnostics.RecordIdleProbe(aipGridShape);
    lChanged := not Supports(lSnapshot.Provider, IGridProvider, lGridPattern) or
      (lGridPattern.Get_ColumnCount(lColumnCount) <> S_OK) or not RuntimeSyncActive or
      (lGridPattern.Get_RowCount(lRowCount) <> S_OK) or
      (lColumnCount <> lSnapshot.ColumnCount) or (lRowCount <> lSnapshot.RowCount);
    if not RuntimeSyncActive then
    begin
      Exit(False);
    end;
    if lChanged then
    begin
      MarkRuntimePropertiesDirty(lSnapshot.Provider);
    end;
  end;
  Result := True;
end;

procedure TAccessibilityFormWindowHook.SynchronizeRuntimeProperties;
var
  lControlInfo: IAccessibilityVclControlProviderInfo;
  lGridKey: Pointer;
  lGridsQueued: Boolean;
  lIsGrid: Boolean;
  lProvider: IRawElementProviderSimple;
  lProviders: TArray<IRawElementProviderSimple>;
begin
  if not RuntimeSyncActive then
  begin
    Exit;
  end;

  TAccessibilityDiagnostics.RecordIdleProbe(aipFormWalk);
  if ReconcileRuntimeHierarchy(True) then
  begin
    Exit;
  end;
  lGridsQueued := TryQueueChangedRuntimeGrids;
  if not RuntimeSyncActive then
  begin
    Exit;
  end;
  if not lGridsQueued then
  begin
    fDirtyProviders.Clear;
    RefreshRuntimeProperties(True);
    Exit;
  end;
  if fDirtyProviders.Count = 0 then
  begin
    Exit;
  end;

  lProviders := fDirtyProviders.Values.ToArray;
  fDirtyProviders.Clear;
  TAccessibilityProviderEvents.BeginEventBatch;
  try
    for lProvider in lProviders do
    begin
      if not RuntimeSyncActive then
      begin
        Break;
      end;
      lIsGrid := ProviderIsGrid(lProvider);
      if not RuntimeSyncActive then
      begin
        Break;
      end;
      lGridKey := nil;
      if lIsGrid and Supports(lProvider, IAccessibilityVclControlProviderInfo, lControlInfo) then
      begin
        lGridKey := Pointer(lControlInfo.Control);
        fRuntimeGridVisited.Clear;
      end;
      SynchronizeProviderProperties(lProvider,
        ProvidersAreSame(lProvider, fProvider.RawElementProvider), True, lIsGrid);
      if (lGridKey <> nil) and RuntimeSyncActive then
      begin
        PruneRuntimeGridNames(lGridKey);
      end;
    end;
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;
end;

procedure TAccessibilityFormWindowHook.ReleaseIfUnchained;
begin
  if (fDispatchDepth = 0) and fPassive and not (csDestroying in ComponentState) and
    ((fForm = nil) or SameWndMethod(fForm.WindowProc, WindowProc)) then
  begin
    Free; //FI:W515 - Safe when the retired form hook is idle and detached or ready to restore its predecessor.
  end;
end;

procedure TAccessibilityFormWindowHook.WindowProc(var aMessage: TMessage);
begin
  try
    Inc(fDispatchDepth);
    try
      if fPassive then
      begin
        fOriginalWindowProc(aMessage);
      end else begin
        HandleActiveWindowMessage(aMessage);
      end;
    finally
      Dec(fDispatchDepth);
      ReleaseIfUnchained;
    end;
  except
    if aMessage.Msg <> WM_GETOBJECT then
    begin
      raise;
    end;
    // The accessibility window message cannot propagate a Delphi exception to Windows.
    TAccessibilityDiagnostics.LogBoundaryException('Form WM_GETOBJECT', ExceptObject);
    aMessage.Result := 0;
  end;
end;

procedure TAccessibilityFormWindowHook.HandleActiveWindowMessage(var aMessage: TMessage);
var
  lClientsAreListening: Boolean;
  lDestroyedHwnd: HWND;
  lIsMouseMoveMessage: Boolean;
  lMouseParam: LPARAM;
  lPoints: THoverPoints;
  lResult: Winapi.Windows.LRESULT;
  lTitleMessage: Boolean;
begin
  lDestroyedHwnd := 0;
  if (aMessage.Msg = WM_DESTROY) and fUiaProviderReturned and (fForm <> nil) and fForm.HandleAllocated then
  begin
    lDestroyedHwnd := fForm.Handle;
  end;

  if (not fPassive) and (fForm <> nil) and (fProvider <> nil) and
    ((aMessage.Msg = WM_GETOBJECT) or (aMessage.Msg = WM_NCCREATE) or
    (aMessage.Msg = WM_CREATE)) and fForm.HandleAllocated then
  begin
    RefreshProviderNativeWindowHandle(fProvider.RawElementProvider, fForm.Handle);
  end;

  lIsMouseMoveMessage := (aMessage.Msg = WM_MOUSEMOVE) or (aMessage.Msg = WM_NCMOUSEMOVE);
  lTitleMessage := (aMessage.Msg = WM_SETTEXT) or (aMessage.Msg = CM_TEXTCHANGED);
  if HoverMissCacheInvalidatingMessage(aMessage.Msg) then
  begin
    fHoverCache.ClearMiss;
  end;

  if (not fPassive) and (fForm <> nil) and fForm.HandleAllocated and (fProvider <> nil) and
    (aMessage.Msg = WM_GETOBJECT) then
  begin
    if GetObjectIdMatches(aMessage.LParam, DWORD(UiaRootObjectId)) and
      TAccessibilityProviderWindowMessages.TryHandleGetObject(fForm.Handle, aMessage.WParam, aMessage.LParam,
      fProvider.RawElementProvider, fApi, lResult) then
    begin
      fUiaProviderReturned := True;
      if TAccessibilityDiagnostics.Enabled then
      begin
        TAccessibilityDiagnostics.Log(Format('Form WM_GETOBJECT handled form=%s hwnd=%d lParam=%d',
          [ControlDescription(fForm), fForm.Handle, aMessage.LParam]));
      end;
      aMessage.Result := lResult;
      Exit;
    end;

    if GetObjectIdMatches(aMessage.LParam, OBJID_CLIENT) and
      TAccessibilityMsaaBridge.TryHandleGetObject(aMessage.WParam, aMessage.LParam, fProvider.RawElementProvider,
      fMsaaAccessible, lResult) then
    begin
      if TAccessibilityDiagnostics.Enabled then
      begin
        TAccessibilityDiagnostics.Log(Format('Form MSAA WM_GETOBJECT handled form=%s hwnd=%d lParam=%d',
          [ControlDescription(fForm), fForm.Handle, aMessage.LParam]));
      end;
      aMessage.Result := lResult;
      Exit;
    end;
  end;

  try
    fOriginalWindowProc(aMessage);
  finally
    if lDestroyedHwnd <> 0 then
    begin
      ReleaseUiaProviderWindowMapping(fApi, lDestroyedHwnd);
      fUiaProviderReturned := False;
    end;
    if (aMessage.Msg = WM_NCDESTROY) and (fProvider <> nil) then
    begin
      RefreshProviderNativeWindowHandle(fProvider.RawElementProvider, 0);
    end;
  end;
  if not lTitleMessage and RuntimePropertyDirtyingMessage(aMessage.Msg) and (fProvider <> nil) then
  begin
    MarkRuntimePropertiesDirty(fProvider.RawElementProvider);
  end;
  if (not fPassive) and (fForm <> nil) and (fProvider <> nil) and lIsMouseMoveMessage then
  begin
    lMouseParam := MouseMoveClientLParam(fForm, aMessage);
    lPoints := MouseHoverPoints(fForm, lMouseParam);
    if fHoverCache.Matches(fForm, lPoints) then
    begin
      Exit;
    end;

    lClientsAreListening := TAccessibilityProviderEvents.ClientsAreListening(fApi);
    if not lClientsAreListening then
    begin
      fHoverCache.Clear;
      Exit;
    end;

    TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(lClientsAreListening);
    try
      MaybeRaiseProviderHoverPoints(lPoints, True, lClientsAreListening);
    finally
      TAccessibilityProviderEvents.EndEventBatch;
    end;
  end;
end;

constructor TAccessibilityControlWindowHook.Create(aControl: TWinControl;
  const aProvider: IRawElementProviderSimple; const aApi: IAccessibilityUiaApi;
  const aRootProvider: IRawElementProviderSimple;
  aPreserveNativeWindowAccessibility: Boolean; aFormHook: TAccessibilityFormWindowHook;
  aDirectGridEditor: Boolean);
var
  lProviderNode: IAccessibilityProviderNodeInternal;
  lProviderObject: TObject;
begin
  inherited Create(nil);
  if aControl = nil then
  begin
    raise EArgumentException.Create('Control must not be nil.');
  end;

  fApi := aApi;
  fControl := aControl;
  fControlKey := Pointer(aControl);
  fControlFlags := [];
  if aControl is TCustomListBox then
  begin
    Include(fControlFlags, chfListBox);
    if aControl is TCustomCheckListBox then
    begin
      Include(fControlFlags, chfCheckListBox);
    end;
  end else if aControl is TCustomEdit then
  begin
    Include(fControlFlags, chfEdit);
    if aControl is TCustomMemo then
    begin
      Include(fControlFlags, chfMemo);
    end else if aControl is TInplaceEdit then
    begin
      Include(fControlFlags, chfInplaceEdit);
    end;
  end else if aControl is TCustomCombo then
  begin
    Include(fControlFlags, chfCombo);
  end else if aControl is TCustomTabControl then
  begin
    Include(fControlFlags, chfTabControl);
  end else if aControl is TRadioGroup then
  begin
    Include(fControlFlags, chfRadioGroup);
  end else if aControl is TRadioButton then
  begin
    Include(fControlFlags, chfRadioButton);
  end else if aControl is TDrawGrid then
  begin
    Include(fControlFlags, chfDrawGrid);
  end;
  fFormHook := aFormHook;
  fProvider := aProvider;
  fProviderIsGrid := ProviderIsGrid(fProvider);
  fProviderIsHostedGrid := fProviderIsGrid and Supports(fProvider, IAccessibilityProviderNodeInternal, lProviderNode) and
    (lProviderNode.ProviderObject is TAccessibilityHostedFragmentRoot);
  fHostedGridHadWindow := fProviderIsHostedGrid and aControl.HandleAllocated;
  fProviderTracksControlWindow := aControl.HandleAllocated and
    (ProviderNativeWindowHandle(aProvider) = aControl.Handle);
  if not fProviderTracksControlWindow and Supports(fProvider, IAccessibilityProviderNodeInternal, lProviderNode) then
  begin
    lProviderObject := lProviderNode.ProviderObject;
    fProviderTracksControlWindow := (lProviderObject is TAccessibilityProviderNode) and
      (TAccessibilityProviderNodeAccess(lProviderObject).NativeWindowOwner = aControl);
  end;
  fRootProvider := aRootProvider;
  fDirectGridEditor := aDirectGridEditor;
  fGridEditorLoadedCell := Point(-1, -1);
  fGridEditorReplacementCell := fGridEditorLoadedCell;
  fPreserveNativeWindowAccessibility := aPreserveNativeWindowAccessibility;
  fOriginalWindowProc := aControl.WindowProc;
  InitializeGridCellTracking;
  InitializeListBoxItemTracking;
  if (fControl is TCustomListBox) and fControl.HandleAllocated then
  begin
    ProviderPublishesControlNativeWindowHandle;
  end;
  if (fControl is TCustomCheckListBox) and fControl.HandleAllocated then
  begin
    AttachCheckListStateAnnotation(fControl.Handle);
  end;
  fControl.FreeNotification(Self);
  fControl.WindowProc := WindowProc;
  if Supports(fProvider, IAccessibilityListBoxSelectionTracker, fListBoxSelectionTracker) then
  begin
    fListBoxSelectionTracker.StartSelectionTracking;
  end;
  if TAccessibilityDiagnostics.Enabled then
  begin
    TAccessibilityDiagnostics.Log(Format('Installed child hook control=%s hwnd=%d',
      [ControlDescription(aControl), TAccessibilityScanner.AllocatedControlHandle(aControl)]));
  end;
end;

destructor TAccessibilityControlWindowHook.Destroy;
begin
  DetachCheckListStateAnnotation;
  if fRetained then
  begin
    gRetainedControlHooks.Remove(Self); //PALOFF WARN44 membership is tracked by fRetained
  end;
  Detach;

  inherited Destroy;
end;

procedure TAccessibilityControlWindowHook.Detach;
begin
  CancelHostedGridFocusCheck;
  fMsaaAccessible := nil;
  fHoverCache.Clear;
  if fControl <> nil then
  begin
    if SameWndMethod(fControl.WindowProc, WindowProc) then
    begin
      fControl.WindowProc := fOriginalWindowProc;
    end;

    fControl.RemoveFreeNotification(Self);
    fControl := nil;
    fFormHook := nil;
  end;
end;

function TAccessibilityControlWindowHook.GridCellChanged: Boolean;
var
  lCol: Integer;
  lRow: Integer;
begin
  Result := False;
  if fControl is TCustomListBox then
  begin
    TAccessibilityDiagnostics.RecordListBoxGridFocusProbe;
  end;

  if (fProvider = nil) or TAccessibilityGridSelectionEvents.IsPaused(fControl) or
    not TryGetGridCell(fControl, fProvider, lCol, lRow) then
  begin
    Exit;
  end;

  if fHasLastGridCell and (fLastGridCol = lCol) and (fLastGridRow = lRow) then
  begin
    Exit;
  end;

  fLastGridCol := lCol;
  fLastGridRow := lRow;
  fHasLastGridCell := True;
  Result := True;
end;

procedure TAccessibilityControlWindowHook.InitializeGridCellTracking;
begin
  if fProviderIsGrid and TAccessibilityGridSelectionEvents.IsPaused(fControl) then
  begin
    Exit;
  end;
  fHasLastGridCell := fProviderIsGrid and TryGetGridCell(fControl, fProvider, fLastGridCol, fLastGridRow);
end;

procedure TAccessibilityControlWindowHook.InitializeListBoxItemTracking;
begin
  if (fControl is TCustomListBox) and fControl.HandleAllocated then
  begin
    fLastListBoxIndex := TCustomListBox(fControl).ItemIndex;
    fHasLastListBoxIndex := True;
  end else begin
    fHasLastListBoxIndex := False;
    fLastListBoxIndex := -1;
  end;
end;

function TAccessibilityControlWindowHook.ListBoxItemChanged: Boolean;
var
  lItemIndex: Integer;
begin
  Result := False;
  if not (fControl is TCustomListBox) then
  begin
    Exit;
  end;

  TAccessibilityDiagnostics.RecordListBoxItemIndexProbe;
  lItemIndex := TCustomListBox(fControl).ItemIndex;
  if fHasLastListBoxIndex and (fLastListBoxIndex = lItemIndex) then
  begin
    Exit;
  end;

  fLastListBoxIndex := lItemIndex;
  fHasLastListBoxIndex := True;
  Result := lItemIndex >= 0;
end;

function TAccessibilityControlWindowHook.NativeListBoxShouldHandleGetObject(const aMessage: TMessage): Boolean;
begin
  Result := (not fPassive) and (fControl is TCustomListBox) and (fProvider <> nil) and
    fControl.HandleAllocated and (aMessage.Msg = WM_GETOBJECT) and not ProviderPublishesControlNativeWindowHandle;
end;

function TAccessibilityControlWindowHook.NativeListBoxShouldHandleNavigationMessage(
  const aMessage: TMessage): Boolean;
begin
  Result := (not fPassive) and (fControl is TCustomListBox) and (fProvider <> nil) and
    (aMessage.Msg = WM_KEYDOWN) and IsListBoxNavigationKey(aMessage.WParam) and
    not ProviderPublishesControlNativeWindowHandle;
end;

function TAccessibilityControlWindowHook.NativeFocusUsesOnlyNativeStateEvents: Boolean;
begin
  Result := fPreserveNativeWindowAccessibility and (fProvider <> nil) and ProviderUsesPlatformStateEvents(fProvider) and
    not ProviderNeedsSupplementalRadioAnnouncements(fProvider);
end;

function TAccessibilityControlWindowHook.OwnsFocusWindow(aWindow: HWND): Boolean;
var
  lWindow: HWND;
begin
  Result := False;
  if (aWindow = 0) or (fControl = nil) or not fControl.HandleAllocated then
  begin
    Exit;
  end;

  lWindow := fControl.Handle;
  Result := (aWindow = lWindow) or ((fControl is TCustomCombo) and IsChild(lWindow, aWindow));
end;

procedure TAccessibilityControlWindowHook.NotifyListBoxSelectionMayHaveChanged;
begin
  if fListBoxSelectionTracker <> nil then
  begin
    fListBoxSelectionTracker.SelectionMayHaveChanged;
  end;
end;

function TAccessibilityControlWindowHook.ProviderPublishesControlNativeWindowHandle: Boolean;
var
  lHwnd: HWND;
begin
  Result := False;
  if (fControl = nil) or (fProvider = nil) or not fControl.HandleAllocated then
  begin
    Exit;
  end;

  lHwnd := fControl.Handle;
  if fProviderNativeWindowHandleCheckValid and (fProviderNativeWindowHandleCheckHwnd = lHwnd) then
  begin
    Exit(fProviderPublishesNativeWindowHandle);
  end;

  if fControl is TCustomListBox then
  begin
    TAccessibilityDiagnostics.RecordListBoxNativeHandlePublicationCheck;
  end;
  fProviderPublishesNativeWindowHandle := ProviderPublishesNativeWindowHandleForHwnd(fProvider, lHwnd);
  fProviderNativeWindowHandleCheckHwnd := lHwnd;
  fProviderNativeWindowHandleCheckValid := True;
  Result := fProviderPublishesNativeWindowHandle;
end;

function TAccessibilityControlWindowHook.FrameworkOwnsControlWindow: Boolean;
begin
  // Native tab focus identifies the selected header by an MSAA child ID.
  Result := not (fControl is TPageControl) and ProviderPublishesControlNativeWindowHandle;
end;

procedure TAccessibilityControlWindowHook.RefreshProviderWindowHandle(aHwnd: HWND);
begin
  if not fProviderTracksControlWindow then
  begin
    Exit;
  end;

  if fProviderNativeWindowHandleCheckValid and (fProviderNativeWindowHandleCheckHwnd = aHwnd) then
  begin
    Exit;
  end;

  RefreshProviderNativeWindowHandle(fProvider, aHwnd);
  fProviderNativeWindowHandleCheckValid := False;
end;

function TAccessibilityControlWindowHook.CanPublishStringGridFocus: Boolean;
begin
  Result := (fControl <> nil) and fControl.Focused and TAccessibilityVclAdapters.UsesStringGridProvider(fProvider);
end;

procedure TAccessibilityControlWindowHook.MaybeRaiseGridFocusChanged(aUiaClientsListening: Boolean);
begin
  if (not aUiaClientsListening and not CanPublishStringGridFocus) or not GridCellChanged then
  begin
    Exit;
  end;

  if aUiaClientsListening then
  begin
    RaiseGridFocusChanged(True);
  end;

  if CanPublishStringGridFocus then
  begin
    // MSAA clients resolve the current virtual item through the grid's accFocus.
    NotifyAccessibilityWinEvent(EVENT_OBJECT_FOCUS, fControl.Handle, cMsaaObjIdClient, CHILDID_SELF);
  end;
end;

procedure TAccessibilityControlWindowHook.MaybeRaiseListBoxFocusChanged;
begin
  if ListBoxItemChanged then
  begin
    RaiseListBoxFocusChanged;
  end;
end;

procedure TAccessibilityControlWindowHook.MaybeRaiseProviderHover(aLParam: LPARAM; aClientsKnown: Boolean;
  aClientsListening: Boolean);
var
  lPoints: THoverPoints;
begin
  lPoints := MouseHoverPoints(fControl, aLParam);
  if fHoverCache.Matches(fControl, lPoints) then
  begin
    Exit;
  end;
  MaybeRaiseProviderHoverPoints(lPoints, aClientsKnown, aClientsListening);
end;

procedure TAccessibilityControlWindowHook.MaybeRaiseProviderHoverPoints(const aPoints: THoverPoints;
  aClientsKnown: Boolean; aClientsListening: Boolean);
var
  lClientsKnown: Boolean;
  lClientsListening: Boolean;
  lResolution: THoverResolution;
begin
  lClientsKnown := aClientsKnown;
  lClientsListening := aClientsListening;
  if not lClientsKnown and not fPreserveNativeWindowAccessibility then
  begin
    lClientsKnown := True;
    lClientsListening := TAccessibilityProviderEvents.ClientsAreListening(fApi);
  end;
  if (not fPreserveNativeWindowAccessibility) and not lClientsListening then
  begin
    fHoverCache.Clear;
    Exit;
  end;

  if not TryResolveHoverProvider(fControl, fProvider, aPoints, lResolution) then
  begin
    fHoverCache.RememberMiss(lResolution);
    Exit;
  end;

  fHoverCache.RememberHitBounds(lResolution);
  if SameText(fHoverCache.Announcement, lResolution.Announcement) then
  begin
    Exit;
  end;

  fHoverCache.Announcement := lResolution.Announcement;
  RaiseResolvedProviderHover(lResolution, lClientsKnown, lClientsListening);
end;

procedure TAccessibilityControlWindowHook.RaiseResolvedProviderHover(const aResolution: THoverResolution;
  aClientsKnown: Boolean; aClientsListening: Boolean);
var
  lClientsListening: Boolean;
begin
  lClientsListening := aClientsListening;
  if fPreserveNativeWindowAccessibility then
  begin
    if not aClientsKnown then
    begin
      lClientsListening := TAccessibilityProviderEvents.ClientsAreListening(fApi);
    end;

    if lClientsListening and ProviderUsesPlatformStateEvents(aResolution.HitProvider) then
    begin
      TAccessibilityProviderEvents.RaiseAutomationEvent(aResolution.HitProvider, UIA_AutomationFocusChangedEventId,
        fApi);
    end;
    NotifyProviderNativeFocusAndState(aResolution.HitProvider, fControl.Handle);
    if lClientsListening and ProviderNeedsSupplementalRadioAnnouncements(aResolution.HitProvider) then
    begin
      RaiseProviderAnnouncement(aResolution.HitProvider, 'vcl-hover', fApi);
    end;
  end else begin
    RaiseProviderHover(aResolution.HitProvider, aResolution.Announcement, fApi);
  end;
end;

procedure TAccessibilityControlWindowHook.MaybeRaiseRadioNavigationChanged(aPreviousRadio: TRadioButton);
var
  lSelectedRadio: TRadioButton;
begin
  if not TryCurrentSelectedGroupedRadio(lSelectedRadio) or (lSelectedRadio = aPreviousRadio) then
  begin
    Exit;
  end;

  RaiseRadioNavigationChanged(lSelectedRadio);
end;

procedure TAccessibilityControlWindowHook.RaiseRadioNavigationChanged(aSelectedRadio: TRadioButton);
var
  lProvider: IRawElementProviderSimple;
begin
  if (aSelectedRadio = nil) or (fRootProvider = nil) or
    not TryFindProviderForControl(fRootProvider, aSelectedRadio, lProvider) or
    not ProviderNeedsSupplementalRadioAnnouncements(lProvider) then
  begin
    Exit;
  end;

  TAccessibilityProviderEvents.BeginEventBatch;
  try
    TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(lProvider, UIA_SelectionItemIsSelectedPropertyId,
      False, True, fApi);
    TAccessibilityProviderEvents.RaiseAutomationEvent(lProvider, UIA_SelectionItem_ElementSelectedEventId, fApi);
    TAccessibilityProviderEvents.RaiseAutomationEvent(lProvider, UIA_AutomationFocusChangedEventId, fApi);
    NotifyAccessibilityWinEvent(EVENT_OBJECT_FOCUS, aSelectedRadio.Handle, cMsaaObjIdClient, CHILDID_SELF);
    NotifyAccessibilityWinEvent(EVENT_OBJECT_STATECHANGE, aSelectedRadio.Handle, cMsaaObjIdClient, CHILDID_SELF);
    RaiseProviderAnnouncement(lProvider, 'vcl-radio-navigation', fApi);
  finally
    TAccessibilityProviderEvents.EndEventBatch;
  end;
end;

function TAccessibilityControlWindowHook.TryCurrentSelectedGroupedRadio(out aRadio: TRadioButton): Boolean;
var
  i: Integer;
  lChild: TControl;
  lParent: TWinControl;
  lRadioGroup: TRadioGroup;
begin
  aRadio := nil;
  Result := False;
  if not (fControl is TRadioButton) then
  begin
    Exit;
  end;

  lParent := TRadioButton(fControl).Parent;
  if lParent is TRadioGroup then
  begin
    lRadioGroup := TRadioGroup(lParent);
    if (lRadioGroup.ItemIndex >= 0) and (lRadioGroup.ItemIndex < lRadioGroup.Items.Count) then
    begin
      aRadio := lRadioGroup.Buttons[lRadioGroup.ItemIndex];
      Result := aRadio <> nil;
    end;
    Exit;
  end;

  if not (lParent is TCustomGroupBox) then
  begin
    Exit;
  end;

  for i := 0 to Pred(lParent.ControlCount) do
  begin
    lChild := lParent.Controls[i];
    if (lChild is TRadioButton) and TRadioButton(lChild).Checked then
    begin
      aRadio := TRadioButton(lChild);
      Exit(True);
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fControl) then
  begin
    CancelHostedGridFocusCheck;
    fMsaaAccessible := nil;
    fHoverCache.Clear;
    if SameWndMethod(fControl.WindowProc, WindowProc) then
    begin
      fControl.WindowProc := fOriginalWindowProc;
    end;

    fControl := nil;
    fListBoxSelectionTracker := nil;
    fProvider := nil;
    fProviderIsGrid := False;
    fProviderIsHostedGrid := False;
    fRootProvider := nil;
    if fFormHook <> nil then
    begin
      if fFormHook.fNativeLabelNames <> nil then
      begin
        fFormHook.fNativeLabelNames.Remove(fControlKey);
      end;
      fFormHook.fChildHooksByControl.Remove(fControlKey);
      fFormHook.fChildHooks.Remove(Self); //PALOFF WARN44 control destruction ends form ownership
      fFormHook := nil;
      fPassive := True;
    end;
    ReleaseIfUnchained;
  end;
end;

function TAccessibilityControlWindowHook.Passivate: Boolean;
var
  lEditorNode: IAccessibilityProviderNode;
  lHwnd: HWND;
begin
  CancelHostedGridFocusCheck;
  DetachCheckListStateAnnotation;
  if fDirectGridEditor and Supports(fProvider, IAccessibilityProviderNode, lEditorNode) then
  begin
    lHwnd := ProviderNativeWindowHandle(fProvider);
    // Retire the standalone provider before a client can re-enter during release.
    fPassive := True;
    Inc(fDispatchDepth);
    try
      lEditorNode.Disconnect;
      if fUiaProviderReturned then
      begin
        ReleaseUiaProviderWindowMapping(fApi, lHwnd);
      end;
    finally
      Dec(fDispatchDepth);
    end;
  end;
  fUiaProviderReturned := False;
  fMsaaAccessible := nil;
  fHoverCache.Clear;
  fApi := nil;
  fFormHook := nil;
  fListBoxSelectionTracker := nil;
  fProvider := nil;
  fProviderIsGrid := False;
  fProviderIsHostedGrid := False;
  fRootProvider := nil;
  if fControl = nil then
  begin
    fPassive := fDispatchDepth > 0;
    Exit(fPassive);
  end;

  if SameWndMethod(fControl.WindowProc, WindowProc) then
  begin
    Detach;
    fPassive := fDispatchDepth > 0;
    Result := fPassive;
  end else begin
    fPassive := True;
    Result := True;
    if gRetainedControlHooks = nil then
    begin
      gRetainedControlHooks := TList<TAccessibilityControlWindowHook>.Create;
    end;

    TAccessibilityDiagnostics.RecordManagerRetainedHookPassivation(0);
    if not fRetained then
    begin
      gRetainedControlHooks.Add(Self);
      fRetained := True;
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.NotifyFocusHint;
var
  lAnnouncementText: string;
begin
  if fProvider = nil then
  begin
    Exit;
  end;

  if ProviderUsesPlatformStateEvents(fProvider) and not ProviderNeedsSupplementalRadioAnnouncements(fProvider) then
  begin
    Exit;
  end;

  if not TAccessibilityProviderEvents.ClientsAreListening(fApi) then
  begin
    Exit;
  end;

  if fLastFocusAnnouncement <> '' then
  begin
    Exit;
  end;

  lAnnouncementText := ProviderFocusAnnouncementText(fProvider);
  if (lAnnouncementText = '') or SameText(fLastFocusAnnouncement, lAnnouncementText) then
  begin
    Exit;
  end;

  fLastFocusAnnouncement := lAnnouncementText;
  TAccessibilityProviderEvents.RaiseNotification(fProvider, NotificationKind_Other,
    NotificationProcessing_MostRecent, lAnnouncementText, 'vcl-focus-hint', fApi);
end;

procedure TAccessibilityControlWindowHook.RaiseFocusChanged;
var
  lHwnd: HWND;
begin
  if fProvider = nil then
  begin
    Exit;
  end;

  if fPreserveNativeWindowAccessibility then
  begin
    NotifyProviderNativeFocusAndState(fProvider, fControl.Handle);
    if ProviderNeedsSupplementalRadioAnnouncements(fProvider) then
    begin
      TAccessibilityProviderEvents.RaiseAutomationEvent(fProvider, UIA_AutomationFocusChangedEventId, fApi);
    end;
    Exit;
  end;

  TAccessibilityProviderEvents.RaiseAutomationEvent(fProvider, UIA_AutomationFocusChangedEventId, fApi);
  NotifyAccessibilityWinEvent(EVENT_OBJECT_FOCUS, fControl.Handle, cMsaaObjIdClient, CHILDID_SELF);
  if ProviderUsesPlatformStateEvents(fProvider) then
  begin
    lHwnd := ProviderNativeWindowHandle(fProvider);
    if lHwnd <> 0 then
    begin
      NotifyAccessibilityWinEvent(EVENT_OBJECT_STATECHANGE, lHwnd, cMsaaObjIdClient, CHILDID_SELF);
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.RaiseGridFocusChanged(aSelectionChanged: Boolean);
var
  lFocusedItems: IAccessibilityFocusedItemProvider;
  lFocus: IRawElementProviderFragment;
  lFocusName: string;
  lFocusProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderFragmentRoot;
begin
  if (fProvider = nil) or not fProviderIsGrid or TAccessibilityGridSelectionEvents.IsPaused(fControl) or
    not TAccessibilityProviderEvents.ClientsAreListening(fApi) then
  begin
    Exit;
  end;

  if not (Supports(fProvider, IAccessibilityFocusedItemProvider, lFocusedItems) and
    lFocusedItems.TryGetFocusedItem(lFocusProvider, lFocusName)) then
  begin
    if not Supports(fProvider, IRawElementProviderFragmentRoot, lRoot) or
      not TryReadProviderFocus(lRoot, lFocus) or not Supports(lFocus, IRawElementProviderSimple, lFocusProvider) then
    begin
      if not fProviderIsHostedGrid or aSelectionChanged then
      begin
        Exit;
      end;
      lFocusProvider := fProvider;
    end;

    if not fProviderIsHostedGrid then
    begin
      lFocusName := ProviderName(lFocusProvider);
    end;
  end;

  TAccessibilityProviderEvents.RaiseAutomationEvent(lFocusProvider, UIA_AutomationFocusChangedEventId, fApi);
  if aSelectionChanged then
  begin
    TAccessibilityProviderEvents.RaiseAutomationEvent(lFocusProvider, UIA_SelectionItem_ElementSelectedEventId, fApi);
  end;

  // UIA reads a hosted grid item directly from the focus event.
  if not fProviderIsHostedGrid and (lFocusName <> '') then
  begin
    TAccessibilityProviderEvents.RaiseNotification(lFocusProvider, NotificationKind_Other,
      NotificationProcessing_MostRecent, lFocusName, 'vcl-grid-cell-focus', fApi);
  end;
end;

procedure TAccessibilityControlWindowHook.RaiseListBoxFocusChanged;
var
  lFocusName: string;
  lListBox: TCustomListBox;
  lMetricsEnabled: Boolean;
  lRecordedMovement: Boolean;
  lStopwatch: TStopwatch;
begin
  if (fProvider = nil) or not (fControl is TCustomListBox) then
  begin
    Exit;
  end;

  if not TAccessibilityProviderEvents.ClientsAreListening(fApi) then
  begin
    Exit;
  end;

  lListBox := fControl as TCustomListBox;
  if not ProviderPublishesControlNativeWindowHandle then
  begin
    Exit;
  end;

  lMetricsEnabled := TAccessibilityDiagnostics.ListBoxFocusMetricsEnabled;
  lRecordedMovement := False;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;
  try
    // A custom list box can expose its own mask through RTTI.
    if (lListBox.ClassType <> TListBox) and (lListBox.ClassType <> TCheckListBox) and
      not TAccessibilityEditProtection.ProcessAllowsReadback and TAccessibilityEditProtection.IsMasked(lListBox) then
    begin
      Exit;
    end;
    lFocusName := ListBoxCurrentItemText(lListBox);
    if lFocusName = '' then
    begin
      Exit;
    end;

    lRecordedMovement := True;
    if (lFocusName <> '') and TAccessibilityProviderEvents.RaiseNotification(fProvider, NotificationKind_Other,
      NotificationProcessing_ImportantMostRecent, lFocusName, 'vcl-listbox-focus', fApi) then
    begin
      TAccessibilityDiagnostics.RecordListBoxNotification(Length(lFocusName));
    end;
  finally
    if lMetricsEnabled and lRecordedMovement then
    begin
      TAccessibilityDiagnostics.RecordListBoxFocusMovement(lStopwatch.ElapsedTicks);
    end;
  end;
end;

class procedure TAccessibilityControlWindowHook.ReleaseRetainedHooks;
var
  lHook: TAccessibilityControlWindowHook;
begin
  if gRetainedControlHooks = nil then
  begin
    Exit;
  end;

  while gRetainedControlHooks.Count > 0 do
  begin
    lHook := gRetainedControlHooks[Pred(gRetainedControlHooks.Count)];
    gRetainedControlHooks.Delete(Pred(gRetainedControlHooks.Count));
    lHook.fRetained := False;
    // VCL destroys live windows after this unit finalizes. A retained
    // predecessor stays callable until its control dies or its chain unwinds.
    lHook.ReleaseIfUnchained;
  end;
end;

procedure TAccessibilityControlWindowHook.ReleaseIfUnchained;
begin
  if (fDispatchDepth = 0) and fPassive and
    ((fControl = nil) or SameWndMethod(fControl.WindowProc, WindowProc)) then
  begin
    Free; //FI:W515 - Safe when the retired control hook is idle and detached or ready to restore its predecessor.
  end;
end;

function IsWatchedControlMessage(aMsg: Cardinal): Boolean; inline;
begin
  case aMsg of
    WM_GETOBJECT, WM_NCCREATE, WM_CREATE, WM_DESTROY, WM_NCDESTROY, WM_PARENTNOTIFY,
    WM_SETFOCUS, WM_KILLFOCUS, CM_ENTER, CM_EXIT, CM_FOCUSCHANGED,
    WM_MOUSEMOVE, WM_NCMOUSEMOVE, WM_MOUSEWHEEL, CM_MOUSEWHEEL,
    WM_LBUTTONDOWN, WM_LBUTTONUP, WM_LBUTTONDBLCLK,
    WM_KEYDOWN, WM_KEYUP, WM_CHAR,
    BM_CLICK, CN_COMMAND, CM_CHANGED, CM_CONTROLCHANGE, CM_CONTROLLISTCHANGE,
    CM_ENABLEDCHANGED, CM_SHOWINGCHANGED, CM_TEXTCHANGED, CM_VISIBLECHANGED,
    WM_ENABLE, WM_MOVE, WM_SETTEXT, WM_SHOWWINDOW, WM_SIZE, WM_WINDOWPOSCHANGED, WM_STYLECHANGED,
    EM_SETPASSWORDCHAR,
    LB_ADDSTRING, LB_INSERTSTRING, LB_DELETESTRING, LB_SELITEMRANGEEX, LB_RESETCONTENT,
    LB_SETSEL, LB_SETCURSEL, LB_SELITEMRANGE, LB_SETCOUNT:
      Result := True;
  else
    Result := False;
  end;
end;

procedure TAccessibilityControlWindowHook.WindowProc(var aMessage: TMessage);
var
  lFirstGridEditorQuery: Boolean;
  lHoverClientsListening: Boolean;
  lMouseParam: LPARAM;
  lNativeListChange: Boolean;
  lPendingFocus: WPARAM;
  lPoints: THoverPoints;
  lProvider: IRawElementProviderSimple;
  lState: TAccessibilityManagerState;
begin
  // Fast path: >90% of Win32 messages (WM_PAINT, WM_NCHITTEST, WM_SETCURSOR, WM_TIMER, WM_USER+...) need no work.
  if (not fDirectGridEditor) and (not IsWatchedControlMessage(aMessage.Msg)) then
  begin
    Inc(fDispatchDepth);
    try
      fOriginalWindowProc(aMessage);
    finally
      Dec(fDispatchDepth);
      if fPassive then
      begin
        ReleaseIfUnchained;
      end;
    end;
    Exit;
  end;

  // Dedicated fast path for WM_MOUSEMOVE / WM_NCMOUSEMOVE on non-grid-editor hooks (single SEH, single ClientToScreen).
  if (not fDirectGridEditor) and ((aMessage.Msg = WM_MOUSEMOVE) or (aMessage.Msg = WM_NCMOUSEMOVE)) then
  begin
    Inc(fDispatchDepth);
    try
      fOriginalWindowProc(aMessage);
      if (not fPassive) and (fControl <> nil) and (fProvider <> nil) then
      begin
        lMouseParam := MouseMoveClientLParam(fControl, aMessage);
        lPoints := MouseHoverPoints(fControl, lMouseParam);
        if not fHoverCache.Matches(fControl, lPoints) then
        begin
          lHoverClientsListening := TAccessibilityProviderEvents.ClientsAreListening(fApi);
          if not lHoverClientsListening then
          begin
            if fPreserveNativeWindowAccessibility then
            begin
              MaybeRaiseProviderHoverPoints(lPoints, True, False);
            end else begin
              fHoverCache.Clear;
            end;
          end else begin
            TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(True);
            try
              MaybeRaiseProviderHoverPoints(lPoints, True, True);
            finally
              TAccessibilityProviderEvents.EndEventBatch;
            end;
          end;
        end;
      end;
    finally
      Dec(fDispatchDepth);
      if fPassive then
      begin
        ReleaseIfUnchained;
      end;
    end;
    Exit;
  end;

  lFirstGridEditorQuery := False;
  try
    if aMessage.Msg = WM_GETOBJECT then
    begin
      lProvider := fProvider;
      lFirstGridEditorQuery := fDirectGridEditor and (lProvider = nil);
    end;
    Inc(fDispatchDepth);
    lNativeListChange := False;
    try
      // A selection can reenter this same list through VCL notifications. Those messages share its idle cycle.
      if not gIdleForwarding and not fNativeListDispatchActive and not fPassive and (chfListBox in fControlFlags) and
        (fProvider <> nil) and fControl.HandleAllocated and ListBoxMessageMayChangeSelection(aMessage) and
        TryGetManagerState(lState) and lState.fIdleHookInstalled and
        (lState.fOperation = TManagerOperation.moNone) and not ProviderPublishesControlNativeWindowHandle then
      begin
        Inc(gNativeListDispatchDepth);
        lNativeListChange := True;
        fNativeListDispatchActive := True;
        lState.ScheduleListMaintenance;
      end;
      if fPassive then
      begin
        fOriginalWindowProc(aMessage);
        Exit;
      end;
      lPendingFocus := 0;
      // Recover a check that was pending before this action. Recreation started by this action still defers.
      if (fDispatchDepth = 1) and (fHostedGridFocusToken <> 0) and
        ((aMessage.Msg = WM_SETFOCUS) or (aMessage.Msg = WM_LBUTTONDOWN) or (aMessage.Msg = CM_CHANGED) or
        ((aMessage.Msg = WM_KEYDOWN) and IsGridNavigationKey(aMessage.WParam))) and not HostedGridIsRecreating(True) then
      begin
        lPendingFocus := fHostedGridFocusToken;
      end;
      if fDirectGridEditor then
      begin
        HandleGridEditorWindowMessage(aMessage);
      end else if fProviderIsHostedGrid and (aMessage.Msg = WM_LBUTTONDOWN) and not fHostedGridClickInProgress then
      begin
        HandleHostedGridClick(aMessage);
      end else if fProviderIsHostedGrid and not fHostedGridClickInProgress and not fHostedGridWheelInProgress and
        ((aMessage.Msg = WM_MOUSEWHEEL) or (aMessage.Msg = CM_MOUSEWHEEL)) and OwnsFocusWindow(GetFocus) then
      begin
        HandleHostedGridWheel(aMessage);
      end else if not fCheckListSpaceInProgress and (chfCheckListBox in fControlFlags) and
        (((aMessage.Msg = WM_CHAR) and (aMessage.WParam = Ord(' '))) or
        (aMessage.Msg = WM_LBUTTONDOWN) or (aMessage.Msg = WM_LBUTTONDBLCLK)) then
      begin
        HandleCheckListToggle(aMessage);
      end else begin
        HandleActiveWindowMessage(aMessage);
      end;
      if (lPendingFocus <> 0) and (fHostedGridFocusToken = lPendingFocus) and TryGetManagerState(lState) then
      begin
        try
          lState.fHostedGridRecreation.CheckFocus(lPendingFocus);
        except
          TAccessibilityDiagnostics.LogBoundaryException('Recover hosted grid focus check', ExceptObject);
        end;
      end;
    finally
      if lNativeListChange then
      begin
        fNativeListDispatchActive := False;
        Dec(gNativeListDispatchDepth);
        if not fPassive and TryGetManagerState(lState) and lState.fIdleHookInstalled then
        begin
          lState.fNativeListProtectedIdleDepth := gNativeListDispatchDepth + 1;
        end;
      end;
      Dec(fDispatchDepth);
      if fPassive then
      begin
        ReleaseIfUnchained;
      end;
    end;
  except
    if aMessage.Msg <> WM_GETOBJECT then
    begin
      raise;
    end;
    // The accessibility window message cannot propagate a Delphi exception to Windows.
    if lFirstGridEditorQuery and not TAccessibilityEditProtection.ProcessAllowsReadback then
    begin
      TAccessibilityDiagnostics.LogBoundaryException('Grid editor WM_GETOBJECT', ExceptObject, True);
    end else begin
      LogProviderBoundaryException(lProvider, 'Control WM_GETOBJECT', ExceptObject);
    end;
    aMessage.Result := 0;
  end;
end;

procedure TAccessibilityControlWindowHook.AttachCheckListStateAnnotation(aHwnd: HWND);
var
  lAnnotator: IAccessibilityNativeCheckListStateAnnotator;
begin
  if (aHwnd = 0) or (fCheckListStateAnnotatedHwnd = aHwnd) then
  begin
    Exit;
  end;
  if fCheckListStateAnnotatedHwnd <> 0 then
  begin
    DetachCheckListStateAnnotation;
  end;
  try
    lAnnotator := gNativeCheckListStateAnnotator;
    if lAnnotator = nil then
    begin
      lAnnotator := TAccessibilityMsaaBridge.CreateNativeCheckListStateAnnotator;
    end;
    if Succeeded(lAnnotator.Attach(aHwnd)) then
    begin
      fCheckListStateAnnotatedHwnd := aHwnd;
    end;
  except
    TAccessibilityDiagnostics.LogBoundaryException('Attach checklist state annotation', ExceptObject);
  end;
end;

procedure TAccessibilityControlWindowHook.DetachCheckListStateAnnotation;
var
  lAnnotator: IAccessibilityNativeCheckListStateAnnotator;
  lHwnd: HWND;
begin
  if fCheckListStateAnnotatedHwnd = 0 then
  begin
    Exit;
  end;
  lHwnd := fCheckListStateAnnotatedHwnd;
  fCheckListStateAnnotatedHwnd := 0;
  try
    lAnnotator := gNativeCheckListStateAnnotator;
    if lAnnotator = nil then
    begin
      lAnnotator := TAccessibilityMsaaBridge.CreateNativeCheckListStateAnnotator;
    end;
    lAnnotator.Detach(lHwnd);
  except
    TAccessibilityDiagnostics.LogBoundaryException('Detach checklist state annotation', ExceptObject);
  end;
end;

procedure TAccessibilityControlWindowHook.HandleCheckListToggle(var aMessage: TMessage);
var
  lBefore, lAfter: TCheckBoxState;
  lCount, lIndex: Integer;
  lList: TCustomCheckListBox;
  lReadState: Boolean;
  lText: string;
begin
  lBefore := cbUnchecked;
  lCount := 0;
  lIndex := -1;
  lReadState := False;
  lList := fControl as TCustomCheckListBox;
  try
    if (lList <> nil) and lList.HandleAllocated then
    begin
      if aMessage.Msg = WM_CHAR then
      begin
        lIndex := lList.ItemIndex;
      end else begin
        lIndex := lList.ItemAtPos(MouseClientPoint(aMessage.LParam), True);
      end;
      lCount := lList.Items.Count;
      if (lIndex >= 0) and (lIndex < lCount) and not lList.Header[lIndex] then
      begin
        lBefore := lList.State[lIndex];
        lText := lList.Items[lIndex];
        lReadState := True;
      end;
    end;
  except
    TAccessibilityDiagnostics.LogBoundaryException('CheckList state before toggle', ExceptObject);
  end;

  fCheckListSpaceInProgress := True;
  try
    HandleActiveWindowMessage(aMessage);
  finally
    fCheckListSpaceInProgress := False;
    if lReadState then
    begin
      try
        if not fPassive and (fControl = lList) and lList.HandleAllocated and
          (lList.Items.Count = lCount) and (lList.Items[lIndex] = lText) and not lList.Header[lIndex] then
        begin
          lAfter := lList.State[lIndex];
          if lAfter <> lBefore then
          begin
            NotifyCheckListItemStateChange(lIndex, lBefore, lAfter);
          end;
        end;
      except
        TAccessibilityDiagnostics.LogBoundaryException('CheckList state after toggle', ExceptObject);
      end;
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.NotifyCheckListItemStateChange(aIndex: Integer;
  aBefore, aAfter: TCheckBoxState);
var
  lPublisher: IAccessibilityCheckListStatePublisher;
begin
  if fPassive or (fControl = nil) or not fControl.HandleAllocated or (aBefore = aAfter) or (aIndex < 0) then
  begin
    Exit;
  end;

  NotifyAccessibilityWinEvent(EVENT_OBJECT_STATECHANGE, fControl.Handle, cMsaaObjIdClient, Cardinal(aIndex + 1));
  if Supports(fProvider, IAccessibilityCheckListStatePublisher, lPublisher) and
    TAccessibilityProviderEvents.ClientsAreListening(fApi) then
  begin
    lPublisher.PublishCheckStateChange(aIndex, ToggleState(Ord(aBefore)), ToggleState(Ord(aAfter)));
  end;
end;

procedure TAccessibilityControlWindowHook.HandleHostedGridClick(var aMessage: TMessage);
var
  lCompleted: Boolean;
  lWasFocused: Boolean;
begin
  lWasFocused := OwnsFocusWindow(GetFocus);
  if lWasFocused then
  begin
    InitializeGridCellTracking;
  end;

  lCompleted := False;
  // A grid can set HWND focus and notify a selection change before its mouse handler completes.
  fHostedGridClickInProgress := True;
  try
    HandleActiveWindowMessage(aMessage);
    lCompleted := True;
  finally
    fHostedGridClickInProgress := False;
    try
      if fProviderIsHostedGrid and HostedGridIsRecreating(False) then
      begin
        RequestHostedGridFocusCheck;
      end;
      if not fPassive and fProviderIsHostedGrid and (fHostedGridFocusToken = 0) and OwnsFocusWindow(GetFocus) then
      begin
        TAccessibilityProviderEvents.BeginEventBatch;
        try
          if lWasFocused then
          begin
            MaybeRaiseGridFocusChanged(TAccessibilityProviderEvents.ClientsAreListening(fApi));
          end else begin
            fFocusPublished := True;
            InitializeGridCellTracking;
            RaiseGridFocusChanged(False);
          end;
        finally
          TAccessibilityProviderEvents.EndEventBatch;
        end;
      end;
    except
      // Preserve the original mouse-handler exception if provider publication also fails.
      if lCompleted then
      begin
        raise;
      end;
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.CancelHostedGridFocusCheck;
begin
  if (fHostedGridFocusToken <> 0) and (gManagerState <> nil) then
  begin
    gManagerState.fHostedGridRecreation.Cancel(Self);
  end;
end;

function TAccessibilityControlWindowHook.HostedGridFormMarker: TAccessibilityInstalledFormMarker;
var
  lControl: TWinControl;
begin
  Result := nil;
  lControl := fControl;
  while (lControl <> nil) and not (csDestroying in lControl.ComponentState) do
  begin
    if lControl is TCustomForm then
    begin
      Result := TAccessibilityInstalledFormMarker.FindOn(TCustomForm(lControl));
      if Result <> nil then
      begin
        Exit;
      end;
    end;
    lControl := lControl.Parent;
  end;
end;

function TAccessibilityControlWindowHook.HostedGridIsRecreating(aIncludeWindowOwners: Boolean): Boolean;
var
  lControl: TWinControl;
  lOwnerForm: TCustomForm;
  lOwnerWindow: HWND;
begin
  Result := False;
  if fFormHook = nil then
  begin
    Exit;
  end;

  lControl := fControl;
  while lControl <> nil do
  begin
    if csRecreating in lControl.ControlState then
    begin
      Exit(True);
    end;
    if lControl = fFormHook.fForm then
    begin
      Break;
    end;
    lControl := lControl.Parent;
  end;

  // Delphi clears the popup's flags after destruction and recreates it from its owner's CreateWnd.
  if aIncludeWindowOwners and (lControl <> nil) and lControl.HandleAllocated then
  begin
    lOwnerWindow := GetWindow(lControl.Handle, GW_OWNER);
    while lOwnerWindow <> 0 do
    begin
      // FindControl can send a synchronous message when the VCL control atom is unavailable.
      for var i := 0 to Pred(Screen.CustomFormCount) do
      begin
        lOwnerForm := Screen.CustomForms[i];
        if (csRecreating in lOwnerForm.ControlState) and lOwnerForm.HandleAllocated and
          (lOwnerForm.Handle = lOwnerWindow) then
        begin
          Exit(True);
        end;
      end;
      lOwnerWindow := GetWindow(lOwnerWindow, GW_OWNER);
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.ObserveHostedGridFocusMessage(const aMessage: TMessage);
var
  lChild: TControl;
  lGridHook: TAccessibilityControlWindowHook;
begin
  if fProviderIsHostedGrid then
  begin
    case aMessage.Msg of
      WM_NCDESTROY:
        RequestHostedGridFocusCheck;
      WM_CREATE:
        begin
          if fHostedGridHadWindow or HostedGridIsRecreating(False) then
          begin
            RequestHostedGridFocusCheck;
          end;
          fHostedGridHadWindow := True;
        end;
      WM_SETFOCUS:
        if (fHostedGridFocusToken <> 0) or HostedGridIsRecreating(False) then
        begin
          RequestHostedGridFocusCheck;
        end;
      CM_CONTROLCHANGE:
        if (fFormHook <> nil) and TCMControlChange(aMessage).Inserting then
        begin
          lChild := TCMControlChange(aMessage).Control;
          if lChild is TInplaceEdit then
          begin
            if not fFormHook.HookGridEditor(TInplaceEdit(lChild)) then
            begin
              fFormHook.HookControlWindow(TInplaceEdit(lChild), nil, True);
            end;
          end;
        end;
    end;
  end else if (aMessage.Msg = WM_SETFOCUS) and (fControl is TInplaceEdit) and (fFormHook <> nil) and
    fFormHook.fChildHooksByControl.TryGetValue(fControl.Parent, lGridHook) and lGridHook.fProviderIsHostedGrid and
    lGridHook.HostedGridIsRecreating(False) then
  begin
    lGridHook.RequestHostedGridFocusCheck;
  end;
end;

procedure TAccessibilityControlWindowHook.RequestHostedGridFocusCheck;
var
  lState: TAccessibilityManagerState;
begin
  if not fPassive and (fFormHook <> nil) and (fControl <> nil) and not (csDestroying in fControl.ComponentState) and
    TryGetManagerState(lState) and (lState.fOperation <> TManagerOperation.moUninstall) then
  begin
    try
      lState.fHostedGridRecreation.Request(Self);
    except
      TAccessibilityDiagnostics.LogBoundaryException('Queue hosted grid focus check', ExceptObject);
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.HandleHostedGridWheel(var aMessage: TMessage);
var
  lCompleted: Boolean;
  lPreviousRow: Integer;
begin
  if not (fControl is TDrawGrid) then
  begin
    HandleActiveWindowMessage(aMessage);
    Exit;
  end;

  lPreviousRow := TDrawGrid(fControl).Row;
  InitializeGridCellTracking;
  lCompleted := False;
  // A Win32 wheel message can forward to CM_MOUSEWHEEL and send nested selection notifications.
  fHostedGridWheelInProgress := True;
  try
    HandleActiveWindowMessage(aMessage);
    lCompleted := True;
  finally
    fHostedGridWheelInProgress := False;
    try
      if not fPassive and (fControl is TDrawGrid) and OwnsFocusWindow(GetFocus) and
        (TDrawGrid(fControl).Row <> lPreviousRow) then
      begin
        TAccessibilityProviderEvents.BeginEventBatch;
        try
          MaybeRaiseGridFocusChanged(TAccessibilityProviderEvents.ClientsAreListening(fApi));
        finally
          TAccessibilityProviderEvents.EndEventBatch;
        end;
      end;
    except
      // Preserve the original wheel-handler exception if provider publication also fails.
      if lCompleted then
      begin
        raise;
      end;
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.PublishRecreatedHostedGridFocus;
var
  lMarker: TAccessibilityInstalledFormMarker;
begin
  // The native editor publishes its own focus event. Only the grid HWND needs ours.
  if fPassive or not fControl.HandleAllocated or (GetFocus <> fControl.Handle) or
    TAccessibilityGridSelectionEvents.IsPaused(fControl) then
  begin
    Exit;
  end;

  lMarker := HostedGridFormMarker;
  if (lMarker = nil) or (lMarker.fHook <> fFormHook) then
  begin
    Exit;
  end;

  Inc(fDispatchDepth);
  try
    fFocusPublished := True;
    InitializeGridCellTracking;
    TAccessibilityProviderEvents.BeginEventBatch;
    try
      RaiseGridFocusChanged(False);
    finally
      TAccessibilityProviderEvents.EndEventBatch;
    end;
  finally
    Dec(fDispatchDepth);
    ReleaseIfUnchained;
  end;
end;

function TAccessibilityControlWindowHook.CurrentGridEditorCell: TPoint;
var
  lGrid: TStringGrid;
begin
  Result := Point(-1, -1);
  if (fControl <> nil) and (fControl.Parent is TStringGrid) then
  begin
    lGrid := fControl.Parent as TStringGrid;
    if lGrid.EditorMode then
    begin
      Result := Point(TAccessibilityGridText.StorageColumn(lGrid, lGrid.Col), lGrid.Row);
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.RememberGridEditorLoad(const aCell: TPoint);
var
  lGrid: TStringGrid;
  lWasMasked: Boolean;
begin
  if (aCell.X < 0) or (aCell.Y < 0) or (fControl = nil) or not (fControl.Parent is TStringGrid) then
  begin
    Exit;
  end;
  lGrid := fControl.Parent as TStringGrid;
  lWasMasked := True;
  try
    lWasMasked := TAccessibilityGridText.CellIsMasked(lGrid, aCell.X, aCell.Y);
  except
    // A failing application password rule cannot certify the loaded text as ordinary.
    TAccessibilityDiagnostics.LogBoundaryException('Grid editor text load', ExceptObject, True);
  end;
  if CurrentGridEditorCell = aCell then
  begin
    fGridEditorLoadedCell := aCell;
    fGridEditorLoadedMasked := lWasMasked;
  end;
end;

function GridEditorLoadedTextState(aEditor: TInplaceEdit): TAccessibilityInplaceEditorTextState;
var
  lHook: TAccessibilityControlWindowHook;
  lMarker: TAccessibilityInstalledFormMarker;
begin
  Result := ietsUnavailable;
  lMarker := TAccessibilityInstalledFormMarker.FindOn(GetParentForm(aEditor));
  if (lMarker = nil) or (lMarker.fHook = nil) or
    not lMarker.fHook.TryGetLiveControlHook(aEditor, lHook) or
    not lHook.fDirectGridEditor or lHook.fPassive or (lHook.fGridEditorLoadedCell.X < 0) or
    (lHook.fGridEditorLoadedCell <> lHook.CurrentGridEditorCell) then
  begin
    Exit;
  end;
  if lHook.fGridEditorLoadedMasked then
  begin
    Result := ietsMasked;
  end else begin
    Result := ietsOrdinary;
  end;
end;

procedure TAccessibilityControlWindowHook.HandleGridEditorWindowMessage(var aMessage: TMessage);
var
  lCell: TPoint;
  lHwnd: HWND;
  lReplacementCell: TPoint;
  lResult: Winapi.Windows.LRESULT;
  lShowEditor: Boolean;
begin
  if aMessage.Msg = WM_SETFOCUS then
  begin
    ObserveHostedGridFocusMessage(aMessage);
  end;
  lHwnd := 0;
  if fControl.HandleAllocated and (aMessage.Msg = WM_GETOBJECT) and
    (GetObjectIdMatches(aMessage.LParam, DWORD(UiaRootObjectId)) or GetObjectIdMatches(aMessage.LParam, OBJID_CLIENT)) then
  begin
    lHwnd := fControl.Handle;
    if fProvider = nil then
    begin
      fProvider := TAccessibilityVclAdapters.CreateTmsInplaceEditorProvider(fControl as TInplaceEdit, fApi);
    end;
    RefreshProviderNativeWindowHandle(fProvider, lHwnd);
    if GetObjectIdMatches(aMessage.LParam, DWORD(UiaRootObjectId)) and
      TAccessibilityProviderWindowMessages.TryHandleGetObject(lHwnd, aMessage.WParam,
        aMessage.LParam, fProvider, fApi, lResult) then
    begin
      fUiaProviderReturned := True;
      aMessage.Result := lResult;
      Exit;
    end;
    if GetObjectIdMatches(aMessage.LParam, OBJID_CLIENT) and
      TAccessibilityMsaaBridge.TryHandleGetObject(aMessage.WParam, aMessage.LParam, fProvider, fMsaaAccessible,
      lResult) then
    begin
      aMessage.Result := lResult;
      Exit;
    end;
  end else if (aMessage.Msg = WM_DESTROY) and fUiaProviderReturned and fControl.HandleAllocated then
  begin
    lHwnd := fControl.Handle;
  end;
  lCell := Point(-1, -1);
  lShowEditor := (aMessage.Msg = WM_WINDOWPOSCHANGED) and (aMessage.LParam <> 0) and
    ((PWindowPos(aMessage.LParam).flags and SWP_SHOWWINDOW) <> 0);
  if (aMessage.Msg = WM_SETTEXT) or lShowEditor then
  begin
    lCell := CurrentGridEditorCell;
  end;
  try
    fOriginalWindowProc(aMessage);
    if aMessage.Msg = WM_SETTEXT then
    begin
      fGridEditorReplacementCell := Point(-1, -1);
      if (aMessage.Result <> 0) and (lCell.X >= 0) and (lCell = CurrentGridEditorCell) and
        (lCell <> fGridEditorLoadedCell) then
      begin
        fGridEditorReplacementCell := lCell;
      end;
    end else if lShowEditor then
    begin
      lReplacementCell := fGridEditorReplacementCell;
      fGridEditorReplacementCell := Point(-1, -1);
      // VCL UpdateEdit reloads the buffer before moving and showing the editor.
      // With an empty buffer, UpdateContents can avoid sending WM_SETTEXT entirely.
      if (lCell.X >= 0) and (lCell = CurrentGridEditorCell) and (lCell <> fGridEditorLoadedCell) and
        ((lReplacementCell = lCell) or (fControl.HandleAllocated and (GetWindowTextLength(fControl.Handle) = 0))) then
      begin
        RememberGridEditorLoad(lCell);
      end;
    end;
  finally
    if (aMessage.Msg = WM_DESTROY) and (lHwnd <> 0) then
    begin
      fUiaProviderReturned := False;
      ReleaseUiaProviderWindowMapping(fApi, lHwnd);
    end;
    if aMessage.Msg = WM_NCDESTROY then
    begin
      RefreshProviderNativeWindowHandle(fProvider, 0);
    end;
  end;
end;

procedure TAccessibilityControlWindowHook.HandleActiveWindowMessage(var aMessage: TMessage);
var
  lDestroyedHwnd: HWND;
  lFocusBefore: HWND;
  lFocusTarget: TWinControl;
  lHasOldProviderState: Boolean;
  lHasNonHoverPostMessageWork: Boolean;
  lHoverClientsKnown: Boolean;
  lHoverClientsListening: Boolean;
  lIsBlurMessage: Boolean;
  lIsComboNotification: Boolean;
  lIsFocusMessage: Boolean;
  lIsGridNavigationMessage: Boolean;
  lIsGridFocusChangeMessage: Boolean;
  lListBoxSelectionMayChange: Boolean;
  lIsListBoxSelectionMessage: Boolean;
  lIsMouseMoveMessage: Boolean;
  lIsOuterProviderStateMessage: Boolean;
  lIsProviderStateMessage: Boolean;
  lIsRadioNavigationMessage: Boolean;
  lIsUiaOnlyPostMessageWork: Boolean;
  lRadioNavigationClientsKnown: Boolean;
  lRadioNavigationClientsListening: Boolean;
  lUiaOnlyClientsKnown: Boolean;
  lUiaOnlyClientsListening: Boolean;
  lMouseParam: LPARAM;
  lNewProviderState: TProviderStateSnapshot;
  lOldProviderState: TProviderStateSnapshot;
  lOldSelectedRadio: TRadioButton;
  lPublishFocus: Boolean;
  lPublishGroupEntry: Boolean;
  lResult: Winapi.Windows.LRESULT;
begin
  if fProviderIsHostedGrid or ((aMessage.Msg = WM_SETFOCUS) and (fControl is TInplaceEdit)) then
  begin
    ObserveHostedGridFocusMessage(aMessage);
  end;
  lDestroyedHwnd := 0;
  if (aMessage.Msg = WM_DESTROY) and fUiaProviderReturned and (fControl <> nil) and fControl.HandleAllocated then
  begin
    lDestroyedHwnd := fControl.Handle;
  end;

  if (not fPassive) and (fControl <> nil) and (fProvider <> nil) and
    ((aMessage.Msg = WM_GETOBJECT) or (aMessage.Msg = WM_NCCREATE) or
    (aMessage.Msg = WM_CREATE)) and fControl.HandleAllocated then
  begin
    RefreshProviderWindowHandle(fControl.Handle);
  end;

  if HoverMissCacheInvalidatingMessage(aMessage.Msg) then
  begin
    fHoverCache.ClearMiss;
  end;

  if NativeListBoxShouldHandleGetObject(aMessage) then
  begin
    if TAccessibilityDiagnostics.Enabled then
    begin
      TAccessibilityDiagnostics.Log(Format(
        'Child WM_GETOBJECT passed to native listbox control=%s hwnd=%d; native handle not published',
        [ControlDescription(fControl), fControl.Handle]));
    end;
    fOriginalWindowProc(aMessage);
    Exit;
  end;

  if NativeListBoxShouldHandleNavigationMessage(aMessage) then
  begin
    try
      fOriginalWindowProc(aMessage);
    finally
      NotifyListBoxSelectionMayHaveChanged;
    end;
    Exit;
  end;

  if aMessage.Msg = WM_DESTROY then
  begin
    DetachCheckListStateAnnotation;
    if fFormHook <> nil then
    begin
      try
        fFormHook.NativeLabelNameWindowDestroying(fControl);
      except
        TAccessibilityDiagnostics.LogBoundaryException('Native label window destruction', ExceptObject);
      end;
    end;
  end;

  if (not fPreserveNativeWindowAccessibility) and (not fPassive) and (fControl <> nil) and
    fControl.HandleAllocated and (fProvider <> nil) and (aMessage.Msg = WM_GETOBJECT) then
  begin
    if GetObjectIdMatches(aMessage.LParam, DWORD(UiaRootObjectId)) then
    begin
      if not FrameworkOwnsControlWindow then
      begin
        if TAccessibilityDiagnostics.Enabled then
        begin
          TAccessibilityDiagnostics.Log(Format(
            'Child WM_GETOBJECT skipped framework provider control=%s hwnd=%d; native handle not published',
            [ControlDescription(fControl), fControl.Handle]));
        end;
      end else if TAccessibilityProviderWindowMessages.TryHandleGetObject(fControl.Handle, aMessage.WParam,
        aMessage.LParam, fProvider, fApi, lResult) then
      begin
        fUiaProviderReturned := True;
        if TAccessibilityDiagnostics.Enabled then
        begin
          TAccessibilityDiagnostics.Log(Format('Child WM_GETOBJECT handled control=%s hwnd=%d lParam=%d',
            [ControlDescription(fControl), fControl.Handle, aMessage.LParam]));
        end;
        aMessage.Result := lResult;
        Exit;
      end;
    end;

    if GetObjectIdMatches(aMessage.LParam, OBJID_CLIENT) and FrameworkOwnsControlWindow and
      TAccessibilityMsaaBridge.TryHandleGetObject(aMessage.WParam, aMessage.LParam, fProvider, fMsaaAccessible,
      lResult) then
    begin
      if TAccessibilityDiagnostics.Enabled then
      begin
        TAccessibilityDiagnostics.Log(Format('Child MSAA WM_GETOBJECT handled control=%s hwnd=%d lParam=%d',
          [ControlDescription(fControl), fControl.Handle, aMessage.LParam]));
      end;
      aMessage.Result := lResult;
      Exit;
    end;
  end;

  lIsBlurMessage := aMessage.Msg = CM_EXIT;
  lIsComboNotification := (aMessage.Msg = CN_COMMAND) and (fControl is TCustomCombo);
  // The embedded edit can gain or lose focus without a focus message on the combo's own HWND.
  if lIsBlurMessage or ((aMessage.Msg = WM_KILLFOCUS) and not OwnsFocusWindow(HWND(aMessage.WParam))) or
    (lIsComboNotification and (TWMCommand(aMessage).NotifyCode = CBN_KILLFOCUS) and not OwnsFocusWindow(GetFocus)) then
  begin
    fFocusPublished := False;
  end;
  lIsFocusMessage := (aMessage.Msg = CM_ENTER) or (aMessage.Msg = WM_SETFOCUS) or
    (lIsComboNotification and (TWMCommand(aMessage).NotifyCode = CBN_SETFOCUS) and OwnsFocusWindow(GetFocus));
  lFocusBefore := 0;
  lPublishFocus := lIsFocusMessage and (not fProviderIsGrid or
    (fProviderIsHostedGrid and not fHostedGridClickInProgress and (aMessage.Msg = WM_SETFOCUS) and
    (fHostedGridFocusToken = 0) and not TAccessibilityGridSelectionEvents.IsPaused(fControl)));
  lPublishGroupEntry := False;
  if lIsFocusMessage then
  begin
    lFocusBefore := GetFocus;
    if (aMessage.Msg = WM_SETFOCUS) and OwnsFocusWindow(lFocusBefore) and
      not OwnsFocusWindow(HWND(aMessage.WParam)) then
    begin
      fFocusPublished := False;
    end;
  end;
  lPublishFocus := lPublishFocus and not fFocusPublished;
  if lPublishFocus and (aMessage.Msg = CM_ENTER) and (fControl <> nil) then
  begin
    // VCL sends CM_ENTER only to the newly entered part of the ancestor path.
    lFocusTarget := Screen.ActiveControl;
    if (lFocusTarget <> fControl) and fControl.ContainsControl(lFocusTarget) then
    begin
      lPublishFocus := False;
      lPublishGroupEntry := (lFocusTarget is TRadioButton) and (lFocusTarget.Parent is TCustomGroupBox) and
        lFocusTarget.HandleAllocated and (lFocusBefore = lFocusTarget.Handle) and (fProvider <> nil) and
        ProviderUsesHoverFocusEvent(fProvider);
    end;
  end;
  if lPublishFocus and ((fControl is TCustomTabControl) or (fControl is TCustomListBox) or
    (fControl is TCustomMemo)) then
  begin
    // The HWND reports native memo focus and the selected tab or list item.
    lPublishFocus := FrameworkOwnsControlWindow;
  end;
  lIsGridNavigationMessage := fProviderIsGrid and (aMessage.Msg = WM_KEYDOWN) and
    IsGridNavigationKey(aMessage.WParam);
  if lIsGridNavigationMessage and not fHostedGridWheelInProgress and CanPublishStringGridFocus then
  begin
    // Programmatic Row and Col changes can precede the next keyboard message.
    InitializeGridCellTracking;
  end;
  lIsGridFocusChangeMessage := not fHostedGridClickInProgress and not fHostedGridWheelInProgress and
    (lIsGridNavigationMessage or (fProviderIsGrid and (aMessage.Msg = CM_CHANGED))) and (fHostedGridFocusToken = 0);
  if lIsGridFocusChangeMessage and fProviderIsHostedGrid and HostedGridIsRecreating(False) then
  begin
    RequestHostedGridFocusCheck;
    lIsGridFocusChangeMessage := False;
  end;
  lListBoxSelectionMayChange := (fControl is TCustomListBox) and
    ListBoxMessageMayChangeSelection(aMessage);
  lIsListBoxSelectionMessage := (fControl is TCustomListBox) and
    (((aMessage.Msg = WM_KEYDOWN) and IsListBoxNavigationKey(aMessage.WParam)) or
    (aMessage.Msg = WM_LBUTTONUP) or (aMessage.Msg = CM_CHANGED));
  if lIsListBoxSelectionMessage then
  begin
    lIsListBoxSelectionMessage := ProviderPublishesControlNativeWindowHandle;
  end;
  lIsRadioNavigationMessage := RadioNavigationMessageMayChangeSelection(fControl, aMessage);
  lRadioNavigationClientsKnown := False;
  lRadioNavigationClientsListening := False;
  lUiaOnlyClientsKnown := False;
  lUiaOnlyClientsListening := False;
  if lIsRadioNavigationMessage and (not fPassive) and (fControl <> nil) and (fProvider <> nil) then
  begin
    lRadioNavigationClientsKnown := True;
    lRadioNavigationClientsListening := TAccessibilityProviderEvents.ClientsAreListening(fApi);
  end;
  lIsMouseMoveMessage := (aMessage.Msg = WM_MOUSEMOVE) or (aMessage.Msg = WM_NCMOUSEMOVE);
  lIsProviderStateMessage := (not fPreserveNativeWindowAccessibility) and (not fProviderIsGrid) and
    ProviderStateMessageMayChangeState(aMessage) and
    ((not (fControl is TCustomListBox)) or ProviderPublishesControlNativeWindowHandle) and
    (not (lIsRadioNavigationMessage and lRadioNavigationClientsKnown and not lRadioNavigationClientsListening));
  lIsOuterProviderStateMessage := lIsProviderStateMessage and (fProviderStateMessageDepth = 0);
  lHasOldProviderState := lIsOuterProviderStateMessage and TryCaptureProviderState(fProvider, lOldProviderState);
  if (not lIsRadioNavigationMessage) or (not lRadioNavigationClientsListening) or
    (not TryCurrentSelectedGroupedRadio(lOldSelectedRadio)) then
  begin
    lOldSelectedRadio := nil;
  end;
  lHoverClientsKnown := False;
  lHoverClientsListening := False;
  if lIsProviderStateMessage then
  begin
    Inc(fProviderStateMessageDepth);
  end;
  try
    fOriginalWindowProc(aMessage);
  finally
    if lIsProviderStateMessage then
    begin
      Dec(fProviderStateMessageDepth);
    end;
    if aMessage.Msg = WM_NCDESTROY then
    begin
      fFocusPublished := False;
      RefreshProviderWindowHandle(0);
    end;
    if lDestroyedHwnd <> 0 then
    begin
      ReleaseUiaProviderWindowMapping(fApi, lDestroyedHwnd);
      fUiaProviderReturned := False;
    end;
    if lListBoxSelectionMayChange then
    begin
      NotifyListBoxSelectionMayHaveChanged;
    end;
  end;
  if fProviderIsGrid and (fFormHook <> nil) and (aMessage.Msg = CM_CONTROLCHANGE) and
    (aMessage.LParam <> 0) and (TCMControlChange(aMessage).Control is TInplaceEdit) then
  begin
    fFormHook.HookGridEditor(TCMControlChange(aMessage).Control as TInplaceEdit); //PALOFF WARN44 insert notification
  end;
  if (aMessage.Msg = WM_CREATE) and (aMessage.Result <> -1) and not fPassive then
  begin
    if (fControl is TCustomCheckListBox) and fControl.HandleAllocated then
    begin
      AttachCheckListStateAnnotation(fControl.Handle);
    end;
    if fFormHook <> nil then
    begin
      try
        fFormHook.NativeLabelNameWindowCreated(fControl);
      except
        TAccessibilityDiagnostics.LogBoundaryException('Native label window creation', ExceptObject);
      end;
    end;
  end;
  if (aMessage.Msg = WM_PARENTNOTIFY) and (TWMParentNotify(aMessage).Event = WM_CREATE) and
    (fControl is TRadioGroup) and (fFormHook <> nil) then
  begin
    // VCL creates streamed radio buttons from the group's CreateWnd, after its own WM_CREATE.
    if fFormHook.ReconcileRuntimeHierarchy(True) and fPassive then
    begin
      Exit;
    end;
  end;
  if lIsBlurMessage then
  begin
    fLastFocusAnnouncement := '';
  end;
  if (fFormHook <> nil) and (fProvider <> nil) and
    (RuntimePropertyDirtyingMessage(aMessage.Msg) or (fProviderIsGrid and (aMessage.Msg = CM_CHANGED)) or
    ((fControl is TCustomEdit) and ((aMessage.Msg = EM_SETPASSWORDCHAR) or (aMessage.Msg = WM_CREATE) or
    (aMessage.Msg = WM_STYLECHANGED)))) and
    not ((fControl is TCustomListBox) and (aMessage.Msg = CM_CHANGED)) then
  begin
    fFormHook.MarkRuntimePropertiesDirty(fProvider);
  end;
  if lIsBlurMessage or lIsFocusMessage or lIsOuterProviderStateMessage or lIsGridNavigationMessage or
    (fProviderIsGrid and (aMessage.Msg = CM_CHANGED)) or lIsListBoxSelectionMessage or lIsRadioNavigationMessage then
  begin
    fHoverCache.Clear;
  end;
  // A callback can recreate a grid during a message that normally publishes focus.
  if (lPublishFocus or lIsGridFocusChangeMessage) and (fHostedGridFocusToken <> 0) then
  begin
    lPublishFocus := False;
    lIsGridFocusChangeMessage := False;
  end;
  lHasNonHoverPostMessageWork := lIsOuterProviderStateMessage or lPublishGroupEntry or lPublishFocus or
    lIsGridFocusChangeMessage or lIsListBoxSelectionMessage or lIsRadioNavigationMessage;
  if not fPassive and (fControl <> nil) and (fProvider <> nil) and
    (lHasNonHoverPostMessageWork or lIsMouseMoveMessage) then
  begin
    if lPublishGroupEntry then
    begin
      // Grouped radios use their own announcement. Native focus on other children can announce the ancestry.
      if (lFocusBefore <> 0) and (lFocusBefore = GetFocus) then
      begin
        RaiseProviderAnnouncement(fProvider, 'vcl-group-entry', fApi);
      end;
      Exit;
    end;
    if lPublishFocus then
    begin
      // A nested CM_ENTER may have published already, or a VCL handler may have redirected the native focus.
      if fFocusPublished or (fProviderIsHostedGrid and (GetFocus <> fControl.Handle)) or
        ((lFocusBefore <> GetFocus) and not OwnsFocusWindow(GetFocus)) then
      begin
        Exit;
      end;
      fFocusPublished := True;
      if NativeFocusUsesOnlyNativeStateEvents then
      begin
        RaiseFocusChanged;
        Exit;
      end;
    end;

    if lIsMouseMoveMessage then
    begin
      lMouseParam := MouseMoveClientLParam(fControl, aMessage);
    end else begin
      lMouseParam := 0;
    end;

    if lIsMouseMoveMessage and (not lHasNonHoverPostMessageWork) then
    begin
      if fHoverCache.Matches(fControl, MouseHoverPoints(fControl, lMouseParam)) then
      begin
        Exit;
      end;

      lHoverClientsKnown := True;
      lHoverClientsListening := TAccessibilityProviderEvents.ClientsAreListening(fApi);
      if not lHoverClientsListening then
      begin
        if fPreserveNativeWindowAccessibility then
        begin
          MaybeRaiseProviderHover(lMouseParam, lHoverClientsKnown, lHoverClientsListening);
        end else begin
          fHoverCache.Clear;
        end;
        Exit;
      end;
    end;

    lIsUiaOnlyPostMessageWork := (not lIsOuterProviderStateMessage) and (not lIsBlurMessage) and
      (not lPublishFocus) and
      (lIsGridFocusChangeMessage or lIsListBoxSelectionMessage or lIsRadioNavigationMessage);
    if lIsUiaOnlyPostMessageWork then
    begin
      if lRadioNavigationClientsKnown then
      begin
        if not lRadioNavigationClientsListening then
        begin
          Exit;
        end;
      end else begin
        lUiaOnlyClientsKnown := True;
        lUiaOnlyClientsListening := TAccessibilityProviderEvents.ClientsAreListening(fApi);
        if not lUiaOnlyClientsListening then
        begin
          if lIsGridFocusChangeMessage then
          begin
            MaybeRaiseGridFocusChanged(False);
          end;
          Exit;
        end;
      end;
    end;

    if lHoverClientsKnown then
    begin
      TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(lHoverClientsListening);
    end else if lRadioNavigationClientsKnown then
    begin
      TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(lRadioNavigationClientsListening);
    end else if lUiaOnlyClientsKnown then
    begin
      TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(lUiaOnlyClientsListening);
    end else begin
      TAccessibilityProviderEvents.BeginEventBatch;
    end;
    try
      if lIsOuterProviderStateMessage and lHasOldProviderState and
        TryCaptureProviderState(fProvider, lNewProviderState) and
        not ProviderStatesEqual(lOldProviderState, lNewProviderState) and
        (not fHasLastRaisedProviderState or not ProviderStatesEqual(fLastRaisedProviderState, lNewProviderState)) then
      begin
        RaiseProviderStateChanged(fProvider, lOldProviderState, lNewProviderState, fApi);
        fLastRaisedProviderState := lNewProviderState;
        fHasLastRaisedProviderState := True;
      end;

      if lIsMouseMoveMessage then
      begin
        MaybeRaiseProviderHover(lMouseParam, lHoverClientsKnown, lHoverClientsListening);
      end;

      if lPublishFocus then
      begin
        if fProviderIsHostedGrid then
        begin
          RaiseGridFocusChanged(False);
        end else begin
          RaiseFocusChanged;
          NotifyFocusHint;
        end;
      end;

      if lIsGridFocusChangeMessage then
      begin
        MaybeRaiseGridFocusChanged(True);
      end;

      if lIsListBoxSelectionMessage then
      begin
        MaybeRaiseListBoxFocusChanged;
      end;

      if lIsRadioNavigationMessage then
      begin
        MaybeRaiseRadioNavigationChanged(lOldSelectedRadio);
      end;
    finally
      TAccessibilityProviderEvents.EndEventBatch;
    end;
  end;
end;

destructor THostedGridRecreation.Destroy;
begin
  Clear;
  fPending.Free;
  inherited Destroy;
end;

function THostedGridRecreation.ArmRetryTimer: Boolean;
begin
  if (fRetryTimer = 0) and (fWindow <> 0) then
  begin
    fRetryTimer := SetTimer(fWindow, cRetryHostedGridFocusTimer, cHostedGridFocusRetryIntervalMs, nil);
  end;
  Result := fRetryTimer <> 0;
end;

procedure THostedGridRecreation.Cancel(aHook: TAccessibilityControlWindowHook);
begin
  fPending.Remove(aHook.fHostedGridFocusToken);
  aHook.fHostedGridFocusToken := 0;
  if fPending.Count = 0 then
  begin
    StopWakeups;
  end;
end;

procedure THostedGridRecreation.CheckFocus(aToken: WPARAM);
var
  lHook: TAccessibilityControlWindowHook;
begin
  if (fPending = nil) or not fPending.TryGetValue(aToken, lHook) then
  begin
    Exit;
  end;
  if lHook.HostedGridIsRecreating(True) then
  begin
    // A nested pump can consume the wake-up before VCL silently clears csRecreating.
    if not ArmRetryTimer then
    begin
      Cancel(lHook);
    end;
    Exit;
  end;

  Cancel(lHook);
  lHook.PublishRecreatedHostedGridFocus;
end;

procedure THostedGridRecreation.Clear;
begin
  if fPending <> nil then
  begin
    for var lHook in fPending.Values do
    begin
      lHook.fHostedGridFocusToken := 0;
    end;
    fPending.Clear;
  end;
  StopWakeups;
end;

procedure THostedGridRecreation.ReleaseIdleStorage;
begin
  if (fPending <> nil) and (fPending.Count = 0) and (fWindow = 0) then
  begin
    FreeAndNil(fPending);
  end;
end;

function THostedGridRecreation.PostCheck: Boolean;
begin
  // This wake-up carries no grid identity. Cancellation only needs to remove the grid from fPending.
  if not fCheckPosted then
  begin
    fCheckPosted := PostMessage(fWindow, fCheckMessage, 0, 0);
  end;
  Result := fCheckPosted;
end;

procedure THostedGridRecreation.Request(aHook: TAccessibilityControlWindowHook);
begin
  if aHook.fHostedGridFocusToken = 0 then
  begin
    if fSequence = High(WPARAM) then
    begin
      Exit;
    end;
    if fCheckMessage = 0 then
    begin
      fCheckMessage := RegisterWindowMessage(cHostedGridFocusCheckMessageName);
      if fCheckMessage = 0 then
      begin
        Exit;
      end;
    end;
    if fPending = nil then
    begin
      fPending := TDictionary<WPARAM, TAccessibilityControlWindowHook>.Create;
    end;
    if fWindow = 0 then
    begin
      fWindow := AllocateHWnd(WindowProc);
      if fWindow = 0 then
      begin
        Exit;
      end;
    end;
    Inc(fSequence);
    fPending.Add(fSequence, aHook);
    aHook.fHostedGridFocusToken := fSequence;
  end;
  if not PostCheck and not ArmRetryTimer then
  begin
    Cancel(aHook);
  end;
end;

procedure THostedGridRecreation.RetryChecks;
begin
  for var lHook in fPending.Values do
  begin
    if not lHook.HostedGridIsRecreating(True) then
    begin
      if PostCheck then
      begin
        StopRetryTimer;
      end;
      Exit;
    end;
  end;
end;

procedure THostedGridRecreation.StopRetryTimer;
begin
  if fRetryTimer <> 0 then
  begin
    KillTimer(fWindow, fRetryTimer);
    fRetryTimer := 0;
  end;
end;

procedure THostedGridRecreation.StopWakeups;
begin
  if fWindow <> 0 then
  begin
    fCheckPosted := False;
    fRetryTimer := 0;
    // Destroying the private window discards its queued wake-up and cancels its timer without pumping.
    DeallocateHWnd(fWindow);
    fWindow := 0;
  end;
end;

procedure THostedGridRecreation.WindowProc(var aMessage: TMessage);
begin
  aMessage.Result := 0;
  try
    if aMessage.Msg = fCheckMessage then
    begin
      if fCheckPosted then
      begin
        fCheckPosted := False;
        // A provider callback can cancel checks or request more. Resolve each snapshotted token when it is used.
        for var lToken in fPending.Keys.ToArray do
        begin
          try
            CheckFocus(lToken);
          except
            TAccessibilityDiagnostics.LogBoundaryException('Hosted grid focus check', ExceptObject);
            Application.HandleException(Self);
          end;
        end;
      end;
    end else if (aMessage.Msg = WM_TIMER) and (fRetryTimer <> 0) and (aMessage.WParam = fRetryTimer) then
    begin
      RetryChecks;
    end else begin
      aMessage.Result := DefWindowProc(fWindow, aMessage.Msg, aMessage.WParam, aMessage.LParam);
    end;
  except
    TAccessibilityDiagnostics.LogBoundaryException('Hosted grid focus dispatcher', ExceptObject);
  end;
end;

constructor TAccessibilityManagerState.Create;
begin
  inherited Create;
  fActionMenuHooks := TObjectList<TAccessibilityActionMenuWindowHook>.Create(True);
  fHostedGridRecreation := THostedGridRecreation.Create;
  fIdleFormHooks := TList<TAccessibilityFormWindowHook>.Create;
end;

destructor TAccessibilityManagerState.Destroy;
begin
  // Only an idle state is freed directly (ReleaseAtFinalization). A state released while an operation was in flight
  // is freed by the Uninstall gate after that operation's teardown has run, so it must not tear down again.
  if not fReleaseWhenOperationEnds then
  begin
    Uninstall;
  end;
  fHostedGridRecreation.Free;
  if fMaintenanceWindow <> 0 then
  begin
    DeallocateHWnd(fMaintenanceWindow);
  end;
  fIdleFormHooks.Free;
  fActionMenuHooks.Free;
  inherited Destroy;
end;

procedure TAccessibilityManagerState.ReleaseAtFinalization;
begin
  if fOperation = TManagerOperation.moNone then
  begin
    Free; //FI:W515 - Safe: no operation frame holds the state and the global no longer references it.
    Exit;
  end;

  // Finalization ran from a callout of an install or uninstall body that is still on the stack. Freeing now would
  // leave that frame on a freed object, and tearing down now would free markers and hooks an install body still
  // uses. The outermost operation frame finishes, runs the teardown (an install defers it to its end) and then frees
  // the state. If that frame never resumes (Halt ends the process), the state is left to process exit.
  fReleaseWhenOperationEnds := True;
  if fOperation = TManagerOperation.moInstall then
  begin
    fUninstallDeferred := True;
  end;
end;

class procedure TAccessibilityManagerState.ActiveFormChanged(aSender: TObject);
var
  lState: TAccessibilityManagerState;
begin
  // An application wrapper can still forward here during VCL shutdown.
  if Assigned(gPreviousActiveFormChange) then
  begin
    gPreviousActiveFormChange(aSender);
  end;

  if TryGetManagerState(lState) then
  begin
    lState.DiscoverActiveForm;
  end;
end;

function TAccessibilityManagerState.ActiveFormWithoutScreenHook: TCustomForm;
begin
  Result := nil;
  if fAppInstalled and not SameNotifyEvent(Screen.OnActiveFormChange, ActiveFormChanged) then
  begin
    Result := Screen.ActiveCustomForm;
    if not ShouldInstallForm(Result) or (csDestroying in Result.ComponentState) then
    begin
      Result := nil;
    end;
  end;
end;

procedure TAccessibilityManagerState.DiscoverActiveForm;
var
  lActiveForm: TCustomForm;
begin
  if (not fAppInstalled) or (fOperation = TManagerOperation.moUninstall) then
  begin
    Exit;
  end;
  if fOperation = TManagerOperation.moInstall then
  begin
    // VCL activates forms synchronously from install callouts. The running install serves the pending activation.
    fActiveFormInstallPending := True;
    Exit;
  end;

  lActiveForm := Screen.ActiveCustomForm;
  if lActiveForm <> nil then
  begin
    BeginInstall;
    try
      DoInstallFormWithRegistry(lActiveForm, fApplicationRegistry);
      InstallPendingActiveForms;
    finally
      EndInstall;
    end;
  end;
end;

procedure TAccessibilityManagerState.ActionMenuFocusChanged(aHwnd: HWND; aObjectId: Integer; aChildId: Integer);
var
  lActionBar: TCustomActionBar;
  lActionControl: TCustomActionControl;
  lActionMenuHook: TAccessibilityActionMenuWindowHook;
  lAnnouncementText: string;
  lApi: IAccessibilityUiaApi;
  lControl: TWinControl;
  lForm: TCustomForm;
  lGeneration: UInt64;
  lMarker: TAccessibilityInstalledFormMarker;
  lRootControl: TWinControl;
  lRootHwnd: HWND;
begin
  if (not fAppInstalled) or fActionMenuWinEventDispatching or (aHwnd = 0) or
    (aObjectId <> Longint(OBJID_CLIENT)) or
    (aChildId <= 0) then
  begin
    Exit;
  end;

  lControl := FindControl(aHwnd);
  if not (lControl is TCustomActionBar) then
  begin
    Exit;
  end;

  lActionBar := TCustomActionBar(lControl);
  if csDestroying in lActionBar.ComponentState then
  begin
    Exit;
  end;
  // VCL checks the active Items or ContextItems collection in this lookup.
  lActionControl := lActionBar.ActionControls[Pred(aChildId)];
  if lActionControl = nil then
  begin
    Exit;
  end;

  lAnnouncementText := TAccessibilityEditProtection.ProtectText(lActionControl,
    TAccessibilityText.Clean(lActionControl.Caption),
    not TAccessibilityEditProtection.ProcessAllowsReadback and TAccessibilityEditProtection.IsMasked(lActionControl));
  if lAnnouncementText = '' then
  begin
    Exit;
  end;

  // This in-context callback makes the MSAA object available for VCL's
  // original positive-child focus event. The bridge resolves that child live.
  lGeneration := fActionMenuGeneration;
  fActionMenuWinEventDispatching := True;
  try
    lActionMenuHook := GetActionMenuHook(lActionBar);
    if not lActionMenuHook.PublishSelection(lAnnouncementText, lActionControl.Enabled) then
    begin
      Exit;
    end;

    lApi := fUiaApi;
    if not TAccessibilityProviderEvents.ClientsAreListening(lApi) or
      (lGeneration <> fActionMenuGeneration) or (FindControl(aHwnd) <> lActionBar) then
    begin
      Exit;
    end;

    lForm := GetParentForm(lActionBar);
    if lForm = nil then
    begin
      lRootHwnd := GetAncestor(aHwnd, GA_ROOTOWNER);
      lRootControl := FindControl(lRootHwnd);
      if lRootControl is TCustomForm then
      begin
        lForm := TCustomForm(lRootControl);
      end else if lRootControl <> nil then
      begin
        lForm := GetParentForm(lRootControl);
      end;
    end;

    if lForm = nil then
    begin
      Exit;
    end;

    lMarker := TAccessibilityInstalledFormMarker.FindOn(lForm);
    if (lMarker = nil) or (lMarker.fHook = nil) or (lMarker.fHook.fProvider = nil) then
    begin
      Exit;
    end;

    // Reuse the checked client state. Querying it again can retire this installation
    // after the generation check and before the notification is published.
    TAccessibilityProviderEvents.BeginEventBatchWithKnownClientState(True);
    try
      TAccessibilityProviderEvents.RaiseNotification(lMarker.fHook.fProvider.RawElementProvider,
        NotificationKind_Other, NotificationProcessing_MostRecent, lAnnouncementText, 'vcl-action-menu-selection',
        lApi); //PALOFF WARN53 intentional object-to-interface bridge
    finally
      TAccessibilityProviderEvents.EndEventBatch;
    end;
  finally
    fActionMenuWinEventDispatching := False;
  end;
end;

class procedure TAccessibilityManagerState.ApplicationIdle(aSender: TObject; var aDone: Boolean);
var
  i: Integer;
  lState: TAccessibilityManagerState;
  lTopIndex: Integer;
begin
  // A handler in the chain that forwards back here re-enters this method: continue the running dispatch one step
  // down. Any other nested entry, for example a handler that dispatches OnIdle again, finds the chain done.
  if gIdleForwarding then
  begin
    Inc(gIdleEntries);
    ForwardIdleBelow(aSender, aDone);
    Exit;
  end;

  // Per idle event: the chain from its top down, each handler at most once and only while every handler above it
  // forwarded, then one runtime sync. The same aDone passes through the handlers in call order, so the value the
  // last one leaves wins, as in a plain forwarding chain. The chain is unit-level storage that outlives the state,
  // so it is still served after an uninstall under a covering handler and after unit finalization.
  gIdleForwarding := True;
  try
    gIdleSnapshot.Count := gIdleHandlers.Count;
    for i := 0 to Pred(gIdleHandlers.Count) do
    begin
      gIdleSnapshot.Items[i] := gIdleHandlers.Items[i];
    end;
    gIdleSnapshotGeneration := gIdleGeneration;
    gIdleNext := Pred(gIdleSnapshot.Count);
    if not SameIdleEvent(Application.OnIdle, ApplicationIdle) then
    begin
      // Reached through a foreign top. If that top is itself in the chain, start below it, so it is not called twice.
      lTopIndex := IndexOfIdleHandler(Application.OnIdle);
      if lTopIndex >= 0 then
      begin
        gIdleNext := Pred(lTopIndex);
      end;
    end;
    gIdleEntries := 0;
    gIdleKeepFrom := 0;
    ForwardIdleBelow(aSender, aDone);
    // A handler that did not forward replaced the handlers below it, as it would in a plain VCL chain: drop them,
    // unless an install or uninstall changed the chain during this dispatch.
    if (gIdleKeepFrom > 0) and (gIdleSnapshotGeneration = gIdleGeneration) then
    begin
      KeepIdleHandlersFrom(gIdleKeepFrom);
    end;

    // Read the state after the callouts. A modal loop inside an install or uninstall callout can run idle
    // processing; its markers are in flux.
    if TryGetManagerState(lState) and lState.fIdleHookInstalled and
      (lState.fOperation = TManagerOperation.moNone) and not lState.fSynchronizingForms then
    begin
      // Protect the idle in the message loop where a list dispatch just returned. A deeper loop entered
      // by the dispatch can still reconcile on its own ordinary idle.
      if lState.fNativeListProtectedIdleDepth = gNativeListDispatchDepth + 1 then
      begin
        lState.fNativeListProtectedIdleDepth := 0;
        if lState.fMaintenanceDue = 0 then
        begin
          // A timer or posted message can reconcile before this idle. Allow for silent writes made since then.
          lState.ScheduleListMaintenance;
        end;
      end else begin
        // A protection token from a detached outer dispatch must not survive an ordinary idle.
        lState.fNativeListProtectedIdleDepth := 0;
        lState.CancelListMaintenance;
        lState.SynchronizeInstalledFormProperties;
      end;
    end;
  finally
    gIdleNext := -1;
    gIdleForwarding := False;
  end;
end;

class procedure TAccessibilityManagerState.ForwardIdleBelow(aSender: TObject; var aDone: Boolean);
var
  i: Integer;
  lEntries: Integer;
  lHandler: TIdleEvent;
begin
  i := gIdleNext;
  if (i < 0) or (i >= gIdleSnapshot.Count) then
  begin
    Exit;
  end;

  gIdleNext := i - 1;
  lHandler := gIdleSnapshot.Items[i];
  lEntries := gIdleEntries;
  if Assigned(lHandler) then
  begin
    lHandler(aSender, aDone);
  end;
  if gIdleEntries = lEntries then
  begin
    // It did not forward back into the framework handler: the handlers below it are not called, and are dropped
    // after this dispatch.
    if gIdleKeepFrom < i then
    begin
      gIdleKeepFrom := i;
    end;
    gIdleNext := -1;
  end;
end;

procedure TAccessibilityManagerState.CancelListMaintenance;
begin
  if fMaintenanceDue <> 0 then
  begin
    KillTimer(fMaintenanceWindow, cListSilentMaintenanceTimer); //PALOFF WARN44 queued messages are ignored after cancel
    fMaintenanceDue := 0;
    fMaintenancePosted := False;
  end;
end;

procedure TAccessibilityManagerState.ScheduleListMaintenance;
var
  lNow: UInt64;
begin
  lNow := GetTickCount64;
  if fMaintenanceDue = 0 then
  begin
    fMaintenanceDue := lNow + cListSilentMaintenanceDelayMs;
    if SetTimer(fMaintenanceWindow, cListSilentMaintenanceTimer, cListSilentMaintenanceDelayMs, nil) = 0 then
    begin
      // If User32 cannot allocate the timer, let the posted application message run at the next dispatch.
      fMaintenanceDue := lNow;
    end;
  end;
  if (lNow >= fMaintenanceDue) and not fMaintenancePosted then
  begin
    // WM_TIMER is low priority. An overdue native selection posts ordinary work even with continuous input.
    fMaintenancePosted := PostMessage(fMaintenanceWindow, cListSilentMaintenanceMessage, 0, 0);
  end;
end;

procedure TAccessibilityManagerState.ListMaintenanceWindowProc(var aMessage: TMessage);
begin
  if (aMessage.Msg <> cListSilentMaintenanceMessage) and (aMessage.Msg <> WM_TIMER) then
  begin
    aMessage.Result := DefWindowProc(fMaintenanceWindow, aMessage.Msg, aMessage.WParam, aMessage.LParam);
    Exit;
  end;
  aMessage.Result := 0;
  if aMessage.Msg = cListSilentMaintenanceMessage then
  begin
    fMaintenancePosted := False;
  end;
  if (fMaintenanceDue = 0) or not fIdleHookInstalled or
    (fOperation <> TManagerOperation.moNone) or gIdleForwarding or
    fSynchronizingForms then
  begin
    Exit;
  end;

  CancelListMaintenance;
  try
    SynchronizeInstalledFormProperties;
  except
    Application.HandleException(Self);
  end;
end;

procedure TAccessibilityManagerState.SynchronizeInstalledFormProperties;
var
  lDiscoveryForm: TCustomForm;
  lHook: TAccessibilityFormWindowHook;
  lHooks: TArray<TAccessibilityFormWindowHook>;
  lSingleHook: TAccessibilityFormWindowHook;
begin
  if fSynchronizingForms then
  begin
    Exit;
  end;

  lDiscoveryForm := ActiveFormWithoutScreenHook;
  if fIdleFormHooks.Count = 1 then
  begin
    lSingleHook := fIdleFormHooks[0];
    fSynchronizingForms := True;
    Inc(lSingleHook.fDispatchDepth);
    try
      if (lSingleHook.fForm <> nil) and not lSingleHook.fPassive then
      begin
        lSingleHook.SynchronizeRuntimeProperties;
      end;
      if (lDiscoveryForm <> nil) and fIdleHookInstalled and (fOperation = TManagerOperation.moNone) and
        (ActiveFormWithoutScreenHook = lDiscoveryForm) then
      begin
        TAccessibilityDiagnostics.RecordIdleProbe(aipFormMarker);
        if TAccessibilityInstalledFormMarker.FindOn(lDiscoveryForm) = nil then
        begin
          DiscoverActiveForm;
        end;
      end;
    finally
      Dec(lSingleHook.fDispatchDepth);
      if lSingleHook.fPassive then
      begin
        lSingleHook.ReleaseIfUnchained;
      end;
      fSynchronizingForms := False;
    end;
    Exit;
  end;

  lHooks := fIdleFormHooks.ToArray;
  fSynchronizingForms := True;
  for lHook in lHooks do
  begin
    Inc(lHook.fDispatchDepth);
  end;
  try
    // A provider event can uninstall or destroy forms. Keep this snapshot pinned until all callouts return.
    for lHook in lHooks do
    begin
      if (lHook.fForm <> nil) and not lHook.fPassive then
      begin
        lHook.SynchronizeRuntimeProperties;
      end;
    end;
    if (lDiscoveryForm <> nil) and fIdleHookInstalled and (fOperation = TManagerOperation.moNone) and
      (ActiveFormWithoutScreenHook = lDiscoveryForm) then
    begin
      TAccessibilityDiagnostics.RecordIdleProbe(aipFormMarker);
      if TAccessibilityInstalledFormMarker.FindOn(lDiscoveryForm) = nil then
      begin
        DiscoverActiveForm;
      end;
    end;
  finally
    for lHook in lHooks do
    begin
      Dec(lHook.fDispatchDepth);
      if lHook.fPassive then
      begin
        lHook.ReleaseIfUnchained;
      end;
    end;
    fSynchronizingForms := False;
  end;
end;

procedure TAccessibilityManagerState.EnsureApplicationRegistry(const aRegistry: IAccessibilityAdapterRegistry);
begin
  if fAppInstalled and not SameRegistry(fApplicationRegistry, aRegistry) then
  begin
    raise EInvalidOperation.Create('Call TAccessibilityManager.Uninstall before changing the app-wide adapter registry.');
  end;
end;

procedure TAccessibilityManagerState.EnsureFormRegistryAllowed(const aRegistry: IAccessibilityAdapterRegistry);
begin
  if fAppInstalled and not SameRegistry(fApplicationRegistry, aRegistry) then
  begin
    raise EInvalidOperation.Create('Pass the active app-wide adapter registry or call TAccessibilityManager.Uninstall first.');
  end;
end;

procedure TAccessibilityManagerState.EnsureInstalledFormsRegistry(const aRegistry: IAccessibilityAdapterRegistry);
var
  i: Integer;
  lMarker: TAccessibilityInstalledFormMarker;
begin
  for i := 0 to Pred(Screen.CustomFormCount) do
  begin
    lMarker := TAccessibilityInstalledFormMarker.FindOn(Screen.CustomForms[i]);
    if (lMarker <> nil) and not lMarker.RegistryMatches(aRegistry) then
    begin
      raise EInvalidOperation.Create('Call TAccessibilityManager.Uninstall before changing a form adapter registry.');
    end;
  end;
end;

function TAccessibilityManagerState.GetActionMenuHook(
  aActionBar: TCustomActionBar): TAccessibilityActionMenuWindowHook;
var
  lHook: TAccessibilityActionMenuWindowHook;
begin
  for lHook in fActionMenuHooks do
  begin
    if lHook.Matches(aActionBar) then
    begin
      Exit(lHook);
    end;
  end;

  Result := TAccessibilityActionMenuWindowHook.Create(aActionBar, fUiaApi, fActionMenuHooks);
  fActionMenuHooks.Add(Result);
end;

function TAccessibilityManagerState.HasMappedActionMenuProvider(aHwnd: HWND): Boolean;
var
  lHook: TAccessibilityActionMenuWindowHook;
begin
  for lHook in fActionMenuHooks do
  begin
    if (lHook.fHwnd = aHwnd) and lHook.fUiaProviderReturned then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

procedure TAccessibilityManagerState.HookScreen;
begin
  if fScreenHookInstalled then
  begin
    if SameNotifyEvent(Screen.OnActiveFormChange, ActiveFormChanged) then
    begin
      Exit;
    end;

    if SameNotifyEvent(Screen.OnActiveFormChange, gPreviousActiveFormChange) then
    begin
      gPreviousActiveFormChange := nil;
      fScreenHookInstalled := False;
    end else begin
      Exit;
    end;
  end;

  gPreviousActiveFormChange := Screen.OnActiveFormChange;
  Screen.OnActiveFormChange := ActiveFormChanged;
  fScreenHookInstalled := True;
end;

procedure TAccessibilityManagerState.HookApplicationIdle;
begin
  if fMaintenanceWindow = 0 then
  begin
    fMaintenanceWindow := AllocateHWnd(ListMaintenanceWindowProc);
  end;
  if fIdleHookInstalled and SameIdleEvent(Application.OnIdle, ApplicationIdle) then
  begin
    Exit;
  end;

  // Not hooked yet, or the application cleared OnIdle: nothing is below the framework's handler.
  if (not fIdleHookInstalled) or (not Assigned(Application.OnIdle)) then
  begin
    TruncateIdleHandlers(0);
  end;
  // The current handler goes on top of the chain: the predecessor on a first hook, or a foreign handler that covers
  // the framework's, forwarding or not. The framework retakes the top above it, so runtime sync keeps running under
  // a handler that does not forward. Such a handler still drops everything below it (see ApplicationIdle).
  if Assigned(Application.OnIdle) and not SameIdleEvent(Application.OnIdle, ApplicationIdle) then
  begin
    PushIdleHandler(Application.OnIdle);
  end;
  Application.OnIdle := ApplicationIdle;
  fIdleHookInstalled := True;
end;

procedure TAccessibilityManagerState.HookActionMenuWinEvents;
begin
  if fActionMenuWinEventHook <> 0 then
  begin
    Exit;
  end;

  fActionMenuWinEventHook := SetWinEventHook(EVENT_OBJECT_FOCUS, EVENT_OBJECT_FOCUS,
    FindHInstance(@AccessibilityActionMenuWinEventProc),
    AccessibilityActionMenuWinEventProc, GetCurrentProcessId, GetCurrentThreadId, WINEVENT_INCONTEXT);
  if fActionMenuWinEventHook = 0 then
  begin
    RaiseLastOSError;
  end;
end;

procedure TAccessibilityManagerState.InstallHintController(aApplication: TApplication; aAppWide: Boolean);
begin
  if fHintController <> nil then
  begin
    if (not aAppWide) or fHintControllerAppWide then
    begin
      Exit;
    end;

    ReleaseHintController;
  end;

  fHintController := TAccessibilityHintController.Create(aApplication, nil, fUiaApi);
  fHintControllerAppWide := aAppWide;
end;

function TAccessibilityManagerState.InstalledFormCount: Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to Pred(Screen.CustomFormCount) do
  begin
    if TAccessibilityInstalledFormMarker.FindOn(Screen.CustomForms[i]) <> nil then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TAccessibilityManagerState.BeginInstall;
begin
  // Raise before any state changes and before the caller's try block, so the rejected call leaves the running
  // operation untouched.
  if fOperation <> TManagerOperation.moNone then
  begin
    raise EInvalidOperation.Create(cInstallDuringOperationMessage);
  end;
  fOperation := TManagerOperation.moInstall;
end;

procedure TAccessibilityManagerState.EndInstall;
begin
  fOperation := TManagerOperation.moNone;
  // A pending activation is only served after a body that succeeded; after a failure it is dropped.
  fActiveFormInstallPending := False;
  if fUninstallDeferred or fReleaseWhenOperationEnds then
  begin
    fUninstallDeferred := False;
    // This runs in the install's finally block: if the install body raised and this uninstall raises too, the
    // uninstall's exception replaces the install's. When finalization released the state during the install, this
    // Uninstall frees Self, so nothing may follow it.
    Uninstall;
  end;
end;

procedure TAccessibilityManagerState.InstallPendingActiveForms;
var
  lActiveForm: TCustomForm;
  lRounds: Integer;
begin
  // Runs at the end of a successful install body, still inside the install section. Each install can activate
  // another form from its callouts, so the rounds are bounded.
  lRounds := 0;
  while fAppInstalled and (not fUninstallDeferred) and (lRounds < cMaxPendingActiveFormInstalls) do
  begin
    if fActiveFormInstallPending then
    begin
      lActiveForm := Screen.ActiveCustomForm;
    end else begin
      // A non-forwarding replacement cannot set the pending flag. Check the current form at the same boundary.
      lActiveForm := ActiveFormWithoutScreenHook;
      if (lActiveForm = nil) or (TAccessibilityInstalledFormMarker.FindOn(lActiveForm) <> nil) then
      begin
        Exit;
      end;
    end;
    fActiveFormInstallPending := False;
    Inc(lRounds);
    if lActiveForm <> nil then
    begin
      DoInstallFormWithRegistry(lActiveForm, fApplicationRegistry);
    end;
  end;
end;

procedure TAccessibilityManagerState.InstallApplication(aApplication: TApplication);
begin
  BeginInstall;
  try
    DoInstallApplication(aApplication, nil);
    InstallPendingActiveForms;
  finally
    EndInstall;
  end;
end;

procedure TAccessibilityManagerState.InstallApplication(aApplication: TApplication;
  const aRegistry: IAccessibilityAdapterRegistry);
begin
  BeginInstall;
  try
    DoInstallApplication(aApplication, aRegistry);
    InstallPendingActiveForms;
  finally
    EndInstall;
  end;
end;

procedure TAccessibilityManagerState.InstallApplication(aApplication: TApplication;
  const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar);
begin
  BeginInstall;
  try
    DoInstallApplicationWithRegistrars(aApplication, aAdditionalAdapters);
    InstallPendingActiveForms;
  finally
    EndInstall;
  end;
end;

procedure TAccessibilityManagerState.InstallForm(aForm: TCustomForm);
begin
  BeginInstall;
  try
    DoInstallFormWithRegistry(aForm, nil);
    InstallPendingActiveForms;
  finally
    EndInstall;
  end;
end;

procedure TAccessibilityManagerState.InstallForm(aForm: TCustomForm;
  const aRegistry: IAccessibilityAdapterRegistry);
begin
  BeginInstall;
  try
    DoInstallFormWithRegistry(aForm, aRegistry);
    InstallPendingActiveForms;
  finally
    EndInstall;
  end;
end;

procedure TAccessibilityManagerState.InstallForm(aForm: TCustomForm;
  const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar);
begin
  BeginInstall;
  try
    DoInstallFormWithRegistrars(aForm, aAdditionalAdapters);
    InstallPendingActiveForms;
  finally
    EndInstall;
  end;
end;

procedure TAccessibilityManagerState.DoInstallApplication(aApplication: TApplication;
  const aRegistry: IAccessibilityAdapterRegistry);
begin
  if aApplication = nil then
  begin
    raise EArgumentException.Create('Application must not be nil.');
  end;

  EnsureApplicationRegistry(aRegistry);
  EnsureInstalledFormsRegistry(aRegistry);

  if not fAppInstalled then
  begin
    HookActionMenuWinEvents;
    fApplicationRegistry := aRegistry;
    fAppInstalled := True;
    HookScreen;
    // App-wide discovery needs idle even when there are no forms to install yet.
    HookApplicationIdle;
  end;

  InstallHintController(aApplication, True);
  ScanCurrentForms;
end;

procedure TAccessibilityManagerState.DoInstallApplicationWithRegistrars(aApplication: TApplication;
  const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar);
var
  lRegistry: IAccessibilityAdapterRegistry;
begin
  if fAppInstalled then
  begin
    if not fApplicationUsesAdapterRegistrars or
      not SameAdapterRegistrars(fApplicationAdapterRegistrars, aAdditionalAdapters) then
    begin
      raise EInvalidOperation.Create('Call TAccessibilityManager.Uninstall before changing app-wide adapter registrars.');
    end;
    lRegistry := fApplicationRegistry;
  end else begin
    lRegistry := CreateDefaultRegistryWithAdapters(aAdditionalAdapters);
    fApplicationAdapterRegistrars := CopyAdapterRegistrars(aAdditionalAdapters);
    fApplicationUsesAdapterRegistrars := True;
  end;

  DoInstallApplication(aApplication, lRegistry);
end;

procedure TAccessibilityManagerState.DoInstallFormWithRegistrars(aForm: TCustomForm;
  const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar);
var
  lMarker: TAccessibilityInstalledFormMarker;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  if fAppInstalled then
  begin
    if not fApplicationUsesAdapterRegistrars or
      not SameAdapterRegistrars(fApplicationAdapterRegistrars, aAdditionalAdapters) then
    begin
      raise EInvalidOperation.Create('Pass the active app-wide adapter registrars or call TAccessibilityManager.Uninstall first.');
    end;
    DoInstallFormWithRegistry(aForm, fApplicationRegistry);
    Exit;
  end;

  lMarker := TAccessibilityInstalledFormMarker.FindOn(aForm);
  if lMarker <> nil then
  begin
    if not lMarker.AdapterRegistrarsMatch(aAdditionalAdapters) then
    begin
      raise EInvalidOperation.Create('Call TAccessibilityManager.Uninstall before changing form adapter registrars.');
    end;
    DoInstallFormWithRegistry(aForm, lMarker.Registry);
    Exit;
  end;

  lRegistry := CreateDefaultRegistryWithAdapters(aAdditionalAdapters);
  DoInstallFormWithRegistry(aForm, lRegistry);
  lMarker := TAccessibilityInstalledFormMarker.FindOn(aForm);
  if lMarker <> nil then
  begin
    lMarker.RememberAdapterRegistrars(aAdditionalAdapters);
  end;
end;

procedure TAccessibilityManagerState.DoInstallFormWithRegistry(aForm: TCustomForm;
  const aRegistry: IAccessibilityAdapterRegistry);
var
  lMarker: TAccessibilityInstalledFormMarker;
begin
  if aForm = nil then
  begin
    raise EArgumentException.Create('Form must not be nil.');
  end;

  if not ShouldInstallForm(aForm) then
  begin
    Exit;
  end;

  EnsureFormRegistryAllowed(aRegistry);

  if fHintController = nil then
  begin
    InstallHintController(nil, False);
  end;

  lMarker := TAccessibilityInstalledFormMarker.FindOn(aForm);
  if lMarker <> nil then
  begin
    if not lMarker.RegistryMatches(aRegistry) then
    begin
      raise EInvalidOperation.Create('Call TAccessibilityManager.Uninstall before changing a form adapter registry.');
    end;

    if fHintController <> nil then
    begin
      fHintController.ObserveForm(aForm);
    end;
    Exit;
  end;

  lMarker := TAccessibilityInstalledFormMarker.Create(aForm);
  try
    if fFormInstaller <> nil then
    begin
      fFormInstaller.InstallForm(aForm);
      lMarker.RememberRegistry(aRegistry);
    end else begin
      lMarker.InstallProvider(aForm, aRegistry, fUiaApi);
      fIdleFormHooks.Add(lMarker.fHook);
    end;
  except
    lMarker.Free;
    raise;
  end;

  if fHintController <> nil then
  begin
    fHintController.ObserveForm(aForm);
  end;
  HookApplicationIdle;
end;

procedure TAccessibilityManagerState.RemoveInstalledMarkers;
const
  // A nested install can add at most one marker per form; two such rounds cover every one-shot reinstall.
  cNestedInstallRounds = 2;
var
  i: Integer;
  lMarker: TAccessibilityInstalledFormMarker;
  lReleaseBudget: Integer;
  lReleased: Boolean;
begin
  // A marker's callouts can destroy, add or reorder forms. Re-read the live form list after every release and
  // repeat until a whole pass releases nothing. The bound (the markers present now plus two re-installs of every
  // form) is defence only: the operation gate rejects installs while this runs, so no current path or test reaches it.
  lReleaseBudget := InstalledFormCount + (cNestedInstallRounds * Screen.CustomFormCount);
  repeat
    lReleased := False;
    i := Pred(Screen.CustomFormCount);
    while (i >= 0) and (lReleaseBudget > 0) do
    begin
      lMarker := nil;
      if i < Screen.CustomFormCount then
      begin
        lMarker := TAccessibilityInstalledFormMarker.FindOn(Screen.CustomForms[i]);
      end;

      if lMarker <> nil then
      begin
        Dec(lReleaseBudget);
        lMarker.Free;
        lReleased := True;
      end else begin
        Dec(i);
      end;
    end;
  until (not lReleased) or (lReleaseBudget <= 0);
end;

procedure TAccessibilityManagerState.ReleaseActionMenuHooks;
var
  lHook: TAccessibilityActionMenuWindowHook;
begin
  while fActionMenuHooks.Count > 0 do
  begin
    lHook := fActionMenuHooks.ExtractAt(Pred(fActionMenuHooks.Count));
    lHook.Passivate;
  end;
end;

procedure TAccessibilityManagerState.ReleaseHintController;
var
  lController: TAccessibilityHintController;
begin
  lController := fHintController;
  if lController = nil then
  begin
    Exit;
  end;

  // Clear the state before the controller can call out, so a nested uninstall cannot release it a second time.
  fHintController := nil;
  fHintControllerAppWide := False;
  if not lController.Passivate then
  begin
    lController.Free;
  end;
end;

procedure TAccessibilityManagerState.RestoreScreenHook;
begin
  if not fScreenHookInstalled then
  begin
    Exit;
  end;

  if SameNotifyEvent(Screen.OnActiveFormChange, ActiveFormChanged) then
  begin
    Screen.OnActiveFormChange := gPreviousActiveFormChange;
    gPreviousActiveFormChange := nil;
    fScreenHookInstalled := False;
  end else if SameNotifyEvent(Screen.OnActiveFormChange, gPreviousActiveFormChange) then
  begin
    gPreviousActiveFormChange := nil;
    fScreenHookInstalled := False;
  end;
end;

procedure TAccessibilityManagerState.RestoreApplicationIdleHook;
var
  lIndex: Integer;
  lTop: TIdleEvent;
begin
  if not fIdleHookInstalled then
  begin
    Exit;
  end;

  if SameIdleEvent(Application.OnIdle, ApplicationIdle) then
  begin
    // Hand the top back to the newest handler of the chain: the predecessor, or the latest handler that covered the
    // framework's. If it forwards, it reaches the class handler, which serves the rest of the chain as a passive
    // forwarder.
    lTop := nil;
    if gIdleHandlers.Count > 0 then
    begin
      lTop := gIdleHandlers.Items[Pred(gIdleHandlers.Count)];
      TruncateIdleHandlers(Pred(gIdleHandlers.Count));
    end;
    Application.OnIdle := lTop;
  end else begin
    // A foreign handler is on top and the framework's handler stays reachable only through it. If the application
    // put back a handler of the chain itself, the class handler can only be reached below that handler.
    lIndex := IndexOfIdleHandler(Application.OnIdle);
    if lIndex >= 0 then
    begin
      TruncateIdleHandlers(lIndex);
    end;
  end;
  if gIdleHandlers.Count = 0 then
  begin
    fIdleHookInstalled := False;
  end;
end;

procedure TAccessibilityManagerState.RestoreActionMenuWinEventHook;
var
  lHook: THandle;
begin
  lHook := fActionMenuWinEventHook;
  fActionMenuWinEventHook := 0;
  if lHook <> 0 then
  begin
    UnhookWinEvent(lHook); //PALOFF WARN44 teardown result is non-actionable
  end;
end;

procedure TAccessibilityManagerState.ScanCurrentForms;
var
  i: Integer;
  lForm: TCustomForm;
  lInstalled: Boolean;
  lPassCount: Integer;
  lPasses: Integer;
begin
  // An install callout can create, destroy, activate or reorder forms (VCL moves an activated form to index 0),
  // so a single forward walk can skip a form. Each pass walks only the forms present when it started (VCL
  // appends new forms), re-checking every index against the live count, so a callout that creates a form on
  // every call cannot extend a pass. Passes repeat until one installs no new marker, at most cMaxScanPasses;
  // forms created during the last pass stay uninstalled until they become active. Once an Uninstall is
  // deferred, the forms not yet installed would only be removed again.
  lPasses := 0;
  repeat
    Inc(lPasses);
    lInstalled := False;
    lPassCount := Screen.FormCount;
    i := 0;
    while (i < lPassCount) and (i < Screen.FormCount) and not fUninstallDeferred do
    begin
      lForm := Screen.Forms[i];
      if ShouldInstallForm(lForm) then
      begin
        if TAccessibilityInstalledFormMarker.FindOn(lForm) = nil then
        begin
          DoInstallFormWithRegistry(lForm, fApplicationRegistry);
          lInstalled := lInstalled or (TAccessibilityInstalledFormMarker.FindOn(lForm) <> nil);
        end else if lPasses = 1 then
        begin
          // An installed form still needs the app-wide hint controller to observe it.
          DoInstallFormWithRegistry(lForm, fApplicationRegistry);
        end;
      end;
      Inc(i);
    end;
  until (not lInstalled) or fUninstallDeferred or (lPasses >= cMaxScanPasses);
end;

procedure TAccessibilityManagerState.SetFormInstaller(const aInstaller: IAccessibilityFormInstaller);
begin
  fFormInstaller := aInstaller;
end;

procedure TAccessibilityManagerState.SetUiaApi(const aApi: IAccessibilityUiaApi);
begin
  fUiaApi := aApi;
end;

procedure TAccessibilityManagerState.Uninstall;
begin
  // Uninstall is cleanup and never raises because of reentry. Inside an uninstall the outer call finishes the job;
  // inside an install it runs as soon as the outermost install body ends.
  case fOperation of
    TManagerOperation.moUninstall:
      Exit;
    TManagerOperation.moInstall:
      begin
        fUninstallDeferred := True;
        Exit;
      end;
  end;

  fOperation := TManagerOperation.moUninstall;
  try
    TAccessibilityVclInvokeDispatch.RunUninstall(DoUninstall);
  finally
    fOperation := TManagerOperation.moNone;
    if fReleaseWhenOperationEnds then
    begin
      // Unit finalization released the state while this operation was in flight; the teardown above was its last
      // use. Nothing on this frame or its callers touches Self after this.
      Free; //FI:W515 - Safe: finalization released the state and this outermost operation frame was its last user.
    end;
  end;
end;

procedure TAccessibilityManagerState.DoUninstall;
begin
  fHostedGridRecreation.Clear;
  Inc(fActionMenuGeneration);
  CancelListMaintenance;
  fNativeListProtectedIdleDepth := 0;
  fAppInstalled := False;
  RestoreActionMenuWinEventHook;
  ReleaseActionMenuHooks;
  fApplicationAdapterRegistrars := nil;
  fApplicationRegistry := nil;
  fApplicationUsesAdapterRegistrars := False;
  RestoreApplicationIdleHook;
  ReleaseHintController;
  RemoveInstalledMarkers;
  RestoreScreenHook;
end;

class procedure TAccessibilityManager.Install(aApplication: TApplication);
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.InstallApplication(aApplication);
  end;
end;

class procedure TAccessibilityManager.Install(aApplication: TApplication;
  const aRegistry: IAccessibilityAdapterRegistry);
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.InstallApplication(aApplication, aRegistry);
  end;
end;

class procedure TAccessibilityManager.Install(aApplication: TApplication;
  const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar);
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.InstallApplication(aApplication, aAdditionalAdapters);
  end;
end;

class procedure TAccessibilityManager.Install(aForm: TCustomForm);
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.InstallForm(aForm);
  end;
end;

class procedure TAccessibilityManager.Install(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry);
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.InstallForm(aForm, aRegistry);
  end;
end;

class procedure TAccessibilityManager.Install(aForm: TCustomForm;
  const aAdditionalAdapters: array of TAccessibilityAdapterRegistrar);
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.InstallForm(aForm, aAdditionalAdapters);
  end;
end;

class function TAccessibilityManager.NativeLabelNames: Boolean;
begin
  Result := gNativeLabelNames;
end;

class procedure TAccessibilityManager.Run(aApplication: TApplication);
begin
  try
    Install(aApplication);
    aApplication.Run;
  finally
    Uninstall;
  end;
end;

class procedure TAccessibilityManager.SetNativeLabelNames(aEnabled: Boolean);
begin
  if not gManagerFinalized then
  begin
    gNativeLabelNames := aEnabled;
  end;
end;

class procedure TAccessibilityManager.ShowBalloonHint(aControl: TControl; aHint: TCustomHint);
var
  lState: TAccessibilityManagerState;
begin
  if (aControl = nil) or (aHint = nil) then
  begin
    Exit;
  end;
  if TryGetManagerState(lState) and (lState.fHintController <> nil) then
  begin
    lState.fHintController.ShowBalloonHint(aControl, aHint);
  end else begin
    aHint.ShowHint(aControl);
  end;
end;

function HasAnnouncementText(const aText: string): Boolean;
const
  cMaxAnnouncementLength = 4096;
var
  lChar: Char;
begin
  Result := False;
  if Length(aText) > cMaxAnnouncementLength then
  begin
    Exit;
  end;
  for lChar in aText do
  begin
    if (lChar <> #0) and not lChar.IsWhiteSpace then
    begin
      Exit(True);
    end;
  end;
end;

class function TAccessibilityManager.TryAnnounce(aForm: TCustomForm; const aText: string): Boolean;
begin
  Result := TryAnnounce(aForm, aText, apNormal);
end;

class function TAccessibilityManager.TryAnnounce(aForm: TCustomForm; const aText: string;
  aPriority: TAccessibilityAnnouncementPriority; const aActivityId: string): Boolean;
var
  lHook: TAccessibilityFormWindowHook;
  lMarker: TAccessibilityInstalledFormMarker;
begin
  Result := False;
  if GetCurrentThreadId <> MainThreadID then
  begin
    Exit;
  end;

  try
    if (TAccessibilityScanner.AllocatedControlHandle(aForm) = 0) or not HasAnnouncementText(aText) then
    begin
      Exit;
    end;
    lMarker := TAccessibilityInstalledFormMarker.FindOn(aForm);
    if (lMarker = nil) or (lMarker.fHook = nil) or not lMarker.fHook.RuntimeSyncActive then
    begin
      Exit;
    end;

    lHook := lMarker.fHook;
    Inc(lHook.fDispatchDepth);
    try
      Result := lHook.PublishAnnouncement(aText, aActivityId, aPriority);
    finally
      Dec(lHook.fDispatchDepth);
      lHook.ReleaseIfUnchained;
    end;
  except
    TAccessibilityDiagnostics.LogBoundaryException('Programmatic announcement length ' + IntToStr(Length(aText)),
      ExceptObject, True);
    Result := False;
  end;
end;

class procedure TAccessibilityManager.Uninstall;
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.Uninstall;
  end;
end;

class function TAccessibilityManagerInternals.ApplicationInstalled: Boolean;
var
  lState: TAccessibilityManagerState;
begin
  Result := TryGetManagerState(lState) and lState.fAppInstalled;
end;

class procedure TAccessibilityManagerInternals.DispatchActionMenuFocus(aHwnd: HWND; aChildId: Integer);
begin
  AccessibilityActionMenuWinEventProc(0, EVENT_OBJECT_FOCUS, aHwnd, Longint(OBJID_CLIENT), aChildId, 0, 0);
end;

class function TAccessibilityManagerInternals.GridDescriptionReadsSuppressed: Boolean;
var
  lState: TAccessibilityManagerState;
begin
  // UIA and WinEvent publication can synchronously cause a client Name read.
  Result := gIdleForwarding or (gNativeListDispatchDepth > 0) or
    (TryGetManagerState(lState) and lState.fSynchronizingForms);
end;

class function TAccessibilityManagerInternals.InstalledFormCount: Integer;
var
  lState: TAccessibilityManagerState;
begin
  if not TryGetManagerState(lState) then
  begin
    Exit(0);
  end;
  Result := lState.InstalledFormCount;
end;

class function TAccessibilityManagerInternals.ListMaintenanceWindow: HWND;
var
  lState: TAccessibilityManagerState;
begin
  Result := 0;
  if TryGetManagerState(lState) then
  begin
    Result := lState.fMaintenanceWindow;
  end;
end;

class procedure TAccessibilityManagerInternals.NotifyCheckListStateChanged(aList: TWinControl; aIndex: Integer;
  aBeforeOrd, aAfterOrd: Integer);
var
  lFormHook: TAccessibilityFormWindowHook;
  lHook: TAccessibilityControlWindowHook;
  lMarker: TAccessibilityInstalledFormMarker;
begin
  if (aList = nil) or not (aList is TCustomCheckListBox) or not aList.HandleAllocated or (aBeforeOrd = aAfterOrd) or
    (aIndex < 0) then
  begin
    Exit;
  end;

  lMarker := TAccessibilityInstalledFormMarker.FindOn(GetParentForm(aList));
  if (lMarker = nil) or (lMarker.fHook = nil) then
  begin
    Exit;
  end;

  lFormHook := lMarker.fHook;
  if lFormHook.fChildHooksByControl.TryGetValue(Pointer(aList), lHook) and (lHook <> nil) then
  begin
    lHook.NotifyCheckListItemStateChange(aIndex, TCheckBoxState(aBeforeOrd), TCheckBoxState(aAfterOrd));
  end;
end;

class procedure TAccessibilityManagerInternals.NotifyDrawGridDescriptionChanged(aGrid: TWinControl);
var
  lFormHook: TAccessibilityFormWindowHook;
  lHook: TAccessibilityControlWindowHook;
  lMarker: TAccessibilityInstalledFormMarker;
begin
  lMarker := TAccessibilityInstalledFormMarker.FindOn(GetParentForm(aGrid));
  if (lMarker = nil) or (lMarker.fHook = nil) then
  begin
    Exit;
  end;
  lFormHook := lMarker.fHook;
  if not lFormHook.RuntimeSyncActive or (lFormHook.fObservedScan = nil) then
  begin
    Exit;
  end;

  // A window omitted by the scanner can still have a form-root forwarding hook.
  if lFormHook.fChildHooksByControl.TryGetValue(Pointer(aGrid), lHook) and (lHook <> nil) and
    (lHook.fProvider = lFormHook.fProvider.RawElementProvider) then
  begin
    lFormHook.fChildHooks.Remove(lHook);
    lFormHook.fChildHooksByControl.Remove(lHook.fControlKey);
    if not lHook.Passivate then
    begin
      lHook.Free;
    end;
  end;
  lFormHook.fObservedScan.Refresh;
  lFormHook.ReconcileRuntimeHierarchy(True); //PALOFF WARN44 explicit refresh has no caller result
end;

class procedure TAccessibilityManagerInternals.NotifyGridHeadersChanged(aGrid: TWinControl);
var
  lFormHook: TAccessibilityFormWindowHook;
  lHook: TAccessibilityControlWindowHook;
  lMarker: TAccessibilityInstalledFormMarker;
  lNode: IAccessibilityProviderNodeInternal;
  lProvider: IRawElementProviderSimple;
begin
  lMarker := TAccessibilityInstalledFormMarker.FindOn(GetParentForm(aGrid));
  if lMarker = nil then
  begin
    Exit;
  end;

  lFormHook := lMarker.fHook;
  if (lFormHook = nil) or not lFormHook.fChildHooksByControl.TryGetValue(Pointer(aGrid), lHook) or
    (lHook = nil) or lHook.fPassive or (lHook.fControl <> aGrid) then
  begin
    Exit;
  end;

  lProvider := lHook.fProvider;
  if Supports(lProvider, IAccessibilityProviderNodeInternal, lNode) and
    (lNode.ProviderObject is TAccessibilityGridTableProvider) then
  begin
    TAccessibilityProviderEvents.RaiseStructureChanged(lProvider,
      StructureChangeType_ChildrenInvalidated, [], lHook.fApi); //PALOFF WARN44 event result is non-actionable
  end;
end;

class function TAccessibilityManagerInternals.ReadHintController: TComponent;
var
  lState: TAccessibilityManagerState;
begin
  if not TryGetManagerState(lState) then
  begin
    Exit(nil);
  end;
  Result := lState.fHintController;
end;

class procedure TAccessibilityManagerInternals.ReadInstalledWindowHooks(aForm: TCustomForm; aChild: TComponent;
  out aFormHook, aChildHook: TComponent);
var
  lChildHook: TAccessibilityControlWindowHook;
  lFormHook: TAccessibilityFormWindowHook;
  lMarker: TAccessibilityInstalledFormMarker;
begin
  aFormHook := nil;
  aChildHook := nil;
  lMarker := TAccessibilityInstalledFormMarker.FindOn(aForm);
  if lMarker = nil then
  begin
    Exit;
  end;

  lFormHook := lMarker.fHook;
  aFormHook := lFormHook;
  if (lFormHook = nil) or (aChild = nil) then
  begin
    Exit;
  end;

  for lChildHook in lFormHook.fChildHooks do
  begin
    if lChildHook.fControl = aChild then
    begin
      aChildHook := lChildHook;
      Exit;
    end;
  end;
end;

procedure ReleaseRetainedManagerWindowHooks;
begin
  TAccessibilityControlWindowHook.ReleaseRetainedHooks;
  TAccessibilityFormWindowHook.ReleaseRetainedHooks;
end;

class procedure TAccessibilityManagerInternals.ReleaseRetainedWindowHooks;
begin
  ReleaseRetainedManagerWindowHooks;
  TAccessibilityHintControllerInternals.ReleaseRetainedControlHooks;
  TAccessibilityScanner.ReleaseRetainedControlHooks;
end;

class procedure TAccessibilityManagerInternals.ResetProcessCaches;
begin
  // Test hook: drop storage the manager keeps after its last entry is gone (empty retained hook lists, the idle
  // hosted-grid pending map, spare list capacity), so a test leaves the manager as it found it. The storage is created
  // again on demand; production code never calls this.
  gDefaultVclRegistry := nil;
  if (gInstalledFormMarkers <> nil) and (gInstalledFormMarkers.Count = 0) then
  begin
    FreeAndNil(gInstalledFormMarkers);
  end;
  if (gRetainedControlHooks <> nil) and (gRetainedControlHooks.Count = 0) then
  begin
    FreeAndNil(gRetainedControlHooks);
  end;
  if (gRetainedFormHooks <> nil) and (gRetainedFormHooks.Count = 0) then
  begin
    FreeAndNil(gRetainedFormHooks);
  end;
  if gManagerState = nil then
  begin
    Exit;
  end;

  gManagerState.fHostedGridRecreation.ReleaseIdleStorage;
  if gManagerState.fIdleFormHooks <> nil then
  begin
    gManagerState.fIdleFormHooks.TrimExcess;
  end;
  if gManagerState.fActionMenuHooks <> nil then
  begin
    gManagerState.fActionMenuHooks.TrimExcess;
  end;
end;

class procedure TAccessibilityManagerInternals.SetActionMenuMsaaMarshal(const aMarshal: TActionMenuMsaaMarshal);
begin
  gActionMenuMsaaMarshal := aMarshal;
end;

class procedure TAccessibilityManagerInternals.SetFormInstaller(const aInstaller: IAccessibilityFormInstaller);
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.SetFormInstaller(aInstaller);
  end;
end;

class procedure TAccessibilityManagerInternals.SetNativeNameAnnotator(
  const aAnnotator: IAccessibilityNativeNameAnnotator);
begin
  gNativeNameAnnotator := aAnnotator;
end;

class procedure TAccessibilityManagerInternals.SetNativeCheckListStateAnnotator(
  const aAnnotator: IAccessibilityNativeCheckListStateAnnotator);
begin
  gNativeCheckListStateAnnotator := aAnnotator;
end;

class procedure TAccessibilityManagerInternals.SetUiaApi(const aApi: IAccessibilityUiaApi);
var
  lState: TAccessibilityManagerState;
begin
  if TryGetManagerState(lState) then
  begin
    lState.SetUiaApi(aApi);
  end;
end;

class procedure TAccessibilityManagerInternals.SetWinEventSink(const aSink: IAccessibilityWinEventSink);
begin
  gWinEventSink := aSink;
end;

class function TAccessibilityManagerInternals.TryGetInstalledFormProvider(aForm: TCustomForm;
  out aProvider: IRawElementProviderSimple): Boolean;
var
  lMarker: TAccessibilityInstalledFormMarker;
begin
  aProvider := nil;
  lMarker := TAccessibilityInstalledFormMarker.FindOn(aForm);
  Result := (lMarker <> nil) and (lMarker.fHook <> nil) and (lMarker.fHook.fProvider <> nil);
  if Result then
  begin
    aProvider := lMarker.fHook.fProvider.RawElementProvider; //PALOFF WARN53 intentional object-to-interface bridge
  end;
end;

procedure ReleaseManagerStateAtFinalization;
var
  lState: TAccessibilityManagerState;
begin
  // Clear the global first: public calls from the teardown's callouts then see no state and do nothing.
  lState := gManagerState;
  gManagerState := nil;
  if lState <> nil then
  begin
    lState.ReleaseAtFinalization;
  end;
end;

initialization
  gManagerState := TAccessibilityManagerState.Create;
  TAccessibilityEditProtection.RegisterInplaceEditorLoadedText(GridEditorLoadedTextState);

finalization
  TAccessibilityEditProtection.RegisterInplaceEditorLoadedText(nil);
  gManagerFinalized := True;
  try
    TAccessibilityVclInvokeDispatch.FinalizeDispatch;
  finally
    ReleaseManagerStateAtFinalization;
    ReleaseRetainedManagerWindowHooks;
    gDefaultVclRegistry := nil;
    FreeAndNil(gInstalledFormMarkers);
    FreeAndNil(gRetainedControlHooks);
    FreeAndNil(gRetainedFormHooks);
  end;

end.
