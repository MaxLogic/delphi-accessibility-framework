unit MaxLogic.Accessibility.VclAdapters;

interface

uses
  System.Classes, System.Types,
  Winapi.ActiveX, Winapi.Windows,
  Vcl.Controls, Vcl.Forms, Vcl.Grids,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.UIAutomationCore;

type
  IAccessibilityVclProviderAdapter = interface
    ['{D5B0E9EE-408D-426B-9FF8-7E3A2BB90057}']
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  IAccessibilityVclControlProviderInfo = interface
    ['{2A10CDB2-64DC-4553-A53C-A9F6345E6F74}']
    function Control: TControl;
  end;

  IAccessibilityVclProviderLookup = interface
    ['{BE71B85E-441E-45EE-96F6-504148877F0A}']
    function TryFindProviderForControl(aControl: TControl; out aProvider: IRawElementProviderSimple): Boolean;
  end;

  IAccessibilityVclProviderRuntimeInternal = interface
    ['{3318F903-76F0-48B2-90CC-203037295357}']
    function ReconcileProviderHierarchy(const aTree: IAccessibilityScanTree): Boolean;
  end;

  IAccessibilityVclHoverGeometryPartition = interface
    ['{463E21F1-28E8-40F2-8686-3A098DFFC492}']
    function VclGeometryPartitionsHoverTargets: Boolean;
  end;

  IAccessibilityListBoxSelectionTracker = interface
    ['{2CDB3FE4-6203-47BC-ADDD-0E99641AC47D}']
    procedure SelectionMayHaveChanged;
    procedure StartSelectionTracking;
  end;

  IAccessibilityCheckListStatePublisher = interface
    ['{9BD451E9-9DCD-494D-9484-A355020128CC}']
    procedure PublishCheckStateChange(aIndex: Integer; aOldState, aNewState: ToggleState);
  end;

  TAccessibilityGridCellDescription = MaxLogic.Accessibility.Scanner.TAccessibilityGridCellDescription;

  IAccessibilityGridCellText = interface
    ['{6D3BC06A-BA79-40D7-9331-AB57DE7A53D0}']
    function HasMaskedCellValue: Boolean;
    function ReadCellText(aAllowMasked: Boolean): string;
  end;

  TAccessibilityGridCellProvider = class abstract(TAccessibilityProviderNode, IAccessibilityGridCellText,
    IValueProvider)
  protected
    function BoundaryMessageIsProtected: Boolean; override;
    function CellIsMasked: Boolean; virtual; abstract;
    function HasMaskedCellValue: Boolean; virtual;
    function ReadCellText(aAllowMasked: Boolean): string; virtual; abstract;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    function Get_IsReadOnly(out aRetVal: BOOL): HResult; stdcall;
    function Get_Value(out aRetVal: WideString): HResult; stdcall;
    function SetValue(aValue: PWideChar): HResult; stdcall;
    function TryGetValueText(out aValue: string): Boolean; override;
  end;

  TAccessibilityTmsGridCellMask = function(aGrid: TStringGrid; aCol, aRow: Integer): Boolean;
  TAccessibilityTmsGridStorageColumn = function(aGrid: TStringGrid; aDisplayCol: Integer): Integer;

  TAccessibilityGridText = record
    class function IsTmsGrid(aGrid: TStringGrid): Boolean; static;
    class function IsTmsInplaceEditor(aEditor: TInplaceEdit): Boolean; static;
    class function UsesTmsMaskPolicy(aGrid: TStringGrid): Boolean; static;
    // The storage column and current VCL row address the same text as TStringGrid.Cells.
    class function StorageColumn(aGrid: TStringGrid; aDisplayCol: Integer): Integer; static;
    class function CellIsMasked(aGrid: TStringGrid; aStoredCol, aRow: Integer): Boolean; static;
    class function ReadCellText(aGrid: TStringGrid; aStoredCol, aRow: Integer; aAllowMasked: Boolean): string; static;
    class function HintCellIsMasked(aGrid: TStringGrid; const aCursorPos: TPoint): Boolean; static;
    class procedure RegisterTmsMaskPolicy(aPolicy: TAccessibilityTmsGridCellMask;
      aStorageColumn: TAccessibilityTmsGridStorageColumn); static;
  end;

  TAccessibilityVclAdapters = record
  public
    class function ControlActionIsReachable(aControl: TControl): Boolean; static;
    class procedure ClearGridCellDescription(aGrid: TDrawGrid); static;
    class procedure ClearGridHeaders(aGrid: TStringGrid); static;
    class function CreateTmsInplaceEditorProvider(aEditor: TInplaceEdit; const aApi: IAccessibilityUiaApi):
      IRawElementProviderSimple; static;
    class function CreateDefaultRegistry: IAccessibilityAdapterRegistry; static;
    class procedure RegisterDefaultAdapters(const aRegistry: IAccessibilityAdapterRegistry); static;
    // Internal scanner predicate for an opted-in grid without a string-grid adapter.
    class function HasDrawGridCellDescription(aControl: TControl): Boolean; static;
    class procedure SetGridCellDescription(aGrid: TDrawGrid; aDescription: TAccessibilityGridCellDescription); static;
    class procedure SetGridHeaders(aGrid: TStringGrid; const aHeaderRows, aHeaderColumns: array of Integer); static;
    class function SetHostedGridFocus(aGrid: TWinControl): HResult; static;
    class function UsesStringGridProvider(const aProvider: IRawElementProviderSimple): Boolean; static;
    class function ShouldRetainGridChildren(aGrid: TWinControl): Boolean; static;
    class function WindowControlOwnsFocus(aControl: TWinControl): Boolean; static;
  end;

  // Shared by the built-in and opt-in TMS string-grid adapters.
  {$SCOPEDENUMS ON}
  TGridHeaderAxis = (ghaRow, ghaColumn);
  {$SCOPEDENUMS OFF}
  TGridHeaderAxes = set of TGridHeaderAxis;

  TAccessibilityGridTableProvider = class abstract(TAccessibilityHostedFragmentRoot, ITableProvider)
  private
    fHeaderGrid: TStringGrid;
    function ActiveHeaderIndex(aAxis: TGridHeaderAxis; aIndex: Integer): Integer;
    function HeaderAxesAt(aCol, aRow: Integer; const aHeaderRows, aHeaderColumns: TArray<Integer>): TGridHeaderAxes;
    function HasDeclaredHeaders: Boolean;
    function HasHeaderWindow: Boolean;
    function ReadHeaders(aAxis: TGridHeaderAxis; aFirst, aCount: Integer; out aRetVal: PSafeArray): HResult;
  protected
    constructor CreateDrawGridRoot(aGrid: TDrawGrid; aRuntimeId: Integer; const aApi: IAccessibilityUiaApi);
    constructor CreateTableRoot(aGrid: TStringGrid; aRuntimeId: Integer; const aApi: IAccessibilityUiaApi);
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function HeaderDisplayIndex(aAxis: TGridHeaderAxis; aIndex: Integer): Integer; virtual;
    function HeaderLogicalCell(aCol, aRow: Integer): TPoint; virtual;
    function HeaderRepresentative(aCol, aRow: Integer): TPoint; virtual;
    function HeaderProviderAt(aCol, aRow: Integer): IAccessibilityProviderNode; virtual; abstract;
  public
    function IsDeclaredHeaderCell(aCol, aRow: Integer): Boolean;
    function GetRowHeaders(out aRetVal: PSafeArray): HResult; stdcall;
    function GetColumnHeaders(out aRetVal: PSafeArray): HResult; stdcall;
    function Get_RowOrColumnMajor(out aRetVal: RowOrColumnMajor): HResult; stdcall;
  end;

  TAccessibilityGridTableItemProvider = class abstract(TAccessibilityGridCellProvider, ITableItemProvider,
    IAccessibilityOnDemandName)
  private
    fDescriptionGrid: TDrawGrid;
    fTableProvider: TAccessibilityGridTableProvider;
    function GetHeaderItems(aAxis: TGridHeaderAxis; out aRetVal: PSafeArray): HResult;
    function HasTableItem: Boolean;
  protected
    fCol: Integer;
    fRow: Integer;
    constructor CreateDrawGridItem(aTableProvider: TAccessibilityGridTableProvider; aGrid: TDrawGrid;
      aCol, aRow: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi);
    constructor CreateTableItem(aTableProvider: TAccessibilityGridTableProvider; aGrid: TStringGrid;
      aCol, aRow: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi);
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function CanReadCellDescription: Boolean; virtual;
    function CellDescriptionIsVisible: Boolean; virtual;
  public
    function TryGetOnDemandName(out aName: string): Boolean;
    function GetRowHeaderItems(out aRetVal: PSafeArray): HResult; stdcall;
    function GetColumnHeaderItems(out aRetVal: PSafeArray): HResult; stdcall;
  end;

  // Only the affected grids pause item publication during a multi-step selection.
  TAccessibilityGridSelectionEvents = record
    class function Pause(aGrid, aPeer: TWinControl): IInterface; overload; static;
    class function Pause(const aGrids: TArray<TWinControl>): IInterface; overload; static;
    class function IsPaused(aGrid: TWinControl): Boolean; static;
  end;

  // Internal lifecycle hooks for the accessibility manager.
  TAccessibilityVclInvokeDispatch = record
    class procedure RunUninstall(aUninstall: TThreadMethod); static;
    class procedure FinalizeDispatch; static;
  end;

  // Shared observation of layouts whose full comparison is expensive.
  TAccessibilityGridClock = function: UInt64;
  TAccessibilityGridPreparationWatch = class
  private
    fHandle: HWND;
    fChanged: Boolean;
    fRedrawDisabled: Boolean;
    fExpiresAt: UInt64;
    class function WindowMessage(aHandle: HWND; aMessage: UINT; aWParam: WPARAM;
      aLParam: LPARAM; aSubclass: UINT_PTR; aData: DWORD_PTR): LRESULT; static; stdcall;
    procedure Detach;
  public
    destructor Destroy; override;
    procedure Watch(aHandle: HWND);
    procedure Remember;
    function IsCurrent: Boolean;
    class function SetClockForTests(aClock: TAccessibilityGridClock): TAccessibilityGridClock; static;
  end;

  // Internal layout key shared by the VCL and TMS grid adapters.
  TAccessibilityGridViewport = record
  private type
    TAxis = record
      Extents: TArray<Integer>;
      FirstScrollable: Integer;
      FixedCount: Integer;
      GetExtent: TGetExtentsFunc;
      LastCandidate: Integer;
      function Capture(const aAxis: TGridAxisDrawInfo; aClientExtent: Integer): Boolean;
      function Matches: Boolean;
    end;
  private
    fBiDiMode: TBiDiMode;
    fClientSize: TPoint;
    fColumns: TAxis;
    fGridSize: TPoint;
    fFontHeight: Integer;
    fHandle: HWND;
    fLineWidth: Integer;
    fOptions: TGridOptions;
    fPpi: Integer;
    fRows: TAxis;
    fValid: Boolean;
  public
    procedure Capture(aGrid: TDrawGrid);
    function Matches(aGrid: TDrawGrid): Boolean;
    function IsExact: Boolean;
    function ContainsCell(aCol, aRow: Integer): Boolean;
    function ColumnAt(aIndex: Integer): Integer;
    function ColumnCount: Integer;
    function RowAt(aIndex: Integer): Integer;
    function RowCount: Integer;
  end;

  TAccessibilityVclProviderBuilder = record
  public
    class function BuildForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry = nil):
      IAccessibilityProviderNode; overload; static;
    class function BuildForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
      const aApi: IAccessibilityUiaApi):
      IAccessibilityProviderNode; overload; static;
  end;

  TAccessibilityVclAdaptersInternals = record
  public
    class function BuildFormFromTree(aForm: TCustomForm; const aTree: IAccessibilityScanTree;
      const aRegistry: IAccessibilityAdapterRegistry; const aApi: IAccessibilityUiaApi):
      IAccessibilityProviderNode; static;
    // Queues aAction on the invoke dispatcher that provider Invoke and MSAA default actions use.
    class function QueueTestInvoke(const aAction: TThreadProcedure): HResult; static;
    class procedure ReleaseIdleInvokeDispatch; static;
    class procedure ResetProcessCaches; static;
  end;

implementation

uses
  System.Actions, System.Diagnostics, System.Generics.Collections, System.Math, System.SysUtils,
  System.TypInfo, System.Variants,
  Winapi.CommCtrl, Winapi.Messages, Winapi.RichEdit,
  Vcl.ActnList, Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Graphics, Vcl.Menus, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Manager, MaxLogic.Accessibility.Text;

type
  TGridHeaderDeclaration = class(TComponent)
  public
    HeaderRows: TArray<Integer>;
    HeaderColumns: TArray<Integer>;
  end;

  TAccessibilityVclCheckBoxAccess = class(TCustomCheckBox);
  TAccessibilityVclCheckListAccess = class(TCustomCheckListBox);
  TAccessibilityVclControlAccess = class(TControl);
  TAccessibilityVclLabelAccess = class(TCustomLabel);
  TAccessibilityVclStaticTextAccess = class(TCustomStaticText);
  TAccessibilityVclWinControlAccess = class(TWinControl);
  TAccessibilityListBoxAccess = class(TCustomListBox);
  TAccessibilityDrawGridAccess = class(TDrawGrid);

  TGridSelectionEventPause = class(TInterfacedObject)
  private
    fGrids: TArray<TWinControl>;
    fPrevious: TGridSelectionEventPause;
  public
    constructor Create(const aGrids: TArray<TWinControl>);
    destructor Destroy; override;
  end;

  TVclAdapterRttiPropertyCache = class
  private
    fPropsByClass: TObjectDictionary<NativeUInt, TDictionary<string, PPropInfo>>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Lookup(aObject: TObject; const aPropertyName: string): PPropInfo;
  end;

  IAccessibilityVclRootProvider = interface
    ['{28654175-22FB-4F34-BDE7-8D82E7087897}']
    procedure AddHitTestRoot(const aRoot: IRawElementProviderFragmentRoot);
    procedure RegisterControlProvider(aControl: TControl; const aProvider: IRawElementProviderFragment);
  end;

  TExplicitTextAdapter = class(TInterfacedObject, IAccessibilityControlAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
  end;

  TPanelAdapter = class(TInterfacedObject, IAccessibilityControlAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
  end;

  TNamedContainerAdapter = class(TInterfacedObject, IAccessibilityControlAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
  end;

  TStringGridAdapter = class(TInterfacedObject, IAccessibilityControlAdapter, IAccessibilityVclProviderAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TMemoAdapter = class(TInterfacedObject, IAccessibilityControlAdapter, IAccessibilityVclProviderAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TListBoxAdapter = class(TInterfacedObject, IAccessibilityControlAdapter, IAccessibilityVclProviderAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TStatusBarAdapter = class(TInterfacedObject, IAccessibilityControlAdapter, IAccessibilityVclProviderAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TAccessibilityVclFormProviderRoot = class(TAccessibilityProviderRoot, IAccessibilityVclRootProvider,
    IAccessibilityVclProviderLookup, IAccessibilityVclProviderRuntimeInternal,
    IAccessibilityVclHoverGeometryPartition)
  private
    fForm: TCustomForm;
    fHasCustomProviders: Boolean;
    fHasPageControls: Boolean;
    fHitTestRoots: TList<IRawElementProviderFragmentRoot>;
    fMaterializedTabSheets: THashSet<Pointer>;
    fNextRuntimeId: Integer;
    fProviderNodesByControl: TDictionary<Pointer, IAccessibilityProviderNode>;
    fProvidersByControl: TDictionary<Pointer, IRawElementProviderFragment>;
    fRegistry: IAccessibilityAdapterRegistry;
    fRuntimeApi: IAccessibilityUiaApi;
    function AddMissingProviderChildren(const aParentProvider: IAccessibilityProviderNode;
      const aScanNode: IAccessibilityScanNode; aConstructedPathsOnly: Boolean): Boolean;
    procedure CollectScanControls(const aScanNode: IAccessibilityScanNode;
      aControls: THashSet<Pointer>);
    procedure RememberInitiallyMaterializedTabSheets(const aScanNode: IAccessibilityScanNode);
    procedure ReconcileLabeledByRelationships(const aTree: IAccessibilityScanTree);
    function CanUseDirectHitTarget(aControl: TControl): Boolean;
    function ScanNodeContainsConstructedProvider(const aScanNode: IAccessibilityScanNode): Boolean;
    function ShouldReconcileChildren(aControl: TControl): Boolean;
    function ControlFromPoint(const aScreenPoint: TPoint): TControl;
    function TryFindControlProvider(aControl: TControl; out aProvider: IRawElementProviderFragment): Boolean;
    function TryFindTabHeaderProviderFromPoint(const aScreenPoint: TPoint;
      out aProvider: IRawElementProviderFragment): Boolean;
  protected
    function DoElementProviderFromPoint(aX: Double; aY: Double; out aProvider: IRawElementProviderFragment):
      HResult; override;
    function DoGetFocus(out aProvider: IRawElementProviderFragment): HResult; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    constructor Create(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
      const aApi: IAccessibilityUiaApi);
    destructor Destroy; override;
    procedure AddHitTestRoot(const aRoot: IRawElementProviderFragmentRoot);
    procedure RegisterControlProvider(aControl: TControl; const aProvider: IRawElementProviderFragment);
    function ReconcileProviderHierarchy(const aTree: IAccessibilityScanTree): Boolean;
    function TryFindProviderForControl(aControl: TControl; out aProvider: IRawElementProviderSimple): Boolean;
    function VclGeometryPartitionsHoverTargets: Boolean;
  end;

  TAccessibilityStringGridProvider = class;

  TAccessibilityVclOwnedProvider = class(TAccessibilityProviderNode)
  protected
    procedure DetachReparentedChildren(aOwner: TControl);
  end;

  TAccessibilityVclControlProvider = class(TAccessibilityVclOwnedProvider, IAccessibilityVclControlProviderInfo,
    IAccessibilityVclHoverGeometryPartition, IInvokeProvider, IToggleProvider, IValueProvider,
    ISelectionItemProvider)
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
    procedure SetLabeledByProvider(const aProvider: IRawElementProviderSimple);
    function TryGetLabeledByProperty(out aValue: OleVariant): Boolean;
    function UpdateLabeledByProvider(const aProvider: IRawElementProviderSimple;
      out aOldProvider: IRawElementProviderSimple): Boolean;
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
    function Get_IsReadOnly(out aRetVal: BOOL): HResult; stdcall;
    function Get_IsSelected(out aRetVal: BOOL): HResult; stdcall;
    function Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_ToggleState(out aRetVal: ToggleState): HResult; stdcall;
    function Get_Value(out aRetVal: WideString): HResult; stdcall;
    function Invoke: HResult; stdcall;
    function RemoveFromSelection: HResult; stdcall;
    function Select: HResult; stdcall;
    function SetValue(aValue: PWideChar): HResult; stdcall;
    function Toggle: HResult; stdcall;
    function TryGetValueText(out aValue: string): Boolean; override;
    function VclGeometryPartitionsHoverTargets: Boolean;
  end;

  TAccessibilityMemoProvider = class;
  TAccessibilityListBoxProvider = class;

  TAccessibilityMemoLineProvider = class(TAccessibilityProviderNode)
  private
    fLine: Integer;
    fMemo: TCustomMemo;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    constructor Create(aMemo: TCustomMemo; aLine: Integer; const aRuntimeId: array of Integer;
      const aApi: IAccessibilityUiaApi);
  end;

  IAccessibilityListBoxItemTextCache = interface
    ['{7B41092B-4819-4556-B41E-E5E6C40B6E4E}']
    procedure RefreshTextCache(const aRawText: string; const aCleanText: string);
  end;

  TAccessibilityMemoProvider = class(TAccessibilityVclControlProvider, IRawElementProviderFragmentRoot)
  private
    fLineIndexes: TList<Integer>;
    fLines: TDictionary<Integer, IAccessibilityProviderNode>;
    fLinesToRemove: TList<Integer>;
    fMemo: TCustomMemo;
    fPreparedClientHeight: Integer;
    fPreparedClientWidth: Integer;
    fPreparedFirstVisibleLine: Integer;
    fPreparedHandle: HWND;
    fPreparedLineCount: Integer;
    fPreparedValid: Boolean;
    fProviderRuntimeId: Integer;
    fUiaApi: IAccessibilityUiaApi;
    function ChildrenPreparationIsCurrent: Boolean;
    procedure AddLineProvider(aLine: Integer; const aProvider: IAccessibilityProviderNode);
    function EnsureLineProvider(aLine: Integer): IAccessibilityProviderNode;
    function EnsurePreparedLineProvider(aLine: Integer): IAccessibilityProviderNode;
    function LineProvider(aLine: Integer): IAccessibilityProviderNode;
    procedure MaterializeVisibleLines(aFirstVisibleLine: Integer; aLastVisibleLine: Integer; aMetricsEnabled: Boolean;
      out aLineProbeCount: Integer; out aCreatedCount: Integer);
    procedure PruneLineProviders(aFirstVisibleLine: Integer; aLastVisibleLine: Integer);
    procedure RemoveLineProvider(aLine: Integer; const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
    procedure RememberChildrenPreparation(aLineCount: Integer; aFirstVisibleLine: Integer);
    function TryGetVisibleLineRange(aLineCount: Integer; out aFirstVisibleLine: Integer;
      out aLastVisibleLine: Integer): Boolean;
  protected
    function CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean; override;
    procedure PrepareChildrenForNavigation; override;
  public
    constructor Create(aMemo: TCustomMemo; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    destructor Destroy; override;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; stdcall;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; stdcall;
  end;

  TAccessibilityListBoxItemProvider = class(TAccessibilityProviderNode, IAccessibilityListBoxItemTextCache,
    ISelectionItemProvider)
  private
    fCachedCleanText: string;
    fCachedRawText: string;
    fIndex: Integer;
    fListBox: TCustomListBox;
    fOwner: TAccessibilityListBoxProvider;
    fTextCacheValid: Boolean;
    function CurrentText: string;
    function IsVisibleItem: Boolean;
    function SelectCore: HResult;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    constructor Create(aOwner: TAccessibilityListBoxProvider; aListBox: TCustomListBox; aIndex: Integer;
      const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi; const aRawText: string;
      const aCleanText: string);
    function AddToSelection: HResult; stdcall;
    function Get_IsSelected(out aRetVal: BOOL): HResult; stdcall;
    function Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    procedure RefreshTextCache(const aRawText: string; const aCleanText: string);
    function RemoveFromSelection: HResult; stdcall;
    function Select: HResult; stdcall;
  end;

  TAccessibilityCheckListItemProvider = class(TAccessibilityListBoxItemProvider, IToggleProvider)
  private
    fRevision: Integer;
    function CheckList: TCustomCheckListBox;
    function CanToggle(aList: TCustomCheckListBox): Boolean;
  protected
    function BoundaryMessageIsProtected: Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    constructor Create(aOwner: TAccessibilityListBoxProvider; aIndex: Integer; const aRawText, aCleanText: string);
    function Get_ToggleState(out aRetVal: ToggleState): HResult; stdcall;
    function IsDisconnected: Boolean; override;
    function Toggle: HResult; stdcall;
  end;

  TAccessibilityListBoxProvider = class(TAccessibilityVclControlProvider, IRawElementProviderFragmentRoot,
    ISelectionProvider, IAccessibilityListBoxSelectionTracker, IAccessibilityCheckListStatePublisher)
  private
    fCheckListMutationDepth: Integer;
    fCheckListRevision: Integer;
    fCheckListWindow: HWND;
    fItemIndexes: TList<Integer>;
    fItems: TDictionary<Integer, IAccessibilityProviderNode>;
    fItemRawTexts: TDictionary<Integer, string>;
    fListBox: TCustomListBox;
    fPreparedCheckListRevision: Integer;
    fPreparedClientHeight: Integer;
    fPreparedClientWidth: Integer;
    fPreparedFirstVisibleIndex: Integer;
    fPreparedFocusedIndex: Integer;
    fPreparedHandle: HWND;
    fPreparedItemCount: Integer;
    fPreparedItemHeight: Integer;
    fPreparedLastVisibleIndex: Integer;
    fPreparedTopIndex: Integer;
    fPreparedValid: Boolean;
    fProviderRuntimeId: Integer;
    fSelectionDirty: Boolean;
    fSelectionTracking: Boolean;
    fSelectedIndexes: THashSet<Integer>;
    fSelectedIndexesValid: Boolean;
    fUiaApi: IAccessibilityUiaApi;
    procedure AddItemProvider(aIndex: Integer; const aRawText: string;
      const aProvider: IAccessibilityProviderNode);
    function ChildrenPreparationIsCurrent: Boolean;
    function CreateMultiSelection(out aItemProbeCount: Integer; out aProviderCount: Integer): PSafeArray;
    function CreateSelectionArray(const aProvider: IRawElementProviderSimple): PSafeArray; overload;
    function CreateSelectionArrayForSelectedIndexes(const aSelectedIndexes: TArray<Integer>;
      out aProviderCount: Integer): PSafeArray;
    function CreateSingleSelection(out aItemProbeCount: Integer; out aProviderCount: Integer): PSafeArray;
    procedure DetachCheckListWindow;
    function EnsureCheckListWindow: Boolean;
    function EnsureItemProvider(aIndex: Integer): IAccessibilityProviderNode;
    procedure ItemSelectionChanged(aIndex: Integer; aSelected: Boolean);
    function ItemProvider(aIndex: Integer): IAccessibilityProviderNode;
    function ListBoxOwnsFocus: Boolean;
    procedure PruneItemProviders(aFirstVisibleIndex: Integer; aLastVisibleIndex: Integer; aFocusedIndex: Integer);
    procedure ReconcilePreparedRetention(aFocusedIndex: Integer);
    function RefreshSelectedIndexes: Boolean;
    procedure RememberChildrenPreparation(aFirstVisibleIndex: Integer; aLastVisibleIndex: Integer);
    procedure RememberSelectedIndexes(const aSelectedIndexes: TArray<Integer>);
    procedure RemoveItemProvider(aIndex: Integer; const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
    procedure RemoveItemProviderChildren(const aRemovalFlags: TArray<Boolean>; aRemovedCount: Integer);
    procedure RemoveItemProviderAt(aItemPosition: Integer; aIndex: Integer;
      const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
    function ShouldRetainItemProvider(aIndex: Integer; const aProvider: IAccessibilityProviderNode;
      aItemCount: Integer; aFirstVisibleIndex: Integer; aLastVisibleIndex: Integer;
      aFocusedIndex: Integer): Boolean;
    function TryGetVisibleItemRange(out aFirstVisibleIndex: Integer; out aLastVisibleIndex: Integer): Boolean;
    function TryGetPreparedItemRect(aIndex: Integer; out aItemRect: TRect): Boolean;
  protected
    function CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    procedure PrepareChildrenForNavigation; override;
    procedure PrepareForOwnerDisconnect; override;
  public
    constructor Create(aListBox: TCustomListBox; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    destructor Destroy; override;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; stdcall;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; stdcall;
    function Get_CanSelectMultiple(out aRetVal: BOOL): HResult; stdcall;
    function Get_IsSelectionRequired(out aRetVal: BOOL): HResult; stdcall;
    function GetSelection(out aRetVal: PSafeArray): HResult; stdcall;
    procedure SelectionMayHaveChanged;
    procedure StartSelectionTracking;
    procedure PublishCheckStateChange(aIndex: Integer; aOldState, aNewState: ToggleState);
  end;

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

  TAccessibilityStringGridCellProvider = class(TAccessibilityGridTableItemProvider, IGridItemProvider,
    ISelectionItemProvider)
  private
    fGrid: TDrawGrid;
    fGridProvider: TAccessibilityStringGridProvider;
    function IsVisibleCell: Boolean;
    function GetContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
    function SelectCore: HResult;
  protected
    function CanReadCellDescription: Boolean; override;
    function CellDescriptionIsVisible: Boolean; override;
    function CellIsMasked: Boolean; override;
    function HasMaskedCellValue: Boolean; override;
    function ReadCellText(aAllowMasked: Boolean): string; override;
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function DoSetFocus: HResult; override;
  public
    constructor Create(aGridProvider: TAccessibilityStringGridProvider; aGrid: TDrawGrid; aCol: Integer;
      aRow: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi);
    function AddToSelection: HResult; stdcall;
    function Get_Column(out aRetVal: Integer): HResult; stdcall;
    function Get_ColumnSpan(out aRetVal: Integer): HResult; stdcall;
    function Get_ContainingGrid(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_IsSelected(out aRetVal: BOOL): HResult; stdcall;
    function Get_Row(out aRetVal: Integer): HResult; stdcall;
    function Get_RowSpan(out aRetVal: Integer): HResult; stdcall;
    function Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function RemoveFromSelection: HResult; stdcall;
    function Select: HResult; stdcall;
  end;

  TAccessibilityStringGridRowProvider = class(TAccessibilityProviderNode, IGridItemProvider, ISelectionItemProvider,
    IAccessibilityOnDemandName)
  private
    fGrid: TDrawGrid;
    fGridProvider: TAccessibilityStringGridProvider;
    fRow: Integer;
    function CanReadColumnDescription(aCol: Integer): Boolean;
    function IsVisibleRow: Boolean;
    function GetContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
    function SelectCore: HResult;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function DoSetFocus: HResult; override;
  public
    constructor Create(aGridProvider: TAccessibilityStringGridProvider; aGrid: TDrawGrid; aRow: Integer;
      const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi);
    function TryGetOnDemandName(out aName: string): Boolean;
    function AddToSelection: HResult; stdcall;
    function Get_Column(out aRetVal: Integer): HResult; stdcall;
    function Get_ColumnSpan(out aRetVal: Integer): HResult; stdcall;
    function Get_ContainingGrid(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_IsSelected(out aRetVal: BOOL): HResult; stdcall;
    function Get_Row(out aRetVal: Integer): HResult; stdcall;
    function Get_RowSpan(out aRetVal: Integer): HResult; stdcall;
    function Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function RemoveFromSelection: HResult; stdcall;
    function Select: HResult; stdcall;
  end;

  TAccessibilityStringGridProvider = class(TAccessibilityGridTableProvider, IAccessibilityVclControlProviderInfo,
    IAccessibilityFocusedItemProvider, IGridProvider, ISelectionProvider)
  private
    fCells: TDictionary<Int64, IAccessibilityProviderNode>;
    fGrid: TDrawGrid;
    fHelpText: string;
    fLiveHelpText: Boolean;
    fLiveName: Boolean;
    fName: string;
    fPreparedValid: Boolean;
    fPreparationWatch: TAccessibilityGridPreparationWatch;
    fPreparedViewport: TAccessibilityGridViewport;
    fRows: TDictionary<Integer, IAccessibilityProviderNode>;
    fProviderRuntimeId: Integer;
    fUiaApi: IAccessibilityUiaApi;
    procedure BuildVisibleCells;
    function CellProvider(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    function ChildrenPreparationIsCurrent: Boolean;
    procedure ClearRowProviders;
    function CreateSelectionArray(const aProvider: IRawElementProviderSimple): PSafeArray;
    function EnsureCellProvider(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    function EnsureCellProviderDirect(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    function EnsureRowProvider(aRow: Integer): IAccessibilityProviderNode;
    function EnsureRowProviderDirect(aRow: Integer): IAccessibilityProviderNode;
    function CanExposeFocusedItem: Boolean;
    procedure EnsureVisibleCellProvider(aCol: Integer; aRow: Integer; aMetricsEnabled: Boolean;
      var aCellProbeCount: Integer; var aCreatedCount: Integer);
    procedure EnsureVisibleRowProvider(aRow: Integer; aMetricsEnabled: Boolean; var aRowProbeCount: Integer;
      var aCreatedCount: Integer);
    function GridOwnsFocus: Boolean;
    function IsVisibleCell(aCol: Integer; aRow: Integer): Boolean;
    procedure RefreshVisibleCells;
    procedure RefreshVisibleRows;
    procedure RememberChildrenPreparation;
    function RowProvider(aRow: Integer): IAccessibilityProviderNode;
  protected
    function CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean; override;
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function DoSetFocus: HResult; override;
    function HeaderProviderAt(aCol, aRow: Integer): IAccessibilityProviderNode; override;
    procedure PrepareChildrenForNavigation; override;
    procedure PrepareForOwnerDisconnect; override;
  public
    constructor Create(aGrid: TDrawGrid; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    destructor Destroy; override;
    function Control: TControl;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; override; stdcall;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; override; stdcall;
    function GetItem(aRow: Integer; aColumn: Integer; out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_ColumnCount(out aRetVal: Integer): HResult; stdcall;
    function Get_CanSelectMultiple(out aRetVal: BOOL): HResult; stdcall;
    function Get_IsSelectionRequired(out aRetVal: BOOL): HResult; stdcall;
    function Get_RowCount(out aRetVal: Integer): HResult; stdcall;
    function GetSelection(out aRetVal: PSafeArray): HResult; stdcall;
    function TryGetFocusedItem(out aProvider: IRawElementProviderSimple; out aName: string): Boolean;
  end;

function CellKey(aCol: Integer; aRow: Integer): Int64;
begin
  Result := (Int64(aRow) shl 32) or Cardinal(aCol); //PALOFF WARN63 explicit row/column key packing
end;

function CellKeyCol(aKey: Int64): Integer;
begin
  Result := Integer(aKey and Int64($00000000FFFFFFFF));
end;

function CellKeyRow(aKey: Int64): Integer;
begin
  Result := Integer(aKey shr 32);
end;

function ControlIsInActiveVisibleTree(aControl: TControl): Boolean; forward;

threadvar
  gReadingGridCellDescription: Boolean;

function GridDescriptionReadAllowed: Boolean;
begin
  Result := (GetCurrentThreadId = MainThreadID) and not gReadingGridCellDescription and
    not TAccessibilityManagerInternals.GridDescriptionReadsSuppressed;
end;

function ReadGridCellDescription(aGrid: TDrawGrid; aCol, aRow: Integer;
  aCallback: TAccessibilityGridCellDescription): string;
begin
  gReadingGridCellDescription := True;
  try
    try
      Result := aCallback(aGrid, aCol, aRow);
    except
      TAccessibilityDiagnostics.LogBoundaryException('Grid cell description callback', ExceptObject,
        not TAccessibilityEditProtection.ProcessAllowsReadback);
      Result := '';
    end;
  finally
    gReadingGridCellDescription := False;
  end;
end;

function GridNameSourceCurrent(aGrid: TDrawGrid; aProvider: TAccessibilityProviderNode;
  const aSize: TSize): Boolean;
begin
  Result := not aProvider.IsDisconnected and aGrid.HandleAllocated and
    (aGrid.ColCount = aSize.cx) and (aGrid.RowCount = aSize.cy);
end;

function FindGridHeaderDeclaration(aGrid: TStringGrid): TGridHeaderDeclaration;
var
  i: Integer;
  lComponent: TComponent;
begin
  Result := nil;
  if aGrid <> nil then
  begin
    for i := Pred(aGrid.ComponentCount) downto 0 do
    begin
      lComponent := aGrid.Components[i];
      if lComponent is TGridHeaderDeclaration then
      begin
        Exit(TGridHeaderDeclaration(lComponent));
      end;
    end;
  end;
end;

function GridHeaderIndices(const aIndices: array of Integer; aFixedCount: Integer): TArray<Integer>;
var
  i: Integer;
  lCount: Integer;
begin
  SetLength(Result, Length(aIndices));
  for i := 0 to High(aIndices) do
  begin
    if (aIndices[i] < 0) or (aIndices[i] >= aFixedCount) then
    begin
      raise EArgumentOutOfRangeException.CreateFmt('Grid header index %d is outside the fixed area.', [aIndices[i]]);
    end;
    Result[i] := aIndices[i];
  end;
  TArray.Sort<Integer>(Result);
  lCount := 0;
  for i := 0 to High(Result) do
  begin
    if (lCount = 0) or (Result[i] <> Result[lCount - 1]) then
    begin
      Result[lCount] := Result[i];
      Inc(lCount);
    end;
  end;
  SetLength(Result, lCount);
end;

function SameGridHeaderIndices(const aLeft, aRight: TArray<Integer>): Boolean;
begin
  Result := (Length(aLeft) = Length(aRight)) and
    ((Length(aLeft) = 0) or CompareMem(Pointer(aLeft), Pointer(aRight), Length(aLeft) * SizeOf(Integer)));
end;

function CreateHeaderArray(const aHeaders: TList<IRawElementProviderSimple>; out aRetVal: PSafeArray): HResult;
var
  lArray: PSafeArray;
  lCount: Integer;
  lData: Pointer;
  lElement: PPointer;
  lHeader: IRawElementProviderSimple;
begin
  aRetVal := nil;
  lCount := 0;
  if aHeaders <> nil then
  begin
    lCount := aHeaders.Count;
  end;
  lArray := SafeArrayCreateVector(VT_UNKNOWN, 0, lCount);
  if lArray = nil then
  begin
    Exit(E_OUTOFMEMORY);
  end;
  try
    if (aHeaders <> nil) and (lCount > 0) then
    begin
      Result := SafeArrayAccessData(lArray, lData);
      if Failed(Result) then
      begin
        Exit;
      end;
      try
        lElement := PPointer(lData);
        for lHeader in aHeaders do
        begin
          TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(lHeader);
          lHeader._AddRef;
          lElement^ := Pointer(lHeader);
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
      SafeArrayDestroy(lArray); //PALOFF WARN44 release the unreturned array
    end;
  end;
end;

constructor TAccessibilityGridTableProvider.CreateDrawGridRoot(aGrid: TDrawGrid; aRuntimeId: Integer;
  const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode([aRuntimeId], TAccessibilityScanner.AllocatedControlHandle(aGrid), aApi, aGrid);
  NativeWindowOwner := aGrid;
  SetMsaaChildrenAreVirtual;
  if aGrid is TStringGrid then
  begin
    fHeaderGrid := TStringGrid(aGrid); //PALOFF STWA6 guarded by is TStringGrid
  end;
end;

constructor TAccessibilityGridTableProvider.CreateTableRoot(aGrid: TStringGrid; aRuntimeId: Integer;
  const aApi: IAccessibilityUiaApi);
begin
  CreateDrawGridRoot(aGrid, aRuntimeId, aApi);
end;

function TAccessibilityGridTableProvider.HeaderDisplayIndex(aAxis: TGridHeaderAxis; aIndex: Integer): Integer;
begin
  Result := -1;
  if ((aAxis = TGridHeaderAxis.ghaColumn) and (fHeaderGrid.RowHeights[aIndex] > 0)) or
    ((aAxis = TGridHeaderAxis.ghaRow) and (fHeaderGrid.ColWidths[aIndex] > 0)) then
  begin
    Result := aIndex;
  end;
end;

function TAccessibilityGridTableProvider.HeaderLogicalCell(aCol, aRow: Integer): TPoint;
begin
  Result := Point(aCol, aRow);
end;

function TAccessibilityGridTableProvider.HeaderRepresentative(aCol, aRow: Integer): TPoint;
begin
  Result := Point(aCol, aRow);
end;

function TAccessibilityGridTableProvider.ActiveHeaderIndex(aAxis: TGridHeaderAxis; aIndex: Integer): Integer;
begin
  Result := -1;
  if ((aAxis = TGridHeaderAxis.ghaColumn) and (aIndex < fHeaderGrid.FixedRows)) or
    ((aAxis = TGridHeaderAxis.ghaRow) and (aIndex < fHeaderGrid.FixedCols)) then
  begin
    Result := HeaderDisplayIndex(aAxis, aIndex);
  end;
end;

function TAccessibilityGridTableProvider.HasHeaderWindow: Boolean;
begin
  Result := not IsDisconnected and (fHeaderGrid <> nil) and (fHeaderGrid.Parent <> nil) and
    fHeaderGrid.HandleAllocated;
end;

function TAccessibilityGridTableProvider.HasDeclaredHeaders: Boolean;
var
  lDeclaration: TGridHeaderDeclaration;
  lIndex: Integer;
begin
  Result := False;
  if not HasHeaderWindow then
  begin
    Exit;
  end;
  lDeclaration := FindGridHeaderDeclaration(fHeaderGrid);
  if lDeclaration = nil then
  begin
    Exit;
  end;
  for lIndex in lDeclaration.HeaderRows do
  begin
    if ActiveHeaderIndex(TGridHeaderAxis.ghaColumn, lIndex) >= 0 then
    begin
      Exit(True);
    end;
  end;
  for lIndex in lDeclaration.HeaderColumns do
  begin
    if ActiveHeaderIndex(TGridHeaderAxis.ghaRow, lIndex) >= 0 then
    begin
      Exit(True);
    end;
  end;
end;

function TAccessibilityGridTableProvider.HeaderAxesAt(aCol, aRow: Integer;
  const aHeaderRows, aHeaderColumns: TArray<Integer>): TGridHeaderAxes;
var
  lLogical: TPoint;
  lPosition: Integer;
begin
  Result := [];
  lLogical := HeaderLogicalCell(aCol, aRow);
  if TArray.BinarySearch<Integer>(aHeaderRows, lLogical.Y, lPosition) and
    (ActiveHeaderIndex(TGridHeaderAxis.ghaColumn, lLogical.Y) >= 0) then
  begin
    Include(Result, TGridHeaderAxis.ghaColumn);
  end;
  if TArray.BinarySearch<Integer>(aHeaderColumns, lLogical.X, lPosition) and
    (ActiveHeaderIndex(TGridHeaderAxis.ghaRow, lLogical.X) >= 0) then
  begin
    Include(Result, TGridHeaderAxis.ghaRow);
  end;
end;

function TAccessibilityGridTableProvider.IsDeclaredHeaderCell(aCol, aRow: Integer): Boolean;
var
  lDeclaration: TGridHeaderDeclaration;
begin
  Result := False;
  if HasHeaderWindow then
  begin
    lDeclaration := FindGridHeaderDeclaration(fHeaderGrid);
    if lDeclaration <> nil then
    begin
      Result := HeaderAxesAt(aCol, aRow, lDeclaration.HeaderRows, lDeclaration.HeaderColumns) <> [];
    end;
  end;
end;

function TAccessibilityGridTableProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  if (aPatternId = UIA_TablePatternId) and HasDeclaredHeaders then
  begin
    Exit(Self as ITableProvider);
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TAccessibilityGridTableProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
begin
  if aPropertyId = UIA_IsPasswordPropertyId then
  begin
    aValue := False;
    Exit(True);
  end;
  Result := inherited DoGetPropertyValue(aPropertyId, aValue);
end;

function TAccessibilityGridTableProvider.ReadHeaders(aAxis: TGridHeaderAxis; aFirst, aCount: Integer;
  out aRetVal: PSafeArray): HResult;
var
  lDeclaration: TGridHeaderDeclaration;
  lFixedCount: Integer;
  lFirst: Integer;
  lHeader: IAccessibilityProviderNode;
  lHeaderColumns: TArray<Integer>;
  lHeaderRows: TArray<Integer>;
  lHeaders: TList<IRawElementProviderSimple>;
  lIndex: Integer;
  lKey: Int64;
  lLast: Integer;
  lLevel: Integer;
  lLevels: TArray<Integer>;
  lPosition: Integer;
  lRange: Integer;
  lRepresentative: TPoint;
  lScrollFirst: Integer;
  lScrollLast: Integer;
  lSeen: THashSet<Int64>;
  lSpanLast: Integer;
begin
  aRetVal := nil;
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  if not HasHeaderWindow then
  begin
    Exit(CreateHeaderArray(nil, aRetVal));
  end;
  if not HasDeclaredHeaders then
  begin
    Exit(UIA_E_NOTSUPPORTED);
  end;

  lDeclaration := FindGridHeaderDeclaration(fHeaderGrid);
  lHeaderRows := lDeclaration.HeaderRows;
  lHeaderColumns := lDeclaration.HeaderColumns;
  if aAxis = TGridHeaderAxis.ghaColumn then
  begin
    lLevels := lHeaderRows;
    lSpanLast := Pred(fHeaderGrid.ColCount);
    lFixedCount := fHeaderGrid.FixedCols;
    lScrollFirst := fHeaderGrid.LeftCol;
    lScrollLast := lScrollFirst + fHeaderGrid.VisibleColCount + 1;
  end else begin
    lLevels := lHeaderColumns;
    lSpanLast := Pred(fHeaderGrid.RowCount);
    lFixedCount := fHeaderGrid.FixedRows;
    lScrollFirst := fHeaderGrid.TopRow;
    lScrollLast := lScrollFirst + fHeaderGrid.VisibleRowCount + 1;
  end;
  if aCount >= 0 then
  begin
    lSpanLast := Min(lSpanLast, aFirst + aCount - 1);
  end;

  lHeaders := TList<IRawElementProviderSimple>.Create;
  try
    if (Length(lLevels) = 0) or not ControlIsInActiveVisibleTree(fHeaderGrid) then
    begin
      Exit(CreateHeaderArray(lHeaders, aRetVal));
    end;
    if aCount < 0 then
    begin
      PrepareChildrenForNavigation;
    end;
    lSeen := THashSet<Int64>.Create;
    try
      // The fixed and scrolling bands are disjoint when the grid is scrolled.
      for lRange := 0 to 1 do
      begin
        if lRange = 0 then
        begin
          lFirst := aFirst;
          lLast := Min(lSpanLast, Pred(lFixedCount));
        end else begin
          lFirst := Max(aFirst, Max(lFixedCount, lScrollFirst));
          lLast := Min(lSpanLast, lScrollLast);
        end;
        for lIndex := lFirst to lLast do
        begin
          for lLevel in lLevels do
          begin
            lPosition := ActiveHeaderIndex(aAxis, lLevel);
            if lPosition < 0 then
            begin
              Continue;
            end;
            if aAxis = TGridHeaderAxis.ghaColumn then
            begin
              lRepresentative := HeaderRepresentative(lIndex, lPosition);
            end else begin
              lRepresentative := HeaderRepresentative(lPosition, lIndex);
            end;
            // Corners identify neither axis. Merged headers can cover several coordinates.
            lKey := CellKey(lRepresentative.X, lRepresentative.Y);
            if (HeaderAxesAt(lRepresentative.X, lRepresentative.Y, lHeaderRows, lHeaderColumns) <> [aAxis]) or
              not lSeen.Add(lKey) then
            begin
              Continue;
            end;
            lHeader := HeaderProviderAt(lRepresentative.X, lRepresentative.Y);
            if lHeader <> nil then
            begin
              lHeaders.Add(lHeader.RawElementProvider);
            end;
          end;
        end;
      end;
      Result := CreateHeaderArray(lHeaders, aRetVal);
    finally
      lSeen.Free;
    end;
  finally
    lHeaders.Free;
  end;
end;

function TAccessibilityGridTableProvider.GetRowHeaders(out aRetVal: PSafeArray): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetRowHeaders');
    Result := ReadHeaders(TGridHeaderAxis.ghaRow, 0, -1, aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetRowHeaders', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityGridTableProvider.GetColumnHeaders(out aRetVal: PSafeArray): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetColumnHeaders');
    Result := ReadHeaders(TGridHeaderAxis.ghaColumn, 0, -1, aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetColumnHeaders', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityGridTableProvider.Get_RowOrColumnMajor(out aRetVal: RowOrColumnMajor): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_RowOrColumnMajor');
    aRetVal := RowOrColumnMajor_Indeterminate;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;
    if not HasDeclaredHeaders then
    begin
      Exit(UIA_E_NOTSUPPORTED);
    end;
    aRetVal := RowOrColumnMajor_RowMajor;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_RowOrColumnMajor', ExceptObject);
    aRetVal := RowOrColumnMajor_Indeterminate;
    Result := E_UNEXPECTED;
  end;
end;

constructor TAccessibilityGridTableItemProvider.CreateDrawGridItem(aTableProvider: TAccessibilityGridTableProvider;
  aGrid: TDrawGrid; aCol, aRow: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode(aRuntimeId, 0, aApi, aGrid);
  fDescriptionGrid := aGrid;
  fTableProvider := aTableProvider;
  fCol := aCol;
  fRow := aRow;
end;

constructor TAccessibilityGridTableItemProvider.CreateTableItem(aTableProvider: TAccessibilityGridTableProvider;
  aGrid: TStringGrid; aCol, aRow: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi);
begin
  CreateDrawGridItem(aTableProvider, aGrid, aCol, aRow, aRuntimeId, aApi);
end;

function TAccessibilityGridTableItemProvider.CanReadCellDescription: Boolean;
begin
  Result := False;
end;

function TAccessibilityGridTableItemProvider.CellDescriptionIsVisible: Boolean;
begin
  Result := CanReadCellDescription;
end;

function TAccessibilityGridTableItemProvider.TryGetOnDemandName(out aName: string): Boolean;
var
  lDeclaration: TAccessibilityGridDescriptionDeclaration;
  lName: string;
  lReadable: Boolean;
  lSize: TSize;
begin
  aName := '';
  Result := False;
  if IsDisconnected or not GridDescriptionReadAllowed then
  begin
    Exit;
  end;
  lDeclaration := TAccessibilityGridDescriptionDeclaration.Find(fDescriptionGrid);
  if (lDeclaration = nil) or not CellDescriptionIsVisible then
  begin
    Exit;
  end;
  lSize := TSize.Create(fDescriptionGrid.ColCount, fDescriptionGrid.RowCount);
  lName := ReadGridCellDescription(fDescriptionGrid, fCol, fRow, lDeclaration.Callback);
  if not GridNameSourceCurrent(fDescriptionGrid, Self, lSize) then
  begin
    Exit(not IsDisconnected);
  end;
  if lName = '' then
  begin
    Exit;
  end;
  lReadable := CanReadCellDescription;
  if not GridNameSourceCurrent(fDescriptionGrid, Self, lSize) then
  begin
    Exit(not IsDisconnected);
  end;
  if lReadable and CellDescriptionIsVisible then
  begin
    aName := lName;
    Result := True;
  end;
end;

function TAccessibilityGridTableItemProvider.HasTableItem: Boolean;
begin
  Result := (fTableProvider <> nil) and fTableProvider.HasDeclaredHeaders and
    not fTableProvider.IsDeclaredHeaderCell(fCol, fRow);
end;

function TAccessibilityGridTableItemProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  if (aPatternId = UIA_TableItemPatternId) and HasTableItem then
  begin
    Exit(Self as ITableItemProvider);
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TAccessibilityGridTableItemProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
begin
  if aPropertyId <> UIA_ControlTypePropertyId then
  begin
    Exit(inherited DoGetPropertyValue(aPropertyId, aValue));
  end;
  if (fTableProvider <> nil) and fTableProvider.IsDeclaredHeaderCell(fCol, fRow) then
  begin
    aValue := UIA_HeaderItemControlTypeId;
  end else begin
    aValue := UIA_DataItemControlTypeId;
  end;
  Result := True;
end;

function TAccessibilityGridTableItemProvider.GetHeaderItems(aAxis: TGridHeaderAxis;
  out aRetVal: PSafeArray): HResult;
var
  lGridItem: IGridItemProvider;
  lStart: Integer;
  lSpan: Integer;
begin
  aRetVal := nil;
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  if (fTableProvider <> nil) and not fTableProvider.HasHeaderWindow then
  begin
    Exit(CreateHeaderArray(nil, aRetVal));
  end;
  if not HasTableItem or not Supports(Self, IGridItemProvider, lGridItem) then
  begin
    Exit(UIA_E_NOTSUPPORTED);
  end;
  if aAxis = TGridHeaderAxis.ghaColumn then
  begin
    lStart := fCol;
    Result := lGridItem.Get_ColumnSpan(lSpan);
  end else begin
    lStart := fRow;
    Result := lGridItem.Get_RowSpan(lSpan);
  end;
  if Succeeded(Result) then
  begin
    Result := fTableProvider.ReadHeaders(aAxis, lStart, lSpan, aRetVal);
  end;
end;

function TAccessibilityGridTableItemProvider.GetRowHeaderItems(out aRetVal: PSafeArray): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetRowHeaderItems');
    Result := GetHeaderItems(TGridHeaderAxis.ghaRow, aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetRowHeaderItems', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityGridTableItemProvider.GetColumnHeaderItems(out aRetVal: PSafeArray): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetColumnHeaderItems');
    Result := GetHeaderItems(TGridHeaderAxis.ghaColumn, aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetColumnHeaderItems', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;


function PointFromMessageResult(aValue: LRESULT): TPoint;
var
  lRawValue: Int64;
  lSignedValue: Int64;
  lX: Integer;
  lY: Integer;
begin
  lSignedValue := Int64(aValue); //PALOFF WARN63 explicit LPARAM sign normalization
  lRawValue := lSignedValue and $00000000FFFFFFFF;
  lX := Integer(lRawValue and $FFFF); //PALOFF explicit reviewed low-word extraction
  if lX > High(Smallint) then
  begin
    Dec(lX, $10000);
  end;

  lY := Integer((lRawValue shr 16) and $FFFF); //PALOFF explicit reviewed high-word extraction
  if lY > High(Smallint) then
  begin
    Dec(lY, $10000);
  end;

  Result := Point(lX, lY);
end;

function TextLineHeight(aControl: TCustomMemo): Integer;
var
  lDc: HDC;
  lFont: HFONT;
  lFontResult: LRESULT;
  lMetrics: TTextMetric;
  lOldFont: HGDIOBJ;
begin
  Result := 16;
  if aControl = nil then
  begin
    Exit;
  end;

  lDc := GetDC(aControl.Handle);
  lOldFont := 0;
  try
    lFontResult := SendMessage(aControl.Handle, WM_GETFONT, 0, 0);
    lFont := HFONT(lFontResult);
    if lFont <> 0 then
    begin
      lOldFont := SelectObject(lDc, lFont);
    end;
    if GetTextMetrics(lDc, lMetrics) then
    begin
      Result := Max(1, lMetrics.tmHeight + lMetrics.tmExternalLeading);
    end;
  finally
    if lOldFont <> 0 then
    begin
      SelectObject(lDc, lOldFont);
    end;
    ReleaseDC(aControl.Handle, lDc);
  end;
end;

function MemoLineExists(aMemo: TCustomMemo; aLine: Integer): Boolean;
begin
  Result := False;
  if (aMemo = nil) or not aMemo.HandleAllocated or (aLine < 0) then
  begin
    Exit;
  end;

  Result := aMemo.Perform(EM_LINEINDEX, aLine, 0) >= 0;
end;

function MemoLineCount(aMemo: TCustomMemo): Integer;
var
  lLineCountResult: LRESULT;
begin
  Result := 0;
  if (aMemo = nil) or not aMemo.HandleAllocated then
  begin
    Exit;
  end;

  lLineCountResult := aMemo.Perform(EM_GETLINECOUNT, 0, 0);
  if lLineCountResult > 0 then
  begin
    Result := Integer(lLineCountResult);
  end;
end;

function MemoLineText(aMemo: TCustomMemo; aLine: Integer): string;
const
  cMaxMemoGetLineLength = High(Word);
var
  lCharIndex: LRESULT;
  lCopiedLength: LRESULT;
  lLineBuffer: string;
  lLineLength: LRESULT;
begin
  Result := '';
  if (aMemo = nil) or not aMemo.HandleAllocated or (aLine < 0) then
  begin
    Exit;
  end;

  lCharIndex := aMemo.Perform(EM_LINEINDEX, aLine, 0);
  if lCharIndex < 0 then
  begin
    Exit;
  end;

  lLineLength := aMemo.Perform(EM_LINELENGTH, lCharIndex, 0);
  if lLineLength <= 0 then
  begin
    Exit;
  end;

  if lLineLength > cMaxMemoGetLineLength then
  begin
    Result := TAccessibilityText.Clean(Copy(aMemo.Text, Integer(lCharIndex) + 1, Integer(lLineLength)));
    Exit;
  end;

  SetLength(lLineBuffer, Integer(lLineLength));
  PWord(PChar(lLineBuffer))^ := Word(lLineLength); //PALOFF WARN52 Win32 edit-buffer contract
  lCopiedLength := aMemo.Perform(EM_GETLINE, aLine, LPARAM(PChar(lLineBuffer)));
  if lCopiedLength <= 0 then
  begin
    Exit;
  end;

  if lCopiedLength > lLineLength then
  begin
    lCopiedLength := lLineLength;
  end;
  if lCopiedLength < lLineLength then
  begin
    SetLength(lLineBuffer, Integer(lCopiedLength));
  end;
  Result := TAccessibilityText.Clean(lLineBuffer);
end;

function MemoHostsRichEdit(aMemo: TCustomMemo): Boolean;
const
  cRichEditClassNames: array[0..4] of string = (RICHEDIT_CLASS10A, RICHEDIT_CLASSA, RICHEDIT_CLASSW, MSFTEDIT_CLASS,
    'RichEdit60W');
  cSystemEditClassName = 'Edit';
var
  lClassBuffer: array[0..63] of Char;
  lClassInfo: TWndClass;
  lClassLength: UINT;
  lClassName: string;
  lDefWndProc: Pointer;
  lRichEditClassName: string;
begin
  if aMemo is TCustomRichEdit then
  begin
    Exit(True);
  end;
  if (aMemo = nil) or not aMemo.HandleAllocated then
  begin
    Exit(False);
  end;

  // A window created from a rich edit class reports that class. A VCL memo over the system edit reports Edit.
  lClassLength := RealGetWindowClass(aMemo.Handle, lClassBuffer, Length(lClassBuffer));
  SetString(lClassName, lClassBuffer, lClassLength);
  if SameText(lClassName, cSystemEditClassName) then
  begin
    Exit(False);
  end;
  for lRichEditClassName in cRichEditClassNames do
  begin
    if SameText(lClassName, lRichEditClassName) then
    begin
      Exit(True);
    end;
  end;

  // VCL registers its own class name over the subclassed one (CreateSubClass) and keeps that class's window
  // procedure as DefWndProc, so a rich edit base class shows as the procedure of a registered rich edit class.
  lDefWndProc := TAccessibilityVclWinControlAccess(aMemo).DefWndProc;
  if lDefWndProc <> nil then
  begin
    for lRichEditClassName in cRichEditClassNames do
    begin
      if GetClassInfo(HInstance, PChar(lRichEditClassName), lClassInfo) and (lClassInfo.lpfnWndProc = lDefWndProc) then
      begin
        Exit(True);
      end;
    end;
  end;
  Result := False;
end;

function MemoLineIndexAtPoint(aMemo: TCustomMemo; const aClientPoint: TPoint): Integer;
var
  lCharIndex: LRESULT;
  lCharIndexParam: WPARAM;
  lPoint: TPointL;
  lRawCharIndex: Int64;
  lSignedCharIndex: Int64;
begin
  Result := -1;
  if (aMemo = nil) or not PtInRect(Rect(0, 0, aMemo.ClientWidth, aMemo.ClientHeight), aClientPoint) then
  begin
    Exit;
  end;

  if MemoHostsRichEdit(aMemo) then
  begin
    // Rich edit reads lParam as a POINTL pointer and returns the whole character index, which
    // EM_EXLINEFROMCHAR takes in lParam (EM_LINEFROMCHAR stops at 64K characters on rich edit).
    lPoint.x := aClientPoint.X;
    lPoint.y := aClientPoint.Y;
    lCharIndex := aMemo.Perform(EM_CHARFROMPOS, 0, LPARAM(@lPoint));
    if lCharIndex < 0 then
    begin
      Exit;
    end;

    Result := aMemo.Perform(EM_EXLINEFROMCHAR, 0, lCharIndex);
  end else begin
    lCharIndex := aMemo.Perform(EM_CHARFROMPOS, 0, MakeLong(aClientPoint.X, aClientPoint.Y));
    if lCharIndex < 0 then
    begin
      Exit;
    end;

    lSignedCharIndex := Int64(lCharIndex); //PALOFF WARN63 explicit WPARAM sign normalization
    lRawCharIndex := lSignedCharIndex and $00000000FFFFFFFF;
    lCharIndexParam := WPARAM(lRawCharIndex and $FFFF); //PALOFF explicit reviewed Win32 word packing
    Result := aMemo.Perform(EM_LINEFROMCHAR, lCharIndexParam, 0);
  end;
  if Result < 0 then
  begin
    Result := -1;
  end;
end;

function MemoLineBounds(aMemo: TCustomMemo; aLine: Integer; out aRect: TRect): Boolean;
var
  lCharIndex: LRESULT;
  lLinePoint: TPoint;
  lRichEditPoint: TPointL;
begin
  aRect := TRect.Empty;
  Result := False;
  if (aMemo = nil) or (aLine < 0) or not ControlIsInActiveVisibleTree(aMemo) then
  begin
    Exit;
  end;

  lCharIndex := aMemo.Perform(EM_LINEINDEX, aLine, 0);
  if lCharIndex < 0 then
  begin
    Exit;
  end;

  if MemoHostsRichEdit(aMemo) then
  begin
    // Rich edit writes the position into the POINTL that wParam points to.
    lRichEditPoint := Default(TPointL);
    aMemo.Perform(EM_POSFROMCHAR, WPARAM(@lRichEditPoint), lCharIndex);
    lLinePoint := Point(lRichEditPoint.x, lRichEditPoint.y);
  end else begin
    lLinePoint := PointFromMessageResult(aMemo.Perform(EM_POSFROMCHAR, lCharIndex, 0));
  end;
  aRect := Rect(0, lLinePoint.Y, aMemo.ClientWidth, lLinePoint.Y + TextLineHeight(aMemo));
  Result := (aRect.Width > 0) and (aRect.Height > 0);
end;

function CleanListBoxItemText(const aRawText: string): string;
begin
  TAccessibilityDiagnostics.RecordListBoxItemTextProbe;
  Result := TAccessibilityText.Clean(aRawText);
end;

function ListBoxItemText(aListBox: TCustomListBox; aIndex: Integer): string;
begin
  Result := '';
  if (aListBox <> nil) and (aIndex >= 0) and (aIndex < aListBox.Items.Count) then
  begin
    Result := CleanListBoxItemText(aListBox.Items[aIndex]);
  end;
end;

function ListBoxRawItemText(aListBox: TCustomListBox; aIndex: Integer): string;
begin
  Result := '';
  if (aListBox <> nil) and (aIndex >= 0) and (aIndex < aListBox.Items.Count) then
  begin
    Result := aListBox.Items[aIndex];
  end;
end;

function ListBoxItemRectIsVisible(aListBox: TCustomListBox; const aItemRect: TRect): Boolean;
begin
  Result := (aListBox <> nil) and (aItemRect.Width > 0) and (aItemRect.Height > 0) and
    aItemRect.IntersectsWith(Rect(0, 0, aListBox.ClientWidth, aListBox.ClientHeight));
end;

function ListBoxItemIndexExists(aListBox: TCustomListBox; aIndex: Integer): Boolean;
begin
  Result := (aListBox <> nil) and (aIndex >= 0) and (aIndex < aListBox.Items.Count);
end;

function ListBoxWindowItemHeight(aListBox: TCustomListBox): Integer;
var
  lIndex: Integer;
  lListBox: TAccessibilityListBoxAccess;
begin
  Result := 0;
  if aListBox = nil then
  begin
    Exit;
  end;

  lListBox := TAccessibilityListBoxAccess(aListBox); //PALOFF STWA6 access class preserves runtime type
  if aListBox.HandleAllocated then
  begin
    lIndex := 0;
    if (lListBox.Style = lbOwnerDrawVariable) and (aListBox.Items.Count > 0) then
    begin
      lIndex := EnsureRange(aListBox.TopIndex, 0, Pred(aListBox.Items.Count));
    end;

    Result := Integer(aListBox.Perform(LB_GETITEMHEIGHT, lIndex, 0));
    if Result > 0 then
    begin
      Exit;
    end;

    if aListBox.Items.Count = 0 then
    begin
      Exit(0);
    end;
  end;

  Result := lListBox.ItemHeight;
end;

function ListBoxUsesUniformItemHeight(aListBox: TCustomListBox): Boolean;
begin
  Result := (aListBox <> nil) and (TAccessibilityListBoxAccess(aListBox).Style <> lbOwnerDrawVariable);
end;

function ListBoxVisibleItemRect(aListBox: TCustomListBox; aIndex: Integer; out aItemRect: TRect): Boolean;
var
  lItemHeight: Integer;
  lTop: Integer;
  lTopIndex: Integer;
begin
  aItemRect := TRect.Empty;
  Result := False;
  if (aListBox = nil) or not aListBox.HandleAllocated or not ListBoxItemIndexExists(aListBox, aIndex) then
  begin
    Exit;
  end;

  if not ControlIsInActiveVisibleTree(aListBox) then
  begin
    Exit;
  end;

  if ListBoxUsesUniformItemHeight(aListBox) then
  begin
    lItemHeight := ListBoxWindowItemHeight(aListBox);
    if (lItemHeight <= 0) or (aListBox.ClientWidth <= 0) then
    begin
      Exit;
    end;

    lTopIndex := EnsureRange(aListBox.TopIndex, 0, Pred(aListBox.Items.Count));
    lTop := (aIndex - lTopIndex) * lItemHeight;
    aItemRect := Rect(0, lTop, aListBox.ClientWidth, lTop + lItemHeight);
  end else begin
    aItemRect := aListBox.ItemRect(aIndex);
  end;

  Result := ListBoxItemRectIsVisible(aListBox, aItemRect);
end;

function ListBoxItemIsVisible(aListBox: TCustomListBox; aIndex: Integer): Boolean;
var
  lItemRect: TRect;
begin
  Result := ListBoxVisibleItemRect(aListBox, aIndex, lItemRect);
end;

function ListBoxOwnsKeyboardFocus(aListBox: TCustomListBox): Boolean;
var
  lActiveControl: TWinControl;
  lForm: TCustomForm;
begin
  Result := False;
  if aListBox = nil then
  begin
    Exit;
  end;

  if aListBox.Focused then
  begin
    Exit(True);
  end;

  lForm := GetParentForm(aListBox);
  if lForm = nil then
  begin
    Exit;
  end;

  lActiveControl := lForm.ActiveControl;
  Result := (lActiveControl = aListBox) or ((lActiveControl <> nil) and aListBox.ContainsControl(lActiveControl));
end;

function ListBoxSelectedIndexes(aListBox: TCustomListBox): TArray<Integer>;
var
  lCount: Integer;
  lReturnedCount: LRESULT;
begin
  Result := nil;
  if (aListBox = nil) or not aListBox.HandleAllocated then
  begin
    Exit;
  end;

  lCount := aListBox.SelCount;
  if lCount <= 0 then
  begin
    Exit;
  end;

  SetLength(Result, lCount);
  lReturnedCount := SendMessage(aListBox.Handle, LB_GETSELITEMS, WPARAM(lCount), LPARAM(@Result[0]));
  if lReturnedCount <= 0 then
  begin
    Result := nil;
    Exit;
  end;

  if lReturnedCount < lCount then
  begin
    SetLength(Result, Integer(lReturnedCount));
  end;
end;

function GridUsesRowSelection(aGrid: TDrawGrid): Boolean;
begin
  Result := (aGrid <> nil) and (goRowSelect in aGrid.Options);
end;

function IsVisibleCellRect(const aCellRect: TRect): Boolean;
begin
  Result := (aCellRect.Width > 0) and (aCellRect.Height > 0);
end;

function TryGetVisibleGridCellRect(aGrid: TDrawGrid; aCol: Integer; aRow: Integer;
  out aCellRect: TRect): Boolean;
begin
  aCellRect := TRect.Empty;
  Result := False;
  if (aGrid = nil) or not aGrid.HandleAllocated or (aCol < 0) or (aCol >= aGrid.ColCount) or
    (aRow < 0) or (aRow >= aGrid.RowCount) or (aGrid.RowHeights[aRow] < 0) or (aGrid.ColWidths[aCol] < 0) then
  begin
    Exit;
  end;

  aCellRect := aGrid.CellRect(aCol, aRow);
  Result := IsVisibleCellRect(aCellRect);
end;

function TryGetClippedGridCellRect(aGrid: TDrawGrid; aCol, aRow: Integer; out aCellRect: TRect): Boolean;
var
  lCellRect: TRect;
begin
  aCellRect := TRect.Empty;
  Result := TryGetVisibleGridCellRect(aGrid, aCol, aRow, lCellRect) and
    IntersectRect(aCellRect, lCellRect, aGrid.ClientRect);
end;

function GridCellIsVisible(aGrid: TDrawGrid; aCol: Integer; aRow: Integer): Boolean;
var
  lCellRect: TRect;
begin
  Result := TryGetVisibleGridCellRect(aGrid, aCol, aRow, lCellRect);
end;

function GridRowHasVisibleHeader(aGrid: TStringGrid; aRow: Integer): Boolean;
var
  lCol: Integer;
  lFirstScrollableCol: Integer;
  lFixedColCount: Integer;
  lHeaderRow: Integer;
  lLastScrollableCol: Integer;
begin
  Result := False;
  if (aGrid = nil) or (aGrid.FixedRows <= 0) or (aRow < aGrid.FixedRows) then
  begin
    Exit;
  end;

  lHeaderRow := Pred(aGrid.FixedRows);
  lFixedColCount := Min(aGrid.FixedCols, aGrid.ColCount); //PALOFF WARN52 same-width bounded count
  for lCol := 0 to Pred(lFixedColCount) do
  begin
    if GridCellIsVisible(aGrid, lCol, aRow) and
      (TAccessibilityText.Clean(aGrid.Cells[lCol, lHeaderRow]) <> '') then
    begin
      Exit(True);
    end;
  end;

  if aGrid.ColCount <= 0 then
  begin
    Exit;
  end;

  lFirstScrollableCol := EnsureRange(aGrid.LeftCol, 0, Pred(aGrid.ColCount));
  lLastScrollableCol := Min(Pred(aGrid.ColCount), lFirstScrollableCol + Max(0, aGrid.VisibleColCount) + 1);
  for lCol := lFirstScrollableCol to lLastScrollableCol do
  begin
    if (lCol >= lFixedColCount) and GridCellIsVisible(aGrid, lCol, aRow) and
      (TAccessibilityText.Clean(aGrid.Cells[lCol, lHeaderRow]) <> '') then
    begin
      Exit(True);
    end;
  end;
end;

var
  gTmsGridCellMask: TAccessibilityTmsGridCellMask;
  gTmsGridStorageColumn: TAccessibilityTmsGridStorageColumn;

function GridEditorIsMasked(aGrid: TDrawGrid; aRow: Integer): Boolean;
begin
  Result := (aGrid <> nil) and (aGrid.Row = aRow) and aGrid.EditorMode and
    TAccessibilityEditProtection.IsMasked(TAccessibilityDrawGridAccess(aGrid).InplaceEditor); //PALOFF STWA6 access class preserves the runtime type
end;

class function TAccessibilityGridText.IsTmsGrid(aGrid: TStringGrid): Boolean;
var
  lClass: TClass;
begin
  if aGrid = nil then
  begin
    Exit(False);
  end;
  lClass := aGrid.ClassType;
  while (lClass <> nil) and (lClass <> TStringGrid) do
  begin
    if lClass.ClassNameIs('TAdvStringGrid') and SameText(lClass.UnitName, 'AdvGrid') then
    begin
      Exit(True);
    end;
    lClass := lClass.ClassParent;
  end;
  Result := False;
end;

class function TAccessibilityGridText.IsTmsInplaceEditor(aEditor: TInplaceEdit): Boolean;
var
  lGrid: TStringGrid;
begin
  if not Assigned(gTmsGridCellMask) or not (aEditor.Parent is TStringGrid) then
  begin
    Exit(False);
  end;
  lGrid := aEditor.Parent as TStringGrid;
  Result := IsTmsGrid(lGrid) and
    (TAccessibilityDrawGridAccess(lGrid).InplaceEditor = aEditor); //PALOFF STWA6 access class preserves the runtime type
end;

class function TAccessibilityGridText.UsesTmsMaskPolicy(aGrid: TStringGrid): Boolean;
begin
  Result := Assigned(gTmsGridCellMask) and IsTmsGrid(aGrid);
end;

class function TAccessibilityGridText.StorageColumn(aGrid: TStringGrid; aDisplayCol: Integer): Integer;
begin
  Result := aDisplayCol;
  if UsesTmsMaskPolicy(aGrid) then
  begin
    Result := gTmsGridStorageColumn(aGrid, aDisplayCol);
  end;
end;

function GridHeaderNeedsTmsMaskPolicy(aGrid: TStringGrid; aCol, aRow: Integer): Boolean;
var
  lDeclaration: TGridHeaderDeclaration;
  lPosition: Integer;
begin
  Result := False;
  if not TAccessibilityGridText.IsTmsGrid(aGrid) then
  begin
    Exit;
  end;
  lDeclaration := FindGridHeaderDeclaration(aGrid);
  Result := (lDeclaration <> nil) and
    (((aRow < aGrid.FixedRows) and TArray.BinarySearch<Integer>(lDeclaration.HeaderRows, aRow, lPosition)) or
    ((aCol < aGrid.FixedCols) and TArray.BinarySearch<Integer>(lDeclaration.HeaderColumns, aCol, lPosition)));
end;

class function TAccessibilityGridText.CellIsMasked(aGrid: TStringGrid; aStoredCol, aRow: Integer): Boolean;
begin
  if aGrid = nil then
  begin
    Exit(False);
  end;
  if UsesTmsMaskPolicy(aGrid) then
  begin
    Exit(gTmsGridCellMask(aGrid, aStoredCol, aRow));
  end;
  // The optional TMS unit supplies the vendor policy. Suppress newly declared headings when it is unavailable.
  Result := GridHeaderNeedsTmsMaskPolicy(aGrid, aStoredCol, aRow) or
    ((aStoredCol = aGrid.Col) and GridEditorIsMasked(aGrid, aRow));
end;

function StringGridCellDescriptionIsMasked(aGrid: TStringGrid; aCol, aRow: Integer): Boolean;
begin
  // Without the TMS policy a callback's arbitrary cell description cannot be classified.
  Result := (TAccessibilityGridText.IsTmsGrid(aGrid) and not TAccessibilityGridText.UsesTmsMaskPolicy(aGrid)) or
    TAccessibilityGridText.CellIsMasked(aGrid, aCol, aRow);
end;

class function TAccessibilityGridText.ReadCellText(aGrid: TStringGrid; aStoredCol, aRow: Integer;
  aAllowMasked: Boolean): string;
begin
  Result := '';
  if TAccessibilityEditProtection.CanReadMaskedText(aAllowMasked) or not CellIsMasked(aGrid, aStoredCol, aRow) then
  begin
    Result := aGrid.Cells[aStoredCol, aRow];
  end;
end;

class function TAccessibilityGridText.HintCellIsMasked(aGrid: TStringGrid; const aCursorPos: TPoint): Boolean;
var
  lCol: Integer;
  lRow: Integer;
begin
  aGrid.MouseToCell(aCursorPos.X, aCursorPos.Y, lCol, lRow);
  Result := (lCol >= 0) and (lRow >= 0) and CellIsMasked(aGrid, StorageColumn(aGrid, lCol), lRow);
end;

class procedure TAccessibilityGridText.RegisterTmsMaskPolicy(aPolicy: TAccessibilityTmsGridCellMask;
  aStorageColumn: TAccessibilityTmsGridStorageColumn);
begin
  gTmsGridCellMask := aPolicy;
  gTmsGridStorageColumn := aStorageColumn;
end;

function TAccessibilityGridCellProvider.BoundaryMessageIsProtected: Boolean;
begin
  Result := not TAccessibilityEditProtection.ProcessAllowsReadback and CellIsMasked;
end;

function TAccessibilityGridCellProvider.HasMaskedCellValue: Boolean;
begin
  Result := not IsDisconnected and CellIsMasked;
end;

function TAccessibilityGridCellProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  if (aPatternId = UIA_ValuePatternId) and HasMaskedCellValue then
  begin
    Exit(Self as IValueProvider);
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TAccessibilityGridCellProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
var
  lValue: string;
begin
  Result := True;
  case aPropertyId of
    UIA_NamePropertyId:
      aValue := ReadCellText(False);
    UIA_IsPasswordPropertyId:
      aValue := CellIsMasked;
    UIA_ValueValuePropertyId:
      begin
        Result := TryGetValueText(lValue);
        if Result then
        begin
          aValue := lValue;
        end;
      end;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

function TAccessibilityGridCellProvider.Get_IsReadOnly(out aRetVal: BOOL): HResult;
begin
  aRetVal := True;
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  Result := S_OK;
end;

function TAccessibilityGridCellProvider.Get_Value(out aRetVal: WideString): HResult;
begin
  aRetVal := '';
  try
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;
    aRetVal := ReadCellText(False);
    Result := S_OK;
  except
    ReportBoundaryException('UIA Get_Value', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityGridCellProvider.SetValue(aValue: PWideChar): HResult;
begin
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  Result := UIA_E_NOTSUPPORTED;
end;

function TAccessibilityGridCellProvider.TryGetValueText(out aValue: string): Boolean;
begin
  aValue := '';
  Result := HasMaskedCellValue;
  if Result and not IsDisconnected then
  begin
    aValue := ReadCellText(False);
  end;
end;

function GridRowIsMasked(aGrid: TDrawGrid; aRow: Integer; aProvider: TAccessibilityProviderNode): Boolean;
var
  lCol: Integer;
  lHeaderRow: Integer;
  lIncludeHeaders: Boolean;
  lLastCol: Integer;
  lStringGrid: TStringGrid;

  function CellCouldSupplyName(aCol: Integer): Boolean;
  begin
    Result := TAccessibilityGridText.CellIsMasked(lStringGrid, aCol, aRow) or aProvider.IsDisconnected or
      (lIncludeHeaders and TAccessibilityGridText.CellIsMasked(lStringGrid, aCol, lHeaderRow));
  end;

begin
  if not (aGrid is TStringGrid) then
  begin
    Exit(GridEditorIsMasked(aGrid, aRow));
  end;
  lStringGrid := aGrid as TStringGrid;
  if not TAccessibilityGridText.UsesTmsMaskPolicy(lStringGrid) then
  begin
    Exit(GridEditorIsMasked(aGrid, aRow));
  end;

  lHeaderRow := Pred(aGrid.FixedRows);
  lIncludeHeaders := GridRowHasVisibleHeader(lStringGrid, aRow);
  for lCol := 0 to Pred(aGrid.FixedCols) do
  begin
    if CellCouldSupplyName(lCol) then
    begin
      Exit(True);
    end;
  end;
  lLastCol := Min(Pred(aGrid.ColCount), aGrid.LeftCol + Max(0, aGrid.VisibleColCount) + 1);
  for lCol := Max(aGrid.FixedCols, aGrid.LeftCol) to lLastCol do
  begin
    if CellCouldSupplyName(lCol) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function GridRowAccessibleText(aGrid: TDrawGrid; aRow: Integer; aProvider: TAccessibilityProviderNode): string;
type
  TCellText = record
    Col: Integer;
    Text: string;
    Heading: string;
  end;
var
  lCellProbeCount: Integer;
  lCells: TArray<TCellText>;
  lCol: Integer;
  lCount: Integer;
  lFixedColCount: Integer;
  lFirstScrollableCol: Integer;
  lHeaderProbeCount: Integer;
  lHeaderRow: Integer;
  lIndex: Integer;
  lLastScrollableCol: Integer;
  lMetricsEnabled: Boolean;
  lSize: TSize;
  lStopwatch: TStopwatch;
  lStringGrid: TStringGrid;
  lUseHeaderFormat: Boolean;

  procedure CollectCell(aCol: Integer);
  begin
    Inc(lCellProbeCount);
    if not GridCellIsVisible(lStringGrid, aCol, aRow) then
    begin
      Exit;
    end;
    lCells[lCount].Col := aCol;
    lCells[lCount].Text := TAccessibilityText.Clean(lStringGrid.Cells[aCol, aRow]);
    if (lHeaderRow >= 0) and (aRow > lHeaderRow) then
    begin
      lCells[lCount].Heading := TAccessibilityText.Clean(lStringGrid.Cells[aCol, lHeaderRow]);
      lUseHeaderFormat := lUseHeaderFormat or (lCells[lCount].Heading <> '');
    end;
    Inc(lCount);
  end;

begin
  Result := '';
  if aProvider.IsDisconnected or not (aGrid is TStringGrid) or not aGrid.HandleAllocated or
    (aRow < 0) or (aRow >= aGrid.RowCount) then
  begin
    Exit;
  end;

  lCellProbeCount := 0;
  lHeaderProbeCount := 0;
  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;

  lStringGrid := aGrid as TStringGrid;
  lHeaderRow := Pred(aGrid.FixedRows);
  lSize := TSize.Create(aGrid.ColCount, aGrid.RowCount);
  lFixedColCount := Min(aGrid.FixedCols, aGrid.ColCount); //PALOFF WARN52 same-width bounded count
  lFirstScrollableCol := Max(lFixedColCount, aGrid.LeftCol);
  lLastScrollableCol := Min(Pred(aGrid.ColCount), lFirstScrollableCol + Max(0, aGrid.VisibleColCount) + 1);
  lCount := 0;
  lUseHeaderFormat := False;
  SetLength(lCells, lFixedColCount + Max(0, lLastScrollableCol - lFirstScrollableCol + 1));
  try
    for lCol := 0 to Pred(lFixedColCount) do
    begin
      CollectCell(lCol);
    end;
    for lCol := lFirstScrollableCol to lLastScrollableCol do
    begin
      CollectCell(lCol);
    end;

    for lIndex := 0 to Pred(lCount) do
    begin
      if lCells[lIndex].Text = '' then
      begin
        Continue;
      end;
      lCol := lCells[lIndex].Col;
      if not TAccessibilityEditProtection.ProcessAllowsReadback and
        TAccessibilityGridText.CellIsMasked(lStringGrid, lCol, aRow) then
      begin
        lCells[lIndex].Text := '';
      end;
      if not GridNameSourceCurrent(aGrid, aProvider, lSize) then
      begin
        Exit;
      end;
      if lUseHeaderFormat and (lCells[lIndex].Text <> '') then
      begin
        Inc(lHeaderProbeCount);
        if not TAccessibilityEditProtection.ProcessAllowsReadback and
          TAccessibilityGridText.CellIsMasked(lStringGrid, lCol, lHeaderRow) then
        begin
          lCells[lIndex].Heading := '';
        end;
        if not GridNameSourceCurrent(aGrid, aProvider, lSize) then
        begin
          Exit;
        end;
      end;
    end;

    for lIndex := 0 to Pred(lCount) do
    begin
      if (lCells[lIndex].Text = '') or not GridCellIsVisible(aGrid, lCells[lIndex].Col, aRow) then
      begin
        Continue;
      end;
      if Result <> '' then
      begin
        if lUseHeaderFormat then
        begin
          Result := Result + sLineBreak + sLineBreak;
        end else begin
          Result := Result + ', ';
        end;
      end;
      if lCells[lIndex].Heading <> '' then
      begin
        Result := Result + lCells[lIndex].Heading + ': ';
      end;
      Result := Result + lCells[lIndex].Text;
    end;
  finally
    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordStringGridRowText(lCellProbeCount, lHeaderProbeCount, lStopwatch.ElapsedTicks);
    end;
  end;
end;

procedure IncludeGridRowBoundsCell(aGrid: TDrawGrid; aRow: Integer; aCol: Integer; var aLeft: Integer;
  var aRight: Integer; var aTop: Integer; var aHeight: Integer; var aVisibleCellFound: Boolean;
  aMetricsEnabled: Boolean; var aCellProbeCount: Integer);
var
  lCellRect: TRect;
begin
  if aMetricsEnabled then
  begin
    Inc(aCellProbeCount);
  end;

  if TryGetVisibleGridCellRect(aGrid, aCol, aRow, lCellRect) then
  begin
    aLeft := Min(aLeft, lCellRect.Left);
    aRight := Max(aRight, lCellRect.Right);
    if not aVisibleCellFound then
    begin
      aTop := lCellRect.Top;
      aHeight := lCellRect.Height;
    end;
    aVisibleCellFound := True;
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

function LookupRttiProperty(aObject: TObject; const aPropertyName: string): PPropInfo; forward;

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

function ControlIsInActiveVisibleTree(aControl: TControl): Boolean;
var
  lControl: TControl;
  lTabSheet: TTabSheet;
begin
  TAccessibilityDiagnostics.RecordActiveVisibleTreeProbe;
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

threadvar
  gGridPreparationClock: TAccessibilityGridClock;
  gGridSelectionEventPause: TGridSelectionEventPause;

constructor TGridSelectionEventPause.Create(const aGrids: TArray<TWinControl>);
begin
  inherited Create;
  fGrids := aGrids;
  fPrevious := gGridSelectionEventPause;
  gGridSelectionEventPause := Self;
end;

destructor TGridSelectionEventPause.Destroy;
begin
  gGridSelectionEventPause := fPrevious;
  inherited;
end;

class function TAccessibilityGridSelectionEvents.Pause(aGrid, aPeer: TWinControl): IInterface;
begin
  Result := Pause([aGrid, aPeer]);
end;

class function TAccessibilityGridSelectionEvents.Pause(const aGrids: TArray<TWinControl>): IInterface;
begin
  Result := TGridSelectionEventPause.Create(aGrids);
end;

class function TAccessibilityGridSelectionEvents.IsPaused(aGrid: TWinControl): Boolean;
var
  lGrid: TWinControl;
  lPause: TGridSelectionEventPause;
begin
  if aGrid <> nil then
  begin
    lPause := gGridSelectionEventPause;
    while lPause <> nil do
    begin
      for lGrid in lPause.fGrids do
      begin
        if lGrid = aGrid then
        begin
          Exit(True);
        end;
      end;
      lPause := lPause.fPrevious;
    end;
  end;
  Result := False;
end;

class function TAccessibilityVclAdapters.ControlActionIsReachable(aControl: TControl): Boolean;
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

function WindowOwnsFocus(aWindow: HWND): Boolean;
var
  lFocus: HWND;
begin
  lFocus := GetFocus;
  Result := (lFocus <> 0) and ((lFocus = aWindow) or IsChild(aWindow, lFocus));
end;

class function TAccessibilityVclAdapters.ShouldRetainGridChildren(aGrid: TWinControl): Boolean;
begin
  // VCL marks a window recreation on the control and its descendants. A detach must still prune children.
  Result := (aGrid <> nil) and (aGrid.Parent <> nil) and not aGrid.HandleAllocated and
    (csRecreating in aGrid.ControlState);
end;

class function TAccessibilityVclAdapters.WindowControlOwnsFocus(aControl: TWinControl): Boolean;
begin
  Result := (aControl <> nil) and aControl.HandleAllocated and WindowOwnsFocus(aControl.Handle);
end;

class function TAccessibilityVclAdapters.SetHostedGridFocus(aGrid: TWinControl): HResult;
var
  lParent: TWinControl;
  lWindow: HWND;
begin
  if aGrid = nil then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  if not aGrid.Enabled then
  begin
    Exit(UIA_E_ELEMENTNOTENABLED);
  end;
  if not ControlActionIsReachable(aGrid) then
  begin
    lParent := aGrid.Parent;
    while lParent <> nil do
    begin
      if not lParent.Enabled then
      begin
        Exit(UIA_E_ELEMENTNOTENABLED);
      end;
      lParent := lParent.Parent;
    end;
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  if not aGrid.TabStop then
  begin
    Exit(UIA_E_NOTSUPPORTED);
  end;

  lWindow := aGrid.Handle;
  if not WindowOwnsFocus(lWindow) then
  begin
    try
      aGrid.SetFocus;
    except
      on E: Exception do
      begin
        // Translate application focus exceptions at the UI Automation boundary.
        TAccessibilityDiagnostics.LogBoundaryException('Hosted grid SetFocus', E,
          TAccessibilityEditProtection.BoundaryMessageIsProtected(FindControl(lWindow)));
        Exit(E_FAIL);
      end;
    end;
  end;

  // An application focus handler can redirect the transfer or destroy the target.
  if not WindowOwnsFocus(lWindow) then
  begin
    Exit(E_FAIL);
  end;
  Result := S_OK;
end;

function GridRowIsVisible(aGrid: TDrawGrid; aRow: Integer): Boolean;
var
  lCol: Integer;
  lFirstScrollableCol: Integer;
  lFixedColCount: Integer;
  lLastScrollableCol: Integer;
begin
  Result := False;
  if (aGrid = nil) or not aGrid.HandleAllocated or not ControlIsInActiveVisibleTree(aGrid) or
    (aRow < 0) or (aRow >= aGrid.RowCount) then
  begin
    Exit;
  end;

  if aGrid.RowHeights[aRow] < 0 then
  begin
    Exit(False);
  end;

  lFixedColCount := Min(aGrid.FixedCols, aGrid.ColCount); //PALOFF WARN52 same-width bounded count
  for lCol := 0 to Pred(lFixedColCount) do
  begin
    if GridCellIsVisible(aGrid, lCol, aRow) then
    begin
      Exit(True);
    end;
  end;

  if aGrid.ColCount <= 0 then
  begin
    Exit;
  end;

  lFirstScrollableCol := EnsureRange(aGrid.LeftCol, 0, Pred(aGrid.ColCount));
  lLastScrollableCol := Min(Pred(aGrid.ColCount), lFirstScrollableCol + Max(0, aGrid.VisibleColCount) + 1);
  for lCol := lFirstScrollableCol to lLastScrollableCol do
  begin
    if (lCol >= lFixedColCount) and GridCellIsVisible(aGrid, lCol, aRow) then
    begin
      Exit(True);
    end;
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

function HasUsefulTextProperty(aControl: TControl; const aPropertyName: string): Boolean;
var
  lText: string;
begin
  lText := ReadStringProperty(aControl, aPropertyName);
  Result := (lText <> '') and not TAccessibilityText.IsIconFontOnly(lText);
end;

function HasUsefulExplicitText(aControl: TControl): Boolean;
var
  lAction: TObject;
  lHelpText: string;
  lHint: string;
  lHintName: string;
begin
  Result := False;
  if aControl = nil then
  begin
    Exit;
  end;

  if HasUsefulTextProperty(aControl, 'Caption') or HasUsefulTextProperty(aControl, 'Text') then
  begin
    Exit(True);
  end;

  lHint := aControl.Hint;
  if lHint <> '' then
  begin
    TAccessibilityText.SplitHint(TAccessibilityText.Clean(lHint), lHintName, lHelpText);
    if (lHintName <> '') or (lHelpText <> '') then
    begin
      Exit(True);
    end;
  end;

  lAction := TAccessibilityVclControlAccess(aControl).Action;
  if lAction is TContainedAction then
  begin
    if (TAccessibilityText.Clean(TContainedAction(lAction).Caption) <> '') or //PALOFF STWA5 guarded by is TContainedAction
      (TAccessibilityText.Clean(TContainedAction(lAction).Hint) <> '') then
    begin
      Exit(True);
    end;
  end;

  Result := HasUsefulTextProperty(aControl, 'AccessibleName');
end;

function FallbackHasUsefulExplicitText(aControl: TControl; const aFallback: TAccessibilityTextInfo): Boolean;
var
  lControlName: string;
begin
  Result := False;
  if aControl = nil then
  begin
    Exit;
  end;

  if aFallback.HelpText <> '' then
  begin
    Exit(True);
  end;

  if (aFallback.Name = '') or TAccessibilityText.IsIconFontOnly(aFallback.Name) then
  begin
    Exit;
  end;

  lControlName := TAccessibilityText.Clean(aControl.Name);
  Result := not SameText(aFallback.Name, lControlName);
end;

function HasAccessibleDescendant(aControl: TWinControl): Boolean;
var
  i: Integer;
  lChild: TControl;
begin
  Result := False;
  for i := 0 to Pred(aControl.ControlCount) do
  begin
    lChild := aControl.Controls[i];
    if HasUsefulExplicitText(lChild) then
    begin
      Exit(True);
    end;

    if (lChild is TWinControl) and HasAccessibleDescendant(TWinControl(lChild)) then
    begin
      Exit(True);
    end;
  end;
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

function ShouldConstructInitialChildren(aControl: TControl): Boolean;
var
  lTabSheet: TTabSheet;
begin
  Result := True;
  if aControl is TTabSheet then
  begin
    lTabSheet := TTabSheet(aControl);
    Result := (lTabSheet.PageControl = nil) or (lTabSheet.PageControl.ActivePage = lTabSheet);
  end;
end;

function CreateProviderForNode(const aNode: IAccessibilityScanNode; const aRegistry: IAccessibilityAdapterRegistry;
  var aNextRuntimeId: Integer; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
var
  lAdapter: IAccessibilityControlAdapter;
  lProviderAdapter: IAccessibilityVclProviderAdapter;
begin
  Inc(aNextRuntimeId);
  if aRegistry <> nil then
  begin
    lAdapter := aRegistry.ResolveAdapter(aNode.Control);
    if Supports(lAdapter, IAccessibilityVclProviderAdapter, lProviderAdapter) then
    begin
      Exit(lProviderAdapter.CreateProvider(aNode.Control, aNextRuntimeId, aNode.Name, aNode.HelpText, aApi));
    end;
  end;

  if (lAdapter = nil) and TAccessibilityVclAdapters.HasDrawGridCellDescription(aNode.Control) then
  begin
    Exit(TAccessibilityStringGridProvider.Create(aNode.Control as TDrawGrid, aNextRuntimeId, aNode.Name,
      aNode.HelpText, aApi) as IAccessibilityProviderNode);
  end;

  Result := TAccessibilityVclControlProvider.Create(aNode.Control, [aNextRuntimeId], ControlTypeFor(aNode.Control),
    aNode.Name, aNode.HelpText, aApi) as IAccessibilityProviderNode;
end;

procedure AddProviderChildren(const aProvider: IAccessibilityProviderNode; const aScanNode: IAccessibilityScanNode;
  const aRegistry: IAccessibilityAdapterRegistry; var aNextRuntimeId: Integer; const aApi: IAccessibilityUiaApi;
  const aRootProvider: IAccessibilityVclRootProvider);
var
  i: Integer;
  lChildHitTestRoot: IRawElementProviderFragmentRoot;
  lChildManagesOwnTree: Boolean;
  lChildProvider: IAccessibilityProviderNode;
begin
  for i := 0 to Pred(aScanNode.ChildCount) do
  begin
    lChildProvider := CreateProviderForNode(aScanNode.Child(i), aRegistry, aNextRuntimeId, aApi);
    aProvider.AddChild(lChildProvider);
    if aRootProvider <> nil then
    begin
      aRootProvider.RegisterControlProvider(aScanNode.Child(i).Control, lChildProvider.FragmentProvider);
    end;

    lChildManagesOwnTree := Supports(lChildProvider.RawElementProvider, IRawElementProviderFragmentRoot,
      lChildHitTestRoot);
    if (aRootProvider <> nil) and lChildManagesOwnTree then
    begin
      aRootProvider.AddHitTestRoot(lChildHitTestRoot);
    end;

    if not lChildManagesOwnTree and ShouldConstructInitialChildren(aScanNode.Child(i).Control) then
    begin
      AddProviderChildren(lChildProvider, aScanNode.Child(i), aRegistry, aNextRuntimeId, aApi, aRootProvider);
    end;
  end;
end;

procedure AddLabeledByRelationship(const aScanNode: IAccessibilityScanNode;
  const aLookup: IAccessibilityVclProviderLookup);
var
  lInputNode: IAccessibilityProviderNode;
  lInputNodeInternal: IAccessibilityProviderNodeInternal;
  lInputProvider: IRawElementProviderSimple;
  lLabelControl: TControl;
  lLabelProvider: IRawElementProviderSimple;
  lRelationship: IAccessibilityScanNodeLabelRelationship;
  lValue: OleVariant;
begin
  if not Supports(aScanNode, IAccessibilityScanNodeLabelRelationship, lRelationship) then
  begin
    Exit;
  end;

  lLabelControl := lRelationship.AssociatedLabelControl;
  if (lLabelControl = nil) or (lLabelControl = aScanNode.Control) or
    not aLookup.TryFindProviderForControl(aScanNode.Control, lInputProvider) or
    not Supports(lInputProvider, IAccessibilityProviderNode, lInputNode) or
    not aLookup.TryFindProviderForControl(lLabelControl, lLabelProvider) then
  begin
    Exit;
  end;

  if Supports(lInputNode, IAccessibilityProviderNodeInternal, lInputNodeInternal) and
    (lInputNodeInternal.ProviderObject is TAccessibilityVclControlProvider) then
  begin
    TAccessibilityVclControlProvider(lInputNodeInternal.ProviderObject).SetLabeledByProvider(lLabelProvider);
  end else begin
    lValue := lLabelProvider as IUnknown;
    lInputNode.SetProperty(UIA_LabeledByPropertyId, lValue);
  end;
end;

procedure AddLabeledByRelationships(const aTree: IAccessibilityScanTree;
  const aLookup: IAccessibilityVclProviderLookup);
var
  i: Integer;
  lNodes: TArray<IAccessibilityScanNode>;
begin
  if (aTree = nil) or (aLookup = nil) then
  begin
    Exit;
  end;

  lNodes := aTree.FlattenedNodes;
  for i := 0 to High(lNodes) do
  begin
    AddLabeledByRelationship(lNodes[i], aLookup);
  end;
end;

function TExplicitTextAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if FallbackHasUsefulExplicitText(aControl, aFallback) or HasUsefulExplicitText(aControl) then
  begin
    Result := TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText);
  end else begin
    Result := TAccessibilityControlInfo.Omit;
  end;
end;

function TPanelAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if FallbackHasUsefulExplicitText(aControl, aFallback) or HasUsefulExplicitText(aControl) then
  begin
    Exit(TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText));
  end;

  Result := TAccessibilityControlInfo.Omit;
end;

function TNamedContainerAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if FallbackHasUsefulExplicitText(aControl, aFallback) or HasUsefulExplicitText(aControl) then
  begin
    Exit(TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText));
  end;

  if (aControl is TWinControl) and HasAccessibleDescendant(TWinControl(aControl)) then
  begin
    Exit(TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText));
  end;

  Result := TAccessibilityControlInfo.Omit;
end;

function TStringGridAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if aControl is TStringGrid then
  begin
    Result := TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText);
  end else begin
    Result := TAccessibilityControlInfo.Omit;
  end;
end;

function TStringGridAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityStringGridProvider.Create(aControl as TStringGrid, aRuntimeId, aName, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

function TMemoAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if (aControl is TCustomMemo) and ((aFallback.Name <> '') or (aFallback.HelpText <> '') or
    TAccessibilityEditProtection.IsMasked(aControl) or
    (TCustomMemo(aControl).HandleAllocated and (TCustomMemo(aControl).Lines.Count > 0)) or
    (not TCustomMemo(aControl).HandleAllocated and (aControl.GetTextLen > 0))) then
  begin
    Result := TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText);
  end else begin
    Result := TAccessibilityControlInfo.Omit;
  end;
end;

function TMemoAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityMemoProvider.Create(aControl as TCustomMemo, aRuntimeId, aName, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

function TListBoxAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if (aControl is TCustomListBox) and ((aFallback.Name <> '') or (aFallback.HelpText <> '') or
    (TCustomListBox(aControl).HandleAllocated and (TCustomListBox(aControl).Items.Count > 0))) then
  begin
    Result := TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText);
  end else begin
    Result := TAccessibilityControlInfo.Omit;
  end;
end;

function TListBoxAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityListBoxProvider.Create(aControl as TCustomListBox, aRuntimeId, aName, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

function TStatusBarAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
var
  lStatusText: string;
begin
  if aControl is TCustomStatusBar then
  begin
    lStatusText := StatusBarAccessibleText(TCustomStatusBar(aControl));
    if lStatusText <> '' then
    begin
      Exit(TAccessibilityControlInfo.Include(aControl, lStatusText, aFallback.HelpText));
    end;

    if (aFallback.Name <> '') or (aFallback.HelpText <> '') then
    begin
      Exit(TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText));
    end;
  end;

  Result := TAccessibilityControlInfo.Omit;
end;

function TStatusBarAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityStatusBarProvider.Create(aControl as TCustomStatusBar, [aRuntimeId], aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

type
  THitTestCandidates = record
    TabHeader: IRawElementProviderFragment;
    VisibleControl: IRawElementProviderFragment;
  end;

var
  gVclAdapterRttiPropertyCache: TVclAdapterRttiPropertyCache;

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

class procedure TAccessibilityVclAdaptersInternals.ResetProcessCaches;
begin
  // Test hook: forget the per-class published property lookups so a test leaves the cache as it found it. The cache
  // is keyed by class and rebuilt on demand; production code never calls this.
  if gVclAdapterRttiPropertyCache <> nil then
  begin
    gVclAdapterRttiPropertyCache.Clear;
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

function TAccessibilityVclFormProviderRoot.AddMissingProviderChildren(
  const aParentProvider: IAccessibilityProviderNode; const aScanNode: IAccessibilityScanNode;
  aConstructedPathsOnly: Boolean): Boolean;
var
  i: Integer;
  lChildHitTestRoot: IRawElementProviderFragmentRoot;
  lChildManagesOwnTree: Boolean;
  lChildProvider: IAccessibilityProviderNode;
  lCurrentIndex: Integer;
  lHierarchy: IAccessibilityProviderHierarchyInternal;
  lParentHierarchy: IAccessibilityProviderHierarchyInternal;
begin
  Result := False;
  if not Supports(aParentProvider, IAccessibilityProviderHierarchyInternal, lParentHierarchy) then
  begin
    raise EInvalidOperation.Create('Provider parent does not support hierarchy reconciliation.');
  end;
  for i := 0 to Pred(aScanNode.ChildCount) do
  begin
    if aConstructedPathsOnly and not ScanNodeContainsConstructedProvider(aScanNode.Child(i)) then
    begin
      Continue;
    end;
    if not fProviderNodesByControl.TryGetValue(Pointer(aScanNode.Child(i).Control), lChildProvider) or
      (lChildProvider = nil) or lChildProvider.IsDisconnected or
      ((aScanNode.Child(i).Control is TDrawGrid) and not (aScanNode.Child(i).Control is TStringGrid) and
        ((fRegistry = nil) or (fRegistry.ResolveAdapter(aScanNode.Child(i).Control) = nil)) and
        (TAccessibilityVclAdapters.HasDrawGridCellDescription(aScanNode.Child(i).Control) <>
          TAccessibilityVclAdapters.UsesStringGridProvider(lChildProvider.RawElementProvider))) then
    begin
      if lChildProvider <> nil then
      begin
        if Supports(lChildProvider.RawElementProvider, IRawElementProviderFragmentRoot, lChildHitTestRoot) then
        begin
          fHitTestRoots.Remove(lChildHitTestRoot);
        end;
        if Supports(lChildProvider, IAccessibilityProviderHierarchyInternal, lHierarchy) then
        begin
          lHierarchy.DetachFromParent(True);
        end;
      end;
      lChildProvider := CreateProviderForNode(aScanNode.Child(i), fRegistry, fNextRuntimeId, fRuntimeApi);
      lParentHierarchy.InsertChildAt(i, lChildProvider);
      RegisterControlProvider(aScanNode.Child(i).Control, lChildProvider.FragmentProvider);
      lChildManagesOwnTree := Supports(lChildProvider.RawElementProvider,
        IRawElementProviderFragmentRoot, lChildHitTestRoot);
      if lChildManagesOwnTree then
      begin
        AddHitTestRoot(lChildHitTestRoot);
      end;
      Result := True;
    end else begin
      lChildManagesOwnTree := Supports(lChildProvider.RawElementProvider,
        IRawElementProviderFragmentRoot, lChildHitTestRoot);
      lCurrentIndex := lParentHierarchy.ChildIndexOf(lChildProvider);
      if lCurrentIndex <> i then
      begin
        if not Supports(lChildProvider, IAccessibilityProviderHierarchyInternal, lHierarchy) then
        begin
          raise EInvalidOperation.Create('Provider node does not support hierarchy reconciliation.');
        end;
        lHierarchy.DetachFromParent(False);
        lParentHierarchy.InsertChildAt(i, lChildProvider);
        Result := True;
      end;
    end;

    if not lChildManagesOwnTree and ShouldReconcileChildren(aScanNode.Child(i).Control) then
    begin
      Result := AddMissingProviderChildren(lChildProvider, aScanNode.Child(i), aConstructedPathsOnly) or Result;
    end else if not lChildManagesOwnTree and
      ScanNodeContainsConstructedProvider(aScanNode.Child(i)) then
    begin
      Result := AddMissingProviderChildren(lChildProvider, aScanNode.Child(i), True) or Result;
    end;
  end;
end;

function TAccessibilityVclFormProviderRoot.ScanNodeContainsConstructedProvider(
  const aScanNode: IAccessibilityScanNode): Boolean;
var
  i: Integer;
  lProvider: IAccessibilityProviderNode;
begin
  if fProviderNodesByControl.TryGetValue(Pointer(aScanNode.Control), lProvider) and
    (lProvider <> nil) and not lProvider.IsDisconnected then
  begin
    Exit(True);
  end;
  for i := 0 to Pred(aScanNode.ChildCount) do
  begin
    if ScanNodeContainsConstructedProvider(aScanNode.Child(i)) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

procedure TAccessibilityVclFormProviderRoot.RememberInitiallyMaterializedTabSheets(
  const aScanNode: IAccessibilityScanNode);
var
  i: Integer;
  lTabSheet: TTabSheet;
begin
  for i := 0 to Pred(aScanNode.ChildCount) do
  begin
    if aScanNode.Child(i).Control is TTabSheet then
    begin
      lTabSheet := TTabSheet(aScanNode.Child(i).Control);
      if (lTabSheet.PageControl = nil) or (lTabSheet.PageControl.ActivePage = lTabSheet) then
      begin
        fMaterializedTabSheets.Add(Pointer(lTabSheet));
      end;
    end;
    RememberInitiallyMaterializedTabSheets(aScanNode.Child(i));
  end;
end;

procedure TAccessibilityVclFormProviderRoot.CollectScanControls(const aScanNode: IAccessibilityScanNode;
  aControls: THashSet<Pointer>);
var
  i: Integer;
begin
  for i := 0 to Pred(aScanNode.ChildCount) do
  begin
    aControls.Add(Pointer(aScanNode.Child(i).Control));
    CollectScanControls(aScanNode.Child(i), aControls);
  end;
end;

procedure TAccessibilityVclFormProviderRoot.AddHitTestRoot(const aRoot: IRawElementProviderFragmentRoot);
begin
  if aRoot <> nil then
  begin
    fHitTestRoots.Add(aRoot);
  end;
end;

constructor TAccessibilityVclFormProviderRoot.Create(aForm: TCustomForm;
  const aRegistry: IAccessibilityAdapterRegistry; const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode([1], TAccessibilityScanner.AllocatedControlHandle(aForm), aApi, aForm);
  SetOverrideNativeProvider(True);
  fForm := aForm;
  fRegistry := aRegistry;
  fRuntimeApi := aApi;
  fHitTestRoots := TList<IRawElementProviderFragmentRoot>.Create;
  fMaterializedTabSheets := THashSet<Pointer>.Create;
  fNextRuntimeId := 1;
  fProviderNodesByControl := TDictionary<Pointer, IAccessibilityProviderNode>.Create;
  fProvidersByControl := TDictionary<Pointer, IRawElementProviderFragment>.Create;
end;

destructor TAccessibilityVclFormProviderRoot.Destroy;
begin
  fProvidersByControl.Free;
  fProviderNodesByControl.Free;
  fHitTestRoots.Free;
  fMaterializedTabSheets.Free;
  inherited Destroy;
end;

function TAccessibilityVclFormProviderRoot.ShouldReconcileChildren(aControl: TControl): Boolean;
var
  lTabSheet: TTabSheet;
begin
  Result := True;
  if aControl is TTabSheet then
  begin
    lTabSheet := TTabSheet(aControl);
    if (lTabSheet.PageControl = nil) or (lTabSheet.PageControl.ActivePage = lTabSheet) then
    begin
      fMaterializedTabSheets.Add(Pointer(lTabSheet));
    end;
    Result := fMaterializedTabSheets.Contains(Pointer(lTabSheet));
  end;
end;

function TAccessibilityVclFormProviderRoot.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
begin
  if aPropertyId = UIA_NamePropertyId then
  begin
    aValue := TAccessibilityText.Clean(fForm.Caption);
    Exit(True);
  end;
  if aPropertyId = UIA_HelpTextPropertyId then
  begin
    aValue := TAccessibilityTextExtractor.Extract(fForm).HelpText;
    Exit(True);
  end;

  Result := inherited DoGetPropertyValue(aPropertyId, aValue);
end;

procedure TAccessibilityVclFormProviderRoot.RegisterControlProvider(aControl: TControl;
  const aProvider: IRawElementProviderFragment);
var
  lNode: IAccessibilityProviderNode;
  lNodeInternal: IAccessibilityProviderNodeInternal;
begin
  if (aControl <> nil) and (aProvider <> nil) then
  begin
    if (aControl is TPageControl) or (aControl is TTabSheet) then
    begin
      fHasPageControls := True;
    end;
    fProvidersByControl.AddOrSetValue(Pointer(aControl), aProvider);
    if Supports(aProvider, IAccessibilityProviderNode, lNode) then
    begin
      fProviderNodesByControl.AddOrSetValue(Pointer(aControl), lNode);
      if not Supports(lNode, IAccessibilityProviderNodeInternal, lNodeInternal) or
        not (lNodeInternal.ProviderObject is TAccessibilityVclControlProvider) then
      begin
        fHasCustomProviders := True;
      end;
    end else begin
      fHasCustomProviders := True;
    end;
  end;
end;

procedure TAccessibilityVclFormProviderRoot.ReconcileLabeledByRelationships(
  const aTree: IAccessibilityScanTree);
var
  lControl: TControl;
  lControlProvider: TAccessibilityVclControlProvider;
  lLabelControl: TControl;
  lLabelNode: IAccessibilityProviderNode;
  lLabelProvider: IRawElementProviderSimple;
  lNewValue: OleVariant;
  lNode: IAccessibilityProviderNode;
  lNodeInternal: IAccessibilityProviderNodeInternal;
  lOldProvider: IRawElementProviderSimple;
  lOldValue: OleVariant;
  lPair: TPair<Pointer, IAccessibilityProviderNode>;
  lRelationship: IAccessibilityScanNodeLabelRelationship;
  lScanNode: IAccessibilityScanNode;
begin
  if (aTree = nil) or IsDisconnected then
  begin
    Exit;
  end;

  for lPair in fProviderNodesByControl do
  begin
    lControl := TControl(lPair.Key);
    lNode := lPair.Value;
    if not Supports(lNode, IAccessibilityProviderNodeInternal, lNodeInternal) or
      not (lNodeInternal.ProviderObject is TAccessibilityVclControlProvider) then
    begin
      Continue;
    end;

    lControlProvider := TAccessibilityVclControlProvider(lNodeInternal.ProviderObject);
    lScanNode := aTree.FindNode(lControl);
    if lScanNode = nil then
    begin
      Continue;
    end;
    if (lScanNode.Name <> lControlProvider.fName) or lControlProvider.fCheckStoredName then
    begin
      lControlProvider.UpdateScannerName(lScanNode.Name);
    end;
    lLabelProvider := nil;
    if Supports(lScanNode, IAccessibilityScanNodeLabelRelationship, lRelationship) then
    begin
      lLabelControl := lRelationship.AssociatedLabelControl;
      if (lLabelControl <> nil) and
        fProviderNodesByControl.TryGetValue(Pointer(lLabelControl), lLabelNode) and
        not lLabelNode.IsDisconnected then
      begin
        lLabelProvider := lLabelNode.RawElementProvider;
      end;
    end;

    if lControlProvider.UpdateLabeledByProvider(lLabelProvider, lOldProvider) then
    begin
      lOldValue := Unassigned;
      lNewValue := Unassigned;
      if lOldProvider <> nil then
      begin
        lOldValue := lOldProvider as IUnknown;
      end;
      if lLabelProvider <> nil then
      begin
        lNewValue := lLabelProvider as IUnknown;
      end;
      TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(lNode.RawElementProvider,
        UIA_LabeledByPropertyId, lOldValue, lNewValue, fRuntimeApi); //PALOFF WARN44 event result is non-actionable
    end;
  end;
end;

function TAccessibilityVclFormProviderRoot.ReconcileProviderHierarchy(
  const aTree: IAccessibilityScanTree): Boolean;
var
  i: Integer;
  lControlKey: Pointer;
  lControlsToRemove: TList<Pointer>;
  lDesiredControls: THashSet<Pointer>;
  lHierarchy: IAccessibilityProviderHierarchyInternal;
  lHitTestRoot: IRawElementProviderFragmentRoot;
  lNode: IAccessibilityProviderNode;
begin
  Result := False;
  if (aTree = nil) or IsDisconnected then
  begin
    Exit;
  end;

  lDesiredControls := THashSet<Pointer>.Create;
  lControlsToRemove := TList<Pointer>.Create;
  try
    CollectScanControls(aTree.Root, lDesiredControls);
    fMaterializedTabSheets.IntersectWith(lDesiredControls);
    for lControlKey in fProviderNodesByControl.Keys do
    begin
      if not lDesiredControls.Contains(lControlKey) then
      begin
        lControlsToRemove.Add(lControlKey);
      end;
    end;

    Result := AddMissingProviderChildren(Self as IAccessibilityProviderNode, aTree.Root, False);
    for i := 0 to Pred(lControlsToRemove.Count) do
    begin
      lControlKey := lControlsToRemove[i];
      if fProviderNodesByControl.TryGetValue(lControlKey, lNode) then
      begin
        if Supports(lNode, IRawElementProviderFragmentRoot, lHitTestRoot) then
        begin
          fHitTestRoots.Remove(lHitTestRoot);
        end;
        if Supports(lNode, IAccessibilityProviderHierarchyInternal, lHierarchy) then
        begin
          lHierarchy.DetachFromParent(True);
        end else begin
          lNode.Disconnect;
        end;
      end;
      fProviderNodesByControl.Remove(lControlKey);
      fProvidersByControl.Remove(lControlKey);
      Result := True;
    end;
  finally
    lControlsToRemove.Free;
    lDesiredControls.Free;
  end;
  ReconcileLabeledByRelationships(aTree);
end;

function TAccessibilityVclFormProviderRoot.TryFindProviderForControl(aControl: TControl;
  out aProvider: IRawElementProviderSimple): Boolean;
var
  lFragment: IRawElementProviderFragment;
begin
  aProvider := nil;
  lFragment := nil;
  Result := TryFindControlProvider(aControl, lFragment) and Supports(lFragment, IRawElementProviderSimple,
    aProvider);
end;

function TAccessibilityVclFormProviderRoot.VclGeometryPartitionsHoverTargets: Boolean;
begin
  Result := fHitTestRoots.Count = 0;
end;

function TAccessibilityVclFormProviderRoot.CanUseDirectHitTarget(aControl: TControl): Boolean;
begin
  Result := (aControl <> nil) and not (aControl is TPageControl) and not (aControl is TTabSheet);
end;

function VclChildFromPoint(aParent: TWinControl; const aClientPoint: TPoint): TControl;
var
  i: Integer;
  lBounds: TRect;
  lChild: TControl;
  lHasScreenPoint: Boolean;
  lPoint: TPoint;
  lScreenPoint: TPoint;
  lWindow: TWinControl;
begin
  lHasScreenPoint := False;
  lScreenPoint := Point(0, 0);
  // Controls lists graphic children first, then windowed children, in VCL z-order.
  for i := Pred(aParent.ControlCount) downto 0 do
  begin
    lChild := aParent.Controls[i];
    if not lChild.Visible then
    begin
      Continue;
    end;
    // Pure integer BoundsRect pre-rejection avoids Win32 ClientToScreen/ScreenToClient/GetClientRect on non-hit siblings.
    lBounds := lChild.BoundsRect;
    if (aClientPoint.X < lBounds.Left) or (aClientPoint.X >= lBounds.Right) or
      (aClientPoint.Y < lBounds.Top) or (aClientPoint.Y >= lBounds.Bottom) then
    begin
      Continue;
    end;

    if lChild is TWinControl then
    begin
      lWindow := TWinControl(lChild);
      if not lWindow.HandleAllocated then
      begin
        // A hit test must not allocate a child window to read its ClientRect.
        Continue;
      end;
      if (lWindow is TTabSheet) and (TTabSheet(lWindow).PageControl <> nil) and
        (TTabSheet(lWindow).PageControl.ActivePage <> lWindow) then
      begin
        Continue;
      end;
      if not lHasScreenPoint then
      begin
        lScreenPoint := aParent.ClientToScreen(aClientPoint);
        lHasScreenPoint := True;
      end;
      lPoint := lWindow.ScreenToClient(lScreenPoint);
      if not lWindow.ClientRect.Contains(lPoint) then
      begin
        Continue;
      end;
      Result := VclChildFromPoint(lWindow, lPoint);
      if Result <> nil then
      begin
        Exit;
      end;
    end else begin
      lPoint := Point(aClientPoint.X - lBounds.Left, aClientPoint.Y - lBounds.Top);
      if (lPoint.X < 0) or (lPoint.Y < 0) or (lPoint.X >= lBounds.Width) or (lPoint.Y >= lBounds.Height) then
      begin
        Continue;
      end;
    end;

    if lChild.Perform(CM_HITTEST, 0, PointToLParam(lPoint)) <> 0 then
    begin
      Exit(lChild);
    end;
  end;

  Result := nil;
end;

function TAccessibilityVclFormProviderRoot.ControlFromPoint(const aScreenPoint: TPoint): TControl;
var
  lClientPoint: TPoint;
begin
  if (fForm <> nil) and fForm.HandleAllocated then
  begin
    lClientPoint := fForm.ScreenToClient(aScreenPoint);
    if PtInRect(fForm.ClientRect, lClientPoint) then
    begin
      Result := VclChildFromPoint(fForm, lClientPoint);
      if Result <> nil then
      begin
        Exit;
      end;
    end;
  end;

  Result := FindDragTarget(aScreenPoint, True);
end;

function TAccessibilityVclFormProviderRoot.TryFindControlProvider(aControl: TControl;
  out aProvider: IRawElementProviderFragment): Boolean;
var
  lControl: TControl;
begin
  aProvider := nil;
  Result := False;
  if not ControlIsInActiveVisibleTree(aControl) then
  begin
    Exit;
  end;

  lControl := aControl;
  while lControl <> nil do
  begin
    if fProvidersByControl.TryGetValue(Pointer(lControl), aProvider) and (aProvider <> nil) then
    begin
      Exit(True);
    end;

    lControl := lControl.Parent;
  end;

  aProvider := nil;
end;

function TAccessibilityVclFormProviderRoot.TryFindTabHeaderProviderFromPoint(const aScreenPoint: TPoint;
  out aProvider: IRawElementProviderFragment): Boolean;
var
  lClientPoint: TPoint;
  lPageControl: TPageControl;
  lTabIndex: Integer;
  lTabSheet: TTabSheet;
  lWindow: TWinControl;
begin
  aProvider := nil;
  Result := False;
  lPageControl := nil;
  lWindow := FindVCLWindow(aScreenPoint);
  while lWindow <> nil do
  begin
    if lWindow is TPageControl then
    begin
      lPageControl := TPageControl(lWindow);
      Break;
    end;

    lWindow := lWindow.Parent;
  end;

  if lPageControl = nil then
  begin
    Exit;
  end;

  if (lPageControl = nil) or ((fForm <> nil) and not fForm.ContainsControl(lPageControl)) then
  begin
    Exit;
  end;

  lClientPoint := lPageControl.ScreenToClient(aScreenPoint);
  lTabIndex := lPageControl.IndexOfTabAt(lClientPoint.X, lClientPoint.Y);
  if (lTabIndex < 0) or (lTabIndex >= lPageControl.PageCount) then
  begin
    Exit;
  end;

  lTabSheet := lPageControl.Pages[lTabIndex];
  Result := TabSheetHeaderIsVisible(lTabSheet) and TryFindControlProvider(lTabSheet, aProvider);
end;

function TAccessibilityVclFormProviderRoot.DoElementProviderFromPoint(aX: Double; aY: Double;
  out aProvider: IRawElementProviderFragment): HResult;
var
  i: Integer;
  lCandidates: THitTestCandidates;
  lDirectRoot: IRawElementProviderFragmentRoot;
  lProvider: IRawElementProviderFragment;
  lResult: HResult;
  lScreenPoint: TPoint;
  lTarget: TControl;
begin
  aProvider := nil;
  if (fForm <> nil) and not fForm.HandleAllocated then
  begin
    Exit(S_OK);
  end;

  lScreenPoint := Point(Integer(Round(aX)), Integer(Round(aY)));
  lTarget := ControlFromPoint(lScreenPoint);
  if fHasPageControls and ((lTarget = nil) or (lTarget is TPageControl) or (lTarget is TTabSheet)) and
    TryFindTabHeaderProviderFromPoint(lScreenPoint, aProvider) then
  begin
    Exit(S_OK);
  end;

  if CanUseDirectHitTarget(lTarget) and ((fForm = nil) or (lTarget = fForm) or fForm.ContainsControl(lTarget)) and
    TryFindControlProvider(lTarget, lProvider) then
  begin
    if Supports(lProvider, IRawElementProviderFragmentRoot, lDirectRoot) then
    begin
      lResult := lDirectRoot.ElementProviderFromPoint(aX, aY, aProvider);
      if (lResult <> UIA_E_ELEMENTNOTAVAILABLE) and ((lResult <> S_OK) or (aProvider <> nil)) then
      begin
        Exit(lResult);
      end;
      aProvider := nil;
    end else begin
      aProvider := lProvider;
      Exit(S_OK);
    end;
  end;

  if fHasPageControls and TryFindTabHeaderProviderFromPoint(lScreenPoint, aProvider) then
  begin
    Exit(S_OK);
  end;

  for i := Pred(fHitTestRoots.Count) downto 0 do
  begin
    lProvider := nil;
    lResult := fHitTestRoots[i].ElementProviderFromPoint(aX, aY, lProvider);
    if lResult = UIA_E_ELEMENTNOTAVAILABLE then
    begin
      fHitTestRoots.Delete(i);
      Continue;
    end;

    if lResult <> S_OK then
    begin
      Exit(lResult);
    end;

    if lProvider <> nil then
    begin
      aProvider := lProvider;
      Exit(S_OK);
    end;
  end;

  if CanUseDirectHitTarget(lTarget) and (fHitTestRoots.Count = 0) and not fHasPageControls and
    not fHasCustomProviders and (fForm <> nil) and ((lTarget = fForm) or fForm.ContainsControl(lTarget)) and
    ControlIsInActiveVisibleTree(fForm) then
  begin
    aProvider := nil;
    Exit(S_OK);
  end;

  lCandidates := Default(THitTestCandidates);
  FindHitTestCandidatesFromPoint(FragmentProvider, aX, aY, lScreenPoint, lCandidates);
  if lCandidates.TabHeader <> nil then
  begin
    aProvider := lCandidates.TabHeader;
    Exit(S_OK);
  end;

  if lCandidates.VisibleControl <> nil then
  begin
    aProvider := lCandidates.VisibleControl;
    Exit(S_OK);
  end;

  Result := inherited DoElementProviderFromPoint(aX, aY, aProvider);
end;

function TAccessibilityVclFormProviderRoot.DoGetFocus(out aProvider: IRawElementProviderFragment): HResult;
var
  i: Integer;
  lProvider: IRawElementProviderFragment;
  lResult: HResult;
begin
  aProvider := nil;
  i := 0;
  while i < fHitTestRoots.Count do
  begin
    lProvider := nil;
    lResult := fHitTestRoots[i].GetFocus(lProvider);
    if lResult = UIA_E_ELEMENTNOTAVAILABLE then
    begin
      fHitTestRoots.Delete(i);
      Continue;
    end;

    if lResult <> S_OK then
    begin
      Exit(lResult);
    end;

    if lProvider <> nil then
    begin
      aProvider := lProvider;
      Exit(S_OK);
    end;

    Inc(i);
  end;

  Result := inherited DoGetFocus(aProvider);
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

function TAccessibilityVclControlProvider.VclGeometryPartitionsHoverTargets: Boolean;
var
  lRoot: IRawElementProviderFragmentRoot;
begin
  Result := not Supports(Self, IRawElementProviderFragmentRoot, lRoot);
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
  if (aTarget = nil) or not TAccessibilityVclAdapters.ControlActionIsReachable(aTarget) or not aTarget.CanFocus or
    not TAccessibilityVclAdapters.ControlActionIsReachable(aLabel) or KeyboardTextIsProtected(aLabel) or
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

  if not TAccessibilityVclAdapters.ControlActionIsReachable(aControl) then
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

function QueueInvoke(const aDispatch: TThreadProcedure): HResult;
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

class procedure TAccessibilityVclAdaptersInternals.ReleaseIdleInvokeDispatch;
begin
  // Test hook: the first queued invoke creates the dispatcher window and its pending-invoke list, which stay until the
  // next uninstall. Close them when no invoke is pending, so a test leaves the process as it found it; a pending
  // invoke stays in place. Production code never calls this.
  if (gPendingInvokes = nil) or (gPendingInvokes.Count = 0) then
  begin
    CloseInvokeWindow;
  end;
end;

class function TAccessibilityVclAdaptersInternals.QueueTestInvoke(const aAction: TThreadProcedure): HResult;
begin
  // Test hook: provider Invoke needs an active form, which a non-interactive session cannot have.
  Result := QueueInvoke(aAction);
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

function TAccessibilityVclControlProvider.Invoke: HResult;
var
  lProvider: IAccessibilityProviderNode;
begin
  try
    if gInvokeFinalized or gInvokeUninstalling then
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

    if not TAccessibilityVclAdapters.ControlActionIsReachable(fControl) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    // Keep the provider alive until the queued action runs.
    lProvider := Self;
    Result := QueueInvoke(
      procedure
      begin
        if not lProvider.IsDisconnected and TAccessibilityVclAdapters.ControlActionIsReachable(fControl) then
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

    if not TAccessibilityVclAdapters.ControlActionIsReachable(fControl) then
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

constructor TAccessibilityMemoLineProvider.Create(aMemo: TCustomMemo; aLine: Integer; const aRuntimeId: array of Integer;
  const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode(aRuntimeId, 0, aApi, aMemo);
  fMemo := aMemo;
  fLine := aLine;
  SetProperty(UIA_ControlTypePropertyId, UIA_TextControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, 'TMemoLine');
end;

function TAccessibilityMemoLineProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lLineRect: TRect;
  lPoint: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if IsDisconnected or not MemoLineBounds(fMemo, fLine, lLineRect) then
  begin
    Exit;
  end;

  lPoint := fMemo.ClientToScreen(lLineRect.TopLeft);
  aValue.Left := lPoint.X;
  aValue.Top := lPoint.Y;
  aValue.Width := lLineRect.Width;
  aValue.Height := lLineRect.Height;
  Result := True;
end;

function TAccessibilityMemoLineProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
var
  lLineRect: TRect;
begin
  Result := True;
  case aPropertyId of
    UIA_NamePropertyId:
      if TAccessibilityEditProtection.ProcessAllowsReadback or not TAccessibilityEditProtection.IsMasked(fMemo) then
      begin
        aValue := MemoLineText(fMemo, fLine);
      end else begin
        aValue := '';
      end;
    UIA_IsOffscreenPropertyId:
      aValue := not MemoLineBounds(fMemo, fLine, lLineRect);
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

constructor TAccessibilityMemoProvider.Create(aMemo: TCustomMemo; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi);
begin
  inherited Create(aMemo, [aRuntimeId], UIA_EditControlTypeId, aName, aHelpText, aApi);
  SetMsaaChildrenAreVirtual;
  // Memos and rich edits retain their native HWND; their virtual lines stay in the semantic tree.
  fMemo := aMemo;
  fProviderRuntimeId := aRuntimeId;
  fUiaApi := aApi;
  fLineIndexes := TList<Integer>.Create;
  fLines := TDictionary<Integer, IAccessibilityProviderNode>.Create;
  fLinesToRemove := TList<Integer>.Create;
end;

destructor TAccessibilityMemoProvider.Destroy;
begin
  fLinesToRemove.Free;
  fLineIndexes.Free;
  fLines.Free;
  inherited Destroy;
end;

function TAccessibilityMemoProvider.CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean;
begin
  Result := ChildrenPreparationIsCurrent and HasCurrentChildIndex(aChild);
end;

function TAccessibilityMemoProvider.ChildrenPreparationIsCurrent: Boolean;
var
  lFirstVisibleLineResult: LRESULT;
begin
  Result := False;
  if (fMemo = nil) or (not fPreparedValid) or IsDisconnected or not ControlIsInActiveVisibleTree(fMemo) then
  begin
    Exit;
  end;

  lFirstVisibleLineResult := fMemo.Perform(EM_GETFIRSTVISIBLELINE, 0, 0);
  Result := (fPreparedHandle = fMemo.Handle) and (fPreparedClientWidth = fMemo.ClientWidth) and
    (fPreparedClientHeight = fMemo.ClientHeight) and
    (fPreparedLineCount = MemoLineCount(fMemo)) and
    (fPreparedFirstVisibleLine = Integer(lFirstVisibleLineResult));
end;

procedure TAccessibilityMemoProvider.AddLineProvider(aLine: Integer;
  const aProvider: IAccessibilityProviderNode);
var
  lInsertIndex: Integer;
begin
  if fLineIndexes.BinarySearch(aLine, lInsertIndex) then
  begin
    raise EInvalidOperation.CreateFmt('Memo line provider %d already exists.', [aLine]);
  end;

  fLines.Add(aLine, aProvider);
  try
    fLineIndexes.Insert(lInsertIndex, aLine);
    try
      InsertChildNode(lInsertIndex, aProvider);
    except
      fLineIndexes.Delete(lInsertIndex);
      raise;
    end;
  except
    fLines.Remove(aLine);
    raise;
  end;
end;

function TAccessibilityMemoProvider.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
var
  lClientPoint: TPoint;
  lLine: Integer;
  lLineProvider: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('ElementProviderFromPoint');
    aRetVal := nil;
    if IsDisconnected or (fMemo = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not fMemo.HandleAllocated or not ControlIsInActiveVisibleTree(fMemo) or
      not WindowUnderPointMatchesControl(fMemo, Point(Integer(Round(aX)), Integer(Round(aY)))) then
    begin
      Exit(S_OK);
    end;

    PrepareChildrenForNavigation;
    if IsDisconnected or not fMemo.HandleAllocated then
    begin
      Exit(S_OK);
    end;
    lClientPoint := fMemo.ScreenToClient(Point(Integer(Round(aX)), Integer(Round(aY))));
    lLine := MemoLineIndexAtPoint(fMemo, lClientPoint);
    lLineProvider := EnsureLineProvider(lLine);
    if lLineProvider <> nil then
    begin
      aRetVal := lLineProvider.FragmentProvider;
      TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA ElementProviderFromPoint', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMemoProvider.EnsureLineProvider(aLine: Integer): IAccessibilityProviderNode;
begin
  Result := nil;
  if (fMemo = nil) or (aLine < 0) or not MemoLineExists(fMemo, aLine) then
  begin
    Exit;
  end;

  Result := LineProvider(aLine);
  if Result = nil then
  begin
    Result := TAccessibilityMemoLineProvider.Create(fMemo, aLine, [fProviderRuntimeId, aLine], fUiaApi) as
      IAccessibilityProviderNode;
    AddLineProvider(aLine, Result);
  end;
end;

function TAccessibilityMemoProvider.EnsurePreparedLineProvider(aLine: Integer): IAccessibilityProviderNode;
begin
  Result := nil;
  if (fMemo = nil) or (aLine < 0) then
  begin
    Exit;
  end;

  Result := LineProvider(aLine);
  if Result = nil then
  begin
    Result := TAccessibilityMemoLineProvider.Create(fMemo, aLine, [fProviderRuntimeId, aLine], fUiaApi) as
      IAccessibilityProviderNode;
    AddLineProvider(aLine, Result);
  end;
end;

function TAccessibilityMemoProvider.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
begin
  aRetVal := nil;
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetFocus');
    if IsDisconnected or (fMemo = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetFocus', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMemoProvider.LineProvider(aLine: Integer): IAccessibilityProviderNode;
begin
  if not fLines.TryGetValue(aLine, Result) then
  begin
    Result := nil;
  end else if Result.IsDisconnected then
  begin
    RemoveLineProvider(aLine, Result, False);
    Result := nil;
  end;
end;

procedure TAccessibilityMemoProvider.MaterializeVisibleLines(aFirstVisibleLine: Integer; aLastVisibleLine: Integer;
  aMetricsEnabled: Boolean; out aLineProbeCount: Integer; out aCreatedCount: Integer);
var
  lExistingProvider: IAccessibilityProviderNode;
  lLine: Integer;
begin
  aCreatedCount := 0;
  aLineProbeCount := 0;
  for lLine := aFirstVisibleLine to aLastVisibleLine do
  begin
    if aMetricsEnabled then
    begin
      Inc(aLineProbeCount);
      lExistingProvider := LineProvider(lLine);
      EnsurePreparedLineProvider(lLine);
      if (lExistingProvider = nil) and (LineProvider(lLine) <> nil) then
      begin
        Inc(aCreatedCount);
      end;
    end else begin
      EnsurePreparedLineProvider(lLine);
    end;
  end;
end;

procedure TAccessibilityMemoProvider.PruneLineProviders(aFirstVisibleLine: Integer; aLastVisibleLine: Integer);
var
  lLine: Integer;
  lLineProvider: IAccessibilityProviderNode;
  lPair: TPair<Integer, IAccessibilityProviderNode>;
begin
  fLinesToRemove.Clear;
  for lPair in fLines do
  begin
    if lPair.Value.IsDisconnected or (lPair.Key < aFirstVisibleLine) or (lPair.Key > aLastVisibleLine) then
    begin
      fLinesToRemove.Add(lPair.Key);
    end;
  end;

  for lLine in fLinesToRemove do
  begin
    if fLines.TryGetValue(lLine, lLineProvider) then
    begin
      RemoveLineProvider(lLine, lLineProvider, False);
    end;
  end;
end;

procedure TAccessibilityMemoProvider.RemoveLineProvider(aLine: Integer;
  const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
var
  lIndex: Integer;
begin
  if aProvider <> nil then
  begin
    RemoveChildNode(aProvider, aDisconnect);
  end;
  fLines.Remove(aLine);
  if fLineIndexes.BinarySearch(aLine, lIndex) then
  begin
    fLineIndexes.Delete(lIndex);
  end;
end;

procedure TAccessibilityMemoProvider.RememberChildrenPreparation(aLineCount: Integer; aFirstVisibleLine: Integer);
begin
  fPreparedValid := False;
  if (fMemo = nil) or IsDisconnected or not ControlIsInActiveVisibleTree(fMemo) then
  begin
    Exit;
  end;

  fPreparedHandle := fMemo.Handle;
  fPreparedClientWidth := fMemo.ClientWidth;
  fPreparedClientHeight := fMemo.ClientHeight;
  fPreparedFirstVisibleLine := aFirstVisibleLine;
  fPreparedLineCount := aLineCount;
  fPreparedValid := True;
end;

function TAccessibilityMemoProvider.TryGetVisibleLineRange(aLineCount: Integer; out aFirstVisibleLine: Integer;
  out aLastVisibleLine: Integer): Boolean;
var
  lFirstVisibleLineResult: LRESULT;
  lLastLine: Integer;
  lLineHeight: Integer;
begin
  aFirstVisibleLine := 0;
  aLastVisibleLine := -1;
  Result := aLineCount > 0;
  if not Result then
  begin
    Exit;
  end;

  lLastLine := Pred(aLineCount);
  lLineHeight := TextLineHeight(fMemo);
  lFirstVisibleLineResult := fMemo.Perform(EM_GETFIRSTVISIBLELINE, 0, 0);
  if lFirstVisibleLineResult > 0 then
  begin
    aFirstVisibleLine := Integer(lFirstVisibleLineResult);
  end;
  if aFirstVisibleLine > lLastLine then
  begin
    aFirstVisibleLine := lLastLine;
  end;
  aLastVisibleLine := Min(lLastLine, aFirstVisibleLine + Max(1, fMemo.ClientHeight div lLineHeight) + 1);
end;

procedure TAccessibilityMemoProvider.PrepareChildrenForNavigation;
var
  lCreatedCount: Integer;
  lFirstVisibleLine: Integer;
  lLineCount: Integer;
  lLineProbeCount: Integer;
  lLastVisibleLine: Integer;
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  inherited PrepareChildrenForNavigation;
  if (fMemo = nil) or not fMemo.HandleAllocated or not ControlIsInActiveVisibleTree(fMemo) then
  begin
    Exit;
  end;

  if ChildrenPreparationIsCurrent then
  begin
    Exit;
  end;

  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;

  lLineCount := MemoLineCount(fMemo);
  if not TryGetVisibleLineRange(lLineCount, lFirstVisibleLine, lLastVisibleLine) then
  begin
    PruneLineProviders(0, -1);
    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordMemoPrepareChildren(0, 0, lStopwatch.ElapsedTicks);
    end;
    RememberChildrenPreparation(lLineCount, 0);
    Exit;
  end;

  PruneLineProviders(lFirstVisibleLine, lLastVisibleLine);
  MaterializeVisibleLines(lFirstVisibleLine, lLastVisibleLine, lMetricsEnabled, lLineProbeCount, lCreatedCount);

  if lMetricsEnabled then
  begin
    TAccessibilityDiagnostics.RecordMemoPrepareChildren(lLineProbeCount, lCreatedCount, lStopwatch.ElapsedTicks);
  end;
  RememberChildrenPreparation(lLineCount, lFirstVisibleLine);
end;

constructor TAccessibilityListBoxItemProvider.Create(aOwner: TAccessibilityListBoxProvider; aListBox: TCustomListBox;
  aIndex: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi; const aRawText: string;
  const aCleanText: string);
begin
  inherited CreateNode(aRuntimeId, 0, aApi, nil);
  fOwner := aOwner;
  fListBox := aListBox;
  fIndex := aIndex;
  SetProperty(UIA_ControlTypePropertyId, UIA_ListItemControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, 'TListBoxItem');
  RefreshTextCache(aRawText, aCleanText);
end;

function TAccessibilityListBoxItemProvider.AddToSelection: HResult;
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

function TAccessibilityListBoxItemProvider.CurrentText: string;
var
  lRawText: string;
begin
  Result := '';
  if (fListBox = nil) or not fListBox.HandleAllocated or BoundaryMessageIsProtected or
    not ListBoxItemIndexExists(fListBox, fIndex) then
  begin
    Exit;
  end;

  lRawText := ListBoxRawItemText(fListBox, fIndex);
  if fTextCacheValid and (fCachedRawText = lRawText) then
  begin
    Exit(fCachedCleanText);
  end;

  Result := CleanListBoxItemText(lRawText);
  RefreshTextCache(lRawText, Result);
end;

function TAccessibilityListBoxItemProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lItemRect: TRect;
  lPoint: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if IsDisconnected then
  begin
    Exit;
  end;

  if ((fOwner = nil) or not fOwner.TryGetPreparedItemRect(fIndex, lItemRect)) and
    not ListBoxVisibleItemRect(fListBox, fIndex, lItemRect) then
  begin
    Exit;
  end;

  lPoint := fListBox.ClientToScreen(lItemRect.TopLeft);
  aValue.Left := lPoint.X;
  aValue.Top := lPoint.Y;
  aValue.Width := lItemRect.Width;
  aValue.Height := lItemRect.Height;
  Result := True;
end;

function TAccessibilityListBoxItemProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := nil;
  if IsDisconnected then
  begin
    Exit;
  end;

  if aPatternId = UIA_SelectionItemPatternId then
  begin
    Exit(Self as ISelectionItemProvider);
  end;
end;

function TAccessibilityListBoxItemProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_NamePropertyId:
      aValue := CurrentText;
    UIA_HasKeyboardFocusPropertyId:
      aValue := (fListBox <> nil) and fListBox.HandleAllocated and (fListBox.ItemIndex = fIndex) and
        ListBoxOwnsKeyboardFocus(fListBox);
    UIA_IsOffscreenPropertyId:
      aValue := not IsVisibleItem;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

constructor TAccessibilityCheckListItemProvider.Create(aOwner: TAccessibilityListBoxProvider;
  aIndex: Integer; const aRawText, aCleanText: string);
begin
  fRevision := aOwner.fCheckListRevision;
  inherited Create(aOwner, aOwner.fListBox, aIndex, [aOwner.fProviderRuntimeId, aIndex, fRevision],
    aOwner.fUiaApi, aRawText, aCleanText);
end;

function TAccessibilityCheckListItemProvider.BoundaryMessageIsProtected: Boolean;
begin
  Result := not TAccessibilityEditProtection.ProcessAllowsReadback and TAccessibilityEditProtection.IsMasked(fListBox);
end;

function TAccessibilityCheckListItemProvider.CanToggle(aList: TCustomCheckListBox): Boolean;
begin
  Result := aList.ItemEnabled[fIndex] and TAccessibilityVclAdapters.ControlActionIsReachable(aList);
end;

function TAccessibilityCheckListItemProvider.IsDisconnected: Boolean;
begin
  Result := inherited IsDisconnected or (fOwner.fCheckListWindow = 0) or
    (fOwner.fCheckListMutationDepth <> 0) or (fRevision <> fOwner.fCheckListRevision);
end;

function TAccessibilityCheckListItemProvider.CheckList: TCustomCheckListBox;
var
  lList: TCustomCheckListBox;
begin
  Result := nil;
  if IsDisconnected or not (fListBox is TCustomCheckListBox) or not fListBox.HandleAllocated or
    not ListBoxItemIndexExists(fListBox, fIndex) then
  begin
    Exit;
  end;

  lList := fListBox as TCustomCheckListBox;
  if not lList.Header[fIndex] then
  begin
    Result := lList;
  end;
end;

function TAccessibilityCheckListItemProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  if (aPatternId = UIA_TogglePatternId) and (CheckList <> nil) then
  begin
    Exit(Self as IToggleProvider);
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TAccessibilityCheckListItemProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
var
  lList: TCustomCheckListBox;
begin
  if (aPropertyId = UIA_ToggleToggleStatePropertyId) or (aPropertyId = UIA_IsEnabledPropertyId) then
  begin
    lList := CheckList;
    if lList <> nil then
    begin
      if aPropertyId = UIA_ToggleToggleStatePropertyId then
      begin
        aValue := Ord(lList.State[fIndex]);
      end else begin
        aValue := CanToggle(lList);
      end;
      Exit(True);
    end;
  end;
  Result := inherited DoGetPropertyValue(aPropertyId, aValue);
end;

function TAccessibilityCheckListItemProvider.Get_ToggleState(out aRetVal: ToggleState): HResult;
var
  lList: TCustomCheckListBox;
begin
  aRetVal := ToggleState_Off;
  try
    TAccessibilityDiagnostics.CheckProviderThread('CheckList Get_ToggleState');
    lList := CheckList;
    if lList = nil then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;
    aRetVal := ToggleState(Ord(lList.State[fIndex]));
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA CheckList Get_ToggleState', ExceptObject);
    aRetVal := ToggleState_Off;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityCheckListItemProvider.Toggle: HResult;
var
  lBefore, lAfter: TCheckBoxState;
  lList: TCustomCheckListBox;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('CheckList Toggle');
    lList := CheckList;
    if lList = nil then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;
    if not CanToggle(lList) then
    begin
      Exit(UIA_E_ELEMENTNOTENABLED);
    end;

    // VCL's private ToggleClickCheck uses this cycle before calling the virtual ClickCheck.
    // Its keyboard entry point uses ItemIndex, which would change the selection here.
    lBefore := lList.State[fIndex];
    case lBefore of
      cbChecked: lAfter := cbUnchecked;
      cbGrayed: lAfter := cbChecked;
    else
      if lList.AllowGrayed then
      begin
        lAfter := cbGrayed;
      end else begin
        lAfter := cbChecked;
      end;
    end;
    lList.State[fIndex] := lAfter;
    TAccessibilityVclCheckListAccess(lList).ClickCheck;

    // The application callback can mutate the list or undo the change.
    lList := CheckList;
    if lList <> nil then
    begin
      lAfter := lList.State[fIndex];
      if lAfter <> lBefore then
      begin
        TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(RawElementProvider, //PALOFF WARN44 notification result is non-actionable
          UIA_ToggleToggleStatePropertyId, Ord(lBefore), Ord(lAfter), fOwner.fUiaApi);
      end;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA CheckList Toggle', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.Get_IsSelected(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelected');
    aRetVal := False;
    if IsDisconnected or (fListBox = nil) or not fListBox.HandleAllocated or
      not ListBoxItemIndexExists(fListBox, fIndex) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if fListBox.MultiSelect then
    begin
      aRetVal := fListBox.Selected[fIndex];
    end else begin
      aRetVal := fListBox.ItemIndex = fIndex;
    end;
    if fOwner <> nil then
    begin
      fOwner.ItemSelectionChanged(fIndex, aRetVal);
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsSelected', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_SelectionContainer');
    aRetVal := nil;
    if IsDisconnected or (fOwner = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fOwner.RawElementProvider;
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_SelectionContainer', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.IsVisibleItem: Boolean;
begin
  Result := ListBoxItemIsVisible(fListBox, fIndex);
end;

procedure TAccessibilityListBoxItemProvider.RefreshTextCache(const aRawText: string; const aCleanText: string);
begin
  fCachedRawText := aRawText;
  fCachedCleanText := aCleanText;
  fTextCacheValid := True;
end;

function TAccessibilityListBoxItemProvider.RemoveFromSelection: HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('RemoveFromSelection');
    if IsDisconnected or not ListBoxItemIndexExists(fListBox, fIndex) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if fListBox.MultiSelect then
    begin
      fListBox.Selected[fIndex] := False;
      if fOwner <> nil then
      begin
        fOwner.ItemSelectionChanged(fIndex, False);
      end;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA RemoveFromSelection', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.Select: HResult;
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

function TAccessibilityListBoxItemProvider.SelectCore: HResult;
begin
  if IsDisconnected or not ListBoxItemIndexExists(fListBox, fIndex) then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  fListBox.ItemIndex := fIndex;
  if fListBox.MultiSelect then
  begin
    fListBox.Selected[fIndex] := True;
    if fOwner <> nil then
    begin
      fOwner.ItemSelectionChanged(fIndex, True);
    end;
  end;
  Result := S_OK;
end;

function CheckListWindowProc(aWindow: HWND; aMsg: UINT; aWParam: WPARAM; aLParam: LPARAM;
  aSubclassId: UINT_PTR; aRefData: DWORD_PTR): LRESULT; stdcall;
var
  lKeepAlive: IAccessibilityProviderNode;
  lOwner: TAccessibilityListBoxProvider;
begin
  case aMsg of
    WM_NCDESTROY:
      begin
        lOwner := TAccessibilityListBoxProvider(Pointer(aRefData));
        lOwner.fCheckListWindow := 0;
        Inc(lOwner.fCheckListRevision);
        RemoveWindowSubclass(aWindow, CheckListWindowProc, aSubclassId); //PALOFF WARN44 the window is being destroyed
      end;
    LB_ADDSTRING, LB_INSERTSTRING, LB_DELETESTRING, LB_RESETCONTENT, LB_SETCOUNT, LB_DIR, LB_ADDFILE:
      begin
        lOwner := TAccessibilityListBoxProvider(Pointer(aRefData));
        lKeepAlive := lOwner as IAccessibilityProviderNode;
        Inc(lOwner.fCheckListRevision);
        Inc(lOwner.fCheckListMutationDepth);
        try
          Exit(DefSubclassProc(aWindow, aMsg, aWParam, aLParam));
        finally
          Dec(lOwner.fCheckListMutationDepth);
          lKeepAlive := nil;
        end;
      end;
  end;
  Result := DefSubclassProc(aWindow, aMsg, aWParam, aLParam);
end;

procedure TAccessibilityListBoxProvider.DetachCheckListWindow;
begin
  if fCheckListWindow <> 0 then
  begin
    RemoveWindowSubclass(fCheckListWindow, CheckListWindowProc, UINT_PTR(Self)); //PALOFF WARN44 detach check-list subclass
    fCheckListWindow := 0;
  end;
end;

function TAccessibilityListBoxProvider.EnsureCheckListWindow: Boolean;
var
  lCommonControls: TInitCommonControlsEx;
  lWindow: HWND;
begin
  if not fListBox.HandleAllocated or (fCheckListMutationDepth <> 0) then
  begin
    Exit(False);
  end;

  // Install only when a checklist item fragment is requested. The subclass
  // observes structural messages and forwards native navigation untouched.
  lWindow := fListBox.Handle;
  if fCheckListWindow = lWindow then
  begin
    Exit(True);
  end;
  DetachCheckListWindow;
  lCommonControls.dwSize := SizeOf(lCommonControls);
  lCommonControls.dwICC := ICC_STANDARD_CLASSES;
  InitCommonControlsEx(lCommonControls); //PALOFF WARN44 initializes the VCL binding for window subclassing
  Result := SetWindowSubclass(lWindow, CheckListWindowProc, UINT_PTR(Self), DWORD_PTR(Self));
  if Result then
  begin
    fCheckListWindow := lWindow;
  end;
end;

constructor TAccessibilityListBoxProvider.Create(aListBox: TCustomListBox; aRuntimeId: Integer;
  const aName: string; const aHelpText: string; const aApi: IAccessibilityUiaApi);
begin
  inherited Create(aListBox, [aRuntimeId], UIA_ListControlTypeId, aName, aHelpText, aApi);
  SetMsaaChildrenAreVirtual;
  SetUseHostRawElementProvider(False);
  fItemIndexes := TList<Integer>.Create;
  fItems := TDictionary<Integer, IAccessibilityProviderNode>.Create;
  fItemRawTexts := TDictionary<Integer, string>.Create;
  fSelectedIndexes := THashSet<Integer>.Create;
  fListBox := aListBox;
  fProviderRuntimeId := aRuntimeId;
  fUiaApi := aApi;
end;

procedure TAccessibilityListBoxProvider.AddItemProvider(aIndex: Integer; const aRawText: string;
  const aProvider: IAccessibilityProviderNode);
var
  lInsertIndex: Integer;
begin
  if fItemIndexes.BinarySearch(aIndex, lInsertIndex) then
  begin
    raise EInvalidOperation.CreateFmt('Listbox item provider %d already exists.', [aIndex]);
  end;

  fItems.Add(aIndex, aProvider);
  try
    fItemRawTexts.Add(aIndex, aRawText);
    try
      fItemIndexes.Insert(lInsertIndex, aIndex);
      try
        InsertChildNode(lInsertIndex, aProvider);
      except
        fItemIndexes.Delete(lInsertIndex);
        raise;
      end;
    except
      fItemRawTexts.Remove(aIndex);
      raise;
    end;
  except
    fItems.Remove(aIndex);
    raise;
  end;
end;

function TAccessibilityListBoxProvider.CanUsePreparedSiblingNavigation(
  aChild: TAccessibilityProviderNode): Boolean;
begin
  Result := ChildrenPreparationIsCurrent;
  if not Result then
  begin
    Exit;
  end;

  if RefreshSelectedIndexes or (fPreparedFocusedIndex <> fListBox.ItemIndex) then
  begin
    ReconcilePreparedRetention(fListBox.ItemIndex);
  end;
  Result := HasCurrentChildIndex(aChild);
end;

function TAccessibilityListBoxProvider.ChildrenPreparationIsCurrent: Boolean;
begin
  Result := fPreparedValid and (fPreparedCheckListRevision = fCheckListRevision) and
    (fListBox <> nil) and fListBox.HandleAllocated and (fPreparedHandle = fListBox.Handle) and
    (fPreparedItemCount = fListBox.Items.Count) and (fPreparedTopIndex = fListBox.TopIndex) and
    (fPreparedClientWidth = fListBox.ClientWidth) and (fPreparedClientHeight = fListBox.ClientHeight);
  if Result and not ListBoxUsesUniformItemHeight(fListBox) then
  begin
    Result := fPreparedItemHeight = ListBoxWindowItemHeight(fListBox);
  end;
end;

function TAccessibilityListBoxProvider.CreateMultiSelection(out aItemProbeCount: Integer;
  out aProviderCount: Integer): PSafeArray;
var
  lFirstVisibleIndex: Integer;
  lLastVisibleIndex: Integer;
  lSelectedIndexes: TArray<Integer>;
begin
  lSelectedIndexes := ListBoxSelectedIndexes(fListBox);
  RememberSelectedIndexes(lSelectedIndexes);
  if TryGetVisibleItemRange(lFirstVisibleIndex, lLastVisibleIndex) then
  begin
    PruneItemProviders(lFirstVisibleIndex, lLastVisibleIndex, fListBox.ItemIndex);
  end else begin
    PruneItemProviders(0, -1, fListBox.ItemIndex);
  end;
  aItemProbeCount := Length(lSelectedIndexes);
  Result := CreateSelectionArrayForSelectedIndexes(lSelectedIndexes, aProviderCount);
end;

function TAccessibilityListBoxProvider.CreateSelectionArrayForSelectedIndexes(const aSelectedIndexes: TArray<Integer>;
  out aProviderCount: Integer): PSafeArray;
var
  i: Integer;
  lArray: PSafeArray;
  lData: Pointer;
  lItem: IAccessibilityProviderNode;
  lNewBounds: TSafeArrayBound;
  lUnknown: IUnknown;
begin
  aProviderCount := 0;
  if Length(aSelectedIndexes) = 0 then
  begin
    Exit(SafeArrayCreateVector(VT_UNKNOWN, 0, 0));
  end;

  Result := nil;
  lArray := SafeArrayCreateVector(VT_UNKNOWN, 0, Length(aSelectedIndexes));
  if lArray = nil then
  begin
    Exit;
  end;

  try
    lData := nil;
    if SafeArrayAccessData(lArray, lData) <> S_OK then
    begin
      Exit;
    end;
    try
      if lData = nil then
      begin
        Exit;
      end;
      for i := 0 to High(aSelectedIndexes) do
      begin
        lItem := EnsureItemProvider(aSelectedIndexes[i]);
        if lItem <> nil then
        begin
          TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(lItem);
          lUnknown := lItem.RawElementProvider as IUnknown;
          lUnknown._AddRef;
          PPointer(NativeUInt(lData) + NativeUInt(aProviderCount) * SizeOf(Pointer))^ := Pointer(lUnknown);
          Inc(aProviderCount);
        end;
      end;
    finally
      SafeArrayUnaccessData(lArray);
    end;

    if aProviderCount = 0 then
    begin
      Exit(SafeArrayCreateVector(VT_UNKNOWN, 0, 0));
    end;
    if aProviderCount < Length(aSelectedIndexes) then
    begin
      lNewBounds.lLbound := 0;
      lNewBounds.cElements := aProviderCount;
      if SafeArrayRedim(lArray, @lNewBounds) <> S_OK then
      begin
        Exit;
      end;
    end;
    Result := lArray;
    lArray := nil;
  finally
    // Release any item references already stored when provider creation fails partway through the selection.
    if lArray <> nil then
    begin
      SafeArrayDestroy(lArray);
    end;
  end;
end;

function TAccessibilityListBoxProvider.CreateSelectionArray(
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
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aProvider);
    lUnknown := aProvider as IUnknown;
    PPointer(lData)^ := Pointer(lUnknown);
    lUnknown._AddRef;
  finally
    SafeArrayUnaccessData(Result);
  end;
end;

function TAccessibilityListBoxProvider.CreateSingleSelection(out aItemProbeCount: Integer;
  out aProviderCount: Integer): PSafeArray;
var
  lFirstVisibleIndex: Integer;
  lItem: IAccessibilityProviderNode;
  lLastVisibleIndex: Integer;
  lProvider: IRawElementProviderSimple;
begin
  aItemProbeCount := 1;
  aProviderCount := 0;
  lProvider := nil;
  if TryGetVisibleItemRange(lFirstVisibleIndex, lLastVisibleIndex) then
  begin
    PruneItemProviders(lFirstVisibleIndex, lLastVisibleIndex, fListBox.ItemIndex);
  end else begin
    PruneItemProviders(0, -1, fListBox.ItemIndex);
  end;
  lItem := EnsureItemProvider(fListBox.ItemIndex);
  if lItem <> nil then
  begin
    lProvider := lItem.RawElementProvider;
    aProviderCount := 1;
  end;
  Result := CreateSelectionArray(lProvider);
end;

destructor TAccessibilityListBoxProvider.Destroy;
begin
  DetachCheckListWindow;
  fSelectedIndexes.Free;
  fItemIndexes.Free;
  fItems.Free;
  fItemRawTexts.Free;
  inherited Destroy;
end;

procedure TAccessibilityListBoxProvider.PrepareForOwnerDisconnect;
begin
  DetachCheckListWindow;
  inherited PrepareForOwnerDisconnect;
end;

function TAccessibilityListBoxProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := inherited DoGetPatternProvider(aPatternId);
  if Result <> nil then
  begin
    Exit;
  end;

  if (aPatternId = UIA_SelectionPatternId) and not IsDisconnected then
  begin
    Exit(Self as ISelectionProvider);
  end;
end;

function TAccessibilityListBoxProvider.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
var
  lClientPoint: TPoint;
  lIndex: Integer;
  lItem: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('ElementProviderFromPoint');
    aRetVal := nil;
    if IsDisconnected or (fListBox = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not ControlIsInActiveVisibleTree(fListBox) or
      not WindowUnderPointMatchesControl(fListBox, Point(Integer(Round(aX)), Integer(Round(aY)))) then
    begin
      Exit(S_OK);
    end;

    PrepareChildrenForNavigation;
    lClientPoint := fListBox.ScreenToClient(Point(Integer(Round(aX)), Integer(Round(aY))));
    lIndex := fListBox.ItemAtPos(lClientPoint, True);
    lItem := EnsureItemProvider(lIndex);
    if lItem <> nil then
    begin
      aRetVal := lItem.FragmentProvider;
      TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA ElementProviderFromPoint', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.EnsureItemProvider(aIndex: Integer): IAccessibilityProviderNode;
var
  lCachedRawText: string;
  lCache: IAccessibilityListBoxItemTextCache;
  lCleanText: string;
  lCreated: Boolean;
  lRawText: string;
begin
  Result := nil;
  if (fListBox = nil) or not fListBox.HandleAllocated or (aIndex < 0) or (aIndex >= fListBox.Items.Count) then
  begin
    Exit;
  end;

  if (fListBox is TCustomCheckListBox) and not EnsureCheckListWindow then
  begin
    Exit;
  end;
  if fItems.TryGetValue(aIndex, Result) and Result.IsDisconnected then
  begin
    RemoveItemProvider(aIndex, Result, True);
    Result := nil;
  end;

  lRawText := ListBoxRawItemText(fListBox, aIndex);
  lCreated := False;
  if Result <> nil then
  begin
    if fItemRawTexts.TryGetValue(aIndex, lCachedRawText) and (lCachedRawText = lRawText) then
    begin
      TAccessibilityDiagnostics.RecordListBoxEnsureItemProvider(False);
      Exit;
    end;

    lCleanText := CleanListBoxItemText(lRawText);
    if lCleanText = '' then
    begin
      RemoveItemProvider(aIndex, Result, True);
      Result := nil;
      Exit;
    end;

    if Supports(Result.RawElementProvider, IAccessibilityListBoxItemTextCache, lCache) then
    begin
      lCache.RefreshTextCache(lRawText, lCleanText);
    end;
    fItemRawTexts.AddOrSetValue(aIndex, lRawText);
    TAccessibilityDiagnostics.RecordListBoxEnsureItemProvider(False);
    Exit;
  end;

  lCleanText := CleanListBoxItemText(lRawText);
  if lCleanText = '' then
  begin
    Exit;
  end;

  if Result = nil then
  begin
    lCreated := True;
    if fListBox is TCustomCheckListBox then
    begin
      Result := TAccessibilityCheckListItemProvider.Create(Self, aIndex, lRawText, lCleanText) as
        IAccessibilityProviderNode;
    end else begin
      Result := TAccessibilityListBoxItemProvider.Create(Self, fListBox, aIndex, [fProviderRuntimeId, aIndex],
        fUiaApi, lRawText, lCleanText) as IAccessibilityProviderNode;
    end;
    AddItemProvider(aIndex, lRawText, Result);
  end;
  TAccessibilityDiagnostics.RecordListBoxEnsureItemProvider(lCreated);
end;

procedure TAccessibilityListBoxProvider.PublishCheckStateChange(aIndex: Integer; aOldState, aNewState: ToggleState);
var
  lItem: IAccessibilityProviderNode;
begin
  if IsDisconnected or not (fListBox is TCustomCheckListBox) or not fListBox.HandleAllocated then
  begin
    Exit;
  end;
  lItem := EnsureItemProvider(aIndex);
  if lItem <> nil then
  begin
    TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(lItem.RawElementProvider, UIA_ToggleToggleStatePropertyId,
      Ord(aOldState), Ord(aNewState), fUiaApi); //PALOFF WARN44 notification result is non-actionable
  end;
end;

function TAccessibilityListBoxProvider.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
var
  lItem: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetFocus');
    aRetVal := nil;
    if IsDisconnected or (fListBox = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    TAccessibilityDiagnostics.RecordListBoxGetFocus;
    if ListBoxOwnsFocus then
    begin
      if not ChildrenPreparationIsCurrent then
      begin
        PrepareChildrenForNavigation;
      end else if RefreshSelectedIndexes or (fPreparedFocusedIndex <> fListBox.ItemIndex) then
      begin
        ReconcilePreparedRetention(fListBox.ItemIndex);
      end;
      lItem := EnsureItemProvider(fListBox.ItemIndex);
      if lItem <> nil then
      begin
        aRetVal := lItem.FragmentProvider;
        TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
      end;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetFocus', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.Get_CanSelectMultiple(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_CanSelectMultiple');
    aRetVal := False;
    if IsDisconnected or (fListBox = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fListBox.MultiSelect;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_CanSelectMultiple', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.Get_IsSelectionRequired(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelectionRequired');
    aRetVal := False;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsSelectionRequired', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.GetSelection(out aRetVal: PSafeArray): HResult;
var
  lItemProbeCount: Integer;
  lMetricsEnabled: Boolean;
  lProviderCount: Integer;
  lStopwatch: TStopwatch;
begin
  aRetVal := nil;
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetSelection');
    if IsDisconnected or (fListBox = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    TAccessibilityDiagnostics.RecordListBoxGetSelection;
    lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
    if lMetricsEnabled then
    begin
      lStopwatch := TStopwatch.StartNew;
    end;

    if not fListBox.HandleAllocated then
    begin
      lItemProbeCount := 0;
      lProviderCount := 0;
      aRetVal := SafeArrayCreateVector(VT_UNKNOWN, 0, 0);
    end else if fListBox.MultiSelect then
    begin
      aRetVal := CreateMultiSelection(lItemProbeCount, lProviderCount);
    end else begin
      aRetVal := CreateSingleSelection(lItemProbeCount, lProviderCount);
    end;

    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordProviderHotspotListBoxGetSelection(lItemProbeCount, lProviderCount,
        lStopwatch.ElapsedTicks);
    end;

    if aRetVal = nil then
    begin
      Result := E_UNEXPECTED;
    end else begin
      Result := S_OK;
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetSelection', ExceptObject);
    if aRetVal <> nil then
    begin
      SafeArrayDestroy(aRetVal); //PALOFF WARN44 release the unreturned array
      aRetVal := nil;
    end;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.ItemProvider(aIndex: Integer): IAccessibilityProviderNode;
begin
  if not fItems.TryGetValue(aIndex, Result) then
  begin
    Result := nil;
  end else if Result.IsDisconnected then
  begin
    RemoveItemProvider(aIndex, Result, False);
    Result := nil;
  end;
end;

procedure TAccessibilityListBoxProvider.ItemSelectionChanged(aIndex: Integer; aSelected: Boolean);
var
  lWasSelected: Boolean;
begin
  if not fSelectedIndexesValid then
  begin
    Exit;
  end;

  lWasSelected := fSelectedIndexes.Contains(aIndex);
  if lWasSelected = aSelected then
  begin
    Exit;
  end;

  if aSelected then
  begin
    fSelectedIndexes.Add(aIndex);
  end else begin
    fSelectedIndexes.Remove(aIndex);
  end;
  fPreparedValid := False;
end;

function TAccessibilityListBoxProvider.ListBoxOwnsFocus: Boolean;
begin
  Result := ListBoxOwnsKeyboardFocus(fListBox);
end;

procedure TAccessibilityListBoxProvider.PruneItemProviders(aFirstVisibleIndex: Integer; aLastVisibleIndex: Integer;
  aFocusedIndex: Integer);
var
  lIndex: Integer;
  lItemCount: Integer;
  lItemProvider: IAccessibilityProviderNode;
  lPosition: Integer;
  lRemovedIndexes: TList<Integer>;
  lRemovalFlags: TArray<Boolean>;
  lRetainedIndexes: TList<Integer>;
begin
  lRemovedIndexes := nil;
  lRetainedIndexes := nil;
  try
    lRemovedIndexes := TList<Integer>.Create;
    lRetainedIndexes := TList<Integer>.Create;
    lItemCount := fListBox.Items.Count;
    lRemovedIndexes.Capacity := fItemIndexes.Count;
    lRetainedIndexes.Capacity := fItemIndexes.Count;
    SetLength(lRemovalFlags, fItemIndexes.Count);
    for lPosition := 0 to Pred(fItemIndexes.Count) do
    begin
      lIndex := fItemIndexes[lPosition];
      lItemProvider := nil;
      if fItems.TryGetValue(lIndex, lItemProvider) and ShouldRetainItemProvider(lIndex, lItemProvider,
        lItemCount, aFirstVisibleIndex, aLastVisibleIndex, aFocusedIndex) then
      begin
        lRetainedIndexes.Add(lIndex);
      end else begin
        lRemovedIndexes.Add(lIndex);
        lRemovalFlags[lPosition] := True;
      end;
    end;

    if lRemovedIndexes.Count = 0 then
    begin
      Exit;
    end;
    RemoveItemProviderChildren(lRemovalFlags, lRemovedIndexes.Count);
    for lIndex in lRemovedIndexes do
    begin
      fItems.Remove(lIndex);
      fItemRawTexts.Remove(lIndex);
    end;
    fItemIndexes.Free;
    fItemIndexes := lRetainedIndexes;
    lRetainedIndexes := nil;
  finally
    lRetainedIndexes.Free;
    lRemovedIndexes.Free;
  end;
end;

procedure TAccessibilityListBoxProvider.RemoveItemProviderChildren(
  const aRemovalFlags: TArray<Boolean>; aRemovedCount: Integer);
var
  lItemProvider: IAccessibilityProviderNode;
  lPosition: Integer;
  lRemovedProviders: TList<IAccessibilityProviderNode>;
begin
  if RemoveChildNodesByIndexFlags(aRemovalFlags, aRemovedCount, False) then
  begin
    Exit;
  end;

  lRemovedProviders := TList<IAccessibilityProviderNode>.Create;
  try
    lRemovedProviders.Capacity := aRemovedCount;
    for lPosition := 0 to High(aRemovalFlags) do
    begin
      if aRemovalFlags[lPosition] and
        fItems.TryGetValue(fItemIndexes[lPosition], lItemProvider) then
      begin
        lRemovedProviders.Add(lItemProvider);
      end;
    end;
    if lRemovedProviders.Count > 0 then
    begin
      RemoveChildNodes(lRemovedProviders.ToArray, False);
    end;
  finally
    lRemovedProviders.Free;
  end;
end;

procedure TAccessibilityListBoxProvider.RemoveItemProvider(aIndex: Integer;
  const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
var
  lItemIndex: Integer;
begin
  lItemIndex := -1;
  fItemIndexes.BinarySearch(aIndex, lItemIndex);
  RemoveItemProviderAt(lItemIndex, aIndex, aProvider, aDisconnect);
end;

procedure TAccessibilityListBoxProvider.RemoveItemProviderAt(aItemPosition: Integer; aIndex: Integer;
  const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
begin
  if aProvider <> nil then
  begin
    RemoveChildNode(aProvider, aDisconnect);
  end;
  fItems.Remove(aIndex);
  fItemRawTexts.Remove(aIndex);
  if (aItemPosition >= 0) and (aItemPosition < fItemIndexes.Count) and
    (fItemIndexes[aItemPosition] = aIndex) then
  begin
    fItemIndexes.Delete(aItemPosition);
  end;
end;

procedure TAccessibilityListBoxProvider.ReconcilePreparedRetention(aFocusedIndex: Integer);
begin
  if (fListBox = nil) or not fPreparedValid then
  begin
    Exit;
  end;

  PruneItemProviders(fPreparedFirstVisibleIndex, fPreparedLastVisibleIndex, aFocusedIndex);
  if ListBoxItemIndexExists(fListBox, aFocusedIndex) and (ItemProvider(aFocusedIndex) = nil) then
  begin
    EnsureItemProvider(aFocusedIndex);
  end;
  fPreparedFocusedIndex := aFocusedIndex;
end;

function TAccessibilityListBoxProvider.RefreshSelectedIndexes: Boolean;
var
  lIndex: Integer;
  lSelectedIndexes: TArray<Integer>;
begin
  if (fListBox = nil) or not fListBox.MultiSelect then
  begin
    Result := fSelectedIndexesValid or (fSelectedIndexes.Count > 0);
    fSelectedIndexes.Clear;
    fSelectedIndexesValid := False;
    fSelectionDirty := False;
    Exit;
  end;

  if fSelectionTracking and fSelectedIndexesValid and not fSelectionDirty then
  begin
    Exit(False);
  end;

  lSelectedIndexes := ListBoxSelectedIndexes(fListBox);
  Result := not fSelectedIndexesValid or (fSelectedIndexes.Count <> Length(lSelectedIndexes));
  if not Result then
  begin
    for lIndex in lSelectedIndexes do
    begin
      if not fSelectedIndexes.Contains(lIndex) then
      begin
        Result := True;
        Break;
      end;
    end;
  end;

  if Result then
  begin
    RememberSelectedIndexes(lSelectedIndexes);
  end else begin
    fSelectionDirty := False;
  end;
end;

function TAccessibilityListBoxProvider.ShouldRetainItemProvider(aIndex: Integer;
  const aProvider: IAccessibilityProviderNode; aItemCount: Integer; aFirstVisibleIndex: Integer;
  aLastVisibleIndex: Integer; aFocusedIndex: Integer): Boolean;
begin
  Result := not aProvider.IsDisconnected and (aIndex >= 0) and (aIndex < aItemCount);
  if not Result then
  begin
    Exit;
  end;

  Result := ((aIndex >= aFirstVisibleIndex) and (aIndex <= aLastVisibleIndex)) or
    (aIndex = aFocusedIndex);
  if not Result and fListBox.MultiSelect then
  begin
    Result := fSelectedIndexes.Contains(aIndex);
  end;
end;

procedure TAccessibilityListBoxProvider.RememberChildrenPreparation(aFirstVisibleIndex: Integer;
  aLastVisibleIndex: Integer);
begin
  fPreparedCheckListRevision := fCheckListRevision;
  if fListBox = nil then
  begin
    fPreparedValid := False;
    Exit;
  end;

  fPreparedHandle := fListBox.Handle;
  fPreparedFirstVisibleIndex := aFirstVisibleIndex;
  fPreparedFocusedIndex := fListBox.ItemIndex;
  fPreparedItemCount := fListBox.Items.Count;
  fPreparedTopIndex := fListBox.TopIndex;
  fPreparedClientWidth := fListBox.ClientWidth;
  fPreparedClientHeight := fListBox.ClientHeight;
  fPreparedItemHeight := ListBoxWindowItemHeight(fListBox);
  fPreparedLastVisibleIndex := aLastVisibleIndex;
  fPreparedValid := True;
end;

procedure TAccessibilityListBoxProvider.RememberSelectedIndexes(const aSelectedIndexes: TArray<Integer>);
var
  lIndex: Integer;
begin
  fSelectedIndexes.Clear;
  for lIndex in aSelectedIndexes do
  begin
    fSelectedIndexes.Add(lIndex);
  end;
  fSelectedIndexesValid := True;
  fSelectionDirty := False;
end;

procedure TAccessibilityListBoxProvider.SelectionMayHaveChanged;
begin
  if fSelectionTracking then
  begin
    fSelectionDirty := True;
  end;
end;

procedure TAccessibilityListBoxProvider.StartSelectionTracking;
begin
  fSelectionTracking := True;
  fSelectionDirty := True;
end;

function TAccessibilityListBoxProvider.TryGetVisibleItemRange(out aFirstVisibleIndex: Integer;
  out aLastVisibleIndex: Integer): Boolean;
var
  i: Integer;
  lItemHeight: Integer;
  lItemRect: TRect;
  lLastIndex: Integer;
  lVisibleCount: Integer;
begin
  aFirstVisibleIndex := 0;
  aLastVisibleIndex := -1;
  Result := False;
  if (fListBox = nil) or (fListBox.Items.Count = 0) then
  begin
    Exit;
  end;

  lLastIndex := Pred(fListBox.Items.Count);
  aFirstVisibleIndex := EnsureRange(fListBox.TopIndex, 0, lLastIndex);
  if ListBoxUsesUniformItemHeight(fListBox) then
  begin
    lItemHeight := ListBoxWindowItemHeight(fListBox);
    if lItemHeight <= 0 then
    begin
      Exit;
    end;

    lVisibleCount := (Max(0, fListBox.ClientHeight) + lItemHeight - 1) div lItemHeight;
    if lVisibleCount <= 0 then
    begin
      Exit;
    end;

    aLastVisibleIndex := Min(lLastIndex, aFirstVisibleIndex + lVisibleCount - 1);
    Exit(True);
  end;

  for i := aFirstVisibleIndex to lLastIndex do
  begin
    TAccessibilityDiagnostics.RecordListBoxVisibleItemProbe;
    lItemRect := fListBox.ItemRect(i);
    if (i > aFirstVisibleIndex) and (lItemRect.Top >= fListBox.ClientHeight) then
    begin
      Break;
    end;

    if ListBoxItemRectIsVisible(fListBox, lItemRect) then
    begin
      aLastVisibleIndex := i;
      Result := True;
    end;
  end;
end;

function TAccessibilityListBoxProvider.TryGetPreparedItemRect(aIndex: Integer; out aItemRect: TRect): Boolean;
var
  lTop: Integer;
begin
  aItemRect := TRect.Empty;
  Result := False;
  if (fListBox = nil) or not fPreparedValid or not ListBoxUsesUniformItemHeight(fListBox) or
    not ChildrenPreparationIsCurrent or not ControlIsInActiveVisibleTree(fListBox) then
  begin
    Exit;
  end;

  if (aIndex < fPreparedTopIndex) or (aIndex >= fPreparedItemCount) or (fPreparedItemHeight <= 0) or
    (fPreparedClientWidth <= 0) then
  begin
    Exit;
  end;

  lTop := (aIndex - fPreparedTopIndex) * fPreparedItemHeight;
  aItemRect := Rect(0, lTop, fPreparedClientWidth, lTop + fPreparedItemHeight);
  Result := ListBoxItemRectIsVisible(fListBox, aItemRect);
end;

procedure TAccessibilityListBoxProvider.PrepareChildrenForNavigation;
var
  i: Integer;
  lFirstVisibleIndex: Integer;
  lFocusedIndex: Integer;
  lHasVisibleItems: Boolean;
  lSelectionChanged: Boolean;
  lVisibleLastIndex: Integer;
begin
  inherited PrepareChildrenForNavigation;
  if (fListBox = nil) or not fListBox.HandleAllocated or not ControlIsInActiveVisibleTree(fListBox) then
  begin
    Exit;
  end;

  lSelectionChanged := RefreshSelectedIndexes;
  if ChildrenPreparationIsCurrent then
  begin
    if lSelectionChanged or (fPreparedFocusedIndex <> fListBox.ItemIndex) then
    begin
      ReconcilePreparedRetention(fListBox.ItemIndex);
    end;
    Exit;
  end;

  TAccessibilityDiagnostics.RecordListBoxPrepareChildren;
  lFocusedIndex := fListBox.ItemIndex;
  if fListBox.Items.Count = 0 then
  begin
    PruneItemProviders(0, -1, -1);
    RememberChildrenPreparation(0, -1);
    Exit;
  end;

  lHasVisibleItems := TryGetVisibleItemRange(lFirstVisibleIndex, lVisibleLastIndex);
  PruneItemProviders(lFirstVisibleIndex, lVisibleLastIndex, lFocusedIndex);
  if lHasVisibleItems then
  begin
    for i := lFirstVisibleIndex to lVisibleLastIndex do
    begin
      EnsureItemProvider(i);
    end;
  end;

  if ((lFocusedIndex < lFirstVisibleIndex) or (lFocusedIndex > lVisibleLastIndex)) and
    ListBoxItemIndexExists(fListBox, lFocusedIndex) then
  begin
    EnsureItemProvider(lFocusedIndex);
  end;
  RememberChildrenPreparation(lFirstVisibleIndex, lVisibleLastIndex);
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

function TAccessibilityStringGridCellProvider.AddToSelection: HResult;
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

constructor TAccessibilityStringGridCellProvider.Create(aGridProvider: TAccessibilityStringGridProvider;
  aGrid: TDrawGrid; aCol: Integer; aRow: Integer; const aRuntimeId: array of Integer;
  const aApi: IAccessibilityUiaApi);
begin
  inherited CreateDrawGridItem(aGridProvider, aGrid, aCol, aRow, aRuntimeId, aApi);
  fGridProvider := aGridProvider;
  fGrid := aGrid;
  SetStringProperty(UIA_ClassNamePropertyId, 'TStringGridCell');
  SetStringProperty(UIA_HelpTextPropertyId, '');
end;

function TAccessibilityStringGridCellProvider.CellDescriptionIsVisible: Boolean;
var
  lCellRect: TRect;
begin
  Result := ControlIsInActiveVisibleTree(fGrid) and TryGetClippedGridCellRect(fGrid, fCol, fRow, lCellRect);
end;

function TAccessibilityStringGridCellProvider.CanReadCellDescription: Boolean;
begin
  if TAccessibilityEditProtection.ProcessAllowsReadback then
  begin
    Exit(True);
  end;
  if fGrid is TStringGrid then
  begin
    Exit(not StringGridCellDescriptionIsMasked(fGrid as TStringGrid, fCol, fRow));
  end;
  Result := not CellIsMasked;
end;

function TAccessibilityStringGridCellProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lCellProbeCount: Integer;
  lCellRect: TRect;
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
  lTopLeft: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if (fGrid = nil) or IsDisconnected or not fGrid.HandleAllocated then
  begin
    Exit;
  end;

  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if not lMetricsEnabled then
  begin
    if fGrid is TStringGrid then
    begin
      if not TryGetVisibleGridCellRect(fGrid, fCol, fRow, lCellRect) then
      begin
        Exit;
      end;
    end else if not TryGetClippedGridCellRect(fGrid, fCol, fRow, lCellRect) then
    begin
      Exit;
    end;

    lTopLeft := fGrid.ClientToScreen(lCellRect.TopLeft);
    aValue.Left := lTopLeft.X;
    aValue.Top := lTopLeft.Y;
    aValue.Width := lCellRect.Width;
    aValue.Height := lCellRect.Height;
    Result := True;
    Exit;
  end;

  lCellProbeCount := 0;
  lStopwatch := TStopwatch.StartNew;

  try
    if lMetricsEnabled then
    begin
      Inc(lCellProbeCount);
    end;

    if fGrid is TStringGrid then
    begin
      if not TryGetVisibleGridCellRect(fGrid, fCol, fRow, lCellRect) then
      begin
        Exit;
      end;
    end else if not TryGetClippedGridCellRect(fGrid, fCol, fRow, lCellRect) then
    begin
      Exit;
    end;

    lTopLeft := fGrid.ClientToScreen(lCellRect.TopLeft);
    aValue.Left := lTopLeft.X;
    aValue.Top := lTopLeft.Y;
    aValue.Width := lCellRect.Width;
    aValue.Height := lCellRect.Height;
    Result := True;
  finally
    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordStringGridCellBounds(lCellProbeCount, lStopwatch.ElapsedTicks);
    end;
  end;
end;

function TAccessibilityStringGridCellProvider.CellIsMasked: Boolean;
begin
  Result := False;
  if IsDisconnected then
  begin
    Exit;
  end;
  if fGrid is TStringGrid then
  begin
    Exit(TAccessibilityGridText.CellIsMasked(fGrid as TStringGrid, fCol, fRow));
  end;
  Result := (fCol = fGrid.Col) and GridEditorIsMasked(fGrid, fRow);
end;

function TAccessibilityStringGridCellProvider.HasMaskedCellValue: Boolean;
begin
  // The generic in-place EDIT keeps its native value and the cell keeps its existing patterns.
  Result := False;
  if IsDisconnected or not (fGrid is TStringGrid) then
  begin
    Exit;
  end;
  Result := (TAccessibilityGridText.UsesTmsMaskPolicy(fGrid as TStringGrid) or
    GridHeaderNeedsTmsMaskPolicy(fGrid as TStringGrid, fCol, fRow)) and inherited HasMaskedCellValue;
end;

function TAccessibilityStringGridCellProvider.ReadCellText(aAllowMasked: Boolean): string;
begin
  Result := '';
  if not IsDisconnected and (fGrid is TStringGrid) then
  begin
    Result := TAccessibilityGridText.ReadCellText(fGrid as TStringGrid, fCol, fRow, aAllowMasked);
  end;
end;

function TAccessibilityStringGridCellProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := nil;
  if IsDisconnected then
  begin
    Exit;
  end;

  if aPatternId = UIA_GridItemPatternId then
  begin
    Exit(Self as IGridItemProvider);
  end;

  if aPatternId = UIA_SelectionItemPatternId then
  begin
    Exit(Self as ISelectionItemProvider);
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TAccessibilityStringGridCellProvider.DoSetFocus: HResult;
begin
  Result := UIA_E_NOTSUPPORTED;
end;

function TAccessibilityStringGridCellProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_IsOffscreenPropertyId:
      aValue := not IsVisibleCell;
    UIA_HasKeyboardFocusPropertyId:
      aValue := (fGridProvider <> nil) and (fGrid.Col = fCol) and (fGrid.Row = fRow) and
        not GridUsesRowSelection(fGrid) and fGridProvider.GridOwnsFocus and
        ControlIsInActiveVisibleTree(fGrid) and fGridProvider.CanExposeFocusedItem;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

function TAccessibilityStringGridCellProvider.Get_Column(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_Column');
    aRetVal := fCol;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_Column', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridCellProvider.Get_ColumnSpan(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ColumnSpan');
    aRetVal := 1;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ColumnSpan', ExceptObject);
    aRetVal := 1;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridCellProvider.Get_ContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ContainingGrid');
    Result := GetContainingGrid(aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ContainingGrid', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridCellProvider.GetContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
begin
  aRetVal := nil;
  if IsDisconnected or (fGridProvider = nil) then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  aRetVal := fGridProvider.RawElementProvider;
  TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
  Result := S_OK;
end;

function TAccessibilityStringGridCellProvider.Get_IsSelected(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelected');
    aRetVal := False;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if (fGrid.Col = fCol) and (fGrid.Row = fRow) then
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

function TAccessibilityStringGridCellProvider.Get_Row(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_Row');
    aRetVal := fRow;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_Row', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridCellProvider.Get_RowSpan(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_RowSpan');
    aRetVal := 1;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_RowSpan', ExceptObject);
    aRetVal := 1;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridCellProvider.Get_SelectionContainer(out aRetVal: IRawElementProviderSimple):
  HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_SelectionContainer');
    Result := GetContainingGrid(aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_SelectionContainer', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridCellProvider.IsVisibleCell: Boolean;
begin
  Result := (fGrid <> nil) and ControlIsInActiveVisibleTree(fGrid) and GridCellIsVisible(fGrid, fCol, fRow);
end;

function TAccessibilityStringGridCellProvider.RemoveFromSelection: HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('RemoveFromSelection');
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := E_NOTIMPL;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA RemoveFromSelection', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridCellProvider.Select: HResult;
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

function TAccessibilityStringGridCellProvider.SelectCore: HResult;
begin
  if IsDisconnected or (fGrid = nil) or not IsVisibleCell then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  if (fGrid.Row = fRow) and (GridUsesRowSelection(fGrid) or (fGrid.Col = fCol)) then
  begin
    Exit(S_OK);
  end;

  // Col and Row each call FocusCell. Call it once with both requested coordinates
  // so VCL evaluates OnSelectCell and updates the editor for a single move.
  TAccessibilityDrawGridAccess(fGrid).FocusCell(fCol, fRow, True);
  if IsDisconnected or not IsVisibleCell then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  if (fGrid.Row <> fRow) or (not GridUsesRowSelection(fGrid) and (fGrid.Col <> fCol)) then
  begin
    Exit(E_FAIL);
  end;
  Result := S_OK;
end;

function TAccessibilityStringGridRowProvider.AddToSelection: HResult;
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

constructor TAccessibilityStringGridRowProvider.Create(aGridProvider: TAccessibilityStringGridProvider;
  aGrid: TDrawGrid; aRow: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode(aRuntimeId, 0, aApi, aGrid);
  fGridProvider := aGridProvider;
  fGrid := aGrid;
  fRow := aRow;
  SetProperty(UIA_ControlTypePropertyId, UIA_DataItemControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, 'TStringGridRow');
  SetProperty(UIA_HelpTextPropertyId, '');
end;

function TAccessibilityStringGridRowProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lCellProbeCount: Integer;
  lCol: Integer;
  lFirstScrollableCol: Integer;
  lFixedColCount: Integer;
  lHeight: Integer;
  lLastScrollableCol: Integer;
  lLeft: Integer;
  lMetricsEnabled: Boolean;
  lRight: Integer;
  lStopwatch: TStopwatch;
  lTop: Integer;
  lTopLeft: TPoint;
  lVisibleCellFound: Boolean;
begin
  aValue := Default(UiaRect);
  Result := False;
  if (fGrid = nil) or IsDisconnected or not fGrid.HandleAllocated or not ControlIsInActiveVisibleTree(fGrid) or
    (fRow < 0) or (fRow >= fGrid.RowCount) then
  begin
    Exit;
  end;

  lLeft := MaxInt;
  lRight := 0;
  lTop := 0;
  lHeight := 0;
  lVisibleCellFound := False;
  lCellProbeCount := 0;
  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;

  try
    lFixedColCount := Min(fGrid.FixedCols, fGrid.ColCount); //PALOFF WARN52 same-width bounded count
    for lCol := 0 to Pred(lFixedColCount) do
    begin
      IncludeGridRowBoundsCell(fGrid, fRow, lCol, lLeft, lRight, lTop, lHeight, lVisibleCellFound,
        lMetricsEnabled, lCellProbeCount);
    end;

    if fGrid.ColCount > 0 then
    begin
      lFirstScrollableCol := EnsureRange(fGrid.LeftCol, 0, Pred(fGrid.ColCount));
      lLastScrollableCol := Min(Pred(fGrid.ColCount), lFirstScrollableCol + Max(0, fGrid.VisibleColCount) + 1);
      for lCol := lFirstScrollableCol to lLastScrollableCol do
      begin
        if lCol >= lFixedColCount then
        begin
          IncludeGridRowBoundsCell(fGrid, fRow, lCol, lLeft, lRight, lTop, lHeight, lVisibleCellFound,
            lMetricsEnabled, lCellProbeCount);
        end;
      end;
    end;
  finally
    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordStringGridRowBounds(lCellProbeCount, lStopwatch.ElapsedTicks);
    end;
  end;

  if not lVisibleCellFound then
  begin
    Exit;
  end;

  lTopLeft := fGrid.ClientToScreen(Point(lLeft, lTop));
  aValue.Left := lTopLeft.X;
  aValue.Top := lTopLeft.Y;
  aValue.Width := lRight - lLeft;
  aValue.Height := lHeight;
  Result := True;
end;

function TAccessibilityStringGridRowProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := nil;
  if IsDisconnected then
  begin
    Exit;
  end;

  if aPatternId = UIA_GridItemPatternId then
  begin
    Exit(Self as IGridItemProvider);
  end;

  if aPatternId = UIA_SelectionItemPatternId then
  begin
    Exit(Self as ISelectionItemProvider);
  end;
end;

function TAccessibilityStringGridRowProvider.DoSetFocus: HResult;
begin
  Result := UIA_E_NOTSUPPORTED;
end;

function TAccessibilityStringGridRowProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_NamePropertyId:
      aValue := GridRowAccessibleText(fGrid, fRow, Self);
    UIA_IsPasswordPropertyId:
      aValue := GridRowIsMasked(fGrid, fRow, Self);
    UIA_IsOffscreenPropertyId:
      aValue := not IsVisibleRow;
    UIA_HasKeyboardFocusPropertyId:
      aValue := (fGridProvider <> nil) and (fGrid.Row = fRow) and GridUsesRowSelection(fGrid) and
        fGridProvider.GridOwnsFocus and fGridProvider.CanExposeFocusedItem;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

function TAccessibilityStringGridRowProvider.Get_Column(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_Column');
    aRetVal := 0;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_Column', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridRowProvider.Get_ColumnSpan(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ColumnSpan');
    aRetVal := 0;
    if IsDisconnected or (fGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fGrid.ColCount;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ColumnSpan', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridRowProvider.Get_ContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ContainingGrid');
    Result := GetContainingGrid(aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ContainingGrid', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridRowProvider.GetContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
begin
  aRetVal := nil;
  if IsDisconnected or (fGridProvider = nil) then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  aRetVal := fGridProvider.RawElementProvider;
  TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
  Result := S_OK;
end;

function TAccessibilityStringGridRowProvider.Get_IsSelected(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelected');
    aRetVal := False;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := (fGrid <> nil) and (fGrid.Row = fRow);
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsSelected', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridRowProvider.Get_Row(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_Row');
    aRetVal := fRow;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_Row', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridRowProvider.Get_RowSpan(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_RowSpan');
    aRetVal := 1;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_RowSpan', ExceptObject);
    aRetVal := 1;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridRowProvider.Get_SelectionContainer(out aRetVal: IRawElementProviderSimple):
  HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_SelectionContainer');
    Result := GetContainingGrid(aRetVal);
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_SelectionContainer', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridRowProvider.IsVisibleRow: Boolean;
begin
  Result := GridRowIsVisible(fGrid, fRow);
end;

function TAccessibilityStringGridRowProvider.CanReadColumnDescription(aCol: Integer): Boolean;
begin
  if TAccessibilityEditProtection.ProcessAllowsReadback then
  begin
    Exit(True);
  end;
  if fGrid is TStringGrid then
  begin
    Exit(not StringGridCellDescriptionIsMasked(fGrid as TStringGrid, aCol, fRow));
  end;
  Result := (aCol <> fGrid.Col) or not GridEditorIsMasked(fGrid, fRow);
end;

function TAccessibilityStringGridRowProvider.TryGetOnDemandName(out aName: string): Boolean;
var
  lCol: Integer;
  lDeclaration: TAccessibilityGridDescriptionDeclaration;
  lDescriptions: TArray<string>;
  lFirstScrollableCol: Integer;
  lGridCol: Integer;
  lFixedColCount: Integer;
  lLastScrollableCol: Integer;
  lName: string;
  lReadable: Boolean;
  lSize: TSize;

  function CollectDescription(aCol, aIndex: Integer): Boolean;
  begin
    if GridCellIsVisible(fGrid, aCol, fRow) then
    begin
      lDeclaration := TAccessibilityGridDescriptionDeclaration.Find(fGrid);
      if lDeclaration = nil then
      begin
        Exit(False);
      end;
      lDescriptions[aIndex] := TAccessibilityText.Clean(ReadGridCellDescription(fGrid, aCol, fRow,
        lDeclaration.Callback));
    end;
    Result := GridNameSourceCurrent(fGrid, Self, lSize) and IsVisibleRow;
  end;

begin
  aName := '';
  Result := False;
  if IsDisconnected or not GridDescriptionReadAllowed or not IsVisibleRow or
    (TAccessibilityGridDescriptionDeclaration.Find(fGrid) = nil) then
  begin
    Exit;
  end;

  lSize := TSize.Create(fGrid.ColCount, fGrid.RowCount);
  lFixedColCount := Min(fGrid.FixedCols, fGrid.ColCount); //PALOFF WARN52 same-width bounded count
  lFirstScrollableCol := Max(lFixedColCount, fGrid.LeftCol);
  lLastScrollableCol := Min(Pred(fGrid.ColCount), lFirstScrollableCol + Max(0, fGrid.VisibleColCount) + 1);
  SetLength(lDescriptions, lFixedColCount + Max(0, lLastScrollableCol - lFirstScrollableCol + 1));
  // Collect results before checking privacy. A later callback can change an earlier cell's policy.
  for lCol := 0 to Pred(lFixedColCount) do
  begin
    if not CollectDescription(lCol, lCol) then
    begin
      Exit(not IsDisconnected);
    end;
  end;
  for lCol := lFirstScrollableCol to lLastScrollableCol do
  begin
    if not CollectDescription(lCol, lFixedColCount + lCol - lFirstScrollableCol) then
    begin
      Exit(not IsDisconnected);
    end;
  end;

  for lCol := 0 to High(lDescriptions) do
  begin
    if lDescriptions[lCol] = '' then
    begin
      Continue;
    end;
    lGridCol := lCol;
    if lCol >= lFixedColCount then
    begin
      lGridCol := lFirstScrollableCol + lCol - lFixedColCount;
    end;
    lReadable := CanReadColumnDescription(lGridCol);
    if not GridNameSourceCurrent(fGrid, Self, lSize) or not IsVisibleRow then
    begin
      Exit(not IsDisconnected);
    end;
    if not lReadable or not GridCellIsVisible(fGrid, lGridCol, fRow) then
    begin
      lDescriptions[lCol] := '';
    end;
  end;
  for var lDescription in lDescriptions do
  begin
    if lDescription = '' then
    begin
      Continue;
    end;
    if lName <> '' then
    begin
      lName := lName + ', ';
    end;
    lName := lName + lDescription;
  end;
  aName := lName;
  Result := aName <> '';
end;

function TAccessibilityStringGridRowProvider.RemoveFromSelection: HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('RemoveFromSelection');
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := E_NOTIMPL;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA RemoveFromSelection', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridRowProvider.Select: HResult;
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

function TAccessibilityStringGridRowProvider.SelectCore: HResult;
begin
  if IsDisconnected or not GridUsesRowSelection(fGrid) or not IsVisibleRow then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  fGrid.Row := fRow;
  if IsDisconnected or not GridUsesRowSelection(fGrid) or not IsVisibleRow then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  if fGrid.Row <> fRow then
  begin
    Exit(E_FAIL);
  end;
  Result := S_OK;
end;

function GridPreparationTick: UInt64;
var
  lClock: TAccessibilityGridClock;
begin
  lClock := gGridPreparationClock;
  if Assigned(lClock) then
  begin
    Result := lClock();
  end else begin
    Result := GetTickCount64;
  end;
end;

class function TAccessibilityGridPreparationWatch.SetClockForTests(
  aClock: TAccessibilityGridClock): TAccessibilityGridClock;
begin
  Result := gGridPreparationClock;
  gGridPreparationClock := aClock;
end;

destructor TAccessibilityGridPreparationWatch.Destroy;
begin
  Detach;
  inherited Destroy;
end;

procedure TAccessibilityGridPreparationWatch.Detach;
begin
  if fHandle <> 0 then
  begin
    RemoveWindowSubclass(fHandle, WindowMessage, UINT_PTR(Self));
    fHandle := 0;
  end;
  fChanged := True;
  fRedrawDisabled := False;
end;

procedure TAccessibilityGridPreparationWatch.Watch(aHandle: HWND);
var
  lCommonControls: TInitCommonControlsEx;
begin
  if fHandle = aHandle then
  begin
    Exit;
  end;
  Detach;
  if aHandle = 0 then
  begin
    Exit;
  end;
  if not SetWindowSubclass(aHandle, WindowMessage, UINT_PTR(Self), DWORD_PTR(Self)) then
  begin
    // The Delphi wrapper needs common controls initialization even in a VCL
    // host that only creates standard USER32 windows.
    lCommonControls.dwSize := SizeOf(lCommonControls);
    lCommonControls.dwICC := ICC_STANDARD_CLASSES;
    if not InitCommonControlsEx(lCommonControls) or
      not SetWindowSubclass(aHandle, WindowMessage, UINT_PTR(Self), DWORD_PTR(Self)) then
    begin
      Exit;
    end;
  end;
  fHandle := aHandle;
end;

procedure TAccessibilityGridPreparationWatch.Remember;
const
  cMaxAgeMs = 100;
begin
  fExpiresAt := GridPreparationTick + cMaxAgeMs;
  fChanged := False;
end;

function TAccessibilityGridPreparationWatch.IsCurrent: Boolean;
begin
  if (fHandle = 0) or fChanged or fRedrawDisabled or not IsWindowVisible(fHandle) or
    GetUpdateRect(fHandle, nil, False) then
  begin
    Exit(False);
  end;
  Result := GridPreparationTick < fExpiresAt;
end;

class function TAccessibilityGridPreparationWatch.WindowMessage(aHandle: HWND; aMessage: UINT;
  aWParam: WPARAM; aLParam: LPARAM; aSubclass: UINT_PTR; aData: DWORD_PTR): LRESULT;
var
  lWatch: TAccessibilityGridPreparationWatch;
begin
  lWatch := TAccessibilityGridPreparationWatch(Pointer(aData));
  case aMessage of
    WM_NCDESTROY:
      lWatch.Detach;
    WM_SETREDRAW:
      begin
        lWatch.fRedrawDisabled := aWParam = 0;
        lWatch.fChanged := True;
      end;
    WM_PAINT, WM_ERASEBKGND, WM_SIZE, WM_WINDOWPOSCHANGED, WM_HSCROLL, WM_VSCROLL,
    WM_MOUSEWHEEL, WM_MOUSEHWHEEL, WM_SETFONT, WM_DPICHANGED, WM_SHOWWINDOW:
      lWatch.fChanged := True;
  end;
  Result := DefSubclassProc(aHandle, aMessage, aWParam, aLParam);
end;

function TAccessibilityGridViewport.TAxis.Capture(const aAxis: TGridAxisDrawInfo;
  aClientExtent: Integer): Boolean;
const
  cMaxTrackedExtents = 512;
  cFallbackExtents = 8;
var
  i: Integer;
  lBoundary: Integer;
  lExtent: Integer;
  lIndex: Integer;
  lLastProbe: Integer;
  lProbedCount: Integer;
  lFixedProbeCount: Integer;
  lScrollExtents: array[0..cMaxTrackedExtents - 1] of Integer;
begin
  FixedCount := aAxis.FixedCellCount;
  FirstScrollable := aAxis.FirstGridCell;
  GetExtent := aAxis.GetExtent;
  LastCandidate := FirstScrollable - 1;
  Extents := nil;
  if FixedCount > cMaxTrackedExtents then
  begin
    Exit(False);
  end;

  // Match CalcDrawInfoXY's stopping rule. A run of hidden rows can leave
  // LastFullVisibleCell behind the last extent the VCL actually inspected.
  // The cache must keep those extents too, or decline reuse for a long run.
  lBoundary := aAxis.FixedBoundary;
  lLastProbe := Min(Pred(aAxis.GridCellCount), FirstScrollable + cMaxTrackedExtents - FixedCount - 1);
  lProbedCount := 0;
  for i := FirstScrollable to lLastProbe do
  begin
    lExtent := GetExtent(i);
    lScrollExtents[lProbedCount] := lExtent;
    Inc(lProbedCount);
    if lExtent >= 0 then
    begin
      Inc(lBoundary, lExtent + aAxis.EffectiveLineWidth);
      if lBoundary > aClientExtent + aAxis.EffectiveLineWidth then
      begin
        LastCandidate := Min(Pred(aAxis.GridCellCount), Max(FirstScrollable, i - 1) + 2);
        lLastProbe := Max(i, LastCandidate);
        Break;
      end;
      LastCandidate := i;
    end;
  end;
  Result := (lBoundary > aClientExtent + aAxis.EffectiveLineWidth) or
    (lLastProbe = Pred(aAxis.GridCellCount));
  if Result and (lBoundary <= aClientExtent + aAxis.EffectiveLineWidth) then
  begin
    LastCandidate := Min(Pred(aAxis.GridCellCount), Max(FirstScrollable, LastCandidate) + 2);
  end;

  lFixedProbeCount := FixedCount;
  if not Result or (FixedCount + Max(0, lLastProbe - FirstScrollable + 1) > cMaxTrackedExtents) then
  begin
    // Compare the leading slots directly. Finding a newly visible slot inside an
    // unsampled hidden run requires the timed refresh.
    lLastProbe := Min(Pred(aAxis.GridCellCount), FirstScrollable + cFallbackExtents - 1);
    Result := False;
  end;

  SetLength(Extents, lFixedProbeCount + Max(0, lLastProbe - FirstScrollable + 1));
  for i := 0 to Pred(lFixedProbeCount) do
  begin
    Extents[i] := GetExtent(i);
  end;
  lIndex := lFixedProbeCount;
  for i := FirstScrollable to lLastProbe do
  begin
    if i - FirstScrollable < lProbedCount then
    begin
      Extents[lIndex] := lScrollExtents[i - FirstScrollable];
    end else begin
      Extents[lIndex] := GetExtent(i);
    end;
    Inc(lIndex);
  end;
end;

function TAccessibilityGridViewport.TAxis.Matches: Boolean;
var
  lExtentAt: TGetExtentsFunc;
  lExpected: PInteger;
  lCount: Integer;
  lIndex: Integer;
  i: Integer;
begin
  lExtentAt := GetExtent;
  lCount := Length(Extents);
  lExpected := Pointer(Extents);
  if FirstScrollable = FixedCount then
  begin
    // The fixed and scrollable slots are contiguous at the scroll origin.
    for i := 0 to lCount - 1 do
    begin
      if lExpected^ <> lExtentAt(i) then
      begin
        Exit(False);
      end;
      Inc(lExpected);
    end;
    Exit(True);
  end;
  for i := 0 to Min(FixedCount, lCount) - 1 do
  begin
    if lExpected^ <> lExtentAt(i) then
    begin
      Exit(False);
    end;
    Inc(lExpected);
  end;
  lIndex := FirstScrollable;
  for i := FixedCount to lCount - 1 do
  begin
    if lExpected^ <> lExtentAt(lIndex) then
    begin
      Exit(False);
    end;
    Inc(lIndex);
    Inc(lExpected);
  end;
  Result := True;
end;

procedure TAccessibilityGridViewport.Capture(aGrid: TDrawGrid);
var
  lDrawInfo: TGridDrawInfo;
  lColumnsExact: Boolean;
  lClient: TRect;
begin
  fHandle := aGrid.Handle;
  lClient := aGrid.ClientRect;
  fClientSize := Point(lClient.Width, lClient.Height);
  fGridSize := Point(aGrid.ColCount, aGrid.RowCount);
  fOptions := aGrid.Options;
  fLineWidth := aGrid.GridLineWidth;
  fBiDiMode := aGrid.BiDiMode;
  fPpi := aGrid.CurrentPPI;
  fFontHeight := aGrid.Font.Height;
  if (aGrid.FixedCols > 512) or (aGrid.FixedRows > 512) then
  begin
    fColumns := Default(TAxis);
    fRows := Default(TAxis);
    fColumns.FixedCount := aGrid.FixedCols;
    fRows.FixedCount := aGrid.FixedRows;
    fColumns.FirstScrollable := aGrid.LeftCol;
    fRows.FirstScrollable := aGrid.TopRow;
    fValid := False;
  end else begin
    TAccessibilityDrawGridAccess(aGrid).CalcFixedInfo(lDrawInfo); //PALOFF STWA6 protected VCL draw info
    lColumnsExact := fColumns.Capture(lDrawInfo.Horz, fClientSize.X);
    fValid := fRows.Capture(lDrawInfo.Vert, fClientSize.Y) and lColumnsExact;
  end;
end;

function TAccessibilityGridViewport.IsExact: Boolean;
begin
  Result := fValid;
end;

function TAccessibilityGridViewport.Matches(aGrid: TDrawGrid): Boolean;
var
  lClient: TRect;
  lHandle: HWND;
begin
  lHandle := TAccessibilityDrawGridAccess(aGrid).WindowHandle; //PALOFF STWA6 read the allocated HWND
  if (lHandle = 0) or (fHandle <> lHandle) then
  begin
    Exit(False);
  end;
  lClient := aGrid.ClientRect;
  Result := (fClientSize.X = lClient.Width) and (fClientSize.Y = lClient.Height) and
    (fGridSize.X = aGrid.ColCount) and (fGridSize.Y = aGrid.RowCount) and
    (fColumns.FixedCount = aGrid.FixedCols) and (fRows.FixedCount = aGrid.FixedRows) and
    (fColumns.FirstScrollable = aGrid.LeftCol) and (fRows.FirstScrollable = aGrid.TopRow) and
    (fOptions = aGrid.Options) and (fLineWidth = aGrid.GridLineWidth) and
    (fBiDiMode = aGrid.BiDiMode) and (fPpi = aGrid.CurrentPPI) and
    (fFontHeight = aGrid.Font.Height) and fColumns.Matches and fRows.Matches;
end;

function TAccessibilityGridViewport.ContainsCell(aCol, aRow: Integer): Boolean;
begin
  Result := (aCol >= 0) and (aRow >= 0) and
    ((aCol < fColumns.FixedCount) or ((aCol >= fColumns.FirstScrollable) and (aCol <= fColumns.LastCandidate))) and
    ((aRow < fRows.FixedCount) or ((aRow >= fRows.FirstScrollable) and (aRow <= fRows.LastCandidate)));
end;

function TAccessibilityGridViewport.ColumnAt(aIndex: Integer): Integer;
begin
  Result := aIndex;
  if aIndex >= fColumns.FixedCount then
  begin
    Result := fColumns.FirstScrollable + aIndex - fColumns.FixedCount;
  end;
end;

function TAccessibilityGridViewport.ColumnCount: Integer;
begin
  Result := fColumns.FixedCount + Max(0, fColumns.LastCandidate - fColumns.FirstScrollable + 1);
end;

function TAccessibilityGridViewport.RowAt(aIndex: Integer): Integer;
begin
  Result := aIndex;
  if aIndex >= fRows.FixedCount then
  begin
    Result := fRows.FirstScrollable + aIndex - fRows.FixedCount;
  end;
end;

function TAccessibilityGridViewport.RowCount: Integer;
begin
  Result := fRows.FixedCount + Max(0, fRows.LastCandidate - fRows.FirstScrollable + 1);
end;

procedure TAccessibilityStringGridProvider.BuildVisibleCells;
begin
  RefreshVisibleCells;
  if GridUsesRowSelection(fGrid) then
  begin
    RefreshVisibleRows;
  end;
  RememberChildrenPreparation;
end;

function TAccessibilityStringGridProvider.CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean;
begin
  Result := ChildrenPreparationIsCurrent and HasCurrentChildIndex(aChild);
end;

function TAccessibilityStringGridProvider.CellProvider(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
begin
  if not fCells.TryGetValue(CellKey(aCol, aRow), Result) then
  begin
    Result := nil;
  end else if Result.IsDisconnected then
  begin
    Result := nil;
  end;
end;

function TAccessibilityStringGridProvider.ChildrenPreparationIsCurrent: Boolean;
begin
  Result := False;
  if (fGrid = nil) or not fPreparedValid or IsDisconnected then
  begin
    Exit;
  end;

  if fPreparedViewport.IsExact then
  begin
    Exit(ControlIsInActiveVisibleTree(fGrid) and fPreparedViewport.Matches(fGrid));
  end;

  Result := fGrid.Showing and not TAccessibilityDrawGridAccess(fGrid).IsUpdating and //PALOFF STWA6 VCL redraw state
    (fPreparationWatch <> nil) and fPreparationWatch.IsCurrent and fPreparedViewport.Matches(fGrid);
end;

procedure TAccessibilityStringGridProvider.ClearRowProviders;
var
  lPair: TPair<Integer, IAccessibilityProviderNode>;
  lRowProvider: IAccessibilityProviderNode;
  lRowsToRemove: TList<Integer>;
  lRow: Integer;
begin
  lRowsToRemove := TList<Integer>.Create;
  try
    for lPair in fRows do
    begin
      lRowsToRemove.Add(lPair.Key);
    end;

    for lRow in lRowsToRemove do
    begin
      if fRows.TryGetValue(lRow, lRowProvider) then
      begin
        fRows.Remove(lRow);
        RemoveChildNode(lRowProvider, True);
      end;
    end;
  finally
    lRowsToRemove.Free;
  end;
end;

function TAccessibilityStringGridProvider.EnsureCellProvider(aCol: Integer; aRow: Integer):
  IAccessibilityProviderNode;
begin
  PrepareChildrenForNavigation;
  Result := CellProvider(aCol, aRow);
  if Result = nil then
  begin
    Result := EnsureCellProviderDirect(aCol, aRow);
    if Result <> nil then
    begin
      // A virtual cell added by GetItem is outside the prepared viewport.
      fPreparedValid := False;
    end;
  end;
end;

function TAccessibilityStringGridProvider.EnsureCellProviderDirect(aCol: Integer; aRow: Integer):
  IAccessibilityProviderNode;
var
  lKey: Int64;
begin
  lKey := CellKey(aCol, aRow);
  Result := CellProvider(aCol, aRow);
  if Result = nil then
  begin
    fCells.Remove(lKey);
  end;

  if (Result = nil) and (fGrid <> nil) and fGrid.HandleAllocated and
    ((fGrid is TStringGrid) or IsVisibleCell(aCol, aRow)) and (aCol >= 0) and (aCol < fGrid.ColCount) and (aRow >= 0) and (aRow < fGrid.RowCount) then
  begin
    Result := TAccessibilityStringGridCellProvider.Create(Self, fGrid, aCol, aRow,
      [fProviderRuntimeId, aRow, aCol], fUiaApi) as
      IAccessibilityProviderNode;
    AddChild(Result);
    fCells.Add(lKey, Result);
  end;
end;

function TAccessibilityStringGridProvider.HeaderProviderAt(aCol, aRow: Integer): IAccessibilityProviderNode;
begin
  Result := nil;
  if IsVisibleCell(aCol, aRow) then
  begin
    Result := CellProvider(aCol, aRow);
    if Result = nil then
    begin
      Result := EnsureCellProvider(aCol, aRow);
    end;
  end;
end;

function TAccessibilityStringGridProvider.EnsureRowProvider(aRow: Integer): IAccessibilityProviderNode;
begin
  PrepareChildrenForNavigation;
  Result := EnsureRowProviderDirect(aRow);
end;

function TAccessibilityStringGridProvider.EnsureRowProviderDirect(aRow: Integer): IAccessibilityProviderNode;
begin
  Result := RowProvider(aRow);
  if Result = nil then
  begin
    fRows.Remove(aRow);
  end;

  if (Result = nil) and (fGrid <> nil) and GridUsesRowSelection(fGrid) and GridRowIsVisible(fGrid, aRow) then
  begin
    Result := TAccessibilityStringGridRowProvider.Create(Self, fGrid, aRow,
      [fProviderRuntimeId, aRow, -1],
      fUiaApi) as IAccessibilityProviderNode;
    AddChild(Result);
    fRows.Add(aRow, Result);
  end;
end;

procedure TAccessibilityStringGridProvider.EnsureVisibleCellProvider(aCol: Integer; aRow: Integer;
  aMetricsEnabled: Boolean; var aCellProbeCount: Integer; var aCreatedCount: Integer);
var
  lCell: IAccessibilityProviderNode;
begin
  if aMetricsEnabled then
  begin
    Inc(aCellProbeCount);
  end;

  if (CellProvider(aCol, aRow) = nil) and IsVisibleCell(aCol, aRow) then
  begin
    lCell := TAccessibilityStringGridCellProvider.Create(Self, fGrid, aCol, aRow,
      [fProviderRuntimeId, aRow, aCol], fUiaApi);
    AddChild(lCell);
    fCells.Add(CellKey(aCol, aRow), lCell);
    if aMetricsEnabled then
    begin
      Inc(aCreatedCount);
    end;
  end;
end;

procedure TAccessibilityStringGridProvider.EnsureVisibleRowProvider(aRow: Integer; aMetricsEnabled: Boolean;
  var aRowProbeCount: Integer; var aCreatedCount: Integer);
var
  lRowProvider: IAccessibilityProviderNode;
begin
  if aMetricsEnabled then
  begin
    Inc(aRowProbeCount);
  end;

  if GridRowIsVisible(fGrid, aRow) and (RowProvider(aRow) = nil) then
  begin
    lRowProvider := TAccessibilityStringGridRowProvider.Create(Self, fGrid, aRow,
      [fProviderRuntimeId, aRow, -1], fUiaApi) as IAccessibilityProviderNode;
    AddChild(lRowProvider);
    fRows.Add(aRow, lRowProvider);
    if aMetricsEnabled then
    begin
      Inc(aCreatedCount);
    end;
  end;
end;

procedure TAccessibilityStringGridProvider.RefreshVisibleCells;
var
  lCellProbeCount: Integer;
  lCol: Integer;
  lCreatedCount: Integer;
  lFixedColCount: Integer;
  lFixedRowCount: Integer;
  lFirstScrollableCol: Integer;
  lFirstScrollableRow: Integer;
  lKey: Int64;
  lRemovalIndex: Integer;
  lRemovedCells: TArray<IAccessibilityProviderNode>;
  lKeysToRemove: TList<Int64>;
  lLastScrollableCol: Integer;
  lLastScrollableRow: Integer;
  lGridHasWindow: Boolean;
  lGridIsVisible: Boolean;
  lMetricsEnabled: Boolean;
  lPair: TPair<Int64, IAccessibilityProviderNode>;
  lRow: Integer;
  lStopwatch: TStopwatch;
begin
  if (fGrid = nil) or IsDisconnected or TAccessibilityVclAdapters.ShouldRetainGridChildren(fGrid) then
  begin
    Exit;
  end;

  lGridHasWindow := fGrid.HandleAllocated;
  lGridIsVisible := lGridHasWindow and ControlIsInActiveVisibleTree(fGrid);
  lCellProbeCount := 0;
  lCreatedCount := 0;
  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;

  lKeysToRemove := nil;
  try
    for lPair in fCells do
    begin
      if not lGridHasWindow or lPair.Value.IsDisconnected or (CellKeyCol(lPair.Key) < 0) or
        (CellKeyCol(lPair.Key) >= fGrid.ColCount) or (CellKeyRow(lPair.Key) < 0) or
        (CellKeyRow(lPair.Key) >= fGrid.RowCount) or
        (lGridIsVisible and not IsVisibleCell(CellKeyCol(lPair.Key), CellKeyRow(lPair.Key))) then
      begin
        if lKeysToRemove = nil then
        begin
          lKeysToRemove := TList<Int64>.Create;
          if lMetricsEnabled then
          begin
            TAccessibilityDiagnostics.RecordStringGridRefreshScratchListAllocation(1);
          end;
        end;
        lKeysToRemove.Add(lPair.Key);
      end;
    end;

    if lKeysToRemove <> nil then
    begin
      if lKeysToRemove.Count = 1 then
      begin
        RemoveChildNode(fCells[lKeysToRemove[0]], False);
      end else begin
        SetLength(lRemovedCells, lKeysToRemove.Count);
        for lRemovalIndex := 0 to Pred(lKeysToRemove.Count) do
        begin
          lRemovedCells[lRemovalIndex] := fCells[lKeysToRemove[lRemovalIndex]];
        end;
        RemoveChildNodes(lRemovedCells, False);
      end;
      for lKey in lKeysToRemove do
      begin
        fCells.Remove(lKey);
      end;
    end;
  finally
    lKeysToRemove.Free;
  end;

  if not lGridIsVisible or (fGrid.ColCount <= 0) or (fGrid.RowCount <= 0) then
  begin
    Exit;
  end;

  lFixedColCount := Min(fGrid.FixedCols, fGrid.ColCount); //PALOFF WARN52 same-width bounded count
  lFixedRowCount := Min(fGrid.FixedRows, fGrid.RowCount); //PALOFF WARN52 same-width bounded count
  lFirstScrollableCol := EnsureRange(fGrid.LeftCol, 0, Pred(fGrid.ColCount));
  lLastScrollableCol := Min(Pred(fGrid.ColCount), lFirstScrollableCol + Max(0, fGrid.VisibleColCount) + 1);
  lFirstScrollableRow := EnsureRange(fGrid.TopRow, 0, Pred(fGrid.RowCount));
  lLastScrollableRow := Min(Pred(fGrid.RowCount), lFirstScrollableRow + Max(0, fGrid.VisibleRowCount) + 1);

  for lRow := 0 to Pred(lFixedRowCount) do
  begin
    for lCol := 0 to Pred(lFixedColCount) do
    begin
      EnsureVisibleCellProvider(lCol, lRow, lMetricsEnabled, lCellProbeCount, lCreatedCount);
    end;

    for lCol := lFirstScrollableCol to lLastScrollableCol do
    begin
      if lCol >= lFixedColCount then
      begin
        EnsureVisibleCellProvider(lCol, lRow, lMetricsEnabled, lCellProbeCount, lCreatedCount);
      end;
    end;
  end;

  for lRow := lFirstScrollableRow to lLastScrollableRow do
  begin
    if lRow >= lFixedRowCount then
    begin
      for lCol := 0 to Pred(lFixedColCount) do
      begin
        EnsureVisibleCellProvider(lCol, lRow, lMetricsEnabled, lCellProbeCount, lCreatedCount);
      end;

      for lCol := lFirstScrollableCol to lLastScrollableCol do
      begin
        if lCol >= lFixedColCount then
        begin
          EnsureVisibleCellProvider(lCol, lRow, lMetricsEnabled, lCellProbeCount, lCreatedCount);
        end;
      end;
    end;
  end;

  if lMetricsEnabled then
  begin
    TAccessibilityDiagnostics.RecordStringGridRefresh(lCellProbeCount, lCreatedCount, lStopwatch.ElapsedTicks);
  end;
end;

procedure TAccessibilityStringGridProvider.RefreshVisibleRows;
var
  lCreatedCount: Integer;
  lFixedRowCount: Integer;
  lFirstScrollableRow: Integer;
  lLastScrollableRow: Integer;
  lMetricsEnabled: Boolean;
  lKeysToRemove: TList<Integer>;
  lPair: TPair<Integer, IAccessibilityProviderNode>;
  lRow: Integer;
  lRowProbeCount: Integer;
  lRowProvider: IAccessibilityProviderNode;
  lStopwatch: TStopwatch;
begin
  if TAccessibilityVclAdapters.ShouldRetainGridChildren(fGrid) then
  begin
    Exit;
  end;

  if (fGrid = nil) or IsDisconnected or not fGrid.HandleAllocated or
    not ControlIsInActiveVisibleTree(fGrid) or not GridUsesRowSelection(fGrid) then
  begin
    ClearRowProviders;
    Exit;
  end;

  lCreatedCount := 0;
  lRowProbeCount := 0;
  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;

  lKeysToRemove := nil;
  try
    for lPair in fRows do
    begin
      if lPair.Value.IsDisconnected or not GridRowIsVisible(fGrid, lPair.Key) then
      begin
        if lKeysToRemove = nil then
        begin
          lKeysToRemove := TList<Integer>.Create;
          if lMetricsEnabled then
          begin
            TAccessibilityDiagnostics.RecordStringGridRowRefreshScratchListAllocation(1);
          end;
        end;
        lKeysToRemove.Add(lPair.Key);
      end;
    end;

    if lKeysToRemove <> nil then
    begin
      for lRow in lKeysToRemove do
      begin
        if fRows.TryGetValue(lRow, lRowProvider) then
        begin
          fRows.Remove(lRow);
          RemoveChildNode(lRowProvider, True);
        end;
      end;
    end;
  finally
    lKeysToRemove.Free;
  end;

  if fGrid.RowCount <= 0 then
  begin
    Exit;
  end;

  lFixedRowCount := Min(fGrid.FixedRows, fGrid.RowCount); //PALOFF WARN52 same-width bounded count
  lFirstScrollableRow := EnsureRange(fGrid.TopRow, 0, Pred(fGrid.RowCount));
  lLastScrollableRow := Min(Pred(fGrid.RowCount), lFirstScrollableRow + Max(0, fGrid.VisibleRowCount) + 1);

  for lRow := 0 to Pred(lFixedRowCount) do
  begin
    EnsureVisibleRowProvider(lRow, lMetricsEnabled, lRowProbeCount, lCreatedCount);
  end;

  for lRow := lFirstScrollableRow to lLastScrollableRow do
  begin
    if lRow >= lFixedRowCount then
    begin
      EnsureVisibleRowProvider(lRow, lMetricsEnabled, lRowProbeCount, lCreatedCount);
    end;
  end;

  if lMetricsEnabled then
  begin
    TAccessibilityDiagnostics.RecordStringGridRowRefresh(lRowProbeCount, lCreatedCount, lStopwatch.ElapsedTicks);
  end;
end;

procedure TAccessibilityStringGridProvider.RememberChildrenPreparation;
begin
  fPreparedValid := False;
  if (fGrid = nil) or IsDisconnected or not fGrid.HandleAllocated or
    not ControlIsInActiveVisibleTree(fGrid) then
  begin
    Exit;
  end;

  fPreparedViewport.Capture(fGrid);
  if not fPreparedViewport.IsExact then
  begin
    if fPreparationWatch = nil then
    begin
      fPreparationWatch := TAccessibilityGridPreparationWatch.Create;
    end;
    fPreparationWatch.Watch(fGrid.Handle);
    fPreparationWatch.Remember;
  end else if fPreparationWatch <> nil then
  begin
    fPreparationWatch.Watch(0);
  end;
  fPreparedValid := True;
end;

function TAccessibilityStringGridProvider.RowProvider(aRow: Integer): IAccessibilityProviderNode;
begin
  if not fRows.TryGetValue(aRow, Result) then
  begin
    Result := nil;
  end else if Result.IsDisconnected then
  begin
    Result := nil;
  end;
end;

constructor TAccessibilityStringGridProvider.Create(aGrid: TDrawGrid; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi);
var
  lTextInfo: TAccessibilityTextInfo;
begin
  inherited CreateDrawGridRoot(aGrid, aRuntimeId, aApi);
  fCells := TDictionary<Int64, IAccessibilityProviderNode>.Create;
  fRows := TDictionary<Integer, IAccessibilityProviderNode>.Create;
  fGrid := aGrid;
  fHelpText := aHelpText;
  fName := aName;
  lTextInfo := TAccessibilityTextExtractor.Extract(aGrid);
  fLiveHelpText := SameText(fHelpText, lTextInfo.HelpText);
  fLiveName := SameText(fName, lTextInfo.Name);
  fProviderRuntimeId := aRuntimeId;
  fUiaApi := aApi;
  SetProperty(UIA_ControlTypePropertyId, UIA_DataGridControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, aGrid.ClassName);
  BuildVisibleCells;
end;

function TAccessibilityStringGridProvider.CreateSelectionArray(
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
  lUnknown := aProvider as IUnknown;
  if (SafeArrayAccessData(Result, lData) <> S_OK) or (lData = nil) then
  begin
    SafeArrayDestroy(Result);
    Result := nil;
    Exit;
  end;

  try
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aProvider);
    PPointer(lData)^ := Pointer(lUnknown);
    lUnknown._AddRef;
  finally
    SafeArrayUnaccessData(Result);
  end;
end;

destructor TAccessibilityStringGridProvider.Destroy;
begin
  fPreparationWatch.Free;
  fRows.Free;
  fCells.Free;
  inherited Destroy;
end;

function TAccessibilityStringGridProvider.Control: TControl;
begin
  Result := fGrid;
end;

function TAccessibilityStringGridProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lTopLeft: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if (fGrid = nil) or IsDisconnected or not fGrid.HandleAllocated then
  begin
    Exit;
  end;

  lTopLeft := fGrid.ClientToScreen(Point(0, 0));
  aValue.Left := lTopLeft.X;
  aValue.Top := lTopLeft.Y;
  aValue.Width := fGrid.Width;
  aValue.Height := fGrid.Height;
  Result := True;
end;

function TAccessibilityStringGridProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := nil;
  if IsDisconnected then
  begin
    Exit;
  end;

  if aPatternId = UIA_GridPatternId then
  begin
    Exit(Self as IGridProvider);
  end;

  if aPatternId = UIA_SelectionPatternId then
  begin
    Exit(Self as ISelectionProvider);
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TAccessibilityStringGridProvider.CanExposeFocusedItem: Boolean;
begin
  if GridUsesRowSelection(fGrid) then
  begin
    Exit(GridRowIsVisible(fGrid, fGrid.Row));
  end;
  Result := IsVisibleCell(fGrid.Col, fGrid.Row);
end;

function TAccessibilityStringGridProvider.DoSetFocus: HResult;
begin
  Result := TAccessibilityVclAdapters.SetHostedGridFocus(fGrid);
end;

function TAccessibilityStringGridProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_HelpTextPropertyId:
      if fLiveHelpText then
      begin
        aValue := TAccessibilityTextExtractor.Extract(fGrid).HelpText;
      end else begin
        aValue := fHelpText;
      end;
    UIA_HasKeyboardFocusPropertyId:
      // The HWND takes logical focus when the current cell or row cannot be exposed.
      aValue := GridOwnsFocus and ControlIsInActiveVisibleTree(fGrid) and not CanExposeFocusedItem;
    UIA_IsEnabledPropertyId:
      aValue := fGrid.Enabled;
    UIA_IsKeyboardFocusablePropertyId:
      aValue := fGrid.TabStop;
    UIA_IsOffscreenPropertyId:
      aValue := not ControlIsInActiveVisibleTree(fGrid);
    UIA_NamePropertyId:
      if fLiveName then
      begin
        aValue := TAccessibilityTextExtractor.Extract(fGrid).Name;
      end else begin
        aValue := fName;
      end;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

function TAccessibilityStringGridProvider.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
var
  lCell: IAccessibilityProviderNode;
  lClientPoint: TPoint;
  lCol: Longint;
  lPoint: TPoint;
  lRow: Longint;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('ElementProviderFromPoint');
    aRetVal := nil;
    if IsDisconnected or (fGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    lPoint := Point(Integer(Round(aX)), Integer(Round(aY)));
    if not fGrid.HandleAllocated or not ControlIsInActiveVisibleTree(fGrid) or
      not WindowUnderPointMatchesControl(fGrid, lPoint) then
    begin
      Exit(S_OK);
    end;

    lClientPoint := fGrid.ScreenToClient(lPoint);

    if not PtInRect(Rect(0, 0, fGrid.ClientWidth, fGrid.ClientHeight), lClientPoint) then
    begin
      Exit(S_OK);
    end;

    fGrid.MouseToCell(lClientPoint.X, lClientPoint.Y, lCol, lRow);
    lCell := EnsureCellProvider(lCol, lRow);
    if lCell <> nil then
    begin
      aRetVal := lCell.FragmentProvider;
      TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA ElementProviderFromPoint', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridProvider.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
var
  lCell: IAccessibilityProviderNode;
  lRow: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetFocus');
    aRetVal := nil;
    if IsDisconnected or (fGrid = nil) or not ControlIsInActiveVisibleTree(fGrid) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not GridOwnsFocus or not CanExposeFocusedItem then
    begin
      Exit(S_OK);
    end;

    if GridUsesRowSelection(fGrid) then
    begin
      lRow := EnsureRowProvider(fGrid.Row);
      if lRow <> nil then
      begin
        aRetVal := lRow.FragmentProvider;
        TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
      end;
      Exit(S_OK);
    end;

    lCell := EnsureCellProvider(fGrid.Col, fGrid.Row);
    if lCell <> nil then
    begin
      aRetVal := lCell.FragmentProvider;
      TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetFocus', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridProvider.GetItem(aRow: Integer; aColumn: Integer;
  out aRetVal: IRawElementProviderSimple): HResult;
var
  lCell: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetItem');
    aRetVal := nil;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    lCell := EnsureCellProvider(aColumn, aRow);
    if lCell <> nil then
    begin
      aRetVal := lCell.RawElementProvider;
      TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetItem', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridProvider.Get_ColumnCount(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ColumnCount');
    aRetVal := 0;
    if IsDisconnected or (fGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fGrid.ColCount;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ColumnCount', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridProvider.Get_CanSelectMultiple(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_CanSelectMultiple');
    aRetVal := False;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_CanSelectMultiple', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridProvider.Get_IsSelectionRequired(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelectionRequired');
    aRetVal := False;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsSelectionRequired', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridProvider.Get_RowCount(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_RowCount');
    aRetVal := 0;
    if IsDisconnected or (fGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fGrid.RowCount;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_RowCount', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridProvider.GetSelection(out aRetVal: PSafeArray): HResult;
var
  lCell: IAccessibilityProviderNode;
  lRow: IAccessibilityProviderNode;
begin
  aRetVal := nil;
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetSelection');
    if IsDisconnected or (fGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if GridUsesRowSelection(fGrid) then
    begin
      lRow := EnsureRowProvider(fGrid.Row);
      if lRow = nil then
      begin
        aRetVal := CreateSelectionArray(nil);
      end else begin
        aRetVal := CreateSelectionArray(lRow.RawElementProvider);
      end;
    end else begin
      lCell := EnsureCellProvider(fGrid.Col, fGrid.Row);
      if lCell = nil then
      begin
        aRetVal := CreateSelectionArray(nil);
      end else begin
        aRetVal := CreateSelectionArray(lCell.RawElementProvider);
      end;
    end;

    if aRetVal = nil then
    begin
      Result := E_UNEXPECTED;
    end else begin
      Result := S_OK;
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetSelection', ExceptObject);
    if aRetVal <> nil then
    begin
      SafeArrayDestroy(aRetVal); //PALOFF WARN44 release the unreturned array
      aRetVal := nil;
    end;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityStringGridProvider.TryGetFocusedItem(out aProvider: IRawElementProviderSimple;
  out aName: string): Boolean;
var
  lItem: IAccessibilityProviderNode;
  lStoredCol: Integer;
begin
  aProvider := nil;
  aName := '';
  Result := False;
  if IsDisconnected or (fGrid = nil) or not ControlIsInActiveVisibleTree(fGrid) or not GridOwnsFocus or
    not CanExposeFocusedItem then
  begin
    Exit;
  end;

  if GridUsesRowSelection(fGrid) then
  begin
    lItem := EnsureRowProviderDirect(fGrid.Row);
    aName := GridRowAccessibleText(fGrid, fGrid.Row, Self);
  end else begin
    // The fallback provider addresses each cell by its TStringGrid storage slot.
    lStoredCol := fGrid.Col;
    lItem := EnsureCellProviderDirect(lStoredCol, fGrid.Row);
    if fGrid is TStringGrid then
    begin
      aName := TAccessibilityGridText.ReadCellText(fGrid as TStringGrid, lStoredCol, fGrid.Row, False);
    end;
  end;

  if lItem = nil then
  begin
    aName := '';
    Exit;
  end;

  aProvider := lItem.RawElementProvider;
  Result := aProvider <> nil;
end;

function TAccessibilityStringGridProvider.GridOwnsFocus: Boolean;
begin
  Result := TAccessibilityVclAdapters.WindowControlOwnsFocus(fGrid);
end;

function TAccessibilityStringGridProvider.IsVisibleCell(aCol: Integer; aRow: Integer): Boolean;
var
  lCellRect: TRect;
begin
  if fGrid is TStringGrid then
  begin
    Exit(GridCellIsVisible(fGrid, aCol, aRow));
  end;
  Result := (fGrid <> nil) and ControlIsInActiveVisibleTree(fGrid) and
    TryGetClippedGridCellRect(fGrid, aCol, aRow, lCellRect);
end;

procedure TAccessibilityStringGridProvider.PrepareForOwnerDisconnect;
begin
  if fPreparationWatch <> nil then
  begin
    fPreparationWatch.Watch(0);
  end;
  inherited PrepareForOwnerDisconnect;
end;

procedure TAccessibilityStringGridProvider.PrepareChildrenForNavigation;
begin
  if ChildrenPreparationIsCurrent then
  begin
    inherited PrepareChildrenForNavigation;
    Exit;
  end;
  // Keep the prepared semantic items until VCL creates the replacement HWND.
  if TAccessibilityVclAdapters.ShouldRetainGridChildren(fGrid) then
  begin
    Exit;
  end;
  inherited PrepareChildrenForNavigation;

  RefreshVisibleCells;
  RefreshVisibleRows;
  RememberChildrenPreparation;
end;

class function TAccessibilityVclAdapters.HasDrawGridCellDescription(aControl: TControl): Boolean;
begin
  Result := TAccessibilityGridDescriptionDeclaration.IsForDrawGrid(aControl);
end;

class procedure TAccessibilityVclAdapters.ClearGridCellDescription(aGrid: TDrawGrid);
var
  lDeclaration: TAccessibilityGridDescriptionDeclaration;
begin
  if GetCurrentThreadId <> MainThreadID then
  begin
    raise EInvalidOperation.Create('Grid cell descriptions must be configured on the VCL thread.');
  end;
  lDeclaration := TAccessibilityGridDescriptionDeclaration.Find(aGrid);
  if lDeclaration <> nil then
  begin
    lDeclaration.Free;
    if not (aGrid is TStringGrid) then
    begin
      TAccessibilityManagerInternals.NotifyDrawGridDescriptionChanged(aGrid);
    end;
  end;
end;

class procedure TAccessibilityVclAdapters.SetGridCellDescription(aGrid: TDrawGrid;
  aDescription: TAccessibilityGridCellDescription);
var
  lDeclaration: TAccessibilityGridDescriptionDeclaration;
begin
  if GetCurrentThreadId <> MainThreadID then
  begin
    raise EInvalidOperation.Create('Grid cell descriptions must be configured on the VCL thread.');
  end;
  if aGrid = nil then
  begin
    raise EArgumentNilException.Create('Grid must not be nil.');
  end;
  if not Assigned(aDescription) then
  begin
    ClearGridCellDescription(aGrid);
    Exit;
  end;
  lDeclaration := TAccessibilityGridDescriptionDeclaration.Find(aGrid);
  if lDeclaration <> nil then
  begin
    lDeclaration.Callback := aDescription;
    Exit;
  end;

  lDeclaration := TAccessibilityGridDescriptionDeclaration.Create(aGrid);
  lDeclaration.Callback := aDescription;
  if not (aGrid is TStringGrid) then
  begin
    TAccessibilityManagerInternals.NotifyDrawGridDescriptionChanged(aGrid);
  end;
end;

class procedure TAccessibilityVclAdapters.ClearGridHeaders(aGrid: TStringGrid);
var
  lDeclaration: TGridHeaderDeclaration;
begin
  if GetCurrentThreadId <> MainThreadID then
  begin
    raise EInvalidOperation.Create('Grid headers must be configured on the VCL thread.');
  end;
  lDeclaration := FindGridHeaderDeclaration(aGrid);
  if lDeclaration <> nil then
  begin
    lDeclaration.Free;
    TAccessibilityManagerInternals.NotifyGridHeadersChanged(aGrid);
  end;
end;

class procedure TAccessibilityVclAdapters.SetGridHeaders(aGrid: TStringGrid;
  const aHeaderRows, aHeaderColumns: array of Integer);
var
  lColumns: TArray<Integer>;
  lDeclaration: TGridHeaderDeclaration;
  lRows: TArray<Integer>;
begin
  if GetCurrentThreadId <> MainThreadID then
  begin
    raise EInvalidOperation.Create('Grid headers must be configured on the VCL thread.');
  end;
  if aGrid = nil then
  begin
    raise EArgumentNilException.Create('Grid must not be nil.');
  end;
  if (Length(aHeaderRows) = 0) and (Length(aHeaderColumns) = 0) then
  begin
    ClearGridHeaders(aGrid);
    Exit;
  end;
  lRows := GridHeaderIndices(aHeaderRows, aGrid.FixedRows);
  lColumns := GridHeaderIndices(aHeaderColumns, aGrid.FixedCols);
  lDeclaration := FindGridHeaderDeclaration(aGrid);
  if lDeclaration = nil then
  begin
    lDeclaration := TGridHeaderDeclaration.Create(aGrid);
  end else if SameGridHeaderIndices(lDeclaration.HeaderRows, lRows) and
    SameGridHeaderIndices(lDeclaration.HeaderColumns, lColumns) then
  begin
    Exit;
  end;
  lDeclaration.HeaderRows := lRows;
  lDeclaration.HeaderColumns := lColumns;
  TAccessibilityManagerInternals.NotifyGridHeadersChanged(aGrid);
end;

class function TAccessibilityVclAdapters.CreateTmsInplaceEditorProvider(aEditor: TInplaceEdit;
  const aApi: IAccessibilityUiaApi): IRawElementProviderSimple;
var
  lProvider: TAccessibilityVclControlProvider;
  lTextInfo: TAccessibilityTextInfo;
begin
  lTextInfo := TAccessibilityTextExtractor.Extract(aEditor);
  lProvider := TAccessibilityVclControlProvider.Create(aEditor, [1], UIA_EditControlTypeId,
    lTextInfo.Name, lTextInfo.HelpText, aApi);
  Result := lProvider;
  lProvider.SetPublishNativeWindowHandle(True);
end;

class function TAccessibilityVclAdapters.CreateDefaultRegistry: IAccessibilityAdapterRegistry;
begin
  Result := TAccessibilityAdapterRegistry.Create;
  RegisterDefaultAdapters(Result);
end;

class procedure TAccessibilityVclAdapters.RegisterDefaultAdapters(const aRegistry: IAccessibilityAdapterRegistry);
begin
  if aRegistry = nil then
  begin
    raise EArgumentException.Create('Adapter registry must not be nil.');
  end;

  aRegistry.RegisterAdapter(TCustomLabel, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TCustomButton, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TCustomCheckBox, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TCustomComboBox, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TCustomGroupBox, TNamedContainerAdapter.Create);
  aRegistry.RegisterAdapter(TRadioButton, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TSpeedButton, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TToolBar, TNamedContainerAdapter.Create);
  aRegistry.RegisterAdapter(TToolButton, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TPageControl, TNamedContainerAdapter.Create);
  aRegistry.RegisterAdapter(TCustomPanel, TPanelAdapter.Create);
  aRegistry.RegisterAdapter(TCustomMemo, TMemoAdapter.Create);
  aRegistry.RegisterAdapter(TCustomListBox, TListBoxAdapter.Create);
  aRegistry.RegisterAdapter(TCustomStatusBar, TStatusBarAdapter.Create);
  aRegistry.RegisterAdapter(TGraphicControl, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TStringGrid, TStringGridAdapter.Create);
end;

class function TAccessibilityVclAdapters.UsesStringGridProvider(const aProvider: IRawElementProviderSimple): Boolean;
var
  lNode: IAccessibilityProviderNodeInternal;
begin
  Result := Supports(aProvider, IAccessibilityProviderNodeInternal, lNode) and
    (lNode.ProviderObject is TAccessibilityStringGridProvider);
end;

class function TAccessibilityVclAdaptersInternals.BuildFormFromTree(aForm: TCustomForm;
  const aTree: IAccessibilityScanTree; const aRegistry: IAccessibilityAdapterRegistry;
  const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
var
  lFormRoot: TAccessibilityVclFormProviderRoot;
  lNextRuntimeId: Integer;
  lProviderLookup: IAccessibilityVclProviderLookup;
  lRegistry: IAccessibilityAdapterRegistry;
  lRootProvider: IAccessibilityVclRootProvider;
begin
  if aForm = nil then
  begin
    raise EArgumentException.Create('Form must not be nil.');
  end;

  lRegistry := aRegistry;
  if lRegistry = nil then
  begin
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
  end;

  lFormRoot := TAccessibilityVclFormProviderRoot.Create(aForm, lRegistry, aApi);
  lFormRoot.RememberInitiallyMaterializedTabSheets(aTree.Root);
  Result := lFormRoot;
  lFormRoot.SetIntegerProperty(UIA_ControlTypePropertyId, UIA_WindowControlTypeId);
  lFormRoot.SetStringProperty(UIA_ClassNamePropertyId, aForm.ClassName);

  lNextRuntimeId := 1;
  lRootProvider := lFormRoot;
  AddProviderChildren(Result, aTree.Root, lRegistry, lNextRuntimeId, aApi, lRootProvider);
  lFormRoot.fNextRuntimeId := lNextRuntimeId;
  lProviderLookup := lFormRoot;
  AddLabeledByRelationships(aTree, lProviderLookup);
end;

class function TAccessibilityVclProviderBuilder.BuildForm(aForm: TCustomForm;
  const aRegistry: IAccessibilityAdapterRegistry): IAccessibilityProviderNode;
begin
  Result := BuildForm(aForm, aRegistry, nil);
end;

class function TAccessibilityVclProviderBuilder.BuildForm(aForm: TCustomForm;
  const aRegistry: IAccessibilityAdapterRegistry; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
var
  lRegistry: IAccessibilityAdapterRegistry;
  lTree: IAccessibilityScanTree;
begin
  if aForm = nil then
  begin
    raise EArgumentException.Create('Form must not be nil.');
  end;

  lRegistry := aRegistry;
  if lRegistry = nil then
  begin
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
  end;

  lTree := TAccessibilityScanner.ScanForm(aForm, lRegistry);
  Result := TAccessibilityVclAdaptersInternals.BuildFormFromTree(aForm, lTree, lRegistry, aApi);
end;

initialization

gVclAdapterRttiPropertyCache := TVclAdapterRttiPropertyCache.Create;

finalization

TAccessibilityVclInvokeDispatch.FinalizeDispatch;
FreeAndNil(gVclAdapterRttiPropertyCache);

end.
