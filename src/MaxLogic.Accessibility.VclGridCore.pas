unit MaxLogic.Accessibility.VclGridCore;

interface

uses
  System.Classes, System.Generics.Collections, System.Types,
  Winapi.ActiveX, Winapi.Windows,
  Vcl.Controls, Vcl.Grids,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.VclControlProvider;

type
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
    property TableProvider: TAccessibilityGridTableProvider read fTableProvider;
  public
    function TryGetOnDemandName(out aName: string): Boolean;
    function GetRowHeaderItems(out aRetVal: PSafeArray): HResult; stdcall;
    function GetColumnHeaderItems(out aRetVal: PSafeArray): HResult; stdcall;
  end;

  TAccessibilityHostedGridCellProvider = class abstract(TAccessibilityGridTableItemProvider, IGridItemProvider,
    ISelectionItemProvider)
  private
    function GetContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
  protected
    function CellColumnSpan: Integer; virtual;
    function CellIsSelected: Boolean; virtual; abstract;
    function CellRowSpan: Integer; virtual;
    function ContainingGridProvider: IRawElementProviderSimple; virtual;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoSetFocus: HResult; override;
    function SelectCore: HResult; virtual; abstract;
  public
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

  // Only the affected grids pause item publication during a multi-step selection.
  TAccessibilityGridSelectionEvents = record
    class function Pause(aGrid, aPeer: TWinControl): IInterface; overload; static;
    class function Pause(const aGrids: TArray<TWinControl>): IInterface; overload; static;
    class function IsPaused(aGrid: TWinControl): Boolean; static;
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

  TAccessibilityHostedGridProvider = class abstract(TAccessibilityGridTableProvider, IAccessibilityVclControlProviderInfo,
    IAccessibilityFocusedItemProvider, IGridProvider, ISelectionProvider)
  protected
    fBaseGrid: TDrawGrid;
    fCells: TDictionary<Int64, IAccessibilityProviderNode>;
    fHelpText: string;
    fLiveHelpText: Boolean;
    fLiveName: Boolean;
    fName: string;
    fPreparedValid: Boolean;
    fPreparationWatch: TAccessibilityGridPreparationWatch;
    fPreparedViewport: TAccessibilityGridViewport;
    fProviderRuntimeId: Integer;
    fUiaApi: IAccessibilityUiaApi;
    constructor CreateHostedGrid(aGrid: TDrawGrid; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function DoSetFocus: HResult; override;
    function GridOwnsFocus: Boolean;
    function HasFocusableGridItem: Boolean; virtual; abstract;
    procedure PrepareForOwnerDisconnect; override;
    function ResolveFocusedChildProvider: IAccessibilityProviderNode; virtual; abstract;
    function ResolveGridItemProvider(aColumn: Integer; aRow: Integer): IAccessibilityProviderNode; virtual; abstract;
    function ResolveSelectedChildProvider: IAccessibilityProviderNode; virtual; abstract;
  public
    destructor Destroy; override;
    function Control: TControl;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; override; stdcall;
    function GetItem(aRow: Integer; aColumn: Integer; out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    function Get_ColumnCount(out aRetVal: Integer): HResult; stdcall;
    function Get_CanSelectMultiple(out aRetVal: BOOL): HResult; stdcall;
    function Get_IsSelectionRequired(out aRetVal: BOOL): HResult; stdcall;
    function Get_RowCount(out aRetVal: Integer): HResult; stdcall;
    function GetSelection(out aRetVal: PSafeArray): HResult; stdcall;
    function TryGetFocusedItem(out aProvider: IRawElementProviderSimple; out aName: string): Boolean; virtual; abstract;
  end;

  TAccessibilityGridDescriptionSuppressedFunc = function: Boolean;
  TAccessibilityGridNotificationProc = procedure(aGrid: TWinControl);

function CellKey(aCol: Integer; aRow: Integer): Int64;
function CellKeyCol(aKey: Int64): Integer;
function CellKeyRow(aKey: Int64): Integer;
function GridDescriptionReadAllowed: Boolean;
function ReadGridCellDescription(aGrid: TDrawGrid; aCol, aRow: Integer;
  aCallback: TAccessibilityGridCellDescription): string;
function GridNameSourceCurrent(aGrid: TDrawGrid; aProvider: TAccessibilityProviderNode; const aSize: TSize): Boolean;
function HintControlCellIsMasked(aControl: TControl; const aClientPoint: TPoint): Boolean;
function GridUsesRowSelection(aGrid: TDrawGrid): Boolean;
function IsVisibleCellRect(const aCellRect: TRect): Boolean;
function TryGetVisibleGridCellRect(aGrid: TDrawGrid; aCol: Integer; aRow: Integer; out aCellRect: TRect): Boolean;
function TryGetClippedGridCellRect(aGrid: TDrawGrid; aCol, aRow: Integer; out aCellRect: TRect): Boolean;
function GridCellIsVisible(aGrid: TDrawGrid; aCol: Integer; aRow: Integer): Boolean;
function GridEditorIsMasked(aGrid: TDrawGrid; aRow: Integer): Boolean;
function GridHeaderNeedsTmsMaskPolicy(aGrid: TStringGrid; aCol, aRow: Integer): Boolean;
function StringGridCellDescriptionIsMasked(aGrid: TStringGrid; aCol, aRow: Integer): Boolean;
function GridRowIsMasked(aGrid: TDrawGrid; aRow: Integer; aProvider: TAccessibilityProviderNode): Boolean;
function GridRowAccessibleText(aGrid: TDrawGrid; aRow: Integer; aProvider: TAccessibilityProviderNode): string;
procedure IncludeGridRowBoundsCell(aGrid: TDrawGrid; aRow: Integer; aCol: Integer; var aLeft: Integer;
  var aRight: Integer; var aTop: Integer; var aHeight: Integer; var aVisibleCellFound: Boolean;
  aMetricsEnabled: Boolean; var aCellProbeCount: Integer);
function GridRowIsVisible(aGrid: TDrawGrid; aRow: Integer): Boolean;
function ShouldRetainGridChildren(aGrid: TWinControl): Boolean;
function SetHostedGridFocus(aGrid: TWinControl): HResult;
function HasDrawGridCellDescription(aControl: TControl): Boolean;
procedure ClearGridCellDescription(aGrid: TDrawGrid);
procedure SetGridCellDescription(aGrid: TDrawGrid; aDescription: TAccessibilityGridCellDescription);
procedure ClearGridHeaders(aGrid: TStringGrid);
procedure SetGridHeaders(aGrid: TStringGrid; const aHeaderRows, aHeaderColumns: array of Integer);
function CreateTmsInplaceEditorProvider(aEditor: TInplaceEdit; const aApi: IAccessibilityUiaApi):
  IRawElementProviderSimple;
procedure SetGridManagerCallbacks(const aSuppressed: TAccessibilityGridDescriptionSuppressedFunc;
  const aOnDrawGridDescriptionChanged: TAccessibilityGridNotificationProc;
  const aOnGridHeadersChanged: TAccessibilityGridNotificationProc);

implementation

uses
  System.Diagnostics, System.Math, System.SysUtils, System.Variants,
  Winapi.CommCtrl, Winapi.Messages,
  Vcl.Forms, Vcl.Graphics,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Text, MaxLogic.Accessibility.VclHelpers;

type
  TGridHeaderDeclaration = class(TComponent)
  public
    HeaderRows: TArray<Integer>;
    HeaderColumns: TArray<Integer>;
  end;

  TAccessibilityDrawGridAccess = class(TDrawGrid);

  TGridSelectionEventPause = class(TInterfacedObject)
  private
    fGrids: TArray<TWinControl>;
    fPrevious: TGridSelectionEventPause;
  public
    constructor Create(const aGrids: TArray<TWinControl>);
    destructor Destroy; override;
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

var
  gGridDescriptionSuppressed: TAccessibilityGridDescriptionSuppressedFunc;
  gOnDrawGridDescriptionChanged: TAccessibilityGridNotificationProc;
  gOnGridHeadersChanged: TAccessibilityGridNotificationProc;

threadvar
  gReadingGridCellDescription: Boolean;

function GridDescriptionReadsSuppressed: Boolean; inline;
begin
  Result := Assigned(gGridDescriptionSuppressed) and gGridDescriptionSuppressed();
end;

procedure NotifyDrawGridDescriptionChanged(aGrid: TWinControl); inline;
begin
  if Assigned(gOnDrawGridDescriptionChanged) then
  begin
    gOnDrawGridDescriptionChanged(aGrid);
  end;
end;

procedure NotifyGridHeadersChanged(aGrid: TWinControl); inline;
begin
  if Assigned(gOnGridHeadersChanged) then
  begin
    gOnGridHeadersChanged(aGrid);
  end;
end;

function HintControlCellIsMasked(aControl: TControl; const aClientPoint: TPoint): Boolean;
begin
  Result := (aControl is TStringGrid) and
    TAccessibilityGridText.HintCellIsMasked(aControl as TStringGrid, aClientPoint);
end;

function GridDescriptionReadAllowed: Boolean;
begin
  Result := (GetCurrentThreadId = MainThreadID) and not gReadingGridCellDescription and
    not GridDescriptionReadsSuppressed;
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

function CreateHeaderArray(const aHeaders: TList<IRawElementProviderSimple>; out aRetVal: PSafeArray): HResult; inline;
begin
  Result := TAccessibilityProviderCoreInternals.CreateProviderSafeArray(aHeaders, aRetVal);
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


procedure SetGridManagerCallbacks(const aSuppressed: TAccessibilityGridDescriptionSuppressedFunc;
  const aOnDrawGridDescriptionChanged: TAccessibilityGridNotificationProc;
  const aOnGridHeadersChanged: TAccessibilityGridNotificationProc);
begin
  gGridDescriptionSuppressed := aSuppressed;
  gOnDrawGridDescriptionChanged := aOnDrawGridDescriptionChanged;
  gOnGridHeadersChanged := aOnGridHeadersChanged;
end;

function ShouldRetainGridChildren(aGrid: TWinControl): Boolean;
begin
  // VCL marks a window recreation on the control and its descendants. A detach must still prune children.
  Result := (aGrid <> nil) and (aGrid.Parent <> nil) and not aGrid.HandleAllocated and
    (csRecreating in aGrid.ControlState);
end;

function SetHostedGridFocus(aGrid: TWinControl): HResult;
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

function HasDrawGridCellDescription(aControl: TControl): Boolean;
begin
  Result := TAccessibilityGridDescriptionDeclaration.IsForDrawGrid(aControl);
end;

procedure ClearGridCellDescription(aGrid: TDrawGrid);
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
      NotifyDrawGridDescriptionChanged(aGrid);
    end;
  end;
end;

procedure SetGridCellDescription(aGrid: TDrawGrid; aDescription: TAccessibilityGridCellDescription);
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
    NotifyDrawGridDescriptionChanged(aGrid);
  end;
end;

procedure ClearGridHeaders(aGrid: TStringGrid);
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
    NotifyGridHeadersChanged(aGrid);
  end;
end;

procedure SetGridHeaders(aGrid: TStringGrid; const aHeaderRows, aHeaderColumns: array of Integer);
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
  NotifyGridHeadersChanged(aGrid);
end;

function CreateTmsInplaceEditorProvider(aEditor: TInplaceEdit; const aApi: IAccessibilityUiaApi):
  IRawElementProviderSimple;
var
  lProvider: TAccessibilityVclControlProvider;
  lTextInfo: TAccessibilityTextInfo;
begin
  lTextInfo := TAccessibilityTextExtractor.Extract(aEditor);
  lProvider := TAccessibilityVclControlProvider.Create(aEditor, [1], UIA_EditControlTypeId,
    lTextInfo.Name, lTextInfo.HelpText, aApi);
  Result := lProvider;
  lProvider.EnableNativeWindowHandlePublication;
end;

{ TAccessibilityHostedGridCellProvider }

function TAccessibilityHostedGridCellProvider.CellColumnSpan: Integer;
begin
  Result := 1;
end;

function TAccessibilityHostedGridCellProvider.CellRowSpan: Integer;
begin
  Result := 1;
end;

function TAccessibilityHostedGridCellProvider.ContainingGridProvider: IRawElementProviderSimple;
begin
  if TableProvider <> nil then
  begin
    Result := TableProvider.RawElementProvider;
  end else begin
    Result := nil;
  end;
end;

function TAccessibilityHostedGridCellProvider.GetContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
var
  lGridProvider: IRawElementProviderSimple;
begin
  aRetVal := nil;
  if IsDisconnected then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  lGridProvider := ContainingGridProvider;
  if lGridProvider = nil then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  aRetVal := lGridProvider;
  TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
  Result := S_OK;
end;

function TAccessibilityHostedGridCellProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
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

function TAccessibilityHostedGridCellProvider.DoSetFocus: HResult;
begin
  Result := UIA_E_NOTSUPPORTED;
end;

function TAccessibilityHostedGridCellProvider.AddToSelection: HResult;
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

function TAccessibilityHostedGridCellProvider.Get_Column(out aRetVal: Integer): HResult;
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

function TAccessibilityHostedGridCellProvider.Get_ColumnSpan(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ColumnSpan');
    aRetVal := 1;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := CellColumnSpan;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ColumnSpan', ExceptObject);
    aRetVal := 1;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHostedGridCellProvider.Get_ContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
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

function TAccessibilityHostedGridCellProvider.Get_IsSelected(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelected');
    aRetVal := False;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := CellIsSelected;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsSelected', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHostedGridCellProvider.Get_Row(out aRetVal: Integer): HResult;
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

function TAccessibilityHostedGridCellProvider.Get_RowSpan(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_RowSpan');
    aRetVal := 1;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := CellRowSpan;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_RowSpan', ExceptObject);
    aRetVal := 1;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHostedGridCellProvider.Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult;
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

function TAccessibilityHostedGridCellProvider.RemoveFromSelection: HResult;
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

function TAccessibilityHostedGridCellProvider.Select: HResult;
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

{ TAccessibilityHostedGridProvider }

constructor TAccessibilityHostedGridProvider.CreateHostedGrid(aGrid: TDrawGrid; aRuntimeId: Integer;
  const aName: string; const aHelpText: string; const aApi: IAccessibilityUiaApi);
var
  lTextInfo: TAccessibilityTextInfo;
begin
  inherited CreateDrawGridRoot(aGrid, aRuntimeId, aApi);
  fCells := TDictionary<Int64, IAccessibilityProviderNode>.Create;
  fBaseGrid := aGrid;
  fHelpText := aHelpText;
  fName := aName;
  lTextInfo := TAccessibilityTextExtractor.Extract(aGrid);
  fLiveHelpText := SameText(fHelpText, lTextInfo.HelpText);
  fLiveName := SameText(fName, lTextInfo.Name);
  fProviderRuntimeId := aRuntimeId;
  fUiaApi := aApi;
  SetProperty(UIA_ControlTypePropertyId, UIA_DataGridControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, aGrid.ClassName);
end;

destructor TAccessibilityHostedGridProvider.Destroy;
begin
  fPreparationWatch.Free;
  fCells.Free;
  inherited Destroy;
end;

function TAccessibilityHostedGridProvider.Control: TControl;
begin
  Result := fBaseGrid;
end;

function TAccessibilityHostedGridProvider.GridOwnsFocus: Boolean;
begin
  Result := WindowControlOwnsFocus(fBaseGrid);
end;

function TAccessibilityHostedGridProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lTopLeft: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if (fBaseGrid = nil) or IsDisconnected or not fBaseGrid.HandleAllocated or
    not ControlIsInActiveVisibleTree(fBaseGrid) then
  begin
    Exit;
  end;

  lTopLeft := fBaseGrid.ClientToScreen(Point(0, 0));
  aValue.Left := lTopLeft.X;
  aValue.Top := lTopLeft.Y;
  aValue.Width := fBaseGrid.Width;
  aValue.Height := fBaseGrid.Height;
  Result := True;
end;

function TAccessibilityHostedGridProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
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

function TAccessibilityHostedGridProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_HelpTextPropertyId:
      if fLiveHelpText then
      begin
        aValue := TAccessibilityTextExtractor.Extract(fBaseGrid).HelpText;
      end else begin
        aValue := fHelpText;
      end;
    UIA_HasKeyboardFocusPropertyId:
      aValue := GridOwnsFocus and ControlIsInActiveVisibleTree(fBaseGrid) and not HasFocusableGridItem;
    UIA_IsEnabledPropertyId:
      aValue := fBaseGrid.Enabled;
    UIA_IsKeyboardFocusablePropertyId:
      aValue := fBaseGrid.TabStop;
    UIA_IsOffscreenPropertyId:
      aValue := not ControlIsInActiveVisibleTree(fBaseGrid);
    UIA_NamePropertyId:
      if fLiveName then
      begin
        aValue := TAccessibilityTextExtractor.Extract(fBaseGrid).Name;
      end else begin
        aValue := fName;
      end;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

function TAccessibilityHostedGridProvider.DoSetFocus: HResult;
begin
  Result := SetHostedGridFocus(fBaseGrid);
end;

procedure TAccessibilityHostedGridProvider.PrepareForOwnerDisconnect;
begin
  if fPreparationWatch <> nil then
  begin
    fPreparationWatch.Watch(0);
  end;
  inherited PrepareForOwnerDisconnect;
end;

function TAccessibilityHostedGridProvider.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
var
  lFocused: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetFocus');
    aRetVal := nil;
    if IsDisconnected or (fBaseGrid = nil) or not ControlIsInActiveVisibleTree(fBaseGrid) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not GridOwnsFocus then
    begin
      Exit(S_OK);
    end;

    lFocused := ResolveFocusedChildProvider;
    if lFocused <> nil then
    begin
      aRetVal := lFocused.FragmentProvider;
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

function TAccessibilityHostedGridProvider.GetItem(aRow: Integer; aColumn: Integer;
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

    lCell := ResolveGridItemProvider(aColumn, aRow);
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

function TAccessibilityHostedGridProvider.Get_ColumnCount(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ColumnCount');
    aRetVal := 0;
    if IsDisconnected or (fBaseGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fBaseGrid.ColCount;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ColumnCount', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHostedGridProvider.Get_CanSelectMultiple(out aRetVal: BOOL): HResult;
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

function TAccessibilityHostedGridProvider.Get_IsSelectionRequired(out aRetVal: BOOL): HResult;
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

function TAccessibilityHostedGridProvider.Get_RowCount(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_RowCount');
    aRetVal := 0;
    if IsDisconnected or (fBaseGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fBaseGrid.RowCount;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_RowCount', ExceptObject);
    aRetVal := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHostedGridProvider.GetSelection(out aRetVal: PSafeArray): HResult;
var
  lSelected: IAccessibilityProviderNode;
begin
  aRetVal := nil;
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetSelection');
    if IsDisconnected or (fBaseGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    lSelected := ResolveSelectedChildProvider;
    if lSelected = nil then
    begin
      aRetVal := TAccessibilityProviderCoreInternals.CreateProviderSafeArray(nil);
    end else begin
      aRetVal := TAccessibilityProviderCoreInternals.CreateProviderSafeArray(lSelected.RawElementProvider);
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

end.
